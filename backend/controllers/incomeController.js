const { pool } = require('../config/database');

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

const _parseNum = v => (v === null || v === undefined) ? 0 : (typeof v === 'number' ? v : parseFloat(v) || 0);

const autoSyncIncome = async (userId) => {
  try {
    const userRes = await pool.query('SELECT income_type, income_details FROM users WHERE id = $1', [userId]);
    if (userRes.rows.length === 0) return;
    const user = userRes.rows[0];
    const incomeType = user.income_type || 'monthly';
    const details = user.income_details || {};

    await pool.query(
      `INSERT INTO income_profiles (user_id, primary_type, updated_at) VALUES ($1, $2, NOW())
       ON CONFLICT (user_id) DO UPDATE SET primary_type = $2, updated_at = NOW()`,
      [userId, incomeType]
    );

    if (incomeType === 'monthly' || incomeType === 'salary') {
      const existing = await pool.query('SELECT id FROM salary_history WHERE user_id = $1 LIMIT 1', [userId]);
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

    const sourceExists = await pool.query('SELECT id FROM income_sources WHERE user_id = $1 AND type = $2 LIMIT 1', [userId, incomeType]);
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

const autoGenerateMissingSalaries = async (userId) => {
  try {
    const salaryRes = await pool.query('SELECT * FROM salary_history WHERE user_id = $1 ORDER BY effective_from ASC', [userId]);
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
        if (active.effective_from <= todayDate) generateDates.push(active.effective_from);
      } else if (freq === 'yearly') {
        const startY = effFrom.getFullYear();
        const startM = effFrom.getMonth() + 1;
        for (let y = startY; y <= curYear; y++) {
          const d = Math.min(creditDay, new Date(y, startM, 0).getDate());
          const dateStr = `${y}-${String(startM).padStart(2, '0')}-${String(d).padStart(2, '0')}`;
          if (dateStr >= active.effective_from && (!effTo || dateStr <= effTo) && dateStr <= todayDate) generateDates.push(dateStr);
        }
      } else if (freq === 'weekly') {
        let d = new Date(effFrom);
        while (d <= now) {
          const dateStr = d.toISOString().split('T')[0];
          if (!effTo || dateStr <= active.effective_to) generateDates.push(dateStr);
          d.setDate(d.getDate() + 7);
        }
      } else {
        let y = effFrom.getFullYear();
        let m = effFrom.getMonth() + 1;
        while (y < curYear || (y === curYear && m <= curMonth)) {
          const monthStart = `${y}-${String(m).padStart(2, '0')}-01`;
          if (monthStart >= active.effective_from && (!effTo || monthStart <= active.effective_to)) {
            const maxDay = new Date(y, m, 0).getDate();
            const d = Math.min(creditDay, maxDay);
            const dateStr = `${y}-${String(m).padStart(2, '0')}-${String(d).padStart(2, '0')}`;
            if (dateStr <= todayDate) generateDates.push(dateStr);
          }
          m++; if (m > 12) { m = 1; y++; }
        }
      }

      for (const dateStr of generateDates) {
        const existing = await pool.query(
          'SELECT id FROM income_transactions WHERE user_id = $1 AND type = $2 AND date = $3 AND source_name = $4 LIMIT 1',
          [userId, 'salary', dateStr, active.employer || 'Salary']
        );
        if (existing.rows.length === 0) {
          await pool.query(
            `INSERT INTO income_transactions (user_id, source_id, amount, type, source_name, date, note, status, is_recurring, payment_method)
             VALUES ($1, NULL, $2, 'salary', $3, $4, $5, 'received', $6, 'Bank Transfer')`,
            [userId, active.amount, active.employer || 'Salary', dateStr, `${freq} salary from ${active.employer || 'Employer'}`, freq !== 'one_time']
          );
        }
      }
    }
  } catch (err) {
    console.error('Auto-generate salaries error:', err.message);
  }
};

// ─── Dashboard ──────────────────────────────────────────────────────────────

const getIncomeDashboard = async (req, res) => {
  try {
    const { year, month } = req.query;
    const l = _localYMD();
    const y = parseInt(year) || l.year;
    const m = parseInt(month) || l.month;

    await autoGenerateMissingSalaries(req.userId);

    const [totalRes, prevMonthRes, sourcesRes, sourceBreakdown, transactionsRes, salaryRes] = await Promise.all([
      pool.query(
        `SELECT COALESCE(SUM(amount),0) as total FROM income_transactions
         WHERE user_id=$1 AND status IN ('received','completed')
         AND EXTRACT(YEAR FROM date)=$2 AND EXTRACT(MONTH FROM date)=$3`,
        [req.userId, y, m]
      ),
      pool.query(
        `SELECT COALESCE(SUM(amount),0) as total FROM income_transactions
         WHERE user_id=$1 AND status IN ('received','completed')
         AND EXTRACT(YEAR FROM date)=$2 AND EXTRACT(MONTH FROM date)=$3`,
        [req.userId, m === 1 ? y - 1 : y, m === 1 ? 12 : m - 1]
      ),
      pool.query('SELECT * FROM income_sources WHERE user_id=$1 AND is_active=true ORDER BY amount DESC', [req.userId]),
      pool.query(
        `SELECT source_name, SUM(amount) as total, COUNT(*) as count
         FROM income_transactions WHERE user_id=$1 AND status IN ('received','completed')
         AND EXTRACT(YEAR FROM date)=$2 AND EXTRACT(MONTH FROM date)=$3
         GROUP BY source_name ORDER BY total DESC`,
        [req.userId, y, m]
      ),
      pool.query(
        `SELECT * FROM income_transactions WHERE user_id=$1 AND status IN ('received','completed')
         AND EXTRACT(YEAR FROM date)=$2 AND EXTRACT(MONTH FROM date)=$3
         ORDER BY date DESC, created_at DESC LIMIT 20`,
        [req.userId, y, m]
      ),
      pool.query(
        'SELECT * FROM salary_history WHERE user_id=$1 ORDER BY effective_from DESC LIMIT 1',
        [req.userId]
      ),
    ]);

    const totalIncome = _parseNum(totalRes.rows[0].total);
    const prevMonthIncome = _parseNum(prevMonthRes.rows[0].total);
    const growth = prevMonthIncome > 0 ? ((totalIncome - prevMonthIncome) / prevMonthIncome) * 100 : 0;

    // Source breakdown with percentages
    const sourceMap = {};
    for (const s of sourceBreakdown.rows) {
      const name = s.source_name || 'Other';
      sourceMap[name] = { name, total: _parseNum(s.total), count: parseInt(s.count), percentage: 0 };
    }
    for (const key of Object.keys(sourceMap)) {
      sourceMap[key].percentage = totalIncome > 0 ? (sourceMap[key].total / totalIncome) * 100 : 0;
    }

    // Quick stats
    let highestSource = null, mostConsistent = null, fastestGrowing = null, lowestPerforming = null;
    if (Object.keys(sourceMap).length > 0) {
      const sorted = Object.values(sourceMap).sort((a, b) => b.total - a.total);
      highestSource = sorted[0];
      lowestPerforming = sorted[sorted.length - 1];

      // Get recent months for growth comparison
      const prevMonthSources = await pool.query(
        `SELECT source_name, SUM(amount) as total FROM income_transactions
         WHERE user_id=$1 AND status IN ('received','completed')
         AND EXTRACT(YEAR FROM date)=$2 AND EXTRACT(MONTH FROM date)=$3
         GROUP BY source_name ORDER BY total DESC`,
        [req.userId, m === 1 ? y - 1 : y, m === 1 ? 12 : m - 1]
      );
      const prevMap = {};
      for (const s of prevMonthSources.rows) prevMap[s.source_name] = _parseNum(s.total);

      let bestGrowth = -Infinity, bestGrowthSource = null;
      for (const s of sorted) {
        const prev = prevMap[s.name] || 0;
        const g = prev > 0 ? ((s.total - prev) / prev) * 100 : (s.total > 0 ? 100 : 0);
        if (g > bestGrowth) { bestGrowth = g; bestGrowthSource = s; }
      }
      fastestGrowing = bestGrowthSource;

      // Most consistent: source with transactions in most months
      const consistencyRes = await pool.query(
        `SELECT source_name, COUNT(DISTINCT EXTRACT(YEAR FROM date) || '-' || EXTRACT(MONTH FROM date)) as months_active
         FROM income_transactions WHERE user_id=$1 AND status IN ('received','completed')
         GROUP BY source_name ORDER BY months_active DESC LIMIT 1`,
        [req.userId]
      );
      if (consistencyRes.rows.length > 0) {
        mostConsistent = sourceMap[consistencyRes.rows[0].source_name] || null;
      }
    }

    // Stability score (0-100)
    const numSources = Object.keys(sourceMap).length;
    const sourceDiversity = Math.min(numSources / 5, 1) * 30;
    const recurringPct = sourceBreakdown.rows.filter(s => _parseNum(s.total) > 0).length > 0
      ? Math.min((sourceBreakdown.rows.filter(s => _parseNum(s.total) > 0).length / Math.max(numSources, 1)) * 30, 30) : 0;
    const growthScore = growth >= 0 ? Math.min(growth / 2, 20) : Math.max(20 + growth, 0);
    const consistencyScore = totalIncome > 0 ? Math.min((_parseNum(transactionsRes.rows.length) / 30) * 20, 20) : 0;
    const stabilityScore = Math.round(sourceDiversity + recurringPct + growthScore + consistencyScore);

    let stabilityLabel = 'Needs Improvement';
    if (stabilityScore >= 75) stabilityLabel = 'Excellent';
    else if (stabilityScore >= 50) stabilityLabel = 'Good';

    // Current salary info
    const currentSalary = salaryRes.rows.length > 0 ? salaryRes.rows[0] : null;

    // Year income comparison
    const yearIncomeRes = await pool.query(
      `SELECT COALESCE(SUM(amount),0) as total FROM income_transactions
       WHERE user_id=$1 AND status IN ('received','completed') AND EXTRACT(YEAR FROM date)=$2`,
      [req.userId, y]
    );
    const yearIncome = _parseNum(yearIncomeRes.rows[0].total);

    // Monthly expenses (for net calculation)
    const monthExpRes = await pool.query(
      `SELECT COALESCE(SUM(amount),0) as total FROM expenses
       WHERE user_id=$1 AND EXTRACT(YEAR FROM date)=$2 AND EXTRACT(MONTH FROM date)=$3`,
      [req.userId, y, m]
    );
    const monthExpenses = _parseNum(monthExpRes.rows[0].total);

    // Also get today/week data for backward compatibility with home dashboard
    const todayLocal = _todayLocal();
    const [todayRes, weekRes, invRes] = await Promise.all([
      pool.query(
        `SELECT COALESCE(SUM(amount),0) as total FROM income_transactions
         WHERE user_id=$1 AND date=$2 AND status IN ('received','completed')`,
        [req.userId, todayLocal]
      ),
      pool.query(
        `SELECT COALESCE(SUM(amount),0) as total FROM income_transactions
         WHERE user_id=$1 AND status IN ('received','completed')
         AND date >= date_trunc('week', $2::date)::date
         AND date < (date_trunc('week', $2::date) + interval '7 days')::date`,
        [req.userId, todayLocal]
      ),
      pool.query(
        `SELECT COALESCE(SUM(amount),0) as total FROM investments WHERE user_id=$1`,
        [req.userId]
      ),
    ]);
    const todayEarnings = _parseNum(todayRes.rows[0].total);
    const weekEarnings = _parseNum(weekRes.rows[0].total);
    const totalInvested = _parseNum(invRes.rows[0].total);

    res.json({
      total_income: totalIncome,
      previous_month_income: prevMonthIncome,
      growth_percentage: Math.round(growth * 100) / 100,
      year_income: yearIncome,
      month_expenses: monthExpenses,
      net_savings: totalIncome - monthExpenses,
      source_breakdown: Object.values(sourceMap).sort((a, b) => b.total - a.total),
      quick_stats: {
        highest_source: highestSource,
        most_consistent_source: mostConsistent,
        fastest_growing_source: fastestGrowing,
        lowest_performing_source: lowestPerforming,
      },
      stability_score: {
        score: stabilityScore,
        label: stabilityLabel,
        factors: {
          source_diversity: Math.round(sourceDiversity),
          recurring_income_percentage: Math.round(recurringPct),
          growth_rate: Math.round(growthScore),
          consistency: Math.round(consistencyScore),
        },
      },
      current_salary: currentSalary,
      recent_transactions: transactionsRes.rows,
      source_count: numSources,
      // Legacy fields for backward compatibility
      today_earnings: todayEarnings,
      week_earnings: weekEarnings,
      month_earnings: totalIncome,
      year_earnings: yearIncome,
      today_spent: 0,
      week_spent: 0,
      month_spent: monthExpenses,
      total_invested: totalInvested,
      avg_daily_earnings: totalIncome > 0 ? totalIncome / 30 : 0,
      highest_day: null,
      lowest_day: null,
    });
  } catch (err) {
    console.error('Income dashboard error:', err);
    res.status(500).json({ error: 'Failed to fetch income dashboard' });
  }
};

// ─── Income Sources (enhanced) ──────────────────────────────────────────────

const getIncomeSources = async (req, res) => {
  try {
    const result = await pool.query(
      `SELECT isrc.*,
        COALESCE(SUM(it.amount), 0) as monthly_earnings,
        (SELECT COALESCE(SUM(amount),0) FROM income_transactions
         WHERE user_id=$1 AND source_name=isrc.name AND status IN ('received','completed')
         AND EXTRACT(YEAR FROM date)=EXTRACT(YEAR FROM CURRENT_DATE)) as yearly_earnings
       FROM income_sources isrc
       LEFT JOIN income_transactions it ON it.user_id=isrc.user_id AND it.source_name=isrc.name
        AND it.status IN ('received','completed')
        AND EXTRACT(YEAR FROM it.date)=EXTRACT(YEAR FROM CURRENT_DATE)
        AND EXTRACT(MONTH FROM it.date)=EXTRACT(MONTH FROM CURRENT_DATE)
       WHERE isrc.user_id=$1
       GROUP BY isrc.id, isrc.name, isrc.type, isrc.amount, isrc.frequency, isrc.is_active,
         isrc.description, isrc.start_date, isrc.expected_amount, isrc.updated_at, isrc.created_at
       ORDER BY monthly_earnings DESC, isrc.created_at DESC`,
      [req.userId]
    );

    const sources = result.rows.map(s => ({
      ...s,
      monthly_earnings: _parseNum(s.monthly_earnings),
      yearly_earnings: _parseNum(s.yearly_earnings),
      growth: s.amount > 0 ? ((_parseNum(s.monthly_earnings) - _parseNum(s.amount)) / _parseNum(s.amount)) * 100 : 0,
      last_updated: s.updated_at,
    }));

    res.json({ sources });
  } catch (err) {
    console.error('Get income sources error:', err);
    res.status(500).json({ error: 'Failed to fetch income sources' });
  }
};

const addIncomeSource = async (req, res) => {
  try {
    const { name, type, amount, frequency, is_active, description, start_date, expected_amount } = req.body;
    if (!name || !type) return res.status(400).json({ error: 'Name and type required' });
    const result = await pool.query(
      `INSERT INTO income_sources (user_id, name, type, amount, frequency, is_active, description, start_date, expected_amount)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9) RETURNING *`,
      [req.userId, name, type, amount || 0, frequency || 'monthly', is_active !== false, description || null, start_date || null, expected_amount || 0]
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
    const { name, type, amount, frequency, is_active, description, start_date, expected_amount } = req.body;
    const result = await pool.query(
      `UPDATE income_sources SET
        name=COALESCE($1,name), type=COALESCE($2,type), amount=COALESCE($3,amount),
        frequency=COALESCE($4,frequency), is_active=COALESCE($5,is_active),
        description=COALESCE($6,description), start_date=COALESCE($7,start_date),
        expected_amount=COALESCE($8,expected_amount), updated_at=NOW()
       WHERE id=$9 AND user_id=$10 RETURNING *`,
      [name, type, amount, frequency, is_active, description, start_date ? start_date.split('T')[0] : null, expected_amount, id, req.userId]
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
    const result = await pool.query('DELETE FROM income_sources WHERE id=$1 AND user_id=$2 RETURNING id', [id, req.userId]);
    if (result.rows.length === 0) return res.status(404).json({ error: 'Income source not found' });
    res.json({ message: 'Income source deleted' });
  } catch (err) {
    console.error('Delete income source error:', err);
    res.status(500).json({ error: 'Failed to delete income source' });
  }
};

// ─── Income Transactions (enhanced) ─────────────────────────────────────────

const getIncomeTransactions = async (req, res) => {
  try {
    const { year, month, type, limit, start_date, end_date, source_name, sort, search, page } = req.query;
    let sql = 'SELECT it.*, COALESCE(fm.name, it.beneficiary) as beneficiary_name FROM income_transactions it LEFT JOIN family_members fm ON fm.id::text = it.beneficiary WHERE it.user_id=$1';
    const params = [req.userId];
    let idx = 2;

    if (start_date && end_date) {
      sql += ` AND it.date >= $${idx} AND it.date <= $${idx+1}`;
      params.push(start_date, end_date); idx += 2;
    } else if (year && month) {
      sql += ` AND EXTRACT(YEAR FROM it.date)=$${idx} AND EXTRACT(MONTH FROM it.date)=$${idx+1}`;
      params.push(year, month); idx += 2;
    } else if (year) {
      sql += ` AND EXTRACT(YEAR FROM it.date)=$${idx}`;
      params.push(year); idx++;
    }
    if (type) { sql += ` AND it.type=$${idx}`; params.push(type); idx++; }
    if (source_name) { sql += ` AND it.source_name=$${idx}`; params.push(source_name); idx++; }
    if (search) { sql += ` AND (it.source_name ILIKE $${idx} OR it.note ILIKE $${idx} OR it.description ILIKE $${idx})`; params.push(`%${search}%`); idx++; }

    const sortField = sort === 'amount_asc' ? 'amount ASC' : sort === 'amount_desc' ? 'amount DESC' : 'date DESC, it.created_at DESC';
    sql += ` ORDER BY ${sortField}`;

    if (limit) { sql += ` LIMIT $${idx}`; params.push(parseInt(limit)); idx++; }
    const offset = page ? (parseInt(page) - 1) * (parseInt(limit) || 50) : 0;
    if (offset > 0) { sql += ` OFFSET $${idx}`; params.push(offset); }

    const result = await pool.query(sql, params);
    res.json({ transactions: result.rows });
  } catch (err) {
    console.error('Get income transactions error:', err);
    res.status(500).json({ error: 'Failed to fetch income transactions' });
  }
};

const addIncomeTransaction = async (req, res) => {
  try {
    const { source_id, amount, type, source_name, date, note, status, is_recurring, payment_method, description, beneficiary } = req.body;
    if (!amount) return res.status(400).json({ error: 'Amount required' });
    const result = await pool.query(
      `INSERT INTO income_transactions (user_id, source_id, amount, type, source_name, date, note, status, is_recurring, payment_method, description, beneficiary)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12) RETURNING *`,
      [req.userId, source_id || null, amount, type || 'custom', source_name || type || 'Income',
       date ? date.split('T')[0] : _todayLocal(), note || null, status || 'received', is_recurring || false,
       payment_method || 'Bank Transfer', description || null, beneficiary || 'Self']
    );

    // Update monthly metrics for this source
    const d = new Date(result.rows[0].date);
    const txYear = d.getFullYear();
    const txMonth = d.getMonth() + 1;
    const sourceName = result.rows[0].source_name;
    const sourceRes = await pool.query('SELECT id FROM income_sources WHERE user_id=$1 AND name=$2 LIMIT 1', [req.userId, sourceName]);
    if (sourceRes.rows.length > 0) {
      await pool.query(
        `INSERT INTO income_source_metrics (user_id, source_id, month, year, amount)
         VALUES ($1, $2, $3, $4, $5)
         ON CONFLICT (source_id, month, year) DO UPDATE SET
           amount = income_source_metrics.amount + $5, updated_at = NOW()`,
        [req.userId, sourceRes.rows[0].id, txMonth, txYear, _parseNum(amount)]
      );
    }

    res.status(201).json({ transaction: result.rows[0] });
  } catch (err) {
    console.error('Add income transaction error:', err);
    res.status(500).json({ error: 'Failed to add income transaction' });
  }
};

const updateIncomeTransaction = async (req, res) => {
  try {
    const { id } = req.params;
    const { amount, type, source_name, date, note, status, is_recurring, payment_method, description, beneficiary } = req.body;
    const result = await pool.query(
      `UPDATE income_transactions SET
        amount=COALESCE($1,amount), type=COALESCE($2,type), source_name=COALESCE($3,source_name),
        date=COALESCE($4,date), note=COALESCE($5,note), status=COALESCE($6,status),
        is_recurring=COALESCE($7,is_recurring), payment_method=COALESCE($8,payment_method),
        description=COALESCE($9,description), beneficiary=COALESCE($10,beneficiary)
       WHERE id=$11 AND user_id=$12 RETURNING *`,
      [amount, type, source_name, date ? date.split('T')[0] : null, note, status, is_recurring, payment_method, description, beneficiary, id, req.userId]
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
    const result = await pool.query('DELETE FROM income_transactions WHERE id=$1 AND user_id=$2 RETURNING id', [id, req.userId]);
    if (result.rows.length === 0) return res.status(404).json({ error: 'Income transaction not found' });
    res.json({ message: 'Income transaction deleted' });
  } catch (err) {
    console.error('Delete income transaction error:', err);
    res.status(500).json({ error: 'Failed to delete income transaction' });
  }
};

// ─── Salary History (enhanced) ──────────────────────────────────────────────

const getSalaryHistory = async (req, res) => {
  try {
    const [records, promotions] = await Promise.all([
      pool.query('SELECT * FROM salary_history WHERE user_id=$1 ORDER BY effective_from DESC', [req.userId]),
      pool.query('SELECT * FROM promotion_history WHERE user_id=$1 ORDER BY promotion_date DESC', [req.userId]),
    ]);

    const salaryRecords = records.rows.map(r => ({
      ...r,
      amount: _parseNum(r.amount),
    }));

    // Calculate growth
    let salaryGrowth = 0;
    if (salaryRecords.length >= 2) {
      const first = salaryRecords[salaryRecords.length - 1];
      const last = salaryRecords[0];
      salaryGrowth = first.amount > 0 ? ((last.amount - first.amount) / first.amount) * 100 : 0;
    }

    const highest = salaryRecords.length > 0 ? Math.max(...salaryRecords.map(r => r.amount)) : 0;
    const avg = salaryRecords.length > 0 ? salaryRecords.reduce((s, r) => s + r.amount, 0) / salaryRecords.length : 0;

    res.json({
      records: salaryRecords,
      promotions: promotions.rows,
      salary_growth: Math.round(salaryGrowth * 100) / 100,
      highest_salary: highest,
      average_salary: Math.round(avg * 100) / 100,
      salary_trend: salaryRecords.reverse().map(r => ({
        year: new Date(r.effective_from).getFullYear(),
        amount: r.amount,
        employer: r.employer,
      })),
    });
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

    const prevRes = await pool.query("SELECT id, effective_from, salary_credit_day FROM salary_history WHERE user_id=$1 AND is_current=true LIMIT 1", [req.userId]);
    await pool.query('UPDATE salary_history SET is_current=false WHERE user_id=$1', [req.userId]);

    if (prevRes.rows.length > 0) {
      const prevDate = new Date(prevRes.rows[0].effective_from);
      const newDate = new Date(effDate);
      if (newDate > prevDate) {
        const dayBefore = new Date(newDate);
        dayBefore.setDate(dayBefore.getDate() - 1);
        await pool.query('UPDATE salary_history SET effective_to=$1 WHERE id=$2', [dayBefore.toISOString().split('T')[0], prevRes.rows[0].id]);
      }
    }

    const creditDay = salary_credit_day || (prevRes.rows.length > 0 ? prevRes.rows[0].salary_credit_day : 1);
    const result = await pool.query(
      `INSERT INTO salary_history (user_id, amount, employer, effective_from, is_current, salary_credit_day, frequency)
       VALUES ($1, $2, $3, $4, true, $5, $6) RETURNING *`,
      [req.userId, amount, employer, effDate, creditDay, freq]
    );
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
        amount=COALESCE($1,amount), employer=COALESCE($2,employer),
        effective_from=COALESCE($3,effective_from), salary_credit_day=COALESCE($4,salary_credit_day),
        frequency=COALESCE($5,frequency)
       WHERE id=$6 AND user_id=$7 RETURNING *`,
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
    const result = await pool.query('DELETE FROM salary_history WHERE id=$1 AND user_id=$2 RETURNING id', [id, req.userId]);
    if (result.rows.length === 0) return res.status(404).json({ error: 'Salary record not found' });
    res.json({ message: 'Salary record deleted' });
  } catch (err) {
    console.error('Delete salary record error:', err);
    res.status(500).json({ error: 'Failed to delete salary record' });
  }
};

// ─── Promotions ─────────────────────────────────────────────────────────────

const addPromotionRecord = async (req, res) => {
  try {
    const { company, designation, salary_before, salary_after, promotion_date, notes } = req.body;
    if (!company || !designation || !salary_after) return res.status(400).json({ error: 'Company, designation, and salary_after required' });
    const result = await pool.query(
      `INSERT INTO promotion_history (user_id, company, designation, salary_before, salary_after, promotion_date, notes)
       VALUES ($1, $2, $3, $4, $5, $6, $7) RETURNING *`,
      [req.userId, company, designation, salary_before || 0, salary_after, promotion_date ? promotion_date.split('T')[0] : _todayLocal(), notes || null]
    );
    res.status(201).json({ promotion: result.rows[0] });
  } catch (err) {
    console.error('Add promotion record error:', err);
    res.status(500).json({ error: 'Failed to add promotion record' });
  }
};

const deletePromotionRecord = async (req, res) => {
  try {
    const { id } = req.params;
    const result = await pool.query('DELETE FROM promotion_history WHERE id=$1 AND user_id=$2 RETURNING id', [id, req.userId]);
    if (result.rows.length === 0) return res.status(404).json({ error: 'Promotion not found' });
    res.json({ message: 'Promotion deleted' });
  } catch (err) {
    console.error('Delete promotion error:', err);
    res.status(500).json({ error: 'Failed to delete promotion' });
  }
};

// ─── Analytics ──────────────────────────────────────────────────────────────

const getIncomeAnalytics = async (req, res) => {
  try {
    const year = parseInt(req.query.year) || new Date().getFullYear();

    // Monthly trend (last 12 months)
    const monthlyTrendRes = await pool.query(
      `SELECT EXTRACT(YEAR FROM date) as year, EXTRACT(MONTH FROM date) as month, SUM(amount) as total
       FROM income_transactions WHERE user_id=$1 AND status IN ('received','completed')
       AND date >= (CURRENT_DATE - INTERVAL '12 months')
       GROUP BY year, month ORDER BY year, month`,
      [req.userId]
    );

    // Yearly trend (last 5 years)
    const yearlyTrendRes = await pool.query(
      `SELECT EXTRACT(YEAR FROM date) as year, SUM(amount) as total
       FROM income_transactions WHERE user_id=$1 AND status IN ('received','completed')
       AND EXTRACT(YEAR FROM date) >= $2
       GROUP BY year ORDER BY year`,
      [req.userId, year - 4]
    );

    // Source breakdown this year
    const categoryRes = await pool.query(
      `SELECT source_name, SUM(amount) as total, COUNT(*) as count
       FROM income_transactions WHERE user_id=$1 AND status IN ('received','completed')
       AND EXTRACT(YEAR FROM date)=$2
       GROUP BY source_name ORDER BY total DESC`,
      [req.userId, year]
    );

    // Current vs previous month growth
    const l = _localYMD();
    const curMonthRes = await pool.query(
      `SELECT COALESCE(SUM(amount),0) as total FROM income_transactions
       WHERE user_id=$1 AND status IN ('received','completed')
       AND EXTRACT(YEAR FROM date)=$2 AND EXTRACT(MONTH FROM date)=$3`,
      [req.userId, l.year, l.month]
    );
    const prevMonthRes = await pool.query(
      `SELECT COALESCE(SUM(amount),0) as total FROM income_transactions
       WHERE user_id=$1 AND status IN ('received','completed')
       AND EXTRACT(YEAR FROM date)=$2 AND EXTRACT(MONTH FROM date)=$3`,
      [req.userId, l.month === 1 ? l.year - 1 : l.year, l.month === 1 ? 12 : l.month - 1]
    );
    const currentMonth = _parseNum(curMonthRes.rows[0].total);
    const previousMonth = _parseNum(prevMonthRes.rows[0].total);
    const growthAmt = currentMonth - previousMonth;
    const growthPct = previousMonth > 0 ? (growthAmt / previousMonth) * 100 : 0;

    // Source performance ranking
    const sourcePerformance = [];
    for (const s of categoryRes.rows) {
      const name = s.source_name;

      // Get monthly data for this source (last 6 months)
      const sourceMonthly = await pool.query(
        `SELECT EXTRACT(MONTH FROM date) as month, SUM(amount) as total
         FROM income_transactions WHERE user_id=$1 AND source_name=$2 AND status IN ('received','completed')
         AND date >= (CURRENT_DATE - INTERVAL '6 months')
         GROUP BY month ORDER BY month`,
        [req.userId, name]
      );

      // Calculate growth
      const amounts = sourceMonthly.rows.map(r => _parseNum(r.total));
      const sourceGrowth = amounts.length >= 2 ? ((amounts[amounts.length - 1] - amounts[0]) / (amounts[0] || 1)) * 100 : 0;

      // Consistency (std dev of monthly amounts)
      const avg = amounts.length > 0 ? amounts.reduce((a, b) => a + b, 0) / amounts.length : 0;
      const variance = amounts.length > 0 ? amounts.reduce((sum, a) => sum + Math.pow(a - avg, 2), 0) / amounts.length : 0;
      const consistency = avg > 0 ? Math.max(0, 100 - Math.sqrt(variance) / avg * 50) : 0;

      // Contribution percentage
      const totalThisYear = _parseNum(categoryRes.rows.reduce((s, r) => s + _parseNum(r.total), 0));
      const contribution = totalThisYear > 0 ? (_parseNum(s.total) / totalThisYear) * 100 : 0;

      sourcePerformance.push({
        name,
        total: _parseNum(s.total),
        count: parseInt(s.count),
        growth: Math.round(sourceGrowth * 100) / 100,
        consistency: Math.round(Math.min(consistency, 100) * 100) / 100,
        contribution: Math.round(contribution * 100) / 100,
        monthly_trend: sourceMonthly.rows.map(r => ({ month: parseInt(r.month), total: _parseNum(r.total) })),
      });
    }

    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    const monthlyTrend = monthlyTrendRes.rows.map(r => ({
      month: parseInt(r.month), year: parseInt(r.year), total: _parseNum(r.total),
      label: `${months[parseInt(r.month) - 1]} ${r.year}`,
    }));
    const yearlyTrend = yearlyTrendRes.rows.map(r => ({ year: parseInt(r.year), total: _parseNum(r.total) }));
    const sourcePie = categoryRes.rows.map(s => ({ name: s.source_name, total: _parseNum(s.total), count: parseInt(s.count) }));

    res.json({
      monthly_trend: monthlyTrend,
      yearly_trend: yearlyTrend,
      source_breakdown: sourcePie,
      source_performance: sourcePerformance.sort((a, b) => b.total - a.total),
      growth_analysis: {
        current_month: currentMonth,
        previous_month: previousMonth,
        difference: growthAmt,
        growth_percentage: Math.round(growthPct * 100) / 100,
        is_positive: growthAmt >= 0,
      },
    });
  } catch (err) {
    console.error('Income analytics error:', err);
    res.status(500).json({ error: 'Failed to fetch income analytics' });
  }
};

// ─── Forecasting ────────────────────────────────────────────────────────────

const getIncomeForecast = async (req, res) => {
  try {
    const l = _localYMD();

    // Get last 12 months of income data
    const monthlyData = await pool.query(
      `SELECT EXTRACT(YEAR FROM date) as year, EXTRACT(MONTH FROM date) as month, SUM(amount) as total
       FROM income_transactions WHERE user_id=$1 AND status IN ('received','completed')
       AND date >= (CURRENT_DATE - INTERVAL '12 months')
       GROUP BY year, month ORDER BY year, month`,
      [req.userId]
    );

    const amounts = monthlyData.rows.map(r => _parseNum(r.total));
    if (amounts.length < 2) {
      return res.json({
        forecasts: [],
        next_month: { expected: 0, confidence: 0 },
        three_month: { expected: 0, confidence: 0 },
        six_month: { expected: 0, confidence: 0 },
        one_year: { expected: 0, confidence: 0 },
        insights: ['Not enough data to generate forecasts. Add more income transactions.'],
      });
    }

    // Simple linear regression forecasting
    const n = amounts.length;
    const xMean = (n - 1) / 2;
    const yMean = amounts.reduce((s, v) => s + v, 0) / n;
    let num = 0, den = 0;
    for (let i = 0; i < n; i++) {
      num += (i - xMean) * (amounts[i] - yMean);
      den += (i - xMean) * (i - xMean);
    }
    const slope = den > 0 ? num / den : 0;
    const intercept = yMean - slope * xMean;

    // Calculate confidence based on R-squared
    const ssRes = amounts.reduce((s, v) => s + Math.pow(v - (intercept + slope * amounts.indexOf(v)), 2), 0);
    const ssTot = amounts.reduce((s, v) => s + Math.pow(v - yMean, 2), 0);
    const rSquared = ssTot > 0 ? 1 - ssRes / ssTot : 0;
    const confidence = Math.max(0, Math.min(100, rSquared * 100));

    // Generate forecasts
    const nextMonth = intercept + slope * n;
    const threeMonth = intercept + slope * (n + 3);
    const sixMonth = intercept + slope * (n + 6);
    const oneYear = intercept + slope * (n + 12);

    const forecastMonths = [
      { period: 'next_month', label: 'Next Month', expected: Math.max(0, nextMonth), months_ahead: 1 },
      { period: 'three_month', label: '3 Month Projection', expected: Math.max(0, threeMonth), months_ahead: 3 },
      { period: 'six_month', label: '6 Month Projection', expected: Math.max(0, sixMonth), months_ahead: 6 },
      { period: 'one_year', label: '1 Year Projection', expected: Math.max(0, oneYear), months_ahead: 12 },
    ];

    // Generate insights
    const insights = [];
    const totalIncome = amounts[amounts.length - 1] || 0;
    const avgIncome = yMean;

    // Source contribution insights
    const sourceContrib = await pool.query(
      `SELECT source_name, SUM(amount) as total FROM income_transactions
       WHERE user_id=$1 AND status IN ('received','completed')
       AND EXTRACT(YEAR FROM date)=$2
       GROUP BY source_name ORDER BY total DESC`,
      [req.userId, l.year]
    );
    const totalYear = sourceContrib.rows.reduce((s, r) => s + _parseNum(r.total), 0);
    for (const s of sourceContrib.rows.slice(0, 3)) {
      const pct = totalYear > 0 ? (_parseNum(s.total) / totalYear) * 100 : 0;
      insights.push({ type: 'contribution', message: `${s.source_name} contributes ${Math.round(pct)}% of your income.` });
    }

    // Growth insights
    if (sourceContrib.rows.length >= 2) {
      // Check for fast growing sources
      for (const s of sourceContrib.rows.slice(0, 5)) {
        const prevYear = await pool.query(
          `SELECT COALESCE(SUM(amount),0) as total FROM income_transactions
           WHERE user_id=$1 AND source_name=$2 AND status IN ('received','completed')
           AND EXTRACT(YEAR FROM date)=$3`,
          [req.userId, s.source_name, l.year - 1]
        );
        const prevTotal = _parseNum(prevYear.rows[0].total);
        if (prevTotal > 0) {
          const sGrowth = ((_parseNum(s.total) - prevTotal) / prevTotal) * 100;
          if (sGrowth >= 20) insights.push({ type: 'growth', message: `${s.source_name} income is growing rapidly (${Math.round(sGrowth)}%).` });
          else if (sGrowth <= -5) insights.push({ type: 'decline', message: `${s.source_name} income dropped ${Math.round(Math.abs(sGrowth))}%.` });
        }
      }
    }

    // Forecast insight
    if (nextMonth > totalIncome) {
      insights.push({ type: 'forecast', message: `You may cross ₹${Math.round(nextMonth / 1000)}K/month within 1 month.` });
    } else if (oneYear > totalIncome && slope > 0) {
      const monthsToCross = Math.ceil((totalIncome * 1.5 - intercept) / slope) - n;
      if (monthsToCross > 0 && monthsToCross < 24) {
        insights.push({ type: 'forecast', message: `You may cross ₹${Math.round(totalIncome * 1.5 / 1000)}K/month within ${monthsToCross} months.` });
      }
    }

    // Diversification insight
    const numSources = sourceContrib.rows.length;
    if (numSources >= 4) insights.push({ type: 'diversity', message: `You have ${numSources} active income streams. Income diversification score is excellent.` });
    else if (numSources >= 2) insights.push({ type: 'diversity', message: `You have ${numSources} active income streams. Consider adding more sources.` });

    // Stability insight
    if (amounts.length >= 6) {
      const recentAvg = amounts.slice(-3).reduce((s, v) => s + v, 0) / 3;
      const olderAvg = amounts.slice(-6, -3).reduce((s, v) => s + v, 0) / 3;
      if (recentAvg > olderAvg * 1.1) insights.push({ type: 'stability', message: 'Your income is consistently growing. Financial stability is improving.' });
    }

    res.json({
      forecasts: forecastMonths,
      next_month: { expected: Math.max(0, Math.round(nextMonth)), confidence: Math.round(confidence) },
      three_month: { expected: Math.max(0, Math.round(threeMonth)), confidence: Math.round(confidence * 0.9) },
      six_month: { expected: Math.max(0, Math.round(sixMonth)), confidence: Math.round(confidence * 0.75) },
      one_year: { expected: Math.max(0, Math.round(oneYear)), confidence: Math.round(confidence * 0.5) },
      insights,
      trend_data: monthlyData.rows.map(r => ({ year: parseInt(r.year), month: parseInt(r.month), total: _parseNum(r.total) })),
    });
  } catch (err) {
    console.error('Income forecast error:', err);
    res.status(500).json({ error: 'Failed to fetch income forecast' });
  }
};

// ─── Reports Data ───────────────────────────────────────────────────────────

const getIncomeReports = async (req, res) => {
  try {
    const { year, month, start_date, end_date, type } = req.query;
    const l = _localYMD();
    const y = parseInt(year) || l.year;
    const m = parseInt(month) || l.month;

    let dateFilter;
    let dateParams;
    if (start_date && end_date) {
      dateFilter = 'date >= $2 AND date <= $3';
      dateParams = [req.userId, start_date, end_date];
    } else if (type === 'yearly') {
      dateFilter = 'EXTRACT(YEAR FROM date) = $2';
      dateParams = [req.userId, y];
    } else {
      dateFilter = 'EXTRACT(YEAR FROM date) = $2 AND EXTRACT(MONTH FROM date) = $3';
      dateParams = [req.userId, y, m];
    }

    const [transactions, sourceSummary, monthlySummary, yearlySummary, salaryInfo] = await Promise.all([
      pool.query(
        `SELECT * FROM income_transactions WHERE user_id=$1 AND status IN ('received','completed')
         AND ${dateFilter} ORDER BY date DESC`,
        dateParams
      ),
      pool.query(
        `SELECT source_name, SUM(amount) as total, COUNT(*) as count
         FROM income_transactions WHERE user_id=$1 AND status IN ('received','completed')
         AND ${dateFilter} GROUP BY source_name ORDER BY total DESC`,
        dateParams
      ),
      pool.query(
        `SELECT EXTRACT(MONTH FROM date) as month, SUM(amount) as total
         FROM income_transactions WHERE user_id=$1 AND status IN ('received','completed')
         AND EXTRACT(YEAR FROM date)=$2 GROUP BY month ORDER BY month`,
        [req.userId, y]
      ),
      pool.query(
        `SELECT EXTRACT(YEAR FROM date) as year, SUM(amount) as total
         FROM income_transactions WHERE user_id=$1 AND status IN ('received','completed')
         AND EXTRACT(YEAR FROM date) >= $2 GROUP BY year ORDER BY year`,
        [req.userId, y - 4]
      ),
      pool.query(
        'SELECT * FROM salary_history WHERE user_id=$1 AND is_current=true LIMIT 1',
        [req.userId]
      ),
    ]);

    const totalIncome = transactions.rows.reduce((s, r) => s + _parseNum(r.amount), 0);
    const sourcePie = sourceSummary.rows.map(r => ({
      name: r.source_name, total: _parseNum(r.total),
      percentage: totalIncome > 0 ? (_parseNum(r.total) / totalIncome) * 100 : 0,
    }));
    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    const monthlyData = monthlySummary.rows.map(r => ({
      month: parseInt(r.month), label: months[parseInt(r.month) - 1], total: _parseNum(r.total),
    }));
    const yearlyData = yearlySummary.rows.map(r => ({ year: parseInt(r.year), total: _parseNum(r.total) }));

    // Growth analysis
    let growthPct = 0;
    if (monthlyData.length >= 2) {
      const last = monthlyData[monthlyData.length - 1].total;
      const prev = monthlyData[monthlyData.length - 2].total;
      growthPct = prev > 0 ? ((last - prev) / prev) * 100 : 0;
    }

    res.json({
      summary: {
        total_income: totalIncome,
        transaction_count: transactions.rows.length,
        source_count: sourceSummary.rows.length,
        growth_percentage: Math.round(growthPct * 100) / 100,
        period: type === 'yearly' ? `${y}` : `${months[m - 1]} ${y}`,
      },
      sources: sourcePie,
      transactions: transactions.rows,
      monthly_trend: monthlyData,
      yearly_trend: yearlyData,
      current_salary: salaryInfo.rows[0] || null,
      ai_observations: [
        `Total income for this period: ₹${Math.round(totalIncome).toLocaleString()}`,
        `You have ${sourceSummary.rows.length} income source(s) active.`,
        sourcePie.length > 0 ? `${sourcePie[0].name} contributes ${Math.round(sourcePie[0].percentage)}% of income.` : '',
        growthPct >= 0 ? `Income grew by ${Math.round(growthPct)}% compared to previous period.` : `Income declined by ${Math.round(Math.abs(growthPct))}% compared to previous period.`,
      ].filter(Boolean),
    });
  } catch (err) {
    console.error('Income reports error:', err);
    res.status(500).json({ error: 'Failed to fetch income reports' });
  }
};

// ─── AI Income Insights ─────────────────────────────────────────────────────

const getIncomeInsights = async (req, res) => {
  try {
    const l = _localYMD();
    const insights = [];

    // Source contribution insights
    const sourceData = await pool.query(
      `SELECT source_name, COALESCE(SUM(amount),0) as total
       FROM income_transactions WHERE user_id=$1 AND status IN ('received','completed')
       AND EXTRACT(YEAR FROM date)=$2 GROUP BY source_name ORDER BY total DESC`,
      [req.userId, l.year]
    );
    const totalYear = sourceData.rows.reduce((s, r) => s + _parseNum(r.total), 0);

    for (const s of sourceData.rows) {
      const pct = totalYear > 0 ? (_parseNum(s.total) / totalYear) * 100 : 0;
      if (pct >= 50) {
        insights.push({ type: 'major_source', severity: 'info', message: `${s.source_name} contributes ${Math.round(pct)}% of your income. Consider diversifying.` });
      }
    }

    // Growth/decline insights
    for (const s of sourceData.rows.slice(0, 5)) {
      const prevYearTotal = await pool.query(
        `SELECT COALESCE(SUM(amount),0) as total FROM income_transactions
         WHERE user_id=$1 AND source_name=$2 AND status IN ('received','completed')
         AND EXTRACT(YEAR FROM date)=$3`,
        [req.userId, s.source_name, l.year - 1]
      );
      const prev = _parseNum(prevYearTotal.rows[0].total);
      const curr = _parseNum(s.total);
      if (prev > 0) {
        const change = ((curr - prev) / prev) * 100;
        if (change >= 20) insights.push({ type: 'growth', severity: 'positive', message: `${s.source_name} income increased ${Math.round(change)}% compared to last year.` });
        else if (change <= -10) insights.push({ type: 'decline', severity: 'warning', message: `${s.source_name} income decreased ${Math.round(Math.abs(change))}% compared to last year.` });
      }
    }

    // Stream count insight
    const activeSources = sourceData.rows.length;
    if (activeSources >= 4) insights.push({ type: 'diversity', severity: 'positive', message: `You have ${activeSources} active income streams. Income diversification score is excellent.` });
    else if (activeSources >= 2) insights.push({ type: 'diversity', severity: 'info', message: `You have ${activeSources} active income streams. Consider adding more sources for stability.` });
    else insights.push({ type: 'diversity', severity: 'warning', message: `You have only 1 income source. Relying on a single source is risky.` });

    // Monthly trend insight
    const monthlyTrend = await pool.query(
      `SELECT EXTRACT(MONTH FROM date) as month, SUM(amount) as total
       FROM income_transactions WHERE user_id=$1 AND status IN ('received','completed')
       AND EXTRACT(YEAR FROM date)=$2 GROUP BY month ORDER BY month`,
      [req.userId, l.year]
    );
    if (monthlyTrend.rows.length >= 3) {
      const vals = monthlyTrend.rows.map(r => _parseNum(r.total));
      const recentAvg = vals.slice(-3).reduce((s, v) => s + v, 0) / 3;
      const olderAvg = vals.slice(0, 3).reduce((s, v) => s + v, 0) / 3;
      if (recentAvg > olderAvg * 1.2) insights.push({ type: 'trend', severity: 'positive', message: 'Your income shows a strong upward trend this year.' });
      else if (recentAvg < olderAvg * 0.8) insights.push({ type: 'trend', severity: 'warning', message: 'Your income has been declining in recent months.' });
    }

    // Financial health insight
    const totalIncome = _parseNum(sourceData.rows.reduce((s, r) => s + _parseNum(r.total), 0));
    const monthlyExpense = await pool.query(
      `SELECT COALESCE(AVG(monthly.total),0) as avg_monthly FROM (
        SELECT SUM(amount) as total FROM expenses WHERE user_id=$1
        AND EXTRACT(YEAR FROM date)=$2 GROUP BY EXTRACT(MONTH FROM date)
      ) monthly`,
      [req.userId, l.year]
    );
    const avgExpense = _parseNum(monthlyExpense.rows[0].avg_monthly);
    const monthlyIncome = totalYear > 0 ? totalYear / Math.min(monthlyTrend.rows.length || 1, 12) : 0;
    if (monthlyIncome > 0 && avgExpense > 0) {
      const savingsRate = ((monthlyIncome - avgExpense) / monthlyIncome) * 100;
      if (savingsRate >= 30) insights.push({ type: 'savings', severity: 'positive', message: `Your savings rate is ${Math.round(savingsRate)}%. Excellent financial discipline!` });
      else if (savingsRate >= 15) insights.push({ type: 'savings', severity: 'info', message: `Your savings rate is ${Math.round(savingsRate)}%. Consider increasing it to 30%.` });
      else insights.push({ type: 'savings', severity: 'warning', message: `Your savings rate is only ${Math.round(savingsRate)}%. Try to reduce expenses.` });
    }

    // Salary growth insight
    const salaryRecords = await pool.query(
      'SELECT * FROM salary_history WHERE user_id=$1 ORDER BY effective_from ASC',
      [req.userId]
    );
    if (salaryRecords.rows.length >= 2) {
      const first = salaryRecords.rows[0];
      const last = salaryRecords.rows[salaryRecords.rows.length - 1];
      const salaryGrowth = _parseNum(first.amount) > 0 ? ((_parseNum(last.amount) - _parseNum(first.amount)) / _parseNum(first.amount)) * 100 : 0;
      if (salaryGrowth > 0) insights.push({ type: 'salary', severity: 'positive', message: `Your salary has grown ${Math.round(salaryGrowth)}% over ${salaryRecords.rows.length} record(s).` });
    }

    // Generate emergency fund suggestion
    if (monthlyIncome > 0) {
      const emergencyTarget = monthlyIncome * 6;
      const currentFund = await pool.query('SELECT current_amount FROM emergency_funds WHERE user_id=$1', [req.userId]);
      const currentAmount = currentFund.rows.length > 0 ? _parseNum(currentFund.rows[0].current_amount) : 0;
      if (currentAmount < emergencyTarget * 0.5) {
        insights.push({ type: 'emergency', severity: 'warning', message: `Your emergency fund (₹${Math.round(currentAmount)}) is below 6 months of income (₹${Math.round(emergencyTarget)}). Consider increasing it.` });
      }
    }

    res.json({ insights });
  } catch (err) {
    console.error('Income insights error:', err);
    res.status(500).json({ error: 'Failed to fetch income insights' });
  }
};

// ─── Legacy endpoints ───────────────────────────────────────────────────────

const getIncomeEntries = async (req, res) => {
  try {
    const { year, month, limit } = req.query;
    let sql = 'SELECT * FROM income_transactions WHERE user_id=$1';
    const params = [req.userId];
    let idx = 2;
    if (year && month) {
      sql += ` AND EXTRACT(YEAR FROM date)=$${idx} AND EXTRACT(MONTH FROM date)=$${idx+1}`;
      params.push(year, month); idx += 2;
    }
    sql += ' ORDER BY date DESC, created_at DESC';
    if (limit) { sql += ` LIMIT $${idx}`; params.push(parseInt(limit)); }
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
    const result = await pool.query('DELETE FROM income_transactions WHERE id=$1 AND user_id=$2 RETURNING id', [id, req.userId]);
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
      pool.query('SELECT income_type, income_details, monthly_income FROM users WHERE id=$1', [req.userId]),
      pool.query(`SELECT COALESCE(SUM(amount),0) as total FROM income_transactions WHERE user_id=$1 AND status IN ('received','completed') AND EXTRACT(YEAR FROM date)=$2 AND EXTRACT(MONTH FROM date)=$3`, [req.userId, y, m]),
      pool.query(`SELECT COALESCE(SUM(amount),0) as total FROM income_transactions WHERE user_id=$1 AND status IN ('received','completed') AND EXTRACT(YEAR FROM date)=$2`, [req.userId, y]),
      pool.query(`SELECT date, SUM(amount) as total FROM income_transactions WHERE user_id=$1 AND status IN ('received','completed') AND EXTRACT(YEAR FROM date)=$2 AND EXTRACT(MONTH FROM date)=$3 GROUP BY date ORDER BY date`, [req.userId, y, m]),
    ]);
    const user = userRes.rows[0];
    res.json({
      income_type: user.income_type, income_details: user.income_details || {},
      monthly_income: _parseNum(user.monthly_income),
      month_income: _parseNum(monthRes.rows[0].total),
      year_income: _parseNum(totalRes.rows[0].total),
      daily_income: dailyRes.rows.map(r => ({ date: r.date, total: _parseNum(r.total) })),
    });
  } catch (err) {
    console.error('Income summary error:', err);
    res.status(500).json({ error: 'Failed to fetch income summary' });
  }
};

const getIncomeProfile = async (req, res) => {
  try {
    const profileRes = await pool.query('SELECT * FROM income_profiles WHERE user_id=$1', [req.userId]);
    if (profileRes.rows.length === 0) return res.json({ profile: null });
    const profile = profileRes.rows[0];
    const sourcesRes = await pool.query('SELECT * FROM income_sources WHERE user_id=$1 ORDER BY created_at DESC', [req.userId]);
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
    await pool.query(`INSERT INTO income_profiles (user_id, primary_type, updated_at) VALUES ($1, $2, NOW()) ON CONFLICT (user_id) DO UPDATE SET primary_type = COALESCE($2, income_profiles.primary_type), updated_at = NOW()`, [req.userId, primary_type || null]);
    if (Array.isArray(sources)) {
      await pool.query('DELETE FROM income_sources WHERE user_id=$1', [req.userId]);
      if (sources.length > 0) {
        const values = []; const placeholders = []; let idx = 1;
        for (const source of sources) {
          placeholders.push(`($${idx}, $${idx+1}, $${idx+2}, $${idx+3}, $${idx+4}, $${idx+5})`);
          values.push(req.userId, source.name, source.type, source.amount || 0, source.frequency || 'monthly', source.is_active !== false);
          idx += 6;
        }
        await pool.query(`INSERT INTO income_sources (user_id, name, type, amount, frequency, is_active) VALUES ${placeholders.join(', ')}`, values);
      }
    }
    await autoSyncIncome(req.userId);
    const sourcesRes = await pool.query('SELECT * FROM income_sources WHERE user_id=$1 ORDER BY created_at DESC', [req.userId]);
    const profileRes = await pool.query('SELECT * FROM income_profiles WHERE user_id=$1', [req.userId]);
    const profile = profileRes.rows[0];
    profile.sources = sourcesRes.rows;
    res.json({ profile });
  } catch (err) {
    console.error('Save income profile error:', err);
    res.status(500).json({ error: 'Failed to save income profile' });
  }
};

const getDailyProfitView = async (req, res) => {
  try {
    const year = parseInt(req.query.year) || new Date().getFullYear();
    const month = parseInt(req.query.month) || (new Date().getMonth() + 1);
    const firstDay = `${year}-${String(month).padStart(2, '0')}-01`;
    const result = await pool.query(
      `WITH days AS (SELECT d::date as date FROM generate_series($1::date, ($1::date + interval '1 month - 1 day')::date, '1 day') d),
       income AS (SELECT date, SUM(amount) as total FROM income_transactions WHERE user_id=$2 AND status IN ('received','completed') AND EXTRACT(YEAR FROM date)=$3 AND EXTRACT(MONTH FROM date)=$4 GROUP BY date),
       expenses AS (SELECT date, SUM(amount) as total FROM expenses WHERE user_id=$2 AND EXTRACT(YEAR FROM date)=$3 AND EXTRACT(MONTH FROM date)=$4 GROUP BY date)
       SELECT days.date, COALESCE(income.total, 0) as total_income, COALESCE(expenses.total, 0) as total_expenses FROM days LEFT JOIN income ON days.date = income.date LEFT JOIN expenses ON days.date = expenses.date ORDER BY days.date`,
      [firstDay, req.userId, year, month]
    );
    const days = result.rows.map(row => {
      const totalIncome = _parseNum(row.total_income);
      const totalExpenses = _parseNum(row.total_expenses);
      const netProfit = totalIncome - totalExpenses;
      let status = 'break_even';
      if (netProfit > 0) status = 'profit';
      else if (netProfit < 0) status = 'loss';
      return { date: row.date, total_income: totalIncome, total_expenses: totalExpenses, net_profit: netProfit, status };
    });
    res.json({ days });
  } catch (err) {
    console.error('Daily profit view error:', err);
    res.status(500).json({ error: 'Failed to fetch daily profit view' });
  }
};

module.exports = {
  autoSyncIncome, autoGenerateMissingSalaries,
  getIncomeEntries, addIncomeEntry, deleteIncomeEntry, getIncomeSummary,
  getIncomeProfile, saveIncomeProfile,
  getIncomeSources, addIncomeSource, updateIncomeSource, deleteIncomeSource,
  getSalaryHistory, addSalaryRecord, updateSalaryRecord, deleteSalaryRecord,
  getIncomeTransactions, addIncomeTransaction, updateIncomeTransaction, deleteIncomeTransaction,
  getIncomeDashboard, getDailyProfitView, getIncomeAnalytics,
  addPromotionRecord, deletePromotionRecord,
  getIncomeForecast, getIncomeReports, getIncomeInsights,
};
