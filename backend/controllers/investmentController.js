const { pool } = require('../config/database');

const getInvestments = async (req, res) => {
  try {
    const result = await pool.query(
      'SELECT * FROM investments WHERE user_id = $1 ORDER BY created_at DESC',
      [req.userId]
    );
    res.json({ investments: result.rows });
  } catch (err) {
    console.error('Get investments error:', err);
    res.status(500).json({ error: 'Failed to fetch investments' });
  }
};

const addInvestment = async (req, res) => {
  try {
    const { type, name, amount, returns } = req.body;
    if (!type || !name || !amount) {
      return res.status(400).json({ error: 'Type, name, and amount required' });
    }

    const result = await pool.query(
      'INSERT INTO investments (user_id, type, name, amount, returns) VALUES ($1, $2, $3, $4, $5) RETURNING *',
      [req.userId, type, name, amount, returns || null]
    );
    res.status(201).json({ investment: result.rows[0] });
  } catch (err) {
    console.error('Add investment error:', err);
    res.status(500).json({ error: 'Failed to add investment' });
  }
};

const updateInvestment = async (req, res) => {
  try {
    const { id } = req.params;
    const { type, name, amount, returns } = req.body;
    const result = await pool.query(
      'UPDATE investments SET type = COALESCE($1, type), name = COALESCE($2, name), amount = COALESCE($3, amount), returns = COALESCE($4, returns) WHERE id = $5 AND user_id = $6 RETURNING *',
      [type, name, amount, returns, id, req.userId]
    );
    if (result.rows.length === 0) {
      return res.status(404).json({ error: 'Investment not found' });
    }
    res.json({ investment: result.rows[0] });
  } catch (err) {
    console.error('Update investment error:', err);
    res.status(500).json({ error: 'Failed to update investment' });
  }
};

const deleteInvestment = async (req, res) => {
  try {
    const { id } = req.params;
    const result = await pool.query(
      'DELETE FROM investments WHERE id = $1 AND user_id = $2 RETURNING id',
      [id, req.userId]
    );
    if (result.rows.length === 0) {
      return res.status(404).json({ error: 'Investment not found' });
    }
    res.json({ message: 'Investment deleted' });
  } catch (err) {
    console.error('Delete investment error:', err);
    res.status(500).json({ error: 'Failed to delete investment' });
  }
};

module.exports = { getInvestments, addInvestment, updateInvestment, deleteInvestment };
