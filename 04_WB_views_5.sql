SET SQL_SAFE_UPDATES = 0;
SET NAMES utf8mb4;
SET SESSION block_encryption_mode = 'aes-256-cbc';

-- =============================================================================
-- TINY COLLEGE - MOTOR VEHICLE POOL MANAGEMENT SYSTEM (CASE STUDY 12)
-- Script 04: 5 Business, Operational & Security-Masked Views
-- =============================================================================

USE tiny_college_motor_pool;
SET NAMES utf8mb4;

-- =============================================================================
-- VIEW 1: vw_department_billing_summary
-- Purpose: Executive & Accounting summary of vehicle usage costs per department
--          including budget utilization rate and settlement breakdown.
-- =============================================================================
CREATE OR REPLACE VIEW vw_department_billing_summary AS
SELECT
    d.dept_id,
    d.dept_code,
    d.dept_name,
    d.building_location,
    COUNT(DISTINCT db.trip_id)                                              AS total_billed_trips,
    COALESCE(ROUND(SUM(tc.total_miles * (db.cost_share_pct / 100.0)), 1), 0) AS total_allocated_miles,
    COALESCE(SUM(db.billed_mileage_amount), 0.00)                           AS total_mileage_charges,
    COALESCE(SUM(db.billed_fuel_amount), 0.00)                              AS total_fuel_charges,
    COALESCE(SUM(db.total_billed_amount), 0.00)                             AS grand_total_billed,
    COALESCE(SUM(CASE WHEN db.payment_status = 'SETTLED'
                      THEN db.total_billed_amount ELSE 0.00 END), 0.00)     AS amount_settled,
    COALESCE(SUM(CASE WHEN db.payment_status IN ('PENDING','POSTED','DISPUTED')
                      THEN db.total_billed_amount ELSE 0.00 END), 0.00)     AS amount_outstanding,
    d.annual_transport_budget,
    ROUND(d.annual_transport_budget - COALESCE(SUM(db.total_billed_amount), 0.00), 2) AS remaining_budget,
    ROUND(
        (COALESCE(SUM(db.total_billed_amount), 0.00) / NULLIF(d.annual_transport_budget, 0)) * 100,
        2
    ) AS budget_utilization_pct
FROM department d
LEFT JOIN department_billing db ON d.dept_id = db.dept_id
LEFT JOIN trip_completion    tc ON db.trip_id = tc.trip_id
GROUP BY
    d.dept_id, d.dept_code, d.dept_name, d.building_location, d.annual_transport_budget;

-- =============================================================================
-- VIEW 2: vw_vehicle_availability_status
-- Purpose: Real-time fleet readiness dashboard for TFBS dispatchers.
--          Excludes RETIRED vehicles and explicitly flags active trips / shop jobs.
-- =============================================================================
CREATE OR REPLACE VIEW vw_vehicle_availability_status AS
SELECT
    v.vehicle_id,
    v.vehicle_code,
    v.license_plate,
    vt.category                                                  AS vehicle_category,
    vt.type_name                                                 AS vehicle_type,
    vt.seating_capacity,
    vt.fuel_type,
    vt.rate_per_mile,
    CONCAT(v.model_year, ' ', v.make, ' ', v.model)              AS vehicle_model_info,
    v.current_odometer,
    v.last_maintenance_date,
    DATEDIFF(CURDATE(), v.last_maintenance_date)                 AS days_since_last_maint,
    v.status                                                     AS fleet_status,
    CASE
        WHEN v.status = 'AVAILABLE'
             AND NOT EXISTS (
                 SELECT 1
                   FROM checkout c
                   JOIN trip_completion tc ON tc.checkout_id = c.checkout_id
                  WHERE c.vehicle_id = v.vehicle_id
                    AND tc.trip_status = 'OPEN'
             )
             AND NOT EXISTS (
                 SELECT 1
                   FROM maintenance_log ml
                  WHERE ml.vehicle_id = v.vehicle_id
                    AND ml.log_status IN ('OPEN', 'IN_PROGRESS')
             )
        THEN 'READY_FOR_DISPATCH'
        WHEN v.status = 'IN_USE'               THEN 'CURRENTLY_CHECKED_OUT'
        WHEN v.status = 'IN_MAINTENANCE'       THEN 'IN_MAINTENANCE_SHOP'
        WHEN v.status = 'MAINTENANCE_REQUIRED' THEN 'HOLD_REQUIRES_INSPECTION'
        ELSE 'UNAVAILABLE'
    END AS dispatch_readiness
FROM vehicle v
INNER JOIN vehicle_type vt ON v.vehicle_type_id = vt.vehicle_type_id
WHERE v.status <> 'RETIRED';

-- =============================================================================
-- VIEW 3: vw_active_maintenance_jobs
-- Purpose: Live workshop tracker for OPEN and IN_PROGRESS maintenance logs,
--          showing shop dwell time, assigned mechanics, and accrued labor/parts costs.
-- =============================================================================
CREATE OR REPLACE VIEW vw_active_maintenance_jobs AS
SELECT
    ml.maint_log_id,
    ml.maint_log_no,
    ml.log_status,
    ml.priority,
    ml.maintenance_type,
    v.vehicle_code,
    v.license_plate,
    CONCAT(v.model_year, ' ', v.make, ' ', v.model) AS vehicle_description,
    vt.category                                     AS vehicle_category,
    ml.initial_entry_date,
    DATEDIFF(CURDATE(), ml.initial_entry_date)      AS days_in_shop,
    ml.preliminary_description,
    tc.trip_code                                    AS triggered_by_trip_code,
    COUNT(DISTINCT md.detail_id)                    AS total_work_items,
    SUM(CASE WHEN md.item_status = 'DONE' THEN 1 ELSE 0 END) AS completed_work_items,
    GROUP_CONCAT(
        DISTINCT CONCAT(e.first_name, ' ', e.last_name)
        ORDER BY e.last_name SEPARATOR ', '
    )                                               AS assigned_mechanics,
    COALESCE(SUM(md.labor_cost), 0.00)              AS accrued_labor_cost,
    COALESCE(pu_agg.accrued_parts_cost, 0.00)       AS accrued_parts_cost,
    COALESCE(SUM(md.labor_cost), 0.00) + COALESCE(pu_agg.accrued_parts_cost, 0.00) AS total_accrued_cost
FROM maintenance_log ml
INNER JOIN vehicle      v  ON ml.vehicle_id = v.vehicle_id
INNER JOIN vehicle_type vt ON v.vehicle_type_id = vt.vehicle_type_id
LEFT  JOIN trip_completion tc ON ml.triggered_by_trip_id = tc.trip_id
LEFT  JOIN maintenance_detail md ON ml.maint_log_id = md.maint_log_id
LEFT  JOIN tfbs_employee e ON md.mechanic_emp_id = e.emp_id
LEFT  JOIN (
    SELECT md2.maint_log_id, SUM(pu.total_part_cost) AS accrued_parts_cost
      FROM parts_usage pu
      JOIN maintenance_detail md2 ON pu.detail_id = md2.detail_id
     GROUP BY md2.maint_log_id
) pu_agg ON ml.maint_log_id = pu_agg.maint_log_id
WHERE ml.log_status IN ('OPEN', 'IN_PROGRESS')
GROUP BY
    ml.maint_log_id, ml.maint_log_no, ml.log_status, ml.priority, ml.maintenance_type,
    v.vehicle_code, v.license_plate, v.model_year, v.make, v.model, vt.category,
    ml.initial_entry_date, ml.preliminary_description, tc.trip_code, pu_agg.accrued_parts_cost;

-- =============================================================================
-- VIEW 4: vw_parts_consumption_report
-- Purpose: Spare parts inventory & expenditure analytics by part and maintenance type,
--          including proactive reorder alert status.
-- =============================================================================
CREATE OR REPLACE VIEW vw_parts_consumption_report AS
SELECT
    p.part_id,
    p.part_code,
    p.part_name,
    p.part_category,
    p.unit_of_measure,
    p.unit_cost                                    AS current_unit_cost,
    p.qty_on_hand,
    p.reorder_level,
    CASE
        WHEN p.qty_on_hand = 0                THEN 'OUT_OF_STOCK'
        WHEN p.qty_on_hand <= p.reorder_level THEN 'REORDER_NOW'
        ELSE 'STOCK_OK'
    END                                            AS stock_alert,
    COUNT(pu.usage_id)                             AS total_issue_transactions,
    COALESCE(SUM(pu.qty_used), 0)                  AS total_qty_consumed,
    COALESCE(SUM(pu.total_part_cost), 0.00)        AS total_consumption_cost,
    COALESCE(ROUND(AVG(pu.unit_cost_at_issue), 2), p.unit_cost) AS avg_historical_unit_cost,
    MAX(pu.issued_date)                            AS last_issued_date,
    p.supplier_name
FROM part p
LEFT JOIN parts_usage pu ON p.part_id = pu.part_id
GROUP BY
    p.part_id, p.part_code, p.part_name, p.part_category, p.unit_of_measure,
    p.unit_cost, p.qty_on_hand, p.reorder_level, p.supplier_name;

-- =============================================================================
-- VIEW 5: vw_trip_fuel_audit
-- Purpose: PCI-safe fuel audit view for trips involving Tiny College credit cards.
--          Masks credit card numbers via fn_mask_credit_card() and flags MPG anomalies.
-- =============================================================================
CREATE OR REPLACE VIEW vw_trip_fuel_audit AS
SELECT
    tc.trip_id,
    tc.trip_code,
    DATE(tc.return_datetime)                                      AS trip_return_date,
    d.dept_code,
    d.dept_name,
    CONCAT(f.first_name, ' ', f.last_name)                        AS faculty_driver,
    v.vehicle_code,
    v.license_plate,
    vt.category                                                   AS vehicle_category,
    vt.fuel_type,
    tc.total_miles,
    tc.fuel_gallons_purchased,
    tc.fuel_cost,
    ROUND(tc.fuel_cost / NULLIF(tc.fuel_gallons_purchased, 0), 2) AS avg_price_per_gallon,
    fn_mask_credit_card(tc.credit_card_last4)                     AS masked_credit_card,
    tc.receipt_attached,
    ROUND(tc.total_miles / NULLIF(tc.fuel_gallons_purchased, 0), 2) AS actual_mpg,
    vt.expected_mpg,
    ROUND(
        ((tc.total_miles / NULLIF(tc.fuel_gallons_purchased, 0)) - vt.expected_mpg)
        / NULLIF(vt.expected_mpg, 0) * 100,
        2
    ) AS mpg_variance_pct,
    CASE
        WHEN tc.receipt_attached = FALSE THEN 'MISSING_RECEIPT_VIOLATION'
        WHEN (tc.total_miles / NULLIF(tc.fuel_gallons_purchased, 0)) < (vt.expected_mpg * 0.80)
             THEN 'HIGH_FUEL_CONSUMPTION_REVIEW'
        ELSE 'AUDIT_NORMAL'
    END AS audit_status
FROM trip_completion tc
INNER JOIN checkout     c  ON tc.checkout_id = c.checkout_id
INNER JOIN reservation  r  ON c.reservation_id = r.reservation_id
INNER JOIN department   d  ON r.billing_dept_id = d.dept_id
INNER JOIN faculty      f  ON r.faculty_id = f.faculty_id
INNER JOIN vehicle      v  ON c.vehicle_id = v.vehicle_id
INNER JOIN vehicle_type vt ON v.vehicle_type_id = vt.vehicle_type_id
WHERE tc.fuel_gallons_purchased > 0.00;

-- =============================================================================
-- RBAC VIEW GRANTS (Following Least-Privilege Role Assignments from Script 03)
-- =============================================================================
GRANT SELECT ON tiny_college_motor_pool.vw_vehicle_availability_status TO 'role_tfbs_dispatcher';
GRANT SELECT ON tiny_college_motor_pool.vw_trip_fuel_audit             TO 'role_tfbs_dispatcher';
GRANT SELECT ON tiny_college_motor_pool.vw_active_maintenance_jobs     TO 'role_tfbs_dispatcher';

GRANT SELECT ON tiny_college_motor_pool.vw_vehicle_availability_status TO 'role_tfbs_mechanic';
GRANT SELECT ON tiny_college_motor_pool.vw_active_maintenance_jobs     TO 'role_tfbs_mechanic';
GRANT SELECT ON tiny_college_motor_pool.vw_parts_consumption_report    TO 'role_tfbs_mechanic';

GRANT SELECT ON tiny_college_motor_pool.vw_department_billing_summary  TO 'role_dept_accountant';
GRANT SELECT ON tiny_college_motor_pool.vw_parts_consumption_report    TO 'role_dept_accountant';
GRANT SELECT ON tiny_college_motor_pool.vw_trip_fuel_audit             TO 'role_dept_accountant';

FLUSH PRIVILEGES;

-- Quick Smoke-Test Queries on all 5 Views
SELECT * FROM vw_department_billing_summary  ORDER BY grand_total_billed DESC LIMIT 10;
SELECT * FROM vw_vehicle_availability_status ORDER BY dispatch_readiness, vehicle_code;
SELECT * FROM vw_active_maintenance_jobs     ORDER BY days_in_shop DESC;
SELECT * FROM vw_parts_consumption_report    ORDER BY total_consumption_cost DESC LIMIT 10;
SELECT * FROM vw_trip_fuel_audit             ORDER BY mpg_variance_pct ASC;

-- Khoi phuc Safe Updates ve mac dinh cua MySQL Workbench sau khi chay xong
SET SQL_SAFE_UPDATES = 1;
