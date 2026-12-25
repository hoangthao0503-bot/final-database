
SET SQL_SAFE_UPDATES = 0;
SET NAMES utf8mb4;
SET SESSION block_encryption_mode = 'aes-256-cbc';

-- =============================================================================
-- TINY COLLEGE - MOTOR VEHICLE POOL MANAGEMENT SYSTEM (CASE STUDY 12)
-- Script 02: Realistic Seed Data (DML) - >= 20 Consistent Rows per Table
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
-- VERIFICATION: Confirm every single table has >= 20 rows
-- =============================================================================
SELECT 'department'          AS table_name, COUNT(*) AS row_count FROM department
UNION ALL SELECT 'faculty',            COUNT(*) FROM faculty
UNION ALL SELECT 'tfbs_employee',      COUNT(*) FROM tfbs_employee
UNION ALL SELECT 'vehicle_type',       COUNT(*) FROM vehicle_type
UNION ALL SELECT 'vehicle',            COUNT(*) FROM vehicle
UNION ALL SELECT 'reservation',        COUNT(*) FROM reservation
UNION ALL SELECT 'checkout',           COUNT(*) FROM checkout
UNION ALL SELECT 'trip_completion',    COUNT(*) FROM trip_completion
UNION ALL SELECT 'department_billing', COUNT(*) FROM department_billing
UNION ALL SELECT 'maintenance_log',    COUNT(*) FROM maintenance_log
UNION ALL SELECT 'maintenance_detail', COUNT(*) FROM maintenance_detail
UNION ALL SELECT 'part',               COUNT(*) FROM part
UNION ALL SELECT 'parts_usage',        COUNT(*) FROM parts_usage
UNION ALL SELECT 'audit_log',          COUNT(*) FROM audit_log;

-- Khoi phuc Safe Updates ve mac dinh cua MySQL Workbench sau khi chay xong
SET SQL_SAFE_UPDATES = 1;
