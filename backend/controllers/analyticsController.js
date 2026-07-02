const { pool } = require('../config/database');

const getCalendar = async (req, res) => {
  try {
    const { year, month } = req.params;
    const result = await pool.query(
      `SELECT date, SUM(amount) as total, COUNT(*) as count
       FROM expenses
       WHERE user_id = $1 AND EXTRACT(YEAR FROM date) = $2 AND EXTRACT(MONTH FROM date) = $3
       GROUP BY date ORDER BY date`,
      [req.userId, year, month]
    );
    res.json({ days: result.rows });
  } catch (err) {
    console.error('Get calendar error:', err);
    res.status(500).json({ error: 'Failed to fetch calendar' });
  }
};

const getDailyExpenses = async (req, res) => {
  try {
    const { year, month, day } = req.params;
    const result = await pool.query(
      `SELECT e.*, COALESCE(fm.name, e.beneficiary) as beneficiary_name
       FROM expenses e
       LEFT JOIN family_members fm ON fm.id::text = e.beneficiary
       WHERE e.user_id = $1 AND EXTRACT(YEAR FROM e.date) = $2
         AND EXTRACT(MONTH FROM e.date) = $3 AND EXTRACT(DAY FROM e.date) = $4
       ORDER BY e.created_at DESC`,
      [req.userId, year, month, day]
    );
    res.json({ expenses: result.rows });
  } catch (err) {
    console.error('Get daily expenses error:', err);
    res.status(500).json({ error: 'Failed to fetch daily expenses' });
  }
};

const getMonthlyTrend = async (req, res) => {
  try {
    const { year } = req.params;
    const result = await pool.query(
      `SELECT EXTRACT(MONTH FROM date) as month, SUM(amount) as total, COUNT(*) as count
       FROM expenses
       WHERE user_id = $1 AND EXTRACT(YEAR FROM date) = $2
       GROUP BY EXTRACT(MONTH FROM date) ORDER BY month`,
      [req.userId, year]
    );
    const months = Array.from({ length: 12 }, (_, i) => i + 1);
    const filled = months.map(m => {
      const found = result.rows.find(r => Number(r.month) === m);
      return { month: m, total: found ? Number(found.total) : 0, count: found ? Number(found.count) : 0 };
    });
    res.json({ months: filled });
  } catch (err) {
    console.error('Get monthly trend error:', err);
    res.status(500).json({ error: 'Failed to fetch monthly trend' });
  }
};

const getCategoryAnalytics = async (req, res) => {
  try {
    const { year, month } = req.params;
    let query, params;
    if (year && month) {
      query = `SELECT category, SUM(amount) as total, COUNT(*) as count
               FROM expenses WHERE user_id = $1
               AND EXTRACT(YEAR FROM date) = $2 AND EXTRACT(MONTH FROM date) = $3
               GROUP BY category ORDER BY total DESC`;
      params = [req.userId, year, month];
    } else {
      query = `SELECT category, SUM(amount) as total, COUNT(*) as count
               FROM expenses WHERE user_id = $1
               GROUP BY category ORDER BY total DESC`;
      params = [req.userId];
    }
    const result = await pool.query(query, params);
    const total = result.rows.reduce((s, r) => s + Number(r.total), 0);
    const categories = result.rows.map((r, i) => ({
      category: r.category,
      total: Number(r.total),
      count: Number(r.count),
      percentage: total > 0 ? ((Number(r.total) / total) * 100).toFixed(1) : '0',
      rank: i + 1,
    }));
    res.json({ categories, grand_total: total });
  } catch (err) {
    console.error('Get category analytics error:', err);
    res.status(500).json({ error: 'Failed to fetch category analytics' });
  }
};

const getMonthComparison = async (req, res) => {
  try {
    const now = new Date();
    const currentYear = now.getFullYear();
    const currentMonth = now.getMonth() + 1;
    const prevMonth = currentMonth === 1 ? 12 : currentMonth - 1;
    const prevYear = currentMonth === 1 ? currentYear - 1 : currentYear;

    const [current, previous] = await Promise.all([
      pool.query(
        `SELECT SUM(amount) as total FROM expenses
         WHERE user_id = $1 AND EXTRACT(YEAR FROM date) = $2 AND EXTRACT(MONTH FROM date) = $3`,
        [req.userId, currentYear, currentMonth]
      ),
      pool.query(
        `SELECT SUM(amount) as total FROM expenses
         WHERE user_id = $1 AND EXTRACT(YEAR FROM date) = $2 AND EXTRACT(MONTH FROM date) = $3`,
        [req.userId, prevYear, prevMonth]
      ),
    ]);

    const currentTotal = Number(current.rows[0]?.total || 0);
    const previousTotal = Number(previous.rows[0]?.total || 0);
    const change = previousTotal > 0 ? ((currentTotal - previousTotal) / previousTotal) * 100 : 0;

    const months = [
      { year: prevYear, month: prevMonth, label: `${prevMonth.toString().padStart(2, '0')}/${prevYear}`, total: previousTotal },
      { year: currentYear, month: currentMonth, label: `${currentMonth.toString().padStart(2, '0')}/${currentYear}`, total: currentTotal },
    ];

    res.json({ months, change: Number(change.toFixed(1)), is_improvement: currentTotal <= previousTotal });
  } catch (err) {
    console.error('Get month comparison error:', err);
    res.status(500).json({ error: 'Failed to fetch month comparison' });
  }
};

const getTopSpendingInsights = async (req, res) => {
  try {
    const { year, month } = req.params;
    const params = [req.userId, year, month];

    const [categoryResult, dailyResult, totalResult, avgResult, countResult] = await Promise.all([
      pool.query(
        `SELECT category, SUM(amount) as total FROM expenses
         WHERE user_id = $1 AND EXTRACT(YEAR FROM date) = $2 AND EXTRACT(MONTH FROM date) = $3
         GROUP BY category ORDER BY total DESC`,
        params
      ),
      pool.query(
        `SELECT date, SUM(amount) as total FROM expenses
         WHERE user_id = $1 AND EXTRACT(YEAR FROM date) = $2 AND EXTRACT(MONTH FROM date) = $3
         GROUP BY date ORDER BY total DESC`,
        params
      ),
      pool.query(
        `SELECT SUM(amount) as total FROM expenses
         WHERE user_id = $1 AND EXTRACT(YEAR FROM date) = $2 AND EXTRACT(MONTH FROM date) = $3`,
        params
      ),
      pool.query(
        `SELECT AVG(daily_total) as avg_daily FROM (
          SELECT SUM(amount) as daily_total FROM expenses
          WHERE user_id = $1 AND EXTRACT(YEAR FROM date) = $2 AND EXTRACT(MONTH FROM date) = $3
          GROUP BY date
        ) sub`,
        params
      ),
      pool.query(
        `SELECT COUNT(*) as count FROM expenses
         WHERE user_id = $1 AND EXTRACT(YEAR FROM date) = $2 AND EXTRACT(MONTH FROM date) = $3`,
        params
      ),
    ]);

    const categories = categoryResult.rows;
    const days = dailyResult.rows;
    const total = Number(totalResult.rows[0]?.total || 0);
    const avgDaily = Number(avgResult.rows[0]?.avg_daily || 0);
    const totalTransactions = Number(countResult.rows[0]?.count || 0);

    const insights = {
      most_expensive_category: categories[0] ? { category: categories[0].category, total: Number(categories[0].total) } : null,
      least_expensive_category: categories[categories.length - 1] ? { category: categories[categories.length - 1].category, total: Number(categories[categories.length - 1].total) } : null,
      average_daily_spending: avgDaily,
      highest_spending_day: days[0] ? { date: days[0].date, total: Number(days[0].total) } : null,
      lowest_spending_day: days[days.length - 1] ? { date: days[days.length - 1].date, total: Number(days[days.length - 1].total) } : null,
      total_spending: total,
      total_days: days.length,
      total_transactions: totalTransactions,
    };

    res.json(insights);
  } catch (err) {
    console.error('Get top insights error:', err);
    res.status(500).json({ error: 'Failed to fetch insights' });
  }
};

const getFamilySpending = async (req, res) => {
  try {
    const { year, month } = req.params;
    const result = await pool.query(
      `SELECT COALESCE(fm.name, e.beneficiary) as name, e.beneficiary, SUM(e.amount) as total, COUNT(*) as count
       FROM expenses e
       LEFT JOIN family_members fm ON fm.id::text = e.beneficiary
       WHERE e.user_id = $1 AND EXTRACT(YEAR FROM e.date) = $2 AND EXTRACT(MONTH FROM e.date) = $3
       GROUP BY e.beneficiary, fm.name ORDER BY total DESC`,
      [req.userId, year, month]
    );
    const total = result.rows.reduce((s, r) => s + Number(r.total), 0);
    const members = result.rows.map(r => ({
      name: r.name || r.beneficiary,
      total: Number(r.total),
      count: Number(r.count),
      percentage: total > 0 ? ((Number(r.total) / total) * 100).toFixed(1) : '0',
    }));
    res.json({ members, grand_total: total });
  } catch (err) {
    console.error('Get family spending error:', err);
    res.status(500).json({ error: 'Failed to fetch family spending' });
  }
};

const getFamilyMemberDetail = async (req, res) => {
  try {
    const { memberId, year, month } = req.params;
    const memberResult = await pool.query(
      'SELECT * FROM family_members WHERE id = $1 AND user_id = $2',
      [memberId, req.userId]
    );
    if (memberResult.rows.length === 0) {
      return res.status(404).json({ error: 'Family member not found' });
    }

    const [expenses, categoryBreakdown, monthlyTrend] = await Promise.all([
      pool.query(
        `SELECT e.* FROM expenses e
         WHERE e.user_id = $1 AND e.beneficiary = $2::text
         AND EXTRACT(YEAR FROM e.date) = $3 AND EXTRACT(MONTH FROM e.date) = $4
         ORDER BY e.date DESC LIMIT 50`,
        [req.userId, memberId, year, month]
      ),
      pool.query(
        `SELECT e.category, SUM(e.amount) as total, COUNT(*) as count
         FROM expenses e
         WHERE e.user_id = $1 AND e.beneficiary = $2::text
         AND EXTRACT(YEAR FROM e.date) = $3 AND EXTRACT(MONTH FROM e.date) = $4
         GROUP BY e.category ORDER BY total DESC`,
        [req.userId, memberId, year, month]
      ),
      pool.query(
        `SELECT EXTRACT(MONTH FROM e.date) as month, SUM(e.amount) as total
         FROM expenses e
         WHERE e.user_id = $1 AND e.beneficiary = $2::text
         AND EXTRACT(YEAR FROM e.date) = $3
         GROUP BY EXTRACT(MONTH FROM e.date) ORDER BY month`,
        [req.userId, memberId, year]
      ),
    ]);

    const totalSpent = categoryBreakdown.rows.reduce((s, r) => s + Number(r.total), 0);
    const mostFrequent = categoryBreakdown.rows.sort((a, b) => Number(b.count) - Number(a.count))[0];

    res.json({
      member: memberResult.rows[0],
      total_spent: totalSpent,
      transaction_count: expenses.rows.length,
      category_breakdown: categoryBreakdown.rows.map(r => ({
        category: r.category,
        total: Number(r.total),
        count: Number(r.count),
      })),
      monthly_trend: monthlyTrend.rows.map(r => ({
        month: Number(r.month),
        total: Number(r.total),
      })),
      most_frequent_category: mostFrequent ? mostFrequent.category : null,
      recent_expenses: expenses.rows,
    });
  } catch (err) {
    console.error('Get family member detail error:', err);
    res.status(500).json({ error: 'Failed to fetch family member detail' });
  }
};

const searchExpenses = async (req, res) => {
  try {
    const { q, category, beneficiary, month, year, min_amount, max_amount } = req.query;
    let sql = 'SELECT e.* FROM expenses e WHERE e.user_id = $1';
    const params = [req.userId];
    let paramIdx = 2;

    if (q) {
      sql += ` AND (LOWER(e.note) LIKE LOWER($${paramIdx}) OR LOWER(e.category) LIKE LOWER($${paramIdx}))`;
      params.push(`%${q}%`);
      paramIdx++;
    }
    if (category) {
      sql += ` AND e.category = $${paramIdx}`;
      params.push(category);
      paramIdx++;
    }
    if (beneficiary) {
      sql += ` AND e.beneficiary = $${paramIdx}`;
      params.push(beneficiary);
      paramIdx++;
    }
    if (month && year) {
      sql += ` AND EXTRACT(MONTH FROM e.date) = $${paramIdx} AND EXTRACT(YEAR FROM e.date) = $${paramIdx + 1}`;
      params.push(month, year);
      paramIdx += 2;
    }
    if (min_amount) {
      sql += ` AND e.amount >= $${paramIdx}`;
      params.push(min_amount);
      paramIdx++;
    }
    if (max_amount) {
      sql += ` AND e.amount <= $${paramIdx}`;
      params.push(max_amount);
      paramIdx++;
    }

    sql += ' ORDER BY e.date DESC, e.created_at DESC LIMIT 100';

    const result = await pool.query(sql, params);
    res.json({ expenses: result.rows, total: result.rows.length });
  } catch (err) {
    console.error('Search expenses error:', err);
    res.status(500).json({ error: 'Failed to search expenses' });
  }
};

// ═══════════════════════════════════════════════════════════════════════════════
// INSIGHTS 2.0 — Aggregated Analytics Endpoints
// ═══════════════════════════════════════════════════════════════════════════════

const getOverview = async (req, res) => {
  try {
    const { year, month } = req.query;
    const y = parseInt(year) || new Date().getFullYear();
    const m = parseInt(month) || new Date().getMonth() + 1;

    const prevM = m === 1 ? 12 : m - 1;
    const prevY = m === 1 ? y - 1 : y;

    const [incomeCur, expenseCur, incomePrev, expensePrev, investments, eFund] = await Promise.all([
      pool.query(
        `SELECT COALESCE(SUM(amount),0) as total FROM income_transactions
         WHERE user_id=$1 AND EXTRACT(YEAR FROM date)=$2 AND EXTRACT(MONTH FROM date)=$3`,
        [req.userId, y, m]
      ),
      pool.query(
        `SELECT COALESCE(SUM(amount),0) as total FROM expenses
         WHERE user_id=$1 AND EXTRACT(YEAR FROM date)=$2 AND EXTRACT(MONTH FROM date)=$3`,
        [req.userId, y, m]
      ),
      pool.query(
        `SELECT COALESCE(SUM(amount),0) as total FROM income_transactions
         WHERE user_id=$1 AND EXTRACT(YEAR FROM date)=$2 AND EXTRACT(MONTH FROM date)=$3`,
        [req.userId, prevY, prevM]
      ),
      pool.query(
        `SELECT COALESCE(SUM(amount),0) as total FROM expenses
         WHERE user_id=$1 AND EXTRACT(YEAR FROM date)=$2 AND EXTRACT(MONTH FROM date)=$3`,
        [req.userId, prevY, prevM]
      ),
      pool.query(
        `SELECT COALESCE(SUM(amount),0) as total, COALESCE(SUM(returns),0) as returns FROM investments WHERE user_id=$1`,
        [req.userId]
      ),
      pool.query(
        `SELECT current_amount, target_amount, monthly_contribution FROM emergency_funds WHERE user_id=$1`,
        [req.userId]
      ),
    ]);

    const incomeTotal = Number(incomeCur.rows[0]?.total || 0);
    const expenseTotal = Number(expenseCur.rows[0]?.total || 0);
    const savings = incomeTotal - expenseTotal;
    const savingsRate = incomeTotal > 0 ? (savings / incomeTotal) * 100 : 0;

    const prevIncome = Number(incomePrev.rows[0]?.total || 0);
    const prevExpense = Number(expensePrev.rows[0]?.total || 0);
    const prevSavings = prevIncome - prevExpense;

    const calcChange = (cur, prev) => prev > 0 ? ((cur - prev) / prev) * 100 : 0;

    const invTotal = Number(investments.rows[0]?.total || 0);
    const invReturns = Number(investments.rows[0]?.returns || 0);
    const invValue = invTotal + invReturns;
    const efCurrent = Number(eFund.rows[0]?.current_amount || 0);
    const efTarget = Number(eFund.rows[0]?.target_amount || 0);
    const efMonthly = Number(eFund.rows[0]?.monthly_contribution || 0);
    const netWorth = invValue + efCurrent + savings;

    // Financial health score (0-100)
    let score = 0;
    score += Math.min(savingsRate, 50); // up to 50 pts for savings rate
    score += Math.min(efCurrent > 0 ? 15 : 0, 15); // up to 15 for EF
    score += Math.min(invTotal > 0 ? 15 : 0, 15); // up to 15 for investing
    score += Math.min(expenseTotal > 0 ? (incomeTotal > 0 ? ((incomeTotal - expenseTotal) / incomeTotal) * 20 : 0) : 0, 20); // up to 20 for expense stability
    const healthScore = Math.min(Math.max(Math.round(score), 0), 100);

    let healthLabel = 'Needs Improvement';
    if (healthScore >= 80) healthLabel = 'Excellent';
    else if (healthScore >= 60) healthLabel = 'Good';

    res.json({
      year: y, month: m,
      income: incomeTotal,
      expenses: expenseTotal,
      savings,
      savings_rate: Math.round(savingsRate * 10) / 10,
      comparison: {
        income_change: Math.round(calcChange(incomeTotal, prevIncome) * 10) / 10,
        expense_change: Math.round(calcChange(expenseTotal, prevExpense) * 10) / 10,
        savings_change: Math.round(calcChange(savings, prevSavings) * 10) / 10,
        prev_income: prevIncome,
        prev_expenses: prevExpense,
        prev_savings: prevSavings,
      },
      net_worth: netWorth,
      net_worth_components: {
        investments: invValue,
        emergency_fund: efCurrent,
        cash_balance: savings,
      },
      health_score: healthScore,
      health_label: healthLabel,
      investments_total: invTotal,
      emergency_fund: { current: efCurrent, target: efTarget, monthly: efMonthly },
    });
  } catch (err) {
    console.error('Overview error:', err);
    res.status(500).json({ error: 'Failed to fetch overview' });
  }
};

const getCalendarV2 = async (req, res) => {
  try {
    const { year, month } = req.query;
    const y = parseInt(year) || new Date().getFullYear();
    const m = parseInt(month) || new Date().getMonth() + 1;

    const [expDays, incDays] = await Promise.all([
      pool.query(
        `SELECT date, SUM(amount) as total, COUNT(*) as count, STRING_AGG(DISTINCT category, ',') as categories
         FROM expenses WHERE user_id=$1 AND EXTRACT(YEAR FROM date)=$2 AND EXTRACT(MONTH FROM date)=$3
         GROUP BY date ORDER BY date`,
        [req.userId, y, m]
      ),
      pool.query(
        `SELECT date, SUM(amount) as total, COUNT(*) as count, STRING_AGG(DISTINCT type, ',') as types
         FROM income_transactions WHERE user_id=$1 AND EXTRACT(YEAR FROM date)=$2 AND EXTRACT(MONTH FROM date)=$3
         GROUP BY date ORDER BY date`,
        [req.userId, y, m]
      ),
    ]);

    const expMap = {};
    expDays.rows.forEach(r => { expMap[r.date] = { total: Number(r.total), count: Number(r.count), categories: r.categories }; });
    const incMap = {};
    incDays.rows.forEach(r => { incMap[r.date] = { total: Number(r.total), count: Number(r.count), types: r.types }; });

    const daysInMonth = new Date(y, m, 0).getDate();
    const days = [];
    for (let d = 1; d <= daysInMonth; d++) {
      const dateStr = `${y}-${String(m).padStart(2, '0')}-${String(d).padStart(2, '0')}`;
      const exp = expMap[dateStr];
      const inc = incMap[dateStr];
      days.push({
        date: dateStr,
        day: d,
        income: inc ? inc.total : 0,
        income_count: inc ? inc.count : 0,
        expense: exp ? exp.total : 0,
        expense_count: exp ? exp.count : 0,
        has_income: !!inc,
        has_expense: !!exp,
      });
    }

    res.json({ year: y, month: m, days });
  } catch (err) {
    console.error('Calendar error:', err);
    res.status(500).json({ error: 'Failed to fetch calendar' });
  }
};

const getExpensesAnalytics = async (req, res) => {
  try {
    const { year, month } = req.query;
    const y = parseInt(year) || new Date().getFullYear();
    const m = parseInt(month) || new Date().getMonth() + 1;

    const [categories, trends, extremes, heatmap] = await Promise.all([
      pool.query(
        `SELECT category, SUM(amount) as total, COUNT(*) as count
         FROM expenses WHERE user_id=$1 AND EXTRACT(YEAR FROM date)=$2 AND EXTRACT(MONTH FROM date)=$3
         GROUP BY category ORDER BY total DESC`,
        [req.userId, y, m]
      ),
      pool.query(
        `SELECT EXTRACT(MONTH FROM date) as month, SUM(amount) as total
         FROM expenses WHERE user_id=$1 AND EXTRACT(YEAR FROM date)=$2
         GROUP BY EXTRACT(MONTH FROM date) ORDER BY month`,
        [req.userId, y]
      ),
      pool.query(
        `SELECT date, SUM(amount) as total FROM expenses
         WHERE user_id=$1 AND EXTRACT(YEAR FROM date)=$2 AND EXTRACT(MONTH FROM date)=$3
         GROUP BY date ORDER BY total DESC`,
        [req.userId, y, m]
      ),
      pool.query(
        `SELECT date, SUM(amount) as total FROM expenses
         WHERE user_id=$1 AND EXTRACT(YEAR FROM date)=$2 AND EXTRACT(MONTH FROM date)=$3
         GROUP BY date ORDER BY date`,
        [req.userId, y, m]
      ),
    ]);

    const grandTotal = categories.rows.reduce((s, r) => s + Number(r.total), 0);
    const catWithPct = categories.rows.map((r, i) => ({
      category: r.category,
      total: Number(r.total),
      count: Number(r.count),
      percentage: grandTotal > 0 ? Math.round((Number(r.total) / grandTotal) * 1000) / 10 : 0,
      rank: i + 1,
    }));

    const months = Array.from({ length: 12 }, (_, i) => i + 1);
    const trendData = months.map(mm => {
      const found = trends.rows.find(r => Number(r.month) === mm);
      return { month: mm, total: found ? Number(found.total) : 0 };
    });

    const avgMonthly = trendData.reduce((s, r) => s + r.total, 0) / 12;
    const highest = [...trendData].sort((a, b) => b.total - a.total)[0];
    const lowest = [...trendData].sort((a, b) => a.total - b.total).find(r => r.total > 0) || trendData[0];

    const extremesData = {
      highest_expense: extremes.rows[0] ? { date: extremes.rows[0].date, total: Number(extremes.rows[0].total) } : null,
      lowest_expense: extremes.rows[extremes.rows.length - 1]
        ? { date: extremes.rows[extremes.rows.length - 1].date, total: Number(extremes.rows[extremes.rows.length - 1].total) }
        : null,
    };

    // Heatmap: day-of-week x week-of-month
    const heatmapData = {};
    heatmap.rows.forEach(r => {
      const dt = new Date(r.date);
      const dow = dt.getDay(); // 0=Sun
      const week = Math.ceil(dt.getDate() / 7);
      const key = `w${week}_d${dow}`;
      heatmapData[key] = (heatmapData[key] || 0) + Number(r.total);
    });

    const maxHeat = Object.values(heatmapData).reduce((m, v) => Math.max(m, v), 0);

    res.json({
      year: y, month: m,
      grand_total: grandTotal,
      categories: catWithPct,
      trend: trendData,
      average_monthly: Math.round(avgMonthly * 100) / 100,
      highest_month: highest ? { month: highest.month, total: highest.total } : null,
      lowest_month: lowest ? { month: lowest.month, total: lowest.total } : null,
      extremes: extremesData,
      heatmap: {
        data: heatmapData,
        max_value: maxHeat,
      },
    });
  } catch (err) {
    console.error('Expenses analytics error:', err);
    res.status(500).json({ error: 'Failed to fetch expense analytics' });
  }
};

const getIncomeAnalytics = async (req, res) => {
  try {
    const { year, month } = req.query;
    const y = parseInt(year) || new Date().getFullYear();
    const m = parseInt(month) || new Date().getMonth() + 1;

    const prevM = m === 1 ? 12 : m - 1;
    const prevY = m === 1 ? y - 1 : y;

    const [sources, trends, currentTotal, prevTotal] = await Promise.all([
      pool.query(
        `SELECT COALESCE(source_name, type, 'Other') as name, type, SUM(amount) as total, COUNT(*) as count
         FROM income_transactions
         WHERE user_id=$1 AND EXTRACT(YEAR FROM date)=$2 AND EXTRACT(MONTH FROM date)=$3
         GROUP BY source_name, type ORDER BY total DESC`,
        [req.userId, y, m]
      ),
      pool.query(
        `SELECT EXTRACT(MONTH FROM date) as month, SUM(amount) as total
         FROM income_transactions WHERE user_id=$1 AND EXTRACT(YEAR FROM date)=$2
         GROUP BY EXTRACT(MONTH FROM date) ORDER BY month`,
        [req.userId, y]
      ),
      pool.query(
        `SELECT COALESCE(SUM(amount),0) as total FROM income_transactions
         WHERE user_id=$1 AND EXTRACT(YEAR FROM date)=$2 AND EXTRACT(MONTH FROM date)=$3`,
        [req.userId, y, m]
      ),
      pool.query(
        `SELECT COALESCE(SUM(amount),0) as total FROM income_transactions
         WHERE user_id=$1 AND EXTRACT(YEAR FROM date)=$2 AND EXTRACT(MONTH FROM date)=$3`,
        [req.userId, prevY, prevM]
      ),
    ]);

    const grandTotal = Number(currentTotal.rows[0]?.total || 0);
    const sourceWithPct = sources.rows.map(r => ({
      name: r.name || r.type || 'Other',
      type: r.type,
      total: Number(r.total),
      count: Number(r.count),
      percentage: grandTotal > 0 ? Math.round((Number(r.total) / grandTotal) * 1000) / 10 : 0,
    }));

    const months = Array.from({ length: 12 }, (_, i) => i + 1);
    const trendData = months.map(mm => {
      const found = trends.rows.find(r => Number(r.month) === mm);
      return { month: mm, total: found ? Number(found.total) : 0 };
    });

    const avgMonthly = trendData.reduce((s, r) => s + r.total, 0) / 12;
    const highest = [...trendData].sort((a, b) => b.total - a.total)[0];
    const lowest = [...trendData].sort((a, b) => a.total - b.total).find(r => r.total > 0) || trendData[0];

    const prevTotalVal = Number(prevTotal.rows[0]?.total || 0);
    const growth = prevTotalVal > 0 ? ((grandTotal - prevTotalVal) / prevTotalVal) * 100 : 0;

    res.json({
      year: y, month: m,
      grand_total: grandTotal,
      sources: sourceWithPct,
      trend: trendData,
      average_monthly: Math.round(avgMonthly * 100) / 100,
      highest_month: highest ? { month: highest.month, total: highest.total } : null,
      lowest_month: lowest ? { month: lowest.month, total: lowest.total } : null,
      growth: {
        current_month: grandTotal,
        previous_month: prevTotalVal,
        growth_percentage: Math.round(growth * 10) / 10,
        is_positive: grandTotal >= prevTotalVal,
      },
    });
  } catch (err) {
    console.error('Income analytics error:', err);
    res.status(500).json({ error: 'Failed to fetch income analytics' });
  }
};

const getFamilyAnalytics = async (req, res) => {
  try {
    const { year, month } = req.query;
    const y = parseInt(year) || new Date().getFullYear();
    const m = parseInt(month) || new Date().getMonth() + 1;

    const [members, memberExpenses, incomesCur] = await Promise.all([
      pool.query('SELECT * FROM family_members WHERE user_id=$1', [req.userId]),
      pool.query(
        `SELECT COALESCE(fm.name, e.beneficiary) as name, e.beneficiary as beneficiary_id,
                SUM(e.amount) as total, COUNT(*) as count
         FROM expenses e LEFT JOIN family_members fm ON fm.id::text = e.beneficiary
         WHERE e.user_id=$1 AND EXTRACT(YEAR FROM e.date)=$2 AND EXTRACT(MONTH FROM e.date)=$3
         GROUP BY e.beneficiary, fm.name ORDER BY total DESC`,
        [req.userId, y, m]
      ),
      pool.query(
        `SELECT COALESCE(SUM(amount),0) as total FROM income_transactions
         WHERE user_id=$1 AND EXTRACT(YEAR FROM date)=$2 AND EXTRACT(MONTH FROM date)=$3`,
        [req.userId, y, m]
      ),
    ]);

    const familyIncome = Number(incomesCur.rows[0]?.total || 0);
    const familyExpenses = memberExpenses.rows.reduce((s, r) => s + Number(r.total), 0);
    const familySavings = familyIncome - familyExpenses;

    const membersWithStats = memberExpenses.rows.map(r => ({
      name: r.name || `Member ${r.beneficiary_id}`,
      total: Number(r.total),
      count: Number(r.count),
      percentage: familyExpenses > 0 ? Math.round((Number(r.total) / familyExpenses) * 1000) / 10 : 0,
    }));

    let highestContributor = null;
    let highestSpender = null;
    let highestSaver = null;

    if (membersWithStats.length > 0) {
      highestContributor = { name: membersWithStats[0].name, total: membersWithStats[0].total };
      highestSpender = { name: membersWithStats[0].name, total: membersWithStats[0].total };
      // Saver = member with lowest expenses (or income - expense if income data per member existed)
      highestSaver = { name: membersWithStats[membersWithStats.length - 1].name, total: membersWithStats[membersWithStats.length - 1].total };
    }

    res.json({
      year: y, month: m,
      family_income: familyIncome,
      family_expenses: familyExpenses,
      family_savings: Math.max(familySavings, 0),
      member_count: members.rows.length,
      members: membersWithStats,
      highlights: {
        highest_contributor: highestContributor,
        highest_spender: highestSpender,
        highest_saver: highestSaver,
      },
    });
  } catch (err) {
    console.error('Family analytics error:', err);
    res.status(500).json({ error: 'Failed to fetch family analytics' });
  }
};

const getAiInsights = async (req, res) => {
  try {
    const { year, month } = req.query;
    const y = parseInt(year) || new Date().getFullYear();
    const m = parseInt(month) || new Date().getMonth() + 1;
    const prevM = m === 1 ? 12 : m - 1;
    const prevY = m === 1 ? y - 1 : y;

    const [incomeCur, expenseCur, incomePrev, expensePrev, categories, goals, eFund, family] = await Promise.all([
      pool.query(`SELECT COALESCE(SUM(amount),0) as total FROM income_transactions WHERE user_id=$1 AND EXTRACT(YEAR FROM date)=$2 AND EXTRACT(MONTH FROM date)=$3`, [req.userId, y, m]),
      pool.query(`SELECT COALESCE(SUM(amount),0) as total FROM expenses WHERE user_id=$1 AND EXTRACT(YEAR FROM date)=$2 AND EXTRACT(MONTH FROM date)=$3`, [req.userId, y, m]),
      pool.query(`SELECT COALESCE(SUM(amount),0) as total FROM income_transactions WHERE user_id=$1 AND EXTRACT(YEAR FROM date)=$2 AND EXTRACT(MONTH FROM date)=$3`, [req.userId, prevY, prevM]),
      pool.query(`SELECT COALESCE(SUM(amount),0) as total FROM expenses WHERE user_id=$1 AND EXTRACT(YEAR FROM date)=$2 AND EXTRACT(MONTH FROM date)=$3`, [req.userId, prevY, prevM]),
      pool.query(`SELECT category, SUM(amount) as total FROM expenses WHERE user_id=$1 AND EXTRACT(YEAR FROM date)=$2 AND EXTRACT(MONTH FROM date)=$3 GROUP BY category ORDER BY total DESC`, [req.userId, y, m]),
      pool.query(`SELECT title, current_amount, target_amount, deadline FROM goals WHERE user_id=$1`, [req.userId]),
      pool.query(`SELECT current_amount, target_amount, monthly_contribution, ROUND(current_amount / NULLIF(monthly_contribution, 0), 1) as months_covered FROM emergency_funds WHERE user_id=$1`, [req.userId]),
      pool.query(`SELECT COALESCE(fm.name, e.beneficiary) as name, SUM(e.amount) as total FROM expenses e LEFT JOIN family_members fm ON fm.id::text = e.beneficiary WHERE e.user_id=$1 AND EXTRACT(YEAR FROM e.date)=$2 AND EXTRACT(MONTH FROM e.date)=$3 GROUP BY e.beneficiary, fm.name ORDER BY total DESC`, [req.userId, y, m]),
    ]);

    const insights = [];
    const incomeTotal = Number(incomeCur.rows[0]?.total || 0);
    const expenseTotal = Number(expenseCur.rows[0]?.total || 0);
    const prevIncomeTotal = Number(incomePrev.rows[0]?.total || 0);
    const prevExpenseTotal = Number(expensePrev.rows[0]?.total || 0);
    const savings = incomeTotal - expenseTotal;
    const savingsRate = incomeTotal > 0 ? (savings / incomeTotal) * 100 : 0;

    // Spending insights
    const topCat = categories.rows[0];
    if (topCat) {
      insights.push({
        type: 'spending',
        icon: 'trending_up',
        message: `You spent most on ${topCat.category} this month — ₹${Number(topCat.total).toLocaleString()}.`,
        severity: Number(topCat.total) > expenseTotal * 0.4 ? 'warning' : 'info',
      });
    }

    // Category change vs prev
    if (categories.rows.length > 1) {
      const secondCat = categories.rows[1];
      insights.push({
        type: 'spending',
        icon: 'pie_chart',
        message: `${categories.rows[0].category} (${Math.round((Number(categories.rows[0].total) / expenseTotal) * 100)}%) leads your spending, followed by ${secondCat.category}.`,
        severity: 'info',
      });
    }

    // Income change
    if (prevIncomeTotal > 0) {
      const incomeChange = ((incomeTotal - prevIncomeTotal) / prevIncomeTotal) * 100;
      if (incomeChange > 5) {
        insights.push({
          type: 'income',
          icon: 'trending_up',
          message: `Income increased ${Math.round(incomeChange)}% compared to last month — great progress!`,
          severity: 'positive',
        });
      } else if (incomeChange < -5) {
        insights.push({
          type: 'income',
          icon: 'trending_down',
          message: `Income dropped ${Math.round(Math.abs(incomeChange))}% from last month.`,
          severity: 'warning',
        });
      }
    }

    // Savings rate
    if (savingsRate >= 20) {
      insights.push({
        type: 'savings',
        icon: 'savings',
        message: `Savings rate is ${Math.round(savingsRate)}% — you're saving ${savingsRate >= 30 ? 'aggressively' : 'well'}!`,
        severity: 'positive',
      });
    } else if (savingsRate < 10 && savingsRate > 0) {
      insights.push({
        type: 'savings',
        icon: 'warning',
        message: `Savings rate is only ${Math.round(savingsRate)}%. Try to save at least 20% of your income.`,
        severity: 'warning',
      });
    }

    // Goals
    const goal = goals.rows[0];
    if (goal) {
      const gTarget = Number(goal.target_amount || 0);
      const gCurrent = Number(goal.current_amount || 0);
      if (gTarget > 0) {
        const progress = (gCurrent / gTarget) * 100;
        const remaining = gTarget - gCurrent;
        const monthlyNeeded = savings > 0 ? remaining / Math.max(savings, 1) : 0;
        const monthsToGoal = monthlyNeeded > 0 ? Math.ceil(remaining / (incomeTotal * 0.2)) : null;
        insights.push({
          type: 'goal',
          icon: 'flag',
          message: progress >= 100
            ? `You've fully funded "${goal.title}"! 🎉`
            : monthsToGoal && monthsToGoal <= 6
                ? `You're on track to reach "${goal.title}" in ~${monthsToGoal} months.`
                : `"${goal.title}" is ${Math.round(progress)}% funded (₹${gCurrent.toLocaleString()}/₹${gTarget.toLocaleString()}).`,
          severity: progress >= 100 ? 'positive' : progress >= 50 ? 'info' : 'warning',
        });
      }
    }

    // Emergency fund
    const ef = eFund.rows[0];
    if (ef) {
      const monthsCovered = ef.months_covered ? Number(ef.months_covered) : 0;
      if (monthsCovered >= 3) {
        insights.push({
          type: 'emergency_fund',
          icon: 'shield',
          message: `Emergency fund covers ${monthsCovered} months of expenses — ${monthsCovered >= 6 ? 'excellent' : 'good'} safety net!`,
          severity: 'positive',
        });
      } else if (monthsCovered > 0) {
        insights.push({
          type: 'emergency_fund',
          icon: 'shield',
          message: `Emergency fund covers ${monthsCovered} months. Aim for 3-6 months of expenses.`,
          severity: 'warning',
        });
      }
    }

    // Family highlight
    const topFamily = family.rows[0];
    if (topFamily && Number(topFamily.total) > 0) {
      insights.push({
        type: 'family',
        icon: 'people',
        message: `${topFamily.name} contributed the most this month — ₹${Number(topFamily.total).toLocaleString()}.`,
        severity: 'info',
      });
    }

    res.json({ insights, year: y, month: m });
  } catch (err) {
    console.error('AI insights error:', err);
    res.status(500).json({ error: 'Failed to generate insights' });
  }
};

module.exports = {
  getCalendar, getDailyExpenses, getMonthlyTrend,
  getCategoryAnalytics, getMonthComparison, getTopSpendingInsights,
  getFamilySpending, getFamilyMemberDetail, searchExpenses,
  getOverview, getCalendarV2, getExpensesAnalytics,
  getIncomeAnalytics, getFamilyAnalytics, getAiInsights,
};
