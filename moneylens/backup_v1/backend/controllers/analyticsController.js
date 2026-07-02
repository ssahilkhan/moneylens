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

module.exports = {
  getCalendar, getDailyExpenses, getMonthlyTrend,
  getCategoryAnalytics, getMonthComparison, getTopSpendingInsights,
  getFamilySpending, getFamilyMemberDetail, searchExpenses,
};
