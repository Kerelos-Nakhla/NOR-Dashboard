-- NOR-Dashboard: analyst queries
-- ============================================================
-- Dialect: SQLite 3 (window functions, CTEs). Runs unchanged on
-- PostgreSQL/DuckDB apart from the quoted identifier "bank/cash".
-- Tables: see schema.sql. Load the workbooks in ../Data first with
--   python3 sql/run_queries.py
-- Unpaid amounts in this dataset mean status 'Due - Not Paid'
-- rows with status 'Not Due' carry a zero amount.

-- Q1. For each project, the top 3 customers by overdue installment amount.
WITH overdue AS (
    SELECT p.project_name,
           c.customer_name,
           SUM(i.installment_amount) AS overdue_amount
    FROM fact_installments i
    JOIN dim_project  p ON p.project_key  = i.project_key
    JOIN dim_customer c ON c.customer_key = i.customer_key
    WHERE i.installment_status = 'Due - Not Paid'
    GROUP BY p.project_name, c.customer_name
), ranked AS (
    SELECT project_name, customer_name, overdue_amount,
           ROW_NUMBER() OVER (PARTITION BY project_name ORDER BY overdue_amount DESC) AS rn
    FROM overdue
)
SELECT project_name, rn AS rank_in_project, customer_name, overdue_amount
FROM ranked
WHERE rn <= 3
ORDER BY project_name, rn;

-- Q2. Monthly collection rate per bank and the change against the previous month.
WITH monthly AS (
    SELECT substr(i.record_date, 1, 7) AS month,
           b.bank_name,
           SUM(CASE WHEN i.installment_status = 'Paid' THEN i.installment_amount ELSE 0 END) AS paid,
           SUM(CASE WHEN i.installment_status IN ('Paid', 'Due - Not Paid')
                    THEN i.installment_amount ELSE 0 END) AS due
    FROM fact_installments i
    JOIN dim_bank b ON b.bank_key = i.bank_key
    GROUP BY 1, 2
), with_rate AS (
    SELECT month, bank_name, paid, due,
           ROUND(100.0 * paid / NULLIF(due, 0), 1) AS collection_rate_pct,
           ROUND(100.0 * LAG(paid) OVER (PARTITION BY bank_name ORDER BY month)
                 / NULLIF(LAG(due) OVER (PARTITION BY bank_name ORDER BY month), 0), 1) AS prev_rate_pct
    FROM monthly
)
SELECT month, bank_name, paid, due, collection_rate_pct,
       ROUND(collection_rate_pct - prev_rate_pct, 1) AS change_vs_prev_month_pp
FROM with_rate
ORDER BY bank_name, month;

-- Q3. Installment amount split by status per project, projects ranked by unpaid amount.
WITH per_project AS (
    SELECT p.project_name,
           SUM(CASE WHEN i.installment_status = 'Paid' THEN i.installment_amount END) AS paid_amount,
           SUM(CASE WHEN i.installment_status = 'Due - Not Paid' THEN i.installment_amount END) AS unpaid_amount,
           SUM(CASE WHEN i.installment_status = 'Not Due' THEN i.installment_amount END) AS not_due_amount,
           COUNT(*) AS installment_records
    FROM fact_installments i
    JOIN dim_project p ON p.project_key = i.project_key
    GROUP BY p.project_name
)
SELECT project_name, paid_amount, unpaid_amount, not_due_amount, installment_records,
       RANK() OVER (ORDER BY unpaid_amount DESC) AS unpaid_rank
FROM per_project
ORDER BY unpaid_rank;

-- Q4. Data-quality check: orphan fact rows and duplicate contracts.
SELECT 'installments with an unknown unit_key'      AS check_name, COUNT(*) AS rows_found
FROM fact_installments i LEFT JOIN dim_unit u ON u.unit_key = i.unit_key
WHERE u.unit_key IS NULL
UNION ALL
SELECT 'installments with an unknown customer_key', COUNT(*)
FROM fact_installments i LEFT JOIN dim_customer c ON c.customer_key = i.customer_key
WHERE c.customer_key IS NULL
UNION ALL
SELECT 'installments with an unknown bank_key', COUNT(*)
FROM fact_installments i LEFT JOIN dim_bank b ON b.bank_key = i.bank_key
WHERE b.bank_key IS NULL
UNION ALL
SELECT 'sales with no installment record at all', COUNT(*)
FROM fact_sales s LEFT JOIN fact_installments i ON i.unit_key = s.unit_key
WHERE i.unit_key IS NULL
UNION ALL
SELECT 'duplicate contract_number in sales', COUNT(*)
FROM (SELECT contract_number FROM fact_sales GROUP BY contract_number HAVING COUNT(*) > 1);

-- Q5. Payment-plan comparison: contracted value collected through banks versus cash, per project.
SELECT p.project_name,
       b."bank/cash" AS funding_type,
       COUNT(*) AS contracts,
       SUM(s.unit_price) AS contracted_value,
       SUM(s.total_paid_amount) AS collected_value,
       ROUND(100.0 * SUM(s.total_paid_amount) / NULLIF(SUM(s.unit_price), 0), 1) AS collected_pct
FROM fact_sales s
JOIN dim_project p ON p.project_key = s.project_key
JOIN dim_bank    b ON b.bank_key    = s.bank_key
GROUP BY 1, 2
ORDER BY p.project_name, funding_type;

-- Q6. Sell-through per project: units sold against the adopted unit count.
SELECT p.project_name, p.governorate, p.adopted_total_units,
       COUNT(DISTINCT s.unit_key) AS units_sold,
       ROUND(100.0 * COUNT(DISTINCT s.unit_key) / p.adopted_total_units, 1) AS sell_through_pct,
       ROUND(AVG(s.unit_price), 0) AS avg_unit_price
FROM dim_project p
LEFT JOIN fact_sales s ON s.project_key = p.project_key
GROUP BY p.project_key
ORDER BY sell_through_pct DESC;

-- Q7. Collection efficiency per bank: how much of the billed book is overdue.
SELECT b.bank_name, b."bank/cash" AS funding_type,
       COUNT(DISTINCT i.customer_key) AS customers,
       SUM(CASE WHEN i.installment_status = 'Paid' THEN i.installment_amount ELSE 0 END) AS collected,
       SUM(CASE WHEN i.installment_status = 'Due - Not Paid' THEN i.installment_amount ELSE 0 END) AS overdue,
       ROUND(100.0 * SUM(CASE WHEN i.installment_status = 'Due - Not Paid'
                              THEN i.installment_amount ELSE 0 END)
             / NULLIF(SUM(i.installment_amount), 0), 2) AS overdue_share_pct
FROM fact_installments i
JOIN dim_bank b ON b.bank_key = i.bank_key
GROUP BY 1, 2
ORDER BY overdue_share_pct DESC;

-- Q8. Which installment stage carries the most delinquency.
SELECT i.installment_number,
       COUNT(*) AS records,
       SUM(CASE WHEN i.installment_status = 'Due - Not Paid' THEN 1 ELSE 0 END) AS overdue_records,
       SUM(CASE WHEN i.installment_status = 'Due - Not Paid' THEN i.installment_amount ELSE 0 END) AS overdue_amount,
       ROUND(100.0 * SUM(CASE WHEN i.installment_status = 'Due - Not Paid' THEN 1 ELSE 0 END)
             / COUNT(*), 1) AS overdue_rate_pct
FROM fact_installments i
GROUP BY i.installment_number
ORDER BY CAST(REPLACE(i.installment_number, 'installment_', '') AS INTEGER);

-- Q9. How concentrated delinquency is: customers by number of overdue installments.
WITH per_customer AS (
    SELECT c.customer_key, c.customer_name,
           COUNT(*) AS overdue_installments,
           SUM(i.installment_amount) AS overdue_amount
    FROM fact_installments i
    JOIN dim_customer c ON c.customer_key = i.customer_key
    WHERE i.installment_status = 'Due - Not Paid'
    GROUP BY c.customer_key, c.customer_name
)
SELECT CASE WHEN overdue_installments = 1 THEN '1 installment'
            WHEN overdue_installments = 2 THEN '2 installments'
            ELSE '3 or more' END AS overdue_bucket,
       COUNT(*) AS customers,
       SUM(overdue_amount) AS overdue_amount,
       ROUND(100.0 * SUM(overdue_amount) / (SELECT SUM(overdue_amount) FROM per_customer), 1) AS share_of_overdue_pct
FROM per_customer
GROUP BY 1
ORDER BY overdue_amount DESC;

-- Q10. Monthly contracting trend with a running total.
WITH monthly AS (
    SELECT substr(record_date, 1, 7) AS month,
           COUNT(*) AS contracts,
           SUM(unit_price) AS contracted_value
    FROM fact_sales
    GROUP BY 1
)
SELECT month, contracts, contracted_value,
       SUM(contracted_value) OVER (ORDER BY month) AS running_contracted_value
FROM monthly
ORDER BY month;

-- Q11. Payment plan performance: which schedules collect fastest.
SELECT pp.payment_plan_schedule,
       COUNT(*) AS contracts,
       SUM(s.unit_price) AS contracted_value,
       SUM(s.total_paid_amount) AS collected_value,
       ROUND(100.0 * SUM(s.total_paid_amount) / NULLIF(SUM(s.unit_price), 0), 1) AS collected_pct,
       ROUND(100.0 * AVG(s.poc_percentage), 1) AS avg_poc_pct
FROM fact_sales s
JOIN dim_payment_plan pp ON pp.payment_plan_key = s.payment_plan_key
GROUP BY pp.payment_plan_key
ORDER BY collected_pct DESC;

-- Q12. Monthly overdue balance and its movement against the previous month.
WITH monthly AS (
    SELECT substr(record_date, 1, 7) AS month,
           SUM(CASE WHEN installment_status = 'Paid' THEN installment_amount ELSE 0 END) AS collected,
           SUM(CASE WHEN installment_status = 'Due - Not Paid' THEN installment_amount ELSE 0 END) AS overdue
    FROM fact_installments
    GROUP BY 1
)
SELECT month, collected, overdue,
       overdue - LAG(overdue) OVER (ORDER BY month) AS overdue_change
FROM monthly
ORDER BY month;

-- Q13. Where the book sits geographically.
SELECT p.governorate,
       COUNT(*) AS contracts,
       SUM(s.unit_price) AS contracted_value,
       ROUND(100.0 * SUM(s.unit_price) / (SELECT SUM(unit_price) FROM fact_sales), 1) AS share_of_value_pct
FROM fact_sales s
JOIN dim_project p ON p.project_key = s.project_key
GROUP BY p.governorate
ORDER BY contracted_value DESC;
