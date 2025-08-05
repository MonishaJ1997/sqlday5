-- 1. Create database
CREATE DATABASE IF NOT EXISTS BillingDB;
USE BillingDB;

-- 2. Drop tables if exist (reverse dependency order)
DROP TABLE IF EXISTS payments;
DROP TABLE IF EXISTS subscriptions;
DROP TABLE IF EXISTS plans;
DROP TABLE IF EXISTS users;

-- 3. Create users table
CREATE TABLE users (
    user_id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(100) UNIQUE
);

-- 4. Create plans table
CREATE TABLE plans (
    plan_id INT PRIMARY KEY AUTO_INCREMENT,
    plan_name VARCHAR(100) NOT NULL,
    price DECIMAL(10,2) NOT NULL,
    duration_days INT NOT NULL,
    end_date DATE NOT NULL
);

-- 5. Create subscriptions table
CREATE TABLE subscriptions (
    subscription_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT NOT NULL,
    plan_id INT NOT NULL,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    FOREIGN KEY (plan_id) REFERENCES plans(plan_id) ON DELETE CASCADE,
    CHECK (start_date < end_date)
);

-- 6. Create payments table
CREATE TABLE payments (
    payment_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT NOT NULL,
    plan_id INT NOT NULL,
    amount DECIMAL(10,2) NOT NULL,
    payment_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(user_id),
    FOREIGN KEY (plan_id) REFERENCES plans(plan_id)
);

-- 7. Insert sample users and plans
INSERT INTO users (name, email) VALUES
('Alice', 'alice@example.com'),
('Bob', 'bob@example.com');

INSERT INTO plans (plan_name, price, duration_days, end_date) VALUES
('Monthly Plan', 299.99, 30, '2025-12-31'),
('Yearly Plan', 2999.99, 365, '2026-12-31');

-- 8. Insert subscription with FK to plans
INSERT INTO subscriptions (user_id, plan_id, start_date, end_date)
VALUES (1, 1, '2025-08-01', '2025-08-31');

-- 9. Update renewal dates using SAVEPOINT and TRANSACTION
DELIMITER //

CREATE PROCEDURE RenewSubscription (
    IN p_subscription_id INT,
    IN p_new_start DATE,
    IN p_new_end DATE
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Renewal failed. Rolled back.';
    END;

    START TRANSACTION;

    SAVEPOINT before_update;

    -- Update renewal dates
    UPDATE subscriptions
    SET start_date = p_new_start,
        end_date = p_new_end
    WHERE subscription_id = p_subscription_id;

    -- Simulate a critical point where durability is important
    COMMIT;  -- Durable before disconnect or failure
END;
//
DELIMITER ;

-- 10. Test renewal
CALL RenewSubscription(1, '2025-09-01', '2025-09-30');

-- 11. Delete expired plans
DELETE FROM plans
WHERE end_date < CURDATE();
