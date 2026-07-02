const { Pool, types } = require('pg');

// Return DATE (OID 1082) as YYYY-MM-DD string instead of Date object
types.setTypeParser(1082, val => val);

const pool = new Pool({
  connectionString: process.env.DATABASE_URL,
});

const initDb = async () => {
  const client = await pool.connect();
  try {
    // ─── Enable UUID extension ──────────────────────────────────────
    await client.query('CREATE EXTENSION IF NOT EXISTS "pgcrypto"');

    // ─── Create tables if not exist ────────────────────────────────
    // ─── Users ──────────────────────────────────────────────────────────
    await client.query(`CREATE TABLE IF NOT EXISTS users (
      id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
      firebase_uid VARCHAR(255) UNIQUE,
      user_id VARCHAR(20) UNIQUE NOT NULL,
      name VARCHAR(255) NOT NULL,
      email VARCHAR(255) UNIQUE NOT NULL,
      password VARCHAR(255) NOT NULL,
      display_name VARCHAR(255), phone VARCHAR(50), bio TEXT, profile_picture TEXT,
      monthly_income DECIMAL(12,2) DEFAULT 0, has_onboarded BOOLEAN DEFAULT FALSE,
      theme VARCHAR(20) DEFAULT 'dark', profile_visibility VARCHAR(20) DEFAULT 'private',
      analytics_sharing BOOLEAN DEFAULT true, notifications_enabled BOOLEAN DEFAULT true,
      income_type VARCHAR(50) DEFAULT 'monthly', income_details JSONB DEFAULT '{}',
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )`);
    await client.query(`CREATE UNIQUE INDEX IF NOT EXISTS idx_users_email ON users(email)`);
    await client.query(`CREATE UNIQUE INDEX IF NOT EXISTS idx_users_user_id ON users(user_id)`);
    await client.query(`CREATE INDEX IF NOT EXISTS idx_users_name ON users(name)`);

    await client.query(`CREATE TABLE IF NOT EXISTS expenses (
      id SERIAL PRIMARY KEY, user_id UUID REFERENCES users(id) ON DELETE CASCADE,
      amount DECIMAL(12,2) NOT NULL, category VARCHAR(50) NOT NULL,
      date DATE NOT NULL, note TEXT, beneficiary VARCHAR(100) DEFAULT 'Self',
      created_time TIME DEFAULT CURRENT_TIMESTAMP, created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )`);
    await client.query(`CREATE INDEX IF NOT EXISTS idx_expenses_user_id ON expenses(user_id)`);
    await client.query(`CREATE INDEX IF NOT EXISTS idx_expenses_date ON expenses(date)`);
    await client.query(`CREATE INDEX IF NOT EXISTS idx_expenses_beneficiary ON expenses(beneficiary)`);

    await client.query(`CREATE TABLE IF NOT EXISTS goals (
      id SERIAL PRIMARY KEY, user_id UUID REFERENCES users(id) ON DELETE CASCADE,
      title VARCHAR(255) NOT NULL, emoji VARCHAR(10),
      target_amount DECIMAL(12,2) NOT NULL, current_amount DECIMAL(12,2) DEFAULT 0,
      deadline DATE, deadline_time TIME, timezone VARCHAR(50) DEFAULT 'UTC',
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )`);
    await client.query(`CREATE INDEX IF NOT EXISTS idx_goals_user_id ON goals(user_id)`);

    await client.query(`CREATE TABLE IF NOT EXISTS goal_contributions (
      id SERIAL PRIMARY KEY, goal_id INTEGER REFERENCES goals(id) ON DELETE CASCADE,
      amount DECIMAL(12,2) NOT NULL, note TEXT, created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )`);
    await client.query(`CREATE INDEX IF NOT EXISTS idx_goal_contributions_goal_id ON goal_contributions(goal_id)`);

    await client.query(`CREATE TABLE IF NOT EXISTS investments (
      id SERIAL PRIMARY KEY, user_id UUID REFERENCES users(id) ON DELETE CASCADE,
      type VARCHAR(50) NOT NULL, name VARCHAR(255) NOT NULL,
      amount DECIMAL(12,2) NOT NULL, returns DECIMAL(12,2),
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )`);
    await client.query(`CREATE INDEX IF NOT EXISTS idx_investments_user_id ON investments(user_id)`);

    await client.query(`CREATE TABLE IF NOT EXISTS budgets (
      id SERIAL PRIMARY KEY, user_id UUID REFERENCES users(id) ON DELETE CASCADE,
      month INTEGER NOT NULL, year INTEGER NOT NULL, total_budget DECIMAL(12,2) DEFAULT 0,
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )`);

    await client.query(`CREATE TABLE IF NOT EXISTS budget_categories (
      id SERIAL PRIMARY KEY, budget_id INTEGER REFERENCES budgets(id) ON DELETE CASCADE,
      category VARCHAR(50) NOT NULL, allocated DECIMAL(12,2) DEFAULT 0, spent DECIMAL(12,2) DEFAULT 0
    )`);

    await client.query(`CREATE TABLE IF NOT EXISTS emergency_funds (
      id SERIAL PRIMARY KEY, user_id UUID REFERENCES users(id) ON DELETE CASCADE,
      name VARCHAR(255) DEFAULT 'Emergency Fund',
      target_amount DECIMAL(12,2) NOT NULL DEFAULT 0,
      current_amount DECIMAL(12,2) DEFAULT 0,
      monthly_contribution DECIMAL(12,2) DEFAULT 0,
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
      updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
      UNIQUE(user_id)
    )`);
    try { await client.query(`ALTER TABLE emergency_funds ADD COLUMN IF NOT EXISTS monthly_contribution DECIMAL(12,2) DEFAULT 0`); } catch (_) {}
    try { await client.query(`ALTER TABLE emergency_funds ADD COLUMN IF NOT EXISTS updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP`); } catch (_) {}
    try { await client.query(`ALTER TABLE emergency_funds ALTER COLUMN name DROP NOT NULL`); } catch (_) {}
    try { await client.query(`ALTER TABLE emergency_funds ALTER COLUMN name SET DEFAULT 'Emergency Fund'`); } catch (_) {}
    try { await client.query(`ALTER TABLE emergency_funds DROP CONSTRAINT IF EXISTS emergency_funds_user_id_key`); } catch (_) {}
    try { await client.query(`ALTER TABLE emergency_funds ADD CONSTRAINT emergency_funds_user_id_key UNIQUE (user_id)`); } catch (_) {}

    await client.query(`CREATE TABLE IF NOT EXISTS income_transactions (
      id SERIAL PRIMARY KEY, user_id UUID REFERENCES users(id) ON DELETE CASCADE,
      source_id INTEGER, amount DECIMAL(12,2) NOT NULL, type VARCHAR(50) NOT NULL,
      source_name VARCHAR(255), date DATE NOT NULL, note TEXT,
      status VARCHAR(20) DEFAULT 'received', is_recurring BOOLEAN DEFAULT FALSE,
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )`);
    await client.query(`CREATE INDEX IF NOT EXISTS idx_income_transactions_user_id ON income_transactions(user_id)`);
    await client.query(`CREATE INDEX IF NOT EXISTS idx_income_transactions_date ON income_transactions(date)`);

    await client.query(`CREATE TABLE IF NOT EXISTS income_sources (
      id SERIAL PRIMARY KEY, user_id UUID REFERENCES users(id) ON DELETE CASCADE,
      name VARCHAR(255) NOT NULL, type VARCHAR(50) NOT NULL, amount DECIMAL(12,2) DEFAULT 0,
      frequency VARCHAR(20) DEFAULT 'monthly', is_active BOOLEAN DEFAULT TRUE,
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )`);
    try { await client.query(`ALTER TABLE income_sources ADD COLUMN IF NOT EXISTS frequency VARCHAR(20) DEFAULT 'monthly'`); } catch (_) {}

    await client.query(`CREATE TABLE IF NOT EXISTS salary_history (
      id SERIAL PRIMARY KEY, user_id UUID REFERENCES users(id) ON DELETE CASCADE,
      amount DECIMAL(12,2) NOT NULL, employer VARCHAR(255),
      salary_credit_day INTEGER DEFAULT 1,
      effective_from DATE NOT NULL, effective_to DATE,
      is_current BOOLEAN DEFAULT true, frequency VARCHAR(20) DEFAULT 'monthly',
      notes TEXT, created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )`);
    try { await client.query(`ALTER TABLE salary_history ADD COLUMN IF NOT EXISTS employer VARCHAR(255)`); } catch (_) {}
    try { await client.query(`ALTER TABLE salary_history ADD COLUMN IF NOT EXISTS effective_to DATE`); } catch (_) {}
    try { await client.query(`ALTER TABLE salary_history ADD COLUMN IF NOT EXISTS is_current BOOLEAN DEFAULT true`); } catch (_) {}
    try { await client.query(`ALTER TABLE salary_history RENAME COLUMN salary_amount TO amount`); } catch (_) {}
    try { await client.query(`ALTER TABLE salary_history ALTER COLUMN amount SET NOT NULL`); } catch (_) {}

    await client.query(`CREATE TABLE IF NOT EXISTS income_profiles (
      id SERIAL PRIMARY KEY, user_id UUID REFERENCES users(id) ON DELETE CASCADE,
      primary_type VARCHAR(50) NOT NULL, details JSONB DEFAULT '{}',
      updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )`);
    // Migrate old table: rename type→primary_type, add updated_at, add UNIQUE(user_id)
    try { await client.query(`ALTER TABLE income_profiles RENAME COLUMN type TO primary_type`); } catch (_) {}
    try { await client.query(`ALTER TABLE income_profiles ADD COLUMN IF NOT EXISTS primary_type VARCHAR(50)`); } catch (_) {}
    try { await client.query(`ALTER TABLE income_profiles ADD COLUMN IF NOT EXISTS updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP`); } catch (_) {}
    try { await client.query(`ALTER TABLE income_profiles ADD CONSTRAINT income_profiles_user_id_key UNIQUE (user_id)`); } catch (_) {}
    try { await client.query(`CREATE UNIQUE INDEX IF NOT EXISTS idx_income_profiles_user_id ON income_profiles(user_id)`); } catch (_) {}

    await client.query(`CREATE TABLE IF NOT EXISTS family_members (
      id SERIAL PRIMARY KEY, user_id UUID REFERENCES users(id) ON DELETE CASCADE,
      name VARCHAR(255) NOT NULL, relationship VARCHAR(50) NOT NULL,
      profile_picture TEXT, birthday DATE, date_of_birth DATE,
      occupation VARCHAR(255), phone VARCHAR(50), email VARCHAR(255),
      monthly_income DECIMAL(12,2) DEFAULT 0, status VARCHAR(20) DEFAULT 'active',
      notes TEXT, created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )`);
    try { await client.query(`ALTER TABLE family_members ADD COLUMN IF NOT EXISTS date_of_birth DATE`); } catch (_) {}
    try { await client.query(`ALTER TABLE family_members ADD COLUMN IF NOT EXISTS occupation VARCHAR(255)`); } catch (_) {}
    try { await client.query(`ALTER TABLE family_members ADD COLUMN IF NOT EXISTS phone VARCHAR(50)`); } catch (_) {}
    try { await client.query(`ALTER TABLE family_members ADD COLUMN IF NOT EXISTS email VARCHAR(255)`); } catch (_) {}
    try { await client.query(`ALTER TABLE family_members ADD COLUMN IF NOT EXISTS monthly_income DECIMAL(12,2) DEFAULT 0`); } catch (_) {}
    try { await client.query(`ALTER TABLE family_members ADD COLUMN IF NOT EXISTS status VARCHAR(20) DEFAULT 'active'`); } catch (_) {}
    await client.query(`CREATE INDEX IF NOT EXISTS idx_family_members_user_id ON family_members(user_id)`);

    await client.query(`CREATE TABLE IF NOT EXISTS family_shared_expenses (
      id SERIAL PRIMARY KEY, user_id UUID REFERENCES users(id) ON DELETE CASCADE,
      expense_name VARCHAR(255) NOT NULL, amount DECIMAL(12,2) NOT NULL,
      date DATE NOT NULL, paid_by INTEGER REFERENCES family_members(id) ON DELETE SET NULL,
      shared_among INTEGER[] DEFAULT '{}', category VARCHAR(50) DEFAULT 'Other',
      notes TEXT, created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )`);
    await client.query(`CREATE INDEX IF NOT EXISTS idx_family_shared_expenses_user ON family_shared_expenses(user_id)`);

    await client.query(`CREATE TABLE IF NOT EXISTS family_shared_income (
      id SERIAL PRIMARY KEY, user_id UUID REFERENCES users(id) ON DELETE CASCADE,
      source_name VARCHAR(255) NOT NULL, amount DECIMAL(12,2) NOT NULL,
      date DATE NOT NULL, received_by INTEGER REFERENCES family_members(id) ON DELETE SET NULL,
      category VARCHAR(50) DEFAULT 'Other', notes TEXT,
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )`);
    await client.query(`CREATE INDEX IF NOT EXISTS idx_family_shared_income_user ON family_shared_income(user_id)`);

    await client.query(`CREATE TABLE IF NOT EXISTS family_goals (
      id SERIAL PRIMARY KEY, user_id UUID REFERENCES users(id) ON DELETE CASCADE,
      title VARCHAR(255) NOT NULL, emoji VARCHAR(10),
      target_amount DECIMAL(12,2) NOT NULL, current_amount DECIMAL(12,2) DEFAULT 0,
      deadline DATE, category VARCHAR(50) DEFAULT 'General',
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )`);
    await client.query(`CREATE INDEX IF NOT EXISTS idx_family_goals_user ON family_goals(user_id)`);

    await client.query(`CREATE TABLE IF NOT EXISTS family_goal_contributions (
      id SERIAL PRIMARY KEY, goal_id INTEGER REFERENCES family_goals(id) ON DELETE CASCADE,
      member_id INTEGER REFERENCES family_members(id) ON DELETE CASCADE,
      amount DECIMAL(12,2) NOT NULL, date DATE DEFAULT CURRENT_DATE,
      notes TEXT, created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )`);
    await client.query(`CREATE INDEX IF NOT EXISTS idx_family_goal_contributions_goal ON family_goal_contributions(goal_id)`);

    await client.query(`CREATE TABLE IF NOT EXISTS family_timeline (
      id SERIAL PRIMARY KEY, user_id UUID REFERENCES users(id) ON DELETE CASCADE,
      type VARCHAR(50) NOT NULL, title VARCHAR(255) NOT NULL,
      description TEXT, amount DECIMAL(12,2) DEFAULT 0,
      related_id VARCHAR(50), event_date DATE DEFAULT CURRENT_DATE,
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )`);
    await client.query(`CREATE INDEX IF NOT EXISTS idx_family_timeline_user ON family_timeline(user_id)`);
    await client.query(`CREATE INDEX IF NOT EXISTS idx_family_timeline_date ON family_timeline(event_date)`);

    await client.query(`CREATE TABLE IF NOT EXISTS family_reports (
      id SERIAL PRIMARY KEY, user_id UUID REFERENCES users(id) ON DELETE CASCADE,
      type VARCHAR(50) NOT NULL, title VARCHAR(255) NOT NULL,
      data JSONB DEFAULT '{}', generated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )`);
    await client.query(`CREATE INDEX IF NOT EXISTS idx_family_reports_user ON family_reports(user_id)`);

    await client.query(`CREATE TABLE IF NOT EXISTS emergency_fund_contributions (
      id SERIAL PRIMARY KEY, fund_id INTEGER REFERENCES emergency_funds(id) ON DELETE CASCADE,
      member_id INTEGER REFERENCES family_members(id) ON DELETE CASCADE,
      amount DECIMAL(12,2) NOT NULL, date DATE DEFAULT CURRENT_DATE,
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )`);
    await client.query(`CREATE INDEX IF NOT EXISTS idx_ef_contributions_fund ON emergency_fund_contributions(fund_id)`);

    await client.query(`CREATE TABLE IF NOT EXISTS trips (
      id SERIAL PRIMARY KEY, user_id UUID REFERENCES users(id) ON DELETE CASCADE,
      name VARCHAR(255) NOT NULL, destination VARCHAR(255),
      start_date DATE, end_date DATE, budget DECIMAL(12,2) DEFAULT 0,
      personal_expense_mode BOOLEAN DEFAULT FALSE, trip_mode VARCHAR(20) DEFAULT 'shared_fund',
      fund_receiver_id INTEGER, created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )`);
    await client.query(`CREATE INDEX IF NOT EXISTS idx_trips_user_id ON trips(user_id)`);

    await client.query(`CREATE TABLE IF NOT EXISTS trip_members (
      id SERIAL PRIMARY KEY, trip_id INTEGER REFERENCES trips(id) ON DELETE CASCADE,
      user_uuid UUID REFERENCES users(id) ON DELETE CASCADE,
      name VARCHAR(255) NOT NULL, email VARCHAR(255), phone VARCHAR(50),
      contribution DECIMAL(12,2) DEFAULT 0, role VARCHAR(50) DEFAULT 'member',
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )`);
    try { await client.query(`ALTER TABLE trip_members RENAME COLUMN joined_at TO created_at`); } catch (_) {}
    try { await client.query(`ALTER TABLE trip_members ADD COLUMN IF NOT EXISTS created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP`); } catch (_) {}
    await client.query(`CREATE INDEX IF NOT EXISTS idx_trip_members_trip_id ON trip_members(trip_id)`);
    await client.query(`CREATE INDEX IF NOT EXISTS idx_trip_members_user_uuid ON trip_members(user_uuid)`);

    await client.query(`CREATE TABLE IF NOT EXISTS trip_expenses (
      id SERIAL PRIMARY KEY, trip_id INTEGER REFERENCES trips(id) ON DELETE CASCADE,
      paid_by_member_id INTEGER REFERENCES trip_members(id) ON DELETE SET NULL,
      title VARCHAR(255) NOT NULL, place VARCHAR(255), amount DECIMAL(12,2) NOT NULL,
      notes TEXT, user_email VARCHAR(255), created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )`);
    await client.query(`CREATE INDEX IF NOT EXISTS idx_trip_expenses_trip_id ON trip_expenses(trip_id)`);

    await client.query(`CREATE TABLE IF NOT EXISTS trip_contributions (
      id SERIAL PRIMARY KEY, trip_id INTEGER NOT NULL REFERENCES trips(id) ON DELETE CASCADE,
      from_member_id INTEGER NOT NULL REFERENCES trip_members(id) ON DELETE CASCADE,
      to_member_id INTEGER NOT NULL REFERENCES trip_members(id) ON DELETE CASCADE,
      amount DECIMAL(12,2) NOT NULL DEFAULT 0 CHECK (amount >= 0),
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )`);
    await client.query(`CREATE INDEX IF NOT EXISTS idx_trip_contributions_trip_id ON trip_contributions(trip_id)`);
    await client.query(`CREATE INDEX IF NOT EXISTS idx_trip_contributions_from ON trip_contributions(from_member_id)`);
    await client.query(`CREATE INDEX IF NOT EXISTS idx_trip_contributions_to ON trip_contributions(to_member_id)`);

    await client.query(`CREATE TABLE IF NOT EXISTS trip_shares (
      id SERIAL PRIMARY KEY, trip_id INTEGER REFERENCES trips(id) ON DELETE CASCADE,
      shared_with_user_id UUID REFERENCES users(id) ON DELETE CASCADE,
      permission VARCHAR(20) DEFAULT 'view', created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )`);
    await client.query(`CREATE INDEX IF NOT EXISTS idx_trip_shares_trip_id ON trip_shares(trip_id)`);

    await client.query(`CREATE TABLE IF NOT EXISTS trip_invitations (
      id SERIAL PRIMARY KEY, trip_id INTEGER REFERENCES trips(id) ON DELETE CASCADE,
      sender_id UUID REFERENCES users(id) ON DELETE CASCADE,
      receiver_id UUID REFERENCES users(id) ON DELETE CASCADE,
      status VARCHAR(20) DEFAULT 'pending', created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
      updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP, UNIQUE(trip_id, receiver_id)
    )`);
    await client.query(`CREATE INDEX IF NOT EXISTS idx_trip_invitations_receiver ON trip_invitations(receiver_id)`);
    await client.query(`CREATE INDEX IF NOT EXISTS idx_trip_invitations_sender ON trip_invitations(sender_id)`);
    await client.query(`CREATE INDEX IF NOT EXISTS idx_trip_invitations_status ON trip_invitations(status)`);

    await client.query(`CREATE TABLE IF NOT EXISTS chat_sessions (
      id SERIAL PRIMARY KEY, user_id UUID REFERENCES users(id) ON DELETE CASCADE,
      title VARCHAR(255) NOT NULL, created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
      updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )`);
    await client.query(`CREATE INDEX IF NOT EXISTS idx_chat_sessions_user_id ON chat_sessions(user_id)`);

    await client.query(`CREATE TABLE IF NOT EXISTS chat_messages (
      id SERIAL PRIMARY KEY, session_id INTEGER REFERENCES chat_sessions(id) ON DELETE CASCADE,
      role VARCHAR(20) NOT NULL, content TEXT NOT NULL,
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )`);
    await client.query(`CREATE INDEX IF NOT EXISTS idx_chat_messages_session_id ON chat_messages(session_id)`);

    await client.query(`CREATE TABLE IF NOT EXISTS notifications (
      id SERIAL PRIMARY KEY, user_id UUID REFERENCES users(id) ON DELETE CASCADE,
      type VARCHAR(50) NOT NULL, title VARCHAR(255) NOT NULL, message TEXT,
      data JSONB DEFAULT '{}', is_read BOOLEAN DEFAULT FALSE,
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )`);
    await client.query(`CREATE INDEX IF NOT EXISTS idx_notifications_user_id ON notifications(user_id)`);

    await client.query(`CREATE TABLE IF NOT EXISTS ai_insights (
      id SERIAL PRIMARY KEY, user_id UUID REFERENCES users(id) ON DELETE CASCADE,
      type VARCHAR(50) NOT NULL, insight TEXT NOT NULL, related_id VARCHAR(50),
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )`);

    await client.query(`CREATE TABLE IF NOT EXISTS salary_auto_log (
      id SERIAL PRIMARY KEY, user_id UUID REFERENCES users(id) ON DELETE CASCADE,
      salary_id INTEGER REFERENCES salary_history(id) ON DELETE CASCADE,
      generated_for DATE NOT NULL, amount DECIMAL(12,2) NOT NULL,
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP, UNIQUE(salary_id, generated_for)
    )`);

    await client.query(`CREATE TABLE IF NOT EXISTS income_forecasts (
      id SERIAL PRIMARY KEY, user_id UUID REFERENCES users(id) ON DELETE CASCADE,
      forecast_date DATE NOT NULL, expected_amount DECIMAL(12,2) DEFAULT 0,
      confidence DECIMAL(5,2) DEFAULT 0, potential_growth DECIMAL(12,2) DEFAULT 0,
      potential_risk DECIMAL(12,2) DEFAULT 0, method VARCHAR(50) DEFAULT 'trend',
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )`);
    await client.query(`CREATE INDEX IF NOT EXISTS idx_income_forecasts_user_id ON income_forecasts(user_id)`);

    await client.query(`CREATE TABLE IF NOT EXISTS income_source_metrics (
      id SERIAL PRIMARY KEY, user_id UUID REFERENCES users(id) ON DELETE CASCADE,
      source_id INTEGER REFERENCES income_sources(id) ON DELETE CASCADE,
      month INTEGER NOT NULL, year INTEGER NOT NULL,
      amount DECIMAL(12,2) DEFAULT 0, growth DECIMAL(12,2) DEFAULT 0,
      consistency DECIMAL(5,2) DEFAULT 0, contribution DECIMAL(5,2) DEFAULT 0,
      updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
      UNIQUE(source_id, month, year)
    )`);
    await client.query(`CREATE INDEX IF NOT EXISTS idx_income_source_metrics_source ON income_source_metrics(source_id)`);

    await client.query(`CREATE TABLE IF NOT EXISTS promotion_history (
      id SERIAL PRIMARY KEY, user_id UUID REFERENCES users(id) ON DELETE CASCADE,
      company VARCHAR(255) NOT NULL, designation VARCHAR(255) NOT NULL,
      salary_before DECIMAL(12,2) DEFAULT 0, salary_after DECIMAL(12,2) NOT NULL,
      promotion_date DATE NOT NULL, notes TEXT,
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )`);
    await client.query(`CREATE INDEX IF NOT EXISTS idx_promotion_history_user_id ON promotion_history(user_id)`);

    // Add payment_method to income_transactions if not exists
    try { await client.query(`ALTER TABLE income_transactions ADD COLUMN IF NOT EXISTS payment_method VARCHAR(50) DEFAULT 'Bank Transfer'`); } catch (_) {}
    // Add description to income_transactions if not exists
    try { await client.query(`ALTER TABLE income_transactions ADD COLUMN IF NOT EXISTS description TEXT`); } catch (_) {}
    // Add recurrence fields to income_sources
    try { await client.query(`ALTER TABLE income_sources ADD COLUMN IF NOT EXISTS description TEXT`); } catch (_) {}
    try { await client.query(`ALTER TABLE income_sources ADD COLUMN IF NOT EXISTS start_date DATE`); } catch (_) {}
    try { await client.query(`ALTER TABLE income_sources ADD COLUMN IF NOT EXISTS expected_amount DECIMAL(12,2) DEFAULT 0`); } catch (_) {}
    try { await client.query(`ALTER TABLE income_sources ADD COLUMN IF NOT EXISTS updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP`); } catch (_) {}

    // Trip fund_receiver_id FK
    try {
      await client.query(`ALTER TABLE trips ADD CONSTRAINT fk_trips_fund_receiver
        FOREIGN KEY (fund_receiver_id) REFERENCES trip_members(id) ON DELETE SET NULL`);
    } catch (_) { /* already exists */ }
    // ─── Phase 7: Financial Life Platform tables ─────────────────
    await client.query(`CREATE TABLE IF NOT EXISTS user_preferences (
      id SERIAL PRIMARY KEY, user_id UUID REFERENCES users(id) ON DELETE CASCADE,
      key VARCHAR(100) NOT NULL, value JSONB DEFAULT '{}',
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
      updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
      UNIQUE(user_id, key)
    )`);

    await client.query(`CREATE TABLE IF NOT EXISTS financial_memories (
      id SERIAL PRIMARY KEY, user_id UUID REFERENCES users(id) ON DELETE CASCADE,
      type VARCHAR(50) NOT NULL, title VARCHAR(255) NOT NULL,
      description TEXT, amount DECIMAL(12,2) DEFAULT 0,
      related_date DATE, metadata JSONB DEFAULT '{}',
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )`);
    await client.query(`CREATE INDEX IF NOT EXISTS idx_financial_memories_user ON financial_memories(user_id)`);

    await client.query(`CREATE TABLE IF NOT EXISTS achievements (
      id SERIAL PRIMARY KEY, user_id UUID REFERENCES users(id) ON DELETE CASCADE,
      badge_id VARCHAR(100) NOT NULL, title VARCHAR(255) NOT NULL,
      description TEXT, icon VARCHAR(50),
      progress DECIMAL(5,2) DEFAULT 0,
      unlocked BOOLEAN DEFAULT FALSE, unlocked_at TIMESTAMP,
      metadata JSONB DEFAULT '{}',
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
      UNIQUE(user_id, badge_id)
    )`);
    await client.query(`CREATE INDEX IF NOT EXISTS idx_achievements_user ON achievements(user_id)`);

    await client.query(`CREATE TABLE IF NOT EXISTS dreams (
      id SERIAL PRIMARY KEY, user_id UUID REFERENCES users(id) ON DELETE CASCADE,
      title VARCHAR(255) NOT NULL, type VARCHAR(50) NOT NULL,
      target_amount DECIMAL(12,2) DEFAULT 0, current_amount DECIMAL(12,2) DEFAULT 0,
      target_date DATE, emoji VARCHAR(10), notes TEXT,
      is_completed BOOLEAN DEFAULT FALSE,
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )`);
    await client.query(`CREATE INDEX IF NOT EXISTS idx_dreams_user ON dreams(user_id)`);

    await client.query(`CREATE TABLE IF NOT EXISTS life_events (
      id SERIAL PRIMARY KEY, user_id UUID REFERENCES users(id) ON DELETE CASCADE,
      type VARCHAR(50) NOT NULL, title VARCHAR(255) NOT NULL,
      description TEXT, event_date DATE NOT NULL,
      financial_impact DECIMAL(12,2) DEFAULT 0,
      preparation_progress DECIMAL(5,2) DEFAULT 0,
      metadata JSONB DEFAULT '{}',
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )`);
    await client.query(`CREATE INDEX IF NOT EXISTS idx_life_events_user ON life_events(user_id)`);

    await client.query(`CREATE TABLE IF NOT EXISTS future_letters (
      id SERIAL PRIMARY KEY, user_id UUID REFERENCES users(id) ON DELETE CASCADE,
      content TEXT NOT NULL, years_ahead INTEGER DEFAULT 5,
      generated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )`);
    await client.query(`CREATE INDEX IF NOT EXISTS idx_future_letters_user ON future_letters(user_id)`);

    await client.query(`CREATE TABLE IF NOT EXISTS financial_challenges (
      id SERIAL PRIMARY KEY, user_id UUID REFERENCES users(id) ON DELETE CASCADE,
      challenge_id VARCHAR(100) NOT NULL, title VARCHAR(255) NOT NULL,
      description TEXT, type VARCHAR(50) NOT NULL,
      target DECIMAL(12,2) DEFAULT 0, progress DECIMAL(12,2) DEFAULT 0,
      start_date DATE DEFAULT CURRENT_DATE, end_date DATE,
      is_active BOOLEAN DEFAULT TRUE, is_completed BOOLEAN DEFAULT FALSE,
      reward TEXT, metadata JSONB DEFAULT '{}',
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
      UNIQUE(user_id, challenge_id, start_date)
    )`);
    await client.query(`CREATE INDEX IF NOT EXISTS idx_financial_challenges_user ON financial_challenges(user_id)`);

    console.log('Database tables initialized with UUID schema');

    // ─── Seed a demo user if none exists ─────────────────────────────
    const userCount = await client.query('SELECT COUNT(*) FROM users');
    if (parseInt(userCount.rows[0].count) === 0) {
      const bcrypt = require('bcryptjs');
      const demoPw = await bcrypt.hash('demo1234', 10);
      await client.query(
        `INSERT INTO users (user_id, name, email, password, display_name, bio)
         VALUES ($1, $2, $3, $4, $5, $6)`,
        ['demo', 'Demo User', 'demo@example.com', demoPw, 'Demo', 'A demo account']
      );
      console.log('Demo user created: @demo / demo@example.com / demo1234');
    }

    // Add beneficiary column to income_transactions if not exists
    try { await client.query(`ALTER TABLE income_transactions ADD COLUMN IF NOT EXISTS beneficiary VARCHAR(255) DEFAULT 'Self'`); } catch (_) {}

  } finally {
    client.release();
  }
};

module.exports = { pool, initDb };
