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

const contributeToGoal = async (req, res) => {
  try {
    const { id } = req.params;
    const { amount, note } = req.body;
    if (!amount || amount <= 0) {
      return res.status(400).json({ error: 'Valid amount required' });
    }
    const goal = await pool.query('SELECT * FROM goals WHERE id = $1 AND user_id = $2', [id, req.userId]);
    if (goal.rows.length === 0) {
      return res.status(404).json({ error: 'Goal not found' });
    }
    const newAmount = parseFloat(goal.rows[0].current_amount) + parseFloat(amount);
    await pool.query('UPDATE goals SET current_amount = $1 WHERE id = $2', [newAmount, id]);
    const contrib = await pool.query(
      'INSERT INTO goal_contributions (goal_id, amount, note) VALUES ($1, $2, $3) RETURNING *',
      [id, amount, note || null]
    );
    const updated = await pool.query('SELECT * FROM goals WHERE id = $1', [id]);
    res.json({ goal: updated.rows[0], contribution: contrib.rows[0] });
  } catch (err) {
    console.error('Contribute error:', err);
    res.status(500).json({ error: 'Failed to add contribution' });
  }
};

const getGoalContributions = async (req, res) => {
  try {
    const { id } = req.params;
    const result = await pool.query(
      'SELECT * FROM goal_contributions WHERE goal_id = $1 ORDER BY created_at DESC',
      [id]
    );
    res.json({ contributions: result.rows });
  } catch (err) {
    console.error('Get contributions error:', err);
    res.status(500).json({ error: 'Failed to fetch contributions' });
  }
};

const getGoalSummary = async (req, res) => {
  try {
    const goalsResult = await pool.query(
      'SELECT COUNT(*) as total, COALESCE(SUM(current_amount),0) as saved, COALESCE(SUM(target_amount),0) as target FROM goals WHERE user_id = $1',
      [req.userId]
    );
    const completed = await pool.query(
      "SELECT COUNT(*) as count FROM goals WHERE user_id = $1 AND current_amount >= target_amount",
      [req.userId]
    );
    const monthly = await pool.query(
      "SELECT COALESCE(SUM(amount),0) as monthly_saved FROM goal_contributions gc JOIN goals g ON gc.goal_id = g.id WHERE g.user_id = $1 AND gc.created_at >= NOW() - INTERVAL '30 days'",
      [req.userId]
    );
    res.json({
      summary: {
        total: parseInt(goalsResult.rows[0].total),
        total_saved: parseFloat(goalsResult.rows[0].saved),
        total_target: parseFloat(goalsResult.rows[0].target),
        completed: parseInt(completed.rows[0].count),
        monthly_saved: parseFloat(monthly.rows[0].monthly_saved),
      }
    });
  } catch (err) {
    console.error('Goal summary error:', err);
    res.status(500).json({ error: 'Failed to fetch goal summary' });
  }
};

module.exports = { getGoals, addGoal, updateGoal, deleteGoal, contributeToGoal, getGoalContributions, getGoalSummary };
