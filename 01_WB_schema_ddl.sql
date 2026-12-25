SET SQL_SAFE_UPDATES = 0;
SET NAMES utf8mb4;
SET SESSION block_encryption_mode = 'aes-256-cbc';

-- =============================================================================
-- TINY COLLEGE - MOTOR VEHICLE POOL MANAGEMENT SYSTEM (CASE STUDY 12)
-- Script 01: Database Schema Definition (DDL), Constraints, Indexes & Triggers
-- =============================================================================

DROP DATABASE IF EXISTS tiny_college_motor_pool;
CREATE DATABASE tiny_college_motor_pool
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE tiny_college_motor_pool;

SET NAMES utf8mb4;
SET SESSION sql_mode = 'STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION';

-- =============================================================================
-- 1. DEPARTMENT (Khoa / Phong ban truc thuoc Tiny College)
-- =============================================================================
CREATE TABLE department (
    dept_id                 INT            NOT NULL AUTO_INCREMENT,
    dept_code               VARCHAR(15)    NOT NULL,
    dept_name               VARCHAR(120)   NOT NULL,
    building_location       VARCHAR(100)   NOT NULL,
    office_phone            VARCHAR(25)    NOT NULL,
    annual_transport_budget DECIMAL(12,2)  NOT NULL DEFAULT 15000.00,
    budget_used             DECIMAL(12,2)  NOT NULL DEFAULT 0.00,
    created_at              TIMESTAMP      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_department PRIMARY KEY (dept_id),
    CONSTRAINT uq_department_code UNIQUE (dept_code),
    CONSTRAINT uq_department_name UNIQUE (dept_name),
    CONSTRAINT chk_dept_budget_nonneg CHECK (annual_transport_budget >= 0.00),
    CONSTRAINT chk_dept_used_nonneg CHECK (budget_used >= 0.00)
) ENGINE=InnoDB COMMENT='Khoa/Phong ban dang ky su dung va chiu hach toan chi phi doi xe';

-- =============================================================================
-- 2. FACULTY (Giang vien duoc uy quyen su dung xe cong vu)
-- =============================================================================
CREATE TABLE faculty (
    faculty_id           INT            NOT NULL AUTO_INCREMENT,
    faculty_code         VARCHAR(20)    NOT NULL,
    dept_id              INT            NOT NULL,
    first_name           VARCHAR(60)    NOT NULL,
    last_name            VARCHAR(60)    NOT NULL,
    academic_rank        ENUM('INSTRUCTOR','ASSISTANT_PROF','ASSOCIATE_PROF','PROFESSOR','DEPT_CHAIR')
                                        NOT NULL DEFAULT 'INSTRUCTOR',
    email                VARCHAR(120)   NOT NULL,
    phone                VARCHAR(25)    NOT NULL,
    driver_license_enc   VARBINARY(255) NOT NULL COMMENT 'AES-256-CBC encrypted driver license number',
    driver_license_iv    VARBINARY(16)  NOT NULL COMMENT 'Unique 16-byte random IV per row',
    driver_license_last4 CHAR(4)        NOT NULL COMMENT 'Last 4 chars for safe masked display',
    license_expiry_date  DATE           NOT NULL,
    is_active            BOOLEAN        NOT NULL DEFAULT TRUE,
    created_at           TIMESTAMP      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_faculty PRIMARY KEY (faculty_id),
    CONSTRAINT uq_faculty_code UNIQUE (faculty_code),
    CONSTRAINT uq_faculty_email UNIQUE (email),
    CONSTRAINT fk_faculty_dept FOREIGN KEY (dept_id)
        REFERENCES department (dept_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT chk_faculty_iv_len CHECK (OCTET_LENGTH(driver_license_iv) = 16),
    CONSTRAINT chk_faculty_last4_len CHECK (CHAR_LENGTH(driver_license_last4) = 4)
) ENGINE=InnoDB COMMENT='Ho so giang vien va thong tin GPLX da ma hoa AES-256-CBC';

-- =============================================================================
-- 3. TFBS_EMPLOYEE (Nhan vien Trung tam TFBS: Dieu phoi, Tho may, Thu kho, Giam sat)
-- =============================================================================
CREATE TABLE tfbs_employee (
    emp_id              INT            NOT NULL AUTO_INCREMENT,
    emp_code            VARCHAR(20)    NOT NULL,
    first_name          VARCHAR(60)    NOT NULL,
    last_name           VARCHAR(60)    NOT NULL,
    email               VARCHAR(120)   NOT NULL,
    phone               VARCHAR(25)    NOT NULL,
    emp_role            ENUM('DISPATCHER','MECHANIC','PARTS_MANAGER','SUPERVISOR') NOT NULL,
    has_inspection_auth BOOLEAN        NOT NULL DEFAULT FALSE
                                       COMMENT 'Quyen kiem dinh nghiem thu xuat xuong (Inspection Authorization)',
    inspection_cert_no  VARCHAR(40)    NULL,
    cert_expiry_date    DATE           NULL,
    hourly_labor_rate   DECIMAL(8,2)   NOT NULL DEFAULT 45.00,
    hire_date           DATE           NOT NULL,
    is_active           BOOLEAN        NOT NULL DEFAULT TRUE,
    CONSTRAINT pk_tfbs_employee PRIMARY KEY (emp_id),
    CONSTRAINT uq_emp_code UNIQUE (emp_code),
    CONSTRAINT uq_emp_email UNIQUE (email),
    CONSTRAINT uq_emp_cert_no UNIQUE (inspection_cert_no),
    CONSTRAINT chk_emp_labor_rate CHECK (hourly_labor_rate > 0.00),
    CONSTRAINT chk_emp_inspection_rule CHECK (
        has_inspection_auth = FALSE
        OR (emp_role IN ('MECHANIC','SUPERVISOR') AND inspection_cert_no IS NOT NULL AND cert_expiry_date IS NOT NULL)
    )
) ENGINE=InnoDB COMMENT='Nhan su trung tam TFBS kem thuoc tinh phan quyen kiem dinh';

-- =============================================================================
-- 4. VEHICLE_TYPE (Danh muc Loai phuong tien & Don gia cuoc theo dam)
--    Tach rieng khoi VEHICLE de dat chuan 3NF (loai bo phu thuoc bac cau)
-- =============================================================================
CREATE TABLE vehicle_type (
    vehicle_type_id        INT              NOT NULL AUTO_INCREMENT,
    type_code              VARCHAR(25)      NOT NULL,
    category               ENUM('SEDAN','STATION_WAGON','PANEL_TRUCK','MINIVAN','MINIBUS') NOT NULL,
    type_name              VARCHAR(100)     NOT NULL,
    rate_per_mile          DECIMAL(10,2)    NOT NULL,
    seating_capacity       TINYINT UNSIGNED NOT NULL,
    fuel_type              ENUM('GASOLINE','DIESEL','HYBRID','ELECTRIC') NOT NULL DEFAULT 'GASOLINE',
    expected_mpg           DECIMAL(5,2)     NOT NULL,
    service_interval_miles INT              NOT NULL DEFAULT 5000,
    CONSTRAINT pk_vehicle_type PRIMARY KEY (vehicle_type_id),
    CONSTRAINT uq_vehicle_type_code UNIQUE (type_code),
    CONSTRAINT uq_vehicle_type_name UNIQUE (type_name),
    CONSTRAINT chk_vt_rate_pos CHECK (rate_per_mile > 0.00),
    CONSTRAINT chk_vt_seating CHECK (seating_capacity BETWEEN 2 AND 45),
    CONSTRAINT chk_vt_mpg_pos CHECK (expected_mpg > 0.00),
    CONSTRAINT chk_vt_interval CHECK (service_interval_miles >= 1000)
) ENGINE=InnoDB COMMENT='Bang tra cuu loai xe, don gia cuoc/dam va dinh muc van hanh';

-- =============================================================================
-- 5. VEHICLE (Phuong tien thuoc Doi xe Cong vu Tiny College)
-- =============================================================================
CREATE TABLE vehicle (
    vehicle_id            INT               NOT NULL AUTO_INCREMENT,
    vehicle_code          VARCHAR(20)       NOT NULL,
    vin                   CHAR(17)          NOT NULL,
    license_plate         VARCHAR(20)       NOT NULL,
    vehicle_type_id       INT               NOT NULL,
    make                  VARCHAR(50)       NOT NULL,
    model                 VARCHAR(60)       NOT NULL,
    model_year            SMALLINT UNSIGNED NOT NULL,
    color                 VARCHAR(30)       NOT NULL,
    acquisition_date      DATE              NOT NULL,
    current_odometer      INT               NOT NULL DEFAULT 0,
    status                ENUM('AVAILABLE','IN_USE','IN_MAINTENANCE','MAINTENANCE_REQUIRED','RETIRED')
                                            NOT NULL DEFAULT 'AVAILABLE',
    last_maintenance_date DATE              NULL,
    notes                 VARCHAR(255)      NULL,
    CONSTRAINT pk_vehicle PRIMARY KEY (vehicle_id),
    CONSTRAINT uq_vehicle_code UNIQUE (vehicle_code),
    CONSTRAINT uq_vehicle_vin UNIQUE (vin),
    CONSTRAINT uq_vehicle_plate UNIQUE (license_plate),
    CONSTRAINT fk_vehicle_type FOREIGN KEY (vehicle_type_id)
        REFERENCES vehicle_type (vehicle_type_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT chk_vehicle_vin_len CHECK (CHAR_LENGTH(vin) = 17),
    CONSTRAINT chk_vehicle_year CHECK (model_year BETWEEN 2010 AND 2030),
    CONSTRAINT chk_vehicle_odo_nonneg CHECK (current_odometer >= 0),
    CONSTRAINT chk_vehicle_last_maint CHECK (last_maintenance_date IS NULL OR last_maintenance_date >= acquisition_date)
) ENGINE=InnoDB COMMENT='Thong tin chi tiet tung phuong tien trong doi xe TFBS';

-- =============================================================================
-- 6. RESERVATION (Phieu Dat xe Cong tac)
-- =============================================================================
CREATE TABLE reservation (
    reservation_id           INT          NOT NULL AUTO_INCREMENT,
    reservation_code         VARCHAR(25)  NOT NULL,
    billing_dept_id          INT          NOT NULL COMMENT 'Khoa/Phong ban lap phieu va chi tra cuoc',
    faculty_id               INT          NOT NULL COMMENT 'Giang vien duoc uy quyen dieu khien xe',
    vehicle_type_id          INT          NOT NULL COMMENT 'Loai phuong tien yeu cau',
    requested_departure_date DATE         NOT NULL,
    expected_return_date     DATE         NOT NULL,
    destination              VARCHAR(150) NOT NULL,
    trip_purpose             VARCHAR(255) NOT NULL,
    reservation_status       ENUM('PENDING','APPROVED','FULFILLED','CANCELLED','NO_SHOW')
                                          NOT NULL DEFAULT 'APPROVED',
    created_at               DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_reservation PRIMARY KEY (reservation_id),
    CONSTRAINT uq_reservation_code UNIQUE (reservation_code),
    CONSTRAINT fk_res_dept FOREIGN KEY (billing_dept_id)
        REFERENCES department (dept_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT fk_res_faculty FOREIGN KEY (faculty_id)
        REFERENCES faculty (faculty_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT fk_res_vtype FOREIGN KEY (vehicle_type_id)
        REFERENCES vehicle_type (vehicle_type_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT chk_res_dates CHECK (expected_return_date >= requested_departure_date)
) ENGINE=InnoDB COMMENT='Phieu dat xe do Khoa lap cho giang vien';

-- =============================================================================
-- 7. CHECKOUT (Phieu Xuat xe / Ban giao Phuong tien - Quan he 1:0..1 voi Reservation)
-- =============================================================================
CREATE TABLE checkout (
    checkout_id              INT          NOT NULL AUTO_INCREMENT,
    checkout_code            VARCHAR(25)  NOT NULL,
    reservation_id           INT          NOT NULL,
    vehicle_id               INT          NOT NULL,
    dispatcher_emp_id        INT          NOT NULL COMMENT 'Nhan vien TFBS ky ban giao xe',
    checkout_datetime        DATETIME     NOT NULL,
    expected_return_datetime DATETIME     NOT NULL,
    fuel_level_out           ENUM('FULL','THREE_QUARTERS','HALF','QUARTER') NOT NULL DEFAULT 'FULL',
    faculty_signed           BOOLEAN      NOT NULL DEFAULT TRUE,
    dispatcher_signed        BOOLEAN      NOT NULL DEFAULT TRUE,
    checkout_notes           VARCHAR(255) NULL,
    CONSTRAINT pk_checkout PRIMARY KEY (checkout_id),
    CONSTRAINT uq_checkout_code UNIQUE (checkout_code),
    CONSTRAINT uq_checkout_reservation UNIQUE (reservation_id),
    CONSTRAINT fk_chk_reservation FOREIGN KEY (reservation_id)
        REFERENCES reservation (reservation_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT fk_chk_vehicle FOREIGN KEY (vehicle_id)
        REFERENCES vehicle (vehicle_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT fk_chk_dispatcher FOREIGN KEY (dispatcher_emp_id)
        REFERENCES tfbs_employee (emp_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT chk_chk_dates CHECK (expected_return_datetime >= checkout_datetime),
    CONSTRAINT chk_chk_both_signed CHECK (faculty_signed = TRUE AND dispatcher_signed = TRUE)
) ENGINE=InnoDB COMMENT='Phieu xuat ben co chu ky xac nhan cua giang vien va nhan vien TFBS';

-- =============================================================================
-- 8. TRIP_COMPLETION (Phieu Hoan thanh Chuyen di - Quan he 1:1 voi Checkout)
--    Luu tru cong-to-met, nhien lieu, the tin dung ma hoa AES-256-CBC va phan anh su co
-- =============================================================================
CREATE TABLE trip_completion (
    trip_id                INT            NOT NULL AUTO_INCREMENT,
    trip_code              VARCHAR(25)    NOT NULL,
    checkout_id            INT            NOT NULL,
    return_datetime        DATETIME       NULL,
    start_odometer         INT            NOT NULL,
    end_odometer           INT            NULL,
    total_miles            INT            GENERATED ALWAYS AS (end_odometer - start_odometer) STORED,
    applied_rate_per_mile  DECIMAL(10,2)  NOT NULL COMMENT 'Historical rate snapshot at checkout/completion',
    total_charge           DECIMAL(12,2)  GENERATED ALWAYS AS ((end_odometer - start_odometer) * applied_rate_per_mile) STORED,
    fuel_gallons_purchased DECIMAL(8,2)   NOT NULL DEFAULT 0.00,
    fuel_cost              DECIMAL(10,2)  NOT NULL DEFAULT 0.00,
    credit_card_enc        VARBINARY(255) NULL COMMENT 'AES-256-CBC encrypted Tiny College fuel credit card',
    credit_card_iv         VARBINARY(16)  NULL COMMENT 'Unique 16-byte random IV per row',
    credit_card_last4      CHAR(4)        NULL COMMENT 'Last 4 digits for PCI-safe audit masking',
    receipt_attached       BOOLEAN        NOT NULL DEFAULT FALSE,
    maintenance_complaints TEXT           NULL,
    trip_status            ENUM('OPEN','COMPLETED','BILLED') NOT NULL DEFAULT 'OPEN',
    CONSTRAINT pk_trip_completion PRIMARY KEY (trip_id),
    CONSTRAINT uq_trip_code UNIQUE (trip_code),
    CONSTRAINT uq_trip_checkout UNIQUE (checkout_id),
    CONSTRAINT fk_trip_checkout FOREIGN KEY (checkout_id)
        REFERENCES checkout (checkout_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT chk_trip_start_odo CHECK (start_odometer >= 0),
    CONSTRAINT chk_trip_end_odo CHECK (end_odometer IS NULL OR end_odometer >= start_odometer),
    CONSTRAINT chk_trip_rate_pos CHECK (applied_rate_per_mile > 0.00),
    CONSTRAINT chk_trip_fuel_nonneg CHECK (fuel_gallons_purchased >= 0.00 AND fuel_cost >= 0.00),
    CONSTRAINT chk_trip_fuel_card_rule CHECK (
        fuel_gallons_purchased = 0.00
        OR (
            fuel_cost > 0.00
            AND credit_card_enc IS NOT NULL
            AND credit_card_iv IS NOT NULL
            AND OCTET_LENGTH(credit_card_iv) = 16
            AND credit_card_last4 IS NOT NULL
            AND CHAR_LENGTH(credit_card_last4) = 4
            AND receipt_attached = TRUE
        )
    ),
    CONSTRAINT chk_trip_completed_fields CHECK (
        trip_status = 'OPEN'
        OR (return_datetime IS NOT NULL AND end_odometer IS NOT NULL)
    )
) ENGINE=InnoDB COMMENT='Phieu hoan thanh chuyen di, cong-to-met, nhien lieu & phan anh ky thuat';

-- =============================================================================
-- 9. DEPARTMENT_BILLING (So Hach toan Chi phi & Cong no noi bo theo Khoa)
--    Ho tro ca phan bo chi phi 100% hoac chia se chi phi lien khoa (cost-sharing)
-- =============================================================================
CREATE TABLE department_billing (
    billing_id            INT               NOT NULL AUTO_INCREMENT,
    billing_code          VARCHAR(25)       NOT NULL,
    trip_id               INT               NOT NULL,
    dept_id               INT               NOT NULL,
    cost_share_pct        DECIMAL(5,2)      NOT NULL DEFAULT 100.00,
    billing_date          DATE              NOT NULL,
    fiscal_year           SMALLINT UNSIGNED GENERATED ALWAYS AS (YEAR(billing_date)) STORED,
    fiscal_quarter        TINYINT UNSIGNED  GENERATED ALWAYS AS (QUARTER(billing_date)) STORED,
    billed_mileage_amount DECIMAL(12,2)     NOT NULL,
    billed_fuel_amount    DECIMAL(10,2)     NOT NULL DEFAULT 0.00,
    total_billed_amount   DECIMAL(12,2)     GENERATED ALWAYS AS (billed_mileage_amount + billed_fuel_amount) STORED,
    payment_status        ENUM('PENDING','POSTED','SETTLED','DISPUTED') NOT NULL DEFAULT 'POSTED',
    notes                 VARCHAR(255)      NULL,
    CONSTRAINT pk_department_billing PRIMARY KEY (billing_id),
    CONSTRAINT uq_billing_code UNIQUE (billing_code),
    CONSTRAINT uq_billing_trip_dept UNIQUE (trip_id, dept_id),
    CONSTRAINT fk_bill_trip FOREIGN KEY (trip_id)
        REFERENCES trip_completion (trip_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT fk_bill_dept FOREIGN KEY (dept_id)
        REFERENCES department (dept_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT chk_bill_share CHECK (cost_share_pct > 0.00 AND cost_share_pct <= 100.00),
    CONSTRAINT chk_bill_amounts CHECK (billed_mileage_amount >= 0.00 AND billed_fuel_amount >= 0.00)
) ENGINE=InnoDB COMMENT='Hach toan cuoc su dung xe va nhien lieu cho cac Khoa/Phong ban';

-- =============================================================================
-- 10. MAINTENANCE_LOG (Bieu mau Nhat ky Bao tri danh so thu tu truoc)
-- =============================================================================
CREATE TABLE maintenance_log (
    maint_log_id            INT          NOT NULL AUTO_INCREMENT,
    maint_log_no            VARCHAR(25)  NOT NULL COMMENT 'Pre-numbered Maintenance Log Form ID',
    vehicle_id              INT          NOT NULL,
    triggered_by_trip_id    INT          NULL COMMENT 'Lien ket toi chuyen di phat sinh phan anh su co (neu co)',
    initial_entry_date      DATE         NOT NULL,
    preliminary_description VARCHAR(255) NOT NULL,
    maintenance_type        ENUM('PREVENTIVE','CORRECTIVE','INSPECTION','EMERGENCY') NOT NULL DEFAULT 'PREVENTIVE',
    priority                ENUM('LOW','MEDIUM','HIGH','CRITICAL') NOT NULL DEFAULT 'MEDIUM',
    log_status              ENUM('OPEN','IN_PROGRESS','COMPLETED','CANCELLED') NOT NULL DEFAULT 'OPEN',
    completion_date         DATE         NULL,
    inspector_emp_id        INT          NULL COMMENT 'Tho may co chung chi kiem dinh ky nghiem thu xuat xuong',
    release_notes           VARCHAR(255) NULL,
    CONSTRAINT pk_maintenance_log PRIMARY KEY (maint_log_id),
    CONSTRAINT uq_maint_log_no UNIQUE (maint_log_no),
    CONSTRAINT fk_mlog_vehicle FOREIGN KEY (vehicle_id)
        REFERENCES vehicle (vehicle_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT fk_mlog_trip FOREIGN KEY (triggered_by_trip_id)
        REFERENCES trip_completion (trip_id)
        ON UPDATE CASCADE
        ON DELETE SET NULL,
    CONSTRAINT fk_mlog_inspector FOREIGN KEY (inspector_emp_id)
        REFERENCES tfbs_employee (emp_id)
        ON UPDATE RESTRICT
        ON DELETE RESTRICT,
    CONSTRAINT chk_mlog_dates CHECK (completion_date IS NULL OR completion_date >= initial_entry_date),
    CONSTRAINT chk_mlog_completed_rule CHECK (
        (log_status = 'COMPLETED' AND completion_date IS NOT NULL AND inspector_emp_id IS NOT NULL)
        OR (log_status <> 'COMPLETED')
    )
) ENGINE=InnoDB COMMENT='Nhat ky bao tri tong quat va xac nhan nghiem thu xuat xuong';

-- =============================================================================
-- 11. MAINTENANCE_DETAIL (Phieu Chi tiet Bao tri - Nhieu dong hang muc / 1 Log)
-- =============================================================================
CREATE TABLE maintenance_detail (
    detail_id        INT               NOT NULL AUTO_INCREMENT,
    maint_log_id     INT               NOT NULL,
    line_no          SMALLINT UNSIGNED NOT NULL,
    work_description VARCHAR(255)      NOT NULL,
    mechanic_emp_id  INT               NOT NULL COMMENT 'Tho may truc tiep thuc hien hang muc',
    work_date        DATE              NOT NULL,
    labor_hours      DECIMAL(6,2)      NOT NULL,
    labor_rate       DECIMAL(8,2)      NOT NULL COMMENT 'Historical labor rate snapshot',
    labor_cost       DECIMAL(10,2)     GENERATED ALWAYS AS (labor_hours * labor_rate) STORED,
    item_status      ENUM('PENDING','IN_PROGRESS','DONE') NOT NULL DEFAULT 'DONE',
    CONSTRAINT pk_maintenance_detail PRIMARY KEY (detail_id),
    CONSTRAINT uq_maint_detail_line UNIQUE (maint_log_id, line_no),
    CONSTRAINT fk_mdet_log FOREIGN KEY (maint_log_id)
        REFERENCES maintenance_log (maint_log_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT fk_mdet_mechanic FOREIGN KEY (mechanic_emp_id)
        REFERENCES tfbs_employee (emp_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT chk_mdet_line_no CHECK (line_no >= 1),
    CONSTRAINT chk_mdet_hours_pos CHECK (labor_hours > 0.00),
    CONSTRAINT chk_mdet_rate_pos CHECK (labor_rate > 0.00)
) ENGINE=InnoDB COMMENT='Cac hang muc cong viec chi tiet trong moi phieu bao tri';

-- =============================================================================
-- 12. PART (Danh muc Phu tung Ton kho Trung tam TFBS)
-- =============================================================================
CREATE TABLE part (
    part_id         INT           NOT NULL AUTO_INCREMENT,
    part_code       VARCHAR(25)   NOT NULL,
    part_name       VARCHAR(120)  NOT NULL,
    part_category   ENUM('ENGINE','BRAKES','TIRES','ELECTRICAL','FLUIDS','FILTERS','SUSPENSION','BODY') NOT NULL,
    unit_of_measure VARCHAR(20)   NOT NULL DEFAULT 'EA',
    unit_cost       DECIMAL(10,2) NOT NULL,
    qty_on_hand     INT           NOT NULL DEFAULT 0,
    reorder_level   INT           NOT NULL DEFAULT 5,
    supplier_name   VARCHAR(100)  NOT NULL,
    bin_location    VARCHAR(25)   NOT NULL,
    CONSTRAINT pk_part PRIMARY KEY (part_id),
    CONSTRAINT uq_part_code UNIQUE (part_code),
    CONSTRAINT chk_part_cost_pos CHECK (unit_cost > 0.00),
    CONSTRAINT chk_part_qty_nonneg CHECK (qty_on_hand >= 0),
    CONSTRAINT chk_part_reorder_nonneg CHECK (reorder_level >= 0)
) ENGINE=InnoDB COMMENT='Kho vat tu phu tung thay the phuc vu sua chua bao duong';

-- =============================================================================
-- 13. PARTS_USAGE (Phieu Su dung & Xuat kho Phu tung gan voi Hang muc Bao tri)
-- =============================================================================
CREATE TABLE parts_usage (
    usage_id           INT           NOT NULL AUTO_INCREMENT,
    usage_form_no      VARCHAR(25)   NOT NULL,
    detail_id          INT           NOT NULL COMMENT 'Tham chieu hang muc chi tiet (tu do suy ra maint_log_id - chuan 3NF)',
    part_id            INT           NOT NULL,
    issued_by_emp_id   INT           NOT NULL COMMENT 'Quan ly kho / Nhan vien TFBS xuat phu tung',
    qty_used           INT           NOT NULL,
    unit_cost_at_issue DECIMAL(10,2) NOT NULL COMMENT 'Historical unit cost snapshot at issue time',
    total_part_cost    DECIMAL(12,2) GENERATED ALWAYS AS (qty_used * unit_cost_at_issue) STORED,
    issued_date        DATE          NOT NULL,
    notes              VARCHAR(255)  NULL,
    CONSTRAINT pk_parts_usage PRIMARY KEY (usage_id),
    CONSTRAINT uq_parts_usage_form UNIQUE (usage_form_no),
    CONSTRAINT fk_pu_detail FOREIGN KEY (detail_id)
        REFERENCES maintenance_detail (detail_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT fk_pu_part FOREIGN KEY (part_id)
        REFERENCES part (part_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT fk_pu_issuer FOREIGN KEY (issued_by_emp_id)
        REFERENCES tfbs_employee (emp_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT chk_pu_qty_pos CHECK (qty_used > 0),
    CONSTRAINT chk_pu_cost_pos CHECK (unit_cost_at_issue > 0.00)
) ENGINE=InnoDB COMMENT='Chi tiet xuat kho phu tung cho tung hang muc bao tri';

-- =============================================================================
-- 14. AUDIT_LOG (Nhat ky Kiem toan Bao mat & Bien dong Nghiep vu)
-- =============================================================================
CREATE TABLE audit_log (
    audit_id         BIGINT       NOT NULL AUTO_INCREMENT,
    table_name       VARCHAR(64)  NOT NULL,
    operation_type   ENUM('INSERT','UPDATE','DELETE','DECRYPT','SECURITY') NOT NULL,
    record_id        VARCHAR(50)  NOT NULL,
    actor_user       VARCHAR(100) NOT NULL,
    action_timestamp DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    action_summary   VARCHAR(500) NOT NULL,
    CONSTRAINT pk_audit_log PRIMARY KEY (audit_id)
) ENGINE=InnoDB COMMENT='Bang luu vet kiem toan cho bao mat, giai ma va giao dich tai chinh';

-- =============================================================================
-- PERFORMANCE INDEXES (Toi uu hoa cho 5 View va 10 Truy van phan tich)
-- =============================================================================
CREATE INDEX idx_faculty_dept_active        ON faculty (dept_id, is_active);
CREATE INDEX idx_emp_role_inspection        ON tfbs_employee (emp_role, has_inspection_auth, is_active);
CREATE INDEX idx_vehicle_type_status_odo    ON vehicle (vehicle_type_id, status, current_odometer);
CREATE INDEX idx_vehicle_status_last_maint  ON vehicle (status, last_maintenance_date);
CREATE INDEX idx_res_status_dates           ON reservation (reservation_status, requested_departure_date, expected_return_date);
CREATE INDEX idx_res_faculty_dates          ON reservation (faculty_id, requested_departure_date);
CREATE INDEX idx_res_dept_vtype             ON reservation (billing_dept_id, vehicle_type_id);
CREATE INDEX idx_checkout_vehicle_dt        ON checkout (vehicle_id, checkout_datetime);
CREATE INDEX idx_trip_status_return         ON trip_completion (trip_status, return_datetime);
CREATE INDEX idx_trip_fuel_audit            ON trip_completion (fuel_gallons_purchased, return_datetime);
CREATE INDEX idx_billing_dept_period        ON department_billing (dept_id, fiscal_year, fiscal_quarter, payment_status);
CREATE INDEX idx_mlog_vehicle_status_dates  ON maintenance_log (vehicle_id, log_status, initial_entry_date);
CREATE INDEX idx_mlog_inspector             ON maintenance_log (inspector_emp_id, completion_date);
CREATE INDEX idx_mdet_mechanic_date         ON maintenance_detail (mechanic_emp_id, work_date);
CREATE INDEX idx_pu_part_date               ON parts_usage (part_id, issued_date);
CREATE INDEX idx_audit_table_time           ON audit_log (table_name, action_timestamp);

-- =============================================================================
-- BUSINESS-RULE TRIGGERS (Rang buoc toan ven lien bang cap do DBMS Engine)
-- =============================================================================
DELIMITER $$

-- Trigger 1A: Kiem tra quyen kiem dinh cua tho may khi INSERT maintenance_log
CREATE TRIGGER trg_maint_log_check_inspector_ins
BEFORE INSERT ON maintenance_log
FOR EACH ROW
BEGIN
    DECLARE v_has_auth BOOLEAN DEFAULT FALSE;
    DECLARE v_is_active BOOLEAN DEFAULT FALSE;
    DECLARE v_cert_exp DATE DEFAULT NULL;

    IF NEW.inspector_emp_id IS NOT NULL THEN
        SELECT has_inspection_auth, is_active, cert_expiry_date
          INTO v_has_auth, v_is_active, v_cert_exp
          FROM tfbs_employee
         WHERE emp_id = NEW.inspector_emp_id;

        IF v_has_auth IS NULL OR v_has_auth = FALSE OR v_is_active = FALSE THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'VIOLATION: Only an active TFBS mechanic/supervisor with inspection authorization can sign off maintenance release.';
        END IF;

        IF v_cert_exp IS NOT NULL AND NEW.completion_date IS NOT NULL AND v_cert_exp < NEW.completion_date THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'VIOLATION: Inspector certification expired prior to maintenance completion date.';
        END IF;
    END IF;
END$$

-- Trigger 1B: Kiem tra quyen kiem dinh cua tho may khi UPDATE maintenance_log
CREATE TRIGGER trg_maint_log_check_inspector_upd
BEFORE UPDATE ON maintenance_log
FOR EACH ROW
BEGIN
    DECLARE v_has_auth BOOLEAN DEFAULT FALSE;
    DECLARE v_is_active BOOLEAN DEFAULT FALSE;
    DECLARE v_cert_exp DATE DEFAULT NULL;

    IF NEW.inspector_emp_id IS NOT NULL THEN
        SELECT has_inspection_auth, is_active, cert_expiry_date
          INTO v_has_auth, v_is_active, v_cert_exp
          FROM tfbs_employee
         WHERE emp_id = NEW.inspector_emp_id;

        IF v_has_auth IS NULL OR v_has_auth = FALSE OR v_is_active = FALSE THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'VIOLATION: Only an active TFBS mechanic/supervisor with inspection authorization can sign off maintenance release.';
        END IF;

        IF v_cert_exp IS NOT NULL AND NEW.completion_date IS NOT NULL AND v_cert_exp < NEW.completion_date THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'VIOLATION: Inspector certification expired prior to maintenance completion date.';
        END IF;
    END IF;
END$$

-- Trigger 2: Kiem tra nhan vien ban giao xe tren phieu Checkout phai thuoc bo phan dieu phoi/giam sat
CREATE TRIGGER trg_checkout_validate_dispatcher
BEFORE INSERT ON checkout
FOR EACH ROW
BEGIN
    DECLARE v_role VARCHAR(30);
    DECLARE v_active BOOLEAN;

    SELECT emp_role, is_active
      INTO v_role, v_active
      FROM tfbs_employee
     WHERE emp_id = NEW.dispatcher_emp_id;

    IF v_active = FALSE OR v_role NOT IN ('DISPATCHER', 'SUPERVISOR') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'VIOLATION: Vehicle checkout must be co-signed by an active TFBS Dispatcher or Supervisor.';
    END IF;
END$$

-- Trigger 3: Kiem tra tho may tren Maintenance Detail phai la MECHANIC hoac SUPERVISOR
CREATE TRIGGER trg_maint_detail_validate_mechanic
BEFORE INSERT ON maintenance_detail
FOR EACH ROW
BEGIN
    DECLARE v_role VARCHAR(30);
    DECLARE v_log_date DATE;

    SELECT emp_role INTO v_role FROM tfbs_employee WHERE emp_id = NEW.mechanic_emp_id;
    IF v_role NOT IN ('MECHANIC', 'SUPERVISOR') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'VIOLATION: Maintenance work items must be assigned to a TFBS Mechanic or Supervisor.';
    END IF;

    SELECT initial_entry_date INTO v_log_date FROM maintenance_log WHERE maint_log_id = NEW.maint_log_id;
    IF NEW.work_date < v_log_date THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'VIOLATION: Maintenance detail work_date cannot precede maintenance_log initial_entry_date.';
    END IF;
END$$

-- Trigger 4: Ghi nhan Audit Log tu dong khi hoan tat chuyen di (cap nhat trang thai tu OPEN -> COMPLETED/BILLED)
CREATE TRIGGER trg_trip_completion_audit_upd
AFTER UPDATE ON trip_completion
FOR EACH ROW
BEGIN
    IF OLD.trip_status <> NEW.trip_status THEN
        INSERT INTO audit_log (table_name, operation_type, record_id, actor_user, action_summary)
        VALUES (
            'trip_completion',
            'UPDATE',
            CAST(NEW.trip_id AS CHAR),
            CURRENT_USER(),
            CONCAT(
                'Trip ', NEW.trip_code, ' status changed ', OLD.trip_status, ' -> ', NEW.trip_status,
                '; miles=', COALESCE(NEW.total_miles, 0),
                '; charge=$', COALESCE(NEW.total_charge, 0.00),
                '; fuel_gal=', NEW.fuel_gallons_purchased
            )
        );
    END IF;
END$$

-- Trigger 5: Ghi nhan Audit Log tu dong khi nghiem thu xuat xuong bao tri
CREATE TRIGGER trg_maint_log_release_audit
AFTER UPDATE ON maintenance_log
FOR EACH ROW
BEGIN
    IF OLD.log_status <> 'COMPLETED' AND NEW.log_status = 'COMPLETED' THEN
        INSERT INTO audit_log (table_name, operation_type, record_id, actor_user, action_summary)
        VALUES (
            'maintenance_log',
            'UPDATE',
            CAST(NEW.maint_log_id AS CHAR),
            CURRENT_USER(),
            CONCAT(
                'Maintenance log ', NEW.maint_log_no, ' released for vehicle_id=', NEW.vehicle_id,
                ' by inspector_emp_id=', NEW.inspector_emp_id,
                ' on ', NEW.completion_date
            )
        );
    END IF;
END$$

DELIMITER ;

-- Khoi phuc Safe Updates ve mac dinh cua MySQL Workbench sau khi chay xong
SET SQL_SAFE_UPDATES = 1;
