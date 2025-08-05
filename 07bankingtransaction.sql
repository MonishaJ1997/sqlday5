-- 1. Create the Database
CREATE DATABASE IF NOT EXISTS BankingDB;
USE BankingDB;

-- 2. Create Customers Table
CREATE TABLE IF NOT EXISTS customers (
    customer_id INT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(100)
);

-- 3. Create Accounts Table
CREATE TABLE IF NOT EXISTS accounts (
    account_id INT PRIMARY KEY,
    customer_id INT,
    balance DECIMAL(12,2) NOT NULL CHECK (balance >= 0),
    account_type VARCHAR(50),
    status ENUM('Active', 'Closed') DEFAULT 'Active',
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);

-- 4. Create Transactions Table
CREATE TABLE IF NOT EXISTS transactions (
    transaction_id INT PRIMARY KEY AUTO_INCREMENT,
    from_account INT,
    to_account INT,
    amount DECIMAL(12,2),
    transaction_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (from_account) REFERENCES accounts(account_id),
    FOREIGN KEY (to_account) REFERENCES accounts(account_id)
);

-- 5. Insert Sample Customers
INSERT INTO customers (customer_id, name, email)
VALUES 
    (1, 'Aarav Sharma', 'aarav@example.com'),
    (2, 'Diya Patel', 'diya@example.com')
ON DUPLICATE KEY UPDATE name = VALUES(name), email = VALUES(email);

-- 6. Insert Sample Accounts
INSERT INTO accounts (account_id, customer_id, balance, account_type)
VALUES 
    (101, 1, 10000.00, 'Savings'),
    (102, 2, 5000.00, 'Current')
ON DUPLICATE KEY UPDATE balance = VALUES(balance);

-- 7. Update Balance After Manual Transaction (Deposit)
UPDATE accounts
SET balance = balance + 2000
WHERE account_id = 101;

-- 8. Delete Closed Accounts
DELETE FROM accounts
WHERE status = 'Closed';

-- 9. Drop a FOREIGN KEY Constraint (e.g., to_account from transactions)
-- (MySQL assigns names like 'transactions_ibfk_2' automatically; you must look up the FK name before dropping.)
-- For example purposes, here’s a generic drop statement:
ALTER TABLE transactions DROP FOREIGN KEY transactions_ibfk_2;

-- 10. Create Stored Procedure for Money Transfer with ROLLBACK on Failure
DELIMITER //

CREATE PROCEDURE TransferFunds (
    IN sender INT,
    IN receiver INT,
    IN amount DECIMAL(12,2)
)
BEGIN
    DECLARE sender_balance DECIMAL(12,2);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Transfer failed. Rolled back.';
    END;

    START TRANSACTION;

    SELECT balance INTO sender_balance FROM accounts WHERE account_id = sender FOR UPDATE;

    IF sender_balance < amount THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Insufficient balance.';
    END IF;

    -- Debit sender
    UPDATE accounts SET balance = balance - amount WHERE account_id = sender;

    -- Credit receiver
    UPDATE accounts SET balance = balance + amount WHERE account_id = receiver;

    -- Record transaction
    INSERT INTO transactions (from_account, to_account, amount)
    VALUES (sender, receiver, amount);

    COMMIT;
END;
//

DELIMITER ;

-- 11. Call Procedure to Transfer Funds
CALL TransferFunds(101, 102, 1500.00);
