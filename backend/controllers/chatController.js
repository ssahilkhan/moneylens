const { pool } = require('../config/database');

const getSessions = async (req, res) => {
  try {
    const result = await pool.query(
      'SELECT * FROM chat_sessions WHERE user_id = $1 ORDER BY updated_at DESC',
      [req.userId]
    );
    res.json({ sessions: result.rows });
  } catch (err) {
    console.error('Get chat sessions error:', err);
    res.status(500).json({ error: 'Failed to fetch chat sessions' });
  }
};

const createSession = async (req, res) => {
  try {
    const { title } = req.body;
    const result = await pool.query(
      `INSERT INTO chat_sessions (user_id, title) VALUES ($1, $2) RETURNING *`,
      [req.userId, title || 'New Chat']
    );
    res.status(201).json({ session: result.rows[0] });
  } catch (err) {
    console.error('Create chat session error:', err);
    res.status(500).json({ error: 'Failed to create chat session' });
  }
};

const updateSession = async (req, res) => {
  try {
    const { id } = req.params;
    const { title } = req.body;
    const result = await pool.query(
      'UPDATE chat_sessions SET title = $1, updated_at = NOW() WHERE id = $2 AND user_id = $3 RETURNING *',
      [title, id, req.userId]
    );
    if (result.rows.length === 0) {
      return res.status(404).json({ error: 'Session not found' });
    }
    res.json({ session: result.rows[0] });
  } catch (err) {
    console.error('Update chat session error:', err);
    res.status(500).json({ error: 'Failed to update chat session' });
  }
};

const deleteSession = async (req, res) => {
  try {
    const { id } = req.params;
    const result = await pool.query(
      'DELETE FROM chat_sessions WHERE id = $1 AND user_id = $2 RETURNING id',
      [id, req.userId]
    );
    if (result.rows.length === 0) {
      return res.status(404).json({ error: 'Session not found' });
    }
    res.json({ message: 'Chat session deleted' });
  } catch (err) {
    console.error('Delete chat session error:', err);
    res.status(500).json({ error: 'Failed to delete chat session' });
  }
};

const getMessages = async (req, res) => {
  try {
    const { sessionId } = req.params;
    const sessionRes = await pool.query(
      'SELECT id FROM chat_sessions WHERE id = $1 AND user_id = $2',
      [sessionId, req.userId]
    );
    if (sessionRes.rows.length === 0) {
      return res.status(404).json({ error: 'Session not found' });
    }
    const result = await pool.query(
      'SELECT * FROM chat_messages WHERE session_id = $1 ORDER BY created_at ASC',
      [sessionId]
    );
    res.json({ messages: result.rows });
  } catch (err) {
    console.error('Get messages error:', err);
    res.status(500).json({ error: 'Failed to fetch messages' });
  }
};

const addMessage = async (req, res) => {
  try {
    const { sessionId } = req.params;
    const { role, content } = req.body;
    if (!role || !content) {
      return res.status(400).json({ error: 'Role and content required' });
    }
    const sessionRes = await pool.query(
      'SELECT id FROM chat_sessions WHERE id = $1 AND user_id = $2',
      [sessionId, req.userId]
    );
    if (sessionRes.rows.length === 0) {
      return res.status(404).json({ error: 'Session not found' });
    }
    const result = await pool.query(
      `INSERT INTO chat_messages (session_id, role, content) VALUES ($1, $2, $3) RETURNING *`,
      [sessionId, role, content]
    );
    await pool.query(
      'UPDATE chat_sessions SET updated_at = NOW() WHERE id = $1',
      [sessionId]
    );
    res.status(201).json({ message: result.rows[0] });
  } catch (err) {
    console.error('Add message error:', err);
    res.status(500).json({ error: 'Failed to add message' });
  }
};

module.exports = { getSessions, createSession, updateSession, deleteSession, getMessages, addMessage };
