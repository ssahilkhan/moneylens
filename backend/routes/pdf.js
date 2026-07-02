const express = require('express');
const router = express.Router();
const { pool } = require('../config/database');
const { authenticate } = require('../middleware/auth');
const {
  generateMonthlyReport, generateTransactionReport, generateFamilyReport,
  generateGoalReport, generateTripReport, generateInvestmentReport, generateIncomeReport,
  generateAIReviewReport, generateCustomReport, generateExpenseCategoryReport,
  generateIncomeSourceReport, generateAnnualReport, generateEmergencyFundReport
} = require('../services/pdfService');

router.get('/monthly', authenticate, async (req, res) => {
  try {
    const { year, month } = req.query;
    const y = year || new Date().getFullYear();
    const m = month || (new Date().getMonth() + 1);

    const userResult = await pool.query('SELECT id, name, email, monthly_income FROM users WHERE id = $1', [req.userId]);
    const user = userResult.rows[0];

    const [expensesRes, categoryRes, trendRes] = await Promise.all([
      pool.query('SELECT * FROM expenses WHERE user_id = $1 AND EXTRACT(YEAR FROM date) = $2 AND EXTRACT(MONTH FROM date) = $3 ORDER BY date DESC', [req.userId, y, m]),
      pool.query('SELECT category, SUM(amount) as total FROM expenses WHERE user_id = $1 AND EXTRACT(YEAR FROM date) = $2 AND EXTRACT(MONTH FROM date) = $3 GROUP BY category ORDER BY total DESC', [req.userId, y, m]),
      pool.query('SELECT EXTRACT(MONTH FROM date) as month, SUM(amount) as total FROM expenses WHERE user_id = $1 AND EXTRACT(YEAR FROM date) = $2 GROUP BY month ORDER BY month', [req.userId, y]),
    ]);

    const expenses = expensesRes.rows;
    const byCategory = categoryRes.rows.map(r => ({ label: r.category, value: Number(r.total) }));
    const monthlyTrend = trendRes.rows.map(r => ({ label: `M${r.month}`, value: Number(r.total) }));

    let aiInsights = [];
    try {
      const aiResult = await pool.query(
        `SELECT insight FROM ai_insights WHERE user_id = $1 AND type = 'monthly' AND EXTRACT(YEAR FROM created_at) = $2 AND EXTRACT(MONTH FROM created_at) = $3 ORDER BY created_at DESC LIMIT 5`,
        [req.userId, y, m]
      );
      aiInsights = aiResult.rows.map(r => r.insight);
    } catch (_) { /* ai_insights table may not exist */ }

    if (byCategory.length === 0) {
      const allCategories = ['Food', 'Travel', 'Shopping', 'Bills', 'Entertainment', 'Healthcare', 'Education', 'Other'];
      allCategories.forEach(c => byCategory.push({ label: c, value: 0 }));
    }

    const pdf = await generateMonthlyReport(user, {
      month: parseInt(m), year: parseInt(y), income: { monthly: Number(user.monthly_income || 0), additional: 0 },
      expenses, byCategory, monthlyTrend, aiInsights
    });

    res.setHeader('Content-Type', 'application/pdf');
    res.setHeader('Content-Disposition', `attachment; filename="MoneyLens_${new Date(y, m - 1).toLocaleString('en-US', { month: 'long' })}_${y}_Report.pdf"`);
    res.send(pdf);
  } catch (err) {
    console.error('Monthly PDF error:', err);
    res.status(500).json({ error: 'Failed to generate monthly report' });
  }
});

router.get('/transactions', authenticate, async (req, res) => {
  try {
    const { year, month, category, beneficiary } = req.query;
    const userResult = await pool.query('SELECT name, email, monthly_income, income_type, income_details FROM users WHERE id = $1', [req.userId]);
    const user = userResult.rows[0];

    let sql = 'SELECT e.*, COALESCE(fm.name, e.beneficiary) as beneficiary_name FROM expenses e LEFT JOIN family_members fm ON fm.id::text = e.beneficiary WHERE e.user_id = $1';
    const params = [req.userId];
    let idx = 2;

    if (year && month) {
      sql += ` AND EXTRACT(YEAR FROM e.date) = $${idx} AND EXTRACT(MONTH FROM e.date) = $${idx + 1}`;
      params.push(year, month);
      idx += 2;
    }
    if (category) {
      sql += ` AND e.category = $${idx}`;
      params.push(category);
      idx++;
    }
    if (beneficiary) {
      sql += ` AND e.beneficiary = $${idx}`;
      params.push(beneficiary);
    }

    sql += ' ORDER BY e.date DESC, e.created_at DESC';
    const result = await pool.query(sql, params);

    let incomeEntries = [];
    if (year && month) {
      const incomeRes = await pool.query(
        `SELECT * FROM income_transactions WHERE user_id = $1 AND status IN ('received','completed')
         AND EXTRACT(YEAR FROM date) = $2 AND EXTRACT(MONTH FROM date) = $3 ORDER BY date DESC`,
        [req.userId, year, month]
      );
      incomeEntries = incomeRes.rows;
    }

    const filterParts = [];
    if (year && month) filterParts.push(`${new Date(year, month - 1).toLocaleString('en-US', { month: 'long' })} ${year}`);
    if (category) filterParts.push(`Category: ${category}`);
    if (beneficiary) filterParts.push(`Beneficiary: ${beneficiary}`);
    if (filterParts.length === 0) filterParts.push('All Records');

    const pdf = await generateTransactionReport(user, result.rows, incomeEntries, filterParts.join(' | '));

    res.setHeader('Content-Type', 'application/pdf');
    res.setHeader('Content-Disposition', 'attachment; filename="MoneyLens_Transaction_History.pdf"');
    res.send(pdf);
  } catch (err) {
    console.error('Transaction PDF error:', err);
    res.status(500).json({ error: 'Failed to generate transaction report' });
  }
});

router.get('/family/:memberId', authenticate, async (req, res) => {
  try {
    const { year, month } = req.query;
    const y = year || new Date().getFullYear();
    const m = month || (new Date().getMonth() + 1);
    const { memberId } = req.params;

    const userResult = await pool.query('SELECT name, email FROM users WHERE id = $1', [req.userId]);
    const user = userResult.rows[0];

    const memberResult = await pool.query('SELECT * FROM family_members WHERE id = $1 AND user_id = $2', [memberId, req.userId]);
    if (memberResult.rows.length === 0) return res.status(404).json({ error: 'Family member not found' });
    const member = memberResult.rows[0];

    const [expensesRes, categoryRes] = await Promise.all([
      pool.query('SELECT e.* FROM expenses e WHERE e.user_id = $1 AND e.beneficiary = $2::text AND EXTRACT(YEAR FROM e.date) = $3 AND EXTRACT(MONTH FROM e.date) = $4 ORDER BY e.date DESC', [req.userId, memberId, y, m]),
      pool.query('SELECT e.category, SUM(e.amount) as total FROM expenses e WHERE e.user_id = $1 AND e.beneficiary = $2::text AND EXTRACT(YEAR FROM e.date) = $3 AND EXTRACT(MONTH FROM e.date) = $4 GROUP BY e.category ORDER BY total DESC', [req.userId, memberId, y, m]),
    ]);

    const expenses = expensesRes.rows;
    const byCategory = categoryRes.rows.map(r => ({ label: r.category, value: Number(r.total) }));
    const prevMonth = parseInt(m) === 1 ? 12 : parseInt(m) - 1;
    const prevYear = parseInt(m) === 1 ? parseInt(y) - 1 : parseInt(y);

    const prevResult = await pool.query(
      'SELECT category, SUM(amount) as total FROM expenses WHERE user_id = $1 AND beneficiary = $2::text AND EXTRACT(YEAR FROM date) = $3 AND EXTRACT(MONTH FROM date) = $4 GROUP BY category ORDER BY total DESC',
      [req.userId, memberId, prevYear, prevMonth]
    );

    const topCat = byCategory.length > 0 ? byCategory[0].label : null;
    const prevTop = prevResult.rows.length > 0 ? prevResult.rows[0] : null;
    let aiInsight = null;
    if (topCat && prevTop) {
      const change = ((byCategory[0].value - Number(prevTop.total)) / Number(prevTop.total) * 100).toFixed(0);
      aiInsight = `${topCat} expenses for ${member.name} ${change >= 0 ? 'increased' : 'decreased'} by ${Math.abs(change)}% compared to last month.`;
    }

    const pdf = await generateFamilyReport(user, member, expenses, byCategory, aiInsight);

    res.setHeader('Content-Type', 'application/pdf');
    res.setHeader('Content-Disposition', `attachment; filename="MoneyLens_${member.name.replace(/\s+/g, '_')}_Report.pdf"`);
    res.send(pdf);
  } catch (err) {
    console.error('Family PDF error:', err);
    res.status(500).json({ error: 'Failed to generate family report' });
  }
});

router.get('/goal/:goalId', authenticate, async (req, res) => {
  try {
    const { goalId } = req.params;
    const userResult = await pool.query('SELECT name, email FROM users WHERE id = $1', [req.userId]);
    const user = userResult.rows[0];

    const goalResult = await pool.query('SELECT * FROM goals WHERE id = $1 AND user_id = $2', [goalId, req.userId]);
    if (goalResult.rows.length === 0) return res.status(404).json({ error: 'Goal not found' });
    const goal = goalResult.rows[0];

    const contribResult = await pool.query(
      'SELECT * FROM goal_contributions WHERE goal_id = $1 ORDER BY created_at DESC',
      [goalId]
    );

    try {
      const aiResult = await pool.query(
        `SELECT insight FROM ai_insights WHERE user_id = $1 AND type = 'goal' AND related_id = $2::text ORDER BY created_at DESC LIMIT 1`,
        [req.userId, goalId]
      );
      if (aiResult.rows.length > 0) goal.aiInsight = aiResult.rows[0].insight;
    } catch (_) { /* ai_insights table may not exist */ }

    // Calculate health
    const progress = Number(goal.target_amount) > 0 ? (Number(goal.current_amount) / Number(goal.target_amount)) * 100 : 0;
    const deadline = goal.deadline ? new Date(goal.deadline) : null;
    const daysLeft = deadline ? Math.max(0, Math.ceil((deadline - new Date()) / (1000 * 60 * 60 * 24))) : null;
    if (progress >= 100) goal.health = 'Completed';
    else if (daysLeft !== null && daysLeft <= 0) goal.health = 'Overdue';
    else if (progress > 50) goal.health = 'On Track';
    else if (progress > 25) goal.health = 'At Risk';
    else goal.health = 'Behind Schedule';

    const pdf = await generateGoalReport(user, goal, contribResult.rows);

    res.setHeader('Content-Type', 'application/pdf');
    res.setHeader('Content-Disposition', `attachment; filename="MoneyLens_${goal.title.replace(/\s+/g, '_')}_Goal_Report.pdf"`);
    res.send(pdf);
  } catch (err) {
    console.error('Goal PDF error:', err);
    res.status(500).json({ error: 'Failed to generate goal report' });
  }
});

router.get('/trip/:tripId', authenticate, async (req, res) => {
  try {
    const { tripId } = req.params;
    const userResult = await pool.query('SELECT id, name, email FROM users WHERE id = $1', [req.userId]);
    const user = userResult.rows[0];

    const tripResult = await pool.query('SELECT * FROM trips WHERE id = $1 AND user_id = $2', [tripId, req.userId]);
    if (tripResult.rows.length === 0) return res.status(404).json({ error: 'Trip not found' });
    const trip = tripResult.rows[0];

    const [membersRes, expensesRes, contribRes] = await Promise.all([
      pool.query('SELECT * FROM trip_members WHERE trip_id = $1 ORDER BY created_at', [tripId]),
      pool.query(`SELECT e.*, m.name as paid_by_name FROM trip_expenses e
       LEFT JOIN trip_members m ON e.paid_by_member_id = m.id
       WHERE e.trip_id = $1 ORDER BY e.created_at DESC`, [tripId]),
      pool.query(`SELECT c.*, fm.name as from_name, tm.name as to_name
       FROM trip_contributions c
       LEFT JOIN trip_members fm ON c.from_member_id = fm.id
       LEFT JOIN trip_members tm ON c.to_member_id = tm.id
       WHERE c.trip_id = $1 ORDER BY c.created_at`, [tripId]),
    ]);

    const members = membersRes.rows;
    const expenses = expensesRes.rows;

    // Get settlements (Fund Receiver model if set, else legacy pool)
    let settlements = [];
    const totalExp = expenses.reduce((s, e) => s + Number(e.amount), 0);
    const perHead = members.length > 0 ? totalExp / members.length : 0;

    if (trip.fund_receiver_id) {
      const contribRes = await pool.query(
        'SELECT from_member_id, SUM(amount) as total FROM trip_contributions WHERE trip_id = $1 GROUP BY from_member_id',
        [tripId]
      );
      const contribByMember = {};
      contribRes.rows.forEach(c => {
        const m = members.find(m => m.id === c.from_member_id);
        if (m) contribByMember[m.name] = parseFloat(c.total);
      });

      const memberContribMap = {};
      members.forEach(m => {
        memberContribMap[m.name] = contribByMember[m.name] || 0;
      });

      const totalContributions = Object.values(memberContribMap).reduce((s, v) => s + v, 0);
      const remainingPool = totalContributions - totalExp;

      const balanceMap = {};
      members.forEach(m => {
        const contrib = memberContribMap[m.name] || 0;
        let refund = 0;
        if (remainingPool > 0 && totalContributions > 0) {
          refund = (contrib / totalContributions) * remainingPool;
        }
        balanceMap[m.name] = contrib - perHead - refund;
      });

      const debtors = members.filter(m => balanceMap[m.name] < 0).sort((a, b) => balanceMap[a.name] - balanceMap[b.name]);
      const creditors = members.filter(m => balanceMap[m.name] > 0).sort((a, b) => balanceMap[b.name] - balanceMap[a.name]);
      let di = 0, ci = 0;
      while (di < debtors.length && ci < creditors.length) {
        const amt = Math.min(-balanceMap[debtors[di].name], balanceMap[creditors[ci].name]);
        settlements.push({ from: debtors[di].name, to: creditors[ci].name, amount: Math.round(amt * 100) / 100 });
        balanceMap[debtors[di].name] += amt;
        balanceMap[creditors[ci].name] -= amt;
        if (Math.abs(balanceMap[debtors[di].name]) < 0.01) di++;
        if (Math.abs(balanceMap[creditors[ci].name]) < 0.01) ci++;
      }
    } else {
      // Legacy pool model
      const memberPaidMap = {};
      expenses.forEach(e => {
        const name = e.paid_by_name || 'Unknown';
        memberPaidMap[name] = (memberPaidMap[name] || 0) + Number(e.amount);
      });
      const memberContribMap = {};
      members.forEach(m => {
        memberContribMap[m.name] = Number(m.contribution || 0);
      });
      const allNames = [...new Set([...Object.keys(memberPaidMap), ...members.map(m => m.name)])];
      const balanceMap = {};
      allNames.forEach(n => {
        balanceMap[n] = (memberPaidMap[n] || 0) + (memberContribMap[n] || 0) - perHead;
      });
      const debtors = allNames.filter(n => balanceMap[n] < 0).sort((a, b) => balanceMap[a] - balanceMap[b]);
      const creditors = allNames.filter(n => balanceMap[n] > 0).sort((a, b) => balanceMap[b] - balanceMap[a]);
      let di = 0, ci = 0;
      while (di < debtors.length && ci < creditors.length) {
        const amt = Math.min(-balanceMap[debtors[di]], balanceMap[creditors[ci]]);
        settlements.push({ from: debtors[di], to: creditors[ci], amount: Math.round(amt * 100) / 100 });
        balanceMap[debtors[di]] += amt;
        balanceMap[creditors[ci]] -= amt;
        if (Math.abs(balanceMap[debtors[di]]) < 0.01) di++;
        if (Math.abs(balanceMap[creditors[ci]]) < 0.01) ci++;
      }
    }

    const contributions = contribRes.rows;
    const pdf = await generateTripReport(user, trip, members, expenses, contributions, settlements);

    const now = new Date();
    const dateStr = `${now.getFullYear()}${String(now.getMonth() + 1).padStart(2, '0')}${String(now.getDate()).padStart(2, '0')}_${String(now.getHours()).padStart(2, '0')}${String(now.getMinutes()).padStart(2, '0')}${String(now.getSeconds()).padStart(2, '0')}`;
    const safeName = trip.name.replace(/[^a-zA-Z0-9_]/g, '_');
    res.setHeader('Content-Type', 'application/pdf');
    res.setHeader('Content-Disposition', `attachment; filename="${safeName}_Receipt_${dateStr}.pdf"`);
    res.send(pdf);
  } catch (err) {
    console.error('Trip PDF error:', err);
    res.status(500).json({ error: 'Failed to generate trip report' });
  }
});

router.get('/investments', authenticate, async (req, res) => {
  try {
    const userResult = await pool.query('SELECT name, email FROM users WHERE id = $1', [req.userId]);
    const user = userResult.rows[0];

    const result = await pool.query('SELECT * FROM investments WHERE user_id = $1 ORDER BY created_at DESC', [req.userId]);
    const investments = result.rows;

    const byCategory = {};
    const byRisk = {};
    investments.forEach(i => {
      const cat = i.type || i.name || 'Other';
      byCategory[cat] = (byCategory[cat] || 0) + Number(i.returns || i.amount || 0);
    });

    const catData = Object.entries(byCategory).map(([label, value]) => ({ label, value }));

    let performanceData = [];
    try {
      const perfResult = await pool.query(
        'SELECT date, SUM(value) as total FROM investment_performance WHERE user_id = $1 GROUP BY date ORDER BY date LIMIT 12',
        [req.userId]
      );
      performanceData = perfResult.rows.map(r => ({ label: new Date(r.date).toLocaleDateString('en-IN', { month: 'short' }), value: Number(r.total) }));
    } catch (e) {
      // If table doesn't exist, check by month contributions
      const perfMap = {};
      investments.forEach(i => {
        if (i.created_at) {
          const d = new Date(i.created_at);
          const key = `${d.getMonth() + 1}/${d.getFullYear()}`;
          perfMap[key] = (perfMap[key] || 0) + Number(i.returns || i.amount || 0);
        }
      });
      performanceData = Object.entries(perfMap).map(([label, value]) => ({ label, value }));
    }

    const pdf = await generateInvestmentReport(user, investments, { byCategory: catData, performanceData });

    res.setHeader('Content-Type', 'application/pdf');
    res.setHeader('Content-Disposition', 'attachment; filename="MoneyLens_Investment_Report.pdf"');
    res.send(pdf);
  } catch (err) {
    console.error('Investment PDF error:', err);
    res.status(500).json({ error: 'Failed to generate investment report' });
  }
});

router.get('/income', authenticate, async (req, res) => {
  try {
    const userResult = await pool.query('SELECT id, name, email FROM users WHERE id = $1', [req.userId]);
    const user = userResult.rows[0];

    const result = await pool.query(
      `SELECT * FROM income_transactions WHERE user_id = $1 ORDER BY date DESC`,
      [req.userId]
    );

    const pdf = await generateIncomeReport(user, result.rows);

    res.setHeader('Content-Type', 'application/pdf');
    res.setHeader('Content-Disposition', 'attachment; filename="MoneyLens_Income_History.pdf"');
    res.send(pdf);
  } catch (err) {
    console.error('Income PDF error:', err);
    res.status(500).json({ error: 'Failed to generate income report' });
  }
});

// === Phase 5: New Report Types ===

router.get('/ai-review', authenticate, async (req, res) => {
  try {
    const { year, month } = req.query;
    const y = year || new Date().getFullYear();
    const m = month || (new Date().getMonth() + 1);

    const userResult = await pool.query('SELECT id, name, email FROM users WHERE id = $1', [req.userId]);
    const user = userResult.rows[0];

    const [expensesRes, incomeRes, aiRes] = await Promise.all([
      pool.query('SELECT * FROM expenses WHERE user_id = $1 AND EXTRACT(YEAR FROM date) = $2 AND EXTRACT(MONTH FROM date) = $3', [req.userId, y, m]),
      pool.query('SELECT * FROM income_transactions WHERE user_id = $1 AND status IN (\'received\',\'completed\') AND EXTRACT(YEAR FROM date) = $2 AND EXTRACT(MONTH FROM date) = $3', [req.userId, y, m]),
      pool.query(`SELECT insight FROM ai_insights WHERE user_id = $1 AND EXTRACT(YEAR FROM created_at) = $2 AND EXTRACT(MONTH FROM created_at) = $3 ORDER BY created_at DESC LIMIT 10`, [req.userId, y, m]).catch(() => ({ rows: [] })),
    ]);

    const expenses = expensesRes.rows;
    const incomeEntries = incomeRes.rows;
    const totalExp = expenses.reduce((s, e) => s + Number(e.amount), 0);
    const totalIncome = incomeEntries.reduce((s, e) => s + parseFloat(e.amount || 0), 0);
    const savings = totalIncome - totalExp;
    const savingsRate = totalIncome > 0 ? (savings / totalIncome) * 100 : 0;

    const categoryRes = await pool.query(
      'SELECT category, SUM(amount) as total FROM expenses WHERE user_id = $1 AND EXTRACT(YEAR FROM date) = $2 AND EXTRACT(MONTH FROM date) = $3 GROUP BY category',
      [req.userId, y, m]
    );
    const catTotals = {};
    categoryRes.rows.forEach(r => { catTotals[r.category] = Number(r.total); });

    const prevMonthRes = await pool.query(
      'SELECT category, SUM(amount) as total FROM expenses WHERE user_id = $1 AND EXTRACT(YEAR FROM date) = $2 AND EXTRACT(MONTH FROM date) = $3 GROUP BY category',
      [req.userId, parseInt(m) === 1 ? parseInt(y) - 1 : y, parseInt(m) === 1 ? 12 : parseInt(m) - 1]
    );
    const prevCatTotals = {};
    prevMonthRes.rows.forEach(r => { prevCatTotals[r.category] = Number(r.total); });

    const categorySummary = Object.entries(catTotals).map(([label, value]) => {
      const prev = prevCatTotals[label] || 0;
      const change = prev > 0 ? ((value - prev) / prev) * 100 : null;
      return { label, value, change };
    });

    const monthlyTrendRes = await pool.query(
      'SELECT EXTRACT(MONTH FROM date) as mon, SUM(amount) as total FROM expenses WHERE user_id = $1 AND EXTRACT(YEAR FROM date) = $2 GROUP BY mon ORDER BY mon',
      [req.userId, y]
    );
    const monthlyTrend = monthlyTrendRes.rows.map(r => ({ label: new Date(y, r.mon - 1).toLocaleString('en-US', { month: 'short' }), value: Number(r.total) }));

    const aiInsights = aiRes.rows.map(r => r.insight);
    const overview = { totalIncome, totalExpenses: totalExp, savings, savingsRate, totalTransactions: expenses.length + incomeEntries.length };

    const pdf = await generateAIReviewReport(user, { year: parseInt(y), month: parseInt(m), aiInsights, overview, monthlyTrend, categorySummary });

    res.setHeader('Content-Type', 'application/pdf');
    res.setHeader('Content-Disposition', `attachment; filename="MoneyLens_AI_Review_${y}_${String(m).padStart(2,'0')}.pdf"`);
    res.send(pdf);
  } catch (err) {
    console.error('AI Review PDF error:', err);
    res.status(500).json({ error: 'Failed to generate AI review report' });
  }
});

router.post('/custom-report', authenticate, async (req, res) => {
  try {
    const { title, sections, year, month } = req.body;
    if (!title || !sections || !Array.isArray(sections)) {
      return res.status(400).json({ error: 'Title and sections are required' });
    }

    const userResult = await pool.query('SELECT id, name, email FROM users WHERE id = $1', [req.userId]);
    const user = userResult.rows[0];

    const y = year || new Date().getFullYear();
    const m = month || (new Date().getMonth() + 1);
    const data = {};

    for (const section of sections) {
      if (section.type === 'summary') {
        if (section.key === 'overview') {
          const [expRes, incRes] = await Promise.all([
            pool.query('SELECT SUM(amount) as total FROM expenses WHERE user_id = $1 AND EXTRACT(YEAR FROM date) = $2 AND EXTRACT(MONTH FROM date) = $3', [req.userId, y, m]),
            pool.query('SELECT SUM(amount) as total FROM income_transactions WHERE user_id = $1 AND status IN (\'received\',\'completed\') AND EXTRACT(YEAR FROM date) = $2 AND EXTRACT(MONTH FROM date) = $3', [req.userId, y, m]),
          ]);
          data.overview = [
            { label: 'Total Expenses', value: `₹${Number(expRes.rows[0]?.total || 0).toFixed(2)}` },
            { label: 'Total Income', value: `₹${Number(incRes.rows[0]?.total || 0).toFixed(2)}`, highlight: true },
          ];
        }
      } else if (section.type === 'table') {
        if (section.key === 'expenses') {
          const res = await pool.query('SELECT date, category, amount, note FROM expenses WHERE user_id = $1 AND EXTRACT(YEAR FROM date) = $2 AND EXTRACT(MONTH FROM date) = $3 ORDER BY date DESC', [req.userId, y, m]);
          data.expenses = {
            headers: ['Date', 'Category', 'Amount', 'Note'],
            rows: res.rows.map(e => [new Date(e.date).toLocaleDateString('en-IN'), e.category, `₹${Number(e.amount).toFixed(2)}`, e.note || '-']),
            widths: [100, 100, 100, 100],
          };
        } else if (section.key === 'income') {
          const res = await pool.query('SELECT date, source, type, amount FROM income_transactions WHERE user_id = $1 AND EXTRACT(YEAR FROM date) = $2 AND EXTRACT(MONTH FROM date) = $3 ORDER BY date DESC', [req.userId, y, m]);
          data.income = {
            headers: ['Date', 'Source', 'Type', 'Amount'],
            rows: res.rows.map(e => [new Date(e.date).toLocaleDateString('en-IN'), e.source || '-', e.type || '-', `₹${parseFloat(e.amount || 0).toFixed(2)}`]),
            widths: [100, 100, 100, 100],
          };
        }
      } else if (section.type === 'chart') {
        if (section.key === 'categoryBreakdown') {
          const res = await pool.query('SELECT category, SUM(amount) as total FROM expenses WHERE user_id = $1 AND EXTRACT(YEAR FROM date) = $2 AND EXTRACT(MONTH FROM date) = $3 GROUP BY category ORDER BY total DESC', [req.userId, y, m]);
          data.categoryBreakdown = res.rows.map(r => ({ label: r.category, value: Number(r.total) }));
        }
      } else if (section.type === 'text' && section.key === 'analysis' && section.prompt) {
        data.analysis = section.prompt;
      }
    }

    const pdf = await generateCustomReport(user, { title, sections, data });

    res.setHeader('Content-Type', 'application/pdf');
    res.setHeader('Content-Disposition', `attachment; filename="MoneyLens_Custom_${title.replace(/[^a-zA-Z0-9]/g, '_')}.pdf"`);
    res.send(pdf);
  } catch (err) {
    console.error('Custom report error:', err);
    res.status(500).json({ error: 'Failed to generate custom report' });
  }
});

router.get('/expense-category/:category', authenticate, async (req, res) => {
  try {
    const { category } = req.params;
    const { year, month } = req.query;
    const y = year || new Date().getFullYear();
    const m = month || (new Date().getMonth() + 1);

    const userResult = await pool.query('SELECT id, name, email FROM users WHERE id = $1', [req.userId]);
    const user = userResult.rows[0];

    const expensesRes = await pool.query(
      'SELECT * FROM expenses WHERE user_id = $1 AND category = $2 AND EXTRACT(YEAR FROM date) = $3 AND EXTRACT(MONTH FROM date) = $4 ORDER BY date DESC',
      [req.userId, category, y, m]
    );
    const expenses = expensesRes.rows;
    const total = expenses.reduce((s, e) => s + Number(e.amount), 0);
    const avg = expenses.length > 0 ? total / expenses.length : 0;

    const benRes = await pool.query(
      'SELECT beneficiary, SUM(amount) as total FROM expenses WHERE user_id = $1 AND category = $2 AND EXTRACT(YEAR FROM date) = $3 AND EXTRACT(MONTH FROM date) = $4 GROUP BY beneficiary ORDER BY total DESC LIMIT 5',
      [req.userId, category, y, m]
    );
    const topBeneficiaries = benRes.rows.map(r => ({ label: r.beneficiary || 'Other', value: Number(r.total) }));

    const trendRes = await pool.query(
      'SELECT EXTRACT(MONTH FROM date) as mon, SUM(amount) as total FROM expenses WHERE user_id = $1 AND category = $2 AND EXTRACT(YEAR FROM date) = $3 GROUP BY mon ORDER BY mon',
      [req.userId, category, y]
    );
    const trendData = trendRes.rows.map(r => ({ label: new Date(y, r.mon - 1).toLocaleString('en-US', { month: 'short' }), value: Number(r.total) }));

    const pdf = await generateExpenseCategoryReport(user, { category, year: parseInt(y), month: parseInt(m), expenses, total, avg, trendData, topBeneficiaries });

    res.setHeader('Content-Type', 'application/pdf');
    res.setHeader('Content-Disposition', `attachment; filename="MoneyLens_${category}_${y}_${String(m).padStart(2,'0')}.pdf"`);
    res.send(pdf);
  } catch (err) {
    console.error('Category PDF error:', err);
    res.status(500).json({ error: 'Failed to generate category report' });
  }
});

router.get('/income-source/:sourceId', authenticate, async (req, res) => {
  try {
    const { sourceId } = req.params;
    const { year, month } = req.query;
    const y = year || new Date().getFullYear();
    const m = month || (new Date().getMonth() + 1);

    const userResult = await pool.query('SELECT id, name, email FROM users WHERE id = $1', [req.userId]);
    const user = userResult.rows[0];

    // Find the source name
    const sourceRes = await pool.query(
      'SELECT DISTINCT source, source_name, income_type FROM income_transactions WHERE user_id = $1 AND (source = $2 OR source_name = $2 OR income_type = $2) LIMIT 1',
      [req.userId, sourceId]
    );
    const sourceName = sourceRes.rows[0]?.source_name || sourceRes.rows[0]?.source || sourceRes.rows[0]?.income_type || sourceId;

    const transRes = await pool.query(
      'SELECT * FROM income_transactions WHERE user_id = $1 AND (source = $2 OR source_name = $2 OR income_type = $2) AND EXTRACT(YEAR FROM date) = $3 AND EXTRACT(MONTH FROM date) = $4 ORDER BY date DESC',
      [req.userId, sourceId, y, m]
    );
    const transactions = transRes.rows;
    const total = transactions.reduce((s, t) => s + parseFloat(t.amount || 0), 0);
    const avg = transactions.length > 0 ? total / transactions.length : 0;

    const trendRes = await pool.query(
      'SELECT EXTRACT(MONTH FROM date) as mon, SUM(amount) as total FROM income_transactions WHERE user_id = $1 AND (source = $2 OR source_name = $2 OR income_type = $2) AND EXTRACT(YEAR FROM date) = $3 GROUP BY mon ORDER BY mon',
      [req.userId, sourceId, y]
    );
    const trendData = trendRes.rows.map(r => ({ label: new Date(y, r.mon - 1).toLocaleString('en-US', { month: 'short' }), value: Number(r.total) }));

    const pdf = await generateIncomeSourceReport(user, { source: sourceName, year: parseInt(y), month: parseInt(m), transactions, total, avg, trendData });

    res.setHeader('Content-Type', 'application/pdf');
    res.setHeader('Content-Disposition', `attachment; filename="MoneyLens_${sourceName.replace(/[^a-zA-Z0-9]/g, '_')}_${y}_${String(m).padStart(2,'0')}.pdf"`);
    res.send(pdf);
  } catch (err) {
    console.error('Income source PDF error:', err);
    res.status(500).json({ error: 'Failed to generate income source report' });
  }
});

router.get('/annual/:year', authenticate, async (req, res) => {
  try {
    const { year } = req.params;
    const y = parseInt(year) || new Date().getFullYear();

    const userResult = await pool.query('SELECT id, name, email FROM users WHERE id = $1', [req.userId]);
    const user = userResult.rows[0];

    const [monthlyExpRes, monthlyIncRes, catRes] = await Promise.all([
      pool.query('SELECT EXTRACT(MONTH FROM date) as mon, SUM(amount) as total FROM expenses WHERE user_id = $1 AND EXTRACT(YEAR FROM date) = $2 GROUP BY mon ORDER BY mon', [req.userId, y]),
      pool.query('SELECT EXTRACT(MONTH FROM date) as mon, SUM(amount) as total FROM income_transactions WHERE user_id = $1 AND status IN (\'received\',\'completed\') AND EXTRACT(YEAR FROM date) = $2 GROUP BY mon ORDER BY mon', [req.userId, y]),
      pool.query('SELECT category, SUM(amount) as total FROM expenses WHERE user_id = $1 AND EXTRACT(YEAR FROM date) = $2 GROUP BY category ORDER BY total DESC', [req.userId, y]),
    ]);

    const monthNames = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    const monthlyData = monthNames.map((name, i) => {
      const expRow = monthlyExpRes.rows.find(r => r.mon === i + 1);
      const incRow = monthlyIncRes.rows.find(r => r.mon === i + 1);
      return {
        month: name,
        expenses: Number(expRow?.total || 0),
        income: Number(incRow?.total || 0),
      };
    });

    const totalIncome = monthlyData.reduce((s, m) => s + m.income, 0);
    const totalExpenses = monthlyData.reduce((s, m) => s + m.expenses, 0);
    const savings = totalIncome - totalExpenses;
    const savingsRate = totalIncome > 0 ? (savings / totalIncome) * 100 : 0;
    const topCategories = catRes.rows.map(r => ({ label: r.category, value: Number(r.total) }));

    const pdf = await generateAnnualReport(user, { year: y, monthlyData, totalIncome, totalExpenses, savings, savingsRate, topCategories });

    res.setHeader('Content-Type', 'application/pdf');
    res.setHeader('Content-Disposition', `attachment; filename="MoneyLens_Annual_${y}.pdf"`);
    res.send(pdf);
  } catch (err) {
    console.error('Annual PDF error:', err);
    res.status(500).json({ error: 'Failed to generate annual report' });
  }
});

router.get('/emergency-fund', authenticate, async (req, res) => {
  try {
    const userResult = await pool.query('SELECT id, name, email FROM users WHERE id = $1', [req.userId]);
    const user = userResult.rows[0];

    const fundRes = await pool.query('SELECT * FROM emergency_funds WHERE user_id = $1 ORDER BY created_at DESC LIMIT 1', [req.userId]);
    const fund = fundRes.rows[0] || {};

    let history = [];
    try {
      const histRes = await pool.query('SELECT * FROM emergency_fund_contributions WHERE user_id = $1 ORDER BY created_at DESC LIMIT 50', [req.userId]);
      history = histRes.rows;
    } catch (_) { /* table may not exist */ }

    const pdf = await generateEmergencyFundReport(user, { fund, history });

    res.setHeader('Content-Type', 'application/pdf');
    res.setHeader('Content-Disposition', 'attachment; filename="MoneyLens_Emergency_Fund.pdf"');
    res.send(pdf);
  } catch (err) {
    console.error('Emergency fund PDF error:', err);
    res.status(500).json({ error: 'Failed to generate emergency fund report' });
  }
});

// Report templates (stored in DB as user_preferences JSON or a templates table)
router.get('/templates', authenticate, async (req, res) => {
  try {
    const result = await pool.query(
      "SELECT value FROM user_preferences WHERE user_id = $1 AND key = 'report_templates'",
      [req.userId]
    );
    const templates = result.rows[0]?.value ? JSON.parse(result.rows[0].value) : [];
    res.json({ templates });
  } catch (err) {
    res.json({ templates: [] });
  }
});

router.post('/templates', authenticate, async (req, res) => {
  try {
    const { name, sections, config } = req.body;
    const existing = await pool.query(
      "SELECT value FROM user_preferences WHERE user_id = $1 AND key = 'report_templates'",
      [req.userId]
    );
    const templates = existing.rows[0]?.value ? JSON.parse(existing.rows[0].value) : [];
    templates.push({ id: Date.now().toString(36), name, sections, config, createdAt: new Date().toISOString() });
    await pool.query(
      "INSERT INTO user_preferences (user_id, key, value) VALUES ($1, 'report_templates', $2) ON CONFLICT (user_id, key) DO UPDATE SET value = $2",
      [req.userId, JSON.stringify(templates)]
    );
    res.json({ success: true, templates });
  } catch (err) {
    console.error('Save template error:', err);
    res.status(500).json({ error: 'Failed to save template' });
  }
});

router.delete('/templates/:id', authenticate, async (req, res) => {
  try {
    const { id } = req.params;
    const existing = await pool.query(
      "SELECT value FROM user_preferences WHERE user_id = $1 AND key = 'report_templates'",
      [req.userId]
    );
    let templates = existing.rows[0]?.value ? JSON.parse(existing.rows[0].value) : [];
    templates = templates.filter(t => t.id !== id);
    await pool.query(
      "INSERT INTO user_preferences (user_id, key, value) VALUES ($1, 'report_templates', $2) ON CONFLICT (user_id, key) DO UPDATE SET value = $2",
      [req.userId, JSON.stringify(templates)]
    );
    res.json({ success: true, templates });
  } catch (err) {
    res.status(500).json({ error: 'Failed to delete template' });
  }
});

module.exports = router;