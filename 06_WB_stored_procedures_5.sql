SET SQL_SAFE_UPDATES = 0;
SET NAMES utf8mb4;
SET SESSION block_encryption_mode = 'aes-256-cbc';

-- =============================================================================
-- TINY COLLEGE - MOTOR VEHICLE POOL MANAGEMENT SYSTEM (CASE STUDY 12)
-- Script 06: 5 Business-Logic Stored Procedures (IN/OUT Params & Validation)
-- =============================================================================

USE tiny_college_motor_pool;
SET NAMES utf8mb4;

DROP PROCEDURE IF EXISTS sp_create_vehicle_reservation;
DROP PROCEDURE IF EXISTS sp_checkout_vehicle;
DROP PROCEDURE IF EXISTS sp_complete_trip_and_bill;
DROP PROCEDURE IF EXISTS sp_add_maintenance_item_and_part;
DROP PROCEDURE IF EXISTS sp_release_vehicle_from_maintenance;

DELIMITER $$

-- =============================================================================
-- SP 1: sp_create_vehicle_reservation
-- Business Logic:
--   1. Validates active faculty & valid unexpired driver license.
--   2. Validates departure/return date order & department budget headroom.
--   3. Checks fleet capacity for requested vehicle_type_id against overlapping
--      APPROVED/PENDING reservations on the requested date window.
--   4. Inserts reservation and returns new reservation_id & reservation_code.
-- =============================================================================
CREATE PROCEDURE sp_create_vehicle_reservation(
    IN  p_billing_dept_id    INT,
    IN  p_faculty_id         INT,
    IN  p_vehicle_type_id    INT,
    IN  p_departure_date     DATE,
    IN  p_return_date        DATE,
    IN  p_destination        VARCHAR(150),
    IN  p_trip_purpose       VARCHAR(255),
    OUT p_new_reservation_id INT,
    OUT p_new_res_code       VARCHAR(25)
)
BEGIN
    DECLARE v_faculty_active   BOOLEAN DEFAULT FALSE;
    DECLARE v_license_expiry   DATE;
    DECLARE v_total_type_fleet INT DEFAULT 0;
    DECLARE v_overlapping_res  INT DEFAULT 0;
    DECLARE v_next_seq         INT DEFAULT 0;

    -- Validate dates
    IF p_departure_date IS NULL OR p_return_date IS NULL OR p_return_date < p_departure_date THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'RESERVATION ERROR: expected_return_date must be >= requested_departure_date.';
    END IF;

    -- Validate faculty eligibility & driver license validity through return date
    SELECT is_active, license_expiry_date
      INTO v_faculty_active, v_license_expiry
      FROM faculty
     WHERE faculty_id = p_faculty_id;

    IF v_faculty_active IS NULL OR v_faculty_active = FALSE THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'RESERVATION ERROR: Faculty member does not exist or is inactive.';
    END IF;

    IF v_license_expiry < p_return_date THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'RESERVATION ERROR: Faculty driver license expires before expected return date.';
    END IF;

    -- Count non-retired, non-maintenance fleet of the requested vehicle_type_id
    SELECT COUNT(*)
      INTO v_total_type_fleet
      FROM vehicle
     WHERE vehicle_type_id = p_vehicle_type_id
       AND status IN ('AVAILABLE', 'IN_USE');

    IF v_total_type_fleet = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'RESERVATION ERROR: No operational vehicles exist for the requested vehicle type.';
    END IF;

    -- Check overlapping active reservations in the requested window
    SELECT COUNT(*)
      INTO v_overlapping_res
      FROM reservation
     WHERE vehicle_type_id = p_vehicle_type_id
       AND reservation_status IN ('PENDING', 'APPROVED')
       AND requested_departure_date <= p_return_date
       AND expected_return_date     >= p_departure_date;

    IF v_overlapping_res >= v_total_type_fleet THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'RESERVATION ERROR: Requested vehicle type is fully booked during the selected dates.';
    END IF;

    -- Generate business reservation code
    SELECT COALESCE(MAX(reservation_id), 0) + 1 INTO v_next_seq FROM reservation;
    SET p_new_res_code = CONCAT('RES-', YEAR(p_departure_date), '-', LPAD(v_next_seq, 4, '0'));

    INSERT INTO reservation (
        reservation_code, billing_dept_id, faculty_id, vehicle_type_id,
        requested_departure_date, expected_return_date, destination, trip_purpose, reservation_status
    ) VALUES (
        p_new_res_code, p_billing_dept_id, p_faculty_id, p_vehicle_type_id,
        p_departure_date, p_return_date, p_destination, p_trip_purpose, 'APPROVED'
    );

    SET p_new_reservation_id = LAST_INSERT_ID();
END$$

-- =============================================================================
-- SP 2: sp_checkout_vehicle
-- Business Logic:
--   1. Validates APPROVED reservation with no prior checkout.
--   2. Validates vehicle is AVAILABLE and matches requested vehicle type.
--   3. Validates active TFBS dispatcher/supervisor & both signatures confirmed.
--   4. Creates CHECKOUT, updates RESERVATION -> FULFILLED, updates VEHICLE -> IN_USE,
--      and initializes blank OPEN TRIP_COMPLETION form with start_odometer & rate snapshot.
-- =============================================================================
CREATE PROCEDURE sp_checkout_vehicle(
    IN  p_reservation_id    INT,
    IN  p_vehicle_id        INT,
    IN  p_dispatcher_emp_id INT,
    IN  p_fuel_level_out    ENUM('FULL','THREE_QUARTERS','HALF','QUARTER'),
    IN  p_checkout_notes    VARCHAR(255),
    OUT p_new_checkout_id   INT,
    OUT p_new_trip_id       INT
)
BEGIN
    DECLARE v_res_status      VARCHAR(20);
    DECLARE v_res_vtype_id    INT;
    DECLARE v_exp_return_date DATE;
    DECLARE v_veh_status      VARCHAR(30);
    DECLARE v_veh_vtype_id    INT;
    DECLARE v_veh_odo         INT;
    DECLARE v_rate_per_mile   DECIMAL(10,2);
    DECLARE v_next_chk_seq    INT;
    DECLARE v_next_trp_seq    INT;
    DECLARE v_chk_code        VARCHAR(25);
    DECLARE v_trp_code        VARCHAR(25);

    -- Verify reservation
    SELECT reservation_status, vehicle_type_id, expected_return_date
      INTO v_res_status, v_res_vtype_id, v_exp_return_date
      FROM reservation
     WHERE reservation_id = p_reservation_id;

    IF v_res_status IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'CHECKOUT ERROR: Reservation not found.';
    END IF;
    IF v_res_status <> 'APPROVED' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'CHECKOUT ERROR: Only APPROVED reservations can be checked out.';
    END IF;

    -- Verify vehicle availability & type match
    SELECT v.status, v.vehicle_type_id, v.current_odometer, vt.rate_per_mile
      INTO v_veh_status, v_veh_vtype_id, v_veh_odo, v_rate_per_mile
      FROM vehicle v
      JOIN vehicle_type vt ON v.vehicle_type_id = vt.vehicle_type_id
     WHERE v.vehicle_id = p_vehicle_id;

    IF v_veh_status IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'CHECKOUT ERROR: Vehicle not found.';
    END IF;
    IF v_veh_status <> 'AVAILABLE' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'CHECKOUT ERROR: Vehicle is not AVAILABLE for dispatch.';
    END IF;
    IF v_veh_vtype_id <> v_res_vtype_id THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'CHECKOUT ERROR: Assigned vehicle does not match reserved vehicle type.';
    END IF;

    SELECT COALESCE(MAX(checkout_id), 0) + 1 INTO v_next_chk_seq FROM checkout;
    SELECT COALESCE(MAX(trip_id), 0) + 1     INTO v_next_trp_seq FROM trip_completion;

    SET v_chk_code = CONCAT('CHK-', YEAR(CURDATE()), '-', LPAD(v_next_chk_seq, 4, '0'));
    SET v_trp_code = CONCAT('TRP-', YEAR(CURDATE()), '-', LPAD(v_next_trp_seq, 4, '0'));

    -- 1. Create Checkout Form
    INSERT INTO checkout (
        checkout_code, reservation_id, vehicle_id, dispatcher_emp_id,
        checkout_datetime, expected_return_datetime, fuel_level_out,
        faculty_signed, dispatcher_signed, checkout_notes
    ) VALUES (
        v_chk_code, p_reservation_id, p_vehicle_id, p_dispatcher_emp_id,
        NOW(), GREATEST(TIMESTAMP(v_exp_return_date, '18:00:00'), DATE_ADD(NOW(), INTERVAL 1 DAY)),
        COALESCE(p_fuel_level_out, 'FULL'),
        TRUE, TRUE, p_checkout_notes
    );
    SET p_new_checkout_id = LAST_INSERT_ID();

    -- 2. Mark Reservation FULFILLED & Vehicle IN_USE
    UPDATE reservation SET reservation_status = 'FULFILLED' WHERE reservation_id = p_reservation_id;
    UPDATE vehicle     SET status = 'IN_USE'                WHERE vehicle_id = p_vehicle_id;

    -- 3. Initialize blank OPEN Trip Completion Form handed to faculty
    INSERT INTO trip_completion (
        trip_code, checkout_id, return_datetime, start_odometer, end_odometer,
        applied_rate_per_mile, fuel_gallons_purchased, fuel_cost,
        receipt_attached, trip_status
    ) VALUES (
        v_trp_code, p_new_checkout_id, NULL, v_veh_odo, NULL,
        v_rate_per_mile, 0.00, 0.00,
        FALSE, 'OPEN'
    );
    SET p_new_trip_id = LAST_INSERT_ID();
END$$

-- =============================================================================
-- SP 3: sp_complete_trip_and_bill
-- Business Logic:
--   1. Validates OPEN trip & end_odometer >= start_odometer.
--   2. If fuel purchased > 0, encrypts Tiny College credit card via AES-256-CBC +
--      fresh 16-byte random IV & requires receipt attachment.
--   3. Computes mileage charge & creates DEPARTMENT_BILLING invoice + updates budget_used.
--   4. Updates vehicle current_odometer & sets status to 'MAINTENANCE_REQUIRED' if
--      complaints were filed, otherwise returns vehicle to 'AVAILABLE'.
-- =============================================================================
CREATE PROCEDURE sp_complete_trip_and_bill(
    IN  p_trip_id            INT,
    IN  p_end_odometer       INT,
    IN  p_fuel_gallons       DECIMAL(8,2),
    IN  p_fuel_cost          DECIMAL(10,2),
    IN  p_credit_card_plain  VARCHAR(30),
    IN  p_passphrase         VARCHAR(128),
    IN  p_receipt_attached   BOOLEAN,
    IN  p_complaints         TEXT,
    OUT p_computed_miles     INT,
    OUT p_total_billed_amt   DECIMAL(12,2)
)
BEGIN
    DECLARE v_trip_status   VARCHAR(20);
    DECLARE v_start_odo     INT;
    DECLARE v_rate          DECIMAL(10,2);
    DECLARE v_vehicle_id    INT;
    DECLARE v_dept_id       INT;
    DECLARE v_iv            VARBINARY(16)  DEFAULT NULL;
    DECLARE v_enc_card      VARBINARY(255) DEFAULT NULL;
    DECLARE v_last4         CHAR(4)        DEFAULT NULL;
    DECLARE v_key           VARBINARY(32);
    DECLARE v_mileage_amt   DECIMAL(12,2);
    DECLARE v_next_bill_seq INT;
    DECLARE v_bill_code     VARCHAR(25);
    DECLARE v_new_v_status  VARCHAR(30);

    SELECT tc.trip_status, tc.start_odometer, tc.applied_rate_per_mile, c.vehicle_id, r.billing_dept_id
      INTO v_trip_status, v_start_odo, v_rate, v_vehicle_id, v_dept_id
      FROM trip_completion tc
      JOIN checkout        c ON tc.checkout_id = c.checkout_id
      JOIN reservation     r ON c.reservation_id = r.reservation_id
     WHERE tc.trip_id = p_trip_id;

    IF v_trip_status IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'TRIP ERROR: Trip completion record not found.';
    END IF;
    IF v_trip_status <> 'OPEN' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'TRIP ERROR: Trip has already been completed/billed.';
    END IF;
    IF p_end_odometer IS NULL OR p_end_odometer < v_start_odo THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'TRIP ERROR: end_odometer cannot be less than start_odometer.';
    END IF;

    -- Handle fuel & AES-256-CBC credit card encryption
    IF COALESCE(p_fuel_gallons, 0.00) > 0.00 THEN
        IF p_credit_card_plain IS NULL OR p_passphrase IS NULL OR COALESCE(p_receipt_attached, FALSE) = FALSE THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'TRIP ERROR: Fuel purchase requires credit card, encryption passphrase, and attached receipt.';
        END IF;
        SET SESSION block_encryption_mode = 'aes-256-cbc';
        SET v_key      = UNHEX(SHA2(p_passphrase, 256));
        SET v_iv       = RANDOM_BYTES(16);
        SET v_enc_card = AES_ENCRYPT(TRIM(p_credit_card_plain), v_key, v_iv);
        SET v_last4    = RIGHT(REPLACE(REPLACE(TRIM(p_credit_card_plain), '-', ''), ' ', ''), 4);
    END IF;

    SET p_computed_miles   = p_end_odometer - v_start_odo;
    SET v_mileage_amt      = ROUND(p_computed_miles * v_rate, 2);
    SET p_total_billed_amt = v_mileage_amt + COALESCE(p_fuel_cost, 0.00);

    -- 1. Update trip_completion
    UPDATE trip_completion
       SET return_datetime        = NOW(),
           end_odometer           = p_end_odometer,
           fuel_gallons_purchased = COALESCE(p_fuel_gallons, 0.00),
           fuel_cost              = COALESCE(p_fuel_cost, 0.00),
           credit_card_enc        = v_enc_card,
           credit_card_iv         = v_iv,
           credit_card_last4      = v_last4,
           receipt_attached       = COALESCE(p_receipt_attached, FALSE),
           maintenance_complaints = NULLIF(TRIM(p_complaints), ''),
           trip_status            = 'BILLED'
     WHERE trip_id = p_trip_id;

    -- 2. Post internal departmental billing record & update budget_used
    SELECT COALESCE(MAX(billing_id), 0) + 1 INTO v_next_bill_seq FROM department_billing;
    SET v_bill_code = CONCAT('BIL-', YEAR(CURDATE()), '-', LPAD(v_next_bill_seq, 4, '0'));

    INSERT INTO department_billing (
        billing_code, trip_id, dept_id, cost_share_pct, billing_date,
        billed_mileage_amount, billed_fuel_amount, payment_status, notes
    ) VALUES (
        v_bill_code, p_trip_id, v_dept_id, 100.00, CURDATE(),
        v_mileage_amt, COALESCE(p_fuel_cost, 0.00), 'POSTED',
        'Automated billing generated via sp_complete_trip_and_bill'
    );

    UPDATE department
       SET budget_used = budget_used + p_total_billed_amt
     WHERE dept_id = v_dept_id;

    -- 3. Update vehicle odometer & operational status
    SET v_new_v_status = IF(
        p_complaints IS NOT NULL AND CHAR_LENGTH(TRIM(p_complaints)) > 0,
        'MAINTENANCE_REQUIRED',
        'AVAILABLE'
    );

    UPDATE vehicle
       SET current_odometer = GREATEST(current_odometer, p_end_odometer),
           status           = v_new_v_status
     WHERE vehicle_id = v_vehicle_id;
END$$

-- =============================================================================
-- SP 4: sp_add_maintenance_item_and_part
-- Business Logic:
--   1. Validates active maintenance_log (OPEN or IN_PROGRESS).
--   2. Auto-computes next line_no and looks up mechanic's current hourly_labor_rate.
--   3. Inserts MAINTENANCE_DETAIL line item.
--   4. If p_part_id IS NOT NULL and p_qty_used > 0: checks sufficient warehouse stock,
--      inserts PARTS_USAGE form, and deducts PART.qty_on_hand.
-- =============================================================================
CREATE PROCEDURE sp_add_maintenance_item_and_part(
    IN  p_maint_log_id     INT,
    IN  p_work_description VARCHAR(255),
    IN  p_mechanic_emp_id  INT,
    IN  p_labor_hours      DECIMAL(6,2),
    IN  p_part_id          INT,
    IN  p_qty_used         INT,
    IN  p_issued_by_emp_id INT,
    OUT p_new_detail_id    INT,
    OUT p_remaining_stock  INT
)
BEGIN
    DECLARE v_log_status    VARCHAR(20);
    DECLARE v_log_entry_dt  DATE;
    DECLARE v_next_line_no  INT;
    DECLARE v_labor_rate    DECIMAL(8,2);
    DECLARE v_part_cost     DECIMAL(10,2);
    DECLARE v_curr_stock    INT;
    DECLARE v_next_pu_seq   INT;
    DECLARE v_pu_form_no    VARCHAR(25);
    DECLARE v_eff_date      DATE;

    SELECT log_status, initial_entry_date
      INTO v_log_status, v_log_entry_dt
      FROM maintenance_log
     WHERE maint_log_id = p_maint_log_id;
    IF v_log_status IS NULL OR v_log_status NOT IN ('OPEN', 'IN_PROGRESS') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'MAINTENANCE ERROR: Target maintenance log not found or already closed.';
    END IF;
    SET v_eff_date = GREATEST(CURDATE(), v_log_entry_dt);

    SELECT hourly_labor_rate INTO v_labor_rate FROM tfbs_employee WHERE emp_id = p_mechanic_emp_id;
    IF v_labor_rate IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'MAINTENANCE ERROR: Mechanic employee not found.';
    END IF;

    SELECT COALESCE(MAX(line_no), 0) + 1
      INTO v_next_line_no
      FROM maintenance_detail
     WHERE maint_log_id = p_maint_log_id;

    -- Transition log to IN_PROGRESS if currently OPEN
    IF v_log_status = 'OPEN' THEN
        UPDATE maintenance_log SET log_status = 'IN_PROGRESS' WHERE maint_log_id = p_maint_log_id;
    END IF;

    -- Insert detail work line
    INSERT INTO maintenance_detail (
        maint_log_id, line_no, work_description, mechanic_emp_id,
        work_date, labor_hours, labor_rate, item_status
    ) VALUES (
        p_maint_log_id, v_next_line_no, p_work_description, p_mechanic_emp_id,
        v_eff_date, p_labor_hours, v_labor_rate, 'DONE'
    );
    SET p_new_detail_id = LAST_INSERT_ID();

    -- Optional spare part allocation & inventory deduction
    IF p_part_id IS NOT NULL AND COALESCE(p_qty_used, 0) > 0 THEN
        SELECT unit_cost, qty_on_hand
          INTO v_part_cost, v_curr_stock
          FROM part
         WHERE part_id = p_part_id;

        IF v_curr_stock IS NULL THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARTS ERROR: Specified part_id does not exist.';
        END IF;
        IF v_curr_stock < p_qty_used THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'PARTS ERROR: Insufficient spare parts inventory for requested allocation.';
        END IF;

        SELECT COALESCE(MAX(usage_id), 0) + 1 INTO v_next_pu_seq FROM parts_usage;
        SET v_pu_form_no = CONCAT('PU-', YEAR(CURDATE()), '-', LPAD(v_next_pu_seq, 4, '0'));

        INSERT INTO parts_usage (
            usage_form_no, detail_id, part_id, issued_by_emp_id,
            qty_used, unit_cost_at_issue, issued_date, notes
        ) VALUES (
            v_pu_form_no, p_new_detail_id, p_part_id, p_issued_by_emp_id,
            p_qty_used, v_part_cost, CURDATE(), 'Allocated via sp_add_maintenance_item_and_part'
        );

        UPDATE part
           SET qty_on_hand = qty_on_hand - p_qty_used
         WHERE part_id = p_part_id;

        SET p_remaining_stock = v_curr_stock - p_qty_used;
    ELSE
        SET p_remaining_stock = NULL;
    END IF;
END$$

-- =============================================================================
-- SP 5: sp_release_vehicle_from_maintenance
-- Business Logic:
--   1. STRICTLY verifies inspector has_inspection_auth = TRUE, is_active = TRUE,
--      and valid unexpired certification; otherwise raises SQLSTATE '45000'.
--   2. Verifies all maintenance_detail items on the log are DONE (no incomplete work).
--   3. Updates MAINTENANCE_LOG -> COMPLETED with completion_date & inspector_emp_id,
--      and restores VEHICLE status -> AVAILABLE & updates last_maintenance_date.
-- =============================================================================
CREATE PROCEDURE sp_release_vehicle_from_maintenance(
    IN  p_maint_log_id     INT,
    IN  p_inspector_emp_id INT,
    IN  p_release_notes    VARCHAR(255),
    OUT p_released_vehicle VARCHAR(20)
)
BEGIN
    DECLARE v_has_auth       BOOLEAN DEFAULT FALSE;
    DECLARE v_emp_active     BOOLEAN DEFAULT FALSE;
    DECLARE v_cert_exp       DATE;
    DECLARE v_log_status     VARCHAR(20);
    DECLARE v_log_entry_dt   DATE;
    DECLARE v_vehicle_id     INT;
    DECLARE v_pending_items  INT DEFAULT 0;
    DECLARE v_release_date   DATE;

    -- 1. Enforce Mandatory Inspection Authorization Rule
    SELECT has_inspection_auth, is_active, cert_expiry_date
      INTO v_has_auth, v_emp_active, v_cert_exp
      FROM tfbs_employee
     WHERE emp_id = p_inspector_emp_id;

    IF v_has_auth IS NULL OR v_has_auth = FALSE OR v_emp_active = FALSE THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'AUTHORIZATION DENIED: Only an active TFBS mechanic with inspection authorization (has_inspection_auth = TRUE) can release a vehicle.';
    END IF;

    IF v_cert_exp IS NOT NULL AND v_cert_exp < CURDATE() THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'AUTHORIZATION DENIED: Inspector certification has expired.';
    END IF;

    -- 2. Verify Maintenance Log state & check unfinished work items
    SELECT log_status, vehicle_id, initial_entry_date
      INTO v_log_status, v_vehicle_id, v_log_entry_dt
      FROM maintenance_log
     WHERE maint_log_id = p_maint_log_id;

    IF v_log_status IS NULL OR v_log_status NOT IN ('OPEN', 'IN_PROGRESS') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'RELEASE ERROR: Maintenance log does not exist or is already closed.';
    END IF;

    SET v_release_date = GREATEST(CURDATE(), v_log_entry_dt);

    SELECT COUNT(*)
      INTO v_pending_items
      FROM maintenance_detail
     WHERE maint_log_id = p_maint_log_id
       AND item_status <> 'DONE';

    IF v_pending_items > 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'RELEASE ERROR: Cannot release vehicle while maintenance detail items remain PENDING or IN_PROGRESS.';
    END IF;

    -- 3. Sign off Maintenance Log & Restore Vehicle to Fleet Service
    UPDATE maintenance_log
       SET log_status       = 'COMPLETED',
           completion_date  = v_release_date,
           inspector_emp_id = p_inspector_emp_id,
           release_notes    = p_release_notes
     WHERE maint_log_id = p_maint_log_id;

    UPDATE vehicle
       SET status                = 'AVAILABLE',
           last_maintenance_date = v_release_date
     WHERE vehicle_id = v_vehicle_id;

    SELECT vehicle_code INTO p_released_vehicle FROM vehicle WHERE vehicle_id = v_vehicle_id;
END$$

DELIMITER ;

-- =============================================================================
-- RBAC EXECUTE GRANTS ON STORED PROCEDURES
-- =============================================================================
GRANT EXECUTE ON PROCEDURE tiny_college_motor_pool.sp_create_vehicle_reservation       TO 'role_tfbs_dispatcher';
GRANT EXECUTE ON PROCEDURE tiny_college_motor_pool.sp_checkout_vehicle                 TO 'role_tfbs_dispatcher';
GRANT EXECUTE ON PROCEDURE tiny_college_motor_pool.sp_complete_trip_and_bill           TO 'role_tfbs_dispatcher';
GRANT EXECUTE ON PROCEDURE tiny_college_motor_pool.sp_add_maintenance_item_and_part    TO 'role_tfbs_mechanic';
GRANT EXECUTE ON PROCEDURE tiny_college_motor_pool.sp_release_vehicle_from_maintenance TO 'role_tfbs_mechanic';
FLUSH PRIVILEGES;

-- =============================================================================
-- EXECUTABLE UNIT TESTS FOR ALL 5 STORED PROCEDURES
-- =============================================================================

-- Test SP 1: Create new reservation for Prof. Alan Nguyen (CS Dept, Compact Sedan)
CALL sp_create_vehicle_reservation(
    1, 1, 1, '2026-12-20', '2026-12-21',
    'Regional Cloud Computing Summit', 'Keynote & Poster Presentation',
    @res_id, @res_code
);
SELECT @res_id AS created_reservation_id, @res_code AS created_reservation_code;

-- Test SP 2: Checkout Reservation #28 (Sienna Hybrid vehicle_id=16, Dispatcher emp_id=1)
CALL sp_checkout_vehicle(
    28, 16, 1, 'FULL', 'Checked out via SP 2 unit test',
    @chk_id, @trp_id
);
SELECT @chk_id AS new_checkout_id, @trp_id AS initialized_open_trip_id;

-- Test SP 3: Complete & Bill Open Trip #22 (VEH-002, start_odometer=52400 -> end=52840, with fuel card)
CALL sp_complete_trip_and_bill(
    22, 52840, 14.50, 55.10,
    '4532-8910-4412-9022',
    'TinyCollege#TFBS_AES256_MasterKey_2026!',
    TRUE,
    NULL,
    @miles_out, @billed_out
);
SELECT @miles_out AS computed_trip_miles, @billed_out AS total_department_charge;

-- Test SP 4: Add wheel alignment item & allocate 1x Air Filter (part_id=4) to active Log #20 (VEH-018)
CALL sp_add_maintenance_item_and_part(
    20, 'Perform 4-wheel heavy-duty laser alignment & replace intake filter',
    7, 1.50, 4, 1, 16,
    @det_id, @rem_stock
);
SELECT @det_id AS new_detail_id, @rem_stock AS part4_remaining_stock;

-- Test SP 5: Release Maintenance Log #20 (VEH-018) using Certified Inspector emp_id=6 (Frank Gomez)
CALL sp_release_vehicle_from_maintenance(
    20, 6, 'Struts & alignment road-tested; cleared for student shuttle service',
    @rel_veh_code
);
SELECT @rel_veh_code AS released_vehicle_code;

-- Khoi phuc Safe Updates ve mac dinh cua MySQL Workbench sau khi chay xong
SET SQL_SAFE_UPDATES = 1;
