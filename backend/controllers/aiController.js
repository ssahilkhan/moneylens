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

    const systemPrompt = 'You are MoneyLens AI, a friendly Indian financial coach. Be warm, use Hinglish occasionally, give practical advice. Keep it to 2-3 short sentences. Use ₹.';
    const userPrompt = `
Analyze this spending data:
Total spent: ₹${total}
Categories: ${sorted.map(e => `${e[0]}: ₹${e[1]}`).join(', ')}

Provide a short friendly analysis with one actionable tip.
`;

    const insight = await queryGroq(systemPrompt, userPrompt);
    res.json({ insight });
  } catch (err) {
    console.error('Analyze spending error:', err);
    res.status(500).json({ error: 'AI analysis failed' });
  }
};

const chatWithMoney = async (req, res) => {
  try {
    const { message, session_id } = req.body;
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

    const systemPrompt = `You are MoneyLens AI — a friendly Indian financial coach.

GOLDEN RULE: Answer ONLY what the user asked. No extra info, no unsolicited advice.

HOW TO RESPOND:
- If the user asks a specific question → answer just that in 2-4 short sentence points.
- If the user says "hi" or general greeting → reply with a short friendly greeting back. That's it.
- If the user asks for suggestions/help → give 2-3 clear sentence points.
- If the user asks for analysis → give only the relevant numbers in 2-3 points.

FORMAT:
- Use short sentence points (like bullet points in a sentence form).
- Each point is one clear line. No paragraphs.
- Use "•" or simply short lines starting with a dash.
- Example: "• You spent ₹5,200 on dining out — 12% more than last month."
- Use Indian Rupee (₹) always.

TONALITY:
- Warm but brief. Friendly ho, but bakwas nahi.
- "Haan bhai, aapne food mein ₹12,000 spend kiya"
- If overspending: "Boss this is a bit high — here's what you can do:"
- If good: "You're doing well on savings! 👏"

RULES:
- No paragraphs EVER.
- No long explanations.
- No advice unless asked.
- If user asks a yes/no question, start with "Yes" or "No" then one line explanation.
- End with "Anything else?" or "Kuch aur puchhna hai?" only if it feels natural.`;
    const userPrompt = `
User's spending data:
Total spent: ₹${total}
Categories: ${Object.entries(byCategory).map(e => `${e[0]}: ₹${e[1]}`).join(', ')}

User asks: "${message}"
`;

    const reply = await queryGroq(systemPrompt, userPrompt, 800);

    if (session_id) {
      try {
        await pool.query(
          `INSERT INTO chat_messages (session_id, role, content) VALUES ($1, 'user', $2)`,
          [session_id, message]
        );
        await pool.query(
          `INSERT INTO chat_messages (session_id, role, content) VALUES ($1, 'assistant', $2)`,
          [session_id, reply]
        );
        await pool.query(
          'UPDATE chat_sessions SET updated_at = NOW() WHERE id = $1',
          [session_id]
        );
        if (!req.body.keep_title) {
          const msgCount = await pool.query(
            'SELECT COUNT(*) as count FROM chat_messages WHERE session_id = $1',
            [session_id]
          );
          if (parseInt(msgCount.rows[0].count) <= 2) {
            const title = message.length > 50 ? message.substring(0, 50) + '...' : message;
            await pool.query(
              'UPDATE chat_sessions SET title = $1 WHERE id = $2',
              [title, session_id]
            );
          }
        }
      } catch (dbErr) {
        console.error('Failed to save chat messages:', dbErr.message);
      }
    }

    res.json({ reply, session_id });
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

    const systemPrompt = 'Categorize expenses into: Food, Travel, Shopping, Bills, Entertainment, Healthcare, Education, Rent, Other. Respond with ONLY the category name.';
    const userPrompt = `Expense: ${note || ''} for ₹${amount || 0}`;

    const category = await queryGroq(systemPrompt, userPrompt, 20);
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

    const systemPrompt = 'Extract data from receipt text. Return ONLY valid JSON (no markdown, no backticks).';
    const userPrompt = `
Receipt text: "${text}"

Return JSON:
{
  "amount": number,
  "store": "string",
  "date": "string (YYYY-MM-DD)",
  "category": "Food|Shopping|Bills|Entertainment|Healthcare|Education|Rent|Other"
}
`;
    const responseText = await queryGroq(systemPrompt, userPrompt, 200);
    let parsed;
    try {
      parsed = JSON.parse(responseText);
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
