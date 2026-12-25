# Tiny College — Motor Vehicle Pool Management System (Case Study 12)

A relational database and fleet operations system for **Tiny College — Travel Far But Slowly (TFBS) Center**, implemented on **MySQL 8.0+ (InnoDB, `utf8mb4_unicode_ci`)** and **MySQL Workbench 8.0+**, covering all 9/9 requirements for **Database (`INS2080-02`)** at **VNU International School**.

## Architecture & Scale
* **Normalization:** 14 tables in **3NF / BCNF**, 19 foreign keys (`FK`), 23 unique constraints (`UK`), 35 `CHECK` constraints, 16 composite indexes, 6 `Triggers`, and 7 `GENERATED ALWAYS AS (...) STORED` columns.
* **Verified Data:** 14/14 tables with at least 20 rows (**334 seed rows → 357 rows** after running stored procedures, transactions, and tests).
* **Security & Access Control:** **AES-256-CBC** encryption with unique 16-byte IVs per row (official fuel credit cards and faculty driver licenses), PCI-safe masking, audited decryption (`audit_log`), and **column-level RBAC** across 4 roles (`role_tfbs_admin`, `role_tfbs_dispatcher`, `role_tfbs_mechanic`, `role_dept_accountant`).
* **Database Objects:** 5 `Views`, 10 `SELECT` analytical queries (`CTE`, `Window Functions`, `NOT EXISTS`, reconciliation/rollups), 5 `Stored Procedures` (`IN/OUT`), and 5 `ACID` transactions (`REPEATABLE READ`, `SELECT ... FOR UPDATE`, 5 `ROLLBACK` / 5 `COMMIT`).

## Entity Domains
| Domain | Tables | Core Responsibilities |
| :--- | :--- | :--- |
| Organization & Staff | `department`, `faculty`, `tfbs_employee` | Departments, faculty (encrypted licenses), TFBS staff & inspection authorization |
| Fleet & Trips | `vehicle_type`, `vehicle`, `reservation`, `checkout`, `trip_completion` | 5 vehicle categories (`SEDAN`, `STATION_WAGON`, `PANEL_TRUCK`, `MINIVAN`, `MINIBUS`), reservations, dual-signed checkouts, odometers & fuel cards |
| Maintenance & Parts | `maintenance_log`, `maintenance_detail`, `part`, `parts_usage` | Pre-numbered maintenance logs, work items, inventory & atomic stock deductions |
| Billing & Audit | `department_billing`, `audit_log` | Departmental billing & cross-department cost-sharing (e.g., 50/50), independent audit trail |

## Core Business Rules (`BR-01` → `BR-08`)
* Supports internal departmental billing and cost-sharing (`cost_share_pct`).
* Enforces `1:0..1` on `checkout` and `1:1` on `trip_completion` via `UNIQUE` foreign keys.
* Requires dual signatures at checkout and `end_odometer >= start_odometer`.
* Requires fuel cost, AES-256-CBC encrypted card + 16-byte IV, and receipt when fuel is purchased.
* **Safety gate (`BR-07`):** Only active personnel with `has_inspection_auth = TRUE` and a valid certificate can sign off release.
* **Stock gate (`BR-08`):** Spare parts inventory cannot go negative under concurrent allocations.

## Execution Order (MySQL Workbench 8.0+)
1. `00_WB_create_dataset.sql` *(optional: consolidated bootstrap script)* or run sequentially:
2. `01_WB_schema_ddl.sql` — Database, 14 tables, indexes & triggers
3. `02_WB_seed_data_dml.sql` — Seed data (≥ 20 rows/table)
4. `03_WB_security_encryption_rbac.sql` — Masking functions, encrypt/decrypt routines & RBAC
5. `04_WB_views_5.sql` — 5 views & `SELECT` grants
6. `05_WB_queries_10.sql` — 10 analytical `SELECT` queries
7. `06_WB_stored_procedures_5.sql` — 5 stored procedures & unit tests
8. `07_WB_transactions_5_acid.sql` — 5 ACID transactions & 10 `ROLLBACK`/`COMMIT` scenarios
9. `09_WB_rbac_connection_tests.sql` — Live RBAC verification across 4 accounts
