-- 1. Create Database
CREATE DATABASE IF NOT EXISTS PayrollDB;
USE PayrollDB;

-- 2. Create Table: departments
CREATE TABLE IF NOT EXISTS departments (
    dept_id INT PRIMARY KEY,
    dept_name VARCHAR(100) NOT NULL
);

-- 3. Create Table: employees
CREATE TABLE IF NOT EXISTS employees (
    employee_id INT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(100) UNIQUE,
    dept_id INT NOT NULL,
    FOREIGN KEY (dept_id) REFERENCES departments(dept_id)
);

-- 4. Create Table: salaries
CREATE TABLE IF NOT EXISTS salaries (
    salary_id INT PRIMARY KEY,
    employee_id INT,
    amount DECIMAL(10, 2) CHECK (amount > 10000),
    last_updated DATE,
    FOREIGN KEY (employee_id) REFERENCES employees(employee_id)
);

-- 5. Insert Sample Data

-- Departments
INSERT INTO departments (dept_id, dept_name)
VALUES 
    (1, 'HR'),
    (2, 'Engineering'),
    (3, 'Finance')
ON DUPLICATE KEY UPDATE dept_name = VALUES(dept_name);

-- Employees
INSERT INTO employees (employee_id, name, email, dept_id)
VALUES 
    (101, 'Anika Joshi', 'anika.joshi@example.com', 2),
    (102, 'Rohan Patel', 'rohan.patel@example.com', 1)
ON DUPLICATE KEY UPDATE name = VALUES(name), email = VALUES(email), dept_id = VALUES(dept_id);

-- Salaries
INSERT INTO salaries (salary_id, employee_id, amount, last_updated)
VALUES 
    (1, 101, 60000.00, '2025-08-01'),
    (2, 102, 45000.00, '2025-08-01')
ON DUPLICATE KEY UPDATE amount = VALUES(amount), last_updated = VALUES(last_updated);

-- 6. Update Salary for Promotion
UPDATE salaries
SET amount = 70000.00,
    last_updated = CURDATE()
WHERE employee_id = 101;

-- 7. Delete Employees Who Resigned
DELETE FROM salaries WHERE employee_id = 102;
DELETE FROM employees WHERE employee_id = 102;

-- 8. Modify Constraint on Email Length (in MySQL, alter by dropping and recreating)

-- Drop UNIQUE constraint on email (if constraint name is known; assume default name here)
ALTER TABLE employees MODIFY email VARCHAR(255); -- increased length
-

-- Reapply UNIQUE constraint (if dropped)
-- ALTER TABLE employees ADD CONSTRAINT UNIQUE (email);

-- 9. Transaction: Bulk Bonus Insert with SAVEPOINT & ROLLBACK

START TRANSACTION;

SAVEPOINT bonus_insert;

-- Bulk bonus insert (assume bonuses are added as new salary rows or adjustments)
-- Simulate with INSERT or UPDATE. Here, updating existing salary:
UPDATE salaries
SET amount = amount + 5000,
    last_updated = CURDATE()
WHERE employee_id = 101;

-- Simulate a failure (uncomment to test)
-- SELECT 1 / 0;

-- If error occurs, rollback to savepoint
-- ROLLBACK TO bonus_insert;

-- If all is good
COMMIT;
