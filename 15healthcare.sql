-- 1. Create the database
CREATE DATABASE IF NOT EXISTS HealthcareDB;
USE HealthcareDB;

-- 2. Drop existing tables to avoid errors during re-run
DROP TABLE IF EXISTS prescriptions;
DROP TABLE IF EXISTS medications;
DROP TABLE IF EXISTS patients;
DROP TABLE IF EXISTS doctors;

-- 3. Create doctors table
CREATE TABLE doctors (
    doctor_id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL,
    specialization VARCHAR(100)
);

-- 4. Create patients table
CREATE TABLE patients (
    patient_id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL,
    birth_date DATE
);

-- 5. Create medications table
CREATE TABLE medications (
    medication_id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL,
    stock INT NOT NULL
);

-- 6. Create prescriptions table
CREATE TABLE prescriptions (
    prescription_id INT PRIMARY KEY AUTO_INCREMENT,
    doctor_id INT,
    patient_id INT,
    medication_id INT NULL, -- Optional
    dosage INT CHECK (dosage BETWEEN 1 AND 5),
    prescribed_date DATE DEFAULT CURDATE(),
    FOREIGN KEY (doctor_id) REFERENCES doctors(doctor_id),
    FOREIGN KEY (patient_id) REFERENCES patients(patient_id),
    FOREIGN KEY (medication_id) REFERENCES medications(medication_id)
);

-- 7. Sample data
INSERT INTO doctors (name, specialization)
VALUES 
('Dr. Aarthi', 'Cardiology'), 
('Dr. Vivek', 'Dermatology');

INSERT INTO patients (name, birth_date)
VALUES 
('Suresh Kumar', '1985-02-15'), 
('Anita Verma', '1992-09-10');

INSERT INTO medications (name, stock)
VALUES 
('Paracetamol', 100), 
('Amoxicillin', 50);

-- 8. Procedure: Prescribe with transaction, stock check, rollback
DROP PROCEDURE IF EXISTS PrescribeMedication;

DELIMITER //

CREATE PROCEDURE PrescribeMedication (
    IN p_doctor_id INT,
    IN p_patient_id INT,
    IN p_medication_id INT,
    IN p_dosage INT
)
BEGIN
    DECLARE med_stock INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Prescription failed. Rolled back.';
    END;

    START TRANSACTION;

    -- Check current stock
    SELECT stock INTO med_stock 
    FROM medications 
    WHERE medication_id = p_medication_id;

    IF med_stock < p_dosage THEN
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Insufficient stock.';
    END IF;

    -- Insert prescription
    INSERT INTO prescriptions (doctor_id, patient_id, medication_id, dosage)
    VALUES (p_doctor_id, p_patient_id, p_medication_id, p_dosage);

    -- Update medication stock
    UPDATE medications
    SET stock = stock - p_dosage
    WHERE medication_id = p_medication_id;

    COMMIT;
END;
//

DELIMITER ;

-- 9. Call the procedure (valid)
CALL PrescribeMedication(1, 1, 1, 2);  -- Should succeed

-- 10. Call the procedure (invalid - fails due to high dosage)
-- CALL PrescribeMedication(1, 2, 2, 1000);  -- Uncomment to test rollback

-- 11. Delete old prescriptions (older than 6 months)
DELETE FROM prescriptions
WHERE prescribed_date < (CURDATE() - INTERVAL 6 MONTH);
