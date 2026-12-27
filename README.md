# Pennywise Expense Tracker (with JOIN practice)

A local expense tracker website using Flask, MySQL, HTML, CSS, and Jinja. The original `expenses` table is kept unchanged. Three additional tables have been added so you can demonstrate SQL JOIN operations.

## Tables

1. `expenses`: the original transaction table, unchanged.
2. `categories`: category lookup data, joined to `expenses` using the category name.
3. `merchants`: unique merchant names, joined to `expenses` using the merchant name.
4. `monthly_budgets`: monthly budgets per category, with a foreign key to `categories`.

**Important design note:** To honor the requirement that the original `expenses` table remain unchanged, its `category` and `merchant` columns remain text columns rather than being replaced with foreign-key IDs. The app maintains matching lookup records and uses `JOIN`/`LEFT JOIN` queries. `monthly_budgets` has a formal foreign-key relationship to `categories`.

## A. Configure MySQL

1. Open MySQL Workbench and connect to your local server as `root`.
2. Open `schema.sql` from this folder.
3. Run the whole script using the lightning-bolt button.
4. Refresh the SCHEMAS panel. Expand `expense_tracker` → `Tables`. You should see `expenses`, `categories`, `merchants`, and `monthly_budgets`.

The script preserves existing expenses if you already created the original table. It seeds the default categories and syncs existing category/merchant names into the new lookup tables. The local demo account is `expense_app` with password `ChangeMe_123!`; keep `.env` in sync if you change it.

## B. Configure Python

Open this folder in VS Code and run in PowerShell:

```powershell
py -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install --upgrade pip
pip install -r requirements.txt
Copy-Item .env.example .env
```

If PowerShell blocks activation, use Command Prompt:

```bat
.venv\Scripts\activate.bat
```

Confirm `DB_PASSWORD` in `.env` matches `schema.sql`.

## C. Run the app

Make sure the MySQL service is running, then:

```powershell
python app.py
```

Open `http://127.0.0.1:5000`. Test the database connection at `http://127.0.0.1:5000/health`.

When an expense is added, the application inserts the category and optional merchant into their lookup tables if they do not already exist, then inserts the expense. The dashboard uses JOIN queries to show category breakdowns and transaction rows.

## D. Demonstrate JOIN operations

1. Add at least two expenses in different categories. Add a merchant name to at least one.
2. In MySQL Workbench, open and run `joins_demo.sql`.
3. Explain the queries:
   - `INNER JOIN` returns rows with matching category lookup records.
   - `LEFT JOIN` preserves every expense even if its merchant is missing.
   - `GROUP BY` with `SUM()` calculates total spending per category.
   - The budget query joins `monthly_budgets`, `categories`, and `expenses` to compare budget with actual spending.
4. To test the budget query, uncomment or run this example first:

```sql
INSERT INTO monthly_budgets (category_name, budget_month, budget_amount)
VALUES ('Food & Drinks', '2026-10-01', 5000.00);
```

Use a month that matches your expense records. The unique constraint prevents duplicate budgets for the same category and month.

## E. Verify data

```sql
USE expense_tracker;
SHOW TABLES;
SELECT * FROM expenses ORDER BY id DESC;
SELECT * FROM categories;
SELECT * FROM merchants;
SELECT * FROM monthly_budgets;
```

## Troubleshooting

- **Error 2003 / can't connect:** Start the MySQL Windows service and check port 3306.
- **Error 1045 / access denied:** Reconnect as root and run:
  ```sql
  ALTER USER 'expense_app'@'localhost' IDENTIFIED BY 'ChangeMe_123!';
  GRANT SELECT, INSERT, DELETE ON expense_tracker.* TO 'expense_app'@'localhost';
  FLUSH PRIVILEGES;
  ```
- **Error 1049 / unknown database:** Run `schema.sql` again.
- **ModuleNotFoundError:** Activate `.venv` and run `pip install -r requirements.txt`.
- **Port 5000 in use:** Change the port in the final `app.run()` line and open that port in your browser.

## Features

- Add and delete expenses
- Monthly total, transaction count and average expense
- Category spending breakdown
- Search by description/merchant and filter by month/category
- Four database tables and JOIN examples
- Parameterized SQL, input validation and a restricted database user

This is a local educational project. Do not expose Flask debug mode to the public internet or commit `.env`. The committed `.env.example` is a template; set a private `FLASK_SECRET_KEY` and database password in your local `.env` before deployment.

