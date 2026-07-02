const PDFDocument = require('pdfkit');
const { pool } = require('../config/database');

const PAGE_SIZE = { width: 595.28, height: 841.89 };
const MARGIN = 50;
const COLORS = { primary: '#1a73e8', secondary: '#5f6368', accent: '#34a853', danger: '#ea4335', warning: '#fbbc04', dark: '#202124', light: '#f8f9fa', white: '#ffffff' };

function createDoc() {
  const doc = new PDFDocument({ size: 'A4', margin: MARGIN });
  return doc;
}

function header(doc, title, subtitle) {
  doc.fontSize(22).font('Helvetica-Bold').fillColor(COLORS.primary).text(title, { align: 'center' });
  if (subtitle) doc.fontSize(11).font('Helvetica').fillColor(COLORS.secondary).text(subtitle, { align: 'center' });
  doc.moveDown(0.5);
  doc.moveTo(MARGIN, doc.y).lineTo(PAGE_SIZE.width - MARGIN, doc.y).strokeColor(COLORS.light).stroke();
  doc.moveDown(0.5);
}

function footer(doc) {
  const bottom = PAGE_SIZE.height - 30;
  doc.fontSize(8).font('Helvetica').fillColor(COLORS.secondary);
  doc.text(`MoneyLens - Generated on ${new Date().toLocaleDateString()}`, MARGIN, bottom, { align: 'center' });
}

function section(doc, title) {
  doc.moveDown(0.3);
  doc.fontSize(14).font('Helvetica-Bold').fillColor(COLORS.dark).text(title);
  doc.moveDown(0.2);
}

function row(doc, label, value, color) {
  doc.fontSize(10).font('Helvetica');
  doc.fillColor(COLORS.secondary).text(label, MARGIN, doc.y, { continued: true, width: 200 });
  doc.fillColor(color || COLORS.dark).font('Helvetica-Bold').text(value, { align: 'right' });
  doc.moveDown(0.1);
}

function table(doc, headers, rows, colWidths) {
  const tableTop = doc.y;
  const colCount = headers.length;
  const totalWidth = PAGE_SIZE.width - 2 * MARGIN;
  const widths = colWidths || headers.map(() => totalWidth / colCount);

  doc.fontSize(9).font('Helvetica-Bold').fillColor(COLORS.white);
  let x = MARGIN;
  headers.forEach((h, i) => {
    doc.rect(x, tableTop, widths[i], 18).fill(COLORS.primary);
    doc.fillColor(COLORS.white).text(h, x + 4, tableTop + 4, { width: widths[i] - 8, align: i === colCount - 1 ? 'right' : 'left' });
    x += widths[i];
  });

  let y = tableTop + 18;
  rows.forEach((rowData, ri) => {
    const bg = ri % 2 === 0 ? COLORS.white : COLORS.light;
    x = MARGIN;
    const rowHeight = 18;
    doc.rect(x, y, totalWidth, rowHeight).fill(bg);
    rowData.forEach((cell, ci) => {
      doc.fillColor(COLORS.dark).font('Helvetica').fontSize(8);
      doc.text(cell?.toString() || '', x + 4, y + 4, { width: widths[ci] - 8, align: ci === colCount - 1 ? 'right' : 'left' });
      x += widths[ci];
    });
    y += rowHeight;
  });

  doc.y = y + 10;
}

// ─── Report Generators ──────────────────────────────────────────────────────

async function monthlyExpenseReport(userId, year, month) {
  const doc = createDoc();
  const expRes = await pool.query(
    `SELECT e.*, COALESCE(fm.name, e.beneficiary) as beneficiary_name
     FROM expenses e LEFT JOIN family_members fm ON fm.id::text = e.beneficiary
     WHERE e.user_id = $1 AND EXTRACT(YEAR FROM e.date) = $2 AND EXTRACT(MONTH FROM e.date) = $3
     ORDER BY e.date DESC`,
    [userId, year, month]
  );
  const expenses = expRes.rows;

  const total = expenses.reduce((s, e) => s + parseFloat(e.amount || 0), 0);
  const byCategory = {};
  expenses.forEach(e => {
    const cat = e.category || 'Other';
    byCategory[cat] = (byCategory[cat] || 0) + parseFloat(e.amount || 0);
  });

  const monthName = new Date(year, month - 1).toLocaleString('default', { month: 'long' });
  header(doc, 'Monthly Expense Report', `${monthName} ${year}`);

  section(doc, 'Summary');
  row(doc, 'Total Expenses:', `₹${total.toFixed(2)}`, COLORS.primary);
  row(doc, 'Number of Transactions:', expenses.length.toString(), COLORS.dark);
  row(doc, 'Average per Transaction:', expenses.length > 0 ? `₹${(total / expenses.length).toFixed(2)}` : '₹0.00', COLORS.accent);
  doc.moveDown(0.5);

  if (Object.keys(byCategory).length > 0) {
    section(doc, 'Spending by Category');
    Object.entries(byCategory)
      .sort((a, b) => b[1] - a[1])
      .forEach(([cat, amt]) => {
        const pct = total > 0 ? ((amt / total) * 100).toFixed(1) : '0';
        row(doc, `  ${cat}`, `₹${amt.toFixed(2)} (${pct}%)`, COLORS.dark);
      });
  }

  if (expenses.length > 0) {
    doc.moveDown(0.3);
    section(doc, 'All Transactions');
    table(doc,
      ['Date', 'Category', 'Note', 'Amount'],
      expenses.map(e => [
        e.date ? new Date(e.date).toLocaleDateString() : '',
        e.category || '',
        (e.note || '').substring(0, 30),
        `₹${parseFloat(e.amount || 0).toFixed(2)}`
      ]),
      [90, 100, 200, 105]
    );
  }

  footer(doc);
  doc.end();
  return doc;
}

async function incomeStatement(userId, year, month) {
  const doc = createDoc();

  const incRes = await pool.query(
    `SELECT * FROM income_transactions
     WHERE user_id = $1 AND EXTRACT(YEAR FROM date) = $2 AND EXTRACT(MONTH FROM date) = $3
     ORDER BY date DESC`,
    [userId, year, month]
  );
  const expRes = await pool.query(
    `SELECT * FROM expenses
     WHERE user_id = $1 AND EXTRACT(YEAR FROM date) = $2 AND EXTRACT(MONTH FROM date) = $3
     ORDER BY date DESC`,
    [userId, year, month]
  );

  const incomes = incRes.rows;
  const expenses = expRes.rows;
  const totalIncome = incomes.reduce((s, e) => s + parseFloat(e.amount || 0), 0);
  const totalExpense = expenses.reduce((s, e) => s + parseFloat(e.amount || 0), 0);
  const net = totalIncome - totalExpense;

  const monthName = new Date(year, month - 1).toLocaleString('default', { month: 'long' });
  header(doc, 'Income Statement', `${monthName} ${year}`);

  section(doc, 'Income');
  row(doc, 'Total Income:', `₹${totalIncome.toFixed(2)}`, COLORS.accent);
  row(doc, 'Number of Transactions:', incomes.length.toString(), COLORS.dark);
  doc.moveDown(0.3);

  section(doc, 'Expenses');
  row(doc, 'Total Expenses:', `₹${totalExpense.toFixed(2)}`, COLORS.danger);
  row(doc, 'Number of Transactions:', expenses.length.toString(), COLORS.dark);
  doc.moveDown(0.5);

  const lineY = doc.y;
  doc.moveTo(MARGIN, lineY).lineTo(PAGE_SIZE.width - MARGIN, lineY).strokeColor(COLORS.dark).stroke();
  doc.moveDown(0.5);

  section(doc, 'Net Summary');
  row(doc, 'Net Income:', `₹${net.toFixed(2)}`, net >= 0 ? COLORS.accent : COLORS.danger);
  const savingsRate = totalIncome > 0 ? ((net / totalIncome) * 100).toFixed(1) : '0';
  row(doc, 'Savings Rate:', `${savingsRate}%`, COLORS.primary);

  if (incomes.length > 0) {
    doc.moveDown(0.3);
    section(doc, 'Income Transactions');
    table(doc,
      ['Date', 'Source', 'Type', 'Amount'],
      incomes.map(i => [
        i.date ? new Date(i.date).toLocaleDateString() : '',
        i.source_name || '',
        i.type || '',
        `₹${parseFloat(i.amount || 0).toFixed(2)}`
      ]),
      [90, 150, 100, 105]
    );
  }

  footer(doc);
  doc.end();
  return doc;
}

async function investmentPortfolioSummary(userId) {
  const doc = createDoc();
  const res = await pool.query(
    'SELECT * FROM investments WHERE user_id = $1 ORDER BY type, name',
    [userId]
  );
  const investments = res.rows;

  const totalInvested = investments.reduce((s, i) => s + parseFloat(i.amount || 0), 0);
  const totalReturns = investments.reduce((s, i) => s + parseFloat(i.returns || 0), 0);
  const currentValue = totalInvested + totalReturns;
  const roi = totalInvested > 0 ? ((totalReturns / totalInvested) * 100).toFixed(1) : '0';

  const byType = {};
  investments.forEach(i => {
    const t = i.type || 'Other';
    if (!byType[t]) byType[t] = { invested: 0, returns: 0 };
    byType[t].invested += parseFloat(i.amount || 0);
    byType[t].returns += parseFloat(i.returns || 0);
  });

  header(doc, 'Investment Portfolio Summary', `As of ${new Date().toLocaleDateString()}`);

  section(doc, 'Overview');
  row(doc, 'Total Invested:', `₹${totalInvested.toFixed(2)}`, COLORS.primary);
  row(doc, 'Total Returns:', `₹${totalReturns.toFixed(2)}`, totalReturns >= 0 ? COLORS.accent : COLORS.danger);
  row(doc, 'Current Value:', `₹${currentValue.toFixed(2)}`, COLORS.dark);
  row(doc, 'ROI:', `${roi}%`, COLORS.accent);

  if (Object.keys(byType).length > 0) {
    doc.moveDown(0.3);
    section(doc, 'Breakdown by Type');
    Object.entries(byType).forEach(([type, data]) => {
      row(doc, `  ${type}`, `₹${data.invested.toFixed(2)} (Returns: ₹${data.returns.toFixed(2)})`, COLORS.dark);
    });
  }

  if (investments.length > 0) {
    doc.moveDown(0.3);
    section(doc, 'Investments');
    table(doc,
      ['Name', 'Type', 'Invested', 'Returns', 'Total'],
      investments.map(i => [
        i.name || '',
        i.type || '',
        `₹${parseFloat(i.amount || 0).toFixed(2)}`,
        `₹${parseFloat(i.returns || 0).toFixed(2)}`,
        `₹${(parseFloat(i.amount || 0) + parseFloat(i.returns || 0)).toFixed(2)}`
      ]),
      [130, 80, 95, 95, 95]
    );
  }

  footer(doc);
  doc.end();
  return doc;
}

async function goalProgressReport(userId, goalId) {
  const doc = createDoc();
  const res = await pool.query(
    'SELECT * FROM goals WHERE id = $1 AND user_id = $2',
    [goalId, userId]
  );
  if (res.rows.length === 0) {
    doc.fontSize(16).fillColor(COLORS.danger).text('Goal not found');
    doc.end();
    return doc;
  }
  const goal = res.rows[0];

  const contribRes = await pool.query(
    'SELECT * FROM goal_contributions WHERE goal_id = $1 ORDER BY created_at DESC',
    [goalId]
  );
  const contributions = contribRes.rows;

  const target = parseFloat(goal.target_amount || 0);
  const current = parseFloat(goal.current_amount || 0);
  const progress = target > 0 ? Math.min((current / target) * 100, 100) : 0;
  const remaining = target - current;
  const daysLeft = goal.deadline ? Math.ceil((new Date(goal.deadline) - new Date()) / (1000 * 60 * 60 * 24)) : null;

  header(doc, 'Goal Progress Report', goal.title);

  section(doc, 'Goal Details');
  row(doc, 'Title:', goal.title || '', COLORS.primary);
  row(doc, 'Target:', `₹${target.toFixed(2)}`, COLORS.dark);
  row(doc, 'Saved:', `₹${current.toFixed(2)}`, COLORS.accent);
  row(doc, 'Progress:', `${progress.toFixed(1)}%`, progress >= 50 ? COLORS.accent : COLORS.warning);
  row(doc, 'Remaining:', `₹${remaining.toFixed(2)}`, COLORS.danger);
  if (daysLeft !== null) {
    row(doc, 'Days Left:', daysLeft > 0 ? `${daysLeft} days` : 'Deadline passed', daysLeft > 0 ? COLORS.primary : COLORS.danger);
  }

  if (contributions.length > 0) {
    doc.moveDown(0.3);
    section(doc, 'Contributions');
    table(doc,
      ['Date', 'Amount', 'Note'],
      contributions.map(c => [
        c.created_at ? new Date(c.created_at).toLocaleDateString() : '',
        `₹${parseFloat(c.amount || 0).toFixed(2)}`,
        c.note || ''
      ]),
      [150, 150, 200]
    );
  }

  footer(doc);
  doc.end();
  return doc;
}

async function tripExpenseSummary(userId, tripId) {
  const doc = createDoc();
  const tripRes = await pool.query('SELECT * FROM trips WHERE id = $1 AND user_id = $2', [tripId, userId]);
  if (tripRes.rows.length === 0) {
    doc.fontSize(16).fillColor(COLORS.danger).text('Trip not found');
    doc.end();
    return doc;
  }
  const trip = tripRes.rows[0];

  const memberRes = await pool.query('SELECT * FROM trip_members WHERE trip_id = $1', [tripId]);
  const members = memberRes.rows;

  const expRes = await pool.query('SELECT * FROM trip_expenses WHERE trip_id = $1 ORDER BY created_at DESC', [tripId]);
  const expenses = expRes.rows;

  const totalExpenses = expenses.reduce((s, e) => s + parseFloat(e.amount || 0), 0);
  const perHead = members.length > 0 ? totalExpenses / members.length : 0;

  header(doc, 'Trip Expense Summary', trip.name);

  section(doc, 'Trip Details');
  row(doc, 'Destination:', trip.destination || 'N/A', COLORS.primary);
  row(doc, 'Budget:', `₹${parseFloat(trip.budget || 0).toFixed(2)}`, COLORS.dark);
  row(doc, 'Total Spent:', `₹${totalExpenses.toFixed(2)}`, COLORS.danger);
  row(doc, 'Members:', members.length.toString(), COLORS.accent);
  row(doc, 'Per Head:', `₹${perHead.toFixed(2)}`, COLORS.primary);

  if (expenses.length > 0) {
    doc.moveDown(0.3);
    section(doc, 'Expenses');
    table(doc,
      ['Title', 'Paid By', 'Amount', 'Date'],
      expenses.map(e => [
        e.title || '',
        e.paid_by_name || 'Unknown',
        `₹${parseFloat(e.amount || 0).toFixed(2)}`,
        e.created_at ? new Date(e.created_at).toLocaleDateString() : ''
      ]),
      [130, 130, 100, 100]
    );
  }

  footer(doc);
  doc.end();
  return doc;
}

async function familySpendingReport(userId) {
  const doc = createDoc();
  const memberRes = await pool.query('SELECT * FROM family_members WHERE user_id = $1', [userId]);
  const members = memberRes.rows;

  const expRes = await pool.query(
    `SELECT e.*, COALESCE(fm.name, e.beneficiary) as beneficiary_name
     FROM expenses e LEFT JOIN family_members fm ON fm.id::text = e.beneficiary
     WHERE e.user_id = $1 ORDER BY e.date DESC LIMIT 100`,
    [userId]
  );
  const expenses = expRes.rows;

  const byMember = {};
  const byCategory = {};
  let total = 0;
  expenses.forEach(e => {
    const amt = parseFloat(e.amount || 0);
    const name = e.beneficiary_name || e.beneficiary || 'Self';
    const cat = e.category || 'Other';
    total += amt;
    byMember[name] = (byMember[name] || 0) + amt;
    byCategory[cat] = (byCategory[cat] || 0) + amt;
  });

  header(doc, 'Family Spending Report', `As of ${new Date().toLocaleDateString()}`);

  section(doc, 'Overview');
  row(doc, 'Total Family Spending:', `₹${total.toFixed(2)}`, COLORS.primary);
  row(doc, 'Family Members:', members.length.toString(), COLORS.dark);

  if (Object.keys(byMember).length > 0) {
    doc.moveDown(0.3);
    section(doc, 'Spending by Member');
    Object.entries(byMember)
      .sort((a, b) => b[1] - a[1])
      .forEach(([name, amt]) => {
        const pct = total > 0 ? ((amt / total) * 100).toFixed(1) : '0';
        row(doc, `  ${name}`, `₹${amt.toFixed(2)} (${pct}%)`, COLORS.dark);
      });
  }

  if (Object.keys(byCategory).length > 0) {
    doc.moveDown(0.3);
    section(doc, 'Top Categories');
    Object.entries(byCategory)
      .sort((a, b) => b[1] - a[1])
      .slice(0, 5)
      .forEach(([cat, amt]) => {
        const pct = total > 0 ? ((amt / total) * 100).toFixed(1) : '0';
        row(doc, `  ${cat}`, `₹${amt.toFixed(2)} (${pct}%)`, COLORS.dark);
      });
  }

  footer(doc);
  doc.end();
  return doc;
}

async function annualFinancialReport(userId, year) {
  const doc = createDoc();

  const monthlyData = [];
  for (let m = 1; m <= 12; m++) {
    const incRes = await pool.query(
      `SELECT COALESCE(SUM(amount), 0) as total FROM income_transactions
       WHERE user_id = $1 AND EXTRACT(YEAR FROM date) = $2 AND EXTRACT(MONTH FROM date) = $3`,
      [userId, year, m]
    );
    const expRes = await pool.query(
      `SELECT COALESCE(SUM(amount), 0) as total FROM expenses
       WHERE user_id = $1 AND EXTRACT(YEAR FROM date) = $2 AND EXTRACT(MONTH FROM date) = $3`,
      [userId, year, m]
    );
    monthlyData.push({
      month: new Date(year, m - 1).toLocaleString('default', { month: 'short' }),
      income: parseFloat(incRes.rows[0]?.total || 0),
      expense: parseFloat(expRes.rows[0]?.total || 0),
    });
  }

  const totalIncome = monthlyData.reduce((s, m) => s + m.income, 0);
  const totalExpense = monthlyData.reduce((s, m) => s + m.expense, 0);
  const net = totalIncome - totalExpense;

  header(doc, 'Annual Financial Report', `Year ${year}`);

  section(doc, 'Yearly Summary');
  row(doc, 'Total Income:', `₹${totalIncome.toFixed(2)}`, COLORS.accent);
  row(doc, 'Total Expenses:', `₹${totalExpense.toFixed(2)}`, COLORS.danger);
  row(doc, 'Net Savings:', `₹${net.toFixed(2)}`, net >= 0 ? COLORS.accent : COLORS.danger);
  const savingsRate = totalIncome > 0 ? ((net / totalIncome) * 100).toFixed(1) : '0';
  row(doc, 'Savings Rate:', `${savingsRate}%`, COLORS.primary);

  doc.moveDown(0.3);
  section(doc, 'Monthly Breakdown');
  table(doc,
    ['Month', 'Income', 'Expenses', 'Net'],
    monthlyData.map(m => [
      m.month,
      `₹${m.income.toFixed(2)}`,
      `₹${m.expense.toFixed(2)}`,
      `₹${(m.income - m.expense).toFixed(2)}`
    ]),
    [90, 135, 135, 135]
  );

  footer(doc);
  doc.end();
  return doc;
}

async function emergencyFundReport(userId) {
  const doc = createDoc();
  const res = await pool.query(
    'SELECT * FROM emergency_funds WHERE user_id = $1',
    [userId]
  );
  const fund = res.rows[0];

  header(doc, 'Emergency Fund Report', `As of ${new Date().toLocaleDateString()}`);

  if (!fund) {
    doc.fontSize(12).fillColor(COLORS.secondary).text('No emergency fund set up yet.', { align: 'center' });
    doc.end();
    return doc;
  }

  const target = parseFloat(fund.target_amount || 0);
  const current = parseFloat(fund.current_amount || 0);
  const monthly = parseFloat(fund.monthly_contribution || 0);
  const progress = target > 0 ? Math.min((current / target) * 100, 100) : 0;
  const remaining = target - current;
  const monthsToGoal = monthly > 0 ? Math.ceil(remaining / monthly) : null;

  section(doc, 'Fund Status');
  row(doc, 'Target Amount:', `₹${target.toFixed(2)}`, COLORS.primary);
  row(doc, 'Current Savings:', `₹${current.toFixed(2)}`, COLORS.accent);
  row(doc, 'Progress:', `${progress.toFixed(1)}%`, progress >= 50 ? COLORS.accent : COLORS.warning);
  row(doc, 'Monthly Contribution:', `₹${monthly.toFixed(2)}`, COLORS.dark);
  row(doc, 'Remaining:', `₹${remaining.toFixed(2)}`, COLORS.danger);
  if (monthsToGoal !== null) {
    row(doc, 'Months to Goal:', monthsToGoal.toString(), COLORS.primary);
  }

  footer(doc);
  doc.end();
  return doc;
}

module.exports = {
  monthlyExpenseReport,
  incomeStatement,
  investmentPortfolioSummary,
  goalProgressReport,
  tripExpenseSummary,
  familySpendingReport,
  annualFinancialReport,
  emergencyFundReport,
};
