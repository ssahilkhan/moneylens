const { pool } = require('../config/database');

// ─── MEMBERS ────────────────────────────────────────────────────────────────

const getFamilyMembers = async (req, res) => {
  try {
    const result = await pool.query(
      'SELECT * FROM family_members WHERE user_id = $1 ORDER BY created_at DESC',
      [req.userId]
    );
    res.json({ members: result.rows });
  } catch (err) {
    console.error('Get family members error:', err);
    res.status(500).json({ error: 'Failed to fetch family members' });
  }
};

const addFamilyMember = async (req, res) => {
  try {
    const { name, relationship, profile_picture, birthday, date_of_birth, occupation, phone, email, monthly_income, status, notes } = req.body;
    if (!name || !relationship) {
      return res.status(400).json({ error: 'Name and relationship required' });
    }
    const result = await pool.query(
      `INSERT INTO family_members (user_id, name, relationship, profile_picture, birthday, date_of_birth, occupation, phone, email, monthly_income, status, notes)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12) RETURNING *`,
      [req.userId, name, relationship, profile_picture || null, birthday || null, date_of_birth || null, occupation || null, phone || null, email || null, monthly_income || 0, status || 'active', notes || null]
    );
    await addTimelineEntry(req.userId, 'member_added', `Family member added: ${name}`, null, result.rows[0].id.toString());
    res.status(201).json({ member: result.rows[0] });
  } catch (err) {
    console.error('Add family member error:', err);
    res.status(500).json({ error: 'Failed to add family member' });
  }
};

const updateFamilyMember = async (req, res) => {
  try {
    const { id } = req.params;
    const { name, relationship, profile_picture, birthday, date_of_birth, occupation, phone, email, monthly_income, status, notes } = req.body;
    const result = await pool.query(
      `UPDATE family_members SET
        name = COALESCE($1, name),
        relationship = COALESCE($2, relationship),
        profile_picture = COALESCE($3, profile_picture),
        birthday = COALESCE($4, birthday),
        date_of_birth = COALESCE($5, date_of_birth),
        occupation = COALESCE($6, occupation),
        phone = COALESCE($7, phone),
        email = COALESCE($8, email),
        monthly_income = COALESCE($9, monthly_income),
        status = COALESCE($10, status),
        notes = COALESCE($11, notes)
       WHERE id = $12 AND user_id = $13 RETURNING *`,
      [name, relationship, profile_picture, birthday, date_of_birth, occupation, phone, email, monthly_income, status, notes, id, req.userId]
    );
    if (result.rows.length === 0) {
      return res.status(404).json({ error: 'Family member not found' });
    }
    res.json({ member: result.rows[0] });
  } catch (err) {
    console.error('Update family member error:', err);
    res.status(500).json({ error: 'Failed to update family member' });
  }
};

const deleteFamilyMember = async (req, res) => {
  try {
    const { id } = req.params;
    const member = await pool.query('SELECT name FROM family_members WHERE id = $1 AND user_id = $2', [id, req.userId]);
    await pool.query('DELETE FROM family_members WHERE id = $1 AND user_id = $2', [id, req.userId]);
    if (member.rows.length > 0) {
      await addTimelineEntry(req.userId, 'member_removed', `Family member removed: ${member.rows[0].name}`, null, id);
    }
    res.json({ message: 'Family member deleted' });
  } catch (err) {
    console.error('Delete family member error:', err);
    res.status(500).json({ error: 'Failed to delete family member' });
  }
};

const getFamilyMemberById = async (req, res) => {
  try {
    const { id } = req.params;
    const member = await pool.query('SELECT * FROM family_members WHERE id = $1 AND user_id = $2', [id, req.userId]);
    if (member.rows.length === 0) {
      return res.status(404).json({ error: 'Family member not found' });
    }
    const memberData = member.rows[0];

    const expenses = await pool.query(
      'SELECT COALESCE(SUM(amount), 0) as total FROM expenses WHERE user_id = $1 AND beneficiary = $2',
      [req.userId, memberData.name]
    );
    const income = await pool.query(
      'SELECT COALESCE(SUM(amount), 0) as total FROM income_transactions WHERE user_id = $1 AND source_name = $2',
      [req.userId, memberData.name]
    );
    const goals = await pool.query(
      `SELECT fg.*, COALESCE(fgc.total, 0) as contributed FROM family_goals fg
       LEFT JOIN (SELECT goal_id, SUM(amount) as total FROM family_goal_contributions WHERE member_id = $1 GROUP BY goal_id) fgc ON fgc.goal_id = fg.id
       WHERE fg.user_id = $2 ORDER BY fg.created_at DESC`,
      [id, req.userId]
    );
    const sharedExpenses = await pool.query(
      'SELECT COUNT(*) as count, COALESCE(SUM(amount), 0) as total FROM family_shared_expenses WHERE user_id = $1 AND paid_by = $2',
      [req.userId, id]
    );
    const trips = await pool.query(
      `SELECT COUNT(DISTINCT tm.trip_id) as count FROM trip_members tm
       JOIN trips t ON t.id = tm.trip_id WHERE t.user_id = $1 AND tm.name = $2`,
      [req.userId, memberData.name]
    );
    const investments = await pool.query(
      'SELECT COALESCE(SUM(amount), 0) as total FROM investments WHERE user_id = $1',
      [req.userId]
    );
    const emergencyFund = await pool.query(
      'SELECT COALESCE(SUM(amount), 0) as total FROM emergency_fund_contributions WHERE member_id = $1',
      [id]
    );
    const savings = (income.rows[0].total || 0) - (expenses.rows[0].total || 0);
    const netWorth = savings + (investments.rows[0].total || 0);

    res.json({
      member: memberData,
      profile: {
        income_summary: parseFloat(income.rows[0].total || 0),
        expense_summary: parseFloat(expenses.rows[0].total || 0),
        savings: parseFloat(savings),
        investments: parseFloat(investments.rows[0].total || 0),
        net_worth: parseFloat(netWorth),
        goals: goals.rows,
        shared_expenses: parseFloat(sharedExpenses.rows[0].total || 0),
        trips_count: parseInt(trips.rows[0].count || 0),
        emergency_fund_contributions: parseFloat(emergencyFund.rows[0].total || 0),
      }
    });
  } catch (err) {
    console.error('Get family member detail error:', err);
    res.status(500).json({ error: 'Failed to fetch member details' });
  }
};

// ─── DASHBOARD ───────────────────────────────────────────────────────────────

const getFamilyDashboard = async (req, res) => {
  try {
    const members = await pool.query(
      'SELECT id, name, relationship, monthly_income, status FROM family_members WHERE user_id = $1 ORDER BY created_at DESC',
      [req.userId]
    );

    const income = await pool.query(
      `SELECT COALESCE(SUM(fsi.amount), 0) as total FROM family_shared_income fsi
       WHERE fsi.user_id = $1 AND fsi.date >= date_trunc('month', CURRENT_DATE)`,
      [req.userId]
    );
    const individualIncome = await pool.query(
      `SELECT COALESCE(SUM(amount), 0) as total FROM income_transactions
       WHERE user_id = $1 AND date >= date_trunc('month', CURRENT_DATE)`,
      [req.userId]
    );
    const totalIncome = parseFloat(income.rows[0].total || 0) + parseFloat(individualIncome.rows[0].total || 0);

    const expense = await pool.query(
      `SELECT COALESCE(SUM(fse.amount), 0) as total FROM family_shared_expenses fse
       WHERE fse.user_id = $1 AND fse.date >= date_trunc('month', CURRENT_DATE)`,
      [req.userId]
    );
    const individualExpense = await pool.query(
      `SELECT COALESCE(SUM(amount), 0) as total FROM expenses
       WHERE user_id = $1 AND date >= date_trunc('month', CURRENT_DATE)`,
      [req.userId]
    );
    const totalExpense = parseFloat(expense.rows[0].total || 0) + parseFloat(individualExpense.rows[0].total || 0);

    const savings = totalIncome - totalExpense;

    const investments = await pool.query(
      'SELECT COALESCE(SUM(amount), 0) as total FROM investments WHERE user_id = $1',
      [req.userId]
    );
    const netWorth = savings + parseFloat(investments.rows[0].total || 0);

    const goals = await pool.query(
      'SELECT COUNT(*) as total, COUNT(*) FILTER (WHERE current_amount >= target_amount) as completed FROM family_goals WHERE user_id = $1',
      [req.userId]
    );
    const goalCount = parseInt(goals.rows[0].total || 0);
    const completedGoals = parseInt(goals.rows[0].completed || 0);
    const goalCompletionRate = goalCount > 0 ? (completedGoals / goalCount) * 100 : 0;

    const emergencyFund = await pool.query(
      'SELECT current_amount, target_amount FROM emergency_funds WHERE user_id = $1',
      [req.userId]
    );
    const ef = emergencyFund.rows[0] || { current_amount: 0, target_amount: 0 };
    const efRatio = ef.target_amount > 0 ? (parseFloat(ef.current_amount) / parseFloat(ef.target_amount)) * 100 : 0;

    const memberIncome = await pool.query(
      'SELECT COALESCE(SUM(monthly_income), 0) as total FROM family_members WHERE user_id = $1 AND status = $2',
      [req.userId, 'active']
    );
    const totalMemberIncome = parseFloat(memberIncome.rows[0].total || 0);

    const savingsRate = totalIncome > 0 ? (savings / totalIncome) * 100 : 0;

    const debtRatio = totalIncome > 0 ? (totalExpense / totalIncome) * 100 : 0;

    let healthScore = 0;
    if (savingsRate >= 20) healthScore += 25;
    else if (savingsRate >= 10) healthScore += 15;
    else healthScore += 5;
    if (efRatio >= 100) healthScore += 25;
    else if (efRatio >= 50) healthScore += 15;
    else healthScore += 5;
    healthScore += Math.min(Math.round(goalCompletionRate / 4), 20);
    if (debtRatio <= 30) healthScore += 20;
    else if (debtRatio <= 50) healthScore += 10;
    else healthScore += 5;
    healthScore += Math.min(Math.round((parseFloat(investments.rows[0].total || 0) / (totalIncome || 1)) * 2), 10);

    let healthLabel = 'Needs Improvement';
    if (healthScore >= 80) healthLabel = 'Excellent';
    else if (healthScore >= 60) healthLabel = 'Good';

    res.json({
      dashboard: {
        total_income: totalIncome + totalMemberIncome,
        total_expenses: totalExpense,
        total_savings: savings,
        net_worth: netWorth,
        health_score: Math.min(healthScore, 100),
        health_label: healthLabel,
        savings_rate: parseFloat(savingsRate.toFixed(1)),
        goal_completion_rate: parseFloat(goalCompletionRate.toFixed(1)),
        emergency_fund_ratio: parseFloat(efRatio.toFixed(1)),
        debt_ratio: parseFloat(debtRatio.toFixed(1)),
        member_count: members.rows.length,
        active_member_count: members.rows.filter(m => m.status === 'active').length,
        members: members.rows,
      }
    });
  } catch (err) {
    console.error('Get family dashboard error:', err);
    res.status(500).json({ error: 'Failed to fetch family dashboard' });
  }
};

// ─── ANALYTICS ───────────────────────────────────────────────────────────────

const getFamilyAnalytics = async (req, res) => {
  try {
    const members = await pool.query(
      'SELECT id, name, relationship, monthly_income FROM family_members WHERE user_id = $1 AND status = $2',
      [req.userId, 'active']
    );

    const allExpenses = await pool.query(
      'SELECT amount, category, beneficiary, date FROM expenses WHERE user_id = $1 AND date >= date_trunc(\'year\', CURRENT_DATE)',
      [req.userId]
    );
    const sharedExpenses = await pool.query(
      `SELECT fse.amount, fse.category, fm.name as paid_by_name FROM family_shared_expenses fse
       LEFT JOIN family_members fm ON fm.id = fse.paid_by
       WHERE fse.user_id = $1 AND fse.date >= date_trunc('year', CURRENT_DATE)`,
      [req.userId]
    );

    const income = await pool.query(
      'SELECT amount, source_name, date FROM income_transactions WHERE user_id = $1 AND date >= date_trunc(\'year\', CURRENT_DATE)',
      [req.userId]
    );
    const sharedIncome = await pool.query(
      `SELECT fsi.amount, fm.name as received_by_name FROM family_shared_income fsi
       LEFT JOIN family_members fm ON fm.id = fsi.received_by
       WHERE fsi.user_id = $1 AND fsi.date >= date_trunc('year', CURRENT_DATE)`,
      [req.userId]
    );

    const memberEarnings = {};
    const memberSpending = {};
    const memberSaving = {};
    const memberContributions = {};
    const memberActivity = {};
    members.rows.forEach(m => {
      memberEarnings[m.name] = parseFloat(m.monthly_income || 0);
      memberSpending[m.name] = 0;
      memberSaving[m.name] = 0;
      memberContributions[m.name] = 0;
      memberActivity[m.name] = 0;
    });

    allExpenses.rows.forEach(e => {
      const name = e.beneficiary || 'Unknown';
      memberSpending[name] = (memberSpending[name] || 0) + parseFloat(e.amount);
      memberActivity[name] = (memberActivity[name] || 0) + 1;
    });
    sharedExpenses.rows.forEach(e => {
      const name = e.paid_by_name || 'Unknown';
      memberSpending[name] = (memberSpending[name] || 0) + parseFloat(e.amount);
      memberActivity[name] = (memberActivity[name] || 0) + 1;
    });
    income.rows.forEach(e => {
      const name = e.source_name || 'Unknown';
      memberEarnings[name] = (memberEarnings[name] || 0) + parseFloat(e.amount);
    });
    sharedIncome.rows.forEach(e => {
      const name = e.received_by_name || 'Unknown';
      memberEarnings[name] = (memberEarnings[name] || 0) + parseFloat(e.amount);
    });

    Object.keys(memberEarnings).forEach(k => {
      memberSaving[k] = (memberEarnings[k] || 0) - (memberSpending[k] || 0);
    });

    const contributions = await pool.query(
      `SELECT fm.name, COALESCE(SUM(fgc.amount), 0) as total FROM family_goal_contributions fgc
       JOIN family_members fm ON fm.id = fgc.member_id
       WHERE fm.user_id = $1 GROUP BY fm.name`,
      [req.userId]
    );
    contributions.rows.forEach(c => {
      memberContributions[c.name] = parseFloat(c.total);
    });

    const sortedByEarning = Object.entries(memberEarnings).sort((a, b) => b[1] - a[1]);
    const sortedBySpending = Object.entries(memberSpending).sort((a, b) => b[1] - a[1]);
    const sortedBySaving = Object.entries(memberSaving).sort((a, b) => b[1] - a[1]);
    const sortedByContribution = Object.entries(memberContributions).sort((a, b) => b[1] - a[1]);
    const sortedByActivity = Object.entries(memberActivity).sort((a, b) => b[1] - a[1]);

    const categorySpending = {};
    allExpenses.rows.forEach(e => {
      categorySpending[e.category] = (categorySpending[e.category] || 0) + parseFloat(e.amount);
    });
    sharedExpenses.rows.forEach(e => {
      categorySpending[e.category] = (categorySpending[e.category] || 0) + parseFloat(e.amount);
    });
    const sortedCategories = Object.entries(categorySpending).sort((a, b) => b[1] - a[1]);

    const monthlyTrend = await pool.query(
      `SELECT TO_CHAR(date, 'Mon') as month, EXTRACT(MONTH FROM date) as month_num,
              SUM(amount) as total FROM expenses
       WHERE user_id = $1 AND date >= date_trunc('year', CURRENT_DATE)
       GROUP BY month, month_num ORDER BY month_num`,
      [req.userId]
    );
    const monthlyIncomeTrend = await pool.query(
      `SELECT TO_CHAR(date, 'Mon') as month, EXTRACT(MONTH FROM date) as month_num,
              SUM(amount) as total FROM income_transactions
       WHERE user_id = $1 AND date >= date_trunc('year', CURRENT_DATE)
       GROUP BY month, month_num ORDER BY month_num`,
      [req.userId]
    );

    res.json({
      analytics: {
        highest_earner: sortedByEarning.length > 0 ? { name: sortedByEarning[0][0], amount: sortedByEarning[0][1] } : null,
        highest_spender: sortedBySpending.length > 0 ? { name: sortedBySpending[0][0], amount: sortedBySpending[0][1] } : null,
        highest_saver: sortedBySaving.length > 0 ? { name: sortedBySaving[0][0], amount: sortedBySaving[0][1] } : null,
        most_consistent_contributor: sortedByContribution.length > 0 ? { name: sortedByContribution[0][0], amount: sortedByContribution[0][1] } : null,
        most_active_member: sortedByActivity.length > 0 ? { name: sortedByActivity[0][0], count: sortedByActivity[0][1] } : null,
        largest_expense_category: sortedCategories.length > 0 ? { category: sortedCategories[0][0], amount: sortedCategories[0][1] } : null,
        income_distribution: sortedByEarning.map(([name, amount]) => ({ name, amount })),
        expense_distribution: sortedBySpending.map(([name, amount]) => ({ name, amount })),
        savings_distribution: sortedBySaving.map(([name, amount]) => ({ name, amount })),
        contribution_chart: sortedByContribution.map(([name, amount]) => ({ name, amount })),
        monthly_trend: monthlyTrend.rows.map(r => ({ month: r.month, expenses: parseFloat(r.total || 0) })),
        monthly_income_trend: monthlyIncomeTrend.rows.map(r => ({ month: r.month, income: parseFloat(r.total || 0) })),
      }
    });
  } catch (err) {
    console.error('Get family analytics error:', err);
    res.status(500).json({ error: 'Failed to fetch family analytics' });
  }
};

// ─── SHARED EXPENSES ─────────────────────────────────────────────────────────

const getSharedExpenses = async (req, res) => {
  try {
    const result = await pool.query(
      `SELECT fse.*, fm.name as paid_by_name FROM family_shared_expenses fse
       LEFT JOIN family_members fm ON fm.id = fse.paid_by
       WHERE fse.user_id = $1 ORDER BY fse.date DESC`,
      [req.userId]
    );
    res.json({ shared_expenses: result.rows });
  } catch (err) {
    console.error('Get shared expenses error:', err);
    res.status(500).json({ error: 'Failed to fetch shared expenses' });
  }
};

const addSharedExpense = async (req, res) => {
  try {
    const { expense_name, amount, date, paid_by, shared_among, category, notes } = req.body;
    if (!expense_name || !amount) {
      return res.status(400).json({ error: 'Expense name and amount required' });
    }
    const result = await pool.query(
      `INSERT INTO family_shared_expenses (user_id, expense_name, amount, date, paid_by, shared_among, category, notes)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8) RETURNING *`,
      [req.userId, expense_name, amount, date || new Date(), paid_by || null, shared_among || [], category || 'Other', notes || null]
    );
    await addTimelineEntry(req.userId, 'shared_expense', `Shared expense: ${expense_name}`, amount);
    res.status(201).json({ shared_expense: result.rows[0] });
  } catch (err) {
    console.error('Add shared expense error:', err);
    res.status(500).json({ error: 'Failed to add shared expense' });
  }
};

const updateSharedExpense = async (req, res) => {
  try {
    const { id } = req.params;
    const { expense_name, amount, date, paid_by, shared_among, category, notes } = req.body;
    const result = await pool.query(
      `UPDATE family_shared_expenses SET
        expense_name = COALESCE($1, expense_name),
        amount = COALESCE($2, amount),
        date = COALESCE($3, date),
        paid_by = COALESCE($4, paid_by),
        shared_among = COALESCE($5, shared_among),
        category = COALESCE($6, category),
        notes = COALESCE($7, notes)
       WHERE id = $8 AND user_id = $9 RETURNING *`,
      [expense_name, amount, date, paid_by, shared_among, category, notes, id, req.userId]
    );
    if (result.rows.length === 0) return res.status(404).json({ error: 'Shared expense not found' });
    res.json({ shared_expense: result.rows[0] });
  } catch (err) {
    console.error('Update shared expense error:', err);
    res.status(500).json({ error: 'Failed to update shared expense' });
  }
};

const deleteSharedExpense = async (req, res) => {
  try {
    const { id } = req.params;
    await pool.query('DELETE FROM family_shared_expenses WHERE id = $1 AND user_id = $2', [id, req.userId]);
    res.json({ message: 'Shared expense deleted' });
  } catch (err) {
    console.error('Delete shared expense error:', err);
    res.status(500).json({ error: 'Failed to delete shared expense' });
  }
};

// ─── SHARED INCOME ───────────────────────────────────────────────────────────

const getSharedIncome = async (req, res) => {
  try {
    const result = await pool.query(
      `SELECT fsi.*, fm.name as received_by_name FROM family_shared_income fsi
       LEFT JOIN family_members fm ON fm.id = fsi.received_by
       WHERE fsi.user_id = $1 ORDER BY fsi.date DESC`,
      [req.userId]
    );
    res.json({ shared_income: result.rows });
  } catch (err) {
    console.error('Get shared income error:', err);
    res.status(500).json({ error: 'Failed to fetch shared income' });
  }
};

const addSharedIncome = async (req, res) => {
  try {
    const { source_name, amount, date, received_by, category, notes } = req.body;
    if (!source_name || !amount) {
      return res.status(400).json({ error: 'Source name and amount required' });
    }
    const result = await pool.query(
      `INSERT INTO family_shared_income (user_id, source_name, amount, date, received_by, category, notes)
       VALUES ($1, $2, $3, $4, $5, $6, $7) RETURNING *`,
      [req.userId, source_name, amount, date || new Date(), received_by || null, category || 'Other', notes || null]
    );
    await addTimelineEntry(req.userId, 'shared_income', `Shared income: ${source_name}`, amount);
    res.status(201).json({ shared_income: result.rows[0] });
  } catch (err) {
    console.error('Add shared income error:', err);
    res.status(500).json({ error: 'Failed to add shared income' });
  }
};

const updateSharedIncome = async (req, res) => {
  try {
    const { id } = req.params;
    const { source_name, amount, date, received_by, category, notes } = req.body;
    const result = await pool.query(
      `UPDATE family_shared_income SET
        source_name = COALESCE($1, source_name),
        amount = COALESCE($2, amount),
        date = COALESCE($3, date),
        received_by = COALESCE($4, received_by),
        category = COALESCE($5, category),
        notes = COALESCE($6, notes)
       WHERE id = $7 AND user_id = $8 RETURNING *`,
      [source_name, amount, date, received_by, category, notes, id, req.userId]
    );
    if (result.rows.length === 0) return res.status(404).json({ error: 'Shared income not found' });
    res.json({ shared_income: result.rows[0] });
  } catch (err) {
    console.error('Update shared income error:', err);
    res.status(500).json({ error: 'Failed to update shared income' });
  }
};

const deleteSharedIncome = async (req, res) => {
  try {
    const { id } = req.params;
    await pool.query('DELETE FROM family_shared_income WHERE id = $1 AND user_id = $2', [id, req.userId]);
    res.json({ message: 'Shared income deleted' });
  } catch (err) {
    console.error('Delete shared income error:', err);
    res.status(500).json({ error: 'Failed to delete shared income' });
  }
};

// ─── FAMILY GOALS ────────────────────────────────────────────────────────────

const getFamilyGoals = async (req, res) => {
  try {
    const result = await pool.query(
      `SELECT fg.*, COALESCE(fgc.total_contributed, 0) as total_contributed
       FROM family_goals fg
       LEFT JOIN (SELECT goal_id, SUM(amount) as total_contributed FROM family_goal_contributions GROUP BY goal_id) fgc ON fgc.goal_id = fg.id
       WHERE fg.user_id = $1 ORDER BY fg.created_at DESC`,
      [req.userId]
    );
    const goals = result.rows;
    for (const goal of goals) {
      const contributors = await pool.query(
        `SELECT fm.id, fm.name, fm.relationship, COALESCE(fgc.amount, 0) as amount
         FROM family_goal_contributions fgc
         JOIN family_members fm ON fm.id = fgc.member_id
         WHERE fgc.goal_id = $1 ORDER BY fgc.amount DESC`,
        [goal.id]
      );
      goal.contributors = contributors.rows;
    }
    res.json({ family_goals: goals });
  } catch (err) {
    console.error('Get family goals error:', err);
    res.status(500).json({ error: 'Failed to fetch family goals' });
  }
};

const addFamilyGoal = async (req, res) => {
  try {
    const { title, emoji, target_amount, deadline, category } = req.body;
    if (!title || !target_amount) {
      return res.status(400).json({ error: 'Title and target amount required' });
    }
    const result = await pool.query(
      `INSERT INTO family_goals (user_id, title, emoji, target_amount, deadline, category)
       VALUES ($1, $2, $3, $4, $5, $6) RETURNING *`,
      [req.userId, title, emoji || '🎯', target_amount, deadline || null, category || 'General']
    );
    await addTimelineEntry(req.userId, 'goal_created', `Family goal created: ${title}`, target_amount, result.rows[0].id.toString());
    res.status(201).json({ family_goal: result.rows[0] });
  } catch (err) {
    console.error('Add family goal error:', err);
    res.status(500).json({ error: 'Failed to add family goal' });
  }
};

const updateFamilyGoal = async (req, res) => {
  try {
    const { id } = req.params;
    const { title, emoji, target_amount, current_amount, deadline, category } = req.body;
    const result = await pool.query(
      `UPDATE family_goals SET
        title = COALESCE($1, title),
        emoji = COALESCE($2, emoji),
        target_amount = COALESCE($3, target_amount),
        current_amount = COALESCE($4, current_amount),
        deadline = COALESCE($5, deadline),
        category = COALESCE($6, category)
       WHERE id = $7 AND user_id = $8 RETURNING *`,
      [title, emoji, target_amount, current_amount, deadline, category, id, req.userId]
    );
    if (result.rows.length === 0) return res.status(404).json({ error: 'Family goal not found' });
    res.json({ family_goal: result.rows[0] });
  } catch (err) {
    console.error('Update family goal error:', err);
    res.status(500).json({ error: 'Failed to update family goal' });
  }
};

const deleteFamilyGoal = async (req, res) => {
  try {
    const { id } = req.params;
    await pool.query('DELETE FROM family_goals WHERE id = $1 AND user_id = $2', [id, req.userId]);
    res.json({ message: 'Family goal deleted' });
  } catch (err) {
    console.error('Delete family goal error:', err);
    res.status(500).json({ error: 'Failed to delete family goal' });
  }
};

// ─── FAMILY GOAL CONTRIBUTIONS ───────────────────────────────────────────────

const addGoalContribution = async (req, res) => {
  try {
    const { goal_id, member_id, amount, notes } = req.body;
    if (!goal_id || !member_id || !amount) {
      return res.status(400).json({ error: 'Goal ID, member ID and amount required' });
    }
    const result = await pool.query(
      `INSERT INTO family_goal_contributions (goal_id, member_id, amount, notes)
       VALUES ($1, $2, $3, $4) RETURNING *`,
      [goal_id, member_id, amount, notes || null]
    );
    await pool.query(
      'UPDATE family_goals SET current_amount = current_amount + $1 WHERE id = $2',
      [amount, goal_id]
    );
    const member = await pool.query('SELECT name FROM family_members WHERE id = $1', [member_id]);
    const goal = await pool.query('SELECT title FROM family_goals WHERE id = $1', [goal_id]);
    await addTimelineEntry(req.userId, 'goal_contribution',
      `${member.rows[0]?.name || 'Someone'} contributed ₹${amount} to ${goal.rows[0]?.title || 'goal'}`,
      amount, goal_id.toString());
    res.status(201).json({ contribution: result.rows[0] });
  } catch (err) {
    console.error('Add goal contribution error:', err);
    res.status(500).json({ error: 'Failed to add goal contribution' });
  }
};

// ─── TIMELINE ────────────────────────────────────────────────────────────────

const getFamilyTimeline = async (req, res) => {
  try {
    const { limit = 50, offset = 0 } = req.query;
    const result = await pool.query(
      'SELECT * FROM family_timeline WHERE user_id = $1 ORDER BY event_date DESC, created_at DESC LIMIT $2 OFFSET $3',
      [req.userId, parseInt(limit), parseInt(offset)]
    );
    res.json({ timeline: result.rows });
  } catch (err) {
    console.error('Get family timeline error:', err);
    res.status(500).json({ error: 'Failed to fetch timeline' });
  }
};

async function addTimelineEntry(userId, type, title, amount, relatedId) {
  try {
    await pool.query(
      `INSERT INTO family_timeline (user_id, type, title, amount, related_id)
       VALUES ($1, $2, $3, $4, $5)`,
      [userId, type, title, amount || 0, relatedId || null]
    );
  } catch (err) {
    console.error('Add timeline entry error:', err);
  }
}

// ─── AI INSIGHTS ─────────────────────────────────────────────────────────────

const getFamilyAIInsights = async (req, res) => {
  try {
    const members = await pool.query(
      'SELECT id, name, relationship, monthly_income FROM family_members WHERE user_id = $1 AND status = $2',
      [req.userId, 'active']
    );

    const insights = [];

    if (members.rows.length === 0) {
      return res.json({ insights: [{ type: 'info', message: 'Add family members to get AI-powered insights about your family finances.' }] });
    }

    const totalIncome = members.rows.reduce((sum, m) => sum + parseFloat(m.monthly_income || 0), 0);
    members.rows.forEach(m => {
      const pct = totalIncome > 0 ? ((parseFloat(m.monthly_income || 0) / totalIncome) * 100).toFixed(1) : 0;
      if (parseFloat(pct) > 0) {
        insights.push({
          type: 'income_share',
          message: `${m.name} (${m.relationship}) contributes ${pct}% of family income.`,
          member: m.name,
          percentage: parseFloat(pct),
        });
      }
    });

    const topEarner = members.rows.reduce((best, m) =>
      parseFloat(m.monthly_income || 0) > parseFloat(best.monthly_income || 0) ? m : best, members.rows[0]);
    insights.push({
      type: 'top_earner',
      message: `${topEarner.name} is the highest earner with ₹${parseFloat(topEarner.monthly_income || 0).toLocaleString()} monthly income.`,
      member: topEarner.name,
    });

    const expenseData = await pool.query(
      `SELECT category, SUM(amount) as total FROM expenses
       WHERE user_id = $1 AND date >= date_trunc('month', CURRENT_DATE - INTERVAL '3 months')
       GROUP BY category ORDER BY total DESC`,
      [req.userId]
    );
    if (expenseData.rows.length > 0) {
      const topCat = expenseData.rows[0];
      insights.push({
        type: 'top_expense_category',
        message: `${topCat.category} is the largest expense category at ₹${parseFloat(topCat.total).toLocaleString()} in the last 3 months.`,
        category: topCat.category,
        amount: parseFloat(topCat.total),
      });
    }

    const prevMonthExpense = await pool.query(
      `SELECT COALESCE(SUM(amount), 0) as total FROM expenses
       WHERE user_id = $1 AND date >= date_trunc('month', CURRENT_DATE - INTERVAL '1 month')
       AND date < date_trunc('month', CURRENT_DATE)`,
      [req.userId]
    );
    const currMonthExpense = await pool.query(
      `SELECT COALESCE(SUM(amount), 0) as total FROM expenses
       WHERE user_id = $1 AND date >= date_trunc('month', CURRENT_DATE)`,
      [req.userId]
    );
    const prevExp = parseFloat(prevMonthExpense.rows[0].total || 0);
    const currExp = parseFloat(currMonthExpense.rows[0].total || 0);
    if (prevExp > 0) {
      const change = ((currExp - prevExp) / prevExp * 100).toFixed(1);
      insights.push({
        type: 'expense_trend',
        message: `${parseFloat(change) >= 0 ? 'Increased' : 'Decreased'} expenses by ${Math.abs(parseFloat(change))}% compared to last month.`,
        change: parseFloat(change),
      });
    }

    const prevMemberExpense = await pool.query(
      `SELECT beneficiary, SUM(amount) as total FROM expenses
       WHERE user_id = $1 AND date >= date_trunc('month', CURRENT_DATE - INTERVAL '1 month')
       AND date < date_trunc('month', CURRENT_DATE) GROUP BY beneficiary`,
      [req.userId]
    );
    const currMemberExpense = await pool.query(
      `SELECT beneficiary, SUM(amount) as total FROM expenses
       WHERE user_id = $1 AND date >= date_trunc('month', CURRENT_DATE) GROUP BY beneficiary`,
      [req.userId]
    );
    const prevMap = {};
    prevMemberExpense.rows.forEach(r => { prevMap[r.beneficiary] = parseFloat(r.total || 0); });
    currMemberExpense.rows.forEach(r => {
      const ben = r.beneficiary;
      const curr = parseFloat(r.total || 0);
      const prev = prevMap[ben] || 0;
      if (prev > 0 && members.rows.some(m => m.name === ben)) {
        const pct = ((curr - prev) / prev * 100).toFixed(1);
        if (Math.abs(parseFloat(pct)) >= 5) {
          insights.push({
            type: 'member_expense_change',
            message: `${ben}'s expenses ${parseFloat(pct) >= 0 ? 'increased' : 'decreased'} by ${Math.abs(parseFloat(pct))}%.`,
            member: ben,
            change: parseFloat(pct),
          });
        }
      }
    });

    const prevIncome = await pool.query(
      `SELECT COALESCE(SUM(amount), 0) as total FROM income_transactions
       WHERE user_id = $1 AND date >= date_trunc('month', CURRENT_DATE - INTERVAL '1 month')
       AND date < date_trunc('month', CURRENT_DATE)`,
      [req.userId]
    );
    const currIncome = await pool.query(
      `SELECT COALESCE(SUM(amount), 0) as total FROM income_transactions
       WHERE user_id = $1 AND date >= date_trunc('month', CURRENT_DATE)`,
      [req.userId]
    );
    const prevInc = parseFloat(prevIncome.rows[0].total || 0);
    const currInc = parseFloat(currIncome.rows[0].total || 0);
    if (prevInc > 0 && currInc > 0) {
      const incChange = ((currInc - prevInc) / prevInc * 100).toFixed(1);
      if (Math.abs(parseFloat(incChange)) >= 3) {
        insights.push({
          type: 'income_trend',
          message: `Family income ${parseFloat(incChange) >= 0 ? 'increased' : 'decreased'} by ${Math.abs(parseFloat(incChange))}% compared to last month.`,
          change: parseFloat(incChange),
        });
      }
    }

    const goals = await pool.query(
      'SELECT title, target_amount, current_amount FROM family_goals WHERE user_id = $1 ORDER BY created_at DESC',
      [req.userId]
    );
    goals.rows.forEach(g => {
      const pct = parseFloat(g.target_amount) > 0 ? (parseFloat(g.current_amount) / parseFloat(g.target_amount) * 100).toFixed(1) : 0;
      insights.push({
        type: 'goal_progress',
        message: `Goal "${g.title}" is ${pct}% complete.`,
        goal: g.title,
        progress: parseFloat(pct),
      });
    });

    const ef = await pool.query(
      'SELECT current_amount, target_amount, monthly_contribution FROM emergency_funds WHERE user_id = $1',
      [req.userId]
    );
    if (ef.rows.length > 0 && parseFloat(ef.rows[0].target_amount) > 0) {
      const efPct = (parseFloat(ef.rows[0].current_amount) / parseFloat(ef.rows[0].target_amount) * 100).toFixed(1);
      const mc = parseFloat(ef.rows[0].monthly_contribution || 0);
      const monthsCovered = mc > 0 ? (parseFloat(ef.rows[0].current_amount) / mc).toFixed(1) : 0;
      insights.push({
        type: 'emergency_fund',
        message: `Emergency fund is ${efPct}% funded and can cover ${monthsCovered} months of expenses.`,
        percentage: parseFloat(efPct),
        months_covered: parseFloat(monthsCovered),
      });
    }

    const savings = await pool.query(
      `SELECT COALESCE(SUM(amount), 0) as total FROM income_transactions
       WHERE user_id = $1 AND date >= date_trunc('month', CURRENT_DATE)`,
      [req.userId]
    );
    const spending = await pool.query(
      `SELECT COALESCE(SUM(amount), 0) as total FROM expenses
       WHERE user_id = $1 AND date >= date_trunc('month', CURRENT_DATE)`,
      [req.userId]
    );
    const sav = parseFloat(savings.rows[0].total || 0) - parseFloat(spending.rows[0].total || 0);
    const totalSav = parseFloat(savings.rows[0].total || 0);
    if (totalSav > 0) {
      const sr = (sav / totalSav * 100).toFixed(1);
      insights.push({
        type: 'savings_rate',
        message: `Family savings rate is ${sr}% this month. ${parseFloat(sr) >= 20 ? 'Great job!' : parseFloat(sr) >= 10 ? 'Room for improvement.' : 'Consider reducing expenses.'}`,
        rate: parseFloat(sr),
      });
    }

    res.json({ insights });
  } catch (err) {
    console.error('Get family AI insights error:', err);
    res.status(500).json({ error: 'Failed to generate AI insights' });
  }
};

// ─── REPORTS ─────────────────────────────────────────────────────────────────

const getFamilyReports = async (req, res) => {
  try {
    const result = await pool.query(
      'SELECT * FROM family_reports WHERE user_id = $1 ORDER BY generated_at DESC',
      [req.userId]
    );
    res.json({ reports: result.rows });
  } catch (err) {
    console.error('Get family reports error:', err);
    res.status(500).json({ error: 'Failed to fetch reports' });
  }
};

const generateFamilyReport = async (req, res) => {
  try {
    const { type, title } = req.body;

    const members = await pool.query('SELECT * FROM family_members WHERE user_id = $1', [req.userId]);
    const expenses = await pool.query('SELECT * FROM expenses WHERE user_id = $1 ORDER BY date DESC', [req.userId]);
    const income = await pool.query('SELECT * FROM income_transactions WHERE user_id = $1 ORDER BY date DESC', [req.userId]);
    const sharedExpenses = await pool.query('SELECT * FROM family_shared_expenses WHERE user_id = $1 ORDER BY date DESC', [req.userId]);
    const sharedIncome = await pool.query('SELECT * FROM family_shared_income WHERE user_id = $1 ORDER BY date DESC', [req.userId]);
    const goals = await pool.query('SELECT * FROM family_goals WHERE user_id = $1', [req.userId]);
    const goalContributions = await pool.query(
      'SELECT fgc.* FROM family_goal_contributions fgc JOIN family_goals fg ON fg.id = fgc.goal_id WHERE fg.user_id = $1',
      [req.userId]
    );
    const ef = await pool.query('SELECT * FROM emergency_funds WHERE user_id = $1', [req.userId]);
    const investments = await pool.query('SELECT * FROM investments WHERE user_id = $1', [req.userId]);

    const totalIncome = sharedIncome.rows.reduce((s, r) => s + parseFloat(r.amount || 0), 0) + income.rows.reduce((s, r) => s + parseFloat(r.amount || 0), 0);
    const totalExpense = sharedExpenses.rows.reduce((s, r) => s + parseFloat(r.amount || 0), 0) + expenses.rows.reduce((s, r) => s + parseFloat(r.amount || 0), 0);
    const totalSavings = totalIncome - totalExpense;

    const reportData = {
      generated_at: new Date().toISOString(),
      overview: {
        total_income: totalIncome,
        total_expenses: totalExpense,
        total_savings: totalSavings,
        member_count: members.rows.length,
        goal_count: goals.rows.length,
      },
      members: members.rows,
      income_breakdown: sharedIncome.rows,
      expense_breakdown: sharedExpenses.rows,
      goals: goals.rows.map(g => ({
        ...g,
        contributors: goalContributions.rows.filter(c => c.goal_id === g.id),
      })),
      investments: investments.rows,
      emergency_fund: ef.rows[0] || null,
    };

    const result = await pool.query(
      `INSERT INTO family_reports (user_id, type, title, data)
       VALUES ($1, $2, $3, $4) RETURNING *`,
      [req.userId, type || 'summary', title || 'Family Report', JSON.stringify(reportData)]
    );

    res.status(201).json({ report: result.rows[0] });
  } catch (err) {
    console.error('Generate family report error:', err);
    res.status(500).json({ error: 'Failed to generate report' });
  }
};

module.exports = {
  getFamilyMembers, addFamilyMember, updateFamilyMember, deleteFamilyMember, getFamilyMemberById,
  getFamilyDashboard,
  getFamilyAnalytics,
  getSharedExpenses, addSharedExpense, updateSharedExpense, deleteSharedExpense,
  getSharedIncome, addSharedIncome, updateSharedIncome, deleteSharedIncome,
  getFamilyGoals, addFamilyGoal, updateFamilyGoal, deleteFamilyGoal, addGoalContribution,
  getFamilyTimeline,
  getFamilyAIInsights,
  getFamilyReports, generateFamilyReport,
};
