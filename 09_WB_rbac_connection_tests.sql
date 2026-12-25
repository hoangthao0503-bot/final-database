-- =============================================================================
-- TINY COLLEGE - MOTOR VEHICLE POOL MANAGEMENT SYSTEM (CASE STUDY 12)
-- Script 09 (MySQL Workbench): KIEM THU PHAN QUYEN RBAC TRUC QUAN THEO TUNG USER
-- =============================================================================
-- PHAN 1: DANG NHAP BANG TAI KHOAN 'tfbs_dispatcher'
--   Username: tfbs_dispatcher
--   Password: Disp#TFBS_2026!Secur3
-- =============================================================================
USE tiny_college_motor_pool;

-- [TEST 1A - KY VONG: THANH CONG] Xem trang thai doi xe san sang dieu phoi
SELECT * FROM vw_vehicle_availability_status LIMIT 8;

-- [TEST 1B - KY VONG: THANH CONG] Xem bao cao nhien lieu voi the tin dung DA CHE an toan
SELECT trip_code, faculty_driver, masked_credit_card, actual_mpg, audit_status
  FROM vw_trip_fuel_audit
 LIMIT 5;

-- [TEST 1C - KY VONG: BI CHAN - ERROR 1143!] Co tinh doc cot ma hoa the tin dung
-- Ket qua mong doi: Error Code: 1143. SELECT command denied to user 'tfbs_dispatcher'@'localhost' for column 'credit_card_enc'
SELECT trip_code, credit_card_enc, credit_card_iv
  FROM trip_completion
 LIMIT 3;

-- [TEST 1D - KY VONG: BI CHAN - ERROR 1142!] Co tinh xoa lich su dat xe (Khong co quyen DELETE)
-- Ket qua mong doi: Error Code: 1142. DELETE command denied to user 'tfbs_dispatcher'@'localhost' for table 'reservation'
DELETE FROM reservation WHERE reservation_id = 30;

-- [TEST 1E - KY VONG: BI CHAN - ERROR 1142!] Co tinh chen truc tiep hoa don (da bi REVOKE INSERT)
-- Ket qua mong doi: Error Code: 1142. INSERT command denied to user 'tfbs_dispatcher'@'localhost' for table 'department_billing'
INSERT INTO department_billing (billing_code, trip_id, dept_id, billing_date, billed_mileage_amount)
VALUES ('FAKE-001', 1, 1, CURDATE(), 1.00);


-- =============================================================================
-- PHAN 2: DANG NHAP BANG TAI KHOAN 'tfbs_mechanic'
--   Username: tfbs_mechanic
--   Password: Mech#TFBS_2026!Sh0p99
-- =============================================================================
USE tiny_college_motor_pool;

-- [TEST 2A - KY VONG: THANH CONG] Xem danh sach xe dang nam xuong bao tri
SELECT * FROM vw_active_maintenance_jobs;

-- [TEST 2B - KY VONG: THANH CONG] Xem bao cao ton kho phu tung & canh bao dat hang
SELECT part_code, part_name, qty_on_hand, reorder_level, stock_alert
  FROM vw_parts_consumption_report
 ORDER BY qty_on_hand ASC
 LIMIT 8;

-- [TEST 2C - KY VONG: BI CHAN - ERROR 1142!] Tho may KHONG duoc xem so cong no tai chinh Khoa
-- Ket qua mong doi: Error Code: 1142. SELECT command denied to user 'tfbs_mechanic'@'localhost' for table 'department_billing'
SELECT * FROM department_billing LIMIT 5;

-- [TEST 2D - KY VONG: BI CHAN - ERROR 1143!] Tho may KHONG duoc xem cot the tin dung tren chuyen di
SELECT trip_code, credit_card_enc FROM trip_completion LIMIT 3;


-- =============================================================================
-- PHAN 3: DANG NHAP BANG TAI KHOAN 'dept_accountant'
--   Username: dept_accountant
--   Password: Acct#TFBS_2026!Aud1t7
-- =============================================================================
USE tiny_college_motor_pool;

-- [TEST 3A - KY VONG: THANH CONG] Ke toan xem bang tong hop chi phi & ngan sach tung Khoa
SELECT dept_code, dept_name, total_billed_trips, grand_total_billed, remaining_budget, budget_utilization_pct
  FROM vw_department_billing_summary
 ORDER BY grand_total_billed DESC
 LIMIT 8;

-- [TEST 3B - KY VONG: THANH CONG] Ke toan kiem toan nhien lieu (chi thay 4 so cuoi the)
SELECT trip_code, dept_code, masked_credit_card, fuel_cost, audit_status
  FROM vw_trip_fuel_audit
 LIMIT 6;

-- [TEST 3C - KY VONG: BI CHAN - ERROR 1142!] Ke toan chi doc (Read-Only), cam sua du lieu ngan sach!
-- Ket qua mong doi: Error Code: 1142. UPDATE command denied to user 'dept_accountant'@'localhost' for table 'department'
UPDATE department SET annual_transport_budget = 999999.00 WHERE dept_id = 1;

-- [TEST 3D - KY VONG: BI CHAN - ERROR 1143!] Ke toan KHONG duoc xem ban ma the tin dung
SELECT trip_code, credit_card_enc FROM trip_completion LIMIT 3;


-- =============================================================================
-- PHAN 4: DANG NHAP BANG TAI KHOAN 'tfbs_admin'
--   Username: tfbs_admin
--   Password: Admin#TFBS_2026!Str0ng
-- =============================================================================
USE tiny_college_motor_pool;

-- [TEST 4A - KY VONG: THANH CONG] Duy nhat Admin duoc chay giai ma co kiem toan
CALL sp_decrypt_fuel_card_audited(
    1,
    'TinyCollege#TFBS_AES256_MasterKey_2026!',
    'Admin RBAC verification inside MySQL Workbench',
    @admin_plain_card
);
SELECT @admin_plain_card AS giai_ma_thanh_cong_boi_admin;

-- Xem vet giai ma vua duoc ghi tu dong vao audit_log:
SELECT * FROM audit_log ORDER BY audit_id DESC LIMIT 3;
