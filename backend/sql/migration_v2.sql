-- Migration v2: Single Source of Truth for Income System
-- Moves salary_credit_day to salary_history, migrates income_entries to income_transactions

-- 1. Add salary_credit_day to salary_history
ALTER TABLE salary_history ADD COLUMN IF NOT EXISTS salary_credit_day INTEGER DEFAULT 1;

-- 2. Copy existing salary_credit_day from users table to salary_history records
UPDATE salary_history sh
SET salary_credit_day = COALESCE(
  (SELECT salary_credit_day FROM users WHERE id = sh.user_id),
  1
)
WHERE sh.salary_credit_day IS NULL OR sh.salary_credit_day = 1;

-- 3. For users who have salary_credit_day but no salary_history, create default record
INSERT INTO salary_history (user_id, amount, employer, effective_from, is_current, salary_credit_day)
SELECT
  u.id,
  COALESCE(u.monthly_income, 0),
  COALESCE(u.employer_name, 'Employer'),
  CURRENT_DATE,
  true,
  COALESCE(u.salary_credit_day, 1)
FROM users u
WHERE u.income_type IN ('monthly', 'salary')
  AND NOT EXISTS (SELECT 1 FROM salary_history sh WHERE sh.user_id = u.id);

-- 4. Migrate income_entries to income_transactions (deduplicated)
INSERT INTO income_transactions (user_id, source_id, amount, type, source_name, date, note, status, is_recurring)
SELECT
  ie.user_id,
  NULL,
  ie.amount,
  CASE
    WHEN u.income_type = 'monthly' OR ie.income_type = 'monthly' THEN 'salary'
    WHEN u.income_type = 'daily' OR ie.income_type = 'daily' THEN 'daily_wage'
    WHEN u.income_type = 'weekly' OR ie.income_type = 'weekly' THEN 'custom'
    ELSE 'custom'
  END,
  COALESCE(ie.source, 'Income'),
  ie.date,
  ie.note,
  'received',
  false
FROM income_entries ie
JOIN users u ON u.id = ie.user_id
WHERE NOT EXISTS (
  SELECT 1 FROM income_transactions it
  WHERE it.user_id = ie.user_id
    AND it.date = ie.date
    AND it.amount = ie.amount
    AND it.type IN ('salary', 'daily_wage', 'custom')
);

-- 5. Remove salary_credit_day from users table (now in salary_history)
ALTER TABLE users DROP COLUMN IF EXISTS salary_credit_day;

-- 6. Remove employer_name from users table (now in salary_history)
ALTER TABLE users DROP COLUMN IF EXISTS employer_name;
