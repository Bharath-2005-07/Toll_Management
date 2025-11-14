-- Create the database (Optional)
CREATE DATABASE IF NOT EXISTS toll_plaza_db;
USE toll_plaza_db;

-- ---------------------------------
-- 1. DROP TABLES (for clean re-run)
-- ---------------------------------
DROP TABLE IF EXISTS TOLL_TRANSACTION;
DROP TABLE IF EXISTS FARE_RULES_AUDIT; -- New audit table
DROP TABLE IF EXISTS STAFF;
DROP TABLE IF EXISTS FARE_RULES;
DROP TABLE IF EXISTS VEHICLE;
DROP TABLE IF EXISTS TOLL_BOOTH;
DROP TABLE IF EXISTS TOLL_PLAZA;
DROP TABLE IF EXISTS VEHICLE_TYPE;

-- ---------------------------------
-- 2. CREATE TABLES (DDL)
-- ---------------------------------

CREATE TABLE VEHICLE_TYPE (
    type_id INT PRIMARY KEY AUTO_INCREMENT,
    type_name VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE TOLL_PLAZA (
    plaza_id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL,
    location VARCHAR(255) NOT NULL
);

CREATE TABLE TOLL_BOOTH (
    booth_id INT PRIMARY KEY AUTO_INCREMENT,
    booth_no INT NOT NULL,
    plaza_id INT NOT NULL,
    CONSTRAINT fk_plaza FOREIGN KEY (plaza_id) REFERENCES TOLL_PLAZA(plaza_id) ON DELETE CASCADE
);

CREATE TABLE STAFF (
    staff_id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL,
    role VARCHAR(50) NOT NULL,
    phone VARCHAR(15),
    booth_id INT,
    CONSTRAINT fk_staff_booth FOREIGN KEY (booth_id) REFERENCES TOLL_BOOTH(booth_id) ON DELETE SET NULL
);

CREATE TABLE VEHICLE (
    plate_no VARCHAR(20) PRIMARY KEY,
    type_id INT NOT NULL,
    CONSTRAINT fk_vehicle_type FOREIGN KEY (type_id) REFERENCES VEHICLE_TYPE(type_id) ON DELETE RESTRICT
);

CREATE TABLE FARE_RULES (
    rule_id INT PRIMARY KEY AUTO_INCREMENT,
    start_plaza_id INT NOT NULL,
    destination_plaza_id INT NOT NULL,
    type_id INT NOT NULL,
    fare DECIMAL(10, 2) NOT NULL,
    CONSTRAINT fk_fare_start_plaza FOREIGN KEY (start_plaza_id) REFERENCES TOLL_PLAZA(plaza_id) ON DELETE CASCADE,
    CONSTRAINT fk_fare_dest_plaza FOREIGN KEY (destination_plaza_id) REFERENCES TOLL_PLAZA(plaza_id) ON DELETE CASCADE,
    CONSTRAINT fk_fare_vehicle_type FOREIGN KEY (type_id) REFERENCES VEHICLE_TYPE(type_id) ON DELETE CASCADE,
    UNIQUE KEY (start_plaza_id, destination_plaza_id, type_id)
);

CREATE TABLE TOLL_TRANSACTION (
    ticket_id INT PRIMARY KEY AUTO_INCREMENT,
    plate_no VARCHAR(20) NOT NULL,
    entry_time DATETIME NOT NULL,
    start_booth_id INT NOT NULL,
    destination_plaza_id INT NOT NULL,
    payment_mode VARCHAR(50) NOT NULL,
    fare_amount DECIMAL(10, 2) NOT NULL,
    CONSTRAINT fk_trans_vehicle FOREIGN KEY (plate_no) REFERENCES VEHICLE(plate_no) ON DELETE RESTRICT,
    CONSTRAINT fk_trans_start_booth FOREIGN KEY (start_booth_id) REFERENCES TOLL_BOOTH(booth_id) ON DELETE RESTRICT,
    CONSTRAINT fk_trans_dest_plaza FOREIGN KEY (destination_plaza_id) REFERENCES TOLL_PLAZA(plaza_id) ON DELETE RESTRICT
);

-- New Table for Auditing Fare Changes
CREATE TABLE FARE_RULES_AUDIT (
    audit_id INT PRIMARY KEY AUTO_INCREMENT,
    rule_id INT NOT NULL,
    old_fare DECIMAL(10, 2) NOT NULL,
    new_fare DECIMAL(10, 2) NOT NULL,
    changed_by VARCHAR(50), -- Can be set by the application
    changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ---------------------------------
-- 3. POPULATE INITIAL DATA (DML)
-- ---------------------------------
INSERT INTO VEHICLE_TYPE (type_name) VALUES
('Car'), ('Bus'), ('Truck'), ('Motorcycle');

INSERT INTO TOLL_PLAZA (name, location) VALUES
('Plaza A (South)', 'KM 0'),
('Plaza B (Midpoint)', 'KM 50'),
('Plaza C (North)', 'KM 100');

INSERT INTO TOLL_BOOTH (booth_no, plaza_id) VALUES
(101, 1), (102, 1), (201, 2), (202, 2), (301, 3), (302, 3);

INSERT INTO STAFF (name, role, phone, booth_id) VALUES
('Anil Kumar', 'Operator', '9876543210', 1),
('Sunita Sharma', 'Operator', '8765432109', 3);

INSERT INTO VEHICLE (plate_no, type_id) VALUES
('KA-01-AB-1234', 1), ('KA-05-CD-5678', 2);

INSERT INTO FARE_RULES (start_plaza_id, destination_plaza_id, type_id, fare) VALUES
(1, 2, 1, 50.00), (1, 3, 1, 100.00), (1, 3, 2, 300.00),
(2, 1, 1, 50.00), (2, 3, 1, 60.00), (3, 1, 1, 100.00);

-- ---------------------------------
-- 4. ADVANCED DB FEATURES
-- ---------------------------------

-- Set delimiter for creating complex statements
DELIMITER $$

-- ---------
-- FUNCTION 1: Get Plaza ID from Booth ID
-- ---------
CREATE FUNCTION fn_GetStartPlazaID(
    f_booth_id INT
)
RETURNS INT
DETERMINISTIC
BEGIN
    DECLARE v_plaza_id INT;
    SELECT plaza_id INTO v_plaza_id
    FROM TOLL_BOOTH
    WHERE booth_id = f_booth_id;
    RETURN v_plaza_id;
END$$

-- ---------
-- FUNCTION 2: Get Fare from Route & Vehicle
-- ---------
CREATE FUNCTION fn_GetFare(
    f_start_plaza_id INT,
    f_destination_plaza_id INT,
    f_type_id INT
)
RETURNS DECIMAL(10, 2)
DETERMINISTIC
BEGIN
    DECLARE v_fare DECIMAL(10, 2);
    
    SELECT fare INTO v_fare
    FROM FARE_RULES
    WHERE start_plaza_id = f_start_plaza_id
      AND destination_plaza_id = f_destination_plaza_id
      AND type_id = f_type_id;
      
    RETURN v_fare;
END$$

-- ---------
-- PROCEDURE 1: The main logic for logging a new transaction
-- ---------
CREATE PROCEDURE sp_LogNewTransaction(
    IN p_plate_no VARCHAR(20),
    IN p_type_id INT,
    IN p_start_booth_id INT,
    IN p_destination_plaza_id INT,
    IN p_payment_mode VARCHAR(50)
)
BEGIN
    -- Declare variables
    DECLARE v_start_plaza_id INT;
    DECLARE v_fare DECIMAL(10, 2);

    -- 1. Create or update the vehicle (Auto-create)
    INSERT INTO VEHICLE (plate_no, type_id)
    VALUES (p_plate_no, p_type_id)
    ON DUPLICATE KEY UPDATE type_id = p_type_id;

    -- 2. Find the start_plaza_id (using Function 1)
    SET v_start_plaza_id = fn_GetStartPlazaID(p_start_booth_id);

    -- 3. Calculate the fare (using Function 2)
    SET v_fare = fn_GetFare(v_start_plaza_id, p_destination_plaza_id, p_type_id);

    -- 4. Log the complete transaction
    -- The validation trigger (tr_ValidateFareOnInsert) will run here
    INSERT INTO TOLL_TRANSACTION
        (plate_no, entry_time, start_booth_id, destination_plaza_id, payment_mode, fare_amount)
    VALUES
        (p_plate_no, NOW(), p_start_booth_id, p_destination_plaza_id, p_payment_mode, v_fare);

END$$

-- ---------
-- PROCEDURE 2: Safely add a new fare rule, preventing duplicates
-- ---------
CREATE PROCEDURE sp_AddNewFareRule(
    IN p_start_plaza_id INT,
    IN p_dest_plaza_id INT,
    IN p_type_id INT,
    IN p_fare DECIMAL(10, 2)
)
BEGIN
    DECLARE v_rule_exists INT;
    
    SELECT COUNT(*) INTO v_rule_exists
    FROM FARE_RULES
    WHERE start_plaza_id = p_start_plaza_id
      AND destination_plaza_id = p_dest_plaza_id
      AND type_id = p_type_id;
      
    IF v_rule_exists = 0 THEN
        INSERT INTO FARE_RULES (start_plaza_id, destination_plaza_id, type_id, fare)
        VALUES (p_start_plaza_id, p_dest_plaza_id, p_type_id, p_fare);
    ELSE
        -- Throw an error if the rule already exists
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'This fare rule already exists.';
    END IF;
END$$


-- TRIGGER 1: Vehicle plate number validation
CREATE TRIGGER tr_ValidatePlateFormat
BEFORE INSERT ON VEHICLE
FOR EACH ROW
BEGIN
    IF NEW.plate_no NOT REGEXP '^[A-Z]{2}[0-9]{2}[A-Z]{2}[0-9]{4}$' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Invalid plate number format. Expected format: XX-00-XX-0000';
    END IF;
END $$
-- ---------
-- TRIGGER 2: Audit all fare changes
-- ---------
CREATE TRIGGER tr_AuditFareChanges
AFTER UPDATE ON FARE_RULES
FOR EACH ROW
BEGIN
    -- Log the old and new fare to the audit table
    IF OLD.fare != NEW.fare THEN
        INSERT INTO FARE_RULES_AUDIT (rule_id, old_fare, new_fare, changed_by)
        VALUES (OLD.rule_id, OLD.fare, NEW.fare, USER()); -- USER() gets the current DB user
    END IF;
END$$

-- ---------
-- TRIGGER 3: Validate fare amount before any transaction is inserted
-- ---------
CREATE TRIGGER tr_ValidateFareOnInsert
BEFORE INSERT ON TOLL_TRANSACTION
FOR EACH ROW
BEGIN
    DECLARE v_correct_fare DECIMAL(10, 2);
    DECLARE v_start_plaza_id INT;
    DECLARE v_type_id INT;

    -- Get the data needed for calculation
    SET v_start_plaza_id = fn_GetStartPlazaID(NEW.start_booth_id);
    SELECT type_id INTO v_type_id FROM VEHICLE WHERE plate_no = NEW.plate_no;
    SET v_correct_fare = fn_GetFare(v_start_plaza_id, NEW.destination_plaza_id, v_type_id);

    -- Check if the inserted fare is correct. Allow for NULL (if rule doesn't exist)
    IF v_correct_fare IS NOT NULL AND NEW.fare_amount != v_correct_fare THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Invalid fare amount. Transaction blocked by trigger.';
    -- Check if a fare rule even exists
    ELSEIF v_correct_fare IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'No fare rule exists for this route. Transaction blocked.';
    END IF;
END$$

-- Reset delimiter
DELIMITER ;

-- ---------------------------------
-- 5. EXAMPLE USAGE (Replaces DML for Transactions)
-- ---------------------------------

-- Now, to add transactions, we CALL the procedure
-- This is what your Flask app will do.

-- Example 1: Log a transaction for 'KA-01-AB-1234' (Car, type_id 1)
-- from Booth 1 (Plaza A) to Plaza C (ID 3)
CALL sp_LogNewTransaction('KA-01-AB-1234', 1, 1, 3, 'FASTag');

-- Example 2: Log a transaction for a NEW vehicle 'TN-05-R-5555' (Bus, type_id 2)
-- from Booth 3 (Plaza B) to Plaza A (ID 1)
-- CALL sp_LogNewTransaction('TN-05-R-5555', 2, 3, 1, 'Cash');

-- Example 3: Test the audit trigger
-- Update the fare for the Car from Plaza A to C
UPDATE FARE_RULES SET fare = 110.00 WHERE rule_id = 2;

-- Check the results
SELECT * FROM TOLL_TRANSACTION;
SELECT * FROM VEHICLE; -- You will see 'TN-05-R-5555' was added automatically
SELECT * FROM FARE_RULES_AUDIT; -- You will see the record of the 100.00 -> 110.00 change