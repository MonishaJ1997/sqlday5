-- 1. Create Database
CREATE DATABASE IF NOT EXISTS RestaurantDB;
USE RestaurantDB;

-- 2. Customers Table
CREATE TABLE IF NOT EXISTS customers (
    customer_id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL,
    phone VARCHAR(15)
);

-- 3. Menu Items Table
CREATE TABLE IF NOT EXISTS menu_items (
    item_id INT PRIMARY KEY AUTO_INCREMENT,
    item_name VARCHAR(100) NOT NULL,
    price DECIMAL(10, 2) NOT NULL,
    is_available BOOLEAN DEFAULT TRUE
);

-- 4. Orders Table
CREATE TABLE IF NOT EXISTS orders (
    order_id INT PRIMARY KEY AUTO_INCREMENT,
    customer_id INT,
    item_id INT,
    quantity INT CHECK (quantity <= 10),
    order_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    table_number INT,
    paid BOOLEAN DEFAULT FALSE,
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id),
    FOREIGN KEY (item_id) REFERENCES menu_items(item_id)
);

-- 5. Bills Table
CREATE TABLE IF NOT EXISTS bills (
    bill_id INT PRIMARY KEY AUTO_INCREMENT,
    order_id INT,
    total_amount DECIMAL(10, 2),
    bill_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (order_id) REFERENCES orders(order_id)
);

-- 6. Sample Data
INSERT INTO customers (name, phone)
VALUES ('Rajiv Nair', '9876543210'), ('Anita Verma', '8765432109');

INSERT INTO menu_items (item_name, price)
VALUES ('Veg Pizza', 299.00), ('Pasta', 199.00);

-- 7. Update Item Availability After Order (manually shown here)
-- (In real app, you'd reduce stock or set availability to false)

UPDATE menu_items
SET is_available = FALSE
WHERE item_id = 2;

-- 8. Delete Unpaid Orders Older than 30 Minutes
DELETE FROM orders
WHERE paid = FALSE AND order_time < (NOW() - INTERVAL 30 MINUTE);

-- 9. Drop & Reapply NOT NULL Constraint on Table Number

-- MySQL doesn't support direct DROP CONSTRAINT for NOT NULL.
-- Instead, alter column to allow NULL, then back to NOT NULL:

-- Step 1: Drop NOT NULL (make nullable)
ALTER TABLE orders MODIFY table_number INT NULL;

-- Step 2: Reapply NOT NULL
ALTER TABLE orders MODIFY table_number INT NOT NULL;

-- 10. Transaction: Create Order + Bill Together
DELIMITER //

CREATE PROCEDURE PlaceOrderWithBill (
    IN p_customer_id INT,
    IN p_item_id INT,
    IN p_quantity INT,
    IN p_table_number INT
)
BEGIN
    DECLARE v_price DECIMAL(10,2);
    DECLARE v_total DECIMAL(10,2);
    DECLARE v_order_id INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Transaction failed, rolled back.';
    END;

    START TRANSACTION;

    -- Get item price
    SELECT price INTO v_price FROM menu_items WHERE item_id = p_item_id;

    SET v_total = v_price * p_quantity;

    -- Insert into orders
    INSERT INTO orders (customer_id, item_id, quantity, table_number, paid)
    VALUES (p_customer_id, p_item_id, p_quantity, p_table_number, TRUE);

    SET v_order_id = LAST_INSERT_ID();

    -- Insert into bills
    INSERT INTO bills (order_id, total_amount)
    VALUES (v_order_id, v_total);

    COMMIT;
END;
//

DELIMITER ;

-- 11. Call Procedure
CALL PlaceOrderWithBill(1, 1, 2, 12); -- 2 pizzas for customer 1 at table 12
