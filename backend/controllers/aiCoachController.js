const { pool } = require('../config/database');

const GROQ_API = 'https://api.groq.com/openai/v1/chat/completions';
const GROQ_KEY = process.env.GROQ_API_KEY;
const MODEL = 'llama-3.3-70b-versatile';

async function queryGroq(systemPrompt, userPrompt, maxTokens = 600) {
  const response = await fetch(GROQ_API, {
    method: 'POST',
    headers: {
      'Authorization': `Bearer ${GROQ_KEY}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      model: MODEL,
      messages: [
        { role: 'system', content: systemPrompt },
        { role: 'user', content: userPrompt },
      ],
      max_tokens: maxTokens,
      temperature: 0.7,
    }),
  });
  if (!response.ok) {
    const err = await response.text();
    throw new Error(`Groq API error: ${response.status} ${err}`);
  }
  const data = await response.json();
  return data.choices?.[0]?.message?.content?.trim() || '';
}

function calcHealthScore(incomeTotal, expenseTotal, prevIncome, prevExpense, eFund, invTotal, goals) {
  const savings = Math.max(incomeTotal - expenseTotal, 0);
  const savingsRate = incomeTotal > 0 ? (savings / incomeTotal) * 100 : 0;

  let score = 0;
  let breakdown = {};

  score += Math.min(savingsRate * 0.5, 25);
  breakdown.savings_rate = { score: Math.min(savingsRate * 0.5, 25), max: 25 };

  if (prevIncome > 0) {
    const incomeStability = 100 - Math.min(Math.abs(((incomeTotal - prevIncome) / prevIncome) * 100), 100);
    score += incomeStability * 0.1;
    breakdown.income_stability = { score: incomeStability * 0.1, max: 10 };
  } else {
    score += 5;
    breakdown.income_stability = { score: 5, max: 10 };
  }

  if (prevExpense > 0) {
    const expenseStability = 100 - Math.min(Math.abs(((expenseTotal - prevExpense) / prevExpense) * 100), 100);
    score += expenseStability * 0.1;
    breakdown.expense_stability = { score: expenseStability * 0.1, max: 10 };
  } else {
    score += 5;
    breakdown.expense_stability = { score: 5, max: 10 };
  }

  const efMonths = eFund && expenseTotal > 0 ? Math.min(eFund.current_amount / (expenseTotal / 4.33), 12) : 0;
  score += Math.min(efMonths * 3, 18);
  breakdown.emergency_fund = { score: Math.min(efMonths * 3, 18), max: 18 };

  if (goals.length > 0) {
    const avgProgress = goals.reduce((s, g) => {
      const target = Number(g.target_amount || 0);
      const current = Number(g.current_amount || 0);
      return s + (target > 0 ? (current / target) * 100 : 0);
    }, 0) / goals.length;
    score += Math.min(avgProgress * 0.12, 12);
    breakdown.goal_progress = { score: Math.min(avgProgress * 0.12, 12), max: 12 };
  }

  score += Math.min(invTotal > 0 ? 10 : 0, 10);
  breakdown.investment_activity = { score: Math.min(invTotal > 0 ? 10 : 0, 10), max: 10 };

  const expenseRatio = incomeTotal > 0 ? expenseTotal / incomeTotal : 1;
  const debtScore = Math.max(0, (1 - expenseRatio) * 15);
  score += Math.min(debtScore, 15);
  breakdown.debt_ratio = { score: Math.min(debtScore, 15), max: 15 };

  return {
    score: Math.min(Math.max(Math.round(score), 0), 100),
    breakdown,
  };
}

function getHealthLabel(score) {
  if (score >= 85) return 'Excellent';
  if (score >= 70) return 'Good';
  if (score >= 50) return 'Average';
  return 'Poor';
}

const getAiDashboard = async (req, res) => {
  try {
    const now = new Date();
    const y = now.getFullYear();
    const m = now.getMonth() + 1;
    const prevM = m === 1 ? 12 : m - 1;
    const prevY = m === 1 ? y - 1 : y;

    const [incomeCur, expenseCur, incomePrev, expensePrev, goals, eFund, investments, categories, family] = await Promise.all([
      pool.query(`SELECT COALESCE(SUM(amount),0) as total FROM income_transactions WHERE user_id=$1 AND EXTRACT(YEAR FROM date)=$2 AND EXTRACT(MONTH FROM date)=$3`, [req.userId, y, m]),
      pool.query(`SELECT COALESCE(SUM(amount),0) as total FROM expenses WHERE user_id=$1 AND EXTRACT(YEAR FROM date)=$2 AND EXTRACT(MONTH FROM date)=$3`, [req.userId, y, m]),
      pool.query(`SELECT COALESCE(SUM(amount),0) as total FROM income_transactions WHERE user_id=$1 AND EXTRACT(YEAR FROM date)=$2 AND EXTRACT(MONTH FROM date)=$3`, [req.userId, prevY, prevM]),
      pool.query(`SELECT COALESCE(SUM(amount),0) as total FROM expenses WHERE user_id=$1 AND EXTRACT(YEAR FROM date)=$2 AND EXTRACT(MONTH FROM date)=$3`, [req.userId, prevY, prevM]),
      pool.query(`SELECT title, target_amount, current_amount, deadline FROM goals WHERE user_id=$1`, [req.userId]),
      pool.query(`SELECT current_amount, target_amount, monthly_contribution FROM emergency_funds WHERE user_id=$1`, [req.userId]),
      pool.query(`SELECT COALESCE(SUM(amount),0) as total, COALESCE(SUM(returns),0) as returns FROM investments WHERE user_id=$1`, [req.userId]),
      pool.query(`SELECT category, SUM(amount) as total FROM expenses WHERE user_id=$1 AND EXTRACT(YEAR FROM date)=$2 AND EXTRACT(MONTH FROM date)=$3 GROUP BY category ORDER BY total DESC`, [req.userId, y, m]),
      pool.query(`SELECT COALESCE(fm.name, e.beneficiary) as name, SUM(e.amount) as total FROM expenses e LEFT JOIN family_members fm ON fm.id::text = e.beneficiary WHERE e.user_id=$1 AND EXTRACT(YEAR FROM e.date)=$2 AND EXTRACT(MONTH FROM e.date)=$3 GROUP BY e.beneficiary, fm.name ORDER BY total DESC`, [req.userId, y, m]),
    ]);

    const incomeTotal = Number(incomeCur.rows[0]?.total || 0);
    const expenseTotal = Number(expenseCur.rows[0]?.total || 0);
    const savings = Math.max(incomeTotal - expenseTotal, 0);
    const prevIncomeTotal = Number(incomePrev.rows[0]?.total || 0);
    const prevExpenseTotal = Number(expensePrev.rows[0]?.total || 0);
    const eFundRow = eFund.rows[0];
    const invTotal = Number(investments.rows[0]?.total || 0);

    const health = calcHealthScore(incomeTotal, expenseTotal, prevIncomeTotal, prevExpenseTotal, eFundRow, invTotal, goals.rows);
    const healthLabel = getHealthLabel(health.score);

    const goalProgress = goals.rows.length > 0
      ? Math.round(goals.rows.reduce((s, g) => {
          const t = Number(g.target_amount || 1);
          const c = Number(g.current_amount || 0);
          return s + (c / t) * 100;
        }, 0) / goals.rows.length)
      : 0;

    const monthlySummary = {
      income: incomeTotal,
      expenses: expenseTotal,
      savings,
      savings_rate: incomeTotal > 0 ? Math.round((savings / incomeTotal) * 1000) / 10 : 0,
      goal_progress: goalProgress,
    };

    const systemPrompt = `You are MoneyLens AI — an expert Indian financial coach. Generate a concise financial dashboard analysis.

Respond ONLY with valid JSON, no markdown, no backticks. Use this exact structure:
{
  "risk_alerts": [
    {"type": "overspend|savings_low|goal_behind|income_drop|ef_low", "message": "short alert message in Hinglish", "severity": "high|medium|low"}
  ],
  "recommendations": [
    {"area": "spending|savings|income|goals|investment|emergency_fund", "message": "actionable tip in Hinglish", "impact": "high|medium|low"}
  ],
  "achievements": [
    {"icon": "emoji", "message": "achievement message"}
  ]
}`;

    const riskAlerts = [];
    if (expenseTotal > 0 && incomeTotal > 0) {
      const ratio = expenseTotal / incomeTotal;
      if (ratio > 0.8) riskAlerts.push({ type: 'overspend', message: `Bhai, aap ${Math.round(ratio * 100)}% income kharach rahe ho — thoda control karo.`, severity: 'high' });
      else if (ratio > 0.6) riskAlerts.push({ type: 'overspend', message: `Expenses ${Math.round(ratio * 100)}% of income hai. Saving ka chance hai abhi bhi.`, severity: 'medium' });
    }
    const savingsRate = incomeTotal > 0 ? (savings / incomeTotal) * 100 : 0;
    if (savingsRate < 10 && incomeTotal > 0) riskAlerts.push({ type: 'savings_low', message: `Sirf ${Math.round(savingsRate)}% savings hai. 20% target rakho.`, severity: 'high' });
    if (prevIncomeTotal > 0 && incomeTotal < prevIncomeTotal) riskAlerts.push({ type: 'income_drop', message: `Income ${Math.round(((prevIncomeTotal - incomeTotal) / prevIncomeTotal) * 100)}% gir gayi last month se.`, severity: 'high' });
    if (eFundRow) {
      const efMonths = expenseTotal > 0 ? Number(eFundRow.current_amount) / (expenseTotal / 4.33) : 0;
      if (efMonths < 3) riskAlerts.push({ type: 'ef_low', message: `Emergency fund sirf ${efMonths.toFixed(1)} months ka hai. 6 months chahiye.`, severity: 'high' });
    }
    if (goals.rows.length > 0) {
      const behindGoals = goals.rows.filter(g => {
        const target = Number(g.target_amount || 0);
        const current = Number(g.current_amount || 0);
        if (target > 0 && g.deadline) {
          const remaining = target - current;
          const monthsLeft = Math.max(1, (new Date(g.deadline) - new Date()) / (30 * 24 * 60 * 60 * 1000));
          const monthlyNeed = remaining / monthsLeft;
          return monthlyNeed > (savingsRate > 0 ? savings : 0) * 0.5;
        }
        return false;
      });
      if (behindGoals.length > 0) riskAlerts.push({ type: 'goal_behind', message: `"${behindGoals[0].title}" goal ke peeche ho. Zyada save karo.`, severity: 'medium' });
    }

    const userPrompt = JSON.stringify({
      income: incomeTotal, expenses: expenseTotal, savings, savings_rate: Math.round(savingsRate * 10) / 10,
      health_score: health.score, health_label: healthLabel,
      goals: goals.rows.map(g => ({ title: g.title, current: Number(g.current_amount), target: Number(g.target_amount) })),
      emergency_fund: eFundRow ? { current: Number(eFundRow.current_amount), target: Number(eFundRow.target_amount) } : null,
      total_investments: invTotal,
    });

    let aiResponse = { risk_alerts: riskAlerts, recommendations: [], achievements: [] };
    try {
      const aiText = await queryGroq(systemPrompt, userPrompt, 400);
      const parsed = JSON.parse(aiText);
      if (parsed.risk_alerts) aiResponse.risk_alerts = [...riskAlerts, ...parsed.risk_alerts].slice(0, 5);
      if (parsed.recommendations) aiResponse.recommendations = parsed.recommendations.slice(0, 5);
      if (parsed.achievements) aiResponse.achievements = parsed.achievements.slice(0, 3);
    } catch (_) {}

    if (aiResponse.recommendations.length === 0) {
      if (savingsRate < 20) aiResponse.recommendations.push({ area: 'savings', message: 'Har mahine 20% income save karne ka target rakho. Auto-save setup karo.', impact: 'high' });
      else aiResponse.recommendations.push({ area: 'savings', message: 'Shaandaar savings! Ab isse goals aur investments mein lagao.', impact: 'medium' });
      if (!eFundRow || Number(eFundRow.current_amount) < expenseTotal * 3) aiResponse.recommendations.push({ area: 'emergency_fund', message: '6 months ka emergency fund banao. Har month thoda alag rakho.', impact: 'high' });
    }
    if (aiResponse.achievements.length === 0) {
      if (savingsRate >= 20) aiResponse.achievements.push({ icon: '🎯', message: '20%+ savings rate! You\'re a saving pro!' });
      if (goals.rows.some(g => Number(g.current_amount) >= Number(g.target_amount) * 0.5)) aiResponse.achievements.push({ icon: '🏆', message: 'Halfway to your goal! Keep going!' });
      aiResponse.achievements.push({ icon: '📊', message: 'Tracking finances daily — consistency is key!' });
    }

    res.json({
      health_score: health.score,
      health_label: healthLabel,
      health_breakdown: health.breakdown,
      monthly_summary: monthlySummary,
      risk_alerts: aiResponse.risk_alerts,
      recommendations: aiResponse.recommendations,
      achievements: aiResponse.achievements,
    });
  } catch (err) {
    console.error('AI dashboard error:', err);
    res.status(500).json({ error: 'AI dashboard failed' });
  }
};

const getAiInsights = async (req, res) => {
  try {
    const now = new Date();
    const y = now.getFullYear();
    const m = now.getMonth() + 1;
    const prevM = m === 1 ? 12 : m - 1;
    const prevY = m === 1 ? y - 1 : y;

    const [incomeCur, expenseCur, incomePrev, expensePrev, categoriesCur, categoriesPrev, eFund] = await Promise.all([
      pool.query(`SELECT COALESCE(SUM(amount),0) as total FROM income_transactions WHERE user_id=$1 AND EXTRACT(YEAR FROM date)=$2 AND EXTRACT(MONTH FROM date)=$3`, [req.userId, y, m]),
      pool.query(`SELECT COALESCE(SUM(amount),0) as total FROM expenses WHERE user_id=$1 AND EXTRACT(YEAR FROM date)=$2 AND EXTRACT(MONTH FROM date)=$3`, [req.userId, y, m]),
      pool.query(`SELECT COALESCE(SUM(amount),0) as total FROM income_transactions WHERE user_id=$1 AND EXTRACT(YEAR FROM date)=$2 AND EXTRACT(MONTH FROM date)=$3`, [req.userId, prevY, prevM]),
      pool.query(`SELECT COALESCE(SUM(amount),0) as total FROM expenses WHERE user_id=$1 AND EXTRACT(YEAR FROM date)=$2 AND EXTRACT(MONTH FROM date)=$3`, [req.userId, prevY, prevM]),
      pool.query(`SELECT category, SUM(amount) as total FROM expenses WHERE user_id=$1 AND EXTRACT(YEAR FROM date)=$2 AND EXTRACT(MONTH FROM date)=$3 GROUP BY category ORDER BY total DESC`, [req.userId, y, m]),
      pool.query(`SELECT category, SUM(amount) as total FROM expenses WHERE user_id=$1 AND EXTRACT(YEAR FROM date)=$2 AND EXTRACT(MONTH FROM date)=$3 GROUP BY category ORDER BY total DESC`, [req.userId, prevY, prevM]),
      pool.query(`SELECT current_amount, target_amount FROM emergency_funds WHERE user_id=$1`, [req.userId]),
    ]);

    const incomeTotal = Number(incomeCur.rows[0]?.total || 0);
    const expenseTotal = Number(expenseCur.rows[0]?.total || 0);
    const prevIncomeTotal = Number(incomePrev.rows[0]?.total || 0);
    const prevExpenseTotal = Number(expensePrev.rows[0]?.total || 0);
    const savings = incomeTotal - expenseTotal;
    const prevSavings = prevIncomeTotal - prevExpenseTotal;
    const savingsRate = incomeTotal > 0 ? (savings / incomeTotal) * 100 : 0;

    const insights = [];

    const catCurMap = {};
    categoriesCur.rows.forEach(r => { catCurMap[r.category] = Number(r.total); });
    const catPrevMap = {};
    categoriesPrev.rows.forEach(r => { catPrevMap[r.category] = Number(r.total); });

    const allCats = new Set([...Object.keys(catCurMap), ...Object.keys(catPrevMap)]);
    allCats.forEach(cat => {
      const cur = catCurMap[cat] || 0;
      const prev = catPrevMap[cat] || 0;
      if (prev > 0 && cur > 0) {
        const change = ((cur - prev) / prev) * 100;
        if (Math.abs(change) >= 5) {
          insights.push({
            type: 'spending',
            category: cat,
            message: `${cat} spending ${change > 0 ? 'increased' : 'decreased'} by ${Math.round(Math.abs(change))}%`,
            change: Math.round(change * 10) / 10,
            is_positive: change < 0,
          });
        }
      }
    });

    if (prevIncomeTotal > 0) {
      const incChange = ((incomeTotal - prevIncomeTotal) / prevIncomeTotal) * 100;
      if (Math.abs(incChange) >= 3) {
        insights.push({
          type: 'income',
          message: `Income ${incChange > 0 ? 'grew' : 'declined'} by ${Math.round(Math.abs(incChange))}%`,
          change: Math.round(incChange * 10) / 10,
          is_positive: incChange > 0,
        });
      }
    }

    if (prevSavings > 0) {
      const savChange = ((savings - prevSavings) / Math.abs(prevSavings)) * 100;
      if (Math.abs(savChange) >= 5) {
        insights.push({
          type: 'savings',
          message: `Savings ${savChange > 0 ? 'improved' : 'declined'} by ${Math.round(Math.abs(savChange))}%`,
          change: Math.round(savChange * 10) / 10,
          is_positive: savChange > 0,
        });
      }
    }

    if (eFund.rows[0]) {
      const efCurrent = Number(eFund.rows[0].current_amount);
      const efTarget = Number(eFund.rows[0].target_amount);
      const monthsCovered = expenseTotal > 0 ? efCurrent / (expenseTotal / 4.33) : 0;
      insights.push({
        type: 'emergency_fund',
        message: `Emergency fund covers ${monthsCovered.toFixed(1)} months${efTarget > 0 ? ` (${Math.round((efCurrent / efTarget) * 100)}% of target)` : ''}`,
        change: monthsCovered,
        is_positive: monthsCovered >= 3,
      });
    }

    const systemPrompt = `You are MoneyLens AI. Generate smart financial observations from this data.

Respond ONLY with valid JSON array (no markdown, no backticks):
[{"type": "spending|income|savings|goal|investment|family", "message": "insight in Hinglish with ₹ amounts", "is_positive": true|false, "change": numeric_percentage_change_or_null}]

Rules:
- Each insight must be specific with actual numbers
- Use ₹ and Indian format
- Mix Hindi/English naturally
- Max 5 insights total
- No generic advice — only data-backed observations
- Include a numeric "change" field (percentage) when the observation implies a trend or change; omit or set null otherwise`;

    const goalsRes = await pool.query(`SELECT title, current_amount, target_amount FROM goals WHERE user_id=$1`, [req.userId]);
    const tripsRes = await pool.query(`SELECT name, budget FROM trips WHERE user_id=$1`, [req.userId]);
    const invRes = await pool.query(`SELECT type, SUM(amount) as total FROM investments WHERE user_id=$1 GROUP BY type ORDER BY total DESC`, [req.userId]);

    const userPrompt = JSON.stringify({
      income: `Current: ₹${incomeTotal}, Previous: ₹${prevIncomeTotal}`,
      expenses: `Current: ₹${expenseTotal}, Previous: ₹${prevExpenseTotal}`,
      savings: `Current: ₹${savings} (${Math.round(savingsRate)}%)`,
      category_changes: insights.filter(i => i.type === 'spending').map(i => ({ category: i.category, change: `${i.change > 0 ? '+' : ''}${i.change}%` })),
      goals: goalsRes.rows.map(g => `${g.title}: ₹${Number(g.current_amount)}/₹${Number(g.target_amount)}`),
      trips: tripsRes.rows.map(t => `${t.name}: budget ₹${Number(t.budget)}`),
      investments: invRes.rows.map(i => `${i.type}: ₹${Number(i.total)}`),
    });

    let aiInsights = [];
    try {
      const aiText = await queryGroq(systemPrompt, userPrompt, 400);
      aiInsights = JSON.parse(aiText);
    } catch (_) {}

    const allInsights = [...insights, ...aiInsights].slice(0, 12);

    res.json({ insights: allInsights, generated_at: new Date().toISOString() });
  } catch (err) {
    console.error('AI insights error:', err);
    res.status(500).json({ error: 'AI insights failed' });
  }
};

const getAiForecast = async (req, res) => {
  try {
    const now = new Date();
    const y = now.getFullYear();
    const m = now.getMonth() + 1;

    const [incomeHistory, expenseHistory, goals, eFund, investments] = await Promise.all([
      pool.query(`SELECT EXTRACT(MONTH FROM date) as month, EXTRACT(YEAR FROM date) as year, SUM(amount) as total FROM income_transactions WHERE user_id=$1 AND EXTRACT(YEAR FROM date)>=EXTRACT(YEAR FROM NOW())-1 GROUP BY year, month ORDER BY year, month`, [req.userId]),
      pool.query(`SELECT EXTRACT(MONTH FROM date) as month, EXTRACT(YEAR FROM date) as year, SUM(amount) as total FROM expenses WHERE user_id=$1 AND EXTRACT(YEAR FROM date)>=EXTRACT(YEAR FROM NOW())-1 GROUP BY year, month ORDER BY year, month`, [req.userId]),
      pool.query(`SELECT title, target_amount, current_amount, deadline FROM goals WHERE user_id=$1`, [req.userId]),
      pool.query(`SELECT current_amount, target_amount, monthly_contribution FROM emergency_funds WHERE user_id=$1`, [req.userId]),
      pool.query(`SELECT COALESCE(SUM(amount),0) as total, COALESCE(SUM(returns),0) as returns FROM investments WHERE user_id=$1`, [req.userId]),
    ]);

    const incomeAvgs = incomeHistory.rows.map(r => Number(r.total));
    const expenseAvgs = expenseHistory.rows.map(r => Number(r.total));
    const avgIncome = incomeAvgs.length > 0 ? incomeAvgs.reduce((s, v) => s + v, 0) / incomeAvgs.length : 0;
    const avgExpense = expenseAvgs.length > 0 ? expenseAvgs.reduce((s, v) => s + v, 0) / expenseAvgs.length : 0;

    const recentIncome = incomeAvgs.slice(-3);
    const recentExpense = expenseAvgs.slice(-3);
    const recentAvgIncome = recentIncome.length > 0 ? recentIncome.reduce((s, v) => s + v, 0) / recentIncome.length : avgIncome;
    const recentAvgExpense = recentExpense.length > 0 ? recentExpense.reduce((s, v) => s + v, 0) / recentExpense.length : avgExpense;

    const trendIncome = incomeAvgs.length >= 2 ? (incomeAvgs[incomeAvgs.length - 1] - incomeAvgs[incomeAvgs.length - 2]) : 0;
    const trendExpense = expenseAvgs.length >= 2 ? (expenseAvgs[expenseAvgs.length - 1] - expenseAvgs[expenseAvgs.length - 2]) : 0;

    const predictedIncome = Math.max(recentAvgIncome + trendIncome * 0.3, 0);
    const predictedExpense = Math.max(recentAvgExpense + trendExpense * 0.3, 0);
    const predictedSavings = Math.max(predictedIncome - predictedExpense, 0);

    const invTotal = Number(investments.rows[0]?.total || 0);
    const invReturns = Number(investments.rows[0]?.returns || 0);
    const efCurrent = Number(eFund.rows[0]?.current_amount || 0);
    const netWorth = invTotal + invReturns + efCurrent + predictedSavings;
    const projectedNetWorth = netWorth + predictedSavings * 11;

    const goalPredictions = goals.rows.map(g => {
      const target = Number(g.target_amount || 0);
      const current = Number(g.current_amount || 0);
      const remaining = Math.max(target - current, 0);
      let estimatedMonths = remaining > 0 && predictedSavings > 0 ? Math.ceil(remaining / predictedSavings) : null;
      if (g.deadline) {
        const deadlineDate = new Date(g.deadline);
        const monthsToDeadline = Math.max(0, (deadlineDate - now) / (30 * 24 * 60 * 60 * 1000));
        if (estimatedMonths && estimatedMonths > monthsToDeadline) {
          return { title: g.title, progress: target > 0 ? Math.round((current / target) * 100) : 0, estimated_months: estimatedMonths, deadline_months: Math.round(monthsToDeadline), on_track: false, extra_monthly_needed: Math.ceil((remaining - predictedSavings * monthsToDeadline) / monthsToDeadline) };
        }
      }
      return { title: g.title, progress: target > 0 ? Math.round((current / target) * 100) : 0, estimated_months: estimatedMonths, on_track: estimatedMonths ? true : false, extra_monthly_needed: 0 };
    });

    res.json({
      prediction_month: m + 1 > 12 ? 1 : m + 1,
      prediction_year: m + 1 > 12 ? y + 1 : y,
      predicted_income: Math.round(predictedIncome * 100) / 100,
      predicted_expenses: Math.round(predictedExpense * 100) / 100,
      predicted_savings: Math.round(predictedSavings * 100) / 100,
      confidence: Math.min(Math.round(incomeAvgs.length * 8), 95),
      net_worth: Math.round(netWorth * 100) / 100,
      projected_net_worth_1yr: Math.round(projectedNetWorth * 100) / 100,
      goal_predictions: goalPredictions,
      trends: {
        income: incomeAvgs.length >= 2 ? Math.round(((incomeAvgs[incomeAvgs.length - 1] - incomeAvgs[incomeAvgs.length - 2]) / incomeAvgs[incomeAvgs.length - 2]) * 1000) / 10 : 0,
        expenses: expenseAvgs.length >= 2 ? Math.round(((expenseAvgs[expenseAvgs.length - 1] - expenseAvgs[expenseAvgs.length - 2]) / expenseAvgs[expenseAvgs.length - 2]) * 1000) / 10 : 0,
      },
    });
  } catch (err) {
    console.error('AI forecast error:', err);
    res.status(500).json({ error: 'AI forecast failed' });
  }
};

const getAiGoals = async (req, res) => {
  try {
    const [goals, expenses, income] = await Promise.all([
      pool.query(`SELECT * FROM goals WHERE user_id=$1`, [req.userId]),
      pool.query(`SELECT COALESCE(SUM(amount),0) as total FROM expenses WHERE user_id=$1 AND EXTRACT(YEAR FROM date)=EXTRACT(YEAR FROM NOW()) AND EXTRACT(MONTH FROM date)=EXTRACT(MONTH FROM NOW())`, [req.userId]),
      pool.query(`SELECT COALESCE(SUM(amount),0) as total FROM income_transactions WHERE user_id=$1 AND EXTRACT(YEAR FROM date)=EXTRACT(YEAR FROM NOW()) AND EXTRACT(MONTH FROM date)=EXTRACT(MONTH FROM NOW())`, [req.userId]),
    ]);

    const currentIncome = Number(income.rows[0]?.total || 0);
    const currentExpense = Number(expenses.rows[0]?.total || 0);
    const monthlySavings = Math.max(currentIncome - currentExpense, 0);

    const goalAnalyses = goals.rows.map(g => {
      const target = Number(g.target_amount || 0);
      const current = Number(g.current_amount || 0);
      const remaining = Math.max(target - current, 0);
      const progress = target > 0 ? (current / target) * 100 : 0;

      let currentPaceMonths = null;
      if (monthlySavings > 0 && remaining > 0) {
        currentPaceMonths = Math.ceil(remaining / monthlySavings);
      }

      let suggestions = [];
      if (currentPaceMonths && g.deadline) {
        const monthsToDeadline = Math.max(0, (new Date(g.deadline) - new Date()) / (30 * 24 * 60 * 60 * 1000));
        if (currentPaceMonths > monthsToDeadline) {
          const extraNeeded = Math.ceil(remaining / monthsToDeadline - monthlySavings);
          if (extraNeeded > 0) {
            suggestions.push({ type: 'increase_contribution', message: `Increase monthly contribution by ₹${extraNeeded} to meet deadline.`, impact_months: Math.round(currentPaceMonths - monthsToDeadline) });
          }
        }
      }

      if (progress < 25 && current > 0) {
        suggestions.push({ type: 'accelerate', message: 'Try saving a fixed percentage each month automatically.', impact_months: null });
      }

      const completionEstimate = currentPaceMonths
        ? new Date(Date.now() + currentPaceMonths * 30 * 24 * 60 * 60 * 1000).toISOString().split('T')[0]
        : null;

      return {
        id: g.id,
        title: g.title,
        emoji: g.emoji || '🎯',
        target_amount: target,
        current_amount: current,
        remaining: remaining,
        progress: Math.round(progress * 10) / 10,
        deadline: g.deadline,
        current_pace_months: currentPaceMonths,
        estimated_completion: completionEstimate,
        on_track: g.deadline ? (currentPaceMonths ? currentPaceMonths <= Math.max(0, (new Date(g.deadline) - new Date()) / (30 * 24 * 60 * 60 * 1000)) : true) : null,
        suggestions: suggestions,
      };
    });

    const systemPrompt = `You are MoneyLens AI Goal Coach. Give short personalized advice in Hinglish for each goal.

Respond ONLY with valid JSON array (no markdown, no backticks):
[{"title": "goal title", "ai_message": "1-2 sentence Hinglish advice with ₹ amounts"}]

Max 3 goals. Be specific.`;

    const userPrompt = JSON.stringify({ goals: goalAnalyses.map(g => ({ title: g.title, progress: `${g.progress}%`, remaining: `₹${g.remaining}`, current_pace: g.current_pace_months ? `${g.current_pace_months} months` : 'N/A', deadline: g.deadline })) });

    let aiMessages = [];
    try {
      const aiText = await queryGroq(systemPrompt, userPrompt, 300);
      aiMessages = JSON.parse(aiText);
    } catch (_) {}

    res.json({ goals: goalAnalyses, ai_messages: aiMessages });
  } catch (err) {
    console.error('AI goals error:', err);
    res.status(500).json({ error: 'AI goals analysis failed' });
  }
};

const getAiFamily = async (req, res) => {
  try {
    const now = new Date();
    const y = now.getFullYear();
    const m = now.getMonth() + 1;

    const [familyMembers, familyExpenses, incomes] = await Promise.all([
      pool.query(`SELECT * FROM family_members WHERE user_id=$1 ORDER BY created_at`, [req.userId]),
      pool.query(`SELECT COALESCE(fm.name, e.beneficiary) as name, e.beneficiary as beneficiary_id, fm.monthly_income, SUM(e.amount) as total, COUNT(*) as count FROM expenses e LEFT JOIN family_members fm ON fm.id::text = e.beneficiary WHERE e.user_id=$1 AND EXTRACT(YEAR FROM e.date)=$2 AND EXTRACT(MONTH FROM e.date)=$3 GROUP BY e.beneficiary, fm.name, fm.monthly_income ORDER BY total DESC`, [req.userId, y, m]),
      pool.query(`SELECT COALESCE(SUM(amount),0) as total FROM income_transactions WHERE user_id=$1 AND EXTRACT(YEAR FROM date)=$2 AND EXTRACT(MONTH FROM date)=$3`, [req.userId, y, m]),
    ]);

    const familyIncome = Number(incomes.rows[0]?.total || 0);
    const totalFamilyExpense = familyExpenses.rows.reduce((s, r) => s + Number(r.total), 0);
    const membersWithStats = familyExpenses.rows.map(r => {
      const total = Number(r.total);
      const memberIncome = Number(r.monthly_income || 0);
      const savings = memberIncome - total;
      return {
        name: r.name || `Member ${r.beneficiary_id}`,
        total_spent: total,
        transaction_count: Number(r.count),
        monthly_income: memberIncome,
        savings_rate: memberIncome > 0 ? Math.round((savings / memberIncome) * 1000) / 10 : 0,
        contribution_percentage: totalFamilyExpense > 0 ? Math.round((total / totalFamilyExpense) * 1000) / 10 : 0,
      };
    });
    const familySavings = Math.max(familyIncome - totalFamilyExpense, 0);

    const sortedBySpending = [...membersWithStats].sort((a, b) => b.total_spent - a.total_spent);
    const sortedBySavings = [...membersWithStats].sort((a, b) => b.savings_rate - a.savings_rate);

    const systemPrompt = `You are MoneyLens AI Family Coach. Analyze family finances and give Hinglish advice.

Respond ONLY with valid JSON (no markdown, no backticks):
{
  "highlights": [{"member": "name", "message": "1 sentence observation about this member"}],
  "recommendations": [{"area": "saving|spending|planning", "message": "actionable tip in Hinglish"}]
}

Max 3 highlights and 2 recommendations.`;

    const userPrompt = JSON.stringify({
      total_family_income: familyIncome,
      total_family_expense: totalFamilyExpense,
      family_savings: familySavings,
      member_count: familyMembers.rows.length,
      members: membersWithStats,
      highest_spender: sortedBySpending[0] || null,
      highest_saver: sortedBySavings[0] || null,
    });

    let coaching = { highlights: [], recommendations: [] };
    try {
      const aiText = await queryGroq(systemPrompt, userPrompt, 300);
      coaching = JSON.parse(aiText);
    } catch (_) {}

    if (coaching.highlights.length === 0) {
      if (sortedBySpending.length > 0) coaching.highlights.push({ member: sortedBySpending[0].name, message: `Sabse zyada kharch ${sortedBySpending[0].name} kar rahe hain — ₹${sortedBySpending[0].total_spent}.` });
      if (sortedBySavings.length > 0) coaching.highlights.push({ member: sortedBySavings[0].name, message: `${sortedBySavings[0].name} ki savings rate ${sortedBySavings[0].savings_rate}% hai — great job!` });
    }

    res.json({
      total_income: familyIncome,
      total_expenses: totalFamilyExpense,
      total_savings: familySavings,
      member_count: familyMembers.rows.length,
      members: membersWithStats,
      highlights: coaching.highlights,
      recommendations: coaching.recommendations,
      highest_spender: sortedBySpending[0] || null,
      highest_saver: sortedBySavings[0] || null,
    });
  } catch (err) {
    console.error('AI family error:', err);
    res.status(500).json({ error: 'AI family analysis failed' });
  }
};

const getAiTrips = async (req, res) => {
  try {
    const [trips, tripExpenses] = await Promise.all([
      pool.query(`SELECT * FROM trips WHERE user_id=$1 ORDER BY created_at DESC`, [req.userId]),
      pool.query(`SELECT te.trip_id, te.title, te.amount, te.created_at, t.name as trip_name, t.budget FROM trip_expenses te JOIN trips t ON t.id = te.trip_id WHERE t.user_id=$1 ORDER BY te.created_at DESC`, [req.userId]),
    ]);

    const tripAnalyses = trips.rows.map(trip => {
      const tExpenses = tripExpenses.rows.filter(te => te.trip_id === trip.id);
      const totalSpent = tExpenses.reduce((s, e) => s + Number(e.amount), 0);
      const budget = Number(trip.budget || 0);
      const overBudget = budget > 0 ? totalSpent - budget : 0;

      const byCategory = {};
      tExpenses.forEach(e => {
        const cat = e.title || 'Other';
        byCategory[cat] = (byCategory[cat] || 0) + Number(e.amount);
      });
      const categories = Object.entries(byCategory)
        .map(([name, total]) => ({ name, total, percentage: totalSpent > 0 ? Math.round((total / totalSpent) * 100) : 0 }))
        .sort((a, b) => b.total - a.total);

      return {
        id: trip.id,
        name: trip.name,
        destination: trip.destination || '',
        budget: budget,
        total_spent: totalSpent,
        over_budget: overBudget > 0 ? overBudget : 0,
        under_budget: overBudget < 0 ? Math.abs(overBudget) : 0,
        expense_count: tExpenses.length,
        categories: categories,
      };
    });

    const systemPrompt = `You are MoneyLens AI Trip Coach. Give short Hinglish advice about trip spending.

Respond ONLY with valid JSON (no markdown, no backticks):
{"recommendations": [{"trip": "trip name", "message": "1 sentence tip about saving on this trip"}], "overall": "1-2 sentence overall trip spending advice"}

Max 3 recommendations.`;

    const userPrompt = JSON.stringify({ trips: tripAnalyses.map(t => ({ name: t.name, budget: t.budget, spent: t.total_spent, over_budget: t.over_budget, categories: t.categories.slice(0, 3) })) });

    let coaching = { recommendations: [], overall: '' };
    try {
      const aiText = await queryGroq(systemPrompt, userPrompt, 300);
      coaching = JSON.parse(aiText);
    } catch (_) {}

    res.json({ trips: tripAnalyses, recommendations: coaching.recommendations, overall_tip: coaching.overall });
  } catch (err) {
    console.error('AI trips error:', err);
    res.status(500).json({ error: 'AI trip analysis failed' });
  }
};

const getAiInvestments = async (req, res) => {
  try {
    const [investments, eFund] = await Promise.all([
      pool.query(`SELECT * FROM investments WHERE user_id=$1 ORDER BY created_at DESC`, [req.userId]),
      pool.query(`SELECT current_amount, target_amount FROM emergency_funds WHERE user_id=$1`, [req.userId]),
    ]);

    const totalInvested = investments.rows.reduce((s, i) => s + Number(i.amount), 0);
    const totalReturns = investments.rows.reduce((s, i) => s + Number(i.returns || 0), 0);
    const growthRate = totalInvested > 0 ? (totalReturns / totalInvested) * 100 : 0;

    const byType = {};
    investments.rows.forEach(i => {
      byType[i.type] = (byType[i.type] || 0) + Number(i.amount);
    });

    const typeDistribution = Object.entries(byType).map(([type, total]) => ({
      type,
      total,
      percentage: totalInvested > 0 ? Math.round((total / totalInvested) * 100) : 0,
    })).sort((a, b) => b.total - a.total);

    const efCurrent = Number(eFund.rows[0]?.current_amount || 0);
    const efTarget = Number(eFund.rows[0]?.target_amount || 0);
    const isConcentrated = typeDistribution.length > 0 && typeDistribution[0].percentage > 60;

    const systemPrompt = `You are MoneyLens AI Investment Coach. Give short Hinglish investment advice.

Respond ONLY with valid JSON (no markdown, no backticks):
{"advice": [{"type": "diversification|risk|growth|ef_priority", "message": "1 sentence actionable tip"}], "summary": "1-2 sentence overall portfolio summary"}

Max 3 advice items.`;

    const userPrompt = JSON.stringify({
      total_invested: totalInvested,
      total_returns: totalReturns,
      growth_rate: `${growthRate.toFixed(1)}%`,
      distribution: typeDistribution,
      emergency_fund: efCurrent > 0 ? `₹${efCurrent} (target: ₹${efTarget})` : 'No emergency fund yet',
    });

    let coaching = { advice: [], summary: '' };
    try {
      const aiText = await queryGroq(systemPrompt, userPrompt, 300);
      coaching = JSON.parse(aiText);
    } catch (_) {}

    if (coaching.advice.length === 0) {
      if (isConcentrated) coaching.advice.push({ type: 'diversification', message: `Portfolio ${typeDistribution[0].type} mein heavy hai. Doosre options mein bhi daalo.` });
      if (efCurrent < 50000) coaching.advice.push({ type: 'ef_priority', message: 'Pehle emergency fund banao, phir zyada invest karo.' });
      if (typeDistribution.length <= 2) coaching.advice.push({ type: 'diversification', message: 'Sirf 2 types mein invest hai. Mutual Funds ya Gold bhi add karo.' });
    }

    res.json({
      total_invested: totalInvested,
      total_returns: totalReturns,
      growth_rate: Math.round(growthRate * 100) / 100,
      monthly_growth: investments.rows.length > 0 ? Math.round((totalReturns / Math.max(investments.rows.length, 1)) * 100) / 100 : 0,
      annual_growth: Math.round(growthRate * 100) / 100,
      type_distribution: typeDistribution,
      risk_level: isConcentrated ? 'concentrated' : typeDistribution.length >= 4 ? 'diversified' : 'moderate',
      advice: coaching.advice,
      ai_summary: coaching.summary,
      emergency_fund_status: efCurrent > 0 ? `₹${efCurrent} available` : 'No emergency fund',
    });
  } catch (err) {
    console.error('AI investments error:', err);
    res.status(500).json({ error: 'AI investment analysis failed' });
  }
};

const getAiEmergencyFund = async (req, res) => {
  try {
    const [eFund, expenses] = await Promise.all([
      pool.query(`SELECT * FROM emergency_funds WHERE user_id=$1`, [req.userId]),
      pool.query(`SELECT COALESCE(SUM(amount),0) as total FROM expenses WHERE user_id=$1 AND EXTRACT(YEAR FROM date)=EXTRACT(YEAR FROM NOW()) AND EXTRACT(MONTH FROM date)=EXTRACT(MONTH FROM NOW())`, [req.userId]),
    ]);

    const monthlyExpense = Number(expenses.rows[0]?.total || 0);
    const efRow = eFund.rows[0];

    let response = {
      exists: !!efRow,
      current_amount: 0,
      target_amount: 0,
      monthly_contribution: 0,
      monthly_expenses: monthlyExpense,
      months_covered: 0,
      progress: 0,
      status: 'not_started',
      status_label: 'No Emergency Fund',
      recommendations: [],
    };

    if (efRow) {
      const current = Number(efRow.current_amount || 0);
      const target = Number(efRow.target_amount || 0);
      const monthly = Number(efRow.monthly_contribution || 0);
      const monthsCovered = monthlyExpense > 0 ? current / (monthlyExpense / 4.33) : 0;

      response.current_amount = current;
      response.target_amount = target;
      response.monthly_contribution = monthly;
      response.months_covered = Math.round(monthsCovered * 10) / 10;
      response.progress = target > 0 ? Math.round((current / target) * 100) : 0;

      if (monthsCovered >= 6) {
        response.status = 'excellent';
        response.status_label = 'Excellent — Fully Protected';
      } else if (monthsCovered >= 3) {
        response.status = 'good';
        response.status_label = 'Good — Partially Protected';
      } else if (monthsCovered >= 1) {
        response.status = 'average';
        response.status_label = 'Building — Needs More';
      } else {
        response.status = 'low';
        response.status_label = 'Low — Action Needed';
      }

      const targetMonths = 6;
      const targetAmount = monthlyExpense * (targetMonths / 4.33);
      const additionalNeeded = Math.max(0, targetAmount - current);

      if (monthsCovered < 6) {
        response.recommendations.push({
          type: 'increase_fund',
          message: `Target ${targetMonths} months coverage. Need ~₹${Math.round(additionalNeeded)} more.`,
          additional_amount_needed: Math.round(additionalNeeded),
        });
        if (monthly > 0) {
          const suggestedMonthly = Math.max(monthly, Math.ceil(additionalNeeded / 12));
          response.recommendations.push({
            type: 'monthly_contribution',
            message: `Current monthly: ₹${monthly}. Suggested: ₹${suggestedMonthly}/month.`,
            suggested_monthly: suggestedMonthly,
          });
        } else {
          const suggestedMonthly = Math.max(500, Math.ceil(additionalNeeded / 12));
          response.recommendations.push({
            type: 'start_contributing',
            message: `Start with ₹${suggestedMonthly}/month. Auto-transfer set karo.`,
            suggested_monthly: suggestedMonthly,
          });
        }
      }
    }

    const systemPrompt = `You are MoneyLens AI Emergency Fund Coach. Give short Hinglish advice about emergency funds.

Respond ONLY with valid JSON (no markdown, no backticks):
{"ai_message": "1-2 sentence personalized advice in Hinglish about emergency fund"}`;

    const userPrompt = JSON.stringify(response);

    if (response.exists) {
      try {
        const aiText = await queryGroq(systemPrompt, userPrompt, 200);
        const parsed = JSON.parse(aiText);
        response.ai_message = parsed.ai_message;
      } catch (_) {
        if (response.months_covered < 3) response.ai_message = `Bhai, emergency fund sirf ${response.months_covered} months ka hai. 6 months tak banao — pehle ise priority do.`;
        else if (response.months_covered >= 6) response.ai_message = `Strong emergency fund! ${response.months_covered} months covered — ab investments par focus karo.`;
        else response.ai_message = `Achha hai ${response.months_covered} months covered, but 6 months ka target rakho. Har month kuch alag karo.`;
      }
    } else {
      response.ai_message = 'Abhi tak emergency fund nahi banaya! 3-6 months ka expense cover karna zaroori hai. Aaj hi shuru karo.';
    }

    res.json(response);
  } catch (err) {
    console.error('AI emergency fund error:', err);
    res.status(500).json({ error: 'AI emergency fund analysis failed' });
  }
};

module.exports = {
  getAiDashboard,
  getAiInsights,
  getAiForecast,
  getAiGoals,
  getAiFamily,
  getAiTrips,
  getAiInvestments,
  getAiEmergencyFund,
};
