import os
from datetime import date
from decimal import Decimal, InvalidOperation

import mysql.connector
from flask import Flask, flash, redirect, render_template, request, url_for
from dotenv import load_dotenv

load_dotenv()
app = Flask(__name__)
app.secret_key = os.getenv("FLASK_SECRET_KEY", "local-dev-only-change-me")


def db_connection():
    return mysql.connector.connect(
        host=os.getenv("DB_HOST", "127.0.0.1"),
        port=int(os.getenv("DB_PORT", "3306")),
        user=os.getenv("DB_USER", "expense_app"),
        password=os.getenv("DB_PASSWORD", ""),
        database=os.getenv("DB_NAME", "expense_tracker"),
    )


def query_all(sql, params=()):
    conn = db_connection()
    cursor = conn.cursor(dictionary=True)
    try:
        cursor.execute(sql, params)
        return cursor.fetchall()
    finally:
        cursor.close()
        conn.close()


@app.route("/")
def dashboard():
    month = request.args.get("month") or date.today().strftime("%Y-%m")
    category = request.args.get("category", "").strip()
    search = request.args.get("q", "").strip()

    totals = query_all(
        """SELECT COALESCE(SUM(amount), 0) total,
                  COUNT(*) transaction_count,
                  COALESCE(AVG(amount), 0) average_amount
           FROM expenses
           WHERE DATE_FORMAT(expense_date, '%Y-%m') = %s""",
        (month,),
    )[0]

    # JOIN: expense category text is matched with the categories lookup table.
    breakdown = query_all(
        """SELECT c.category_name AS category, SUM(e.amount) AS total
           FROM expenses AS e
           INNER JOIN categories AS c ON c.category_name = e.category
           WHERE DATE_FORMAT(e.expense_date, '%Y-%m') = %s
           GROUP BY c.category_name
           ORDER BY total DESC""",
        (month,),
    )

    conditions = ["DATE_FORMAT(e.expense_date, '%Y-%m') = %s"]
    params = [month]
    if category:
        conditions.append("e.category = %s")
        params.append(category)
    if search:
        conditions.append("(e.description LIKE %s OR COALESCE(m.merchant_name, e.merchant, '') LIKE %s)")
        params.extend([f"%{search}%", f"%{search}%"])

    # LEFT JOIN keeps expenses visible even if an optional merchant has no lookup row.
    expenses = query_all(
        """SELECT e.id, e.description, e.amount, e.category,
                  COALESCE(m.merchant_name, e.merchant) AS merchant,
                  e.expense_date, e.notes
           FROM expenses AS e
           LEFT JOIN categories AS c ON c.category_name = e.category
           LEFT JOIN merchants AS m ON m.merchant_name = e.merchant
           WHERE """ + " AND ".join(conditions) +
        " ORDER BY e.expense_date DESC, e.id DESC",
        tuple(params),
    )
    categories = query_all("SELECT category_name AS category FROM categories ORDER BY category_name")
    return render_template(
        "index.html", month=month, category=category, search=search,
        totals=totals, breakdown=breakdown, expenses=expenses, categories=categories
    )


@app.post("/add")
def add_expense():
    description = request.form.get("description", "").strip()
    category = request.form.get("category", "").strip()
    amount_text = request.form.get("amount", "").strip()
    date_text = request.form.get("expense_date", "").strip()
    merchant = request.form.get("merchant", "").strip() or None
    notes = request.form.get("notes", "").strip() or None

    if not description or not category or not amount_text or not date_text:
        flash("Please complete all required fields.", "error")
        return redirect(url_for("dashboard"))

    try:
        amount = Decimal(amount_text)
        expense_date = date.fromisoformat(date_text)
        if not amount.is_finite() or amount <= 0 or amount > Decimal("99999999.99"):
            raise InvalidOperation
    except (ValueError, InvalidOperation):
        flash("Enter a valid date and a positive amount (up to 99,999,999.99).", "error")
        return redirect(url_for("dashboard"))

    conn = db_connection()
    cursor = conn.cursor()
    try:
        # Keep lookup tables in sync while leaving the original expenses table unchanged.
        cursor.execute(
            "INSERT IGNORE INTO categories (category_name) VALUES (%s)",
            (category,),
        )
        if merchant:
            cursor.execute(
                "INSERT IGNORE INTO merchants (merchant_name) VALUES (%s)",
                (merchant,),
            )
        cursor.execute(
            """INSERT INTO expenses
               (description, amount, category, merchant, expense_date, notes)
               VALUES (%s, %s, %s, %s, %s, %s)""",
            (description, amount, category, merchant, expense_date, notes),
        )
        conn.commit()
        flash("Expense saved to MySQL.", "success")
    except mysql.connector.Error:
        conn.rollback()
        app.logger.exception("Unable to insert expense")
        flash("Could not save expense. Check the MySQL connection and app console.", "error")
    finally:
        cursor.close()
        conn.close()
    return redirect(url_for("dashboard", month=expense_date.strftime("%Y-%m")))


@app.post("/delete/<int:expense_id>")
def delete_expense(expense_id):
    conn = db_connection()
    cursor = conn.cursor()
    try:
        cursor.execute("DELETE FROM expenses WHERE id = %s", (expense_id,))
        conn.commit()
        flash("Expense deleted." if cursor.rowcount else "Expense not found.",
              "success" if cursor.rowcount else "error")
    except mysql.connector.Error:
        conn.rollback()
        app.logger.exception("Unable to delete expense")
        flash("Could not delete the expense.", "error")
    finally:
        cursor.close()
        conn.close()
    return redirect(url_for("dashboard"))


@app.get("/health")
def health():
    try:
        conn = db_connection()
        conn.ping(reconnect=False, attempts=1, delay=0)
        conn.close()
        return {"status": "ok", "database": "connected"}
    except mysql.connector.Error as exc:
        app.logger.exception("MySQL health check failed")
        return {"status": "error", "message": str(exc)}, 500


if __name__ == "__main__":
    app.run(debug=True, host="127.0.0.1", port=5000)
