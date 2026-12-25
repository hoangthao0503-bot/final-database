SET SQL_SAFE_UPDATES = 0;
SET NAMES utf8mb4;
SET SESSION block_encryption_mode = 'aes-256-cbc';

-- =============================================================================
-- TINY COLLEGE - MOTOR VEHICLE POOL MANAGEMENT SYSTEM (CASE STUDY 12)
-- Script 03: Data Security, AES-256-CBC Encryption & RBAC Authorization (DCL)
-- =============================================================================

USE tiny_college_motor_pool;

SET NAMES utf8mb4;
SET SESSION block_encryption_mode = 'aes-256-cbc';

-- =============================================================================
-- PART A: DATA MASKING FUNCTIONS & AUDITED ENCRYPTION/DECRYPTION ROUTINES
-- =============================================================================
DROP FUNCTION IF EXISTS fn_mask_credit_card;
DROP FUNCTION IF EXISTS fn_mask_driver_license;
DROP PROCEDURE IF EXISTS sp_encrypt_and_store_fuel_card;
DROP PROCEDURE IF EXISTS sp_decrypt_fuel_card_audited;
DROP PROCEDURE IF EXISTS sp_decrypt_faculty_license_audited;

DELIMITER $$

-- Function 1: PCI-safe credit card masking (never touches ciphertext)
CREATE FUNCTION fn_mask_credit_card(p_last4 CHAR(4))
RETURNS VARCHAR(19)
DETERMINISTIC
NO SQL
BEGIN
    IF p_last4 IS NULL OR CHAR_LENGTH(TRIM(p_last4)) <> 4 THEN
        RETURN 'NO_CARD_USED';
    END IF;
    RETURN CONCAT('****-****-****-', p_last4);
END$$

-- Function 2: Safe driver license masking
CREATE FUNCTION fn_mask_driver_license(p_last4 CHAR(4))
RETURNS VARCHAR(16)
DETERMINISTIC
NO SQL
BEGIN
    IF p_last4 IS NULL OR CHAR_LENGTH(TRIM(p_last4)) <> 4 THEN
        RETURN 'UNAVAILABLE';
    END IF;
    RETURN CONCAT('DL-****-****-', p_last4);
END$$

-- Procedure 1: Encrypt & store Tiny College fuel credit card with fresh 16-byte IV
CREATE PROCEDURE sp_encrypt_and_store_fuel_card(
    IN p_trip_id        INT,
    IN p_card_plaintext VARCHAR(30),
    IN p_passphrase     VARCHAR(128)
)
BEGIN
    DECLARE v_clean_digits VARCHAR(30);
    DECLARE v_key          VARBINARY(32);
    DECLARE v_iv           VARBINARY(16);
    DECLARE v_last4        CHAR(4);

    IF p_card_plaintext IS NULL OR CHAR_LENGTH(TRIM(p_card_plaintext)) < 12 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'SECURITY ERROR: Credit card number must be at least 12 characters.';
    END IF;

    IF p_passphrase IS NULL OR CHAR_LENGTH(p_passphrase) < 16 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'SECURITY ERROR: Encryption passphrase must be at least 16 characters.';
    END IF;

    SET SESSION block_encryption_mode = 'aes-256-cbc';
    SET v_clean_digits = REPLACE(REPLACE(TRIM(p_card_plaintext), '-', ''), ' ', '');
    SET v_last4        = RIGHT(v_clean_digits, 4);
    SET v_key          = UNHEX(SHA2(p_passphrase, 256));
    SET v_iv           = RANDOM_BYTES(16);

    UPDATE trip_completion
       SET credit_card_enc   = AES_ENCRYPT(TRIM(p_card_plaintext), v_key, v_iv),
           credit_card_iv    = v_iv,
           credit_card_last4 = v_last4
     WHERE trip_id = p_trip_id;

    IF ROW_COUNT() = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'ERROR: Target trip_id not found for fuel card encryption.';
    END IF;

    INSERT INTO audit_log (table_name, operation_type, record_id, actor_user, action_summary)
    VALUES (
        'trip_completion',
        'SECURITY',
        CAST(p_trip_id AS CHAR),
        CURRENT_USER(),
        CONCAT('AES-256-CBC encrypted fuel credit card ending in ****', v_last4, ' with fresh 16-byte IV')
    );
END$$

-- Procedure 2: Controlled, Audited Decryption of Fuel Credit Card (ADMIN ONLY)
CREATE PROCEDURE sp_decrypt_fuel_card_audited(
    IN  p_trip_id        INT,
    IN  p_passphrase     VARCHAR(128),
    IN  p_audit_reason   VARCHAR(255),
    OUT p_decrypted_card VARCHAR(30)
)
BEGIN
    DECLARE v_enc VARBINARY(255);
    DECLARE v_iv  VARBINARY(16);
    DECLARE v_key VARBINARY(32);

    IF p_audit_reason IS NULL OR CHAR_LENGTH(TRIM(p_audit_reason)) < 10 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'SECURITY ERROR: A valid audit justification (>=10 chars) is required for decryption.';
    END IF;

    SELECT credit_card_enc, credit_card_iv
      INTO v_enc, v_iv
      FROM trip_completion
     WHERE trip_id = p_trip_id;

    IF v_enc IS NULL OR v_iv IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'INFO: No encrypted fuel credit card exists for the specified trip_id.';
    END IF;

    SET SESSION block_encryption_mode = 'aes-256-cbc';
    SET v_key = UNHEX(SHA2(p_passphrase, 256));
    SET p_decrypted_card = CAST(AES_DECRYPT(v_enc, v_key, v_iv) AS CHAR(30) CHARACTER SET utf8mb4);

    IF p_decrypted_card IS NULL THEN
        INSERT INTO audit_log (table_name, operation_type, record_id, actor_user, action_summary)
        VALUES ('trip_completion', 'SECURITY', CAST(p_trip_id AS CHAR), CURRENT_USER(),
                CONCAT('FAILED decryption attempt (invalid passphrase). Reason: ', p_audit_reason));
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'SECURITY ERROR: Decryption failed (invalid passphrase or corrupted ciphertext).';
    END IF;

    INSERT INTO audit_log (table_name, operation_type, record_id, actor_user, action_summary)
    VALUES (
        'trip_completion',
        'DECRYPT',
        CAST(p_trip_id AS CHAR),
        CURRENT_USER(),
        CONCAT('Authorized fuel card decryption. Reason: ', p_audit_reason)
    );
END$$

-- Procedure 3: Controlled, Audited Decryption of Faculty Driver License (ADMIN ONLY)
CREATE PROCEDURE sp_decrypt_faculty_license_audited(
    IN  p_faculty_id        INT,
    IN  p_passphrase        VARCHAR(128),
    IN  p_audit_reason      VARCHAR(255),
    OUT p_decrypted_license VARCHAR(40)
)
BEGIN
    DECLARE v_enc VARBINARY(255);
    DECLARE v_iv  VARBINARY(16);
    DECLARE v_key VARBINARY(32);

    IF p_audit_reason IS NULL OR CHAR_LENGTH(TRIM(p_audit_reason)) < 10 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'SECURITY ERROR: Audit justification (>=10 chars) is required.';
    END IF;

    SELECT driver_license_enc, driver_license_iv
      INTO v_enc, v_iv
      FROM faculty
     WHERE faculty_id = p_faculty_id;

    IF v_enc IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'ERROR: Faculty record not found.';
    END IF;

    SET SESSION block_encryption_mode = 'aes-256-cbc';
    SET v_key = UNHEX(SHA2(p_passphrase, 256));
    SET p_decrypted_license = CAST(AES_DECRYPT(v_enc, v_key, v_iv) AS CHAR(40) CHARACTER SET utf8mb4);

    IF p_decrypted_license IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'SECURITY ERROR: Invalid passphrase for faculty license decryption.';
    END IF;

    INSERT INTO audit_log (table_name, operation_type, record_id, actor_user, action_summary)
    VALUES (
        'faculty',
        'DECRYPT',
        CAST(p_faculty_id AS CHAR),
        CURRENT_USER(),
        CONCAT('Authorized driver license decryption. Reason: ', p_audit_reason)
    );
END$$

DELIMITER ;

-- =============================================================================
-- PART B: ROLE-BASED ACCESS CONTROL (RBAC) - ROLES, USERS, GRANT & REVOKE
-- Note: Requires root / DBA account with CREATE USER & ROLE_ADMIN privileges
-- =============================================================================

-- Clean up existing roles/users for idempotent re-execution
DROP USER IF EXISTS 'tfbs_admin'@'localhost';
DROP USER IF EXISTS 'tfbs_dispatcher'@'localhost';
DROP USER IF EXISTS 'tfbs_mechanic'@'localhost';
DROP USER IF EXISTS 'dept_accountant'@'localhost';

DROP ROLE IF EXISTS 'role_tfbs_admin';
DROP ROLE IF EXISTS 'role_tfbs_dispatcher';
DROP ROLE IF EXISTS 'role_tfbs_mechanic';
DROP ROLE IF EXISTS 'role_dept_accountant';

-- 1. Create 4 Functional Roles
CREATE ROLE 'role_tfbs_admin',
            'role_tfbs_dispatcher',
            'role_tfbs_mechanic',
            'role_dept_accountant';

-- 2. Grant Privileges to role_tfbs_admin (Full DB Administration)
GRANT ALL PRIVILEGES ON tiny_college_motor_pool.* TO 'role_tfbs_admin' WITH GRANT OPTION;

-- 3. Grant Privileges to role_tfbs_dispatcher (Dispatch Operations - Least Privilege, Column-Level)
--    Allowed: Manage reservations, checkouts, trip completions (NO DELETE, NO raw encrypted card/license access)
GRANT SELECT ON tiny_college_motor_pool.department    TO 'role_tfbs_dispatcher';
GRANT SELECT ON tiny_college_motor_pool.vehicle_type  TO 'role_tfbs_dispatcher';
GRANT SELECT ON tiny_college_motor_pool.tfbs_employee TO 'role_tfbs_dispatcher';
GRANT SELECT, UPDATE (status, current_odometer, notes)
    ON tiny_college_motor_pool.vehicle TO 'role_tfbs_dispatcher';

-- Column-level SELECT on faculty (excludes driver_license_enc & driver_license_iv!)
GRANT SELECT (faculty_id, faculty_code, dept_id, first_name, last_name, academic_rank,
              email, phone, driver_license_last4, license_expiry_date, is_active)
    ON tiny_college_motor_pool.faculty TO 'role_tfbs_dispatcher';

GRANT SELECT, INSERT, UPDATE ON tiny_college_motor_pool.reservation        TO 'role_tfbs_dispatcher';
GRANT SELECT, INSERT, UPDATE ON tiny_college_motor_pool.checkout           TO 'role_tfbs_dispatcher';
GRANT SELECT, INSERT         ON tiny_college_motor_pool.department_billing TO 'role_tfbs_dispatcher';

-- Column-level SELECT on trip_completion (explicitly hides credit_card_enc & credit_card_iv!)
GRANT SELECT (trip_id, trip_code, checkout_id, return_datetime, start_odometer, end_odometer,
              total_miles, applied_rate_per_mile, total_charge, fuel_gallons_purchased, fuel_cost,
              credit_card_last4, receipt_attached, maintenance_complaints, trip_status),
      INSERT,
      UPDATE (return_datetime, end_odometer, fuel_gallons_purchased, fuel_cost,
              credit_card_enc, credit_card_iv, credit_card_last4, receipt_attached,
              maintenance_complaints, trip_status)
    ON tiny_college_motor_pool.trip_completion TO 'role_tfbs_dispatcher';

GRANT EXECUTE ON FUNCTION  tiny_college_motor_pool.fn_mask_credit_card           TO 'role_tfbs_dispatcher';
GRANT EXECUTE ON FUNCTION  tiny_college_motor_pool.fn_mask_driver_license        TO 'role_tfbs_dispatcher';
GRANT EXECUTE ON PROCEDURE tiny_college_motor_pool.sp_encrypt_and_store_fuel_card TO 'role_tfbs_dispatcher';

-- 4. Grant Privileges to role_tfbs_mechanic (Maintenance & Parts Warehouse - Least Privilege)
--    Allowed: View fleet & parts, manage maintenance logs/details & parts usage; ZERO access to billing or credit cards
GRANT SELECT ON tiny_college_motor_pool.vehicle_type  TO 'role_tfbs_mechanic';
GRANT SELECT ON tiny_college_motor_pool.tfbs_employee TO 'role_tfbs_mechanic';
GRANT SELECT, UPDATE (status, last_maintenance_date, notes)
    ON tiny_college_motor_pool.vehicle TO 'role_tfbs_mechanic';
GRANT SELECT (trip_id, trip_code, checkout_id, return_datetime, end_odometer, maintenance_complaints)
    ON tiny_college_motor_pool.trip_completion TO 'role_tfbs_mechanic';
GRANT SELECT (checkout_id, vehicle_id, checkout_datetime)
    ON tiny_college_motor_pool.checkout TO 'role_tfbs_mechanic';

GRANT SELECT, INSERT, UPDATE ON tiny_college_motor_pool.maintenance_log    TO 'role_tfbs_mechanic';
GRANT SELECT, INSERT, UPDATE ON tiny_college_motor_pool.maintenance_detail TO 'role_tfbs_mechanic';
GRANT SELECT, INSERT         ON tiny_college_motor_pool.parts_usage        TO 'role_tfbs_mechanic';
GRANT SELECT, UPDATE (qty_on_hand)
    ON tiny_college_motor_pool.part TO 'role_tfbs_mechanic';

-- 5. Grant Privileges to role_dept_accountant (Financial & Audit Reporting - Strictly Read-Only)
--    Allowed: Read billing, costs, parts expenses, masked fuel data; ZERO write privileges, ZERO ciphertext access
GRANT SELECT ON tiny_college_motor_pool.department         TO 'role_dept_accountant';
GRANT SELECT ON tiny_college_motor_pool.department_billing TO 'role_dept_accountant';
GRANT SELECT ON tiny_college_motor_pool.vehicle_type       TO 'role_dept_accountant';
GRANT SELECT ON tiny_college_motor_pool.vehicle            TO 'role_dept_accountant';
GRANT SELECT ON tiny_college_motor_pool.reservation        TO 'role_dept_accountant';
GRANT SELECT ON tiny_college_motor_pool.checkout           TO 'role_dept_accountant';
GRANT SELECT ON tiny_college_motor_pool.maintenance_log    TO 'role_dept_accountant';
GRANT SELECT ON tiny_college_motor_pool.maintenance_detail TO 'role_dept_accountant';
GRANT SELECT ON tiny_college_motor_pool.part               TO 'role_dept_accountant';
GRANT SELECT ON tiny_college_motor_pool.parts_usage        TO 'role_dept_accountant';

GRANT SELECT (faculty_id, faculty_code, dept_id, first_name, last_name, academic_rank, email, is_active)
    ON tiny_college_motor_pool.faculty TO 'role_dept_accountant';

GRANT SELECT (trip_id, trip_code, checkout_id, return_datetime, start_odometer, end_odometer,
              total_miles, applied_rate_per_mile, total_charge, fuel_gallons_purchased, fuel_cost,
              credit_card_last4, receipt_attached, trip_status)
    ON tiny_college_motor_pool.trip_completion TO 'role_dept_accountant';

GRANT EXECUTE ON FUNCTION tiny_college_motor_pool.fn_mask_credit_card TO 'role_dept_accountant';

-- 6. Create Dedicated Accounts & Bind Default Roles
CREATE USER 'tfbs_admin'@'localhost'      IDENTIFIED BY 'Admin#TFBS_2026!Str0ng';
CREATE USER 'tfbs_dispatcher'@'localhost' IDENTIFIED BY 'Disp#TFBS_2026!Secur3';
CREATE USER 'tfbs_mechanic'@'localhost'   IDENTIFIED BY 'Mech#TFBS_2026!Sh0p99';
CREATE USER 'dept_accountant'@'localhost' IDENTIFIED BY 'Acct#TFBS_2026!Aud1t7';

GRANT 'role_tfbs_admin'      TO 'tfbs_admin'@'localhost';
GRANT 'role_tfbs_dispatcher' TO 'tfbs_dispatcher'@'localhost';
GRANT 'role_tfbs_mechanic'   TO 'tfbs_mechanic'@'localhost';
GRANT 'role_dept_accountant' TO 'dept_accountant'@'localhost';

SET DEFAULT ROLE 'role_tfbs_admin'      TO 'tfbs_admin'@'localhost';
SET DEFAULT ROLE 'role_tfbs_dispatcher' TO 'tfbs_dispatcher'@'localhost';
SET DEFAULT ROLE 'role_tfbs_mechanic'   TO 'tfbs_mechanic'@'localhost';
SET DEFAULT ROLE 'role_dept_accountant' TO 'dept_accountant'@'localhost';

-- 7. Example REVOKE demonstration (Tightening policy: ensure dispatcher cannot directly INSERT billing rows; must use SP)
REVOKE INSERT ON tiny_college_motor_pool.department_billing FROM 'role_tfbs_dispatcher';

FLUSH PRIVILEGES;

-- =============================================================================
-- PART C: ENCRYPTION & SECURITY VERIFICATION TEST
-- =============================================================================
-- Test controlled decryption of Trip #1 credit card (logs DECRYPT event in audit_log)
CALL sp_decrypt_fuel_card_audited(
    1,
    'TinyCollege#TFBS_AES256_MasterKey_2026!',
    'Quarterly internal audit verification for TRP-2026-0001',
    @decrypted_card_out
);

SELECT
    trip_code,
    fn_mask_credit_card(credit_card_last4) AS masked_for_standard_users,
    HEX(LEFT(credit_card_enc, 16))         AS ciphertext_preview_hex,
    @decrypted_card_out                    AS admin_audited_plaintext
FROM trip_completion
WHERE trip_id = 1;

-- Inspect effective grants per user/role
SHOW GRANTS FOR 'tfbs_dispatcher'@'localhost' USING 'role_tfbs_dispatcher';
SHOW GRANTS FOR 'tfbs_mechanic'@'localhost'   USING 'role_tfbs_mechanic';
SHOW GRANTS FOR 'dept_accountant'@'localhost' USING 'role_dept_accountant';

-- Khoi phuc Safe Updates ve mac dinh cua MySQL Workbench sau khi chay xong
SET SQL_SAFE_UPDATES = 1;
