-- Default data inserted once, when the database is first created.

-- ---------- Account types ----------
INSERT INTO account_types (name) VALUES
  ('Cash'),
  ('Bank'),
  ('Digital Bank'),
  ('Credit'),
  ('E-Wallet'),
  ('Investment'),
  ('Assets'),
  ('Debt'),
  ('Business');

-- ---------- Account categories ----------
INSERT INTO account_categories (name, sort_order) VALUES
  ('Personal', 0),
  ('Family', 1),
  ('Savings', 2),
  ('Future', 3),
  ('Work', 4),
  ('Travel', 5),
  ('Health', 6),
  ('Investment', 7),
  ('Debt', 8),
  ('Emergency', 9),
  ('Spending', 10);

-- The first account the user sees. Starts at zero.
INSERT INTO accounts (name, type_id, category_id, initial_balance) VALUES
  ('Cash',
   (SELECT id FROM account_types WHERE name = 'Cash'),
   (SELECT id FROM account_categories WHERE name = 'Personal'),
   0);

-- ---------- Transaction categories ----------
INSERT INTO categories (name, kind) VALUES
  ('Salary', 'income'),
  ('Bonus', 'income'),
  ('Commission', 'income'),
  ('Allowance', 'income'),
  ('Freelance', 'income'),
  ('Business', 'income'),
  ('Investment', 'income'),
  ('Gift', 'income'),
  ('Scholarship', 'income'),
  ('Refund', 'income'),
  ('Loan', 'income'),
  ('Miscellaneous', 'income'),
  ('Food', 'expense'),
  ('Transportation', 'expense'),
  ('Shopping', 'expense'),
  ('Bills', 'expense'),
  ('Health', 'expense'),
  ('Education', 'expense'),
  ('Entertainment', 'expense'),
  ('Tax', 'expense'),
  ('Debt', 'expense'),
  ('Gift', 'expense'),
  ('Travel', 'expense'),
  ('Sports', 'expense'),
  ('Miscellaneous', 'expense'),
  ('Transfer', 'transfer');

-- =====================================================================
-- TEST DATA (remove this whole block before release)
-- =====================================================================

-- ---------- Extra accounts (Cash above is id 1) ----------
WITH v(name, type_name, cat_name, bal) AS (VALUES
  ('BDO Savings',      'Bank',         'Savings',    4500000),
  ('BPI Payroll',      'Bank',         'Work',       1800000),
  ('GCash',            'E-Wallet',     'Spending',    250000),
  ('Maya',             'E-Wallet',     'Personal',     80000),
  ('GoTyme',           'Digital Bank', 'Future',     1200000),
  ('BDO Credit Card',  'Credit',       'Spending',         0),
  ('Emergency Fund',   'Bank',         'Emergency',  7500000),
  ('Stocks',           'Investment',   'Investment', 3000000),
  ('Loan from Friend', 'Debt',         'Debt',      -1500000),
  ('Sari-sari Store',  'Business',     'Work',        600000)
)
INSERT INTO accounts (name, type_id, category_id, initial_balance)
SELECT v.name, t.id, c.id, v.bal
FROM v
JOIN account_types t ON t.name = v.type_name
JOIN account_categories c ON c.name = v.cat_name;

-- ---------- Extra income / expense categories ----------
INSERT INTO categories (name, kind) VALUES
  ('Pets', 'expense'),
  ('Subscriptions', 'expense'),
  ('Dividends', 'income');

-- ---------- 180 days of expenses (one per day) ----------
-- Rotates through the first 5 accounts and the first 13 expense categories.
WITH RECURSIVE days(n) AS (
  SELECT 0 UNION ALL SELECT n + 1 FROM days WHERE n < 179
)
INSERT INTO transactions (type, amount, account_id, category_id, title, note, date)
SELECT
  'expense',
  (50 + (days.n * 137) % 2450) * 100,
  (SELECT a.id FROM accounts a
    WHERE (SELECT COUNT(*) FROM accounts x WHERE x.id < a.id) = days.n % 5),
  cat.id,
  cat.name || ' expense',
  CASE WHEN days.n % 4 = 0 THEN 'Test note ' || days.n END,
  strftime('%Y-%m-%dT', 'now', 'localtime', '-' || days.n || ' days')
    || printf('%02d:%02d:00.000', 7 + (days.n * 7) % 14, (days.n * 13) % 60)
FROM days
JOIN categories cat
  ON cat.kind = 'expense'
  AND (SELECT COUNT(*) FROM categories x
        WHERE x.kind = 'expense' AND x.id < cat.id) = (days.n * 7) % 13;

-- ---------- A second, smaller expense stream (every 3rd day) ----------
WITH RECURSIVE days(n) AS (
  SELECT 1 UNION ALL SELECT n + 3 FROM days WHERE n < 178
)
INSERT INTO transactions (type, amount, account_id, category_id, title, date)
SELECT
  'expense',
  (20 + (days.n * 53) % 400) * 100,
  (SELECT a.id FROM accounts a
    WHERE (SELECT COUNT(*) FROM accounts x WHERE x.id < a.id) = days.n % 5),
  (SELECT id FROM categories WHERE kind = 'expense' AND name = 'Food'),
  'Snacks and coffee',
  strftime('%Y-%m-%dT', 'now', 'localtime', '-' || days.n || ' days')
    || printf('%02d:%02d:00.000', 8 + (days.n % 10), (days.n * 29) % 60)
FROM days;

-- ---------- Salary every 15 days (12 payslips) ----------
WITH RECURSIVE k(i) AS (
  SELECT 0 UNION ALL SELECT i + 1 FROM k WHERE i < 11
)
INSERT INTO transactions (type, amount, account_id, category_id, title, note, date)
SELECT
  'income',
  2500000,
  (SELECT id FROM accounts WHERE name = 'BPI Payroll'),
  (SELECT id FROM categories WHERE kind = 'income' AND name = 'Salary'),
  'Salary',
  'Payslip #' || (12 - i),
  strftime('%Y-%m-%dT', 'now', 'localtime', '-' || (i * 15) || ' days') || '17:00:00.000'
FROM k;

-- ---------- Freelance income every 20 days ----------
WITH RECURSIVE k(i) AS (
  SELECT 0 UNION ALL SELECT i + 1 FROM k WHERE i < 8
)
INSERT INTO transactions (type, amount, account_id, category_id, title, date)
SELECT
  'income',
  (3000 + (i * 1700) % 9000) * 100,
  (SELECT id FROM accounts WHERE name = 'GCash'),
  (SELECT id FROM categories WHERE kind = 'income' AND name = 'Freelance'),
  'Freelance project',
  strftime('%Y-%m-%dT', 'now', 'localtime', '-' || (i * 20 + 3) || ' days') || '14:30:00.000'
FROM k;

-- ---------- Store sales every 5 days ----------
WITH RECURSIVE k(i) AS (
  SELECT 0 UNION ALL SELECT i + 1 FROM k WHERE i < 35
)
INSERT INTO transactions (type, amount, account_id, category_id, title, date)
SELECT
  'income',
  (800 + (i * 311) % 3200) * 100,
  (SELECT id FROM accounts WHERE name = 'Sari-sari Store'),
  (SELECT id FROM categories WHERE kind = 'income' AND name = 'Business'),
  'Store sales',
  strftime('%Y-%m-%dT', 'now', 'localtime', '-' || (i * 5) || ' days') || '20:00:00.000'
FROM k;

-- ---------- Monthly transfers: Payroll -> BDO Savings ----------
WITH RECURSIVE k(i) AS (
  SELECT 0 UNION ALL SELECT i + 1 FROM k WHERE i < 5
)
INSERT INTO transactions (type, amount, account_id, to_account_id, category_id, title, note, date)
SELECT
  'transfer',
  500000,
  (SELECT id FROM accounts WHERE name = 'BPI Payroll'),
  (SELECT id FROM accounts WHERE name = 'BDO Savings'),
  (SELECT id FROM categories WHERE kind = 'transfer'),
  'Monthly savings',
  'Auto-save',
  strftime('%Y-%m-%dT', 'now', 'localtime', '-' || (i * 30 + 1) || ' days') || '09:00:00.000'
FROM k;

-- ---------- Monthly transfers: Payroll -> GCash (cash in) ----------
WITH RECURSIVE k(i) AS (
  SELECT 0 UNION ALL SELECT i + 1 FROM k WHERE i < 5
)
INSERT INTO transactions (type, amount, account_id, to_account_id, category_id, title, date)
SELECT
  'transfer',
  300000,
  (SELECT id FROM accounts WHERE name = 'BPI Payroll'),
  (SELECT id FROM accounts WHERE name = 'GCash'),
  (SELECT id FROM categories WHERE kind = 'transfer'),
  'GCash cash in',
  strftime('%Y-%m-%dT', 'now', 'localtime', '-' || (i * 30 + 2) || ' days') || '10:15:00.000'
FROM k;

-- ---------- A few hand-written one-offs ----------
INSERT INTO transactions (type, amount, account_id, category_id, title, note, date) VALUES
  ('income', 1500000,
   (SELECT id FROM accounts WHERE name = 'BPI Payroll'),
   (SELECT id FROM categories WHERE kind = 'income' AND name = 'Bonus'),
   '13th month pay', 'Early release',
   strftime('%Y-%m-%dT', 'now', 'localtime', '-45 days') || '12:00:00.000'),
  ('income', 320000,
   (SELECT id FROM accounts WHERE name = 'Stocks'),
   (SELECT id FROM categories WHERE kind = 'income' AND name = 'Dividends'),
   'Quarterly dividend', NULL,
   strftime('%Y-%m-%dT', 'now', 'localtime', '-60 days') || '09:00:00.000'),
  ('expense', 4599900,
   (SELECT id FROM accounts WHERE name = 'BDO Credit Card'),
   (SELECT id FROM categories WHERE kind = 'expense' AND name = 'Shopping'),
   'New phone', 'Installment 1 of 6',
   strftime('%Y-%m-%dT', 'now', 'localtime', '-20 days') || '16:45:00.000'),
  ('expense', 129900,
   (SELECT id FROM accounts WHERE name = 'GCash'),
   (SELECT id FROM categories WHERE kind = 'expense' AND name = 'Subscriptions'),
   'Streaming plan', 'Monthly',
   strftime('%Y-%m-%dT', 'now', 'localtime', '-5 days') || '06:00:00.000'),
  ('expense', 285000,
   (SELECT id FROM accounts WHERE name = 'Cash'),
   (SELECT id FROM categories WHERE kind = 'expense' AND name = 'Pets'),
   'Vet checkup', 'Vaccines',
   strftime('%Y-%m-%dT', 'now', 'localtime', '-12 days') || '15:00:00.000');

-- ---------- Trashed transactions (to test the Trash screen) ----------
INSERT INTO transactions (type, amount, account_id, category_id, title, date, deleted_at) VALUES
  ('expense', 99900,
   (SELECT id FROM accounts WHERE name = 'Cash'),
   (SELECT id FROM categories WHERE kind = 'expense' AND name = 'Entertainment'),
   'Wrong entry - movie',
   strftime('%Y-%m-%dT', 'now', 'localtime', '-8 days') || '19:00:00.000',
   strftime('%Y-%m-%dT', 'now', 'localtime', '-7 days') || '08:00:00.000'),
  ('income', 500000,
   (SELECT id FROM accounts WHERE name = 'Maya'),
   (SELECT id FROM categories WHERE kind = 'income' AND name = 'Gift'),
   'Duplicate gift entry',
   strftime('%Y-%m-%dT', 'now', 'localtime', '-3 days') || '11:00:00.000',
   strftime('%Y-%m-%dT', 'now', 'localtime', '-2 days') || '09:30:00.000'),
  ('expense', 45000,
   (SELECT id FROM accounts WHERE name = 'GCash'),
   (SELECT id FROM categories WHERE kind = 'expense' AND name = 'Food'),
   'Cancelled order',
   strftime('%Y-%m-%dT', 'now', 'localtime', '-1 days') || '12:00:00.000',
   strftime('%Y-%m-%dT', 'now', 'localtime', '-1 days') || '12:30:00.000');

-- ---------- Reminders (overdue, today, upcoming, repeating) ----------
INSERT INTO reminders (type, title, amount, category_id, account_id, due_date, repeat_rule, note) VALUES
  ('expense', 'Electric bill', 345000,
   (SELECT id FROM categories WHERE kind = 'expense' AND name = 'Bills'),
   (SELECT id FROM accounts WHERE name = 'BPI Payroll'),
   strftime('%Y-%m-%dT', 'now', 'localtime', '-3 days') || '09:00:00.000',
   'monthly', 'Overdue test'),
  ('expense', 'Water bill', 85000,
   (SELECT id FROM categories WHERE kind = 'expense' AND name = 'Bills'),
   (SELECT id FROM accounts WHERE name = 'GCash'),
   strftime('%Y-%m-%dT', 'now', 'localtime', '-1 days') || '10:00:00.000',
   'monthly', NULL),
  ('expense', 'Internet subscription', 169900,
   (SELECT id FROM categories WHERE kind = 'expense' AND name = 'Bills'),
   (SELECT id FROM accounts WHERE name = 'BPI Payroll'),
   strftime('%Y-%m-%dT', 'now', 'localtime') || '18:00:00.000',
   'monthly', 'Due today'),
  ('income', 'Salary', 2500000,
   (SELECT id FROM categories WHERE kind = 'income' AND name = 'Salary'),
   (SELECT id FROM accounts WHERE name = 'BPI Payroll'),
   strftime('%Y-%m-%dT', 'now', 'localtime', '+4 days') || '17:00:00.000',
   'monthly', 'Every 15th and 30th'),
  ('expense', 'Gym membership', 120000,
   (SELECT id FROM categories WHERE kind = 'expense' AND name = 'Sports'),
   NULL,
   strftime('%Y-%m-%dT', 'now', 'localtime', '+6 days') || '07:00:00.000',
   'monthly', NULL),
  ('expense', 'Rice and groceries', 250000,
   (SELECT id FROM categories WHERE kind = 'expense' AND name = 'Food'),
   (SELECT id FROM accounts WHERE name = 'Cash'),
   strftime('%Y-%m-%dT', 'now', 'localtime', '+2 days') || '08:00:00.000',
   'weekly', 'Weekly market run'),
  ('expense', 'Pay credit card', 1000000,
   (SELECT id FROM categories WHERE kind = 'expense' AND name = 'Debt'),
   (SELECT id FROM accounts WHERE name = 'BDO Savings'),
   strftime('%Y-%m-%dT', 'now', 'localtime', '+10 days') || '12:00:00.000',
   'monthly', 'Installment'),
  ('expense', 'Daily commute load', 15000,
   (SELECT id FROM categories WHERE kind = 'expense' AND name = 'Transportation'),
   NULL,
   strftime('%Y-%m-%dT', 'now', 'localtime', '+1 days') || '06:30:00.000',
   'daily', NULL),
  ('expense', 'Annual insurance', 1850000,
   (SELECT id FROM categories WHERE kind = 'expense' AND name = 'Health'),
   (SELECT id FROM accounts WHERE name = 'BDO Savings'),
   strftime('%Y-%m-%dT', 'now', 'localtime', '+45 days') || '09:00:00.000',
   'yearly', NULL),
  ('income', 'Freelance payment', 800000,
   (SELECT id FROM categories WHERE kind = 'income' AND name = 'Freelance'),
   (SELECT id FROM accounts WHERE name = 'GCash'),
   strftime('%Y-%m-%dT', 'now', 'localtime', '+15 days') || '14:00:00.000',
   'none', 'One-time');