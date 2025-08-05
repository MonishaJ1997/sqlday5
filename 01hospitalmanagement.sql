-- 1. Create Database if not exists
CREATE DATABASE IF NOT EXISTS HospitalDB;
USE HospitalDB;

-- 2. Create Table: departments
CREATE TABLE IF NOT EXISTS departments (
    dept_id INT PRIMARY KEY,
    dept_name VARCHAR(100) NOT NULL
);

-- 3. Create Table: doctors
CREATE TABLE IF NOT EXISTS doctors (
    doctor_id INT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    specialization VARCHAR(100),
    dept_id INT,
    FOREIGN KEY (dept_id) REFERENCES departments(dept_id)
);

-- 4. Create Table: patients
CREATE TABLE IF NOT EXISTS patients (
    patient_id INT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    age INT NOT NULL CHECK (age BETWEEN 0 AND 120),
    gender VARCHAR(10) NOT NULL
);

-- 5. Create Table: appointments
CREATE TABLE IF NOT EXISTS appointments (
    appointment_id INT PRIMARY KEY,
    patient_id INT,
    doctor_id INT,
    appointment_date DATE,
    reason VARCHAR(255),
    FOREIGN KEY (patient_id) REFERENCES patients(patient_id),
    FOREIGN KEY (doctor_id) REFERENCES doctors(doctor_id)
);

-- 6. Insert Sample Data

-- Departments
INSERT INTO departments (dept_id, dept_name)
VALUES 
    (1, 'Cardiology'),
    (2, 'Neurology')
ON DUPLICATE KEY UPDATE dept_name = VALUES(dept_name);

-- Doctors
INSERT INTO doctors (doctor_id, name, specialization, dept_id)
VALUES 
    (101, 'Dr. Meera', 'Cardiologist', 1),
    (103, 'Dr. Rahul', 'Neurologist', 2)
ON DUPLICATE KEY UPDATE name = VALUES(name), specialization = VALUES(specialization), dept_id = VALUES(dept_id);

-- Patients
INSERT INTO patients (patient_id, name, age, gender)
VALUES 
    (1, 'Aarav Sharma', 35, 'Male'),
    (2, 'Riya Singh', 29, 'Female')
ON DUPLICATE KEY UPDATE name = VALUES(name), age = VALUES(age), gender = VALUES(gender);

-- Appointments
INSERT INTO appointments (appointment_id, patient_id, doctor_id, appointment_date, reason)
VALUES 
    (2001, 1, 101, '2025-08-10', 'Routine Checkup'),
    (2003, 2, 103, '2025-08-12', 'Migraine Consultation')
ON DUPLICATE KEY UPDATE patient_id = VALUES(patient_id), doctor_id = VALUES(doctor_id), appointment_date = VALUES(appointment_date), reason = VALUES(reason);

-- 7. Update Doctor's specialization and department
UPDATE doctors
SET specialization = 'Cardiologist Senior',
    dept_id = 1
WHERE doctor_id = 101;

-- 8. Demonstrate Delete with SAVEPOINT & ROLLBACK
START TRANSACTION;

SAVEPOINT before_delete;

-- Try deleting patient and appointments
DELETE FROM appointments WHERE patient_id = 2;
DELETE FROM patients WHERE patient_id = 2;

-- If needed, rollback
-- ROLLBACK TO before_delete;

-- Commit changes if deletion confirmed
COMMIT;

-- 9. Demonstrate Atomicity
START TRANSACTION;

-- Update doctor
UPDATE doctors
SET specialization = 'Neuro Consultant'
WHERE doctor_id = 103;

-- Update related appointment
UPDATE appointments
SET reason = 'Follow-up for seizures'
WHERE appointment_id = 2003;

-- If both succeed
COMMIT;

-- Else, rollback everything
-- ROLLBACK;
