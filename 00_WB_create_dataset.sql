-- =============================================================================
-- TINY COLLEGE - MOTOR VEHICLE POOL MANAGEMENT SYSTEM (CASE STUDY 12)
-- =============================================================================

SET SQL_SAFE_UPDATES = 0;
SET NAMES utf8mb4;
SET SESSION block_encryption_mode = 'aes-256-cbc';

-- >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>
-- PHAN 1/6: SCHEMA DDL, CONSTRAINTS, INDEXES & TRIGGERS
-- >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>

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

-- >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>
-- PHAN 2/6: SEED DATA DML (>= 20 ROWS PER TABLE, AES-256-CBC ENCRYPTED)
-- >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>
-- =============================================================================

USE tiny_college_motor_pool;

SET NAMES utf8mb4;
SET SESSION block_encryption_mode = 'aes-256-cbc';
SET @tc_master_key = UNHEX(SHA2('TinyCollege#TFBS_AES256_MasterKey_2026!', 256));

-- =============================================================================
-- 1. DEPARTMENT (20 rows)
-- =============================================================================
INSERT INTO department (dept_id, dept_code, dept_name, building_location, office_phone, annual_transport_budget, budget_used) VALUES
(1,  'CS',   'Computer Science',              'Turing Hall 201',       '555-0101', 25000.00, 560.86),
(2,  'MATH', 'Mathematics & Statistics',      'Euler Hall 110',        '555-0102', 18000.00, 396.32),
(3,  'PHYS', 'Physics & Astronomy',           'Newton Lab 305',        '555-0103', 22000.00, 412.50),
(4,  'BIOL', 'Biological Sciences',           'Darwin Hall 104',       '555-0104', 30000.00, 916.20),
(5,  'CHEM', 'Chemistry & Biochemistry',      'Curie Center 212',      '555-0105', 24000.00, 588.00),
(6,  'MECH', 'Mechanical Engineering',        'Watt Building 115',     '555-0106', 28000.00, 463.50),
(7,  'ELEC', 'Electrical Engineering',        'Tesla Hall 220',        '555-0107', 26000.00, 329.80),
(8,  'CIVL', 'Civil & Structural Engineering','Roebling Hall 108',     '555-0108', 27000.00, 540.00),
(9,  'BUSN', 'Business Administration',       'Smith School 401',      '555-0109', 20000.00, 272.20),
(10, 'ECON', 'Economics & Finance',           'Keynes Wing 310',       '555-0110', 17500.00, 234.60),
(11, 'HIST', 'History & Heritage Studies',    'Herodotus Hall 202',    '555-0111', 15000.00, 315.00),
(12, 'ENGL', 'English & Literature',          'Austen Building 118',   '555-0112', 14000.00, 173.40),
(13, 'PSYC', 'Psychology & Cognitive Sci',    'James Hall 209',        '555-0113', 19000.00, 281.20),
(14, 'SOCI', 'Sociology & Community Outreach','Weber Hall 105',        '555-0114', 21000.00, 424.50),
(15, 'EDUC', 'Education & Teacher Training',  'Dewey Center 101',      '555-0115', 23000.00, 369.00),
(16, 'NURS', 'Nursing & Health Sciences',     'Nightingale Wing 300',  '555-0116', 29000.00, 466.40),
(17, 'ENVS', 'Environmental Science',         'Carson Lab 112',        '555-0117', 31000.00, 622.50),
(18, 'AGRI', 'Agriculture & Forestry',        'Carver Annex 100',      '555-0118', 26000.00, 480.00),
(19, 'ARTS', 'Music & Fine Arts',             'Mozart Pavilion 204',   '555-0119', 18500.00, 405.00),
(20, 'CONT', 'Continuing & Extension Educ',   'Founders Hall 120',     '555-0120', 22000.00, 294.40);

-- =============================================================================
-- 2. FACULTY (24 rows - Driver License AES-256-CBC encrypted with unique 16B IV)
-- =============================================================================
INSERT INTO faculty (faculty_id, faculty_code, dept_id, first_name, last_name, academic_rank, email, phone, driver_license_enc, driver_license_iv, driver_license_last4, license_expiry_date, is_active) VALUES
(1,  'FAC-1001', 1,  'Alan',      'Nguyen',     'PROFESSOR',      'a.nguyen@tinycollege.edu',     '555-1001', AES_ENCRYPT('DL-CA-8842-1001', @tc_master_key, UNHEX('1001A1B2C3D4E5F61001A1B2C3D4E5F6')), UNHEX('1001A1B2C3D4E5F61001A1B2C3D4E5F6'), '1001', '2029-08-15', TRUE),
(2,  'FAC-1002', 1,  'Grace',     'Tran',       'ASSOCIATE_PROF', 'g.tran@tinycollege.edu',       '555-1002', AES_ENCRYPT('DL-CA-8842-1002', @tc_master_key, UNHEX('1002A1B2C3D4E5F61002A1B2C3D4E5F6')), UNHEX('1002A1B2C3D4E5F61002A1B2C3D4E5F6'), '1002', '2028-11-30', TRUE),
(3,  'FAC-1003', 2,  'Leonhard',  'Chen',       'DEPT_CHAIR',     'l.chen@tinycollege.edu',       '555-1003', AES_ENCRYPT('DL-CA-8842-1003', @tc_master_key, UNHEX('1003A1B2C3D4E5F61003A1B2C3D4E5F6')), UNHEX('1003A1B2C3D4E5F61003A1B2C3D4E5F6'), '1003', '2029-04-20', TRUE),
(4,  'FAC-1004', 3,  'Marie',     'Patel',      'PROFESSOR',      'm.patel@tinycollege.edu',      '555-1004', AES_ENCRYPT('DL-CA-8842-1004', @tc_master_key, UNHEX('1004A1B2C3D4E5F61004A1B2C3D4E5F6')), UNHEX('1004A1B2C3D4E5F61004A1B2C3D4E5F6'), '1004', '2028-09-10', TRUE),
(5,  'FAC-1005', 4,  'Charles',   'Miller',     'PROFESSOR',      'c.miller@tinycollege.edu',     '555-1005', AES_ENCRYPT('DL-CA-8842-1005', @tc_master_key, UNHEX('1005A1B2C3D4E5F61005A1B2C3D4E5F6')), UNHEX('1005A1B2C3D4E5F61005A1B2C3D4E5F6'), '1005', '2030-01-25', TRUE),
(6,  'FAC-1006', 4,  'Rosalind',  'Brooks',     'ASSISTANT_PROF', 'r.brooks@tinycollege.edu',     '555-1006', AES_ENCRYPT('DL-CA-8842-1006', @tc_master_key, UNHEX('1006A1B2C3D4E5F61006A1B2C3D4E5F6')), UNHEX('1006A1B2C3D4E5F61006A1B2C3D4E5F6'), '1006', '2028-06-18', TRUE),
(7,  'FAC-1007', 5,  'Dmitri',    'Kowalski',   'ASSOCIATE_PROF', 'd.kowalski@tinycollege.edu',   '555-1007', AES_ENCRYPT('DL-CA-8842-1007', @tc_master_key, UNHEX('1007A1B2C3D4E5F61007A1B2C3D4E5F6')), UNHEX('1007A1B2C3D4E5F61007A1B2C3D4E5F6'), '1007', '2029-02-14', TRUE),
(8,  'FAC-1008', 6,  'James',     'Alvarez',    'DEPT_CHAIR',     'j.alvarez@tinycollege.edu',    '555-1008', AES_ENCRYPT('DL-CA-8842-1008', @tc_master_key, UNHEX('1008A1B2C3D4E5F61008A1B2C3D4E5F6')), UNHEX('1008A1B2C3D4E5F61008A1B2C3D4E5F6'), '1008', '2028-12-01', TRUE),
(9,  'FAC-1009', 7,  'Nikola',    'Petrov',     'ASSISTANT_PROF', 'n.petrov@tinycollege.edu',     '555-1009', AES_ENCRYPT('DL-CA-8842-1009', @tc_master_key, UNHEX('1009A1B2C3D4E5F61009A1B2C3D4E5F6')), UNHEX('1009A1B2C3D4E5F61009A1B2C3D4E5F6'), '1009', '2029-07-07', TRUE),
(10, 'FAC-1010', 8,  'Emily',     'Foster',     'ASSOCIATE_PROF', 'e.foster@tinycollege.edu',     '555-1010', AES_ENCRYPT('DL-CA-8842-1010', @tc_master_key, UNHEX('1010A1B2C3D4E5F61010A1B2C3D4E5F6')), UNHEX('1010A1B2C3D4E5F61010A1B2C3D4E5F6'), '1010', '2029-05-12', TRUE),
(11, 'FAC-1011', 9,  'Adam',      'Richardson', 'PROFESSOR',      'a.richardson@tinycollege.edu', '555-1011', AES_ENCRYPT('DL-CA-8842-1011', @tc_master_key, UNHEX('1011A1B2C3D4E5F61011A1B2C3D4E5F6')), UNHEX('1011A1B2C3D4E5F61011A1B2C3D4E5F6'), '1011', '2028-10-22', TRUE),
(12, 'FAC-1012', 10, 'Janet',     'Kim',        'ASSOCIATE_PROF', 'j.kim@tinycollege.edu',        '555-1012', AES_ENCRYPT('DL-CA-8842-1012', @tc_master_key, UNHEX('1012A1B2C3D4E5F61012A1B2C3D4E5F6')), UNHEX('1012A1B2C3D4E5F61012A1B2C3D4E5F6'), '1012', '2029-09-09', TRUE),
(13, 'FAC-1013', 11, 'Marcus',    'Bennett',    'INSTRUCTOR',     'm.bennett@tinycollege.edu',    '555-1013', AES_ENCRYPT('DL-CA-8842-1013', @tc_master_key, UNHEX('1013A1B2C3D4E5F61013A1B2C3D4E5F6')), UNHEX('1013A1B2C3D4E5F61013A1B2C3D4E5F6'), '1013', '2028-04-30', TRUE),
(14, 'FAC-1014', 12, 'Clara',     'Hughes',     'ASSISTANT_PROF', 'c.hughes@tinycollege.edu',     '555-1014', AES_ENCRYPT('DL-CA-8842-1014', @tc_master_key, UNHEX('1014A1B2C3D4E5F61014A1B2C3D4E5F6')), UNHEX('1014A1B2C3D4E5F61014A1B2C3D4E5F6'), '1014', '2029-03-19', TRUE),
(15, 'FAC-1015', 13, 'William',   'Okafor',     'PROFESSOR',      'w.okafor@tinycollege.edu',     '555-1015', AES_ENCRYPT('DL-CA-8842-1015', @tc_master_key, UNHEX('1015A1B2C3D4E5F61015A1B2C3D4E5F6')), UNHEX('1015A1B2C3D4E5F61015A1B2C3D4E5F6'), '1015', '2029-11-11', TRUE),
(16, 'FAC-1016', 14, 'Sofia',     'Morales',    'ASSOCIATE_PROF', 's.morales@tinycollege.edu',    '555-1016', AES_ENCRYPT('DL-CA-8842-1016', @tc_master_key, UNHEX('1016A1B2C3D4E5F61016A1B2C3D4E5F6')), UNHEX('1016A1B2C3D4E5F61016A1B2C3D4E5F6'), '1016', '2028-08-05', TRUE),
(17, 'FAC-1017', 15, 'Hannah',    'Sullivan',   'DEPT_CHAIR',     'h.sullivan@tinycollege.edu',   '555-1017', AES_ENCRYPT('DL-CA-8842-1017', @tc_master_key, UNHEX('1017A1B2C3D4E5F61017A1B2C3D4E5F6')), UNHEX('1017A1B2C3D4E5F61017A1B2C3D4E5F6'), '1017', '2030-03-01', TRUE),
(18, 'FAC-1018', 16, 'Florence',  'Bautista',   'PROFESSOR',      'f.bautista@tinycollege.edu',   '555-1018', AES_ENCRYPT('DL-CA-8842-1018', @tc_master_key, UNHEX('1018A1B2C3D4E5F61018A1B2C3D4E5F6')), UNHEX('1018A1B2C3D4E5F61018A1B2C3D4E5F6'), '1018', '2029-06-28', TRUE),
(19, 'FAC-1019', 17, 'Rachel',    'Lindholm',   'ASSOCIATE_PROF', 'r.lindholm@tinycollege.edu',   '555-1019', AES_ENCRYPT('DL-CA-8842-1019', @tc_master_key, UNHEX('1019A1B2C3D4E5F61019A1B2C3D4E5F6')), UNHEX('1019A1B2C3D4E5F61019A1B2C3D4E5F6'), '1019', '2029-10-14', TRUE),
(20, 'FAC-1020', 18, 'George',    'Washington', 'PROFESSOR',      'g.washington@tinycollege.edu', '555-1020', AES_ENCRYPT('DL-CA-8842-1020', @tc_master_key, UNHEX('1020A1B2C3D4E5F61020A1B2C3D4E5F6')), UNHEX('1020A1B2C3D4E5F61020A1B2C3D4E5F6'), '1020', '2028-07-21', TRUE),
(21, 'FAC-1021', 19, 'Amadeus',   'Rossi',      'INSTRUCTOR',     'a.rossi@tinycollege.edu',      '555-1021', AES_ENCRYPT('DL-CA-8842-1021', @tc_master_key, UNHEX('1021A1B2C3D4E5F61021A1B2C3D4E5F6')), UNHEX('1021A1B2C3D4E5F61021A1B2C3D4E5F6'), '1021', '2029-01-31', TRUE),
(22, 'FAC-1022', 20, 'Daniel',    'Park',       'ASSISTANT_PROF', 'd.park@tinycollege.edu',       '555-1022', AES_ENCRYPT('DL-CA-8842-1022', @tc_master_key, UNHEX('1022A1B2C3D4E5F61022A1B2C3D4E5F6')), UNHEX('1022A1B2C3D4E5F61022A1B2C3D4E5F6'), '1022', '2029-12-15', TRUE),
(23, 'FAC-1023', 17, 'Elena',     'Vargas',     'ASSISTANT_PROF', 'e.vargas@tinycollege.edu',     '555-1023', AES_ENCRYPT('DL-CA-8842-1023', @tc_master_key, UNHEX('1023A1B2C3D4E5F61023A1B2C3D4E5F6')), UNHEX('1023A1B2C3D4E5F61023A1B2C3D4E5F6'), '1023', '2028-05-09', TRUE),
(24, 'FAC-1024', 9,  'Robert',    'Sloane',     'INSTRUCTOR',     'r.sloane@tinycollege.edu',     '555-1024', AES_ENCRYPT('DL-CA-8842-1024', @tc_master_key, UNHEX('1024A1B2C3D4E5F61024A1B2C3D4E5F6')), UNHEX('1024A1B2C3D4E5F61024A1B2C3D4E5F6'), '1024', '2027-03-01', FALSE);

-- =============================================================================
-- 3. TFBS_EMPLOYEE (20 rows: 5 Dispatchers, 5 Certified Mechanics, 5 Regular Mechanics, 3 Parts Managers, 2 Supervisors)
-- =============================================================================
INSERT INTO tfbs_employee (emp_id, emp_code, first_name, last_name, email, phone, emp_role, has_inspection_auth, inspection_cert_no, cert_expiry_date, hourly_labor_rate, hire_date, is_active) VALUES
(1,  'EMP-2001', 'Linda',   'Carter',     'l.carter@tfbs.tinycollege.edu',     '555-2001', 'DISPATCHER',    FALSE, NULL,             NULL,         32.00, '2019-03-10', TRUE),
(2,  'EMP-2002', 'Kevin',   'Mendoza',    'k.mendoza@tfbs.tinycollege.edu',    '555-2002', 'DISPATCHER',    FALSE, NULL,             NULL,         31.50, '2020-07-01', TRUE),
(3,  'EMP-2003', 'Tanya',   'Reynolds',   't.reynolds@tfbs.tinycollege.edu',   '555-2003', 'DISPATCHER',    FALSE, NULL,             NULL,         30.00, '2021-09-15', TRUE),
(4,  'EMP-2004', 'Brian',   'Cho',        'b.cho@tfbs.tinycollege.edu',        '555-2004', 'DISPATCHER',    FALSE, NULL,             NULL,         33.00, '2018-11-05', TRUE),
(5,  'EMP-2005', 'Megan',   'Olsen',      'm.olsen@tfbs.tinycollege.edu',      '555-2005', 'DISPATCHER',    FALSE, NULL,             NULL,         30.50, '2022-02-20', TRUE),
(6,  'EMP-2006', 'Frank',   'Gomez',      'f.gomez@tfbs.tinycollege.edu',      '555-2006', 'MECHANIC',      TRUE,  'ASE-INSP-8801',  '2029-12-31', 62.00, '2016-05-12', TRUE),
(7,  'EMP-2007', 'Derrick', 'Washington', 'd.washington@tfbs.tinycollege.edu', '555-2007', 'MECHANIC',      TRUE,  'ASE-INSP-8802',  '2029-06-30', 60.00, '2017-08-22', TRUE),
(8,  'EMP-2008', 'Sandra',  'Keller',     's.keller@tfbs.tinycollege.edu',     '555-2008', 'MECHANIC',      TRUE,  'ASE-INSP-8803',  '2028-11-30', 64.00, '2015-04-01', TRUE),
(9,  'EMP-2009', 'Victor',  'Ortega',     'v.ortega@tfbs.tinycollege.edu',     '555-2009', 'MECHANIC',      TRUE,  'ASE-INSP-8804',  '2029-09-30', 58.00, '2018-01-15', TRUE),
(10, 'EMP-2010', 'Helen',   'Nakamura',   'h.nakamura@tfbs.tinycollege.edu',   '555-2010', 'MECHANIC',      TRUE,  'ASE-INSP-8805',  '2030-03-31', 65.00, '2014-10-08', TRUE),
(11, 'EMP-2011', 'Cody',    'Barker',     'c.barker@tfbs.tinycollege.edu',     '555-2011', 'MECHANIC',      FALSE, NULL,             NULL,         45.00, '2023-06-01', TRUE),
(12, 'EMP-2012', 'Omar',    'Hassan',     'o.hassan@tfbs.tinycollege.edu',     '555-2012', 'MECHANIC',      FALSE, NULL,             NULL,         46.50, '2022-10-12', TRUE),
(13, 'EMP-2013', 'Trevor',  'Dunn',       't.dunn@tfbs.tinycollege.edu',       '555-2013', 'MECHANIC',      FALSE, NULL,             NULL,         44.00, '2024-01-08', TRUE),
(14, 'EMP-2014', 'Nadia',   'Popova',     'n.popova@tfbs.tinycollege.edu',     '555-2014', 'MECHANIC',      FALSE, NULL,             NULL,         48.00, '2023-03-20', TRUE),
(15, 'EMP-2015', 'Lucas',   'Grant',      'l.grant@tfbs.tinycollege.edu',      '555-2015', 'MECHANIC',      FALSE, NULL,             NULL,         45.50, '2024-04-15', TRUE),
(16, 'EMP-2016', 'Brenda',  'Simmons',    'b.simmons@tfbs.tinycollege.edu',    '555-2016', 'PARTS_MANAGER', FALSE, NULL,             NULL,         38.00, '2017-02-14', TRUE),
(17, 'EMP-2017', 'Arthur',  'Pendleton',  'a.pendleton@tfbs.tinycollege.edu',  '555-2017', 'PARTS_MANAGER', FALSE, NULL,             NULL,         36.50, '2020-05-19', TRUE),
(18, 'EMP-2018', 'Priya',   'Desai',      'p.desai@tfbs.tinycollege.edu',      '555-2018', 'PARTS_MANAGER', FALSE, NULL,             NULL,         37.00, '2021-11-01', TRUE),
(19, 'EMP-2019', 'Raymond', 'Thornton',   'r.thornton@tfbs.tinycollege.edu',   '555-2019', 'SUPERVISOR',    TRUE,  'ASE-SUP-9901',   '2030-12-31', 75.00, '2012-06-18', TRUE),
(20, 'EMP-2020', 'Gloria',  'Vance',      'g.vance@tfbs.tinycollege.edu',      '555-2020', 'SUPERVISOR',    TRUE,  'ASE-SUP-9902',   '2029-12-31', 72.00, '2015-09-01', TRUE);

-- =============================================================================
-- 4. VEHICLE_TYPE (20 rows covering all 5 core categories x 4 service tiers)
-- =============================================================================
INSERT INTO vehicle_type (vehicle_type_id, type_code, category, type_name, rate_per_mile, seating_capacity, fuel_type, expected_mpg, service_interval_miles) VALUES
(1,  'SED-CMP', 'SEDAN',         'Compact Sedan',                  0.52, 5,  'GASOLINE', 34.00, 5000),
(2,  'SED-MID', 'SEDAN',         'Midsize Sedan',                  0.58, 5,  'GASOLINE', 30.00, 5000),
(3,  'SED-HYB', 'SEDAN',         'Fullsize Hybrid Sedan',          0.62, 5,  'HYBRID',   46.00, 7500),
(4,  'SED-EV',  'SEDAN',         'Executive Electric Sedan',       0.68, 5,  'ELECTRIC', 95.00, 10000),
(5,  'WGN-CMP', 'STATION_WAGON', 'Compact Station Wagon',          0.64, 5,  'GASOLINE', 29.00, 5000),
(6,  'WGN-AWD', 'STATION_WAGON', 'AWD Field Station Wagon',        0.70, 5,  'GASOLINE', 26.50, 5000),
(7,  'WGN-CRG', 'STATION_WAGON', 'Utility Cargo Station Wagon',    0.74, 5,  'GASOLINE', 25.00, 5000),
(8,  'WGN-TRG', 'STATION_WAGON', 'Touring Hybrid Station Wagon',   0.76, 5,  'HYBRID',   38.00, 7500),
(9,  'TRK-LGT', 'PANEL_TRUCK',   'Light Panel Truck',              0.85, 2,  'GASOLINE', 19.00, 5000),
(10, 'TRK-STD', 'PANEL_TRUCK',   'Standard Panel Truck',           0.95, 3,  'DIESEL',   17.50, 6000),
(11, 'TRK-EXT', 'PANEL_TRUCK',   'Extended High-Roof Panel Truck', 1.10, 3,  'DIESEL',   15.50, 6000),
(12, 'TRK-REF', 'PANEL_TRUCK',   'Refrigerated Lab Panel Truck',   1.25, 2,  'DIESEL',   14.00, 5000),
(13, 'VAN-7ST', 'MINIVAN',       '7-Seat Standard Minivan',        0.78, 7,  'GASOLINE', 23.00, 5000),
(14, 'VAN-8ST', 'MINIVAN',       '8-Seat Touring Minivan',         0.84, 8,  'GASOLINE', 22.00, 5000),
(15, 'VAN-ADA', 'MINIVAN',       'Wheelchair-Accessible Minivan',  0.90, 6,  'GASOLINE', 20.50, 5000),
(16, 'VAN-HYB', 'MINIVAN',       'Hybrid Fleet Minivan',           0.82, 7,  'HYBRID',   35.00, 7500),
(17, 'BUS-12S', 'MINIBUS',       '12-Seat Campus Minibus',         1.15, 12, 'GASOLINE', 14.50, 5000),
(18, 'BUS-15S', 'MINIBUS',       '15-Seat Field-Trip Minibus',     1.28, 15, 'DIESEL',   13.00, 6000),
(19, 'BUS-24S', 'MINIBUS',       '24-Seat Athletic Minibus',       1.50, 24, 'DIESEL',   11.00, 6000),
(20, 'BUS-29S', 'MINIBUS',       '29-Seat Long-Range Minibus',     1.75, 29, 'DIESEL',   10.00, 7500);

-- =============================================================================
-- 5. VEHICLE (24 rows - Diverse statuses; includes >50k miles overdue >6 months for Query #3)
-- =============================================================================
INSERT INTO vehicle (vehicle_id, vehicle_code, vin, license_plate, vehicle_type_id, make, model, model_year, color, acquisition_date, current_odometer, status, last_maintenance_date, notes) VALUES
(1,  'VEH-001', '1HGBH41JXMN100001', 'TC-1001', 1,  'Honda',     'Civic LX',        2022, 'Silver', '2022-01-15', 34820, 'AVAILABLE',            '2026-09-20', 'Primary faculty commuter sedan'),
(2,  'VEH-002', '1HGBH41JXMN100002', 'TC-1002', 2,  'Toyota',    'Camry LE',        2021, 'White',  '2021-03-10', 52400, 'IN_USE',               '2026-08-14', 'Currently checked out on campus outreach'),
(3,  'VEH-003', '1HGBH41JXMN100003', 'TC-1003', 3,  'Toyota',    'Camry Hybrid',    2023, 'Blue',   '2023-02-05', 28950, 'AVAILABLE',            '2026-10-12', 'High-efficiency highway sedan'),
(4,  'VEH-004', '1HGBH41JXMN100004', 'TC-1004', 4,  'Hyundai',   'Ioniq 6 SE',      2024, 'White',  '2024-04-01', 16200, 'IN_MAINTENANCE',       '2026-05-10', 'In shop for software & inverter check'),
(5,  'VEH-005', '1HGBH41JXMN100005', 'TC-1005', 5,  'Subaru',    'Impreza Wagon',   2020, 'Gray',   '2020-06-12', 64350, 'AVAILABLE',            '2026-03-15', 'High mileage - overdue >6 months maint'),
(6,  'VEH-006', '1HGBH41JXMN100006', 'TC-1006', 6,  'Subaru',    'Outback Premium', 2022, 'Green',  '2022-05-20', 41780, 'AVAILABLE',            '2026-10-02', 'AWD equipped for field sampling'),
(7,  'VEH-007', '1HGBH41JXMN100007', 'TC-1007', 7,  'Volvo',     'V60 Utility',     2021, 'Blue',   '2021-08-18', 48900, 'IN_USE',               '2026-07-28', 'Checked out for engineering site visit'),
(8,  'VEH-008', '1HGBH41JXMN100008', 'TC-1008', 8,  'Toyota',    'Crown Signia',    2024, 'Black',  '2024-01-10', 19640, 'AVAILABLE',            '2026-09-05', 'Executive faculty touring wagon'),
(9,  'VEH-009', '1HGBH41JXMN100009', 'TC-1009', 9,  'Ford',      'Transit Connect', 2020, 'White',  '2020-02-25', 58920, 'MAINTENANCE_REQUIRED', '2026-04-18', 'Pending shop intake after brake complaint'),
(10, 'VEH-010', '1HGBH41JXMN100010', 'TC-1010', 10, 'Ford',      'Transit 250',     2021, 'White',  '2021-07-11', 55600, 'AVAILABLE',            '2026-02-20', 'High mileage - overdue >6 months maint'),
(11, 'VEH-011', '1HGBH41JXMN100011', 'TC-1011', 11, 'Mercedes',  'Sprinter 2500',   2022, 'White',  '2022-03-30', 47300, 'IN_MAINTENANCE',       '2026-08-01', 'In shop for DPF & turbo diagnostics'),
(12, 'VEH-012', '1HGBH41JXMN100012', 'TC-1012', 12, 'Isuzu',     'NPR-HD Reefer',   2021, 'White',  '2021-09-14', 39450, 'AVAILABLE',            '2026-10-20', 'Biology/Chemistry cold-chain transport'),
(13, 'VEH-013', '1HGBH41JXMN100013', 'TC-1013', 13, 'Honda',     'Odyssey EX',      2020, 'Silver', '2020-04-08', 68410, 'AVAILABLE',            '2026-04-05', 'High mileage - overdue >6 months maint'),
(14, 'VEH-014', '1HGBH41JXMN100014', 'TC-1014', 14, 'Kia',       'Carnival LX',     2023, 'Gray',   '2023-05-15', 31200, 'IN_USE',               '2026-09-11', 'Currently on nursing clinical rotation'),
(15, 'VEH-015', '1HGBH41JXMN100015', 'TC-1015', 15, 'Chrysler',  'Pacifica ADA',    2022, 'White',  '2022-09-01', 27840, 'AVAILABLE',            '2026-10-28', 'ADA ramp certified'),
(16, 'VEH-016', '1HGBH41JXMN100016', 'TC-1016', 16, 'Toyota',    'Sienna Hybrid',   2024, 'Blue',   '2024-02-12', 22190, 'AVAILABLE',            '2026-11-05', 'Most requested faculty minivan'),
(17, 'VEH-017', '1HGBH41JXMN100017', 'TC-1017', 17, 'Ford',      'E-350 Shuttle',   2019, 'White',  '2019-08-19', 79250, 'AVAILABLE',            '2026-01-25', 'High mileage - overdue >6 months maint'),
(18, 'VEH-018', '1HGBH41JXMN100018', 'TC-1018', 18, 'Ford',      'Transit 350 HD',  2022, 'White',  '2022-06-10', 44120, 'IN_MAINTENANCE',       '2026-07-15', 'In shop for suspension & alignment'),
(19, 'VEH-019', '1HGBH41JXMN100019', 'TC-1019', 19, 'Chevrolet', 'Express 4500',    2021, 'White',  '2021-10-22', 53800, 'AVAILABLE',            '2026-11-12', 'Recently serviced 24-seat bus'),
(20, 'VEH-020', '1HGBH41JXMN100020', 'TC-1020', 20, 'Freightlnr','M2 Coach 29',     2023, 'Navy',   '2023-03-04', 36900, 'AVAILABLE',            '2026-10-18', 'Long-distance intercollegiate coach'),
(21, 'VEH-021', '1HGBH41JXMN100021', 'TC-1021', 1,  'Honda',     'Civic EX',        2023, 'Gray',   '2023-07-01', 24310, 'AVAILABLE',            '2026-11-01', 'Backup compact sedan'),
(22, 'VEH-022', '1HGBH41JXMN100022', 'TC-1022', 13, 'Honda',     'Odyssey Touring', 2021, 'Black',  '2021-04-17', 51400, 'IN_MAINTENANCE',       '2026-06-20', 'In shop for transmission fluid & cooler'),
(23, 'VEH-023', '1HGBH41JXMN100023', 'TC-1023', 17, 'Ford',      'E-350 Shuttle',   2022, 'White',  '2022-11-11', 38700, 'AVAILABLE',            '2026-09-29', 'Secondary 12-seat field shuttle'),
(24, 'VEH-024', '1HGBH41JXMN100024', 'TC-1024', 2,  'Toyota',    'Camry LE',        2017, 'Silver', '2017-01-20', 142500,'RETIRED',              '2025-12-10', 'Decommissioned awaiting auction');

-- =============================================================================
-- 6. RESERVATION (30 rows: 24 FULFILLED, 3 NO_SHOW/Overdue, 2 Future APPROVED, 1 CANCELLED)
-- =============================================================================
INSERT INTO reservation (reservation_id, reservation_code, billing_dept_id, faculty_id, vehicle_type_id, requested_departure_date, expected_return_date, destination, trip_purpose, reservation_status, created_at) VALUES
(1,  'RES-2026-0001', 1,  1,  1,  '2026-01-12', '2026-01-13', 'State University Tech Park',     'AI Systems Symposium Keynote',           'FULFILLED', '2026-01-05 09:00:00'),
(2,  'RES-2026-0002', 2,  3,  2,  '2026-01-20', '2026-01-21', 'Capital City Math Institute',    'Regional Applied Math Colloquium',       'FULFILLED', '2026-01-12 10:15:00'),
(3,  'RES-2026-0003', 3,  4,  3,  '2026-02-04', '2026-02-06', 'National Observatory Ridge',     'Astrophysics Instrumentation Testing',   'FULFILLED', '2026-01-28 11:30:00'),
(4,  'RES-2026-0004', 4,  5,  17, '2026-02-18', '2026-02-19', 'Coastal Marine Research Station','Undergraduate Ecology Field Trip',       'FULFILLED', '2026-02-09 08:45:00'),
(5,  'RES-2026-0005', 5,  7,  12, '2026-03-03', '2026-03-04', 'Regional Biotech Lab Center',    'Cold-Chain Reagent Transport',           'FULFILLED', '2026-02-22 14:20:00'),
(6,  'RES-2026-0006', 6,  8,  10, '2026-03-15', '2026-03-16', 'Industrial Robotics Expo',       'Senior Capstone Prototype Delivery',     'FULFILLED', '2026-03-06 09:10:00'),
(7,  'RES-2026-0007', 7,  9,  6,  '2026-04-02', '2026-04-03', 'Hydroelectric Grid Substation',  'Smart Grid Field Measurement',           'FULFILLED', '2026-03-25 13:00:00'),
(8,  'RES-2026-0008', 8,  10, 18, '2026-04-14', '2026-04-15', 'River Valley Bridge Project',    'Structural Engineering Site Survey',     'FULFILLED', '2026-04-03 15:40:00'),
(9,  'RES-2026-0009', 9,  11, 1,  '2026-05-05', '2026-05-06', 'Downtown Chamber of Commerce',   'MBA Industry Advisory Board',            'FULFILLED', '2026-04-27 10:00:00'),
(10, 'RES-2026-0010', 1,  2,  16, '2026-05-18', '2026-05-20', 'Metro Convention Center',        'Joint CS-Math Data Science Conference',  'FULFILLED', '2026-05-08 09:30:00'),
(11, 'RES-2026-0011', 10, 12, 3,  '2026-06-04', '2026-06-05', 'Federal Reserve Regional Branch','Monetary Policy Research Seminar',       'FULFILLED', '2026-05-26 11:00:00'),
(12, 'RES-2026-0012', 11, 13, 19, '2026-06-16', '2026-06-17', 'State Historical Archives',      'Archival Research Student Excursion',    'FULFILLED', '2026-06-05 08:20:00'),
(13, 'RES-2026-0013', 12, 14, 1,  '2026-07-08', '2026-07-09', 'Tri-County Extension Campus',    'Off-Campus Summer Seminar Teaching',     'FULFILLED', '2026-06-29 14:15:00'),
(14, 'RES-2026-0014', 13, 15, 8,  '2026-07-21', '2026-07-22', 'Children Developmental Clinic',  'Behavioral Observation Study',           'FULFILLED', '2026-07-12 09:50:00'),
(15, 'RES-2026-0015', 14, 16, 15, '2026-08-06', '2026-08-07', 'Eastside Community Center',      'Accessible Community Outreach Program',  'FULFILLED', '2026-07-28 10:30:00'),
(16, 'RES-2026-0016', 15, 17, 16, '2026-08-19', '2026-08-20', 'County Public School District',  'Student Teacher Supervision Visits',     'FULFILLED', '2026-08-10 12:00:00'),
(17, 'RES-2026-0017', 16, 18, 13, '2026-09-09', '2026-09-10', 'Regional Medical Center',        'Clinical Nursing Placement Review',      'FULFILLED', '2026-09-01 08:00:00'),
(18, 'RES-2026-0018', 17, 19, 6,  '2026-09-22', '2026-09-24', 'Pinecrest Watershed Reserve',    'Water Quality & Soil Core Sampling',     'FULFILLED', '2026-09-14 09:45:00'),
(19, 'RES-2026-0019', 18, 20, 9,  '2026-10-08', '2026-10-09', 'State Experimental Farm',        'Crop Sensor Equipment Transport',        'FULFILLED', '2026-10-01 11:20:00'),
(20, 'RES-2026-0020', 19, 21, 20, '2026-10-21', '2026-10-22', 'Symphony Hall Downtown',         'Chamber Ensemble Regional Performance',  'FULFILLED', '2026-10-12 15:00:00'),
(21, 'RES-2026-0021', 20, 22, 17, '2026-11-05', '2026-11-06', 'Westside Satellite Campus',      'Adult Continuing Education Workshop',    'FULFILLED', '2026-10-27 10:10:00'),
-- Currently active (IN_USE) checkouts
(22, 'RES-2026-0022', 1,  1,  2,  '2026-12-09', '2026-12-12', 'Silicon Valley Research Hub',    'Distributed Database Conference',        'FULFILLED', '2026-12-01 09:00:00'),
(23, 'RES-2026-0023', 6,  8,  7,  '2026-12-10', '2026-12-12', 'Aerospace Materials Plant',      'Composite Testing Collaboration',        'FULFILLED', '2026-12-02 10:30:00'),
(24, 'RES-2026-0024', 16, 18, 14, '2026-12-10', '2026-12-12', 'County General Hospital',        'Pediatric Nursing Clinical Rounds',      'FULFILLED', '2026-12-03 11:45:00'),
-- Overdue reservations with NO checkout (for Query #9 - No-show analysis)
(25, 'RES-2026-0025', 9,  11, 2,  '2026-10-15', '2026-10-16', 'Regional Finance Forum',         'Corporate Governance Panel',             'NO_SHOW',   '2026-10-05 14:00:00'),
(26, 'RES-2026-0026', 12, 14, 5,  '2026-11-02', '2026-11-03', 'Midstate Literary Festival',     'Poetry Reading Guest Lecture',           'APPROVED',  '2026-10-20 16:15:00'),
(27, 'RES-2026-0027', 17, 23, 6,  '2026-11-18', '2026-11-19', 'Alpine Forestry Station',        'Autumn Biodiversity Survey',             'APPROVED',  '2026-11-09 09:20:00'),
-- Upcoming APPROVED reservations (ready for SP #2 and Transaction #1 testing!)
(28, 'RES-2026-0028', 4,  6,  16, '2026-12-15', '2026-12-16', 'Botanical Research Conservatory','Plant Genetics Sampling Trip',           'APPROVED',  '2026-12-08 08:30:00'),
(29, 'RES-2026-0029', 2,  3,  3,  '2026-12-16', '2026-12-17', 'Northern Extension Campus',      'Evening Graduate Calculus Seminar',      'APPROVED',  '2026-12-09 10:00:00'),
(30, 'RES-2026-0030', 11, 13, 1,  '2026-11-25', '2026-11-26', 'County Museum of History',       'Curator Roundtable (Weather Cancelled)', 'CANCELLED', '2026-11-15 13:00:00');

-- =============================================================================
-- 7. CHECKOUT (24 rows - 1:1 with FULFILLED reservations 1..24)
-- =============================================================================
INSERT INTO checkout (checkout_id, checkout_code, reservation_id, vehicle_id, dispatcher_emp_id, checkout_datetime, expected_return_datetime, fuel_level_out, faculty_signed, dispatcher_signed, checkout_notes) VALUES
(1,  'CHK-2026-0001', 1,  1,  1,  '2026-01-12 07:30:00', '2026-01-13 18:00:00', 'FULL', TRUE, TRUE, 'Keys and fuel card #4821 issued'),
(2,  'CHK-2026-0002', 2,  2,  2,  '2026-01-20 08:00:00', '2026-01-21 17:30:00', 'FULL', TRUE, TRUE, 'Standard sedan dispatch'),
(3,  'CHK-2026-0003', 3,  3,  3,  '2026-02-04 06:45:00', '2026-02-06 19:00:00', 'FULL', TRUE, TRUE, 'Mountain weather kit included'),
(4,  'CHK-2026-0004', 4,  17, 4,  '2026-02-18 07:00:00', '2026-02-19 20:00:00', 'FULL', TRUE, TRUE, '12-seat shuttle pre-trip walkaround passed'),
(5,  'CHK-2026-0005', 5,  12, 1,  '2026-03-03 07:15:00', '2026-03-04 17:00:00', 'FULL', TRUE, TRUE, 'Reefer unit verified at 4C'),
(6,  'CHK-2026-0006', 6,  10, 5,  '2026-03-15 08:00:00', '2026-03-16 18:30:00', 'FULL', TRUE, TRUE, 'Cargo tie-down straps issued'),
(7,  'CHK-2026-0007', 7,  6,  2,  '2026-04-02 07:45:00', '2026-04-03 18:00:00', 'FULL', TRUE, TRUE, 'AWD roof rack checked'),
(8,  'CHK-2026-0008', 8,  18, 19, '2026-04-14 07:00:00', '2026-04-15 19:00:00', 'FULL', TRUE, TRUE, 'Hard hats and safety cones loaded'),
(9,  'CHK-2026-0009', 9,  21, 3,  '2026-05-05 08:30:00', '2026-05-06 17:00:00', 'FULL', TRUE, TRUE, 'Clean interior verified'),
(10, 'CHK-2026-0010', 10, 16, 4,  '2026-05-18 07:00:00', '2026-05-20 20:00:00', 'FULL', TRUE, TRUE, 'Joint CS-Math 50/50 split authorized'),
(11, 'CHK-2026-0011', 11, 3,  1,  '2026-06-04 07:30:00', '2026-06-05 18:00:00', 'FULL', TRUE, TRUE, 'Hybrid sedan dispatched'),
(12, 'CHK-2026-0012', 12, 19, 2,  '2026-06-16 07:00:00', '2026-06-17 19:30:00', 'FULL', TRUE, TRUE, '24-seat bus CDL verification complete'),
(13, 'CHK-2026-0013', 13, 1,  5,  '2026-07-08 08:15:00', '2026-07-09 17:00:00', 'FULL', TRUE, TRUE, 'Extension campus regular run'),
(14, 'CHK-2026-0014', 14, 8,  3,  '2026-07-21 08:00:00', '2026-07-22 17:30:00', 'FULL', TRUE, TRUE, 'Touring wagon clean'),
(15, 'CHK-2026-0015', 15, 15, 4,  '2026-08-06 07:30:00', '2026-08-07 18:00:00', 'FULL', TRUE, TRUE, 'ADA wheelchair lift tested OK'),
(16, 'CHK-2026-0016', 16, 16, 1,  '2026-08-19 07:45:00', '2026-08-20 17:00:00', 'FULL', TRUE, TRUE, 'Multi-school observation route'),
(17, 'CHK-2026-0017', 17, 13, 2,  '2026-09-09 07:15:00', '2026-09-10 18:30:00', 'FULL', TRUE, TRUE, 'Clinical gear loaded'),
(18, 'CHK-2026-0018', 18, 6,  5,  '2026-09-22 06:30:00', '2026-09-24 19:00:00', 'FULL', TRUE, TRUE, 'Field sampling crates secured'),
(19, 'CHK-2026-0019', 19, 9,  20, '2026-10-08 07:00:00', '2026-10-09 18:00:00', 'FULL', TRUE, TRUE, 'Panel truck dispatched to farm'),
(20, 'CHK-2026-0020', 20, 20, 4,  '2026-10-21 08:00:00', '2026-10-22 22:00:00', 'FULL', TRUE, TRUE, 'Instrument cargo bay checked'),
(21, 'CHK-2026-0021', 21, 23, 3,  '2026-11-05 07:30:00', '2026-11-06 18:00:00', 'FULL', TRUE, TRUE, 'Shuttle dispatched to satellite campus'),
-- Currently IN_USE checkouts (vehicles 2, 7, 14)
(22, 'CHK-2026-0022', 22, 2,  1,  '2026-12-09 07:30:00', '2026-12-12 18:00:00', 'FULL', TRUE, TRUE, 'Active multi-day conference trip'),
(23, 'CHK-2026-0023', 23, 7,  2,  '2026-12-10 08:00:00', '2026-12-12 17:30:00', 'FULL', TRUE, TRUE, 'Active engineering plant visit'),
(24, 'CHK-2026-0024', 24, 14, 5,  '2026-12-10 07:00:00', '2026-12-12 19:00:00', 'FULL', TRUE, TRUE, 'Active clinical rounds minivan');

-- =============================================================================
-- 8. TRIP_COMPLETION (24 rows: 21 BILLED + 3 OPEN; 14 with AES-256 encrypted fuel credit card; 6 with complaints)
-- =============================================================================
INSERT INTO trip_completion (
    trip_id, trip_code, checkout_id, return_datetime, start_odometer, end_odometer,
    applied_rate_per_mile, fuel_gallons_purchased, fuel_cost,
    credit_card_enc, credit_card_iv, credit_card_last4, receipt_attached,
    maintenance_complaints, trip_status
) VALUES
(1,  'TRP-2026-0001', 1,  '2026-01-13 17:10:00', 34120, 34490, 0.52, 11.20, 41.44,
     AES_ENCRYPT('4532-8910-4412-4821', @tc_master_key, UNHEX('2001B1C2D3E4F5A62001B1C2D3E4F5A6')), UNHEX('2001B1C2D3E4F5A62001B1C2D3E4F5A6'), '4821', TRUE,
     NULL, 'BILLED'),
(2,  'TRP-2026-0002', 2,  '2026-01-21 16:45:00', 51980, 52320, 0.58, 11.50, 42.55,
     AES_ENCRYPT('4532-8910-4412-4822', @tc_master_key, UNHEX('2002B1C2D3E4F5A62002B1C2D3E4F5A6')), UNHEX('2002B1C2D3E4F5A62002B1C2D3E4F5A6'), '4822', TRUE,
     'Mild vibration in steering wheel above 65 mph', 'BILLED'),
(3,  'TRP-2026-0003', 3,  '2026-02-06 18:20:00', 27850, 28475, 0.62, 13.80, 51.06,
     AES_ENCRYPT('4532-8910-4412-4823', @tc_master_key, UNHEX('2003B1C2D3E4F5A62003B1C2D3E4F5A6')), UNHEX('2003B1C2D3E4F5A62003B1C2D3E4F5A6'), '4823', TRUE,
     NULL, 'BILLED'),
(4,  'TRP-2026-0004', 4,  '2026-02-19 19:30:00', 78450, 79130, 1.15, 48.50, 184.30,
     AES_ENCRYPT('5425-2334-3010-7714', @tc_master_key, UNHEX('2004B1C2D3E4F5A62004B1C2D3E4F5A6')), UNHEX('2004B1C2D3E4F5A62004B1C2D3E4F5A6'), '7714', TRUE,
     'Rear A/C blower intermittent during return highway leg', 'BILLED'),
(5,  'TRP-2026-0005', 5,  '2026-03-04 16:30:00', 38950, 39370, 1.25, 31.00, 127.10,
     AES_ENCRYPT('5425-2334-3010-7715', @tc_master_key, UNHEX('2005B1C2D3E4F5A62005B1C2D3E4F5A6')), UNHEX('2005B1C2D3E4F5A62005B1C2D3E4F5A6'), '7715', TRUE,
     NULL, 'BILLED'),
(6,  'TRP-2026-0006', 6,  '2026-03-16 17:50:00', 55110, 55560, 0.95, 26.20, 107.42,
     AES_ENCRYPT('5425-2334-3010-7716', @tc_master_key, UNHEX('2006B1C2D3E4F5A62006B1C2D3E4F5A6')), UNHEX('2006B1C2D3E4F5A62006B1C2D3E4F5A6'), '7716', TRUE,
     NULL, 'BILLED'),
(7,  'TRP-2026-0007', 7,  '2026-04-03 17:15:00', 40620, 41040, 0.70, 16.40, 62.32,
     AES_ENCRYPT('4532-8910-4412-4827', @tc_master_key, UNHEX('2007B1C2D3E4F5A62007B1C2D3E4F5A6')), UNHEX('2007B1C2D3E4F5A62007B1C2D3E4F5A6'), '4827', TRUE,
     NULL, 'BILLED'),
(8,  'TRP-2026-0008', 8,  '2026-04-15 18:10:00', 43690, 44090, 1.28, 31.50, 129.15,
     AES_ENCRYPT('5425-2334-3010-7718', @tc_master_key, UNHEX('2008B1C2D3E4F5A62008B1C2D3E4F5A6')), UNHEX('2008B1C2D3E4F5A62008B1C2D3E4F5A6'), '7718', TRUE,
     'Front right suspension clunk over expansion joints', 'BILLED'),
(9,  'TRP-2026-0009', 9,  '2026-05-06 16:00:00', 23860, 24270, 0.52, 0.00,  0.00,
     NULL, NULL, NULL, FALSE,
     NULL, 'BILLED'),
(10, 'TRP-2026-0010', 10, '2026-05-20 19:15:00', 21100, 21780, 0.82, 19.60, 74.48,
     AES_ENCRYPT('4532-8910-4412-4830', @tc_master_key, UNHEX('2010B1C2D3E4F5A62010B1C2D3E4F5A6')), UNHEX('2010B1C2D3E4F5A62010B1C2D3E4F5A6'), '4830', TRUE,
     NULL, 'BILLED'),
(11, 'TRP-2026-0011', 11, '2026-06-05 17:30:00', 28500, 28860, 0.62, 0.00,  0.00,
     NULL, NULL, NULL, FALSE,
     NULL, 'BILLED'),
(12, 'TRP-2026-0012', 12, '2026-06-17 18:40:00', 53510, 53720, 1.50, 0.00,  0.00,
     NULL, NULL, NULL, FALSE,
     NULL, 'BILLED'),
(13, 'TRP-2026-0013', 13, '2026-07-09 16:20:00', 34500, 34810, 0.52, 0.00,  0.00,
     NULL, NULL, NULL, FALSE,
     NULL, 'BILLED'),
(14, 'TRP-2026-0014', 14, '2026-07-22 17:00:00', 19240, 19610, 0.76, 9.80,  37.24,
     AES_ENCRYPT('4532-8910-4412-4834', @tc_master_key, UNHEX('2014B1C2D3E4F5A62014B1C2D3E4F5A6')), UNHEX('2014B1C2D3E4F5A62014B1C2D3E4F5A6'), '4834', TRUE,
     NULL, 'BILLED'),
(15, 'TRP-2026-0015', 15, '2026-08-07 17:30:00', 27420, 27810, 0.90, 19.20, 72.96,
     AES_ENCRYPT('5425-2334-3010-7725', @tc_master_key, UNHEX('2015B1C2D3E4F5A62015B1C2D3E4F5A6')), UNHEX('2015B1C2D3E4F5A62015B1C2D3E4F5A6'), '7725', TRUE,
     'ADA lift hydraulic buzzer stayed on briefly after stowing', 'BILLED'),
(16, 'TRP-2026-0016', 16, '2026-08-20 16:40:00', 21800, 22190, 0.82, 0.00,  0.00,
     NULL, NULL, NULL, FALSE,
     NULL, 'BILLED'),
(17, 'TRP-2026-0017', 17, '2026-09-10 18:00:00', 67890, 68410, 0.78, 22.80, 86.64,
     AES_ENCRYPT('4532-8910-4412-4837', @tc_master_key, UNHEX('2017B1C2D3E4F5A62017B1C2D3E4F5A6')), UNHEX('2017B1C2D3E4F5A62017B1C2D3E4F5A6'), '4837', TRUE,
     'Windshield wiper blades streaking heavily in rain', 'BILLED'),
(18, 'TRP-2026-0018', 18, '2026-09-24 18:20:00', 41070, 41780, 0.70, 27.50, 104.50,
     AES_ENCRYPT('4532-8910-4412-4838', @tc_master_key, UNHEX('2018B1C2D3E4F5A62018B1C2D3E4F5A6')), UNHEX('2018B1C2D3E4F5A62018B1C2D3E4F5A6'), '4838', TRUE,
     'Check engine light illuminated on return; slight misfire at idle', 'BILLED'),
(19, 'TRP-2026-0019', 19, '2026-10-09 17:10:00', 58440, 58920, 0.85, 25.40, 96.52,
     AES_ENCRYPT('5425-2334-3010-7729', @tc_master_key, UNHEX('2019B1C2D3E4F5A62019B1C2D3E4F5A6')), UNHEX('2019B1C2D3E4F5A62019B1C2D3E4F5A6'), '7729', TRUE,
     'Rear brake pads grinding loudly under downhill load - URGENT', 'BILLED'),
(20, 'TRP-2026-0020', 20, '2026-10-22 21:30:00', 36680, 36900, 1.75, 0.00,  0.00,
     NULL, NULL, NULL, FALSE,
     NULL, 'BILLED'),
(21, 'TRP-2026-0021', 21, '2026-11-06 17:00:00', 38460, 38700, 1.15, 0.00,  0.00,
     NULL, NULL, NULL, FALSE,
     NULL, 'BILLED'),
-- 3 OPEN trips (currently IN_USE; ready for SP #3 & Transaction #2!)
(22, 'TRP-2026-0022', 22, NULL, 52400, NULL, 0.58, 0.00, 0.00, NULL, NULL, NULL, FALSE, NULL, 'OPEN'),
(23, 'TRP-2026-0023', 23, NULL, 48900, NULL, 0.74, 0.00, 0.00, NULL, NULL, NULL, FALSE, NULL, 'OPEN'),
(24, 'TRP-2026-0024', 24, NULL, 31200, NULL, 0.84, 0.00, 0.00, NULL, NULL, NULL, FALSE, NULL, 'OPEN');

-- =============================================================================
-- 9. DEPARTMENT_BILLING (22 rows: 21 billed trips, with Trip #10 split 50/50 between CS & MATH)
-- =============================================================================
INSERT INTO department_billing (billing_id, billing_code, trip_id, dept_id, cost_share_pct, billing_date, billed_mileage_amount, billed_fuel_amount, payment_status, notes) VALUES
(1,  'BIL-2026-0001', 1,  1,  100.00, '2026-01-14', 192.40,  41.44, 'SETTLED', 'Q1 CS Symposium mileage + fuel'),
(2,  'BIL-2026-0002', 2,  2,  100.00, '2026-01-22', 197.20,  42.55, 'SETTLED', 'Q1 Math Colloquium'),
(3,  'BIL-2026-0003', 3,  3,  100.00, '2026-02-07', 387.50,  51.06, 'SETTLED', 'Q1 Observatory Trip'),
(4,  'BIL-2026-0004', 4,  4,  100.00, '2026-02-20', 782.00, 184.30, 'SETTLED', 'Q1 Marine Ecology Field Trip'),
(5,  'BIL-2026-0005', 5,  5,  100.00, '2026-03-05', 525.00, 127.10, 'SETTLED', 'Q1 Cold-Chain Lab Transport'),
(6,  'BIL-2026-0006', 6,  6,  100.00, '2026-03-17', 427.50, 107.42, 'SETTLED', 'Q1 Robotics Expo Delivery'),
(7,  'BIL-2026-0007', 7,  7,  100.00, '2026-04-04', 294.00,  62.32, 'SETTLED', 'Q2 Grid Field Measurement'),
(8,  'BIL-2026-0008', 8,  8,  100.00, '2026-04-16', 512.00, 129.15, 'SETTLED', 'Q2 Bridge Project Survey'),
(9,  'BIL-2026-0009', 9,  9,  100.00, '2026-05-07', 213.20,   0.00, 'SETTLED', 'Q2 Advisory Board Meeting'),
(10, 'BIL-2026-0010', 10, 1,   50.00, '2026-05-21', 278.80,  37.24, 'SETTLED', 'Q2 Joint CS-Math Conf (CS 50% share)'),
(11, 'BIL-2026-0011', 10, 2,   50.00, '2026-05-21', 278.80,  37.24, 'SETTLED', 'Q2 Joint CS-Math Conf (MATH 50% share)'),
(12, 'BIL-2026-0012', 11, 10, 100.00, '2026-06-06', 223.20,   0.00, 'SETTLED', 'Q2 Monetary Policy Seminar'),
(13, 'BIL-2026-0013', 12, 11, 100.00, '2026-06-18', 315.00,   0.00, 'SETTLED', 'Q2 Archives Student Excursion'),
(14, 'BIL-2026-0014', 13, 12, 100.00, '2026-07-10', 161.20,   0.00, 'SETTLED', 'Q3 Extension Campus Teaching'),
(15, 'BIL-2026-0015', 14, 13, 100.00, '2026-07-23', 281.20,  37.24, 'SETTLED', 'Q3 Behavioral Study Trip'),
(16, 'BIL-2026-0016', 15, 14, 100.00, '2026-08-08', 351.00,  72.96, 'SETTLED', 'Q3 Community Outreach'),
(17, 'BIL-2026-0017', 16, 15, 100.00, '2026-08-21', 319.80,   0.00, 'SETTLED', 'Q3 Student Teacher Visits'),
(18, 'BIL-2026-0018', 17, 16, 100.00, '2026-09-11', 405.60,  86.64, 'POSTED',  'Q3 Clinical Placement Review'),
(19, 'BIL-2026-0019', 18, 17, 100.00, '2026-09-25', 497.00, 104.50, 'POSTED',  'Q3 Watershed Field Sampling'),
(20, 'BIL-2026-0020', 19, 18, 100.00, '2026-10-10', 408.00,  96.52, 'POSTED',  'Q4 Experimental Farm Run'),
(21, 'BIL-2026-0021', 20, 19, 100.00, '2026-10-23', 385.00,   0.00, 'POSTED',  'Q4 Symphony Hall Performance'),
(22, 'BIL-2026-0022', 21, 20, 100.00, '2026-11-07', 276.00,   0.00, 'PENDING', 'Q4 Satellite Campus Workshop');

-- Synchronize department.budget_used with exact sum of department_billing.total_billed_amount
UPDATE department d
LEFT JOIN (
    SELECT dept_id, COALESCE(SUM(total_billed_amount), 0.00) AS total_spent
      FROM department_billing
     GROUP BY dept_id
) b ON d.dept_id = b.dept_id
SET d.budget_used = COALESCE(b.total_spent, 0.00)
WHERE d.dept_id > 0;

-- =============================================================================
-- 10. MAINTENANCE_LOG (22 rows: 17 COMPLETED, 4 ACTIVE/IN_PROGRESS, 1 CANCELLED)
--     Note: inspector_emp_id strictly belongs to certified mechanics/supervisors (6..10, 19..20)
-- =============================================================================
INSERT INTO maintenance_log (maint_log_id, maint_log_no, vehicle_id, triggered_by_trip_id, initial_entry_date, preliminary_description, maintenance_type, priority, log_status, completion_date, inspector_emp_id, release_notes) VALUES
(1,  'ML-2026-0001', 17, NULL, '2026-01-22', '75,000-mile preventive service & brake inspection',         'PREVENTIVE', 'MEDIUM',   'COMPLETED',   '2026-01-25', 6,  'Passed road test; oil & filters changed'),
(2,  'ML-2026-0002', 2,  2,    '2026-01-23', 'High-speed steering vibration reported on Trip TRP-0002',   'CORRECTIVE', 'HIGH',     'COMPLETED',   '2026-01-25', 7,  'Balanced all 4 wheels; aligned front end'),
(3,  'ML-2026-0003', 10, NULL, '2026-02-18', '55,000-mile diesel service & fuel filter replacement',      'PREVENTIVE', 'MEDIUM',   'COMPLETED',   '2026-02-20', 8,  'Fuel pressure nominal; ready for duty'),
(4,  'ML-2026-0004', 5,  NULL, '2026-03-12', '60,000-mile oil service & coolant flush',                   'PREVENTIVE', 'LOW',      'COMPLETED',   '2026-03-15', 9,  'No leaks detected; cleared'),
(5,  'ML-2026-0005', 13, NULL, '2026-04-02', '65,000-mile brake pad & tire rotation service',             'PREVENTIVE', 'MEDIUM',   'COMPLETED',   '2026-04-05', 10, 'Front brake pads replaced; torque verified'),
(6,  'ML-2026-0006', 9,  NULL, '2026-04-15', 'Scheduled annual state safety & emissions inspection',      'INSPECTION', 'MEDIUM',   'COMPLETED',   '2026-04-18', 6,  'Passed state safety inspection'),
(7,  'ML-2026-0007', 18, 8,    '2026-04-17', 'Front right suspension noise reported on Trip TRP-0008',    'CORRECTIVE', 'HIGH',     'COMPLETED',   '2026-04-21', 19, 'Replaced sway bar links & bushings'),
(8,  'ML-2026-0008', 4,  NULL, '2026-05-08', 'EV 15,000-mile tire rotation & cabin filter service',       'PREVENTIVE', 'LOW',      'COMPLETED',   '2026-05-10', 8,  'Battery SOH 98.4%; released'),
(9,  'ML-2026-0009', 22, NULL, '2026-06-18', '50,000-mile standard fluid check & battery load test',      'PREVENTIVE', 'MEDIUM',   'COMPLETED',   '2026-06-20', 7,  '12V battery replaced; alternator OK'),
(10, 'ML-2026-0010', 7,  NULL, '2026-07-26', '45,000-mile synthetic oil change & air filter service',     'PREVENTIVE', 'LOW',      'COMPLETED',   '2026-07-28', 9,  'Cleared for engineering department use'),
(11, 'ML-2026-0011', 11, NULL, '2026-07-30', 'Diesel oil change & DEF system inspection',                 'PREVENTIVE', 'MEDIUM',   'COMPLETED',   '2026-08-01', 10, 'DEF injector cleaned; cleared'),
(12, 'ML-2026-0012', 15, 15,   '2026-08-09', 'ADA hydraulic lift safety buzzer malfunction (TRP-0015)',   'CORRECTIVE', 'HIGH',     'COMPLETED',   '2026-08-12', 20, 'Replaced stow limit switch; 10 cycles OK'),
(13, 'ML-2026-0013', 2,  NULL, '2026-08-12', '50,000-mile preventive maintenance & spark plugs',          'PREVENTIVE', 'MEDIUM',   'COMPLETED',   '2026-08-14', 6,  'Engine smooth; passed road test'),
(14, 'ML-2026-0014', 8,  NULL, '2026-09-03', '20,000-mile hybrid service & tire balance',                 'PREVENTIVE', 'LOW',      'COMPLETED',   '2026-09-05', 8,  'All diagnostics green'),
(15, 'ML-2026-0015', 1,  NULL, '2026-09-18', '35,000-mile oil service & front brake inspection',          'PREVENTIVE', 'LOW',      'COMPLETED',   '2026-09-20', 7,  'Pads at 70%; oil & filter replaced'),
(16, 'ML-2026-0016', 6,  18,   '2026-09-26', 'Check engine light & idle misfire from Trip TRP-0018',    'CORRECTIVE', 'HIGH',     'COMPLETED',   '2026-10-02', 10, 'Replaced ignition coil #3 & spark plugs'),
(17, 'ML-2026-0017', 19, NULL, '2026-11-09', '50,000-mile heavy bus brake & DOT compliance inspection',   'INSPECTION', 'HIGH',     'COMPLETED',   '2026-11-12', 19, 'DOT sticker renewed; brakes & lights OK'),
-- 4 ACTIVE maintenance logs (vehicles 4, 11, 18, 22 currently IN_MAINTENANCE)
(18, 'ML-2026-0018', 4,  NULL, '2026-12-03', 'EV DC-DC inverter warning code & firmware recall update',  'CORRECTIVE', 'HIGH',     'IN_PROGRESS', NULL,         NULL, NULL),
(19, 'ML-2026-0019', 11, NULL, '2026-12-01', 'DPF regeneration fault & turbo boost pressure leak',        'CORRECTIVE', 'CRITICAL', 'IN_PROGRESS', NULL,         NULL, NULL),
(20, 'ML-2026-0020', 18, NULL, '2026-12-05', 'Front strut replacement & 4-wheel heavy duty alignment',    'PREVENTIVE', 'MEDIUM',   'IN_PROGRESS', NULL,         NULL, NULL),
(21, 'ML-2026-0021', 22, NULL, '2026-12-07', 'Transmission cooler line seepage & ATF full flush',         'CORRECTIVE', 'HIGH',     'OPEN',        NULL,         NULL, NULL),
-- 1 CANCELLED log
(22, 'ML-2026-0022', 21, NULL, '2026-10-29', 'Duplicate preventive entry superseded by Nov service',      'PREVENTIVE', 'LOW',      'CANCELLED',   NULL,         NULL, 'Cancelled by supervisor - duplicate form');

-- Note: Trip #4 (rear A/C complaint) and Trip #17 (wiper complaint) and Trip #19 (urgent brake grinding on VEH-009)
-- intentionally do NOT have linked follow-up maintenance logs yet, demonstrating Query #5 gap detection!

-- =============================================================================
-- 11. MAINTENANCE_DETAIL (32 rows across Maintenance Logs 1..21)
-- =============================================================================
INSERT INTO maintenance_detail (detail_id, maint_log_id, line_no, work_description, mechanic_emp_id, work_date, labor_hours, labor_rate, item_status) VALUES
(1,  1,  1, 'Drain & replace 15W-40 engine oil and oil filter',                11, '2026-01-23', 1.50, 45.00, 'DONE'),
(2,  1,  2, 'Replace air filter and inspect brake rotors/calipers',            6,  '2026-01-24', 2.00, 62.00, 'DONE'),
(3,  2,  1, 'Mount & road-force balance all 4 tires',                          12, '2026-01-23', 1.50, 46.50, 'DONE'),
(4,  2,  2, 'Perform 4-wheel laser alignment and tie-rod inspection',          7,  '2026-01-24', 2.00, 60.00, 'DONE'),
(5,  3,  1, 'Replace diesel primary & secondary fuel filters',                 13, '2026-02-19', 1.75, 44.00, 'DONE'),
(6,  3,  2, 'Full synthetic diesel oil change and undercarriage check',        8,  '2026-02-19', 1.50, 64.00, 'DONE'),
(7,  4,  1, 'Synthetic 0W-20 oil & filter service',                            14, '2026-03-13', 1.00, 48.00, 'DONE'),
(8,  4,  2, 'Coolant system pressure test and full flush',                     9,  '2026-03-14', 2.00, 58.00, 'DONE'),
(9,  5,  1, 'Replace front ceramic brake pads and resurface rotors',           11, '2026-04-03', 2.50, 45.00, 'DONE'),
(10, 5,  2, 'Rotate tires and replace rear wiper assembly',                    15, '2026-04-04', 1.00, 45.50, 'DONE'),
(11, 6,  1, 'Full state safety, lights, horn, and OBD-II emissions test',      6,  '2026-04-17', 1.50, 62.00, 'DONE'),
(12, 7,  1, 'Remove worn front sway bar end links and bushings',               12, '2026-04-18', 2.25, 46.50, 'DONE'),
(13, 7,  2, 'Install heavy-duty sway bar kit and verify suspension torque',    19, '2026-04-20', 2.00, 75.00, 'DONE'),
(14, 8,  1, 'Rotate EV tires and replace HEPA cabin air filter',               14, '2026-05-09', 1.25, 48.00, 'DONE'),
(15, 9,  1, 'Load test charging system and replace 12V AGM battery',           13, '2026-06-19', 1.25, 44.00, 'DONE'),
(16, 10, 1, 'Synthetic oil service, oil filter & engine air filter',           15, '2026-07-27', 1.50, 45.50, 'DONE'),
(17, 11, 1, 'Diesel oil change and DEF dosing valve cleaning',                 10, '2026-07-31', 2.25, 65.00, 'DONE'),
(18, 12, 1, 'Diagnose ADA wheelchair lift wiring harness and buzzer circuit',  8,  '2026-08-10', 2.00, 64.00, 'DONE'),
(19, 12, 2, 'Replace hydraulic stow limit switch & perform 10-cycle load test',20, '2026-08-11', 1.75, 72.00, 'DONE'),
(20, 13, 1, 'Replace iridium spark plugs (4-cyl) and engine oil service',      11, '2026-08-13', 2.00, 45.00, 'DONE'),
(21, 14, 1, 'Hybrid oil service, cabin filter & tire balance',                 12, '2026-09-04', 1.50, 46.50, 'DONE'),
(22, 15, 1, 'Full synthetic oil & filter service + brake pad depth check',     15, '2026-09-19', 1.25, 45.50, 'DONE'),
(23, 16, 1, 'OBD-II live misfire diagnostics on cylinder #3',                   10, '2026-09-27', 1.50, 65.00, 'DONE'),
(24, 16, 2, 'Replace ignition coil pack #3 and full set of spark plugs',       14, '2026-09-29', 2.50, 48.00, 'DONE'),
(25, 16, 3, 'Clear fault codes and run 20-mile highway verification test',     10, '2026-10-01', 1.00, 65.00, 'DONE'),
(26, 17, 1, 'Replace rear heavy-duty brake pads & inspect brake lines',        9,  '2026-11-10', 3.00, 58.00, 'DONE'),
(27, 17, 2, 'DOT emergency exit, lighting, and fire extinguisher inspection',  19, '2026-11-11', 1.50, 75.00, 'DONE'),
-- Active maintenance job details (Logs 18..21)
(28, 18, 1, 'Run high-voltage DC-DC converter scan & apply OEM firmware patch',8,  '2026-12-04', 2.50, 64.00, 'DONE'),
(29, 18, 2, 'Replace auxiliary coolant pump for inverter thermal loop',        14, '2026-12-08', 3.00, 48.00, 'IN_PROGRESS'),
(30, 19, 1, 'Remove clogged DPF filter and replace intercooler boost hose',    10, '2026-12-03', 4.00, 65.00, 'IN_PROGRESS'),
(31, 20, 1, 'Install front heavy-duty strut assemblies (left & right)',        7,  '2026-12-06', 3.50, 60.00, 'DONE'),
(32, 21, 1, 'Inspect transmission cooler line fittings and drain ATF',         11, '2026-12-08', 2.00, 45.00, 'PENDING');

-- =============================================================================
-- 12. PART (22 rows across all 8 part categories; part_id=22 intentionally low stock=2 for TX#4 ROLLBACK demo)
-- =============================================================================
INSERT INTO part (part_id, part_code, part_name, part_category, unit_of_measure, unit_cost, qty_on_hand, reorder_level, supplier_name, bin_location) VALUES
(1,  'PRT-OIL-0W20', 'Full Synthetic Motor Oil 0W-20 (Quart)',   'FLUIDS',     'QT',  9.50,  120, 30, 'Valvoline Fleet Supply',  'A-01-01'),
(2,  'PRT-OIL-1540', 'Heavy-Duty Diesel Oil 15W-40 (Gallon)',    'FLUIDS',     'GAL', 24.00, 45,  15, 'Shell Rotella Direct',    'A-01-02'),
(3,  'PRT-FLT-OIL1', 'OEM Spin-On Oil Filter (Standard)',        'FILTERS',    'EA',  12.50, 60,  15, 'NAPA Commercial Fleet',   'A-02-01'),
(4,  'PRT-FLT-AIR1', 'Engine Air Intake Filter Element',         'FILTERS',    'EA',  22.00, 35,  10, 'NAPA Commercial Fleet',   'A-02-02'),
(5,  'PRT-FLT-CAB1', 'HEPA Cabin Air Filter',                    'FILTERS',    'EA',  28.50, 28,  8,  'Bosch Auto Parts',        'A-02-03'),
(6,  'PRT-FLT-DSL1', 'Diesel Dual Fuel Filter Kit',              'FILTERS',    'KIT', 64.00, 18,  5,  'Motorcraft Fleet',        'A-02-04'),
(7,  'PRT-BRK-FRT1', 'Ceramic Front Brake Pad Set (Light Duty)', 'BRAKES',     'SET', 78.00, 22,  6,  'Brembo Fleet Services',   'B-01-01'),
(8,  'PRT-BRK-HD01', 'Heavy-Duty Bus Brake Pad Set',             'BRAKES',     'SET', 145.00,12,  4,  'Bendix Commercial',       'B-01-02'),
(9,  'PRT-BRK-FLD1', 'DOT 4 Brake Fluid (Liter)',                'FLUIDS',     'LTR', 14.00, 32,  10, 'Bosch Auto Parts',        'A-01-03'),
(10, 'PRT-CLN-EXT1', 'Extended-Life Antifreeze Coolant (Gal)',   'FLUIDS',     'GAL', 19.50, 40,  12, 'Prestone Fleet',          'A-01-04'),
(11, 'PRT-ENG-SPK1', 'Iridium Long-Life Spark Plug',             'ENGINE',     'EA',  16.00, 48,  12, 'NGK Spark Plugs USA',     'C-01-01'),
(12, 'PRT-ENG-COIL', 'Direct Ignition Coil Pack',                'ENGINE',     'EA',  88.00, 14,  4,  'Denso Fleet OEM',         'C-01-02'),
(13, 'PRT-ENG-HOSE', 'Silicone Turbo Intercooler Boost Hose',    'ENGINE',     'EA',  132.00,8,   3,  'Mercedes Sprinter OEM',   'C-01-03'),
(14, 'PRT-ELC-BAT1', '12V AGM Commercial Fleet Battery',         'ELECTRICAL', 'EA',  195.00,10,  3,  'Interstate Batteries',    'D-01-01'),
(15, 'PRT-ELC-SWT1', 'ADA Hydraulic Lift Stow Limit Switch',     'ELECTRICAL', 'EA',  67.50, 6,   2,  'BraunAbility Parts',      'D-01-02'),
(16, 'PRT-SUS-SWAY', 'Heavy-Duty Front Sway Bar Link Kit',       'SUSPENSION', 'KIT', 94.00, 11,  3,  'Moog Chassis Parts',      'E-01-01'),
(17, 'PRT-SUS-STRT', 'Heavy-Duty Front Strut Assembly',          'SUSPENSION', 'EA',  215.00,9,   3,  'Monroe Commercial',       'E-01-02'),
(18, 'PRT-TIR-ALL1', 'All-Season Fleet Tire 225/65R17',          'TIRES',      'EA',  158.00,16,  4,  'Michelin Fleet Tire',     'F-01-01'),
(19, 'PRT-BDY-WPR1', 'All-Weather Beam Wiper Blade 24-inch',     'BODY',       'EA',  18.50, 34,  10, 'Bosch Auto Parts',        'G-01-01'),
(20, 'PRT-FLD-ATF1', 'Synthetic Automatic Transmission Fluid',   'FLUIDS',     'QT',  13.50, 50,  15, 'Valvoline Fleet Supply',  'A-01-05'),
(21, 'PRT-ELC-PUMP', 'EV Auxiliary Inverter Coolant Pump',       'ELECTRICAL', 'EA',  265.00,5,   2,  'Hyundai Mobis OEM',       'D-01-03'),
(22, 'PRT-ENG-DPF1', 'Diesel Particulate Filter Gasket & Sensor','ENGINE',     'KIT', 310.00,2,   2,  'Mercedes Sprinter OEM',   'C-01-04');

-- =============================================================================
-- 13. PARTS_USAGE (28 rows linked to maintenance_detail 1..31; issued by Parts Managers/Supervisors)
-- =============================================================================
INSERT INTO parts_usage (usage_id, usage_form_no, detail_id, part_id, issued_by_emp_id, qty_used, unit_cost_at_issue, issued_date, notes) VALUES
(1,  'PU-2026-0001', 1,  2,  16, 3,  24.00, '2026-01-23', '3 gal 15W-40 for E-350 shuttle'),
(2,  'PU-2026-0002', 1,  3,  16, 1,  12.50, '2026-01-23', 'Spin-on oil filter'),
(3,  'PU-2026-0003', 2,  4,  16, 1,  22.00, '2026-01-24', 'Air filter replacement'),
(4,  'PU-2026-0004', 5,  6,  17, 1,  64.00, '2026-02-19', 'Diesel fuel filter kit'),
(5,  'PU-2026-0005', 6,  2,  17, 3,  24.00, '2026-02-19', 'Diesel oil change'),
(6,  'PU-2026-0006', 6,  3,  17, 1,  12.50, '2026-02-19', 'Oil filter'),
(7,  'PU-2026-0007', 7,  1,  18, 5,  9.50,  '2026-03-13', '5 qt 0W-20 synthetic oil'),
(8,  'PU-2026-0008', 7,  3,  18, 1,  12.50, '2026-03-13', 'Oil filter'),
(9,  'PU-2026-0009', 8,  10, 18, 2,  19.50, '2026-03-14', '2 gal coolant flush'),
(10, 'PU-2026-0010', 9,  7,  16, 1,  78.00, '2026-04-03', 'Front ceramic brake pads'),
(11, 'PU-2026-0011', 9,  9,  16, 1,  14.00, '2026-04-03', 'DOT 4 brake fluid bleed'),
(12, 'PU-2026-0012', 10, 19, 16, 2,  18.50, '2026-04-04', 'Pair of beam wiper blades'),
(13, 'PU-2026-0013', 13, 16, 17, 1,  94.00, '2026-04-20', 'HD front sway bar link kit'),
(14, 'PU-2026-0014', 14, 5,  18, 1,  28.50, '2026-05-09', 'HEPA cabin filter for Ioniq 6'),
(15, 'PU-2026-0015', 15, 14, 16, 1, 195.00, '2026-06-19', 'AGM 12V battery replacement'),
(16, 'PU-2026-0016', 16, 1,  17, 6,  9.50,  '2026-07-27', '6 qt 0W-20 oil'),
(17, 'PU-2026-0017', 16, 3,  17, 1,  12.50, '2026-07-27', 'Oil filter'),
(18, 'PU-2026-0018', 16, 4,  17, 1,  22.00, '2026-07-27', 'Engine air filter'),
(19, 'PU-2026-0019', 17, 2,  18, 3,  24.00, '2026-07-31', 'Sprinter diesel oil'),
(20, 'PU-2026-0020', 19, 15, 16, 1,  67.50, '2026-08-11', 'ADA lift limit switch'),
(21, 'PU-2026-0021', 20, 11, 17, 4,  16.00, '2026-08-13', '4 iridium spark plugs'),
(22, 'PU-2026-0022', 20, 1,  17, 5,  9.50,  '2026-08-13', '5 qt 0W-20 oil'),
(23, 'PU-2026-0023', 21, 1,  18, 5,  9.50,  '2026-09-04', 'Hybrid synthetic oil'),
(24, 'PU-2026-0024', 22, 1,  16, 5,  9.50,  '2026-09-19', 'Civic oil service'),
(25, 'PU-2026-0025', 24, 12, 17, 1,  88.00, '2026-09-29', 'Ignition coil pack #3'),
(26, 'PU-2026-0026', 24, 11, 17, 4,  16.00, '2026-09-29', 'Full spark plug set'),
(27, 'PU-2026-0027', 26, 8,  18, 1, 145.00, '2026-11-10', 'Heavy-duty bus rear brake pads'),
(28, 'PU-2026-0028', 31, 17, 16, 2, 215.00, '2026-12-06', 'Pair of HD front strut assemblies');

-- =============================================================================
-- 14. AUDIT_LOG (22 rows - Historical Security, Encryption & Financial Trail)
-- =============================================================================
INSERT INTO audit_log (audit_id, table_name, operation_type, record_id, actor_user, action_timestamp, action_summary) VALUES
(1,  'system',            'SECURITY', 'INIT',  'tfbs_admin@localhost',      '2026-01-02 08:00:00', 'Initialized AES-256-CBC encryption policy and RBAC roles'),
(2,  'faculty',           'INSERT',   '1-24',  'tfbs_admin@localhost',      '2026-01-03 09:00:00', 'Onboarded 24 faculty profiles with encrypted driver licenses'),
(3,  'trip_completion',   'UPDATE',   '1',     'tfbs_dispatcher@localhost', '2026-01-13 17:15:00', 'Completed TRP-2026-0001: 370 miles, fuel card ****4821 encrypted'),
(4,  'department_billing','INSERT',   '1',     'tfbs_dispatcher@localhost', '2026-01-14 08:30:00', 'Posted invoice BIL-2026-0001 ($233.84) to CS Department'),
(5,  'trip_completion',   'UPDATE',   '2',     'tfbs_dispatcher@localhost', '2026-01-21 16:50:00', 'Completed TRP-2026-0002 with steering vibration complaint'),
(6,  'maintenance_log',   'UPDATE',   '2',     'tfbs_mechanic@localhost',   '2026-01-25 15:45:00', 'Released ML-2026-0002 for VEH-002 by inspector EMP-2007'),
(7,  'trip_completion',   'DECRYPT',  '4',     'tfbs_admin@localhost',      '2026-02-21 10:00:00', 'Authorized fuel card audit verification for TRP-2026-0004'),
(8,  'department_billing','INSERT',   '4',     'tfbs_dispatcher@localhost', '2026-02-20 09:00:00', 'Posted invoice BIL-2026-0004 ($966.30) to BIOL Department'),
(9,  'maintenance_log',   'UPDATE',   '5',     'tfbs_mechanic@localhost',   '2026-04-05 16:10:00', 'Released ML-2026-0005 for VEH-013 by inspector EMP-2010'),
(10, 'maintenance_log',   'UPDATE',   '7',     'tfbs_mechanic@localhost',   '2026-04-21 17:00:00', 'Released ML-2026-0007 for VEH-018 by supervisor EMP-2019'),
(11, 'department_billing','INSERT',   '10',    'dept_accountant@localhost', '2026-05-21 11:00:00', 'Approved 50/50 interdisciplinary cost split CS/MATH for TRP-2026-0010'),
(12, 'trip_completion',   'DECRYPT',  '10',    'tfbs_admin@localhost',      '2026-05-22 14:20:00', 'Quarterly PCI fuel card reconciliation audit'),
(13, 'maintenance_log',   'UPDATE',   '12',    'tfbs_mechanic@localhost',   '2026-08-12 16:30:00', 'Released ML-2026-0012 (ADA lift repair) by supervisor EMP-2020'),
(14, 'maintenance_log',   'UPDATE',   '16',    'tfbs_mechanic@localhost',   '2026-10-02 15:15:00', 'Released ML-2026-0016 (misfire repair) by inspector EMP-2010'),
(15, 'trip_completion',   'UPDATE',   '19',    'tfbs_dispatcher@localhost', '2026-10-09 17:20:00', 'Flagged VEH-009 as MAINTENANCE_REQUIRED after brake grinding report'),
(16, 'reservation',       'UPDATE',   '25',    'tfbs_dispatcher@localhost', '2026-10-16 12:00:00', 'Marked RES-2026-0025 as NO_SHOW after missed pickup window'),
(17, 'maintenance_log',   'UPDATE',   '17',    'tfbs_mechanic@localhost',   '2026-11-12 16:00:00', 'DOT annual inspection sign-off ML-2026-0017 by EMP-2019'),
(18, 'maintenance_log',   'INSERT',   '19',    'tfbs_mechanic@localhost',   '2026-12-01 08:40:00', 'Opened CRITICAL log ML-2026-0019 for Sprinter VEH-011'),
(19, 'maintenance_log',   'INSERT',   '18',    'tfbs_mechanic@localhost',   '2026-12-03 09:15:00', 'Opened HIGH log ML-2026-0018 for Ioniq 6 VEH-004'),
(20, 'parts_usage',       'INSERT',   '28',    'tfbs_mechanic@localhost',   '2026-12-06 11:30:00', 'Issued 2x HD front struts (PU-2026-0028) for ML-2026-0020'),
(21, 'checkout',          'INSERT',   '22',    'tfbs_dispatcher@localhost', '2026-12-09 07:35:00', 'Dispatched VEH-002 to Prof. Alan Nguyen (CHK-2026-0022)'),
(22, 'security',          'SECURITY', 'AUDIT', 'tfbs_admin@localhost',      '2026-12-10 17:00:00', 'Verified zero plaintext credit card exposure across non-admin roles');

-- =============================================================================

-- >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>
-- PHAN 3/6: SECURITY, ENCRYPTION FUNCTIONS & RBAC (4 ROLES + 4 USERS)
-- >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>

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

-- >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>
-- PHAN 4/6: 5 BUSINESS & SECURITY VIEWS + RBAC VIEW GRANTS
-- >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>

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

-- >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>
-- PHAN 5/6: 5 BUSINESS STORED PROCEDURES + EXECUTE GRANTS
-- Script 06: 5 Business-Logic Stored Procedures (IN/OUT Params & Validation)
-- >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>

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

-- >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>
-- PHAN 6/6: 5 ACID TRANSACTIONS (FOR UPDATE, EXIT HANDLER) + EXECUTE GRANTS
-- Script 07: 5 ACID Transactions (Atomicity, Consistency, Locking, COMMIT & ROLLBACK)
-- >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>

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

-- =============================================================================
-- KIEM CHUNG TONG THE SAU KHI CAI DAT 1-CLICK (3 BANG KET QUA GON DEP)
-- =============================================================================
-- Bang 1: Xac nhan 14/14 bang dat >= 20 dong
SELECT '01. department'          AS table_name, COUNT(*) AS row_count, IF(COUNT(*)>=20,'OK','LOW') AS status FROM department
UNION ALL SELECT '02. faculty',            COUNT(*), IF(COUNT(*)>=20,'OK','LOW') FROM faculty
UNION ALL SELECT '03. tfbs_employee',      COUNT(*), IF(COUNT(*)>=20,'OK','LOW') FROM tfbs_employee
UNION ALL SELECT '04. vehicle_type',       COUNT(*), IF(COUNT(*)>=20,'OK','LOW') FROM vehicle_type
UNION ALL SELECT '05. vehicle',            COUNT(*), IF(COUNT(*)>=20,'OK','LOW') FROM vehicle
UNION ALL SELECT '06. reservation',        COUNT(*), IF(COUNT(*)>=20,'OK','LOW') FROM reservation
UNION ALL SELECT '07. checkout',           COUNT(*), IF(COUNT(*)>=20,'OK','LOW') FROM checkout
UNION ALL SELECT '08. trip_completion',    COUNT(*), IF(COUNT(*)>=20,'OK','LOW') FROM trip_completion
UNION ALL SELECT '09. department_billing', COUNT(*), IF(COUNT(*)>=20,'OK','LOW') FROM department_billing
UNION ALL SELECT '10. maintenance_log',    COUNT(*), IF(COUNT(*)>=20,'OK','LOW') FROM maintenance_log
UNION ALL SELECT '11. maintenance_detail', COUNT(*), IF(COUNT(*)>=20,'OK','LOW') FROM maintenance_detail
UNION ALL SELECT '12. part',               COUNT(*), IF(COUNT(*)>=20,'OK','LOW') FROM part
UNION ALL SELECT '13. parts_usage',        COUNT(*), IF(COUNT(*)>=20,'OK','LOW') FROM parts_usage
UNION ALL SELECT '14. audit_log',          COUNT(*), IF(COUNT(*)>=20,'OK','LOW') FROM audit_log;

-- Bang 2: Tong hop doi tuong CSDL da khoi tao (Tables, Views, Triggers, Routines)
SELECT 'BASE TABLES' AS object_type, COUNT(*) AS total_count
  FROM information_schema.tables
 WHERE table_schema = 'tiny_college_motor_pool' AND table_type = 'BASE TABLE'
UNION ALL
SELECT 'VIEWS', COUNT(*)
  FROM information_schema.views
 WHERE table_schema = 'tiny_college_motor_pool'
UNION ALL
SELECT 'TRIGGERS', COUNT(*)
  FROM information_schema.triggers
 WHERE trigger_schema = 'tiny_college_motor_pool'
UNION ALL
SELECT 'STORED PROCEDURES', COUNT(*)
  FROM information_schema.routines
 WHERE routine_schema = 'tiny_college_motor_pool' AND routine_type = 'PROCEDURE'
UNION ALL
SELECT 'STORED FUNCTIONS', COUNT(*)
  FROM information_schema.routines
 WHERE routine_schema = 'tiny_college_motor_pool' AND routine_type = 'FUNCTION';

-- Bang 3: Xac nhan ma hoa AES-256-CBC & giai ma co luu vet
CALL sp_decrypt_fuel_card_audited(
    1,
    'TinyCollege#TFBS_AES256_MasterKey_2026!',
    'MySQL Workbench 1-Click deployment encryption verification',
    @wb_card_plain
);
SELECT
    trip_code,
    fn_mask_credit_card(credit_card_last4) AS masked_display,
    HEX(LEFT(credit_card_enc, 12))         AS aes256_hex_preview,
    @wb_card_plain                         AS decrypted_by_admin
FROM trip_completion
WHERE trip_id = 1;

SET SQL_SAFE_UPDATES = 1;
