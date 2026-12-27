-- Pennywise database setup. Run this whole script in MySQL Workbench as root.
CREATE DATABASE IF NOT EXISTS expense_tracker
  CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE expense_tracker;

-- Original expenses table kept unchanged.
CREATE TABLE IF NOT EXISTS expenses (
    id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    description VARCHAR(120) NOT NULL,
    amount DECIMAL(10,2) NOT NULL,
    category VARCHAR(40) NOT NULL,
    merchant VARCHAR(120) NULL,
    expense_date DATE NOT NULL,
    notes VARCHAR(500) NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_expenses_positive_amount CHECK (amount > 0),
    INDEX idx_expenses_date (expense_date),
    INDEX idx_expenses_category_date (category, expense_date)
);

-- Lookup table 1: one row for each supported category.
-- expenses.category remains as it was; joins use matching category names.
CREATE TABLE IF NOT EXISTS categories (
    category_name VARCHAR(40) NOT NULL PRIMARY KEY,
    description VARCHAR(255) NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Lookup table 2: stores distinct merchant names seen in expenses.
-- expenses.merchant remains unchanged; joins use matching merchant names.
CREATE TABLE IF NOT EXISTS merchants (
    merchant_name VARCHAR(120) NOT NULL PRIMARY KEY,
    merchant_type VARCHAR(40) NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Lookup table 3: optional monthly spending limits by category.
CREATE TABLE IF NOT EXISTS monthly_budgets (
    id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    category_name VARCHAR(40) NOT NULL,
    budget_month DATE NOT NULL COMMENT 'Use the first day of the month, e.g. 2026-10-01',
    budget_amount DECIMAL(10,2) NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_budget_positive CHECK (budget_amount > 0),
    CONSTRAINT uq_budget_category_month UNIQUE (category_name, budget_month),
    CONSTRAINT fk_budget_category FOREIGN KEY (category_name)
        REFERENCES categories(category_name)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    INDEX idx_budgets_month (budget_month)
);

-- Seed categories used by the website. INSERT IGNORE avoids duplicate errors on reruns.
INSERT IGNORE INTO categories (category_name, description) VALUES
('Food & Drinks', 'Meals, snacks and beverages'),
('Transport', 'Bus, taxi and travel costs'),
('Shopping', 'Clothing and other purchases'),
('Education', 'Books, supplies and course costs'),
('Bills', 'Utilities and recurring bills'),
('Entertainment', 'Movies, games and leisure'),
('Health', 'Medical and wellness costs'),
('Other', 'Expenses that do not fit another category');

-- If the database already had expenses, sync their category/merchant names into lookup tables.
INSERT IGNORE INTO categories (category_name)
SELECT DISTINCT category FROM expenses WHERE category IS NOT NULL AND category <> '';
INSERT IGNORE INTO merchants (merchant_name)
SELECT DISTINCT merchant FROM expenses WHERE merchant IS NOT NULL AND merchant <> '';

-- Local class-project account. Keep its password consistent with .env.
CREATE USER IF NOT EXISTS 'expense_app'@'localhost' IDENTIFIED BY 'ChangeMe_123!';
ALTER USER 'expense_app'@'localhost' IDENTIFIED BY 'ChangeMe_123!';
GRANT SELECT, INSERT, DELETE ON expense_tracker.* TO 'expense_app'@'localhost';
FLUSH PRIVILEGES;

-- Optional sample budget (uncomment to try the budget JOIN in joins_demo.sql).
-- INSERT IGNORE INTO monthly_budgets (category_name, budget_month, budget_amount)
-- VALUES ('Food & Drinks', '2026-10-01', 5000.00);
