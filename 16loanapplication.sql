-- 1. Create database
CREATE DATABASE IF NOT EXISTS LoanSystem;
USE LoanSystem;

-- 2. Drop existing tables (in reverse order of dependencies)
DROP TABLE IF EXISTS disbursements;
DROP TABLE IF EXISTS documents;
DROP TABLE IF EXISTS loans;
DROP TABLE IF EXISTS applicants;

CREATE TABLE applicants (
    applicant_id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(100) UNIQUE,
    phone VARCHAR(15) UNIQUE,
    applied_on TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- 4. Create loans table
CREATE TABLE loans (
    loan_id INT PRIMARY KEY AUTO_INCREMENT,
    applicant_id INT,
    amount DECIMAL(12, 2),
    status ENUM('Submitted', 'Verified', 'Approved', 'Disbursed', 'Rejected') DEFAULT 'Submitted',
    FOREIGN KEY (applicant_id) REFERENCES applicants(applicant_id),
    CHECK (amount <= 1000000)
);

-- 5. Create documents table
CREATE TABLE documents (
    doc_id INT PRIMARY KEY AUTO_INCREMENT,
    loan_id INT,
    doc_type VARCHAR(100),
    verified BOOLEAN DEFAULT FALSE,
    FOREIGN KEY (loan_id) REFERENCES loans(loan_id)
);

-- 6. Create disbursements table
CREATE TABLE disbursements (
    disbursement_id INT PRIMARY KEY AUTO_INCREMENT,
    loan_id INT NOT NULL,
    disbursed_amount DECIMAL(12, 2) NOT NULL,
    disbursed_on TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (loan_id) REFERENCES loans(loan_id)
);


-- 7. Sample data
INSERT INTO applicants (name, email, phone)
VALUES ('Rahul Singh', 'rahul@example.com', '9991112233');

INSERT INTO loans (applicant_id, amount)
VALUES (1, 500000.00);

INSERT INTO documents (loan_id, doc_type, verified)
VALUES 
(1, 'ID Proof', TRUE),
(1, 'Income Proof', TRUE);

-- 8. Stored procedure: Full loan processing
DELIMITER //
DROP PROCEDURE IF EXISTS ProcessLoan;

CREATE PROCEDURE ProcessLoan(
    IN p_loan_id INT,
    IN p_amount DECIMAL(12,2)
)
BEGIN
    DECLARE doc_verified_count INT;
    DECLARE total_docs INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Loan process failed. Rolled back.';
    END;

    START TRANSACTION;

    SELECT COUNT(*) INTO doc_verified_count
    FROM documents
    WHERE loan_id = p_loan_id AND verified = TRUE;

    SELECT COUNT(*) INTO total_docs
    FROM documents
    WHERE loan_id = p_loan_id;

    IF doc_verified_count < total_docs THEN
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'All documents not verified.';
    END IF;

    UPDATE loans SET status = 'Verified' WHERE loan_id = p_loan_id;
    UPDATE loans SET status = 'Approved' WHERE loan_id = p_loan_id;

    SAVEPOINT before_disbursement;

    INSERT INTO disbursements (loan_id, disbursed_amount)
    VALUES (p_loan_id, p_amount);

    UPDATE loans SET status = 'Disbursed' WHERE loan_id = p_loan_id;

    COMMIT;
END;
//

DELIMITER ;

-- 9. Test: Call procedure
CALL ProcessLoan(1, 500000.00);

-- 10. Delete unverified loans (applications not verified)
SET SQL_SAFE_UPDATES = 0;

DELETE loans
FROM loans
LEFT JOIN documents ON loans.loan_id = documents.loan_id
WHERE documents.verified IS NULL;


