-- 1. Create Database
CREATE DATABASE IF NOT EXISTS SchoolDB;
USE SchoolDB;

-- 2. Create Students Table
CREATE TABLE IF NOT EXISTS students (
    student_id INT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    class VARCHAR(20)
);

-- 3. Create Subjects Table
CREATE TABLE IF NOT EXISTS subjects (
    subject_id INT PRIMARY KEY,
    subject_name VARCHAR(100) NOT NULL
);

-- 4. Create Grades Table
CREATE TABLE IF NOT EXISTS grades (
    grade_id INT PRIMARY KEY AUTO_INCREMENT,
    student_id INT,
    subject_id INT,
    grade INT CHECK (grade BETWEEN 0 AND 100),
    FOREIGN KEY (student_id) REFERENCES students(student_id) ON DELETE CASCADE,
    FOREIGN KEY (subject_id) REFERENCES subjects(subject_id)
);

-- 5. Insert Sample Data
INSERT INTO students (student_id, name, class)
VALUES 
    (1, 'Karan Joshi', '10-A'),
    (2, 'Sneha Rao', '10-B');

INSERT INTO subjects (subject_id, subject_name)
VALUES 
    (101, 'Mathematics'),
    (102, 'Science')
ON DUPLICATE KEY UPDATE subject_name = VALUES(subject_name);

-- 6. Insert Grades (with FK checks)
INSERT INTO grades (student_id, subject_id, grade)
VALUES (1, 101, 78),
       (1, 102, 85),
       (2, 101, 45);

-- 7. Update Grade on Retest
UPDATE grades
SET grade = 92
WHERE student_id = 2 AND subject_id = 101;

-- 8. Delete Failing Grades on Student Withdrawal (ON DELETE CASCADE handles this)
-- Remove student and automatically remove their grades
DELETE FROM students WHERE student_id = 2;

-- 9. Modify CHECK Constraint: expand grade range to 150
-- MySQL does not support ALTER CHECK directly — workaround:
-- Drop & recreate table or constraint

-- Step 1: Drop old constraint
ALTER TABLE grades DROP CHECK grade;

-- Step 2: Add new CHECK constraint (0 to 150)
ALTER TABLE grades ADD CONSTRAINT chk_grade_range CHECK (grade BETWEEN 0 AND 150);

-- 10. Use Transaction for Batch Insert/Update with ROLLBACK
DELIMITER //

CREATE PROCEDURE BatchUpdateGrades()
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Batch update failed. Rolled back.';
    END;

    START TRANSACTION;

    -- Insert new grade
    INSERT INTO grades (student_id, subject_id, grade)
    VALUES (1, 102, 95);

    -- Update existing grade
    UPDATE grades SET grade = 88 WHERE student_id = 1 AND subject_id = 101;

    -- Uncomment the following line to simulate an error and test rollback
    -- INSERT INTO grades (student_id, subject_id, grade) VALUES (1, 999, 80); -- invalid FK

    COMMIT;
END;
//

DELIMITER ;

-- 11. Call the Batch Procedure
CALL BatchUpdateGrades();
