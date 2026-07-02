const fs = require('fs');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const admin = require('firebase-admin');
const { pool } = require('../config/database');
const { autoSyncIncome } = require('./incomeController');

if (!admin.apps.length) {
  const serviceAccountEnv = process.env.FIREBASE_SERVICE_ACCOUNT;
  if (serviceAccountEnv) {
    let serviceAccount;
    try {
      serviceAccount = JSON.parse(serviceAccountEnv);
    } catch {
      serviceAccount = JSON.parse(fs.readFileSync(serviceAccountEnv, 'utf8'));
    }
    admin.initializeApp({
      credential: admin.credential.cert(serviceAccount),
    });
  } else {
    admin.initializeApp({
      credential: admin.credential.applicationDefault(),
    });
  }
}

const USER_FIELDS = `
  id, user_id, name, email, display_name, phone, bio, profile_picture,
  monthly_income, has_onboarded, theme, profile_visibility,
  analytics_sharing, notifications_enabled, income_type, income_details,
  created_at
`;

function validateUserId(uid) {
  if (!uid || uid.length < 4 || uid.length > 20) return 'User ID must be 4–20 characters';
  if (!/^[a-z0-9_]+$/.test(uid)) return 'User ID can only contain lowercase letters, numbers, and underscores';
  return null;
}

function sanitizeUserId(input) {
  return input.replace(/^@/, '').toLowerCase().trim();
}

function isEmail(input) {
  const atIdx = input.indexOf('@');
  return atIdx > 0 && input.indexOf('.', atIdx) > atIdx + 1;
}

const register = async (req, res) => {
  try {
    const { name, email, password, user_id } = req.body;
    if (!name || !email || !password || !user_id) {
      return res.status(400).json({ error: 'Name, email, password, and user_id required' });
    }

    const uid = sanitizeUserId(user_id);
    const uidErr = validateUserId(uid);
    if (uidErr) return res.status(400).json({ error: uidErr });

    const existingEmail = await pool.query('SELECT id FROM users WHERE email = $1', [email]);
    if (existingEmail.rows.length > 0) {
      return res.status(409).json({ error: 'Email already registered' });
    }

    const existingUid = await pool.query('SELECT id FROM users WHERE user_id = $1', [uid]);
    if (existingUid.rows.length > 0) {
      return res.status(409).json({ error: 'User ID already taken' });
    }

    const hashedPassword = await bcrypt.hash(password, 10);
    const result = await pool.query(
      `INSERT INTO users (user_id, name, email, password) VALUES ($1, $2, $3, $4)
       RETURNING ${USER_FIELDS}`,
      [uid, name, email, hashedPassword]
    );
    const user = result.rows[0];
    const token = jwt.sign({ userId: user.id }, process.env.JWT_SECRET, { expiresIn: '30d' });

    res.status(201).json({ token, user });
  } catch (err) {
    console.error('Register error:', err);
    res.status(500).json({ error: 'Registration failed' });
  }
};

const login = async (req, res) => {
  try {
    const { email, password } = req.body;
    if (!email || !password) {
      return res.status(400).json({ error: 'Email/User ID and password required' });
    }

    const input = email.trim();
    let user;

    if (isEmail(input)) {
      const result = await pool.query(`SELECT * FROM users WHERE email = $1`, [input.toLowerCase()]);
      user = result.rows[0];
    } else {
      const uid = sanitizeUserId(input);
      const result = await pool.query(`SELECT * FROM users WHERE user_id = $1`, [uid]);
      user = result.rows[0];
    }

    if (!user) {
      return res.status(401).json({ error: 'Invalid credentials' });
    }

    const validPassword = await bcrypt.compare(password, user.password);
    if (!validPassword) {
      return res.status(401).json({ error: 'Invalid credentials' });
    }

    const token = jwt.sign({ userId: user.id }, process.env.JWT_SECRET, { expiresIn: '30d' });
    res.json({ token, user: { id: user.id, user_id: user.user_id, name: user.name, email: user.email, monthly_income: user.monthly_income, has_onboarded: user.has_onboarded, display_name: user.display_name, phone: user.phone, bio: user.bio, profile_picture: user.profile_picture, income_type: user.income_type, income_details: user.income_details } });
  } catch (err) {
    console.error('Login error:', err);
    res.status(500).json({ error: 'Login failed' });
  }
};

const googleLogin = async (req, res) => {
  try {
    const { idToken } = req.body;
    if (!idToken) return res.status(400).json({ error: 'ID token required' });

    const decoded = await admin.auth().verifyIdToken(idToken);
    const { email, name, picture } = decoded;
    if (!email) return res.status(400).json({ error: 'Google account must have an email' });

    const displayName = name || email.split('@')[0];
    let user;

    const existing = await pool.query(`SELECT * FROM users WHERE email = $1`, [email]);
    if (existing.rows.length > 0) {
      user = existing.rows[0];
    } else {
      // Generate a unique user_id from the display name
      let base = displayName.toLowerCase().replace(/[^a-z0-9_]/g, '').substring(0, 20);
      if (base.length < 4) base = `user${base.padStart(4, '0')}`;
      let uid = base;
      let attempts = 0;
      while (attempts < 100) {
        const dup = await pool.query('SELECT id FROM users WHERE user_id = $1', [uid]);
        if (dup.rows.length === 0) break;
        uid = `${base}${Math.floor(Math.random() * 1000)}`.substring(0, 20);
        attempts++;
      }

      const insert = await pool.query(
        `INSERT INTO users (user_id, name, email, password) VALUES ($1, $2, $3, $4)
         RETURNING ${USER_FIELDS}`,
        [uid, displayName, email, 'google_oauth']
      );
      user = insert.rows[0];
    }

    const token = jwt.sign({ userId: user.id }, process.env.JWT_SECRET, { expiresIn: '30d' });
    res.json({ token, user: { id: user.id, user_id: user.user_id, name: user.name, email: user.email, monthly_income: user.monthly_income, has_onboarded: user.has_onboarded, display_name: user.display_name, phone: user.phone, bio: user.bio, profile_picture: user.profile_picture, income_type: user.income_type, income_details: user.income_details } });
  } catch (err) {
    console.error('Google login error:', err);
    res.status(500).json({ error: 'Google authentication failed' });
  }
};

const checkUserId = async (req, res) => {
  try {
    const { user_id } = req.query;
    if (!user_id) return res.status(400).json({ error: 'user_id query parameter required' });

    const uid = sanitizeUserId(user_id);
    const uidErr = validateUserId(uid);
    if (uidErr) return res.json({ available: false, error: uidErr });

    const result = await pool.query('SELECT id FROM users WHERE user_id = $1', [uid]);
    res.json({ available: result.rows.length === 0 });
  } catch (err) {
    console.error('Check user_id error:', err);
    res.status(500).json({ error: 'Check failed' });
  }
};

const searchUsers = async (req, res) => {
  try {
    const { q } = req.query;
    if (!q || q.length < 2) return res.json({ users: [] });

    const pattern = `%${q.toLowerCase()}%`;
    const result = await pool.query(
      `SELECT id, user_id, name, email, profile_picture
       FROM users
       WHERE LOWER(user_id) LIKE $1 OR LOWER(email) LIKE $1 OR LOWER(name) LIKE $1
       LIMIT 20`,
      [pattern]
    );
    res.json({ users: result.rows });
  } catch (err) {
    console.error('Search users error:', err);
    res.status(500).json({ error: 'Search failed' });
  }
};

const getProfile = async (req, res) => {
  try {
    const result = await pool.query(
      `SELECT ${USER_FIELDS} FROM users WHERE id = $1`,
      [req.userId]
    );
    if (result.rows.length === 0) {
      return res.status(404).json({ error: 'User not found' });
    }
    const user = result.rows[0];
    const goalsResult = await pool.query('SELECT COUNT(*) as total, COALESCE(SUM(current_amount),0) as saved FROM goals WHERE user_id = $1', [req.userId]);
    const completedResult = await pool.query("SELECT COUNT(*) as completed FROM goals WHERE user_id = $1 AND current_amount >= target_amount", [req.userId]);
    user.total_goals = parseInt(goalsResult.rows[0].total);
    user.total_saved = parseFloat(goalsResult.rows[0].saved);
    user.goals_completed = parseInt(completedResult.rows[0].completed);

    // Trip stats
    const tripsCreated = await pool.query('SELECT COUNT(*) FROM trips WHERE user_id = $1', [req.userId]);
    const tripsJoined = await pool.query('SELECT COUNT(DISTINCT trip_id) FROM trip_members WHERE user_uuid = $1', [req.userId]);
    const sharedExpenses = await pool.query(
      'SELECT COALESCE(SUM(te.amount),0) FROM trip_expenses te JOIN trip_members tm ON te.paid_by_member_id = tm.id WHERE tm.user_uuid = $1',
      [req.userId]
    );
    user.trips_created = parseInt(tripsCreated.rows[0].count);
    user.trips_joined = parseInt(tripsJoined.rows[0].count);
    user.total_shared_expenses = parseFloat(sharedExpenses.rows[0].coalesce);

    res.json({ user });
  } catch (err) {
    console.error('Profile error:', err);
    res.status(500).json({ error: 'Failed to fetch profile' });
  }
};

const updateProfile = async (req, res) => {
  try {
    const { name, display_name, phone, bio, profile_picture, monthly_income, has_onboarded, theme, profile_visibility, analytics_sharing, notifications_enabled, income_type, income_details } = req.body;
    const updates = [];
    const values = [];
    let paramIndex = 1;

    if (name !== undefined) { updates.push(`name = $${paramIndex++}`); values.push(name); }
    if (display_name !== undefined) { updates.push(`display_name = $${paramIndex++}`); values.push(display_name); }
    if (phone !== undefined) { updates.push(`phone = $${paramIndex++}`); values.push(phone); }
    if (bio !== undefined) { updates.push(`bio = $${paramIndex++}`); values.push(bio); }
    if (profile_picture !== undefined) { updates.push(`profile_picture = $${paramIndex++}`); values.push(profile_picture); }
    if (monthly_income !== undefined) { updates.push(`monthly_income = $${paramIndex++}`); values.push(monthly_income); }
    if (has_onboarded !== undefined) { updates.push(`has_onboarded = $${paramIndex++}`); values.push(has_onboarded); }
    if (theme !== undefined) { updates.push(`theme = $${paramIndex++}`); values.push(theme); }
    if (profile_visibility !== undefined) { updates.push(`profile_visibility = $${paramIndex++}`); values.push(profile_visibility); }
    if (analytics_sharing !== undefined) { updates.push(`analytics_sharing = $${paramIndex++}`); values.push(analytics_sharing); }
    if (notifications_enabled !== undefined) { updates.push(`notifications_enabled = $${paramIndex++}`); values.push(notifications_enabled); }
    if (income_type !== undefined) { updates.push(`income_type = $${paramIndex++}`); values.push(income_type); }
    if (income_details !== undefined) { updates.push(`income_details = $${paramIndex++}`); values.push(JSON.stringify(income_details)); }

    if (updates.length === 0) return res.status(400).json({ error: 'Nothing to update' });

    values.push(req.userId);
    const result = await pool.query(
      `UPDATE users SET ${updates.join(', ')} WHERE id = $${paramIndex} RETURNING ${USER_FIELDS}`,
      values
    );
    const user = result.rows[0];
    const goalsResult = await pool.query('SELECT COUNT(*) as total, COALESCE(SUM(current_amount),0) as saved FROM goals WHERE user_id = $1', [req.userId]);
    const completedResult = await pool.query("SELECT COUNT(*) as completed FROM goals WHERE user_id = $1 AND current_amount >= target_amount", [req.userId]);
    user.total_goals = parseInt(goalsResult.rows[0].total);
    user.total_saved = parseFloat(goalsResult.rows[0].saved);
    user.goals_completed = parseInt(completedResult.rows[0].completed);

    if (income_type !== undefined || income_details !== undefined) {
      autoSyncIncome(req.userId).catch(err => console.error('Auto-sync after profile update:', err.message));
    }

    res.json({ user });
  } catch (err) {
    console.error('Update profile error:', err);
    res.status(500).json({ error: 'Failed to update profile' });
  }
};

const deleteAccount = async (req, res) => {
  const client = await pool.connect();
  try {
    const { password } = req.body;
    const userResult = await client.query('SELECT password FROM users WHERE id = $1', [req.userId]);
    if (userResult.rows.length === 0) { client.release(); return res.status(404).json({ error: 'User not found' }); }

    const user = userResult.rows[0];
    if (user.password !== 'google_oauth') {
      if (!password) { client.release(); return res.status(400).json({ error: 'Password required to delete account' }); }
      const valid = await bcrypt.compare(password, user.password);
      if (!valid) { client.release(); return res.status(401).json({ error: 'Invalid password' }); }
    }

    await client.query('BEGIN');

    // Transfer trip ownership for trips where user is the creator and other members exist
    await client.query(
      `UPDATE trips SET user_id = (
        SELECT user_uuid FROM trip_members WHERE trip_id = trips.id AND user_uuid != $1 LIMIT 1
      ) WHERE user_id = $1 AND EXISTS (
        SELECT 1 FROM trip_members WHERE trip_id = trips.id AND user_uuid != $1
      )`,
      [req.userId]
    );

    // Trip invitations
    await client.query('DELETE FROM trip_invitations WHERE sender_id = $1 OR receiver_id = $1', [req.userId]);

    // Owned trips
    await client.query('DELETE FROM trip_shares WHERE trip_id IN (SELECT id FROM trips WHERE user_id = $1)', [req.userId]);
    await client.query('DELETE FROM trip_expenses WHERE trip_id IN (SELECT id FROM trips WHERE user_id = $1)', [req.userId]);
    await client.query('DELETE FROM trip_members WHERE trip_id IN (SELECT id FROM trips WHERE user_id = $1)', [req.userId]);
    await client.query('DELETE FROM trips WHERE user_id = $1', [req.userId]);

    // Goals
    await client.query('DELETE FROM goal_contributions WHERE goal_id IN (SELECT id FROM goals WHERE user_id = $1)', [req.userId]);
    await client.query('DELETE FROM goals WHERE user_id = $1', [req.userId]);

    // Notifications
    await client.query('DELETE FROM notifications WHERE user_id = $1', [req.userId]);

    // Budgets
    await client.query('DELETE FROM budget_categories WHERE budget_id IN (SELECT id FROM budgets WHERE user_id = $1)', [req.userId]);
    await client.query('DELETE FROM budgets WHERE user_id = $1', [req.userId]);

    // Emergency funds
    await client.query('DELETE FROM emergency_funds WHERE user_id = $1', [req.userId]);

    // Income
    await client.query('DELETE FROM income_transactions WHERE user_id = $1', [req.userId]);
    await client.query('DELETE FROM income_sources WHERE user_id = $1', [req.userId]);
    await client.query('DELETE FROM salary_history WHERE user_id = $1', [req.userId]);
    await client.query('DELETE FROM income_profiles WHERE user_id = $1', [req.userId]);

    // Investments
    await client.query('DELETE FROM investments WHERE user_id = $1', [req.userId]);

    // Expenses
    await client.query('DELETE FROM expenses WHERE user_id = $1', [req.userId]);

    // AI insights
    await client.query('DELETE FROM ai_insights WHERE user_id = $1', [req.userId]);

    // Chat
    await client.query('DELETE FROM chat_messages WHERE session_id IN (SELECT id FROM chat_sessions WHERE user_id = $1)', [req.userId]);
    await client.query('DELETE FROM chat_sessions WHERE user_id = $1', [req.userId]);

    // Family
    await client.query('DELETE FROM family_members WHERE user_id = $1', [req.userId]);

    // User
    await client.query('DELETE FROM users WHERE id = $1', [req.userId]);

    await client.query('COMMIT');
    client.release();
    res.json({ message: 'Account deleted permanently' });
  } catch (err) {
    await client.query('ROLLBACK').catch(() => {});
    client.release();
    console.error('Delete account error:', err);
    res.status(500).json({ error: 'Failed to delete account' });
  }
};

module.exports = { register, login, googleLogin, checkUserId, searchUsers, getProfile, updateProfile, deleteAccount };
