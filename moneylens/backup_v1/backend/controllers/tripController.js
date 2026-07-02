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
    const { name, destination, start_date, end_date, budget, trip_mode } = req.body;
    if (!name) return res.status(400).json({ error: 'Trip name required' });
    const mode = trip_mode === 'expense_split' ? 'expense_split' : 'shared_fund';

    const result = await pool.query(
      'INSERT INTO trips (user_id, name, destination, start_date, end_date, budget, trip_mode) VALUES ($1, $2, $3, $4, $5, $6, $7) RETURNING *',
      [req.userId, name, destination || null, start_date || null, end_date || null, budget || 0, mode]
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
    const { name, destination, start_date, end_date, budget, trip_mode } = req.body;
    const result = await pool.query(
      'UPDATE trips SET name = COALESCE($1, name), destination = COALESCE($2, destination), start_date = COALESCE($3, start_date), end_date = COALESCE($4, end_date), budget = COALESCE($5, budget), trip_mode = COALESCE($6, trip_mode) WHERE id = $7 AND user_id = $8 RETURNING *',
      [name, destination, start_date, end_date, budget, trip_mode, id, req.userId]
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

const updateExpense = async (req, res) => {
  try {
    const { id } = req.params;
    const { paid_by_member_id, title, place, amount, notes } = req.body;
    const result = await pool.query(
      `UPDATE trip_expenses SET
        paid_by_member_id = COALESCE($1, paid_by_member_id),
        title = COALESCE($2, title),
        place = COALESCE($3, place),
        amount = COALESCE($4, amount),
        notes = COALESCE($5, notes)
       WHERE id = $6 RETURNING *`,
      [paid_by_member_id, title, place, amount, notes, id]
    );
    if (result.rows.length === 0) return res.status(404).json({ error: 'Expense not found' });

    const expenseWithPayer = await pool.query(
      `SELECT e.*, m.name as paid_by_name FROM trip_expenses e
       LEFT JOIN trip_members m ON e.paid_by_member_id = m.id
       WHERE e.id = $1`,
      [id]
    );
    res.json({ expense: expenseWithPayer.rows[0] });
  } catch (err) {
    console.error('Update expense error:', err);
    res.status(500).json({ error: 'Failed to update expense' });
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

const setFundReceiver = async (req, res) => {
  try {
    const { tripId } = req.params;
    const { member_id } = req.body;
    if (!member_id) return res.status(400).json({ error: 'Member ID required' });

    const member = await pool.query(
      'SELECT id FROM trip_members WHERE id = $1 AND trip_id = $2',
      [member_id, tripId]
    );
    if (member.rows.length === 0) return res.status(404).json({ error: 'Member not found in this trip' });

    const result = await pool.query(
      'UPDATE trips SET fund_receiver_id = $1 WHERE id = $2 RETURNING fund_receiver_id',
      [member_id, tripId]
    );
    if (result.rows.length === 0) return res.status(404).json({ error: 'Trip not found' });
    res.json({ fund_receiver_id: result.rows[0].fund_receiver_id });
  } catch (err) {
    console.error('Set fund receiver error:', err);
    res.status(500).json({ error: 'Failed to set fund receiver' });
  }
};

const getFundReceiver = async (req, res) => {
  try {
    const { tripId } = req.params;
    const result = await pool.query(
      `SELECT t.fund_receiver_id, m.name, m.email, m.phone
       FROM trips t LEFT JOIN trip_members m ON t.fund_receiver_id = m.id
       WHERE t.id = $1`,
      [tripId]
    );
    if (result.rows.length === 0) return res.status(404).json({ error: 'Trip not found' });
    res.json({ fund_receiver: result.rows[0] });
  } catch (err) {
    console.error('Get fund receiver error:', err);
    res.status(500).json({ error: 'Failed to get fund receiver' });
  }
};

const addContribution = async (req, res) => {
  try {
    const { tripId } = req.params;
    const { from_member_id, to_member_id, amount } = req.body;
    if (!from_member_id || !to_member_id || amount == null) {
      return res.status(400).json({ error: 'from_member_id, to_member_id, and amount required' });
    }
    if (amount < 0) return res.status(400).json({ error: 'Amount cannot be negative' });

    const result = await pool.query(
      'INSERT INTO trip_contributions (trip_id, from_member_id, to_member_id, amount) VALUES ($1, $2, $3, $4) RETURNING *',
      [tripId, from_member_id, to_member_id, amount]
    );

    const contributionWithNames = await pool.query(
      `SELECT c.*, fm.name as from_name, tm.name as to_name
       FROM trip_contributions c
       LEFT JOIN trip_members fm ON c.from_member_id = fm.id
       LEFT JOIN trip_members tm ON c.to_member_id = tm.id
       WHERE c.id = $1`,
      [result.rows[0].id]
    );
    res.status(201).json({ contribution: contributionWithNames.rows[0] });
  } catch (err) {
    console.error('Add contribution error:', err);
    res.status(500).json({ error: 'Failed to add contribution' });
  }
};

const getContributions = async (req, res) => {
  try {
    const { tripId } = req.params;
    const result = await pool.query(
      `SELECT c.*, fm.name as from_name, tm.name as to_name
       FROM trip_contributions c
       LEFT JOIN trip_members fm ON c.from_member_id = fm.id
       LEFT JOIN trip_members tm ON c.to_member_id = tm.id
       WHERE c.trip_id = $1 ORDER BY c.created_at DESC`,
      [tripId]
    );
    res.json({ contributions: result.rows });
  } catch (err) {
    console.error('Get contributions error:', err);
    res.status(500).json({ error: 'Failed to fetch contributions' });
  }
};

const updateContribution = async (req, res) => {
  try {
    const { id } = req.params;
    const { from_member_id, to_member_id, amount } = req.body;
    const result = await pool.query(
      'UPDATE trip_contributions SET from_member_id = COALESCE($1, from_member_id), to_member_id = COALESCE($2, to_member_id), amount = COALESCE($3, amount) WHERE id = $4 RETURNING *',
      [from_member_id, to_member_id, amount, id]
    );
    if (result.rows.length === 0) return res.status(404).json({ error: 'Contribution not found' });

    const contribWithNames = await pool.query(
      `SELECT c.*, fm.name as from_name, tm.name as to_name
       FROM trip_contributions c
       LEFT JOIN trip_members fm ON c.from_member_id = fm.id
       LEFT JOIN trip_members tm ON c.to_member_id = tm.id
       WHERE c.id = $1`,
      [id]
    );
    res.json({ contribution: contribWithNames.rows[0] });
  } catch (err) {
    console.error('Update contribution error:', err);
    res.status(500).json({ error: 'Failed to update contribution' });
  }
};

const deleteContribution = async (req, res) => {
  try {
    const { id } = req.params;
    const result = await pool.query(
      'DELETE FROM trip_contributions WHERE id = $1 RETURNING id',
      [id]
    );
    if (result.rows.length === 0) return res.status(404).json({ error: 'Contribution not found' });
    res.json({ message: 'Contribution deleted' });
  } catch (err) {
    console.error('Delete contribution error:', err);
    res.status(500).json({ error: 'Failed to delete contribution' });
  }
};

const getSettlements = async (req, res) => {
  try {
    const { tripId } = req.params;

    const tripResult = await pool.query(
      'SELECT id, fund_receiver_id, personal_expense_mode, trip_mode FROM trips WHERE id = $1',
      [tripId]
    );
    if (tripResult.rows.length === 0) return res.status(404).json({ error: 'Trip not found' });
    const trip = tripResult.rows[0];
    const tripMode = trip.trip_mode || 'shared_fund';

    const members = await pool.query('SELECT * FROM trip_members WHERE trip_id = $1 ORDER BY created_at', [tripId]);
    const memberCount = members.rows.length;
    const memberMap = {};
    members.rows.forEach(m => { memberMap[m.id] = m; });

    const expenseTotal = await pool.query('SELECT SUM(amount) as total FROM trip_expenses WHERE trip_id = $1', [tripId]);
    const totalExpenses = parseFloat(expenseTotal.rows[0]?.total || 0);

    if (totalExpenses <= 0) {
      return res.status(400).json({ error: 'No expenses added', code: 'NO_EXPENSES' });
    }
    if (memberCount < 2) {
      return res.status(400).json({ error: 'At least 2 members required', code: 'FEW_MEMBERS' });
    }

    // -- EXPENSE SPLIT MODE --
    if (tripMode === 'expense_split') {
      // Get individual member expense totals
      const memberExpenses = await pool.query(
        'SELECT paid_by_member_id, SUM(amount) as total FROM trip_expenses WHERE trip_id = $1 GROUP BY paid_by_member_id',
        [tripId]
      );
      const paidByMember = {};
      memberExpenses.rows.forEach(r => {
        paidByMember[r.paid_by_member_id] = parseFloat(r.total);
      });

      const perHeadShare = totalExpenses / memberCount;

      const balances = [];
      members.rows.forEach(m => {
        const memberPaid = paidByMember[m.id] || 0;
        const balance = memberPaid - perHeadShare;
        balances.push({
          member_id: m.id,
          name: m.name,
          paid: Math.round(memberPaid * 100) / 100,
          share: Math.round(perHeadShare * 100) / 100,
          balance: Math.round(balance * 100) / 100,
        });
      });

      // Build settlement transfers: debtors (balance < 0) pay creditors (balance > 0)
      const settlements = [];
      const withPos = balances.filter(b => b.balance > 0).sort((a, b) => b.balance - a.balance);
      const withNeg = balances.filter(b => b.balance < 0).sort((a, b) => a.balance - b.balance);

      let pi = 0, ni = 0;
      while (pi < withPos.length && ni < withNeg.length) {
        const pos = withPos[pi];
        const neg = withNeg[ni];
        const settleAmount = Math.min(pos.balance, -neg.balance);
        if (settleAmount > 1) {
          settlements.push({
            from: neg.name,
            to: pos.name,
            amount: Math.round(settleAmount * 100) / 100,
          });
        }
        withPos[pi].balance -= settleAmount;
        withNeg[ni].balance += settleAmount;
        if (withPos[pi].balance < 1) pi++;
        if (withNeg[ni].balance > -1) ni++;
      }

      return res.json({
        mode: 'expense_split',
        settlements,
        summary: {
          total_expenses: Math.round(totalExpenses * 100) / 100,
          per_head_share: Math.round(perHeadShare * 100) / 100,
          member_count: memberCount,
        },
        balances,
      });
    }

    // -- SHARED FUND MODE --
    const fundReceiverId = trip.fund_receiver_id;
    if (!fundReceiverId) {
      return res.status(400).json({ error: 'No fund receiver selected', code: 'NO_FUND_RECEIVER' });
    }

    const contributions = await pool.query(
      'SELECT from_member_id, SUM(amount) as total FROM trip_contributions WHERE trip_id = $1 GROUP BY from_member_id',
      [tripId]
    );
    const contribByMember = {};
    contributions.rows.forEach(c => {
      contribByMember[c.from_member_id] = parseFloat(c.total);
    });
    const totalContributions = Object.values(contribByMember).reduce((s, v) => s + v, 0);

    if (totalContributions <= 0) {
      return res.status(400).json({ error: 'No contributions added', code: 'NO_CONTRIBUTIONS' });
    }

    const perHeadShare = totalExpenses / memberCount;
    const remainingPool = totalContributions - totalExpenses;

    const balances = [];
    members.rows.forEach(m => {
      const memberContrib = contribByMember[m.id] || 0;
      const balance = memberContrib - perHeadShare;
      let refundAmount = 0;
      if (remainingPool > 0 && totalContributions > 0) {
        refundAmount = (memberContrib / totalContributions) * remainingPool;
      }
      balances.push({
        member_id: m.id,
        name: m.name,
        contribution: Math.round(memberContrib * 100) / 100,
        share: Math.round(perHeadShare * 100) / 100,
        balance: Math.round(balance * 100) / 100,
        refund_amount: Math.round(refundAmount * 100) / 100,
        net_settlement: Math.round((balance - refundAmount) * 100) / 100,
      });
    });

    const settlements = [];
    const withPos = balances.filter(b => b.net_settlement > 0).sort((a, b) => b.net_settlement - a.net_settlement);
    const withNeg = balances.filter(b => b.net_settlement < 0).sort((a, b) => a.net_settlement - b.net_settlement);

    let pi = 0, ni = 0;
    while (pi < withPos.length && ni < withNeg.length) {
      const pos = withPos[pi];
      const neg = withNeg[ni];
      const settleAmount = Math.min(pos.net_settlement, -neg.net_settlement);
      if (settleAmount > 1) {
        settlements.push({
          from: neg.name,
          to: pos.name,
          amount: Math.round(settleAmount * 100) / 100,
          type: neg.member_id === fundReceiverId ? 'refund_from_receiver' : pos.member_id === fundReceiverId ? 'pay_to_receiver' : 'member_settlement',
        });
      }
      withPos[pi].net_settlement -= settleAmount;
      withNeg[ni].net_settlement += settleAmount;
      if (withPos[pi].net_settlement < 1) pi++;
      if (withNeg[ni].net_settlement > -1) ni++;
    }

    const fundReceiverName = memberMap[fundReceiverId]?.name || 'Unknown';
    const fundReceiverContrib = contribByMember[fundReceiverId] || 0;

    res.json({
      mode: 'shared_fund',
      settlements,
      fund_receiver: { id: fundReceiverId, name: fundReceiverName, contribution: fundReceiverContrib },
      summary: {
        total_expenses: Math.round(totalExpenses * 100) / 100,
        total_contributions: Math.round(totalContributions * 100) / 100,
        remaining_pool: Math.round(remainingPool * 100) / 100,
        per_head_share: Math.round(perHeadShare * 100) / 100,
        member_count: memberCount,
      },
      balances,
    });
  } catch (err) {
    console.error('Settlement error:', err);
    res.status(500).json({ error: 'Failed to calculate settlements' });
  }
};

// ── Invitation endpoints ──

const sendInvitation = async (req, res) => {
  try {
    const { tripId } = req.params;
    const { receiver_id } = req.body;
    if (!receiver_id) return res.status(400).json({ error: 'Receiver ID required' });

    const existing = await pool.query(
      'SELECT id, status FROM trip_invitations WHERE trip_id = $1 AND receiver_id = $2',
      [tripId, receiver_id]
    );
    if (existing.rows.length > 0) {
      if (existing.rows[0].status === 'pending') {
        return res.status(409).json({ error: 'Invitation already sent' });
      }
      await pool.query(
        'UPDATE trip_invitations SET status = $1, updated_at = NOW() WHERE id = $2',
        ['pending', existing.rows[0].id]
      );
      return res.json({ message: 'Invitation resent' });
    }

    const shared = await pool.query(
      'SELECT id FROM trip_shares WHERE trip_id = $1 AND shared_with_user_id = $2',
      [tripId, receiver_id]
    );
    if (shared.rows.length > 0) {
      return res.status(409).json({ error: 'Already shared with this user' });
    }

    const result = await pool.query(
      'INSERT INTO trip_invitations (trip_id, sender_id, receiver_id) VALUES ($1, $2, $3) RETURNING *',
      [tripId, req.userId, receiver_id]
    );

    // Create in-app notification for the receiver
    const tripResult = await pool.query('SELECT name FROM trips WHERE id = $1', [tripId]);
    const tripName = tripResult.rows.length > 0 ? tripResult.rows[0].name : 'a trip';
    await pool.query(
      'INSERT INTO notifications (user_id, type, title, message, data) VALUES ($1, $2, $3, $4, $5)',
      [
        receiver_id,
        'trip_invitation',
        'Trip Invitation',
        `You have been invited to join "${tripName}"`,
        JSON.stringify({ trip_id: tripId, invitation_id: result.rows[0].id })
      ]
    );

    res.status(201).json({ invitation: result.rows[0] });
  } catch (err) {
    console.error('Send invitation error:', err);
    res.status(500).json({ error: 'Failed to send invitation' });
  }
};

const respondToInvitation = async (req, res) => {
  try {
    const { invitationId } = req.params;
    const { status } = req.body;
    if (!['accepted', 'declined'].includes(status)) {
      return res.status(400).json({ error: 'Status must be accepted or declined' });
    }

    const inv = await pool.query(
      'SELECT * FROM trip_invitations WHERE id = $1 AND receiver_id = $2',
      [invitationId, req.userId]
    );
    if (inv.rows.length === 0) return res.status(404).json({ error: 'Invitation not found' });
    if (inv.rows[0].status !== 'pending') return res.status(400).json({ error: 'Invitation already responded' });

    await pool.query(
      'UPDATE trip_invitations SET status = $1, updated_at = NOW() WHERE id = $2',
      [status, invitationId]
    );

    if (status === 'accepted') {
      const invData = inv.rows[0];
      const existingShare = await pool.query(
        'SELECT id FROM trip_shares WHERE trip_id = $1 AND shared_with_user_id = $2',
        [invData.trip_id, req.userId]
      );
      if (existingShare.rows.length === 0) {
        await pool.query(
          'INSERT INTO trip_shares (trip_id, shared_with_user_id, permission) VALUES ($1, $2, $3)',
          [invData.trip_id, req.userId, 'view']
        );
      }

      // Add user as a trip member
      const userResult = await pool.query(
        'SELECT name, email, phone FROM users WHERE id = $1',
        [req.userId]
      );
      if (userResult.rows.length > 0) {
        const user = userResult.rows[0];
        const existingMember = await pool.query(
          'SELECT id FROM trip_members WHERE trip_id = $1 AND user_uuid = $2',
          [invData.trip_id, req.userId]
        );
        if (existingMember.rows.length === 0) {
          await pool.query(
            'INSERT INTO trip_members (trip_id, user_uuid, name, email, phone, role) VALUES ($1, $2, $3, $4, $5, $6)',
            [invData.trip_id, req.userId, user.name, user.email, user.phone, 'member']
          );
        }
      }
    }

    const updated = await pool.query('SELECT * FROM trip_invitations WHERE id = $1', [invitationId]);
    res.json({ invitation: updated.rows[0] });
  } catch (err) {
    console.error('Respond to invitation error:', err);
    res.status(500).json({ error: 'Failed to respond to invitation' });
  }
};

const getTripInvitations = async (req, res) => {
  try {
    const { tripId } = req.params;
    const result = await pool.query(
      `SELECT i.*, u.user_id AS receiver_user_id, u.name AS receiver_name, u.email AS receiver_email, u.profile_picture AS receiver_profile_picture
       FROM trip_invitations i
       JOIN users u ON i.receiver_id = u.id
       WHERE i.trip_id = $1
       ORDER BY i.created_at DESC`,
      [tripId]
    );
    res.json({ invitations: result.rows });
  } catch (err) {
    console.error('Get trip invitations error:', err);
    res.status(500).json({ error: 'Failed to fetch invitations' });
  }
};

const getMyInvitations = async (req, res) => {
  try {
    const result = await pool.query(
      `SELECT i.*, t.name AS trip_name, t.destination AS trip_destination,
              u.user_id AS sender_user_id, u.name AS sender_name, u.profile_picture AS sender_profile_picture
       FROM trip_invitations i
       JOIN trips t ON i.trip_id = t.id
       JOIN users u ON i.sender_id = u.id
       WHERE i.receiver_id = $1 AND i.status = 'pending'
       ORDER BY i.created_at DESC`,
      [req.userId]
    );
    res.json({ invitations: result.rows });
  } catch (err) {
    console.error('Get my invitations error:', err);
    res.status(500).json({ error: 'Failed to fetch invitations' });
  }
};

const cancelInvitation = async (req, res) => {
  try {
    const { invitationId } = req.params;
    const result = await pool.query(
      "DELETE FROM trip_invitations WHERE id = $1 AND sender_id = $2 AND status = 'pending' RETURNING id",
      [invitationId, req.userId]
    );
    if (result.rows.length === 0) return res.status(404).json({ error: 'Invitation not found or already responded' });
    res.json({ message: 'Invitation cancelled' });
  } catch (err) {
    console.error('Cancel invitation error:', err);
    res.status(500).json({ error: 'Failed to cancel invitation' });
  }
};

module.exports = {
  getTrips, getTrip, addTrip, updateTrip, deleteTrip,
  getMembers, addMember, updateMember, deleteMember,
  getExpenses, addExpense, updateExpense, deleteExpense,
  shareTrip, unshareTrip, getSettlements,
  setFundReceiver, getFundReceiver,
  addContribution, getContributions, updateContribution, deleteContribution,
  sendInvitation, respondToInvitation, getTripInvitations, getMyInvitations, cancelInvitation,
};
