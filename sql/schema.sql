-- NOR-Dashboard: schema
-- One table per workbook in ../Data/. Column names and types follow the
-- workbooks exactly; date columns are stored as ISO text (YYYY-MM-DD) so the
-- queries read the same in SQLite and in a server engine.
-- Dialect: SQLite (also runs on PostgreSQL with the quoted identifiers kept).

CREATE TABLE IF NOT EXISTS dim_bank (
    bank_key   INTEGER PRIMARY KEY,
    bank_name  TEXT,
    "bank/cash" TEXT
);

CREATE TABLE IF NOT EXISTS dim_customer (
    customer_key  INTEGER PRIMARY KEY,
    customer_name TEXT,
    national_id   TEXT
);

CREATE TABLE IF NOT EXISTS dim_date (
    "Date" TEXT PRIMARY KEY
);

CREATE TABLE IF NOT EXISTS dim_payment_plan (
    payment_plan_key      INTEGER PRIMARY KEY,
    payment_plan_schedule TEXT
);

CREATE TABLE IF NOT EXISTS dim_project (
    project_key         INTEGER PRIMARY KEY,
    project_name        TEXT,
    adopted_total_units INTEGER,
    governorate         TEXT,
    city                TEXT
);

CREATE TABLE IF NOT EXISTS dim_unit (
    unit_key    INTEGER PRIMARY KEY,
    unit_number TEXT,
    unit_code   TEXT
);

CREATE TABLE IF NOT EXISTS fact_installments (
    record_date        TEXT,
    bank_key           INTEGER REFERENCES dim_bank(bank_key),
    customer_key       INTEGER REFERENCES dim_customer(customer_key),
    payment_plan_key   INTEGER REFERENCES dim_payment_plan(payment_plan_key),
    project_key        INTEGER REFERENCES dim_project(project_key),
    unit_key           INTEGER REFERENCES dim_unit(unit_key),
    installment_number TEXT,
    installment_amount INTEGER,
    installment_status TEXT   -- Paid | Due - Not Paid | Not Due
);

CREATE TABLE IF NOT EXISTS fact_sales (
    bank_key          INTEGER REFERENCES dim_bank(bank_key),
    customer_key      INTEGER REFERENCES dim_customer(customer_key),
    payment_plan_key  INTEGER REFERENCES dim_payment_plan(payment_plan_key),
    project_key       INTEGER REFERENCES dim_project(project_key),
    unit_key          INTEGER REFERENCES dim_unit(unit_key),
    unit_price        INTEGER,
    total_due_amount  INTEGER,
    total_paid_amount INTEGER,
    poc_percentage    REAL,
    contract_number   TEXT,
    record_date       TEXT
);
