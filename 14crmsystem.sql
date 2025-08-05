-- 1. Create the database
CREATE DATABASE IF NOT EXISTS CRMSystem;
USE CRMSystem;

-- 2. Create leads table
CREATE TABLE IF NOT EXISTS leads (
    lead_id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(100) UNIQUE,
    phone VARCHAR(15) UNIQUE,
    status ENUM('New', 'Contacted', 'Converted') DEFAULT 'New',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 3. Create customers table
CREATE TABLE IF NOT EXISTS customers (
    customer_id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(100),
    phone VARCHAR(15)
);

-- 4. Create sales table
CREATE TABLE IF NOT EXISTS sales (
    sale_id INT PRIMARY KEY AUTO_INCREMENT,
    lead_id INT,
    customer_id INT,
    sale_amount DECIMAL(10, 2),
    sale_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (lead_id) REFERENCES leads(lead_id),
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);

-- 5. Create followups table
CREATE TABLE IF NOT EXISTS followups (
    followup_id INT PRIMARY KEY AUTO_INCREMENT,
    lead_id INT,
    followup_count INT CHECK (followup_count <= 5),
    notes TEXT,
    FOREIGN KEY (lead_id) REFERENCES leads(lead_id)
);

-- 6. Sample data
INSERT INTO leads (name, email, phone) VALUES
('Amit Roy', 'amit@example.com', '9991112233'),
('Neha Mehta', 'neha@example.com', '8882223344');

-- 7. Update lead status after sales conversion
UPDATE leads
SET status = 'Converted'
WHERE lead_id = 1;

-- 8. Delete old leads (older than 1 year)
DELETE FROM leads
WHERE created_at < (NOW() - INTERVAL 1 YEAR);

-- 9. Drop and reapply FOREIGN KEY on sales.lead_id
ALTER TABLE sales DROP FOREIGN KEY sales_ibfk_1; -- FK name may vary

ALTER TABLE sales
ADD CONSTRAINT fk_sales_lead
FOREIGN KEY (lead_id) REFERENCES leads(lead_id);

-- 10. Transaction: Convert lead to customer + insert sale
DELIMITER //

CREATE PROCEDURE ConvertLeadToCustomer(
    IN p_lead_id INT,
    IN p_sale_amount DECIMAL(10,2)
)
BEGIN
    DECLARE v_name VARCHAR(100);
    DECLARE v_email VARCHAR(100);
    DECLARE v_phone VARCHAR(15);
    DECLARE v_customer_id INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Conversion failed. Rolled back.';
    END;

    START TRANSACTION;

    -- Fetch lead details
    SELECT name, email, phone
    INTO v_name, v_email, v_phone
    FROM leads
    WHERE lead_id = p_lead_id;

    -- Insert into customers
    INSERT INTO customers (name, email, phone)
    VALUES (v_name, v_email, v_phone);

    SET v_customer_id = LAST_INSERT_ID();

    -- Insert sale record
    INSERT INTO sales (lead_id, customer_id, sale_amount)
    VALUES (p_lead_id, v_customer_id, p_sale_amount);

    -- Update lead status
    UPDATE leads SET status = 'Converted' WHERE lead_id = p_lead_id;

    COMMIT;
END;
//

DELIMITER ;

-- 11. Call the procedure
CALL ConvertLeadToCustomer(2, 25000.00);

-- 12. Add followups (within CHECK limit)
INSERT INTO followups (lead_id, followup_count, notes)
VALUES (1, 3, 'Called and left voicemail');
