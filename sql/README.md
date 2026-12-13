# SQL practice: NOR-Dashboard

Status: **not written yet.** This folder holds the SQL side of the project: one query per question below, run against the same schema the Power BI report uses.

## Checklist

- [ ] **Q1.** For each project, rank customers by unpaid installment amount and return the top 3 per project (`ROW_NUMBER` over `fact_installments` joined to `dim_project` and `dim_customer`).
- [ ] **Q2.** Monthly collection rate (paid amount divided by due amount) per bank, with the change against the previous month (`LAG`), using `fact_installments`, `dim_bank` and `dim_date`.
- [ ] **Q3.** For each project, split installment amount by `installment_status` and rank projects by unpaid amount (`RANK()`), so collection risk can be compared across the eight developments.
- [ ] **Q4.** Data-quality check: `fact_installments` rows whose `unit_key` is missing from `dim_unit`, and `fact_sales` rows with no matching installment records at all.
- [ ] **Q5.** Payment-plan comparison: the share of contracted value collected under bank facilities versus direct cash (`dim_payment_plan`, `dim_bank`), per project.

## Where the schema lives

The tables are the workbooks in [`../Data/`](../Data), one table per file. Load them as-is into any SQL engine (DuckDB, SQLite, SQL Server, PostgreSQL) so the questions can be answered without reshaping anything.

| Table | Columns |
| :--- | :--- |
| `dim_bank` | `bank_key`, `bank_name`, `bank/cash` |
| `dim_customer` | `customer_key`, `customer_name`, `national_id` |
| `dim_date` | `Date` |
| `dim_payment_plan` | `payment_plan_key`, `payment_plan_schedule` |
| `dim_project` | `project_key`, `project_name`, `adopted_total_units`, `governorate`, `city` |
| `dim_unit` | `unit_key`, `unit_number`, `unit_code` |
| `fact_installments` | `record_date`, `bank_key`, `customer_key`, `payment_plan_key`, `project_key`, `unit_key`, `installment_number`, `installment_amount`, `installment_status` |
| `fact_sales` | `bank_key`, `customer_key`, `payment_plan_key`, `project_key`, `unit_key`, `unit_price`, `total_due_amount`, `total_paid_amount`, `poc_percentage`, `contract_number`, `record_date` |

## Conventions for the queries

- One query per question, numbered to match this checklist.
- Each query starts with a comment naming the question and what the result should show.
- Join the fact tables to the dimensions on their `*_key` columns; do not hard-code dimension values.
- Include at least one query that checks data quality (a fact row with no matching dimension row), not only reporting queries.
