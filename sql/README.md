# SQL practice: NOR-Dashboard

Status: **written and executed.** 13 queries in [`queries.sql`](queries.sql), every one of them run against the workbooks in [`../Data/`](../Data).

## How to reproduce

```bash
python3 sql/run_queries.py      # loads the workbooks, applies schema.sql, runs every query
```

- **Dialect:** SQLite 3, using window functions and CTEs. The result tables below come from that run, not from estimates.
- **Schema:** [`schema.sql`](schema.sql), one `CREATE TABLE` per workbook, dates stored as ISO text so string comparison and `strftime` work.
- **Loader:** [`run_queries.py`](run_queries.py) reads every `.xlsx` in `../Data/`, creates the tables, inserts the rows, then executes each statement in `queries.sql` in order.
- The same statements run on PostgreSQL and DuckDB; only the quoted identifiers such as `"bank/cash"` need to stay quoted.

## Checklist

- [x] **Q1.** For each project, rank customers by unpaid installment amount and return the top 3 per project (`ROW_NUMBER` over `fact_installments` joined to `dim_project` and `dim_customer`). — [query](queries.sql#L10) · [result](#q1)
- [x] **Q2.** Monthly collection rate (paid amount divided by due amount) per bank, with the change against the previous month (`LAG`), using `fact_installments`, `dim_bank` and `dim_date`. — [query](queries.sql#L30) · [result](#q2)
- [x] **Q3.** For each project, split installment amount by `installment_status` and rank projects by unpaid amount (`RANK()`), so collection risk can be compared across the eight developments. — [query](queries.sql#L52) · [result](#q3)
- [x] **Q4.** Data-quality check: `fact_installments` rows whose `unit_key` is missing from `dim_unit`, and `fact_sales` rows with no matching installment records at all. — [query](queries.sql#L68) · [result](#q4)
- [x] **Q5.** Payment-plan comparison: the share of contracted value collected under bank facilities versus direct cash (`dim_payment_plan`, `dim_bank`), per project. — [query](queries.sql#L88) · [result](#q5)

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

## Results

<a id="q1"></a>
### Q1. For each project, the top 3 customers by overdue installment amount.

| project_name | rank_in_project | customer_name | overdue_amount |
| --- | --- | --- | --- |
| Crystal Plaza Maadi | 1 | رؤوف محمد فتحي مصطفى | 4,885,300 |
| Crystal Plaza Maadi | 2 | أحمد إسماعيل سعيد الوكيل | 3,170,500 |
| Crystal Plaza Maadi | 3 | حسن إبراهيم فتحي فهمي | 2,870,700 |
| Degla Landmark | 1 | عبدالله فتحي سعيد النحاس | 2,362,000 |
| Degla Landmark | 2 | ماجد لطفي فتحي البحيري | 2,349,200 |
| Degla Landmark | 3 | ياسين رمضان عادل البنا | 1,755,200 |
| Degla Palms 6 October | 1 | شريف فؤاد يوسف علي | 2,919,000 |
| Degla Palms 6 October | 2 | علاء محمد مصطفى بدوي | 2,918,300 |
| Degla Palms 6 October | 3 | مروان سيد رمضان شحاتة | 2,347,000 |
| Lake Front 6 | 1 | عمرو محمد شوقي شحاتة | 1,575,800 |
| Lake Front 6 | 2 | أحمد حمدي حسين مبارك | 1,443,200 |
| Lake Front 6 | 3 | نهى مصطفى حسين الجندي | 1,434,000 |

_24 rows in total; first 12 shown. Run the query for the full result._

<a id="q2"></a>
### Q2. Monthly collection rate per bank and the change against the previous month.

| month | bank_name | paid | due | collection_rate_pct | change_vs_prev_month_pp |
| --- | --- | --- | --- | --- | --- |
| 2021-08 | AAIB | 19,543,000 | 19,543,000 | 100.00 |  |
| 2021-09 | AAIB | 26,685,000 | 26,685,000 | 100.00 | 0.00 |
| 2021-10 | AAIB | 5,395,000 | 5,395,000 | 100.00 | 0.00 |
| 2021-11 | AAIB | 4,514,000 | 4,514,000 | 100.00 | 0.00 |
| 2024-12 | AAIB | 3,609,750 | 4,331,700 | 83.30 | -16.70 |
| 2025-01 | AAIB | 2,181,000 | 2,886,900 | 75.50 | -7.80 |
| 2025-02 | AAIB | 850,800 | 2,127,000 | 40.00 | -35.50 |
| 2025-04 | AAIB | 9,886,600 | 10,739,500 | 92.10 | 52.10 |
| 2025-07 | AAIB | 7,883,400 | 7,883,400 | 100.00 | 7.90 |
| 2025-08 | AAIB | 6,843,200 | 6,843,200 | 100.00 | 0.00 |
| 2025-09 | AAIB | 2,621,000 | 3,669,400 | 71.40 | -28.60 |
| 2026-01 | AAIB | 1,193,500 | 1,193,500 | 100.00 | 28.60 |

_264 rows in total; first 12 shown. Run the query for the full result._

<a id="q3"></a>
### Q3. Installment amount split by status per project, projects ranked by unpaid amount.

| project_name | paid_amount | unpaid_amount | not_due_amount | installment_records | unpaid_rank |
| --- | --- | --- | --- | --- | --- |
| Skyline Katamya | 5,186,249,300 | 197,950,750 | 0 | 3,696 | 1 |
| Degla Landmark | 2,791,641,350 | 155,202,650 |  | 4,200 | 2 |
| One Kattameya | 2,370,514,900 | 122,807,250 | 0 | 4,480 | 3 |
| Rihana | 922,932,625 | 95,405,625 | 0 | 3,185 | 4 |
| Degla Palms 6 October | 516,028,550 | 81,674,700 | 0 | 1,953 | 5 |
| Lake Front 6 | 207,128,600 | 68,922,200 | 0 | 1,743 | 6 |
| Crystal Plaza Maadi | 975,515,950 | 41,678,850 | 0 | 2,219 | 7 |
| Zahra North Coast | 118,002,700 | 27,371,300 |  | 140 | 8 |

<a id="q4"></a>
### Q4. Data-quality check: orphan fact rows and duplicate contracts.

| check_name | rows_found |
| --- | --- |
| installments with an unknown unit_key | 0 |
| installments with an unknown customer_key | 0 |
| installments with an unknown bank_key | 0 |
| sales with no installment record at all | 0 |
| duplicate contract_number in sales | 0 |

<a id="q5"></a>
### Q5. Payment-plan comparison: contracted value collected through banks versus cash, per project.

| project_name | funding_type | contracts | contracted_value | collected_value | collected_pct |
| --- | --- | --- | --- | --- | --- |
| Crystal Plaza Maadi | Bank | 291 | 1,372,014,000 | 885,789,750 | 64.60 |
| Crystal Plaza Maadi | Cash | 26 | 147,407,000 | 89,726,200 | 60.90 |
| Degla Landmark | Bank | 599 | 2,940,444,000 | 2,785,241,350 | 94.70 |
| Degla Landmark | Cash | 1 | 6,400,000 | 6,400,000 | 100.00 |
| Degla Palms 6 October | Bank | 195 | 875,763,000 | 352,482,100 | 40.20 |
| Degla Palms 6 October | Cash | 84 | 433,710,000 | 163,546,450 | 37.70 |
| Lake Front 6 | Bank | 155 | 833,143,000 | 126,866,400 | 15.20 |
| Lake Front 6 | Cash | 94 | 547,111,000 | 80,262,200 | 14.70 |
| One Kattameya | Bank | 574 | 3,015,699,000 | 2,140,131,550 | 71.00 |
| One Kattameya | Cash | 66 | 389,611,000 | 230,383,350 | 59.10 |
| Rihana | Bank | 451 | 2,241,935,000 | 915,193,250 | 40.80 |
| Rihana | Cash | 4 | 24,025,000 | 7,739,375 | 32.20 |

_15 rows in total; first 12 shown. Run the query for the full result._

<a id="q6"></a>
### Q6. Sell-through per project: units sold against the adopted unit count.

| project_name | governorate | adopted_total_units | units_sold | sell_through_pct | avg_unit_price |
| --- | --- | --- | --- | --- | --- |
| Rihana | Cairo | 891 | 455 | 51.10 | 4,980,132.00 |
| Crystal Plaza Maadi | Cairo | 635 | 317 | 49.90 | 4,793,126.00 |
| Lake Front 6 | Giza | 1,203 | 249 | 20.70 | 5,543,189.00 |
| One Kattameya | Cairo | 3,572 | 640 | 17.90 | 5,320,797.00 |
| Degla Landmark | Cairo | 5,082 | 600 | 11.80 | 4,911,407.00 |
| Skyline Katamya | Cairo | 13,500 | 528 | 3.90 | 10,734,051.00 |
| Degla Palms 6 October | Giza | 23,928 | 279 | 1.20 | 4,693,452.00 |
| Zahra North Coast | Alexandria | 25,132 | 20 | 0.10 | 7,268,700.00 |

<a id="q7"></a>
### Q7. Collection efficiency per bank: how much of the billed book is overdue.

| bank_name | funding_type | customers | collected | overdue | overdue_share_pct |
| --- | --- | --- | --- | --- | --- |
| HDB | Bank | 4 | 7,742,850 | 4,998,700 | 39.23 |
| QNB | Bank | 63 | 127,675,200 | 47,672,875 | 27.19 |
| EGBANK | Bank | 122 | 411,007,450 | 45,797,400 | 10.03 |
| AAIB | Bank | 25 | 91,849,375 | 6,952,350 | 7.04 |
| Banque du Caire | Bank | 179 | 589,114,725 | 40,295,000 | 6.40 |
| Banque Misr | Bank | 703 | 2,446,009,500 | 152,218,000 | 5.86 |
| CIB | Bank | 294 | 988,080,275 | 55,914,450 | 5.36 |
| Cash | Cash | 668 | 5,140,136,875 | 269,134,400 | 4.98 |
| NBE | Bank | 914 | 2,875,252,100 | 150,725,450 | 4.98 |
| Crédit Agricole Egypt | Bank | 92 | 318,288,925 | 13,704,850 | 4.13 |
| Bank of Alexandria | Bank | 24 | 92,856,700 | 3,599,850 | 3.73 |

<a id="q8"></a>
### Q8. Which installment stage carries the most delinquency.

| installment_number | records | overdue_records | overdue_amount | overdue_rate_pct |
| --- | --- | --- | --- | --- |
| installment_1 | 3,088 | 86 | 93,333,400 | 2.80 |
| installment_2 | 3,088 | 126 | 99,849,250 | 4.10 |
| installment_3 | 3,088 | 114 | 96,000,275 | 3.70 |
| installment_4 | 3,088 | 173 | 175,264,875 | 5.60 |
| installment_5 | 3,088 | 103 | 110,903,025 | 3.30 |
| installment_6 | 3,088 | 164 | 60,297,950 | 5.30 |
| installment_7 | 3,088 | 615 | 155,364,550 | 19.90 |

<a id="q9"></a>
### Q9. How concentrated delinquency is: customers by number of overdue installments.

| overdue_bucket | customers | overdue_amount | share_of_overdue_pct |
| --- | --- | --- | --- |
| 1 installment | 1,023 | 489,776,325 | 61.90 |
| 3 or more | 58 | 194,484,600 | 24.60 |
| 2 installments | 61 | 106,752,400 | 13.50 |

<a id="q10"></a>
### Q10. Monthly contracting trend with a running total.

| month | contracts | contracted_value | running_contracted_value |
| --- | --- | --- | --- |
| 2021-07 | 2 | 9,912,000 | 9,912,000 |
| 2021-08 | 148 | 718,285,000 | 728,197,000 |
| 2021-09 | 225 | 1,099,211,000 | 1,827,408,000 |
| 2021-10 | 145 | 716,202,000 | 2,543,610,000 |
| 2021-11 | 62 | 308,852,000 | 2,852,462,000 |
| 2021-12 | 15 | 79,908,000 | 2,932,370,000 |
| 2022-01 | 1 | 4,919,000 | 2,937,289,000 |
| 2022-03 | 1 | 4,676,000 | 2,941,965,000 |
| 2022-05 | 1 | 4,879,000 | 2,946,844,000 |
| 2024-02 | 24 | 111,663,000 | 3,058,507,000 |
| 2024-03 | 39 | 178,891,000 | 3,237,398,000 |
| 2024-04 | 15 | 71,104,000 | 3,308,502,000 |

_40 rows in total; first 12 shown. Run the query for the full result._

<a id="q11"></a>
### Q11. Payment plan performance: which schedules collect fastest.

| payment_plan_schedule | contracts | contracted_value | collected_value | collected_pct | avg_poc_pct |
| --- | --- | --- | --- | --- | --- |
| 20%, 20%,20%, 15%,15%, 5%, 5% | 1,650 | 11,262,460,000 | 9,955,990,900 | 88.40 | 88.10 |
| 20%, 15%, 15%, 15%, 15%, 10%, 10% | 112 | 569,920,000 | 254,719,625 | 44.70 | 91.40 |
| 20%, 15%, 15%, 20%, 15%, 10%, 5% | 971 | 5,043,135,000 | 2,202,132,050 | 43.70 | 43.90 |
| 15%, 15%, 15%, 15%, 15%, 15%, 10% | 106 | 522,087,500 | 213,245,250 | 40.80 | 91.20 |
| 15%, 10%, 15%, 20%, 15%, 15%, 10% | 119 | 573,425,000 | 224,454,875 | 39.10 | 92.00 |
| 10%, 15%, 15%, 20%, 15%, 15%, 10% | 118 | 600,527,500 | 230,512,875 | 38.40 | 91.80 |
| Cash Payment | 12 | 68,660,000 | 6,958,400 | 10.10 | 6.10 |

<a id="q12"></a>
### Q12. Monthly overdue balance and its movement against the previous month.

| month | collected | overdue | overdue_change |
| --- | --- | --- | --- |
| 2021-07 | 9,416,400 | 495,600 |  |
| 2021-08 | 682,082,400 | 36,202,600 | 35,707,000 |
| 2021-09 | 1,045,006,800 | 54,204,200 | 18,001,600 |
| 2021-10 | 677,046,050 | 39,155,950 | -15,048,250 |
| 2021-11 | 288,727,650 | 20,124,350 | -19,031,600 |
| 2021-12 | 75,611,750 | 4,296,250 | -15,828,100 |
| 2022-01 | 4,673,050 | 245,950 | -4,050,300 |
| 2022-03 | 4,442,200 | 233,800 | -12,150 |
| 2022-05 | 4,635,050 | 243,950 | 10,150 |
| 2024-02 | 83,747,250 | 0 | -243,950 |
| 2024-03 | 133,523,100 | 0 | 0 |
| 2024-04 | 53,328,000 | 0 | 0 |

_40 rows in total; first 12 shown. Run the query for the full result._

<a id="q13"></a>
### Q13. Where the book sits geographically.

| governorate | contracts | contracted_value | share_of_value_pct |
| --- | --- | --- | --- |
| Cairo | 2,540 | 15,805,114,000 | 84.80 |
| Giza | 528 | 2,689,727,000 | 14.40 |
| Alexandria | 20 | 145,374,000 | 0.80 |
