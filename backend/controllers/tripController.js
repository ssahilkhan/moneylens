const { pool } = require('../config/database');

const getTrips = async (req, res) => {
  try {
    const owned = await pool.query(
      'SELECT * FROM trips WHERE user_id = $1 ORDER BY created_at DESC',
      [req.userId]
    );
    const shared = await pool.query(
      'SELECT t.* FROM trips t JOIN trip_shares s ON t.id = s.trip_id WHERE s.shared_with_user_id = $1 ORDER BY t.created_at DESC',
      [req.userId]
    );
    res.json({ trips: [...owned.rows, ...shared.rows] });
  } catch (err) {
    console.error('Get trips error:', err);
    res.status(500).json({ error: 'Failed to fetch trips' });
  }
};

const getTrip = async (req, res) => {
  try {
    const { id } = req.params;
    const result = await pool.query(
      'SELECT * FROM trips WHERE id = $1 AND (user_id = $2 OR id IN (SELECT trip_id FROM trip_shares WHERE shared_with_user_id = $2))',
      [id, req.userId]
    );
    if (result.rows.length === 0) return res.status(404).json({ error: 'Trip not found' });
    res.json({ trip: result.rows[0] });
  } catch (err) {
    console.error('Get trip error:', err);
    res.status(500).json({ error: 'Failed to fetch trip' });
  }
};

const addTrip = async (req, res) => {
  try {
    const { name, destination, start_date, end_date, budget } = req.body;
    if (!name) return res.status(400).json({ error: 'Trip name required' });

    const result = await pool.query(
      'INSERT INTO trips (user_id, name, destination, start_date, end_date, budget) VALUES ($1, $2, $3, $4, $5, $6) RETURNING *',
      [req.userId, name, destination || null, start_date || null, end_date || null, budget || 0]
    );
    res.status(201).json({ trip: result.rows[0] });
  } catch (err) {
    console.error('Add trip error:', err);
    res.status(500).json({ error: 'Failed to add trip' });
  }
};

const updateTrip = async (req, res) => {
  try {
    const { id } = req.params;
    const { name, destination, start_date, end_date, budget } = req.body;
    const result = await pool.query(
      'UPDATE trips SET name = COALESCE($1, name), destination = COALESCE($2, destination), start_date = COALESCE($3, start_date), end_date = COALESCE($4, end_date), budget = COALESCE($5, budget) WHERE id = $6 AND user_id = $7 RETURNING *',
      [name, destination, start_date, end_date, budget, id, req.userId]
    );
    if (result.rows.length === 0) return res.status(404).json({ error: 'Trip not found' });
    res.json({ trip: result.rows[0] });
  } catch (err) {
    console.error('Update trip error:', err);
    res.status(500).json({ error: 'Failed to update trip' });
  }
};

const deleteTrip = async (req, res) => {
  try {
    const { id } = req.params;
    const result = await pool.query(
      'DELETE FROM trips WHERE id = $1 AND user_id = $2 RETURNING id',
      [id, req.userId]
    );
    if (result.rows.length === 0) return res.status(404).json({ error: 'Trip not found' });
    res.json({ message: 'Trip deleted' });
  } catch (err) {
    console.error('Delete trip error:', err);
    res.status(500).json({ error: 'Failed to delete trip' });
  }
};

const getMembers = async (req, res) => {
  try {
    const { tripId } = req.params;
    const result = await pool.query(
      'SELECT * FROM trip_members WHERE trip_id = $1 ORDER BY created_at',
      [tripId]
    );
    res.json({ members: result.rows });
  } catch (err) {
    console.error('Get members error:', err);
    res.status(500).json({ error: 'Failed to fetch members' });
  }
};

const addMember = async (req, res) => {
  try {
    const { tripId } = req.params;
    const { name, email, phone, contribution } = req.body;
    if (!name) return res.status(400).json({ error: 'Member name required' });

    const result = await pool.query(
      'INSERT INTO trip_members (trip_id, name, email, phone, contribution) VALUES ($1, $2, $3, $4, $5) RETURNING *',
      [tripId, name, email || null, phone || null, contribution || 0]
    );
    res.status(201).json({ member: result.rows[0] });
  } catch (err) {
    console.error('Add member error:', err);
    res.status(500).json({ error: 'Failed to add member' });
  }
};

const updateMember = async (req, res) => {
  try {
    const { id } = req.params;
    const { name, email, phone, contribution } = req.body;
    const result = await pool.query(
      'UPDATE trip_members SET name = COALESCE($1, name), email = COALESCE($2, email), phone = COALESCE($3, phone), contribution = COALESCE($4, contribution) WHERE id = $5 RETURNING *',
      [name, email, phone, contribution, id]
    );
    if (result.rows.length === 0) return res.status(404).json({ error: 'Member not found' });
    res.json({ member: result.rows[0] });
  } catch (err) {
    console.error('Update member error:', err);
    res.status(500).json({ error: 'Failed to update member' });
  }
};

const deleteMember = async (req, res) => {
  try {
    const { id } = req.params;
    const result = await pool.query(
      'DELETE FROM trip_members WHERE id = $1 RETURNING id',
      [id]
    );
    if (result.rows.length === 0) return res.status(404).json({ error: 'Member not found' });
    res.json({ message: 'Member deleted' });
  } catch (err) {
    console.error('Delete member error:', err);
    res.status(500).json({ error: 'Failed to delete member' });
  }
};

const getExpenses = async (req, res) => {
  try {
    const { tripId } = req.params;
    const result = await pool.query(
      `SELECT e.*, m.name as paid_by_name FROM trip_expenses e
       LEFT JOIN trip_members m ON e.paid_by_member_id = m.id
       WHERE e.trip_id = $1 ORDER BY e.created_at DESC`,
      [tripId]
    );
    res.json({ expenses: result.rows });
  } catch (err) {
    console.error('Get expenses error:', err);
    res.status(500).json({ error: 'Failed to fetch expenses' });
  }
};

const addExpense = async (req, res) => {
  try {
    const { tripId } = req.params;
    const { paid_by_member_id, title, place, amount, notes, user_email } = req.body;
    if (!title || !amount || !paid_by_member_id) {
      return res.status(400).json({ error: 'Title, amount, and payer required' });
    }

    const userResult = await pool.query('SELECT email FROM users WHERE id = $1', [req.userId]);
    const email = user_email || (userResult.rows[0]?.email) || null;

    const result = await pool.query(
      'INSERT INTO trip_expenses (trip_id, paid_by_member_id, title, place, amount, notes, user_email) VALUES ($1, $2, $3, $4, $5, $6, $7) RETURNING *',
      [tripId, paid_by_member_id, title, place || null, amount, notes || null, email]
    );

    const expenseWithPayer = await pool.query(
      `SELECT e.*, m.name as paid_by_name FROM trip_expenses e
       LEFT JOIN trip_members m ON e.paid_by_member_id = m.id
       WHERE e.id = $1`,
      [result.rows[0].id]
    );
    res.status(201).json({ expense: expenseWithPayer.rows[0] });
  } catch (err) {
    console.error('Add expense error:', err);
    res.status(500).json({ error: 'Failed to add expense' });
  }
};

const deleteExpense = async (req, res) => {
  try {
    const { id } = req.params;
    const result = await pool.query(
      'DELETE FROM trip_expenses WHERE id = $1 RETURNING id',
      [id]
    );
    if (result.rows.length === 0) return res.status(404).json({ error: 'Expense not found' });
    res.json({ message: 'Expense deleted' });
  } catch (err) {
    console.error('Delete expense error:', err);
    res.status(500).json({ error: 'Failed to delete expense' });
  }
};

const shareTrip = async (req, res) => {
  try {
    const { tripId } = req.params;
    const { shared_with_user_id, permission } = req.body;
    if (!shared_with_user_id) return res.status(400).json({ error: 'User ID required' });

    const existing = await pool.query(
      'SELECT id FROM trip_shares WHERE trip_id = $1 AND shared_with_user_id = $2',
      [tripId, shared_with_user_id]
    );
    if (existing.rows.length > 0) {
      return res.status(409).json({ error: 'Already shared with this user' });
    }

    const result = await pool.query(
      'INSERT INTO trip_shares (trip_id, shared_with_user_id, permission) VALUES ($1, $2, $3) RETURNING *',
      [tripId, shared_with_user_id, permission || 'view']
    );
    res.status(201).json({ share: result.rows[0] });
  } catch (err) {
    console.error('Share trip error:', err);
    res.status(500).json({ error: 'Failed to share trip' });
  }
};

const unshareTrip = async (req, res) => {
  try {
    const { tripId, userId } = req.params;
    const result = await pool.query(
      'DELETE FROM trip_shares WHERE trip_id = $1 AND shared_with_user_id = $2 RETURNING id',
      [tripId, userId]
    );
    if (result.rows.length === 0) return res.status(404).json({ error: 'Share not found' });
    res.json({ message: 'Share removed' });
  } catch (err) {
    console.error('Unshare trip error:', err);
    res.status(500).json({ error: 'Failed to remove share' });
  }
};

const getSettlements = async (req, res) => {
  try {
    const { tripId } = req.params;
    const members = await pool.query('SELECT * FROM trip_members WHERE trip_id = $1', [tripId]);
    const expenses = await pool.query(
      'SELECT paid_by_member_id, SUM(amount) as total FROM trip_expenses WHERE trip_id = $1 GROUP BY paid_by_member_id',
      [tripId]
    );

    const memberMap = {};
    members.rows.forEach(m => { memberMap[m.id] = m; });

    const paidByMember = {};
    expenses.rows.forEach(e => {
      paidByMember[e.paid_by_member_id] = parseFloat(e.total);
    });

    const totalPaid = Object.values(paidByMember).reduce((s, v) => s + v, 0);
    const memberCount = members.rows.length;
    const perHead = memberCount > 0 ? totalPaid / memberCount : 0;

    const settlements = [];
    const balances = {};

    members.rows.forEach(m => {
      const paid = paidByMember[m.id] || 0;
      balances[m.id] = paid - perHead;
    });

    const debtors = Object.entries(balances).filter(([_, b]) => b < 0).sort((a, b) => a[1] - b[1]);
    const creditors = Object.entries(balances).filter(([_, b]) => b > 0).sort((a, b) => b[1] - a[1]);

    let di = 0, ci = 0;
    while (di < debtors.length && ci < creditors.length) {
      const debtorId = parseInt(debtors[di][0]);
      const creditorId = parseInt(creditors[ci][0]);
      let debtAmount = -debtors[di][1];
      let creditAmount = creditors[ci][1];
      const settleAmount = Math.min(debtAmount, creditAmount);

      if (settleAmount > 1) {
        settlements.push({
          from: memberMap[debtorId]?.name || 'Unknown',
          to: memberMap[creditorId]?.name || 'Unknown',
          amount: Math.round(settleAmount * 100) / 100,
        });
      }

      debtors[di][1] += settleAmount;
      creditors[ci][1] -= settleAmount;
      if (Math.abs(debtors[di][1]) < 1) di++;
      if (Math.abs(creditors[ci][1]) < 1) ci++;
    }

    res.json({
      settlements,
      summary: {
        total_paid: totalPaid,
        per_head: perHead,
        member_count: memberCount,
      },
      balances: Object.entries(balances).map(([memberId, balance]) => ({
        member_id: parseInt(memberId),
        name: memberMap[parseInt(memberId)]?.name || 'Unknown',
        paid: paidByMember[parseInt(memberId)] || 0,
        should_pay: perHead,
        balance: Math.round(balance * 100) / 100,
      })),
    });
  } catch (err) {
    console.error('Settlement error:', err);
    res.status(500).json({ error: 'Failed to calculate settlements' });
  }
};

module.exports = {
  getTrips, getTrip, addTrip, updateTrip, deleteTrip,
  getMembers, addMember, updateMember, deleteMember,
  getExpenses, addExpense, deleteExpense,
  shareTrip, unshareTrip, getSettlements,
};
