const { pool } = require('../config/database');

const getExpenses = async (req, res) => {
  try {
    const result = await pool.query(
      'SELECT * FROM expenses WHERE user_id = $1 ORDER BY date DESC, created_at DESC',
      [req.userId]
    );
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
      'SELECT * FROM expenses WHERE user_id = $1 AND EXTRACT(YEAR FROM date) = $2 AND EXTRACT(MONTH FROM date) = $3 ORDER BY date DESC',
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
    const { amount, category, date, note } = req.body;
    if (!amount || !category) {
      return res.status(400).json({ error: 'Amount and category required' });
    }

    const result = await pool.query(
      'INSERT INTO expenses (user_id, amount, category, date, note) VALUES ($1, $2, $3, $4, $5) RETURNING *',
      [req.userId, amount, category, date || new Date().toISOString().split('T')[0], note || null]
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
    const { amount, category, date, note } = req.body;
    const result = await pool.query(
      'UPDATE expenses SET amount = COALESCE($1, amount), category = COALESCE($2, category), date = COALESCE($3, date), note = COALESCE($4, note) WHERE id = $5 AND user_id = $6 RETURNING *',
      [amount, category, date, note, id, req.userId]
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
