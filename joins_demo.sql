-- JOIN practice for Pennywise. Run after schema.sql and after adding some expenses in the website.
USE expense_tracker;

-- 1. INNER JOIN: expenses with their category lookup record.
SELECT e.id, e.description, e.amount, c.category_name, e.expense_date
FROM expenses AS e
INNER JOIN categories AS c ON c.category_name = e.category
ORDER BY e.expense_date DESC;

-- 2. LEFT JOIN: every expense, including expenses with no merchant name.
SELECT e.id, e.description, e.amount,
       c.category_name,
       m.merchant_name,
       e.expense_date
FROM expenses AS e
LEFT JOIN categories AS c ON c.category_name = e.category
LEFT JOIN merchants AS m ON m.merchant_name = e.merchant
ORDER BY e.id DESC;

-- 3. Aggregate JOIN: total spending per category.
SELECT c.category_name, COUNT(e.id) AS transaction_count,
       COALESCE(SUM(e.amount), 0) AS total_spent
FROM categories AS c
LEFT JOIN expenses AS e ON e.category = c.category_name
GROUP BY c.category_name
ORDER BY total_spent DESC;

-- 4. Budget JOIN: compare a category's monthly spend with its budget.
-- First add a budget row, for example:
-- INSERT INTO monthly_budgets (category_name, budget_month, budget_amount)
-- VALUES ('Food & Drinks', '2026-10-01', 5000.00);
SELECT b.budget_month, c.category_name, b.budget_amount,
       COALESCE(SUM(e.amount), 0) AS actual_spend,
       b.budget_amount - COALESCE(SUM(e.amount), 0) AS remaining_budget
FROM monthly_budgets AS b
INNER JOIN categories AS c ON c.category_name = b.category_name
LEFT JOIN expenses AS e
       ON e.category = c.category_name
      AND e.expense_date >= b.budget_month
      AND e.expense_date < DATE_ADD(b.budget_month, INTERVAL 1 MONTH)
GROUP BY b.id, b.budget_month, c.category_name, b.budget_amount
ORDER BY b.budget_month DESC, c.category_name;

-- 5. Show the four tables in the database.
SHOW TABLES;
