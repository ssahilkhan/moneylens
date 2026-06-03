const { pool } = require('../config/database');

const getGoals = async (req, res) => {
  try {
    const result = await pool.query(
      'SELECT * FROM goals WHERE user_id = $1 ORDER BY created_at DESC',
      [req.userId]
    );
    res.json({ goals: result.rows });
  } catch (err) {
    console.error('Get goals error:', err);
    res.status(500).json({ error: 'Failed to fetch goals' });
  }
};

const addGoal = async (req, res) => {
  try {
    const { title, emoji, target_amount, current_amount, deadline } = req.body;
    if (!title || !target_amount) {
      return res.status(400).json({ error: 'Title and target amount required' });
    }

    const result = await pool.query(
      'INSERT INTO goals (user_id, title, emoji, target_amount, current_amount, deadline) VALUES ($1, $2, $3, $4, $5, $6) RETURNING *',
      [req.userId, title, emoji || null, target_amount, current_amount || 0, deadline || null]
    );
    res.status(201).json({ goal: result.rows[0] });
  } catch (err) {
    console.error('Add goal error:', err);
    res.status(500).json({ error: 'Failed to add goal' });
  }
};

const updateGoal = async (req, res) => {
  try {
    const { id } = req.params;
    const { title, emoji, target_amount, current_amount, deadline } = req.body;
    const result = await pool.query(
      'UPDATE goals SET title = COALESCE($1, title), emoji = COALESCE($2, emoji), target_amount = COALESCE($3, target_amount), current_amount = COALESCE($4, current_amount), deadline = COALESCE($5, deadline) WHERE id = $6 AND user_id = $7 RETURNING *',
      [title, emoji, target_amount, current_amount, deadline, id, req.userId]
    );
    if (result.rows.length === 0) {
      return res.status(404).json({ error: 'Goal not found' });
    }
    res.json({ goal: result.rows[0] });
  } catch (err) {
    console.error('Update goal error:', err);
    res.status(500).json({ error: 'Failed to update goal' });
  }
};

const deleteGoal = async (req, res) => {
  try {
    const { id } = req.params;
    const result = await pool.query(
      'DELETE FROM goals WHERE id = $1 AND user_id = $2 RETURNING id',
      [id, req.userId]
    );
    if (result.rows.length === 0) {
      return res.status(404).json({ error: 'Goal not found' });
    }
    res.json({ message: 'Goal deleted' });
  } catch (err) {
    console.error('Delete goal error:', err);
    res.status(500).json({ error: 'Failed to delete goal' });
  }
};

module.exports = { getGoals, addGoal, updateGoal, deleteGoal };
