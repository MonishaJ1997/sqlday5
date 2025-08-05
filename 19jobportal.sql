-- 1. Create database
CREATE DATABASE IF NOT EXISTS JobPortalDB;
USE JobPortalDB;

-- 2. Drop tables (reverse dependency order)
DROP TABLE IF EXISTS applications;
DROP TABLE IF EXISTS jobs;
DROP TABLE IF EXISTS applicants;
DROP TABLE IF EXISTS recruiters;

-- 3. Create recruiters table
CREATE TABLE recruiters (
    recruiter_id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(100) UNIQUE
);

-- 4. Create applicants table
CREATE TABLE applicants (
    applicant_id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(100) UNIQUE,
    experience INT NOT NULL CHECK (experience >= 0)
);

-- 5. Create jobs table
CREATE TABLE jobs (
    job_id INT PRIMARY KEY AUTO_INCREMENT,
    recruiter_id INT NOT NULL,
    title VARCHAR(100) NOT NULL,
    description TEXT,
    deadline DATE,
    FOREIGN KEY (recruiter_id) REFERENCES recruiters(recruiter_id)
);

-- 6. Create applications table
CREATE TABLE applications (
    application_id INT PRIMARY KEY AUTO_INCREMENT,
    applicant_id INT NOT NULL,
    job_id INT NOT NULL,
    status ENUM('Applied', 'Interview', 'Rejected', 'Hired') DEFAULT 'Applied',
    application_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE (applicant_id, job_id),
    FOREIGN KEY (applicant_id) REFERENCES applicants(applicant_id) ON DELETE CASCADE,
    FOREIGN KEY (job_id) REFERENCES jobs(job_id) ON DELETE CASCADE
);

-- 7. Sample data for recruiters & applicants
INSERT INTO recruiters (name, email) VALUES
('Acme HR', 'hr@acme.com');

INSERT INTO applicants (name, email, experience) VALUES
('Alice', 'alice@example.com', 2),
('Bob', 'bob@example.com', 5);

-- 8. Post a job
INSERT INTO jobs (recruiter_id, title, description, deadline)
VALUES (1, 'Software Engineer', 'Backend development using Java.', '2025-09-30');

-- 9. Insert application (UNIQUE on applicant+job enforced)
INSERT INTO applications (applicant_id, job_id) VALUES (1, 1);

-- 10. Update application status
UPDATE applications
SET status = 'Interview'
WHERE application_id = 1;

-- 11. Delete applications after job deadline
DELETE FROM applications
WHERE job_id IN (
    SELECT job_id FROM jobs WHERE deadline < CURDATE()
);

-- 12. Drop and recreate CHECK on experience
ALTER TABLE applicants DROP CHECK applicants_chk_1;

ALTER TABLE applicants
ADD CONSTRAINT chk_experience_nonnegative CHECK (experience >= 0 AND experience <= 40);

-- 13. Procedure: Post job + notify (simulate)
DELIMITER //

CREATE PROCEDURE PostJobAndNotify(
    IN p_recruiter_id INT,
    IN p_title VARCHAR(100),
    IN p_description TEXT,
    IN p_deadline DATE
)
BEGIN
    DECLARE new_job_id INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Posting job failed. Rolled back.';
    END;

    START TRANSACTION;

    -- Insert job
    INSERT INTO jobs (recruiter_id, title, description, deadline)
    VALUES (p_recruiter_id, p_title, p_description, p_deadline);

    SET new_job_id = LAST_INSERT_ID();

    -- Simulate notifying all applicants (e.g., create dummy "notifications")
    -- For demo: Insert a dummy application for each applicant (skip in real prod)
    INSERT INTO applications (applicant_id, job_id)
    SELECT applicant_id, new_job_id FROM applicants;

    COMMIT;
END;
//
DELIMITER ;

-- 14. Test Procedure
CALL PostJobAndNotify(1, 'Data Analyst', 'Work with big data tools.', '2025-10-30');
