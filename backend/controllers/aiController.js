const { GoogleGenerativeAI } = require('@google/generative-ai');
const { pool } = require('../config/database');

const genAI = new GoogleGenerativeAI(process.env.GEMINI_API_KEY);

const analyzeSpending = async (req, res) => {
  try {
    const result = await pool.query(
      'SELECT * FROM expenses WHERE user_id = $1 ORDER BY date DESC',
      [req.userId]
    );
    const expenses = result.rows;
    if (expenses.length === 0) {
      return res.json({ insight: 'No expenses to analyze yet. Start tracking your spending!' });
    }

    const total = expenses.reduce((s, e) => s + parseFloat(e.amount), 0);
    const byCategory = {};
    expenses.forEach(e => {
      byCategory[e.category] = (byCategory[e.category] || 0) + parseFloat(e.amount);
    });
    const sorted = Object.entries(byCategory).sort((a, b) => b[1] - a[1]);

    const model = genAI.getGenerativeModel({ model: 'gemini-1.5-flash' });
    const prompt = `
You are a financial coach AI. Analyze this spending data and provide:
1. A brief summary (1 sentence)
2. Top spending category and percentage
3. One actionable insight to save money

Total spent: ₹${total}
Categories: ${sorted.map(e => `${e[0]}: ₹${e[1]}`).join(', ')}

Be concise and conversational like a coach, not a spreadsheet.
Return as a single paragraph.
`;

    const response = await model.generateContent(prompt);
    const insight = response.response.text().trim();

    res.json({ insight });
  } catch (err) {
    console.error('Analyze spending error:', err);
    res.status(500).json({ error: 'AI analysis failed' });
  }
};

const chatWithMoney = async (req, res) => {
  try {
    const { message } = req.body;
    if (!message) {
      return res.status(400).json({ error: 'Message required' });
    }

    const result = await pool.query(
      'SELECT * FROM expenses WHERE user_id = $1 ORDER BY date DESC LIMIT 100',
      [req.userId]
    );
    const expenses = result.rows;

    const total = expenses.reduce((s, e) => s + parseFloat(e.amount), 0);
    const byCategory = {};
    expenses.forEach(e => {
      byCategory[e.category] = (byCategory[e.category] || 0) + parseFloat(e.amount);
    });

    const model = genAI.getGenerativeModel({ model: 'gemini-1.5-flash' });
    const prompt = `
You are MoneyLens AI, a friendly Indian financial coach. The user's spending data:
Total spent: ₹${total}
Categories: ${Object.entries(byCategory).map(e => `${e[0]}: ₹${e[1]}`).join(', ')}

User asks: "${message}"

Respond conversationally, helpfully, and concisely. Give actionable advice specific to their data.
Use Indian rupees and context. Be encouraging and practical.
`;

    const response = await model.generateContent(prompt);
    const reply = response.response.text().trim();

    res.json({ reply });
  } catch (err) {
    console.error('Chat error:', err);
    res.status(500).json({ error: 'AI chat failed' });
  }
};

const categorizeExpense = async (req, res) => {
  try {
    const { note, amount } = req.body;
    if (!note && !amount) {
      return res.status(400).json({ error: 'Note or amount required' });
    }

    const model = genAI.getGenerativeModel({ model: 'gemini-1.5-flash' });
    const prompt = `
Categorize this expense into one of: Food, Travel, Shopping, Bills, Entertainment, Healthcare, Education, Rent, Other
Expense: ${note || ''} for ₹${amount || 0}
Respond with ONLY the category name.
`;

    const response = await model.generateContent(prompt);
    const category = response.response.text().trim();

    res.json({ category });
  } catch (err) {
    console.error('Categorize error:', err);
    res.json({ category: 'Other' });
  }
};

const analyzeReceipt = async (req, res) => {
  try {
    const { text } = req.body;
    if (!text) {
      return res.status(400).json({ error: 'Receipt text required' });
    }

    const model = genAI.getGenerativeModel({ model: 'gemini-1.5-flash' });
    const prompt = `
Extract from this receipt text and return ONLY valid JSON (no markdown, no backticks):
{
  "amount": number,
  "store": "string",
  "date": "string (YYYY-MM-DD)",
  "category": "Food|Shopping|Bills|Entertainment|Healthcare|Education|Rent|Other"
}

Receipt text: "${text}"
`;

    const response = await model.generateContent(prompt);
    let parsed;
    try {
      parsed = JSON.parse(response.response.text().trim());
    } catch {
      parsed = { amount: 0, store: '', date: '', category: 'Other' };
    }

    res.json(parsed);
  } catch (err) {
    console.error('Receipt analysis error:', err);
    res.status(500).json({ error: 'Receipt analysis failed' });
  }
};

module.exports = { analyzeSpending, chatWithMoney, categorizeExpense, analyzeReceipt };
