const { pool } = require('../config/database');

const getExpenses = async (req, res) => {
  try {
    const { limit, offset } = req.query;
    let sql = `SELECT e.*, COALESCE(fm.name, e.beneficiary) as beneficiary_name
               FROM expenses e
               LEFT JOIN family_members fm ON fm.id::text = e.beneficiary
               WHERE e.user_id = $1 ORDER BY e.date DESC, e.created_at DESC`;
    const params = [req.userId];
    if (limit) {
      sql += ' LIMIT $2';
      params.push(parseInt(limit));
    }
    if (offset) {
      sql += ' OFFSET $' + (params.length + 1);
      params.push(parseInt(offset));
    }
    const result = await pool.query(sql, params);
    res.json({ expenses: result.rows });
  } catch (err) {
    console.error('Get expenses error:', err);
    res.status(500).json({ error: 'Failed to fetch expenses' });
  }
};

const getExpensesByMonth = async (req, res) => {
  try {
    const { year, month } = req.params;
    const result = await pool.query(
      `SELECT e.*, COALESCE(fm.name, e.beneficiary) as beneficiary_name
       FROM expenses e
       LEFT JOIN family_members fm ON fm.id::text = e.beneficiary
       WHERE e.user_id = $1 AND EXTRACT(YEAR FROM e.date) = $2 AND EXTRACT(MONTH FROM e.date) = $3
       ORDER BY e.date DESC, e.created_at DESC`,
      [req.userId, year, month]
    );
    res.json({ expenses: result.rows });
  } catch (err) {
    console.error('Get expenses by month error:', err);
    res.status(500).json({ error: 'Failed to fetch expenses' });
  }
};

const addExpense = async (req, res) => {
  try {
    const { amount, category, date, note, beneficiary } = req.body;
    if (!amount || !category) {
      return res.status(400).json({ error: 'Amount and category required' });
    }

    const result = await pool.query(
      `INSERT INTO expenses (user_id, amount, category, date, note, beneficiary, created_time)
       VALUES ($1, $2, $3, $4, $5, $6, CURRENT_TIME) RETURNING *`,
      [
        req.userId, amount, category,
        date || new Date().toISOString().split('T')[0],
        note || null, beneficiary || 'Self',
      ]
    );
    res.status(201).json({ expense: result.rows[0] });
  } catch (err) {
    console.error('Add expense error:', err);
    res.status(500).json({ error: 'Failed to add expense' });
  }
};

const updateExpense = async (req, res) => {
  try {
    const { id } = req.params;
    const { amount, category, date, note, beneficiary } = req.body;
    const result = await pool.query(
      `UPDATE expenses SET
        amount = COALESCE($1, amount),
        category = COALESCE($2, category),
        date = COALESCE($3, date),
        note = COALESCE($4, note),
        beneficiary = COALESCE($5, beneficiary)
       WHERE id = $6 AND user_id = $7 RETURNING *`,
      [amount, category, date, note, beneficiary, id, req.userId]
    );
    if (result.rows.length === 0) {
      return res.status(404).json({ error: 'Expense not found' });
    }
    res.json({ expense: result.rows[0] });
  } catch (err) {
    console.error('Update expense error:', err);
    res.status(500).json({ error: 'Failed to update expense' });
  }
};

const deleteExpense = async (req, res) => {
  try {
    const { id } = req.params;
    const result = await pool.query(
      'DELETE FROM expenses WHERE id = $1 AND user_id = $2 RETURNING id',
      [id, req.userId]
    );
    if (result.rows.length === 0) {
      return res.status(404).json({ error: 'Expense not found' });
    }
    res.json({ message: 'Expense deleted' });
  } catch (err) {
    console.error('Delete expense error:', err);
    res.status(500).json({ error: 'Failed to delete expense' });
  }
};

module.exports = { getExpenses, getExpensesByMonth, addExpense, updateExpense, deleteExpense };
