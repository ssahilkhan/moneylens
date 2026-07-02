const { pool } = require('../config/database');

// ─── Helpers ────────────────────────────────────────────────────────────────

const _localYMD = () => {
  const d = new Date();
  const offset = d.getTimezoneOffset();
  const local = new Date(d.getTime() - offset * 60000);
  return { year: local.getFullYear(), month: local.getMonth() + 1, day: local.getDate() };
};

const _todayLocal = () => {
  const d = new Date();
  const offset = d.getTimezoneOffset();
  const local = new Date(d.getTime() - offset * 60000);
  return local.toISOString().split('T')[0];
};

// ─── Auto-Sync: Creates salary_history / default sources based on income_type ──

const autoSyncIncome = async (userId) => {
  try {
    const userRes = await pool.query(
      'SELECT income_type, income_details FROM users WHERE id = $1',
      [userId]
    );
    if (userRes.rows.length === 0) return;
    const user = userRes.rows[0];
    const incomeType = user.income_type || 'monthly';
    const details = user.income_details || {};

    // Upsert income_profile
    await pool.query(
      `INSERT INTO income_profiles (user_id, primary_type, updated_at)
       VALUES ($1, $2, NOW())
       ON CONFLICT (user_id) DO UPDATE SET primary_type = $2, updated_at = NOW()`,
      [userId, incomeType]
    );

    if (incomeType === 'monthly' || incomeType === 'salary') {
      const existing = await pool.query(
        'SELECT id FROM salary_history WHERE user_id = $1 LIMIT 1',
        [userId]
      );
      if (existing.rows.length === 0) {
        const salaryAmount = details['salary_amount'] || details['amount'] || 0;
        const employer = details['employer_name'] || 'Employer';
        const creditDay = details['salary_credit_day'] || 1;
        const frequency = details['frequency'] || 'monthly';
        await pool.query(
          `INSERT INTO salary_history (user_id, amount, employer, effective_from, is_current, salary_credit_day, frequency)
           VALUES ($1, $2, $3, $4, true, $5, $6)`,
          [userId, salaryAmount, employer, _todayLocal(), creditDay, frequency]
        );
      }
    }

    // Create default income_source if none exists for this type
    const sourceExists = await pool.query(
      'SELECT id FROM income_sources WHERE user_id = $1 AND type = $2 LIMIT 1',
      [userId, incomeType]
    );
    if (sourceExists.rows.length === 0) {
      const typeLabels = {
        monthly: 'Salary', salary: 'Salary', daily_wage: 'Daily Wage',
        weekly: 'Weekly Income', freelance: 'Freelance', business: 'Business',
        farming: 'Farming', custom: 'Custom Income',
      };
      await pool.query(
        `INSERT INTO income_sources (user_id, name, type, amount, frequency, is_active)
         VALUES ($1, $2, $3, $4, 'monthly', true)`,
        [userId, typeLabels[incomeType] || incomeType, incomeType, 0]
      );
    }
  } catch (err) {
    console.error('Auto-sync income error:', err.message);
  }
};

// ─── Auto-Generate Missing Salaries ──────────────────────────────────────────

const autoGenerateMissingSalaries = async (userId) => {
  try {
    const salaryRes = await pool.query(
      'SELECT * FROM salary_history WHERE user_id = $1 ORDER BY effective_from ASC',
      [userId]
    );
    if (salaryRes.rows.length === 0) return;

    const records = salaryRes.rows;
    const now = new Date();
    const curYear = now.getFullYear();
    const curMonth = now.getMonth() + 1;
    const todayDate = _todayLocal();

    for (const active of records) {
      const effFrom = new Date(active.effective_from);
      const effTo = active.effective_to ? new Date(active.effective_to) : null;
      const freq = active.frequency || 'monthly';
      const creditDay = active.salary_credit_day || 1;
      let generateDates = [];

      if (freq === 'one_time') {
        if (active.effective_from <= todayDate) {
          generateDates.push(active.effective_from);
        }
      } else if (freq === 'yearly') {
        const startY = effFrom.getFullYear();
        const startM = effFrom.getMonth() + 1;
        const startD = Math.min(creditDay, new Date(startY, startM, 0).getDate());
        for (let y = startY; y <= curYear; y++) {
          const d = Math.min(creditDay, new Date(y, startM, 0).getDate());
          const dateStr = `${y}-${String(startM).padStart(2, '0')}-${String(d).padStart(2, '0')}`;
          if (dateStr >= active.effective_from && (!effTo || dateStr <= effTo) && dateStr <= todayDate) {
            generateDates.push(dateStr);
          }
        }
      } else if (freq === 'weekly') {
        let d = new Date(effFrom);
        while (d <= now) {
          const dateStr = d.toISOString().split('T')[0];
          if (!effTo || dateStr <= active.effective_to) {
            generateDates.push(dateStr);
          }
          d.setDate(d.getDate() + 7);
        }
      } else {
        // monthly
        let y = effFrom.getFullYear();
        let m = effFrom.getMonth() + 1;
        while (y < curYear || (y === curYear && m <= curMonth)) {
          const monthStart = `${y}-${String(m).padStart(2, '0')}-01`;
          if (monthStart >= active.effective_from && (!effTo || monthStart <= active.effective_to)) {
            const maxDay = new Date(y, m, 0).getDate();
            const d = Math.min(creditDay, maxDay);
            const dateStr = `${y}-${String(m).padStart(2, '0')}-${String(d).padStart(2, '0')}`;
            if (dateStr <= todayDate) {
              generateDates.push(dateStr);
            }
          }
          m++;
          if (m > 12) { m = 1; y++; }
        }
      }

      for (const dateStr of generateDates) {
        const existing = await pool.query(
          'SELECT id FROM income_transactions WHERE user_id = $1 AND type = $2 AND date = $3 LIMIT 1',
          [userId, 'salary', dateStr]
        );
        if (existing.rows.length === 0) {
          const isRecurring = freq !== 'one_time';
          await pool.query(
            `INSERT INTO income_transactions (user_id, source_id, amount, type, source_name, date, note, status, is_recurring)
             VALUES ($1, NULL, $2, 'salary', $3, $4, $5, 'received', $6)`,
            [userId, active.amount, active.employer || 'Salary', dateStr, `${freq} salary from ${active.employer || 'Employer'}`, isRecurring]
          );
          console.log(`Auto-generated salary for user ${userId}: ${dateStr} (₹${active.amount}) [${freq}]`);
        }
      }
    }
  } catch (err) {
    console.error('Auto-generate salaries error:', err.message);
  }
};

// ─── Legacy income_entries stubs (now redirect to income_transactions) ───────

const getIncomeEntries = async (req, res) => {
  try {
    const { year, month, limit } = req.query;
    let sql = 'SELECT * FROM income_transactions WHERE user_id = $1';
    const params = [req.userId];
    let idx = 2;
    if (year && month) {
      sql += ` AND EXTRACT(YEAR FROM date) = $${idx} AND EXTRACT(MONTH FROM date) = $${idx + 1}`;
      params.push(year, month);
      idx += 2;
    }
    sql += ' ORDER BY date DESC, created_at DESC';
    if (limit) {
      sql += ` LIMIT $${idx}`;
      params.push(parseInt(limit));
    }
    const result = await pool.query(sql, params);
    res.json({ entries: result.rows });
  } catch (err) {
    console.error('Get income entries error:', err);
    res.status(500).json({ error: 'Failed to fetch income entries' });
  }
};

const addIncomeEntry = async (req, res) => {
  try {
    const { amount, source, income_type, date, note } = req.body;
    if (!amount) return res.status(400).json({ error: 'Amount required' });
    const type = (income_type === 'monthly' || income_type === 'salary') ? 'salary'
      : income_type === 'daily' ? 'daily_wage' : (income_type || 'custom');
    const result = await pool.query(
      `INSERT INTO income_transactions (user_id, amount, type, source_name, date, note, status)
       VALUES ($1, $2, $3, $4, $5, $6, 'received') RETURNING *`,
      [req.userId, amount, type, source || 'Income', date ? date.split('T')[0] : _todayLocal(), note || null]
    );
    res.status(201).json({ entry: result.rows[0] });
  } catch (err) {
    console.error('Add income entry error:', err);
    res.status(500).json({ error: 'Failed to add income entry' });
  }
};

const deleteIncomeEntry = async (req, res) => {
  try {
    const { id } = req.params;
    const result = await pool.query('DELETE FROM income_transactions WHERE id = $1 AND user_id = $2 RETURNING id', [id, req.userId]);
    if (result.rows.length === 0) return res.status(404).json({ error: 'Income entry not found' });
    res.json({ message: 'Income entry deleted' });
  } catch (err) {
    console.error('Delete income entry error:', err);
    res.status(500).json({ error: 'Failed to delete income entry' });
  }
};

const getIncomeSummary = async (req, res) => {
  try {
    const { year, month } = req.query;
    const l = _localYMD();
    const y = year || l.year;
    const m = month || l.month;

    const [userRes, monthRes, totalRes, dailyRes] = await Promise.all([
      pool.query('SELECT income_type, income_details, monthly_income FROM users WHERE id = $1', [req.userId]),
      pool.query(
        `SELECT COALESCE(SUM(amount), 0) as total FROM income_transactions
         WHERE user_id = $1 AND status IN ('received','completed')
         AND EXTRACT(YEAR FROM date) = $2 AND EXTRACT(MONTH FROM date) = $3`,
        [req.userId, y, m]
      ),
      pool.query(
        `SELECT COALESCE(SUM(amount), 0) as total FROM income_transactions
         WHERE user_id = $1 AND status IN ('received','completed')
         AND EXTRACT(YEAR FROM date) = $2`,
        [req.userId, y]
      ),
      pool.query(
        `SELECT date, SUM(amount) as total FROM income_transactions
         WHERE user_id = $1 AND status IN ('received','completed')
         AND EXTRACT(YEAR FROM date) = $2 AND EXTRACT(MONTH FROM date) = $3
         GROUP BY date ORDER BY date`,
        [req.userId, y, m]
      ),
    ]);

    const user = userRes.rows[0];
    res.json({
      income_type: user.income_type,
      income_details: user.income_details || {},
      monthly_income: parseFloat(user.monthly_income || 0),
      month_income: parseFloat(monthRes.rows[0].total),
      year_income: parseFloat(totalRes.rows[0].total),
      daily_income: dailyRes.rows.map(r => ({ date: r.date, total: parseFloat(r.total) })),
    });
  } catch (err) {
    console.error('Income summary error:', err);
    res.status(500).json({ error: 'Failed to fetch income summary' });
  }
};

// ─── Income Profile ──────────────────────────────────────────────────────────

const getIncomeProfile = async (req, res) => {
  try {
    const profileRes = await pool.query(
      'SELECT * FROM income_profiles WHERE user_id = $1',
      [req.userId]
    );
    if (profileRes.rows.length === 0) return res.json({ profile: null });

    const profile = profileRes.rows[0];
    const sourcesRes = await pool.query(
      'SELECT * FROM income_sources WHERE user_id = $1 ORDER BY created_at DESC',
      [req.userId]
    );
    profile.sources = sourcesRes.rows;
    res.json({ profile });
  } catch (err) {
    console.error('Get income profile error:', err);
    res.status(500).json({ error: 'Failed to fetch income profile' });
  }
};

const saveIncomeProfile = async (req, res) => {
  try {
    const { primary_type, sources } = req.body;

    const profileRes = await pool.query(
      `INSERT INTO income_profiles (user_id, primary_type, updated_at)
       VALUES ($1, $2, NOW())
       ON CONFLICT (user_id) DO UPDATE SET
         primary_type = COALESCE($2, income_profiles.primary_type),
         updated_at = NOW()
       RETURNING *`,
      [req.userId, primary_type || null]
    );

    if (Array.isArray(sources)) {
      await pool.query('DELETE FROM income_sources WHERE user_id = $1', [req.userId]);
      if (sources.length > 0) {
        const values = [];
        const placeholders = [];
        let idx = 1;
        for (const source of sources) {
          placeholders.push(`($${idx}, $${idx + 1}, $${idx + 2}, $${idx + 3}, $${idx + 4}, $${idx + 5})`);
          values.push(req.userId, source.name, source.type, source.amount || 0, source.frequency || 'monthly', source.is_active !== false);
          idx += 6;
        }
        await pool.query(
          `INSERT INTO income_sources (user_id, name, type, amount, frequency, is_active) VALUES ${placeholders.join(', ')}`,
          values
        );
      }
    }

    // Auto-sync: create salary_history / default sources based on profile type
    await autoSyncIncome(req.userId);

    const sourcesRes = await pool.query(
      'SELECT * FROM income_sources WHERE user_id = $1 ORDER BY created_at DESC',
      [req.userId]
    );
    const profile = profileRes.rows[0];
    profile.sources = sourcesRes.rows;

    res.json({ profile });
  } catch (err) {
    console.error('Save income profile error:', err);
    res.status(500).json({ error: 'Failed to save income profile' });
  }
};

// ─── Income Sources ──────────────────────────────────────────────────────────

const getIncomeSources = async (req, res) => {
  try {
    const result = await pool.query(
      'SELECT * FROM income_sources WHERE user_id = $1 ORDER BY created_at DESC',
      [req.userId]
    );
    res.json({ sources: result.rows });
  } catch (err) {
    console.error('Get income sources error:', err);
    res.status(500).json({ error: 'Failed to fetch income sources' });
  }
};

const addIncomeSource = async (req, res) => {
  try {
    const { name, type, amount, frequency, is_active } = req.body;
    if (!name || !type) return res.status(400).json({ error: 'Name and type required' });
    const result = await pool.query(
      `INSERT INTO income_sources (user_id, name, type, amount, frequency, is_active)
       VALUES ($1, $2, $3, $4, $5, $6) RETURNING *`,
      [req.userId, name, type, amount || 0, frequency || 'monthly', is_active !== false]
    );
    res.status(201).json({ source: result.rows[0] });
  } catch (err) {
    console.error('Add income source error:', err);
    res.status(500).json({ error: 'Failed to add income source' });
  }
};

const updateIncomeSource = async (req, res) => {
  try {
    const { id } = req.params;
    const { name, type, amount, frequency, is_active } = req.body;
    const result = await pool.query(
      `UPDATE income_sources SET
        name = COALESCE($1, name),
        type = COALESCE($2, type),
        amount = COALESCE($3, amount),
        frequency = COALESCE($4, frequency),
        is_active = COALESCE($5, is_active)
       WHERE id = $6 AND user_id = $7 RETURNING *`,
      [name, type, amount, frequency, is_active, id, req.userId]
    );
    if (result.rows.length === 0) return res.status(404).json({ error: 'Income source not found' });
    res.json({ source: result.rows[0] });
  } catch (err) {
    console.error('Update income source error:', err);
    res.status(500).json({ error: 'Failed to update income source' });
  }
};

const deleteIncomeSource = async (req, res) => {
  try {
    const { id } = req.params;
    const result = await pool.query(
      'DELETE FROM income_sources WHERE id = $1 AND user_id = $2 RETURNING id',
      [id, req.userId]
    );
    if (result.rows.length === 0) return res.status(404).json({ error: 'Income source not found' });
    res.json({ message: 'Income source deleted' });
  } catch (err) {
    console.error('Delete income source error:', err);
    res.status(500).json({ error: 'Failed to delete income source' });
  }
};

// ─── Salary History ──────────────────────────────────────────────────────────

const getSalaryHistory = async (req, res) => {
  try {
    const result = await pool.query(
      'SELECT * FROM salary_history WHERE user_id = $1 ORDER BY effective_from DESC',
      [req.userId]
    );
    res.json({ records: result.rows });
  } catch (err) {
    console.error('Get salary history error:', err);
    res.status(500).json({ error: 'Failed to fetch salary history' });
  }
};

const addSalaryRecord = async (req, res) => {
  try {
    const { amount, employer, effective_from, salary_credit_day, frequency } = req.body;
    if (!amount) return res.status(400).json({ error: 'Amount required' });

    const effDate = effective_from ? effective_from.split('T')[0] : _todayLocal();
    const freq = frequency || 'monthly';

    const prevRes = await pool.query(
      "SELECT id, effective_from, salary_credit_day FROM salary_history WHERE user_id = $1 AND is_current = true LIMIT 1",
      [req.userId]
    );

    await pool.query(
      'UPDATE salary_history SET is_current = false WHERE user_id = $1',
      [req.userId]
    );

    if (prevRes.rows.length > 0) {
      const prevDate = new Date(prevRes.rows[0].effective_from);
      const newDate = new Date(effDate);
      if (newDate > prevDate) {
        const dayBefore = new Date(newDate);
        dayBefore.setDate(dayBefore.getDate() - 1);
        await pool.query(
          'UPDATE salary_history SET effective_to = $1 WHERE id = $2',
          [dayBefore.toISOString().split('T')[0], prevRes.rows[0].id]
        );
      }
    }

    const creditDay = salary_credit_day || (prevRes.rows.length > 0 ? prevRes.rows[0].salary_credit_day : 1);

    const result = await pool.query(
      `INSERT INTO salary_history (user_id, amount, employer, effective_from, is_current, salary_credit_day, frequency)
       VALUES ($1, $2, $3, $4, true, $5, $6) RETURNING *`,
      [req.userId, amount, employer, effDate, creditDay, freq]
    );

    // Immediately generate salary transactions for this new record
    await autoGenerateMissingSalaries(req.userId);

    res.status(201).json({ record: result.rows[0] });
  } catch (err) {
    console.error('Add salary record error:', err);
    res.status(500).json({ error: 'Failed to add salary record' });
  }
};

const updateSalaryRecord = async (req, res) => {
  try {
    const { id } = req.params;
    const { amount, employer, effective_from, salary_credit_day, frequency } = req.body;
    const result = await pool.query(
      `UPDATE salary_history SET
        amount = COALESCE($1, amount),
        employer = COALESCE($2, employer),
        effective_from = COALESCE($3, effective_from),
        salary_credit_day = COALESCE($4, salary_credit_day),
        frequency = COALESCE($5, frequency)
       WHERE id = $6 AND user_id = $7 RETURNING *`,
      [amount, employer, effective_from ? effective_from.split('T')[0] : null, salary_credit_day, frequency, id, req.userId]
    );
    if (result.rows.length === 0) return res.status(404).json({ error: 'Salary record not found' });
    await autoGenerateMissingSalaries(req.userId);
    res.json({ record: result.rows[0] });
  } catch (err) {
    console.error('Update salary record error:', err);
    res.status(500).json({ error: 'Failed to update salary record' });
  }
};

const deleteSalaryRecord = async (req, res) => {
  try {
    const { id } = req.params;
    const result = await pool.query(
      'DELETE FROM salary_history WHERE id = $1 AND user_id = $2 RETURNING id',
      [id, req.userId]
    );
    if (result.rows.length === 0) return res.status(404).json({ error: 'Salary record not found' });
    res.json({ message: 'Salary record deleted' });
  } catch (err) {
    console.error('Delete salary record error:', err);
    res.status(500).json({ error: 'Failed to delete salary record' });
  }
};

// ─── Income Transactions (Single Source of Truth) ────────────────────────────

const getIncomeTransactions = async (req, res) => {
  try {
    const { year, month, type, limit, start_date, end_date } = req.query;
    let sql = 'SELECT * FROM income_transactions WHERE user_id = $1';
    const params = [req.userId];
    let idx = 2;
    if (start_date && end_date) {
      sql += ` AND date >= $${idx} AND date <= $${idx + 1}`;
      params.push(start_date, end_date);
      idx += 2;
    } else if (year && month) {
      sql += ` AND EXTRACT(YEAR FROM date) = $${idx} AND EXTRACT(MONTH FROM date) = $${idx + 1}`;
      params.push(year, month);
      idx += 2;
    } else if (year) {
      sql += ` AND EXTRACT(YEAR FROM date) = $${idx}`;
      params.push(year);
      idx++;
    }
    if (type) {
      sql += ` AND type = $${idx}`;
      params.push(type);
      idx++;
    }
    sql += ' ORDER BY date DESC, created_at DESC';
    if (limit) {
      sql += ` LIMIT $${idx}`;
      params.push(parseInt(limit));
    }
    const result = await pool.query(sql, params);
    res.json({ transactions: result.rows });
  } catch (err) {
    console.error('Get income transactions error:', err);
    res.status(500).json({ error: 'Failed to fetch income transactions' });
  }
};

const addIncomeTransaction = async (req, res) => {
  try {
    const { source_id, amount, type, source_name, date, note, status, is_recurring } = req.body;
    if (!amount || !type) return res.status(400).json({ error: 'Amount and type required' });
    const validTypes = ['salary', 'daily_wage', 'freelance', 'business', 'farming', 'custom'];
    if (!validTypes.includes(type)) {
      return res.status(400).json({ error: `Invalid type. Must be one of: ${validTypes.join(', ')}` });
    }
    const result = await pool.query(
      `INSERT INTO income_transactions (user_id, source_id, amount, type, source_name, date, note, status, is_recurring)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9) RETURNING *`,
      [req.userId, source_id || null, amount, type, source_name || type, date ? date.split('T')[0] : _todayLocal(), note || null, status || 'received', is_recurring || false]
    );
    res.status(201).json({ transaction: result.rows[0] });
  } catch (err) {
    console.error('Add income transaction error:', err);
    res.status(500).json({ error: 'Failed to add income transaction' });
  }
};

const updateIncomeTransaction = async (req, res) => {
  try {
    const { id } = req.params;
    const { amount, type, source_name, date, note, status, is_recurring } = req.body;
    const result = await pool.query(
      `UPDATE income_transactions SET
        amount = COALESCE($1, amount),
        type = COALESCE($2, type),
        source_name = COALESCE($3, source_name),
        date = COALESCE($4, date),
        note = COALESCE($5, note),
        status = COALESCE($6, status),
        is_recurring = COALESCE($7, is_recurring)
       WHERE id = $8 AND user_id = $9 RETURNING *`,
      [amount, type, source_name, date, note, status, is_recurring, id, req.userId]
    );
    if (result.rows.length === 0) return res.status(404).json({ error: 'Income transaction not found' });
    res.json({ transaction: result.rows[0] });
  } catch (err) {
    console.error('Update income transaction error:', err);
    res.status(500).json({ error: 'Failed to update income transaction' });
  }
};

const deleteIncomeTransaction = async (req, res) => {
  try {
    const { id } = req.params;
    const result = await pool.query(
      'DELETE FROM income_transactions WHERE id = $1 AND user_id = $2 RETURNING id',
      [id, req.userId]
    );
    if (result.rows.length === 0) return res.status(404).json({ error: 'Income transaction not found' });
    res.json({ message: 'Income transaction deleted' });
  } catch (err) {
    console.error('Delete income transaction error:', err);
    res.status(500).json({ error: 'Failed to delete income transaction' });
  }
};

// ─── Dashboard (Single Source of Truth — income_transactions only) ──────────

const getIncomeDashboard = async (req, res) => {
  try {
    // Auto-generate missing salaries on dashboard load
    await autoGenerateMissingSalaries(req.userId);

    const now = new Date();
    const offset = now.getTimezoneOffset();
    const local = new Date(now.getTime() - offset * 60000);
    const today = local.toISOString().split('T')[0];
    const year = local.getFullYear();
    const month = local.getMonth() + 1;

    const [todayRes, weekRes, monthRes, yearRes, avgRes, dailyRes,
           expTodayRes, expWeekRes, expMonthRes, invRes] = await Promise.all([
      pool.query(
        `SELECT COALESCE(SUM(amount), 0) as total FROM income_transactions
         WHERE user_id = $1 AND date = $2 AND status IN ('received', 'completed')`,
        [req.userId, today]
      ),
      pool.query(
        `SELECT COALESCE(SUM(amount), 0) as total FROM income_transactions
         WHERE user_id = $1 AND status IN ('received', 'completed')
         AND date >= date_trunc('week', $2::date)::date
         AND date < (date_trunc('week', $2::date) + interval '7 days')::date`,
        [req.userId, today]
      ),
      pool.query(
        `SELECT COALESCE(SUM(amount), 0) as total FROM income_transactions
         WHERE user_id = $1 AND status IN ('received', 'completed')
         AND EXTRACT(YEAR FROM date) = $2 AND EXTRACT(MONTH FROM date) = $3`,
        [req.userId, year, month]
      ),
      pool.query(
        `SELECT COALESCE(SUM(amount), 0) as total FROM income_transactions
         WHERE user_id = $1 AND status IN ('received', 'completed')
         AND EXTRACT(YEAR FROM date) = $2`,
        [req.userId, year]
      ),
      pool.query(
        `SELECT COALESCE(AVG(daily.total), 0) as avg_daily FROM (
          SELECT SUM(amount) as total FROM income_transactions
          WHERE user_id = $1 AND status IN ('received', 'completed')
          AND EXTRACT(YEAR FROM date) = $2 AND EXTRACT(MONTH FROM date) = $3
          GROUP BY date
        ) daily`,
        [req.userId, year, month]
      ),
      pool.query(
        `SELECT date, SUM(amount) as total FROM income_transactions
         WHERE user_id = $1 AND status IN ('received', 'completed')
         AND EXTRACT(YEAR FROM date) = $2 AND EXTRACT(MONTH FROM date) = $3
         GROUP BY date ORDER BY total DESC`,
        [req.userId, year, month]
      ),
      pool.query(
        `SELECT COALESCE(SUM(amount), 0) as total FROM expenses
         WHERE user_id = $1 AND date = $2`,
        [req.userId, today]
      ),
      pool.query(
        `SELECT COALESCE(SUM(amount), 0) as total FROM expenses
         WHERE user_id = $1
         AND date >= date_trunc('week', $2::date)::date
         AND date < (date_trunc('week', $2::date) + interval '7 days')::date`,
        [req.userId, today]
      ),
      pool.query(
        `SELECT COALESCE(SUM(amount), 0) as total FROM expenses
         WHERE user_id = $1
         AND EXTRACT(YEAR FROM date) = $2 AND EXTRACT(MONTH FROM date) = $3`,
        [req.userId, year, month]
      ),
      pool.query(
        `SELECT COALESCE(SUM(amount), 0) as total FROM investments
         WHERE user_id = $1`,
        [req.userId]
      ),
    ]);

    const highestDay = dailyRes.rows.length > 0 ? dailyRes.rows[0] : null;
    const lowestDay = dailyRes.rows.length > 0 ? dailyRes.rows[dailyRes.rows.length - 1] : null;

    res.json({
      today_earnings: parseFloat(todayRes.rows[0].total),
      week_earnings: parseFloat(weekRes.rows[0].total),
      month_earnings: parseFloat(monthRes.rows[0].total),
      year_earnings: parseFloat(yearRes.rows[0].total),
      avg_daily_earnings: parseFloat(avgRes.rows[0].avg_daily),
      highest_day: highestDay ? { date: highestDay.date, amount: parseFloat(highestDay.total) } : null,
      lowest_day: lowestDay ? { date: lowestDay.date, amount: parseFloat(lowestDay.total) } : null,
      total_month_income: parseFloat(monthRes.rows[0].total),
      today_spent: parseFloat(expTodayRes.rows[0].total),
      week_spent: parseFloat(expWeekRes.rows[0].total),
      month_spent: parseFloat(expMonthRes.rows[0].total),
      total_invested: parseFloat(invRes.rows[0].total),
    });
  } catch (err) {
    console.error('Income dashboard error:', err);
    res.status(500).json({ error: 'Failed to fetch income dashboard' });
  }
};

// ─── Daily Profit View ──────────────────────────────────────────────────────

const getDailyProfitView = async (req, res) => {
  try {
    const year = parseInt(req.query.year) || new Date().getFullYear();
    const month = parseInt(req.query.month) || (new Date().getMonth() + 1);
    const firstDay = `${year}-${String(month).padStart(2, '0')}-01`;

    const result = await pool.query(
      `WITH days AS (
        SELECT d::date as date FROM generate_series($1::date, ($1::date + interval '1 month - 1 day')::date, '1 day') d
      ),
      income AS (
        SELECT date, SUM(amount) as total FROM income_transactions
        WHERE user_id = $2 AND status IN ('received', 'completed')
        AND EXTRACT(YEAR FROM date) = $3 AND EXTRACT(MONTH FROM date) = $4
        GROUP BY date
      ),
      expenses AS (
        SELECT date, SUM(amount) as total FROM expenses
        WHERE user_id = $2
        AND EXTRACT(YEAR FROM date) = $3 AND EXTRACT(MONTH FROM date) = $4
        GROUP BY date
      )
      SELECT
        days.date,
        COALESCE(income.total, 0) as total_income,
        COALESCE(expenses.total, 0) as total_expenses
      FROM days
      LEFT JOIN income ON days.date = income.date
      LEFT JOIN expenses ON days.date = expenses.date
      ORDER BY days.date`,
      [firstDay, req.userId, year, month]
    );

    const days = result.rows.map(row => {
      const totalIncome = parseFloat(row.total_income);
      const totalExpenses = parseFloat(row.total_expenses);
      const netProfit = totalIncome - totalExpenses;
      let status = 'break_even';
      if (netProfit > 0) status = 'profit';
      else if (netProfit < 0) status = 'loss';
      return {
        date: row.date,
        total_income: totalIncome,
        total_expenses: totalExpenses,
        net_profit: netProfit,
        status,
      };
    });

    res.json({ days });
  } catch (err) {
    console.error('Daily profit view error:', err);
    res.status(500).json({ error: 'Failed to fetch daily profit view' });
  }
};

// ─── Analytics ───────────────────────────────────────────────────────────────

const getIncomeAnalytics = async (req, res) => {
  try {
    const year = parseInt(req.query.year) || new Date().getFullYear();

    const [incomeTrendRes, expenseTrendRes, categoryRes] = await Promise.all([
      pool.query(
        `SELECT EXTRACT(MONTH FROM date) as month, SUM(amount) as total
         FROM income_transactions
         WHERE user_id = $1 AND status IN ('received', 'completed') AND EXTRACT(YEAR FROM date) = $2
         GROUP BY month ORDER BY month`,
        [req.userId, year]
      ),
      pool.query(
        `SELECT EXTRACT(MONTH FROM date) as month, SUM(amount) as total
         FROM expenses
         WHERE user_id = $1 AND EXTRACT(YEAR FROM date) = $2
         GROUP BY month ORDER BY month`,
        [req.userId, year]
      ),
      pool.query(
        `SELECT type, SUM(amount) as total, COUNT(*) as count
         FROM income_transactions
         WHERE user_id = $1 AND status IN ('received', 'completed') AND EXTRACT(YEAR FROM date) = $2
         GROUP BY type ORDER BY total DESC`,
        [req.userId, year]
      ),
    ]);

    const monthlyIncomeTrend = incomeTrendRes.rows.map(r => ({
      month: parseInt(r.month),
      total: parseFloat(r.total),
    }));

    const monthlyExpenseTrend = expenseTrendRes.rows.map(r => ({
      month: parseInt(r.month),
      total: parseFloat(r.total),
    }));

    const incomeByMonth = {};
    incomeTrendRes.rows.forEach(r => { incomeByMonth[parseInt(r.month)] = parseFloat(r.total); });
    const expenseByMonth = {};
    expenseTrendRes.rows.forEach(r => { expenseByMonth[parseInt(r.month)] = parseFloat(r.total); });

    const allMonths = new Set([...Object.keys(incomeByMonth).map(Number), ...Object.keys(expenseByMonth).map(Number)]);
    const monthlySavingsTrend = [...allMonths].sort((a, b) => a - b).map(m => ({
      month: m,
      total: (incomeByMonth[m] || 0) - (expenseByMonth[m] || 0),
    }));

    let bestEarningMonth = null;
    let worstEarningMonth = null;
    if (incomeTrendRes.rows.length > 0) {
      const sorted = [...incomeTrendRes.rows].sort((a, b) => parseFloat(b.total) - parseFloat(a.total));
      bestEarningMonth = { month: parseInt(sorted[0].month), total: parseFloat(sorted[0].total) };
      worstEarningMonth = { month: parseInt(sorted[sorted.length - 1].month), total: parseFloat(sorted[sorted.length - 1].total) };
    }

    res.json({
      monthly_income_trend: monthlyIncomeTrend,
      monthly_expense_trend: monthlyExpenseTrend,
      monthly_savings_trend: monthlySavingsTrend,
      best_earning_month: bestEarningMonth,
      worst_earning_month: worstEarningMonth,
      category_breakdown: categoryRes.rows.map(r => ({
        type: r.type,
        total: parseFloat(r.total),
        count: parseInt(r.count),
      })),
    });
  } catch (err) {
    console.error('Income analytics error:', err);
    res.status(500).json({ error: 'Failed to fetch income analytics' });
  }
};

module.exports = {
  autoSyncIncome,
  autoGenerateMissingSalaries,
  getIncomeEntries, addIncomeEntry, deleteIncomeEntry, getIncomeSummary,
  getIncomeProfile, saveIncomeProfile,
  getIncomeSources, addIncomeSource, updateIncomeSource, deleteIncomeSource,
  getSalaryHistory, addSalaryRecord, updateSalaryRecord, deleteSalaryRecord,
  getIncomeTransactions, addIncomeTransaction, updateIncomeTransaction, deleteIncomeTransaction,
  getIncomeDashboard, getDailyProfitView, getIncomeAnalytics,
};
