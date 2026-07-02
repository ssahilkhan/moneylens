-- Income Profiles (primary income type)

CREATE TABLE IF NOT EXISTS income_profiles (
  id SERIAL PRIMARY KEY,
  user_id INTEGER REFERENCES users(id) ON DELETE CASCADE,
  primary_type VARCHAR(50) NOT NULL DEFAULT 'monthly',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  UNIQUE(user_id)
);

-- Income Sources (multiple per user)
CREATE TABLE IF NOT EXISTS income_sources (
  id SERIAL PRIMARY KEY,
  user_id INTEGER REFERENCES users(id) ON DELETE CASCADE,
  name VARCHAR(255) NOT NULL,
  type VARCHAR(50) NOT NULL,
  amount DECIMAL(12, 2) DEFAULT 0,
  frequency VARCHAR(50) DEFAULT 'monthly',
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Salary History (preserves all revisions)
CREATE TABLE IF NOT EXISTS salary_history (
  id SERIAL PRIMARY KEY,
  user_id INTEGER REFERENCES users(id) ON DELETE CASCADE,
  amount DECIMAL(12, 2) NOT NULL,
  employer VARCHAR(255),
  salary_credit_day INTEGER DEFAULT 1,
  effective_from DATE NOT NULL,
  effective_to DATE,
  is_current BOOLEAN DEFAULT true,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Income Transactions (all income entries)
CREATE TABLE IF NOT EXISTS income_transactions (
  id SERIAL PRIMARY KEY,
  user_id INTEGER REFERENCES users(id) ON DELETE CASCADE,
  source_id INTEGER REFERENCES income_sources(id) ON DELETE SET NULL,
  amount DECIMAL(12, 2) NOT NULL,
  type VARCHAR(50) NOT NULL,
  source_name VARCHAR(255) DEFAULT 'Salary',
  date DATE NOT NULL DEFAULT CURRENT_DATE,
  note TEXT,
  status VARCHAR(20) DEFAULT 'received',
  is_recurring BOOLEAN DEFAULT false,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Categories (extensible)
CREATE TABLE IF NOT EXISTS categories (
  id SERIAL PRIMARY KEY,
  name VARCHAR(100) NOT NULL,
  type VARCHAR(20) NOT NULL CHECK (type IN ('income', 'expense')),
  icon VARCHAR(50),
  color VARCHAR(20),
  is_default BOOLEAN DEFAULT false,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Emergency Funds
CREATE TABLE IF NOT EXISTS emergency_funds (
  id SERIAL PRIMARY KEY,
  user_id INTEGER REFERENCES users(id) ON DELETE CASCADE,
  target_amount DECIMAL(12, 2) NOT NULL DEFAULT 0,
  current_amount DECIMAL(12, 2) DEFAULT 0,
  monthly_contribution DECIMAL(12, 2) DEFAULT 0,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  UNIQUE(user_id)
);

-- Budgets
CREATE TABLE IF NOT EXISTS budgets (
  id SERIAL PRIMARY KEY,
  user_id INTEGER REFERENCES users(id) ON DELETE CASCADE,
  name VARCHAR(255) NOT NULL,
  amount DECIMAL(12, 2) NOT NULL,
  period VARCHAR(20) DEFAULT 'monthly',
  start_date DATE NOT NULL DEFAULT CURRENT_DATE,
  end_date DATE,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Budget Categories
CREATE TABLE IF NOT EXISTS budget_categories (
  id SERIAL PRIMARY KEY,
  budget_id INTEGER REFERENCES budgets(id) ON DELETE CASCADE,
  category VARCHAR(100) NOT NULL,
  amount DECIMAL(12, 2) NOT NULL,
  spent DECIMAL(12, 2) DEFAULT 0,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Notifications
CREATE TABLE IF NOT EXISTS notifications (
  id SERIAL PRIMARY KEY,
  user_id INTEGER REFERENCES users(id) ON DELETE CASCADE,
  title VARCHAR(255) NOT NULL,
  body TEXT,
  type VARCHAR(50) DEFAULT 'info',
  is_read BOOLEAN DEFAULT false,
  data JSONB,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Indexes
CREATE INDEX IF NOT EXISTS idx_income_profiles_user ON income_profiles(user_id);
CREATE INDEX IF NOT EXISTS idx_income_sources_user ON income_sources(user_id);
CREATE INDEX IF NOT EXISTS idx_salary_history_user ON salary_history(user_id);
CREATE INDEX IF NOT EXISTS idx_income_transactions_user ON income_transactions(user_id);
CREATE INDEX IF NOT EXISTS idx_income_transactions_date ON income_transactions(date);
CREATE INDEX IF NOT EXISTS idx_income_transactions_type ON income_transactions(type);
CREATE INDEX IF NOT EXISTS idx_income_transactions_status ON income_transactions(status);
CREATE INDEX IF NOT EXISTS idx_emergency_funds_user ON emergency_funds(user_id);
CREATE INDEX IF NOT EXISTS idx_budgets_user ON budgets(user_id);
CREATE INDEX IF NOT EXISTS idx_notifications_user ON notifications(user_id);
CREATE INDEX IF NOT EXISTS idx_notifications_unread ON notifications(user_id, is_read);
CREATE INDEX IF NOT EXISTS idx_expenses_date_user ON expenses(user_id, date);
CREATE INDEX IF NOT EXISTS idx_income_transactions_date_user ON income_transactions(user_id, date);

-- Default categories
INSERT INTO categories (name, type, icon, color, is_default) VALUES
  ('Salary', 'income', 'work', '#4CAF50', true),
  ('Freelancing', 'income', 'laptop', '#2196F3', true),
  ('Business', 'income', 'store', '#FF9800', true),
  ('Daily Wage', 'income', 'wb_sunny', '#FF5722', true),
  ('Farming', 'income', 'agriculture', '#8BC34A', true),
  ('Investment', 'income', 'trending_up', '#9C27B0', true),
  ('Rental', 'income', 'home', '#795548', true),
  ('Other Income', 'income', 'attach_money', '#607D8B', true),
  ('Food', 'expense', 'restaurant', '#FF5722', true),
  ('Travel', 'expense', 'directions_car', '#2196F3', true),
  ('Shopping', 'expense', 'shopping_bag', '#9C27B0', true),
  ('Bills', 'expense', 'receipt', '#F44336', true),
  ('Entertainment', 'expense', 'movie', '#4CAF50', true),
  ('Healthcare', 'expense', 'medical_services', '#FF9800', true),
  ('Education', 'expense', 'school', '#2196F3', true),
  ('Rent', 'expense', 'home', '#795548', true)
ON CONFLICT DO NOTHING;
