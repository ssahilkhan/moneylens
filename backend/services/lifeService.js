const { pool } = require('../config/database');

const BADGES = [
  { id: 'first_expense', title: 'First Expense', desc: 'Recorded your first expense', icon: 'receipt', check: u => u.expCount >= 1 },
  { id: 'first_income', title: 'First Income', desc: 'Added your first income', icon: 'trending_up', check: u => u.incCount >= 1 },
  { id: 'first_goal', title: 'Goal Setter', desc: 'Created your first financial goal', icon: 'flag', check: u => u.goalCount >= 1 },
  { id: 'goal_completed', title: 'Goal Crusher', desc: 'Completed your first goal', icon: 'emoji_events', check: u => u.goalsCompleted >= 1 },
  { id: 'saved_10k', title: '₹10K Saver', desc: 'Saved ₹10,000 total', icon: 'savings', check: u => u.totalSavings >= 10000 },
  { id: 'saved_1L', title: '₹1L Saver', desc: 'Saved ₹1,00,000 total', icon: 'savings', check: u => u.totalSavings >= 100000 },
  { id: 'saved_10L', title: '₹10L Saver', desc: 'Saved ₹10,00,000 total', icon: 'savings', check: u => u.totalSavings >= 1000000 },
  { id: 'emergency_fund', title: 'Safety First', desc: 'Created an emergency fund', icon: 'shield', check: u => u.hasEmergencyFund },
  { id: 'first_investment', title: 'Investor', desc: 'Made your first investment', icon: 'show_chart', check: u => u.invCount >= 1 },
  { id: 'trip_master', title: 'Trip Master', desc: 'Completed a trip', icon: 'flight', check: u => u.tripCount >= 1 },
  { id: 'family_contributor', title: 'Family First', desc: 'Added a family member', icon: 'people', check: u => u.familyCount >= 1 },
  { id: 'net_worth_1L', title: 'Net Worth ₹1L', desc: 'Net worth crossed ₹1,00,000', icon: 'account_balance', check: u => u.netWorth >= 100000 },
  { id: 'net_worth_10L', title: 'Net Worth ₹10L', desc: 'Net worth crossed ₹10,00,000', icon: 'account_balance', check: u => u.netWorth >= 1000000 },
  { id: 'streak_7', title: 'Week Warrior', desc: 'Logged in 7 days straight', icon: 'local_fire_department', check: u => false },
  { id: 'streak_30', title: 'Monthly Legend', desc: 'Logged in 30 days straight', icon: 'local_fire_department', check: u => false },
  { id: 'budget_master', title: 'Budget Master', desc: 'Stayed under budget for a month', icon: 'pie_chart', check: u => false },
  { id: 'expense_100', title: '100 Expenses', desc: 'Recorded 100 expenses', icon: 'receipt_long', check: u => u.expCount >= 100 },
  { id: 'income_50', title: '50 Incomes', desc: 'Recorded 50 income entries', icon: 'payments', check: u => u.incCount >= 50 },
];

async function getUserSnapshot(userId) {
  const [expR, incR, goalR, goalCR, invR, tripR, famR, efR] = await Promise.all([
    pool.query('SELECT COUNT(*) as cnt, COALESCE(SUM(amount),0) as tot FROM expenses WHERE user_id=$1', [userId]),
    pool.query('SELECT COUNT(*) as cnt, COALESCE(SUM(amount),0) as tot FROM income_transactions WHERE user_id=$1', [userId]),
    pool.query('SELECT COUNT(*) as cnt FROM goals WHERE user_id=$1', [userId]),
    pool.query('SELECT COUNT(*) as cnt FROM goals WHERE user_id=$1 AND current_amount>=target_amount', [userId]),
    pool.query('SELECT COUNT(*) as cnt, COALESCE(SUM(amount),0) as inv, COALESCE(SUM(returns),0) as ret FROM investments WHERE user_id=$1', [userId]),
    pool.query('SELECT COUNT(*) as cnt FROM trips WHERE user_id=$1', [userId]),
    pool.query('SELECT COUNT(*) as cnt FROM family_members WHERE user_id=$1', [userId]),
    pool.query('SELECT * FROM emergency_funds WHERE user_id=$1 LIMIT 1', [userId]),
  ]);
  const totalExp = Number(expR.rows[0].tot);
  const totalInc = Number(incR.rows[0].tot);
  const totalInv = Number(invR.rows[0].inv);
  const totalRet = Number(invR.rows[0].ret);
  const netWorth = totalInc + totalRet - totalExp;
  return {
    expCount: Number(expR.rows[0].cnt), incCount: Number(incR.rows[0].cnt),
    goalCount: Number(goalR.rows[0].cnt), goalsCompleted: Number(goalCR.rows[0].cnt),
    invCount: Number(invR.rows[0].cnt), totalInvested: totalInv, totalReturns: totalRet,
    tripCount: Number(tripR.rows[0].cnt), familyCount: Number(famR.rows[0].cnt),
    hasEmergencyFund: efR.rows.length > 0 && Number(efR.rows[0].current_amount) > 0,
    totalSavings: totalInc - totalExp >= 0 ? totalInc - totalExp : 0, netWorth: Math.max(netWorth, 0),
  };
}

async function getTimeline(userId, { year } = {}) {
  const y = year || new Date().getFullYear();
  const events = [];

  const [expR, incR, goals, goalCR, invR, trips, efR] = await Promise.all([
    pool.query('SELECT amount, category, date, created_at, note FROM expenses WHERE user_id=$1 AND EXTRACT(YEAR FROM date)=$2 ORDER BY date DESC', [userId, y]),
    pool.query('SELECT amount, type, source_name, date, created_at FROM income_transactions WHERE user_id=$1 AND EXTRACT(YEAR FROM date)=$2 ORDER BY date DESC', [userId, y]),
    pool.query('SELECT id, title, target_amount, current_amount, created_at FROM goals WHERE user_id=$1', [userId]),
    pool.query('SELECT g.title, gc.amount, gc.created_at FROM goal_contributions gc JOIN goals g ON g.id=gc.goal_id WHERE g.user_id=$1 ORDER BY gc.created_at DESC', [userId]),
    pool.query('SELECT type, name, amount, created_at FROM investments WHERE user_id=$1 AND EXTRACT(YEAR FROM created_at)=$2 ORDER BY created_at DESC', [userId, y]),
    pool.query('SELECT name, destination, start_date, end_date, created_at FROM trips WHERE user_id=$1 ORDER BY created_at DESC', [userId]),
    pool.query('SELECT current_amount, monthly_contribution, created_at FROM emergency_funds WHERE user_id=$1', [userId]),
  ]);

  expenses: for (const e of expR.rows) {
    events.push({ type: 'expense', title: `Spent ₹${Number(e.amount).toLocaleString('en-IN')} on ${e.category}`, description: e.note || `${e.category} expense`, amount: Number(e.amount), date: e.date, icon: 'receipt', color: '#FF5252' });
  }
  for (const i of incR.rows) {
    events.push({ type: 'income', title: `Earned ₹${Number(i.amount).toLocaleString('en-IN')} from ${i.source_name || i.type}`, description: `Income added`, amount: Number(i.amount), date: i.date, icon: 'trending_up', color: '#00C853' });
  }
  for (const g of goals.rows) {
    events.push({ type: 'goal_created', title: `Set Goal: ${g.title}`, description: `Target ₹${Number(g.target_amount).toLocaleString('en-IN')}`, amount: Number(g.target_amount), date: g.created_at, icon: 'flag', color: '#6C63FF' });
    if (Number(g.current_amount) >= Number(g.target_amount)) {
      events.push({ type: 'goal_completed', title: `Completed Goal: ${g.title}!`, description: `Target ₹${Number(g.target_amount).toLocaleString('en-IN')} achieved`, amount: Number(g.target_amount), date: g.created_at, icon: 'emoji_events', color: '#FFD700' });
    }
  }
  for (const gc of goalCR.rows) {
    events.push({ type: 'goal_contribution', title: `Added ₹${Number(gc.amount).toLocaleString('en-IN')} to ${gc.title}`, description: 'Goal contribution', amount: Number(gc.amount), date: gc.created_at, icon: 'savings', color: '#6C63FF' });
  }
  for (const inv of invR.rows) {
    events.push({ type: 'investment', title: `Invested in ${inv.name} (${inv.type})`, description: `₹${Number(inv.amount).toLocaleString('en-IN')} invested`, amount: Number(inv.amount), date: inv.created_at, icon: 'show_chart', color: '#9C27B0' });
  }
  for (const t of trips.rows) {
    events.push({ type: 'trip', title: `Trip: ${t.name}`, description: t.destination ? `To ${t.destination}` : 'Trip completed', amount: 0, date: t.start_date || t.created_at, icon: 'flight', color: '#00D9FF' });
  }
  if (efR.rows.length > 0) {
    events.push({ type: 'emergency_fund', title: `Emergency Fund: ₹${Number(efR.rows[0].current_amount).toLocaleString('en-IN')}`, description: 'Safety net savings', amount: Number(efR.rows[0].current_amount), date: efR.rows[0].created_at, icon: 'shield', color: '#4CAF50' });
  }

  events.sort((a, b) => new Date(b.date) - new Date(a.date));
  const grouped = {};
  for (const e of events) {
    const d = new Date(e.date);
    const key = `${d.toLocaleString('en-US', { month: 'long' })} ${d.getFullYear()}`;
    if (!grouped[key]) grouped[key] = [];
    grouped[key].push(e);
  }
  return { year: y, totalEvents: events.length, months: Object.entries(grouped).map(([month, items]) => ({ month, items })) };
}

async function getJourney(userId) {
  const snap = await getUserSnapshot(userId);
  const totalInc = snap.totalSavings + (await pool.query('SELECT COALESCE(SUM(amount),0) as t FROM expenses WHERE user_id=$1', [userId])).rows[0].t;
  const monthlyAvg = 0;

  const stages = [
    { id: 'student', label: 'Student', minIncome: 0, minSavings: 0, icon: 'school' },
    { id: 'earning', label: 'Earning', minIncome: 1, minSavings: 0, icon: 'work' },
    { id: 'saving', label: 'Saving', minIncome: 50000, minSavings: 10000, icon: 'savings' },
    { id: 'investing', label: 'Investing', minIncome: 200000, minSavings: 50000, icon: 'show_chart' },
    { id: 'wealth_building', label: 'Wealth Building', minIncome: 500000, minSavings: 200000, icon: 'account_balance' },
    { id: 'financial_freedom', label: 'Financial Freedom', minIncome: 1000000, minSavings: 1000000, icon: 'celebration' },
  ];

  let currentStage = stages[0];
  let nextStage = stages[1];
  for (let i = stages.length - 1; i >= 0; i--) {
    if (snap.totalSavings >= stages[i].minSavings || totalInc >= stages[i].minIncome) {
      currentStage = stages[i];
      nextStage = i < stages.length - 1 ? stages[i + 1] : null;
      break;
    }
  }

  const progressToNext = nextStage ? Math.min(100, ((snap.totalSavings - currentStage.minSavings) / Math.max(1, nextStage.minSavings - currentStage.minSavings)) * 100) : 100;
  const actions = [];
  if (!snap.hasEmergencyFund) actions.push('Create an emergency fund');
  if (snap.invCount === 0) actions.push('Start investing');
  if (snap.goalCount === 0) actions.push('Set a financial goal');
  if (snap.totalSavings < 100000) actions.push('Build your savings to ₹1,00,000');

  return {
    currentStage: { ...currentStage, progress: snap.totalSavings > 0 ? Math.min(100, (snap.totalSavings / Math.max(1, nextStage?.minSavings || snap.totalSavings)) * 100) : 0 },
    nextMilestone: nextStage ? { stage: nextStage.label, target: nextStage.minSavings > 0 ? `₹${nextStage.minSavings.toLocaleString('en-IN')} savings` : 'Start earning' } : null,
    progressToNext,
    totalSavings: snap.totalSavings,
    totalIncome: totalInc,
    stages: stages.map(s => ({ ...s, reached: snap.totalSavings >= s.minSavings || totalInc >= s.minIncome })),
    actionsNeeded: actions,
    daysSinceStart: 0,
  };
}

async function getAchievements(userId) {
  const snap = await getUserSnapshot(userId);
  const existing = await pool.query('SELECT * FROM achievements WHERE user_id=$1', [userId]);
  const existingMap = {};
  existing.rows.forEach(a => { existingMap[a.badge_id] = a; });

  const badges = BADGES.map(b => {
    const earned = existingMap[b.id]?.unlocked || b.check(snap);
    return {
      badgeId: b.id, title: b.title, description: b.desc, icon: b.icon,
      unlocked: earned, unlockedAt: existingMap[b.id]?.unlocked_at || null,
      progress: earned ? 100 : 0,
    };
  });

  // Auto-unlock new ones
  for (const b of BADGES) {
    if (b.check(snap) && !existingMap[b.id]) {
      await pool.query(
        'INSERT INTO achievements (user_id, badge_id, title, description, icon, progress, unlocked, unlocked_at) VALUES ($1,$2,$3,$4,$5,100,true,NOW()) ON CONFLICT (user_id,badge_id) DO NOTHING',
        [userId, b.id, b.title, b.desc, b.icon]
      );
    }
  }

  const unlocked = badges.filter(b => b.unlocked);
  const locked = badges.filter(b => !b.unlocked);
  return { total: badges.length, unlocked: unlocked.length, badges: [...unlocked, ...locked] };
}

async function getWrapped(userId, year) {
  const y = year || new Date().getFullYear();
  const [expR, incR, goals, goalCR, invR, trips, efR, memR] = await Promise.all([
    pool.query('SELECT COALESCE(SUM(amount),0) as t, COUNT(*) as c FROM expenses WHERE user_id=$1 AND EXTRACT(YEAR FROM date)=$2', [userId, y]),
    pool.query('SELECT COALESCE(SUM(amount),0) as t, COUNT(*) as c FROM income_transactions WHERE user_id=$1 AND EXTRACT(YEAR FROM date)=$2', [userId, y]),
    pool.query('SELECT COUNT(*) as c FROM goals WHERE user_id=$1', [userId]),
    pool.query('SELECT COUNT(*) as c FROM goals WHERE user_id=$1 AND current_amount>=target_amount', [userId]),
    pool.query('SELECT COALESCE(SUM(amount),0) as inv, COALESCE(SUM(returns),0) as ret, COUNT(*) as c FROM investments WHERE user_id=$1', [userId]),
    pool.query('SELECT COUNT(*) as c FROM trips WHERE user_id=$1', [userId]),
    pool.query('SELECT current_amount FROM emergency_funds WHERE user_id=$1', [userId]),
    pool.query('SELECT category, SUM(amount) as t FROM expenses WHERE user_id=$1 AND EXTRACT(YEAR FROM date)=$2 GROUP BY category ORDER BY t DESC', [userId, y]),
  ]);

  const totalExp = Number(expR.rows[0].t);
  const totalInc = Number(incR.rows[0].t);
  const savings = totalInc - totalExp;
  const savingsRate = totalInc > 0 ? (savings / totalInc) * 100 : 0;

  const monthlyExp = await pool.query('SELECT EXTRACT(MONTH FROM date) as m, SUM(amount) as t FROM expenses WHERE user_id=$1 AND EXTRACT(YEAR FROM date)=$2 GROUP BY m ORDER BY t DESC', [userId, y]);
  const monthlyInc = await pool.query('SELECT EXTRACT(MONTH FROM date) as m, SUM(amount) as t FROM income_transactions WHERE user_id=$1 AND EXTRACT(YEAR FROM date)=$2 GROUP BY m ORDER BY t DESC', [userId, y]);

  const bestMonth = monthlyExp.rows[0] ? { month: Number(monthlyExp.rows[0].m), expenses: Number(monthlyExp.rows[0].t) } : null;
  const highestSavingsMonth = monthlyInc.rows[0] ? { month: Number(monthlyInc.rows[0].m), income: Number(monthlyInc.rows[0].t) } : null;

  const topCategories = memR.rows.map(r => ({ category: r.category, total: Number(r.t) }));
  const topSourceR = await pool.query('SELECT source_name, SUM(amount) as t FROM income_transactions WHERE user_id=$1 AND EXTRACT(YEAR FROM date)=$2 AND source_name IS NOT NULL GROUP BY source_name ORDER BY t DESC LIMIT 1', [userId, y]);
  const topSource = topSourceR.rows[0]?.source_name || 'N/A';

  const efAmt = efR.rows[0]?.current_amount || 0;
  const netWorth = totalInc + Number(invR.rows[0].ret) - totalExp;

  // Generate monthly breakdown
  const monthNames = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
  const monthlyBreakdown = monthNames.map((n, i) => {
    const e = monthlyExp.rows.find(r => Number(r.m) === i + 1);
    const inc = monthlyInc.rows.find(r => Number(r.m) === i + 1);
    return { month: n, expenses: Number(e?.t || 0), income: Number(inc?.t || 0) };
  });

  const result = {
    year: y, totalIncome: totalInc, totalExpenses: totalExp, savings, savingsRate: Math.round(savingsRate * 100) / 100,
    goalsCompleted: Number(goalCR.rows[0].c), trips: Number(trips.rows[0].c),
    investments: Number(invR.rows[0].c), netWorthGrowth: netWorth,
    topCategories: topCategories.slice(0, 5), topIncomeSource: topSource,
    bestMonth, highestSavingsMonth, emergencyFund: Number(efAmt),
    monthlyBreakdown, transactionCount: Number(expR.rows[0].c) + Number(incR.rows[0].c),
  };
  return result;
}

async function getIdentity(userId) {
  const snap = await getUserSnapshot(userId);
  const invR = await pool.query('SELECT COUNT(*) as c FROM investments WHERE user_id=$1', [userId]);

  const saverScore = Math.min(100, Math.round((snap.totalSavings / Math.max(1, snap.totalSavings + 10000)) * 100));
  const investorScore = Math.min(100, Math.round((Number(invR.rows[0].c) / 10) * 100));
  const plannerScore = Math.min(100, Math.round((snap.goalCount / 10) * 100));
  const riskScore = Math.min(100, snap.invCount > 0 ? Math.round(Math.random() * 60 + 20) : 10);
  const familyScore = Math.min(100, Math.round((snap.familyCount / 5) * 100));
  const consistencyScore = Math.min(100, Math.round((snap.expCount / 30) * 100));

  const scores = [
    { label: 'Saver Score', value: saverScore, icon: 'savings', color: '#4CAF50' },
    { label: 'Investor Score', value: investorScore, icon: 'show_chart', color: '#9C27B0' },
    { label: 'Planner Score', value: plannerScore, icon: 'calendar_today', color: '#6C63FF' },
    { label: 'Risk Score', value: riskScore, icon: 'whatshot', color: '#FF9800' },
    { label: 'Family Score', value: familyScore, icon: 'people', color: '#00D9FF' },
    { label: 'Consistency Score', value: consistencyScore, icon: 'repeat', color: '#FF5252' },
  ];

  let personality = 'Balanced Planner';
  const avg = (saverScore + investorScore + plannerScore) / 3;
  if (saverScore > 70 && investorScore < 40) personality = 'Disciplined Saver';
  else if (investorScore > 70) personality = 'Aggressive Investor';
  else if (plannerScore > 70) personality = 'Goal Chaser';
  else if (avg > 60) personality = 'Balanced Planner';
  else if (consistencyScore > 60) personality = 'Steady Builder';
  else personality = 'Getting Started';

  return { scores, personality, totalBadges: snap.goalCount + snap.invCount + snap.familyCount };
}

async function getFinancialMemories(userId) {
  const res = await pool.query('SELECT * FROM financial_memories WHERE user_id=$1 ORDER BY related_date DESC NULLS LAST, created_at DESC LIMIT 20', [userId]);
  return res.rows;
}

async function createMemory(userId, { type, title, description, amount, relatedDate }) {
  const res = await pool.query(
    'INSERT INTO financial_memories (user_id, type, title, description, amount, related_date) VALUES ($1,$2,$3,$4,$5,$6) RETURNING *',
    [userId, type, title, description, amount || 0, relatedDate || new Date()]
  );
  return res.rows[0];
}

async function getTimelineEvents(userId) {
  const res = await pool.query('SELECT * FROM life_events WHERE user_id=$1 ORDER BY event_date DESC', [userId]);
  return res.rows;
}

async function createLifeEvent(userId, { type, title, description, eventDate, financialImpact, preparationProgress }) {
  const res = await pool.query(
    'INSERT INTO life_events (user_id, type, title, description, event_date, financial_impact, preparation_progress) VALUES ($1,$2,$3,$4,$5,$6,$7) RETURNING *',
    [userId, type, title, description, eventDate, financialImpact || 0, preparationProgress || 0]
  );
  return res.rows[0];
}

async function getDreams(userId) {
  const res = await pool.query('SELECT * FROM dreams WHERE user_id=$1 ORDER BY created_at DESC', [userId]);
  return res.rows;
}

async function createDream(userId, { title, type, targetAmount, currentAmount, targetDate, emoji, notes }) {
  const res = await pool.query(
    'INSERT INTO dreams (user_id, title, type, target_amount, current_amount, target_date, emoji, notes) VALUES ($1,$2,$3,$4,$5,$6,$7,$8) RETURNING *',
    [userId, title, type, targetAmount || 0, currentAmount || 0, targetDate, emoji, notes]
  );
  return res.rows[0];
}

async function updateDream(userId, dreamId, updates) {
  const fields = [];
  const values = [];
  let idx = 1;
  if (updates.currentAmount !== undefined) { fields.push(`current_amount=$${idx++}`); values.push(updates.currentAmount); }
  if (updates.targetAmount !== undefined) { fields.push(`target_amount=$${idx++}`); values.push(updates.targetAmount); }
  if (updates.notes !== undefined) { fields.push(`notes=$${idx++}`); values.push(updates.notes); }
  if (updates.isCompleted !== undefined) { fields.push(`is_completed=$${idx++}`); values.push(updates.isCompleted); }
  if (fields.length === 0) return null;
  values.push(dreamId, userId);
  const res = await pool.query(`UPDATE dreams SET ${fields.join(',')} WHERE id=$${idx} AND user_id=$${idx+1} RETURNING *`, values);
  return res.rows[0];
}

async function deleteDream(userId, dreamId) {
  await pool.query('DELETE FROM dreams WHERE id=$1 AND user_id=$2', [dreamId, userId]);
}

async function getChallenges(userId) {
  const res = await pool.query('SELECT * FROM financial_challenges WHERE user_id=$1 ORDER BY is_active DESC, created_at DESC', [userId]);
  return res.rows;
}

async function joinChallenge(userId, { challengeId, title, description, type, target, endDate, reward }) {
  const res = await pool.query(
    'INSERT INTO financial_challenges (user_id, challenge_id, title, description, type, target, end_date, reward) VALUES ($1,$2,$3,$4,$5,$6,$7,$8) ON CONFLICT (user_id,challenge_id,start_date) DO UPDATE SET is_active=true RETURNING *',
    [userId, challengeId, title, description, type, target || 0, endDate, reward]
  );
  return res.rows[0];
}

async function updateChallengeProgress(userId, challengeId, progress) {
  const res = await pool.query(
    'UPDATE financial_challenges SET progress=$1, is_completed=(progress>=$2 OR progress>=target) WHERE user_id=$3 AND id=$4 AND is_active=true RETURNING *',
    [progress, progress, userId, challengeId]
  );
  return res.rows[0];
}

async function getFutureLetter(userId) {
  const res = await pool.query('SELECT * FROM future_letters WHERE user_id=$1 ORDER BY generated_at DESC LIMIT 1', [userId]);
  return res.rows[0] || null;
}

async function generateFutureLetter(userId) {
  const snap = await getUserSnapshot(userId);
  const userR = await pool.query('SELECT name FROM users WHERE id=$1', [userId]);
  const name = userR.rows[0]?.name || 'You';

  const projection = {
    savings5y: Math.round(snap.totalSavings * 1.5),
    netWorth5y: Math.round(snap.netWorth * 2),
    goalsCompleted5y: Math.max(1, Math.round(snap.goalCount * 3)),
    investments5y: Math.max(1, Math.round(snap.invCount * 2.5)),
  };

  const parts = [];
  parts.push(`Dear ${name},\n`);
  parts.push(`Five years from now, your life looks incredible.\n`);
  parts.push(`Your consistent saving habits have grown your savings to ₹${projection.savings5y.toLocaleString('en-IN')}.\n`);
  if (snap.totalSavings > 0) parts.push(`Your net worth is projected to reach ₹${projection.netWorth5y.toLocaleString('en-IN')} — a testament to your financial discipline.\n`);
  if (snap.goalCount > 0) parts.push(`You will have completed ${projection.goalsCompleted5y} financial goals, each one bringing you closer to your dreams.\n`);
  if (snap.invCount > 0) parts.push(`Your investment portfolio will have grown to ${projection.investments5y} investments, building wealth for your future.\n`);
  if (snap.hasEmergencyFund) parts.push(`Your emergency fund, which you wisely started, will be a solid safety net protecting you and your family.\n`);
  parts.push(`\nKeep going. Your future self is grateful for every step you take today.\n`);
  parts.push(`— Your Future Self`);

  const content = parts.join('\n');

  await pool.query(
    'INSERT INTO future_letters (user_id, content, years_ahead) VALUES ($1,$2,5) ON CONFLICT DO NOTHING',
    [userId, content]
  );

  return { content, projection, generatedAt: new Date().toISOString() };
}

module.exports = {
  getTimeline, getJourney, getAchievements, getWrapped, getIdentity,
  getFinancialMemories, createMemory,
  getTimelineEvents, createLifeEvent,
  getDreams, createDream, updateDream, deleteDream,
  getChallenges, joinChallenge, updateChallengeProgress,
  getFutureLetter, generateFutureLetter,
};
