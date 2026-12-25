SET SQL_SAFE_UPDATES = 0;
SET NAMES utf8mb4;
SET SESSION block_encryption_mode = 'aes-256-cbc';

-- =============================================================================
-- TINY COLLEGE - MOTOR VEHICLE POOL MANAGEMENT SYSTEM (CASE STUDY 12)
-- Script 05: 10 Advanced Analytical & Operational SQL Queries (SELECT)
-- Techniques Covered: INNER/LEFT JOIN, GROUP BY, HAVING, Subqueries, CTE (WITH),
--                     Correlated EXISTS/NOT EXISTS, Window Functions (RANK,
--                     DENSE_RANK, PERCENT_RANK, SUM() OVER, PARTITION BY).
-- =============================================================================

USE tiny_college_motor_pool;
SET NAMES utf8mb4;

-- =============================================================================
-- QUERY 1: Lich su cac chuyen cong tac cua tung giang vien trong khoang thoi gian
--          cu the (01/01/2026 - 31/10/2026) kem ten Khoa, phuong tien va diem den.
-- Techniques: Multi-table INNER JOIN, Date Range Filter, Computed Duration & Costs
-- =============================================================================
SELECT
    f.faculty_code,
    CONCAT(f.first_name, ' ', f.last_name)                        AS faculty_name,
    f.academic_rank,
    d.dept_code,
    d.dept_name                                                   AS billing_department,
    tc.trip_code,
    v.vehicle_code,
    vt.type_name                                                  AS vehicle_type,
    r.destination,
    r.trip_purpose,
    c.checkout_datetime,
    tc.return_datetime,
    TIMESTAMPDIFF(HOUR, c.checkout_datetime, tc.return_datetime)  AS trip_duration_hours,
    tc.total_miles,
    tc.total_charge                                               AS mileage_charge,
    tc.fuel_cost,
    (tc.total_charge + tc.fuel_cost)                              AS total_trip_cost
FROM trip_completion tc
INNER JOIN checkout     c  ON tc.checkout_id = c.checkout_id
INNER JOIN reservation  r  ON c.reservation_id = r.reservation_id
INNER JOIN faculty      f  ON r.faculty_id = f.faculty_id
INNER JOIN department   d  ON r.billing_dept_id = d.dept_id
INNER JOIN vehicle      v  ON c.vehicle_id = v.vehicle_id
INNER JOIN vehicle_type vt ON v.vehicle_type_id = vt.vehicle_type_id
WHERE tc.trip_status IN ('COMPLETED', 'BILLED')
  AND c.checkout_datetime BETWEEN '2026-01-01 00:00:00' AND '2026-10-31 23:59:59'
ORDER BY c.checkout_datetime DESC, f.last_name ASC;

-- =============================================================================
-- QUERY 2: Tinh tong quang duong va chi phi cuoc moi Khoa phai tra trong nam 2026
--          (phan tach theo Quy va Tong nam), sap xep giam dan theo chi phi, kem ty
--          trong ngan sach (%) bang Window Function.
-- Techniques: CTE (WITH), GROUP BY, HAVING, Window Function SUM() OVER()
-- =============================================================================
WITH dept_annual_spend AS (
    SELECT
        d.dept_id,
        d.dept_code,
        d.dept_name,
        db.fiscal_year,
        COUNT(DISTINCT db.trip_id)                                        AS trips_billed,
        ROUND(SUM(tc.total_miles * (db.cost_share_pct / 100.0)), 1)       AS allocated_miles,
        SUM(db.billed_mileage_amount)                                     AS mileage_charges,
        SUM(db.billed_fuel_amount)                                        AS fuel_charges,
        SUM(db.total_billed_amount)                                       AS total_dept_cost,
        SUM(CASE WHEN db.fiscal_quarter = 1 THEN db.total_billed_amount ELSE 0 END) AS q1_cost,
        SUM(CASE WHEN db.fiscal_quarter = 2 THEN db.total_billed_amount ELSE 0 END) AS q2_cost,
        SUM(CASE WHEN db.fiscal_quarter = 3 THEN db.total_billed_amount ELSE 0 END) AS q3_cost,
        SUM(CASE WHEN db.fiscal_quarter = 4 THEN db.total_billed_amount ELSE 0 END) AS q4_cost
    FROM department d
    INNER JOIN department_billing db ON d.dept_id = db.dept_id
    INNER JOIN trip_completion    tc ON db.trip_id = tc.trip_id
    WHERE db.fiscal_year = 2026
    GROUP BY d.dept_id, d.dept_code, d.dept_name, db.fiscal_year
    HAVING SUM(db.total_billed_amount) > 0
)
SELECT
    dept_code,
    dept_name,
    fiscal_year,
    trips_billed,
    allocated_miles,
    mileage_charges,
    fuel_charges,
    total_dept_cost,
    q1_cost, q2_cost, q3_cost, q4_cost,
    ROUND(total_dept_cost * 100.0 / SUM(total_dept_cost) OVER (), 2) AS pct_of_college_total,
    RANK() OVER (ORDER BY total_dept_cost DESC)                      AS spend_rank
FROM dept_annual_spend
ORDER BY total_dept_cost DESC;

-- =============================================================================
-- QUERY 3: Tim cac phuong tien co tong so dam van hanh > 50,000 dam nhung CHUA
--          co lich bao tri hoan tat nao trong 6 thang gan nhat.
-- Techniques: Correlated NOT EXISTS Subquery, LEFT JOIN Aggregation, DATE_SUB
-- =============================================================================
SELECT
    v.vehicle_code,
    v.license_plate,
    vt.category                                           AS vehicle_category,
    vt.type_name,
    CONCAT(v.model_year, ' ', v.make, ' ', v.model)       AS vehicle_model,
    v.current_odometer,
    v.status,
    MAX(ml.completion_date)                               AS last_completed_maint_date,
    COALESCE(DATEDIFF(CURDATE(), MAX(ml.completion_date)), 9999) AS days_since_completed_maint,
    CASE
        WHEN v.current_odometer >= 70000 THEN 'CRITICAL_OVERDUE'
        WHEN v.current_odometer >= 60000 THEN 'HIGH_PRIORITY_SERVICE'
        ELSE 'SCHEDULE_PREVENTIVE_SOON'
    END AS maintenance_risk_level
FROM vehicle v
INNER JOIN vehicle_type vt ON v.vehicle_type_id = vt.vehicle_type_id
LEFT  JOIN maintenance_log ml
        ON v.vehicle_id = ml.vehicle_id
       AND ml.log_status = 'COMPLETED'
WHERE v.status <> 'RETIRED'
  AND v.current_odometer > 50000
  AND NOT EXISTS (
      SELECT 1
        FROM maintenance_log ml_recent
       WHERE ml_recent.vehicle_id = v.vehicle_id
         AND ml_recent.log_status IN ('COMPLETED', 'IN_PROGRESS')
         AND COALESCE(ml_recent.completion_date, ml_recent.initial_entry_date)
             >= DATE_SUB(CURDATE(), INTERVAL 6 MONTH)
  )
GROUP BY
    v.vehicle_id, v.vehicle_code, v.license_plate, vt.category, vt.type_name,
    v.model_year, v.make, v.model, v.current_odometer, v.status
ORDER BY v.current_odometer DESC;

-- =============================================================================
-- QUERY 4: Thong ke tan suat su dung, tong quang duong va doanh thu cuoc noi bo
--          theo tung nhom loai xe (SEDAN, STATION_WAGON, PANEL_TRUCK, MINIVAN, MINIBUS).
-- Techniques: Multi-table LEFT JOIN, GROUP BY, Revenue Mix % via Window Function
-- =============================================================================
WITH category_stats AS (
    SELECT
        vt.category                                    AS vehicle_category,
        COUNT(DISTINCT v.vehicle_id)                   AS active_fleet_count,
        COUNT(DISTINCT tc.trip_id)                     AS completed_trips,
        COALESCE(SUM(tc.total_miles), 0)               AS total_miles_driven,
        COALESCE(ROUND(AVG(tc.total_miles), 1), 0.0)   AS avg_miles_per_trip,
        COALESCE(SUM(tc.total_charge), 0.00)           AS internal_mileage_revenue,
        COALESCE(SUM(tc.fuel_cost), 0.00)              AS total_fuel_expense,
        ROUND(AVG(vt.rate_per_mile), 2)                AS avg_category_rate
    FROM vehicle_type vt
    LEFT JOIN vehicle v
           ON vt.vehicle_type_id = v.vehicle_type_id
          AND v.status <> 'RETIRED'
    LEFT JOIN checkout c
           ON v.vehicle_id = c.vehicle_id
    LEFT JOIN trip_completion tc
           ON c.checkout_id = tc.checkout_id
          AND tc.trip_status IN ('COMPLETED', 'BILLED')
    GROUP BY vt.category
)
SELECT
    vehicle_category,
    active_fleet_count,
    completed_trips,
    ROUND(completed_trips / NULLIF(active_fleet_count, 0), 2)                 AS trips_per_vehicle,
    total_miles_driven,
    avg_miles_per_trip,
    avg_category_rate,
    internal_mileage_revenue,
    total_fuel_expense,
    ROUND(
        internal_mileage_revenue * 100.0 / NULLIF(SUM(internal_mileage_revenue) OVER (), 0),
        2
    ) AS revenue_share_pct
FROM category_stats
ORDER BY internal_mileage_revenue DESC;

-- =============================================================================
-- QUERY 5: Liet ke cac chuyen di co phat sinh phan anh su co ky thuat
--          (maintenance_complaints) va doi chieu xem xe do da duoc lap phieu bao
--          tri ngay sau chuyen di hay chua (theo lien ket FK hoac trong vong 14 ngay).
-- Techniques: LEFT JOIN with Composite Temporal Condition, CASE Classification
-- =============================================================================
SELECT
    tc.trip_code,
    DATE(tc.return_datetime)                                    AS trip_return_date,
    v.vehicle_code,
    v.license_plate,
    v.status                                                    AS current_vehicle_status,
    CONCAT(f.first_name, ' ', f.last_name)                      AS reporting_faculty,
    tc.maintenance_complaints,
    ml.maint_log_no                                             AS followup_maint_log_no,
    ml.initial_entry_date                                       AS maint_opened_date,
    ml.log_status                                               AS maint_status,
    ml.completion_date                                          AS maint_completed_date,
    DATEDIFF(ml.initial_entry_date, DATE(tc.return_datetime))   AS response_lag_days,
    CASE
        WHEN ml.maint_log_id IS NULL          THEN 'ACTION_REQUIRED_NO_MAINT_LOG'
        WHEN ml.log_status = 'COMPLETED'      THEN 'RESOLVED_AND_RELEASED'
        WHEN ml.log_status IN ('OPEN','IN_PROGRESS') THEN 'IN_SHOP_WORK_UNDERWAY'
        ELSE 'REVIEW_CANCELLED_LOG'
    END AS complaint_resolution_status
FROM trip_completion tc
INNER JOIN checkout    c ON tc.checkout_id = c.checkout_id
INNER JOIN reservation r ON c.reservation_id = r.reservation_id
INNER JOIN faculty     f ON r.faculty_id = f.faculty_id
INNER JOIN vehicle     v ON c.vehicle_id = v.vehicle_id
LEFT  JOIN maintenance_log ml
        ON (
            ml.triggered_by_trip_id = tc.trip_id
            OR (
                ml.vehicle_id = v.vehicle_id
                AND ml.initial_entry_date BETWEEN DATE(tc.return_datetime)
                                              AND DATE_ADD(DATE(tc.return_datetime), INTERVAL 14 DAY)
            )
        )
WHERE tc.maintenance_complaints IS NOT NULL
  AND CHAR_LENGTH(TRIM(tc.maintenance_complaints)) > 0
ORDER BY
    (ml.maint_log_id IS NULL) DESC,
    tc.return_datetime DESC;

-- =============================================================================
-- QUERY 6: Danh sach tho may / giam sat co chung chi kiem dinh (has_inspection_auth)
--          kem so luong phieu bao tri da nghiem thu xuat xuong va thoi gian xu ly TB.
-- Techniques: LEFT JOIN, GROUP BY, Conditional Metrics & Certification Expiry Check
-- =============================================================================
SELECT
    e.emp_code,
    CONCAT(e.first_name, ' ', e.last_name)                               AS inspector_name,
    e.emp_role,
    e.inspection_cert_no,
    e.cert_expiry_date,
    DATEDIFF(e.cert_expiry_date, CURDATE())                              AS days_until_cert_expiry,
    COUNT(ml.maint_log_id)                                               AS total_logs_approved,
    SUM(CASE WHEN ml.maintenance_type = 'CORRECTIVE' THEN 1 ELSE 0 END)  AS corrective_signoffs,
    SUM(CASE WHEN ml.maintenance_type = 'PREVENTIVE' THEN 1 ELSE 0 END)  AS preventive_signoffs,
    SUM(CASE WHEN ml.maintenance_type = 'INSPECTION' THEN 1 ELSE 0 END)  AS safety_inspections,
    COALESCE(ROUND(AVG(DATEDIFF(ml.completion_date, ml.initial_entry_date)), 2), 0.00)
                                                                         AS avg_turnaround_days,
    MAX(ml.completion_date)                                              AS most_recent_signoff_date
FROM tfbs_employee e
LEFT JOIN maintenance_log ml
       ON e.emp_id = ml.inspector_emp_id
      AND ml.log_status = 'COMPLETED'
WHERE e.has_inspection_auth = TRUE
  AND e.is_active = TRUE
GROUP BY
    e.emp_id, e.emp_code, e.first_name, e.last_name, e.emp_role,
    e.inspection_cert_no, e.cert_expiry_date
ORDER BY total_logs_approved DESC, e.last_name ASC;

-- =============================================================================
-- QUERY 7: Xac dinh Top 5 phu tung duoc su dung nhieu nhat trong cac dot bao tri
--          va tong gia tri xuat kho tuong ung, kem ty trong chi phi phu tung (%).
-- Techniques: CTE (WITH), Aggregation, Window Functions (DENSE_RANK, SUM OVER)
-- =============================================================================
WITH part_usage_ranked AS (
    SELECT
        p.part_code,
        p.part_name,
        p.part_category,
        p.unit_of_measure,
        COUNT(DISTINCT pu.usage_id)                               AS issue_count,
        COUNT(DISTINCT md.maint_log_id)                           AS maint_jobs_count,
        SUM(pu.qty_used)                                          AS total_qty_used,
        SUM(pu.total_part_cost)                                   AS total_issue_value,
        p.qty_on_hand                                             AS current_stock,
        DENSE_RANK() OVER (ORDER BY SUM(pu.qty_used) DESC, SUM(pu.total_part_cost) DESC) AS usage_rank,
        ROUND(
            SUM(pu.total_part_cost) * 100.0 / SUM(SUM(pu.total_part_cost)) OVER (),
            2
        ) AS pct_of_total_parts_spend
    FROM parts_usage pu
    INNER JOIN part               p  ON pu.part_id = p.part_id
    INNER JOIN maintenance_detail md ON pu.detail_id = md.detail_id
    GROUP BY
        p.part_id, p.part_code, p.part_name, p.part_category,
        p.unit_of_measure, p.qty_on_hand
)
SELECT
    usage_rank,
    part_code,
    part_name,
    part_category,
    unit_of_measure,
    issue_count,
    maint_jobs_count,
    total_qty_used,
    total_issue_value,
    pct_of_total_parts_spend,
    current_stock
FROM part_usage_ranked
WHERE usage_rank <= 5
ORDER BY usage_rank ASC, total_issue_value DESC;

-- =============================================================================
-- QUERY 8: Tinh muc tieu thu nhien lieu trung binh (Miles Per Gallon - MPG) cho
--          tung xe dua tren cac chuyen di co do xang va so sanh voi dinh muc hang.
-- Techniques: CTE (WITH), GROUP BY, HAVING, Weighted Average MPG & Benchmark Rating
-- =============================================================================
WITH vehicle_fuel_metrics AS (
    SELECT
        v.vehicle_id,
        v.vehicle_code,
        v.license_plate,
        vt.category                                    AS vehicle_category,
        CONCAT(v.model_year, ' ', v.make, ' ', v.model) AS vehicle_model,
        vt.fuel_type,
        vt.expected_mpg,
        COUNT(tc.trip_id)                              AS fueled_trips_count,
        SUM(tc.total_miles)                            AS fueled_miles_total,
        SUM(tc.fuel_gallons_purchased)                 AS total_gallons,
        SUM(tc.fuel_cost)                              AS total_fuel_spend,
        ROUND(SUM(tc.total_miles) / NULLIF(SUM(tc.fuel_gallons_purchased), 0), 2) AS weighted_avg_mpg
    FROM vehicle v
    INNER JOIN vehicle_type    vt ON v.vehicle_type_id = vt.vehicle_type_id
    INNER JOIN checkout        c  ON v.vehicle_id = c.vehicle_id
    INNER JOIN trip_completion tc ON c.checkout_id = tc.checkout_id
    WHERE tc.trip_status IN ('COMPLETED', 'BILLED')
      AND tc.fuel_gallons_purchased > 0.00
    GROUP BY
        v.vehicle_id, v.vehicle_code, v.license_plate, vt.category,
        v.model_year, v.make, v.model, vt.fuel_type, vt.expected_mpg
    HAVING SUM(tc.fuel_gallons_purchased) > 0
)
SELECT
    vehicle_code,
    license_plate,
    vehicle_category,
    vehicle_model,
    fuel_type,
    fueled_trips_count,
    fueled_miles_total,
    total_gallons,
    total_fuel_spend,
    ROUND(total_fuel_spend / NULLIF(fueled_miles_total, 0), 3)  AS fuel_cost_per_mile,
    weighted_avg_mpg,
    expected_mpg,
    ROUND((weighted_avg_mpg - expected_mpg) / NULLIF(expected_mpg, 0) * 100, 2) AS variance_vs_expected_pct,
    CASE
        WHEN weighted_avg_mpg >= expected_mpg * 0.95 THEN 'OPTIMAL'
        WHEN weighted_avg_mpg >= expected_mpg * 0.85 THEN 'ACCEPTABLE'
        ELSE 'UNDERPERFORMING_TUNEUP_CHECK'
    END AS efficiency_rating
FROM vehicle_fuel_metrics
ORDER BY variance_vs_expected_pct ASC;

-- =============================================================================
-- QUERY 9: Tim cac giang vien dat xe nhung KHONG den nhan xe (co ban ghi
--          RESERVATION qua han hoac NO_SHOW nhung khong co ban ghi CHECKOUT).
-- Techniques: Anti-Join (LEFT JOIN ... IS NULL), Scalar Subquery, Overdue Aging
-- =============================================================================
SELECT
    r.reservation_code,
    r.reservation_status,
    r.requested_departure_date,
    DATEDIFF(CURDATE(), r.requested_departure_date) AS days_past_departure,
    f.faculty_code,
    CONCAT(f.first_name, ' ', f.last_name)          AS faculty_name,
    f.email                                         AS faculty_email,
    d.dept_code,
    d.dept_name                                     AS requesting_department,
    vt.type_name                                    AS reserved_vehicle_type,
    r.destination,
    (
        SELECT COUNT(*)
          FROM reservation r2
          LEFT JOIN checkout c2 ON r2.reservation_id = c2.reservation_id
         WHERE r2.faculty_id = r.faculty_id
           AND c2.checkout_id IS NULL
           AND (r2.reservation_status = 'NO_SHOW'
                OR (r2.reservation_status IN ('APPROVED', 'PENDING')
                    AND r2.requested_departure_date < CURDATE()))
    ) AS faculty_total_missed_pickups
FROM reservation r
INNER JOIN faculty      f  ON r.faculty_id = f.faculty_id
INNER JOIN department   d  ON r.billing_dept_id = d.dept_id
INNER JOIN vehicle_type vt ON r.vehicle_type_id = vt.vehicle_type_id
LEFT  JOIN checkout     c  ON r.reservation_id = c.reservation_id
WHERE c.checkout_id IS NULL
  AND (
      r.reservation_status = 'NO_SHOW'
      OR (r.reservation_status IN ('APPROVED', 'PENDING') AND r.requested_departure_date < CURDATE())
  )
ORDER BY r.requested_departure_date ASC;

-- =============================================================================
-- QUERY 10: Xep hang muc do hoat dong (so chuyen di & tong quang duong) cua cac
--           xe trong cung nhom loai xe bang Window Functions (RANK, DENSE_RANK,
--           PERCENT_RANK, SUM() OVER PARTITION BY).
-- Techniques: CTE (WITH), Partitioned Window Functions, Utilization Analytics
-- =============================================================================
WITH vehicle_activity AS (
    SELECT
        vt.category                                    AS vehicle_category,
        vt.type_name,
        v.vehicle_code,
        v.license_plate,
        CONCAT(v.model_year, ' ', v.make, ' ', v.model) AS vehicle_model,
        v.current_odometer,
        COUNT(tc.trip_id)                              AS completed_trips,
        COALESCE(SUM(tc.total_miles), 0)               AS total_trip_miles_2026,
        COALESCE(SUM(tc.total_charge), 0.00)           AS total_mileage_revenue_2026
    FROM vehicle v
    INNER JOIN vehicle_type vt ON v.vehicle_type_id = vt.vehicle_type_id
    LEFT  JOIN checkout     c  ON v.vehicle_id = c.vehicle_id
    LEFT  JOIN trip_completion tc
            ON c.checkout_id = tc.checkout_id
           AND tc.trip_status IN ('COMPLETED', 'BILLED')
    WHERE v.status <> 'RETIRED'
    GROUP BY
        vt.category, vt.type_name, v.vehicle_id, v.vehicle_code, v.license_plate,
        v.model_year, v.make, v.model, v.current_odometer
)
SELECT
    vehicle_category,
    vehicle_code,
    license_plate,
    vehicle_model,
    completed_trips,
    total_trip_miles_2026,
    total_mileage_revenue_2026,
    RANK() OVER (
        PARTITION BY vehicle_category
        ORDER BY total_trip_miles_2026 DESC, completed_trips DESC
    ) AS category_mileage_rank,
    DENSE_RANK() OVER (
        PARTITION BY vehicle_category
        ORDER BY completed_trips DESC, total_trip_miles_2026 DESC
    ) AS category_trip_dense_rank,
    ROUND(
        total_trip_miles_2026 * 100.0
        / NULLIF(SUM(total_trip_miles_2026) OVER (PARTITION BY vehicle_category), 0),
        2
    ) AS pct_of_category_miles,
    ROUND(
        PERCENT_RANK() OVER (
            PARTITION BY vehicle_category
            ORDER BY total_trip_miles_2026 ASC
        ) * 100,
        1
    ) AS mileage_percentile_in_category
FROM vehicle_activity
ORDER BY vehicle_category ASC, category_mileage_rank ASC, vehicle_code ASC;

-- Khoi phuc Safe Updates ve mac dinh cua MySQL Workbench sau khi chay xong
SET SQL_SAFE_UPDATES = 1;
