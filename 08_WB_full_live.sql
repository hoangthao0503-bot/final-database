SET SQL_SAFE_UPDATES = 0;
SET NAMES utf8mb4;
SET SESSION block_encryption_mode = 'aes-256-cbc';

-- =============================================================================
-- TINY COLLEGE - MOTOR VEHICLE POOL (CASE STUDY 12)
-- Script 08: FUll DEMO
-- =============================================================================

USE tiny_college_motor_pool;
SET NAMES utf8mb4;

-- =============================================================================
-- [SCENE 1] TONG QUAN 14 BANG CHUAN 3NF/BCNF & KIEM CHUNG >= 20 DONG / BANG
-- =============================================================================
SELECT '01. department'          AS bang_du_lieu, COUNT(*) AS so_ban_ghi, IF(COUNT(*)>=20,'DAT (>=20)','THIEU') AS danh_gia FROM department
UNION ALL SELECT '02. faculty',            COUNT(*), IF(COUNT(*)>=20,'DAT (>=20)','THIEU') FROM faculty
UNION ALL SELECT '03. tfbs_employee',      COUNT(*), IF(COUNT(*)>=20,'DAT (>=20)','THIEU') FROM tfbs_employee
UNION ALL SELECT '04. vehicle_type',       COUNT(*), IF(COUNT(*)>=20,'DAT (>=20)','THIEU') FROM vehicle_type
UNION ALL SELECT '05. vehicle',            COUNT(*), IF(COUNT(*)>=20,'DAT (>=20)','THIEU') FROM vehicle
UNION ALL SELECT '06. reservation',        COUNT(*), IF(COUNT(*)>=20,'DAT (>=20)','THIEU') FROM reservation
UNION ALL SELECT '07. checkout',           COUNT(*), IF(COUNT(*)>=20,'DAT (>=20)','THIEU') FROM checkout
UNION ALL SELECT '08. trip_completion',    COUNT(*), IF(COUNT(*)>=20,'DAT (>=20)','THIEU') FROM trip_completion
UNION ALL SELECT '09. department_billing', COUNT(*), IF(COUNT(*)>=20,'DAT (>=20)','THIEU') FROM department_billing
UNION ALL SELECT '10. maintenance_log',    COUNT(*), IF(COUNT(*)>=20,'DAT (>=20)','THIEU') FROM maintenance_log
UNION ALL SELECT '11. maintenance_detail', COUNT(*), IF(COUNT(*)>=20,'DAT (>=20)','THIEU') FROM maintenance_detail
UNION ALL SELECT '12. part',               COUNT(*), IF(COUNT(*)>=20,'DAT (>=20)','THIEU') FROM part
UNION ALL SELECT '13. parts_usage',        COUNT(*), IF(COUNT(*)>=20,'DAT (>=20)','THIEU') FROM parts_usage
UNION ALL SELECT '14. audit_log',          COUNT(*), IF(COUNT(*)>=20,'DAT (>=20)','THIEU') FROM audit_log;

-- =============================================================================
-- [SCENE 2] DEMO MA HOA AES-256-CBC + IV 16-BYTE & GIAI MA CO KIEM TOAN
-- =============================================================================
-- 2A. Xem du lieu luu tru thuc te trong bang: Ban ma HEX + IV rieng biet + The da che (PCI-safe)
SELECT
    trip_code,
    fn_mask_credit_card(credit_card_last4) AS hien_thi_an_toan,
    HEX(LEFT(credit_card_enc, 16))         AS ban_ma_AES256_hex,
    HEX(credit_card_iv)                    AS vector_IV_16byte_rieng
FROM trip_completion
WHERE credit_card_enc IS NOT NULL
LIMIT 5;

-- 2B. Giai ma co kiem soat (chi Admin) -> Tu dong ghi nhat ky DECRYPT vao audit_log
CALL sp_decrypt_fuel_card_audited(
    1,
    'TinyCollege#TFBS_AES256_MasterKey_2026!',
    'Live YouTube demo: PCI audit verification for TRP-2026-0001',
    @so_the_giai_ma
);
SELECT 'TRP-2026-0001' AS ma_chuyen, @so_the_giai_ma AS so_the_tin_dung_giai_ma;

-- Kiem tra vet kiem toan vua tu dong ghi nhan trong audit_log:
SELECT audit_id, table_name, operation_type, record_id, actor_user, action_timestamp, action_summary
FROM audit_log
ORDER BY audit_id DESC
LIMIT 3;

-- =============================================================================
-- [SCENE 3] DEMO PHAN QUYEN RBAC CAP COT (CHAY TRONG TAB KET NOI CUA USER KHAC)
-- =============================================================================
-- Kiem tra quyen hieu luc cua 3 vai tro nghiep vu:
SHOW GRANTS FOR 'tfbs_dispatcher'@'localhost' USING 'role_tfbs_dispatcher';
SHOW GRANTS FOR 'tfbs_mechanic'@'localhost'   USING 'role_tfbs_mechanic';
SHOW GRANTS FOR 'dept_accountant'@'localhost' USING 'role_dept_accountant';

-- =============================================================================
-- [SCENE 4] DEMO 5 VIEW NGHIEP VU & BAO MAT
-- =============================================================================
SELECT dept_code, dept_name, total_billed_trips, grand_total_billed, remaining_budget, budget_utilization_pct
FROM vw_department_billing_summary
ORDER BY grand_total_billed DESC
LIMIT 6;

SELECT vehicle_code, license_plate, vehicle_category, current_odometer, fleet_status, dispatch_readiness
FROM vw_vehicle_availability_status
ORDER BY dispatch_readiness, vehicle_code
LIMIT 10;

SELECT maint_log_no, vehicle_code, priority, days_in_shop, assigned_mechanics, total_accrued_cost
FROM vw_active_maintenance_jobs;

SELECT trip_code, dept_code, vehicle_code, masked_credit_card, actual_mpg, expected_mpg, audit_status
FROM vw_trip_fuel_audit
LIMIT 6;

-- =============================================================================
-- [SCENE 5] DEMO TRUY VAN NANG CAO (CTE + WINDOW FUNCTIONS + ANTI-JOIN)
-- =============================================================================
-- 5A. Query #3: Xe chay > 50,000 dam nhung qua han bao tri > 6 thang (Correlated NOT EXISTS)
SELECT v.vehicle_code, v.license_plate, vt.category, v.current_odometer,
       MAX(ml.completion_date) AS lan_bao_tri_cuoi,
       DATEDIFF(CURDATE(), MAX(ml.completion_date)) AS so_ngay_chua_bao_tri
FROM vehicle v
JOIN vehicle_type vt ON v.vehicle_type_id = vt.vehicle_type_id
LEFT JOIN maintenance_log ml ON v.vehicle_id = ml.vehicle_id AND ml.log_status = 'COMPLETED'
WHERE v.status <> 'RETIRED' AND v.current_odometer > 50000
  AND NOT EXISTS (
      SELECT 1 FROM maintenance_log m2
       WHERE m2.vehicle_id = v.vehicle_id
         AND m2.log_status IN ('COMPLETED','IN_PROGRESS')
         AND COALESCE(m2.completion_date, m2.initial_entry_date) >= DATE_SUB(CURDATE(), INTERVAL 6 MONTH)
  )
GROUP BY v.vehicle_id, v.vehicle_code, v.license_plate, vt.category, v.current_odometer
ORDER BY v.current_odometer DESC;

-- 5B. Query #10: Xep hang cuong do khai thac xe theo nhom bang RANK() / DENSE_RANK() / SUM() OVER
WITH vehicle_activity AS (
    SELECT vt.category AS vehicle_category, v.vehicle_code, v.license_plate,
           COUNT(tc.trip_id) AS completed_trips,
           COALESCE(SUM(tc.total_miles), 0) AS total_miles_2026
    FROM vehicle v
    JOIN vehicle_type vt ON v.vehicle_type_id = vt.vehicle_type_id
    LEFT JOIN checkout c ON v.vehicle_id = c.vehicle_id
    LEFT JOIN trip_completion tc ON c.checkout_id = tc.checkout_id AND tc.trip_status IN ('COMPLETED','BILLED')
    WHERE v.status <> 'RETIRED'
    GROUP BY vt.category, v.vehicle_id, v.vehicle_code, v.license_plate
)
SELECT
    vehicle_category, vehicle_code, completed_trips, total_miles_2026,
    RANK() OVER (PARTITION BY vehicle_category ORDER BY total_miles_2026 DESC) AS hang_quang_duong,
    DENSE_RANK() OVER (PARTITION BY vehicle_category ORDER BY completed_trips DESC) AS hang_so_chuyen,
    ROUND(total_miles_2026 * 100.0 / NULLIF(SUM(total_miles_2026) OVER (PARTITION BY vehicle_category), 0), 1) AS ty_trong_nhom_pct
FROM vehicle_activity
WHERE total_miles_2026 > 0
ORDER BY vehicle_category, hang_quang_duong;

-- =============================================================================
-- [SCENE 6] DEMO STORED PROCEDURE KIEM TRA QUYEN KIEM DINH & DAT XE
-- =============================================================================
CALL sp_create_vehicle_reservation(
    1, 2, 1, '2026-12-26', '2026-12-27',
    'National Software Engineering Workshop', 'Live YouTube SP1 Demo',
    @demo_res_id, @demo_res_code
);
SELECT @demo_res_id AS ma_id_moi, @demo_res_code AS ma_phieu_dat_xe_moi;

-- =============================================================================
-- [SCENE 7] DEMO ACID TRANSACTION: ROLLBACK CHONG AM KHO (TX #4)
-- =============================================================================
-- Kiem tra ton kho truoc giao dich: part_id = 22 chi con qty_on_hand = 2
SELECT part_id, part_code, part_name, qty_on_hand FROM part WHERE part_id = 22;

-- Co tinh xuat 5 bo (> ton kho 2) cho phieu bao tri dang mo #18 -> KICH HOAT ROLLBACK!
CALL tx_allocate_parts_atomic(18, 'Demo over-allocation rollback test', 14, 1.00, 22, 5, 16, @demo_tx4_rollback);
SELECT @demo_tx4_rollback AS ket_qua_giao_dich_loi;

-- Chung minh ton kho VAN NGUYEN VEN = 2 (khong am kho, khong rac bang maintenance_detail!)
SELECT part_id, part_code, qty_on_hand FROM part WHERE part_id = 22;

-- =============================================================================
-- [SCENE 8] DEMO ACID TRANSACTION: ROLLBACK THO MAY KHONG CO CHUNG CHI vs COMMIT HOP LE (TX #5)
-- =============================================================================
-- Chuan bi: Dat hang muc dang lam cua phieu #19 (VEH-011) sang DONE de demo nghiem thu
UPDATE maintenance_detail SET item_status = 'DONE' WHERE maint_log_id = 19 AND detail_id > 0;

-- 8A. THAT BAI -> ROLLBACK: Tho may thuong emp_id = 11 (has_inspection_auth = FALSE) co ky duyet!
CALL tx_release_maintenance_atomic(19, 11, 'Tho may khong co chung chi co ky duyet', @demo_tx5_fail);
SELECT @demo_tx5_fail AS ket_qua_tho_may_thuong;

-- 8B. THANH CONG -> COMMIT: Tho may kiem dinh emp_id = 10 (has_inspection_auth = TRUE) ky duyet!
CALL tx_release_maintenance_atomic(19, 10, 'Da kiem dinh DPF & Turbo dat chuan - Xuat xuong', @demo_tx5_ok);
SELECT @demo_tx5_ok AS ket_qua_tho_may_kiem_dinh;

-- Xac nhan xe VEH-011 da tro ve AVAILABLE va audit_log da tu dong ghi vet!
SELECT vehicle_code, status, last_maintenance_date FROM vehicle WHERE vehicle_id = 11;
SELECT audit_id, table_name, operation_type, action_summary FROM audit_log ORDER BY audit_id DESC LIMIT 2;

-- Khoi phuc Safe Updates ve mac dinh cua MySQL Workbench sau khi chay xong
SET SQL_SAFE_UPDATES = 1;
