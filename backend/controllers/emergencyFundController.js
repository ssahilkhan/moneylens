const { pool } = require('../config/database');

const getEmergencyFund = async (req, res) => {
  try {
    const result = await pool.query(
      'SELECT * FROM emergency_funds WHERE user_id = $1',
      [req.userId]
    );
    if (result.rows.length === 0) {
      return res.json({ fund: null });
    }
    res.json({ fund: result.rows[0] });
  } catch (err) {
    console.error('Get emergency fund error:', err);
    res.status(500).json({ error: 'Failed to fetch emergency fund' });
  }
};

const saveEmergencyFund = async (req, res) => {
  try {
    const { target_amount, current_amount, monthly_contribution } = req.body;
    const result = await pool.query(
      `INSERT INTO emergency_funds (user_id, target_amount, current_amount, monthly_contribution, updated_at)
       VALUES ($1, $2, $3, $4, NOW())
       ON CONFLICT (user_id) DO UPDATE SET
         target_amount = COALESCE($2, emergency_funds.target_amount),
         current_amount = COALESCE($3, emergency_funds.current_amount),
         monthly_contribution = COALESCE($4, emergency_funds.monthly_contribution),
         updated_at = NOW()
       RETURNING *`,
      [req.userId, target_amount || 0, current_amount || 0, monthly_contribution || 0]
    );
    res.json({ fund: result.rows[0] });
  } catch (err) {
    console.error('Save emergency fund error:', err);
    res.status(500).json({ error: 'Failed to save emergency fund' });
  }
};

const contributeToFund = async (req, res) => {
  try {
    const { amount } = req.body;
    if (!amount || amount <= 0) {
      return res.status(400).json({ error: 'Valid amount required' });
    }
    const result = await pool.query(
      `INSERT INTO emergency_funds (user_id, current_amount, updated_at)
       VALUES ($1, $2, NOW())
       ON CONFLICT (user_id) DO UPDATE SET
         current_amount = emergency_funds.current_amount + $2,
         updated_at = NOW()
       RETURNING *`,
      [req.userId, amount]
    );
    res.json({ fund: result.rows[0] });
  } catch (err) {
    console.error('Contribute to fund error:', err);
    res.status(500).json({ error: 'Failed to contribute to emergency fund' });
  }
};

module.exports = { getEmergencyFund, saveEmergencyFund, contributeToFund };
