-- 1. Create the database if it doesn't exist
CREATE DATABASE IF NOT EXISTS CourseDB;
USE CourseDB;

-- 2. Create table: students
CREATE TABLE IF NOT EXISTS students (
    student_id INT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(100) UNIQUE
);

-- 3. Create table: courses
CREATE TABLE IF NOT EXISTS courses (
    course_id INT PRIMARY KEY,
    course_name VARCHAR(100) NOT NULL,
    total_seats INT NOT NULL,
    available_seats INT NOT NULL
);

-- 4. Create table: enrollments
CREATE TABLE IF NOT EXISTS enrollments (
    enrollment_id INT PRIMARY KEY,
    student_id INT,
    course_id INT,
    grade INT CHECK (grade BETWEEN 0 AND 100),
    FOREIGN KEY (student_id) REFERENCES students(student_id) ON DELETE CASCADE,
    FOREIGN KEY (course_id) REFERENCES courses(course_id)
);

-- 5. Sample data insert
INSERT INTO students (student_id, name, email)
VALUES (1, 'Aanya Mehta', 'aanya@example.com'),
       (2, 'Karan Verma', 'karan@example.com')
ON DUPLICATE KEY UPDATE name = VALUES(name), email = VALUES(email);

INSERT INTO courses (course_id, course_name, total_seats, available_seats)
VALUES (101, 'Data Science', 30, 30),
       (102, 'Web Development', 25, 25)
ON DUPLICATE KEY UPDATE course_name = VALUES(course_name), total_seats = VALUES(total_seats), available_seats = VALUES(available_seats);

-- 6. Enroll students (Foreign Key checks apply)
INSERT INTO enrollments (enrollment_id, student_id, course_id, grade)
VALUES (1001, 1, 101, 85),
       (1002, 2, 102, 78);

-- 7. Update course availability after enrollment
UPDATE courses
SET available_seats = available_seats - 1
WHERE course_id = 101;

UPDATE courses
SET available_seats = available_seats - 1
WHERE course_id = 102;

-- 8. Delete a student and ON DELETE CASCADE removes enrollments
DELETE FROM students
WHERE student_id = 2;

-- 9. Drop and Recreate CHECK constraint for grade scale update (MySQL 8+)
-- First, drop the constraint (MySQL doesn't support naming CHECK constraints directly, so we recreate table)
ALTER TABLE enrollments DROP CHECK grade;

-- Recreate with new range (e.g., 0–150)
ALTER TABLE enrollments ADD CHECK (grade BETWEEN 0 AND 150);

-- 10. Transaction: Bulk enrollment with COMMIT and ROLLBACK
START TRANSACTION;

-- Savepoint (optional)
SAVEPOINT bulk_enroll;

INSERT INTO enrollments (enrollment_id, student_id, course_id, grade)
VALUES 
    (1003, 1, 102, 92);

UPDATE courses
SET available_seats = available_seats - 1
WHERE course_id = 102;

-- Simulate error (uncomment to test rollback)
-- SELECT 1 / 0;

-- If everything is okay
COMMIT;

-- If error: ROLLBACK TO bulk_enroll;

-- 11. Consistency Example: Partial Update (simulate failure)
START TRANSACTION;

UPDATE enrollments
SET grade = 88
WHERE enrollment_id = 1001;

UPDATE courses
SET available_seats = available_seats + 1
WHERE course_id = 101;

-- Simulate error
-- SELECT invalid_column FROM nonexistent_table;

-- Ensure consistent state
-- ROLLBACK; -- if failure
COMMIT;     -- if success
