SET SQL_SAFE_UPDATES = 0;
SET NAMES utf8mb4;
SET SESSION block_encryption_mode = 'aes-256-cbc';

-- =============================================================================
-- TINY COLLEGE - MOTOR VEHICLE POOL MANAGEMENT SYSTEM (CASE STUDY 12)
-- Script 07: 5 ACID Transactions (Atomicity, Consistency, Locking, COMMIT & ROLLBACK)
-- Design Highlights:
--   - Explicit START TRANSACTION / COMMIT / ROLLBACK + SAVEPOINT
--   - DECLARE EXIT HANDLER FOR SQLEXCEPTION (automatic atomic rollback on any failure)
--   - SELECT ... FOR UPDATE (pessimistic row-level locking to prevent race conditions,
--     double-booking of vehicles, and negative parts inventory under concurrency)
--   - Both HAPPY-PATH (COMMIT) and FAILURE-PATH (ROLLBACK) executable demonstrations!
-- =============================================================================

USE tiny_college_motor_pool;
SET NAMES utf8mb4;

DROP PROCEDURE IF EXISTS tx_checkout_vehicle_atomic;
DROP PROCEDURE IF EXISTS tx_complete_trip_and_bill_atomic;
DROP PROCEDURE IF EXISTS tx_initiate_maintenance_atomic;
DROP PROCEDURE IF EXISTS tx_allocate_parts_atomic;
DROP PROCEDURE IF EXISTS tx_release_maintenance_atomic;

DELIMITER $$

-- =============================================================================
-- TRANSACTION 1: Atomic Vehicle Checkout (Reservation -> Checkout -> Vehicle -> Trip)
-- Protects against: Double-booking a vehicle or dispatching an IN_MAINTENANCE vehicle.
-- =============================================================================
CREATE PROCEDURE tx_checkout_vehicle_atomic(
    IN  p_reservation_id    INT,
    IN  p_vehicle_id        INT,
    IN  p_dispatcher_emp_id INT,
    IN  p_notes             VARCHAR(255),
    OUT p_tx_outcome        VARCHAR(120)
)
BEGIN
    DECLARE v_res_status   VARCHAR(20);
    DECLARE v_res_vtype    INT;
    DECLARE v_exp_ret      DATE;
    DECLARE v_veh_status   VARCHAR(30);
    DECLARE v_veh_vtype    INT;
    DECLARE v_veh_odo      INT;
    DECLARE v_rate         DECIMAL(10,2);
    DECLARE v_chk_id       INT;
    DECLARE v_err_msg      TEXT DEFAULT '';

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_err_msg = MESSAGE_TEXT;
        ROLLBACK;
        SET p_tx_outcome = CONCAT('ROLLED BACK: ', COALESCE(v_err_msg, 'SQL exception occurred'));
    END;

    SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;
    START TRANSACTION;

    -- Lock Reservation row first (consistent lock ordering prevents deadlocks)
    SELECT reservation_status, vehicle_type_id, expected_return_date
      INTO v_res_status, v_res_vtype, v_exp_ret
      FROM reservation
     WHERE reservation_id = p_reservation_id
       FOR UPDATE;

    IF v_res_status IS NULL OR v_res_status <> 'APPROVED' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Reservation is missing or not in APPROVED status.';
    END IF;

    -- Lock Vehicle row to prevent concurrent checkout race condition
    SELECT v.status, v.vehicle_type_id, v.current_odometer, vt.rate_per_mile
      INTO v_veh_status, v_veh_vtype, v_veh_odo, v_rate
      FROM vehicle v
      JOIN vehicle_type vt ON v.vehicle_type_id = vt.vehicle_type_id
     WHERE v.vehicle_id = p_vehicle_id
       FOR UPDATE;

    IF v_veh_status IS NULL OR v_veh_status <> 'AVAILABLE' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Vehicle is unavailable (currently IN_USE, IN_MAINTENANCE, or RETIRED).';
    END IF;

    IF v_veh_vtype <> v_res_vtype THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Vehicle type mismatch with reservation requirement.';
    END IF;

    -- Step 1: Insert Checkout
    INSERT INTO checkout (
        checkout_code, reservation_id, vehicle_id, dispatcher_emp_id,
        checkout_datetime, expected_return_datetime, fuel_level_out,
        faculty_signed, dispatcher_signed, checkout_notes
    ) VALUES (
        CONCAT('CHK-TX-', p_reservation_id, '-', p_vehicle_id),
        p_reservation_id, p_vehicle_id, p_dispatcher_emp_id,
        NOW(), GREATEST(TIMESTAMP(v_exp_ret, '18:00:00'), DATE_ADD(NOW(), INTERVAL 1 DAY)), 'FULL',
        TRUE, TRUE, p_notes
    );
    SET v_chk_id = LAST_INSERT_ID();

    -- Step 2: Update Reservation status -> FULFILLED
    UPDATE reservation SET reservation_status = 'FULFILLED' WHERE reservation_id = p_reservation_id;

    -- Step 3: Update Vehicle status -> IN_USE
    UPDATE vehicle SET status = 'IN_USE' WHERE vehicle_id = p_vehicle_id;

    -- Step 4: Initialize OPEN Trip Completion Form
    INSERT INTO trip_completion (
        trip_code, checkout_id, start_odometer, applied_rate_per_mile, trip_status
    ) VALUES (
        CONCAT('TRP-TX-', v_chk_id), v_chk_id, v_veh_odo, v_rate, 'OPEN'
    );

    COMMIT;
    SET p_tx_outcome = CONCAT('COMMITTED: Checkout #', v_chk_id, ' completed atomically.');
END$$

-- =============================================================================
-- TRANSACTION 2: Atomic Trip Completion, AES-256 Card Encryption & Dept Billing
-- Protects against: Partial billing, negative mileage (end < start), or budget desync.
-- =============================================================================
CREATE PROCEDURE tx_complete_trip_and_bill_atomic(
    IN  p_trip_id           INT,
    IN  p_end_odometer      INT,
    IN  p_fuel_gallons      DECIMAL(8,2),
    IN  p_fuel_cost         DECIMAL(10,2),
    IN  p_credit_card_plain VARCHAR(30),
    IN  p_passphrase        VARCHAR(128),
    IN  p_complaints        TEXT,
    OUT p_tx_outcome        VARCHAR(150)
)
BEGIN
    DECLARE v_status       VARCHAR(20);
    DECLARE v_start_odo    INT;
    DECLARE v_rate         DECIMAL(10,2);
    DECLARE v_vehicle_id   INT;
    DECLARE v_dept_id      INT;
    DECLARE v_miles        INT;
    DECLARE v_mileage_amt  DECIMAL(12,2);
    DECLARE v_total_amt    DECIMAL(12,2);
    DECLARE v_iv           VARBINARY(16)  DEFAULT NULL;
    DECLARE v_enc          VARBINARY(255) DEFAULT NULL;
    DECLARE v_last4        CHAR(4)        DEFAULT NULL;
    DECLARE v_key          VARBINARY(32);
    DECLARE v_err_msg      TEXT DEFAULT '';

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_err_msg = MESSAGE_TEXT;
        ROLLBACK;
        SET p_tx_outcome = CONCAT('ROLLED BACK: ', COALESCE(v_err_msg, 'SQL exception occurred'));
    END;

    SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;
    START TRANSACTION;

    -- Lock trip_completion row
    SELECT tc.trip_status, tc.start_odometer, tc.applied_rate_per_mile, c.vehicle_id, r.billing_dept_id
      INTO v_status, v_start_odo, v_rate, v_vehicle_id, v_dept_id
      FROM trip_completion tc
      JOIN checkout    c ON tc.checkout_id = c.checkout_id
      JOIN reservation r ON c.reservation_id = r.reservation_id
     WHERE tc.trip_id = p_trip_id
       FOR UPDATE;

    IF v_status IS NULL OR v_status <> 'OPEN' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Trip not found or already closed.';
    END IF;

    -- Strict odometer consistency check
    IF p_end_odometer IS NULL OR p_end_odometer < v_start_odo THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Odometer integrity failure: end_odometer < start_odometer.';
    END IF;

    -- Lock vehicle & department rows for atomic update
    SELECT vehicle_id INTO v_vehicle_id FROM vehicle    WHERE vehicle_id = v_vehicle_id FOR UPDATE;
    SELECT dept_id    INTO v_dept_id    FROM department WHERE dept_id    = v_dept_id    FOR UPDATE;

    IF COALESCE(p_fuel_gallons, 0.00) > 0.00 THEN
        SET SESSION block_encryption_mode = 'aes-256-cbc';
        SET v_key  = UNHEX(SHA2(p_passphrase, 256));
        SET v_iv   = RANDOM_BYTES(16);
        SET v_enc  = AES_ENCRYPT(TRIM(p_credit_card_plain), v_key, v_iv);
        SET v_last4 = RIGHT(REPLACE(REPLACE(TRIM(p_credit_card_plain), '-', ''), ' ', ''), 4);
    END IF;

    SET v_miles       = p_end_odometer - v_start_odo;
    SET v_mileage_amt = ROUND(v_miles * v_rate, 2);
    SET v_total_amt   = v_mileage_amt + COALESCE(p_fuel_cost, 0.00);

    -- Step 1: Close Trip Completion with encrypted fuel card
    UPDATE trip_completion
       SET return_datetime        = NOW(),
           end_odometer           = p_end_odometer,
           fuel_gallons_purchased = COALESCE(p_fuel_gallons, 0.00),
           fuel_cost              = COALESCE(p_fuel_cost, 0.00),
           credit_card_enc        = v_enc,
           credit_card_iv         = v_iv,
           credit_card_last4      = v_last4,
           receipt_attached       = IF(COALESCE(p_fuel_gallons, 0.00) > 0.00, TRUE, FALSE),
           maintenance_complaints = NULLIF(TRIM(p_complaints), ''),
           trip_status            = 'BILLED'
     WHERE trip_id = p_trip_id;

    SAVEPOINT sp_after_trip_update;

    -- Step 2: Update Vehicle odometer & status
    UPDATE vehicle
       SET current_odometer = GREATEST(current_odometer, p_end_odometer),
           status           = IF(p_complaints IS NOT NULL AND CHAR_LENGTH(TRIM(p_complaints)) > 0,
                                 'MAINTENANCE_REQUIRED', 'AVAILABLE')
     WHERE vehicle_id = v_vehicle_id;

    -- Step 3: Post Departmental Billing Invoice & Update Department Budget Used
    INSERT INTO department_billing (
        billing_code, trip_id, dept_id, cost_share_pct, billing_date,
        billed_mileage_amount, billed_fuel_amount, payment_status, notes
    ) VALUES (
        CONCAT('BIL-TX-', p_trip_id), p_trip_id, v_dept_id, 100.00, CURDATE(),
        v_mileage_amt, COALESCE(p_fuel_cost, 0.00), 'POSTED',
        'Posted atomically via tx_complete_trip_and_bill_atomic'
    );

    UPDATE department
       SET budget_used = budget_used + v_total_amt
     WHERE dept_id = v_dept_id;

    COMMIT;
    SET p_tx_outcome = CONCAT('COMMITTED: Trip #', p_trip_id, ' billed $', v_total_amt, ' (', v_miles, ' mi).');
END$$

-- =============================================================================
-- TRANSACTION 3: Atomic Maintenance Initiation (Log + Vehicle Status + Initial Detail)
-- Protects against: Orphaned maintenance logs or vehicles remaining AVAILABLE while in shop.
-- =============================================================================
CREATE PROCEDURE tx_initiate_maintenance_atomic(
    IN  p_vehicle_id          INT,
    IN  p_triggered_trip_id   INT,
    IN  p_prelim_desc         VARCHAR(255),
    IN  p_maint_type          ENUM('PREVENTIVE','CORRECTIVE','INSPECTION','EMERGENCY'),
    IN  p_priority            ENUM('LOW','MEDIUM','HIGH','CRITICAL'),
    IN  p_initial_work_desc   VARCHAR(255),
    IN  p_mechanic_emp_id     INT,
    IN  p_est_hours           DECIMAL(6,2),
    OUT p_tx_outcome          VARCHAR(150)
)
BEGIN
    DECLARE v_veh_status VARCHAR(30);
    DECLARE v_labor_rate DECIMAL(8,2);
    DECLARE v_log_id     INT;
    DECLARE v_next_seq   INT;
    DECLARE v_err_msg    TEXT DEFAULT '';

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_err_msg = MESSAGE_TEXT;
        ROLLBACK;
        SET p_tx_outcome = CONCAT('ROLLED BACK: ', COALESCE(v_err_msg, 'SQL exception occurred'));
    END;

    SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;
    START TRANSACTION;

    -- Lock vehicle row
    SELECT status INTO v_veh_status FROM vehicle WHERE vehicle_id = p_vehicle_id FOR UPDATE;
    IF v_veh_status IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Vehicle does not exist.';
    END IF;
    IF v_veh_status IN ('IN_USE', 'IN_MAINTENANCE', 'RETIRED') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Vehicle cannot enter maintenance (currently IN_USE, already IN_MAINTENANCE, or RETIRED).';
    END IF;

    SELECT hourly_labor_rate INTO v_labor_rate FROM tfbs_employee WHERE emp_id = p_mechanic_emp_id;
    IF v_labor_rate IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Assigned mechanic employee not found.';
    END IF;

    SELECT COALESCE(MAX(maint_log_id), 0) + 1 INTO v_next_seq FROM maintenance_log;

    -- Step 1: Create Maintenance Log
    INSERT INTO maintenance_log (
        maint_log_no, vehicle_id, triggered_by_trip_id, initial_entry_date,
        preliminary_description, maintenance_type, priority, log_status
    ) VALUES (
        CONCAT('ML-TX-', YEAR(CURDATE()), '-', LPAD(v_next_seq, 4, '0')),
        p_vehicle_id, p_triggered_trip_id, CURDATE(),
        p_prelim_desc, p_maint_type, p_priority, 'IN_PROGRESS'
    );
    SET v_log_id = LAST_INSERT_ID();

    -- Step 2: Transition Vehicle -> IN_MAINTENANCE
    UPDATE vehicle SET status = 'IN_MAINTENANCE' WHERE vehicle_id = p_vehicle_id;

    -- Step 3: Create initial Maintenance Detail line item (trigger validates mechanic role!)
    INSERT INTO maintenance_detail (
        maint_log_id, line_no, work_description, mechanic_emp_id,
        work_date, labor_hours, labor_rate, item_status
    ) VALUES (
        v_log_id, 1, p_initial_work_desc, p_mechanic_emp_id,
        CURDATE(), p_est_hours, v_labor_rate, 'IN_PROGRESS'
    );

    COMMIT;
    SET p_tx_outcome = CONCAT('COMMITTED: Maintenance Log #', v_log_id, ' opened & vehicle locked in shop.');
END$$

-- =============================================================================
-- TRANSACTION 4: Atomic Spare Parts Allocation & Inventory Deduction
-- Protects against: Negative warehouse stock (race condition via FOR UPDATE lock).
-- =============================================================================
CREATE PROCEDURE tx_allocate_parts_atomic(
    IN  p_maint_log_id    INT,
    IN  p_work_desc       VARCHAR(255),
    IN  p_mechanic_emp_id INT,
    IN  p_labor_hours     DECIMAL(6,2),
    IN  p_part_id         INT,
    IN  p_qty_requested   INT,
    IN  p_issuer_emp_id   INT,
    OUT p_tx_outcome      VARCHAR(150)
)
BEGIN
    DECLARE v_stock_before INT;
    DECLARE v_unit_cost    DECIMAL(10,2);
    DECLARE v_labor_rate   DECIMAL(8,2);
    DECLARE v_next_line    INT;
    DECLARE v_detail_id    INT;
    DECLARE v_next_pu      INT;
    DECLARE v_log_entry_dt DATE;
    DECLARE v_eff_date     DATE;
    DECLARE v_err_msg      TEXT DEFAULT '';

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_err_msg = MESSAGE_TEXT;
        ROLLBACK;
        SET p_tx_outcome = CONCAT('ROLLED BACK: ', COALESCE(v_err_msg, 'SQL exception occurred'));
    END;

    SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;
    START TRANSACTION;

    -- Lock Part inventory row to prevent concurrent over-allocation
    SELECT qty_on_hand, unit_cost
      INTO v_stock_before, v_unit_cost
      FROM part
     WHERE part_id = p_part_id
       FOR UPDATE;

    IF v_stock_before IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Requested spare part not found.';
    END IF;

    SELECT hourly_labor_rate INTO v_labor_rate FROM tfbs_employee WHERE emp_id = p_mechanic_emp_id;
    SELECT initial_entry_date INTO v_log_entry_dt FROM maintenance_log WHERE maint_log_id = p_maint_log_id;
    SET v_eff_date = GREATEST(CURDATE(), COALESCE(v_log_entry_dt, CURDATE()));
    SELECT COALESCE(MAX(line_no), 0) + 1 INTO v_next_line FROM maintenance_detail WHERE maint_log_id = p_maint_log_id;

    -- Step 1: Add maintenance_detail work item
    INSERT INTO maintenance_detail (
        maint_log_id, line_no, work_description, mechanic_emp_id,
        work_date, labor_hours, labor_rate, item_status
    ) VALUES (
        p_maint_log_id, v_next_line, p_work_desc, p_mechanic_emp_id,
        v_eff_date, p_labor_hours, v_labor_rate, 'DONE'
    );
    SET v_detail_id = LAST_INSERT_ID();

    -- Step 2: Check post-deduction inventory (MUST NOT drop below 0!)
    IF (v_stock_before - p_qty_requested) < 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Insufficient stock: deduction would cause negative inventory (qty_on_hand < 0).';
    END IF;

    -- Step 3: Record parts_usage form & deduct stock
    SELECT COALESCE(MAX(usage_id), 0) + 1 INTO v_next_pu FROM parts_usage;
    INSERT INTO parts_usage (
        usage_form_no, detail_id, part_id, issued_by_emp_id,
        qty_used, unit_cost_at_issue, issued_date, notes
    ) VALUES (
        CONCAT('PU-TX-', YEAR(CURDATE()), '-', LPAD(v_next_pu, 4, '0')),
        v_detail_id, p_part_id, p_issuer_emp_id,
        p_qty_requested, v_unit_cost, CURDATE(), 'Atomic allocation via tx_allocate_parts_atomic'
    );

    UPDATE part
       SET qty_on_hand = qty_on_hand - p_qty_requested
     WHERE part_id = p_part_id;

    COMMIT;
    SET p_tx_outcome = CONCAT('COMMITTED: Issued qty=', p_qty_requested, '; new stock=', (v_stock_before - p_qty_requested));
END$$

-- =============================================================================
-- TRANSACTION 5: Atomic Maintenance Sign-Off & Vehicle Release
-- Protects against: Unauthorized sign-off by non-certified mechanic or half-closed logs.
-- =============================================================================
CREATE PROCEDURE tx_release_maintenance_atomic(
    IN  p_maint_log_id     INT,
    IN  p_inspector_emp_id INT,
    IN  p_release_notes    VARCHAR(255),
    OUT p_tx_outcome       VARCHAR(150)
)
BEGIN
    DECLARE v_has_auth     BOOLEAN DEFAULT FALSE;
    DECLARE v_emp_active   BOOLEAN DEFAULT FALSE;
    DECLARE v_log_status   VARCHAR(20);
    DECLARE v_log_entry_dt DATE;
    DECLARE v_release_dt   DATE;
    DECLARE v_vehicle_id   INT;
    DECLARE v_open_items   INT DEFAULT 0;
    DECLARE v_err_msg      TEXT DEFAULT '';

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_err_msg = MESSAGE_TEXT;
        ROLLBACK;
        SET p_tx_outcome = CONCAT('ROLLED BACK: ', COALESCE(v_err_msg, 'SQL exception occurred'));
    END;

    SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;
    START TRANSACTION;

    -- Lock Maintenance Log
    SELECT log_status, vehicle_id, initial_entry_date
      INTO v_log_status, v_vehicle_id, v_log_entry_dt
      FROM maintenance_log
     WHERE maint_log_id = p_maint_log_id
       FOR UPDATE;

    IF v_log_status IS NULL OR v_log_status NOT IN ('OPEN', 'IN_PROGRESS') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Maintenance log not found or already finalized.';
    END IF;
    SET v_release_dt = GREATEST(CURDATE(), v_log_entry_dt);

    -- Lock Vehicle
    SELECT vehicle_id INTO v_vehicle_id FROM vehicle WHERE vehicle_id = v_vehicle_id FOR UPDATE;

    -- Validate Inspector Authorization
    SELECT has_inspection_auth, is_active
      INTO v_has_auth, v_emp_active
      FROM tfbs_employee
     WHERE emp_id = p_inspector_emp_id;

    IF v_has_auth IS NULL OR v_has_auth = FALSE OR v_emp_active = FALSE THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'UNAUTHORIZED SIGN-OFF: Mechanic lacks inspection authorization (has_inspection_auth = FALSE).';
    END IF;

    -- Ensure all work details are DONE
    SELECT COUNT(*) INTO v_open_items
      FROM maintenance_detail
     WHERE maint_log_id = p_maint_log_id
       AND item_status <> 'DONE';

    IF v_open_items > 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Cannot release vehicle: unfinished maintenance detail items remain.';
    END IF;

    -- Step 1: Close Maintenance Log
    UPDATE maintenance_log
       SET log_status       = 'COMPLETED',
           completion_date  = v_release_dt,
           inspector_emp_id = p_inspector_emp_id,
           release_notes    = p_release_notes
     WHERE maint_log_id = p_maint_log_id;

    -- Step 2: Restore Vehicle to AVAILABLE
    UPDATE vehicle
       SET status                = 'AVAILABLE',
           last_maintenance_date = v_release_dt
     WHERE vehicle_id = v_vehicle_id;

    COMMIT;
    SET p_tx_outcome = CONCAT('COMMITTED: Log #', p_maint_log_id, ' signed off & Vehicle #', v_vehicle_id, ' restored to AVAILABLE.');
END$$

DELIMITER ;

-- =============================================================================
-- RBAC EXECUTE GRANTS ON TRANSACTION PROCEDURES
-- =============================================================================
GRANT EXECUTE ON PROCEDURE tiny_college_motor_pool.tx_checkout_vehicle_atomic       TO 'role_tfbs_dispatcher';
GRANT EXECUTE ON PROCEDURE tiny_college_motor_pool.tx_complete_trip_and_bill_atomic TO 'role_tfbs_dispatcher';
GRANT EXECUTE ON PROCEDURE tiny_college_motor_pool.tx_initiate_maintenance_atomic   TO 'role_tfbs_mechanic';
GRANT EXECUTE ON PROCEDURE tiny_college_motor_pool.tx_allocate_parts_atomic         TO 'role_tfbs_mechanic';
GRANT EXECUTE ON PROCEDURE tiny_college_motor_pool.tx_release_maintenance_atomic    TO 'role_tfbs_mechanic';
FLUSH PRIVILEGES;

-- =============================================================================
-- EXECUTABLE ACID DEMONSTRATIONS: ROLLBACK (FAILURE) vs COMMIT (SUCCESS)
-- =============================================================================

-- ---- DEMO 1: Checkout Transaction ----
-- 1A. FAILURE -> ROLLBACK: Attempt to check out Reservation #29 with Vehicle #11 (currently IN_MAINTENANCE!)
CALL tx_checkout_vehicle_atomic(29, 11, 2, 'Should rollback - vehicle in shop', @tx1_fail);
SELECT @tx1_fail AS tx1_rollback_demo;
-- 1B. SUCCESS -> COMMIT: Check out Reservation #29 with Vehicle #3 (AVAILABLE Camry Hybrid, matching type 3!)
CALL tx_checkout_vehicle_atomic(29, 3, 2, 'Atomic checkout test success', @tx1_ok);
SELECT @tx1_ok AS tx1_commit_demo;

-- ---- DEMO 2: Trip Completion & Billing Transaction ----
-- 2A. FAILURE -> ROLLBACK: Trip #23 (start_odometer=48900), supply invalid end_odometer=48500 (< start!)
CALL tx_complete_trip_and_bill_atomic(23, 48500, 0.00, 0.00, NULL, NULL, NULL, @tx2_fail);
SELECT @tx2_fail AS tx2_rollback_demo;
-- 2B. SUCCESS -> COMMIT: Trip #23 valid end_odometer=49280 with encrypted fuel card
CALL tx_complete_trip_and_bill_atomic(
    23, 49280, 15.00, 57.00,
    '4532-8910-4412-9023', 'TinyCollege#TFBS_AES256_MasterKey_2026!',
    NULL, @tx2_ok
);
SELECT @tx2_ok AS tx2_commit_demo;

-- ---- DEMO 3: Initiate Maintenance Transaction ----
-- 3A. FAILURE -> ROLLBACK: Attempt to assign Dispatcher emp_id=1 (not a mechanic!) to vehicle #9
CALL tx_initiate_maintenance_atomic(
    9, 19, 'Rear brake grinding repair from TRP-0019', 'CORRECTIVE', 'CRITICAL',
    'Inspect rear brake pads and rotors', 1, 2.00, @tx3_fail
);
SELECT @tx3_fail AS tx3_rollback_demo;
-- 3B. SUCCESS -> COMMIT: Valid Mechanic emp_id=6 takes Vehicle #9 (MAINTENANCE_REQUIRED -> IN_MAINTENANCE)
CALL tx_initiate_maintenance_atomic(
    9, 19, 'Rear brake grinding repair from TRP-0019', 'CORRECTIVE', 'CRITICAL',
    'Replace rear brake pads and inspect calipers', 6, 2.50, @tx3_ok
);
SELECT @tx3_ok AS tx3_commit_demo;

-- ---- DEMO 4: Parts Allocation Transaction ----
-- 4A. FAILURE -> ROLLBACK: Part #22 has qty_on_hand=2; requesting qty=5 triggers atomic ROLLBACK!
CALL tx_allocate_parts_atomic(
    21, 'Attempt over-allocation of DPF kit', 11, 1.00, 22, 5, 16, @tx4_fail
);
SELECT @tx4_fail AS tx4_rollback_demo;
-- 4B. SUCCESS -> COMMIT: Allocate 4 quarts Synthetic ATF (part_id=20, stock=50) to Log #21
CALL tx_allocate_parts_atomic(
    21, 'Complete ATF drain, cooler fitting seal & refill', 11, 1.50, 20, 4, 16, @tx4_ok
);
SELECT @tx4_ok AS tx4_commit_demo;

-- ---- DEMO 5: Maintenance Release Transaction ----
-- Mark pending detail item #32 on Log #21 as DONE first so we isolate the inspector auth test
UPDATE maintenance_detail SET item_status = 'DONE' WHERE detail_id = 32;
-- 5A. FAILURE -> ROLLBACK: Uncertified mechanic emp_id=11 (has_inspection_auth=FALSE) attempts sign-off!
CALL tx_release_maintenance_atomic(21, 11, 'Unauthorized sign-off attempt', @tx5_fail);
SELECT @tx5_fail AS tx5_rollback_demo;
-- 5B. SUCCESS -> COMMIT: Certified mechanic emp_id=8 (Sandra Keller, has_inspection_auth=TRUE) signs off Log #21!
CALL tx_release_maintenance_atomic(21, 8, 'Transmission leak verified repaired on 15-mile road test', @tx5_ok);
SELECT @tx5_ok AS tx5_commit_demo;

-- Final Verification Snapshot of Modified Entities
SELECT vehicle_code, status, current_odometer, last_maintenance_date
  FROM vehicle WHERE vehicle_id IN (2, 3, 7, 9, 16, 18, 22) ORDER BY vehicle_id;
SELECT part_code, qty_on_hand FROM part WHERE part_id IN (4, 20, 22);
SELECT * FROM audit_log ORDER BY audit_id DESC LIMIT 10;

-- Khoi phuc Safe Updates ve mac dinh cua MySQL Workbench sau khi chay xong
SET SQL_SAFE_UPDATES = 1;
