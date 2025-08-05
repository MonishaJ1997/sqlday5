-- 1. Create Database
CREATE DATABASE IF NOT EXISTS GroceryDB;
USE GroceryDB;

-- 2. Create Categories Table
CREATE TABLE IF NOT EXISTS categories (
    category_id INT PRIMARY KEY,
    category_name VARCHAR(100) NOT NULL
);

-- 3. Create Suppliers Table
CREATE TABLE IF NOT EXISTS suppliers (
    supplier_id INT PRIMARY KEY,
    supplier_name VARCHAR(100) NOT NULL,
    contact_email VARCHAR(100)
);

-- 4. Create Products Table
CREATE TABLE IF NOT EXISTS products (
    product_id INT PRIMARY KEY AUTO_INCREMENT,
    product_name VARCHAR(100) NOT NULL,
    product_code VARCHAR(50) UNIQUE,
    category_id INT,
    supplier_id INT,
    price DECIMAL(10, 2) NOT NULL,
    quantity INT CHECK (quantity >= 0),
    expiry_date DATE,
    FOREIGN KEY (category_id) REFERENCES categories(category_id),
    FOREIGN KEY (supplier_id) REFERENCES suppliers(supplier_id)
);

-- 5. Create Stock Logs Table
CREATE TABLE IF NOT EXISTS stock_logs (
    log_id INT PRIMARY KEY AUTO_INCREMENT,
    product_id INT,
    change_amount INT,
    change_reason VARCHAR(255),
    change_date DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (product_id) REFERENCES products(product_id)
);

-- 6. Sample Data
INSERT INTO categories (category_id, category_name)
VALUES (1, 'Fruits'), (2, 'Vegetables')
ON DUPLICATE KEY UPDATE category_name = VALUES(category_name);

INSERT INTO suppliers (supplier_id, supplier_name, contact_email)
VALUES (1, 'Fresh Farms', 'contact@freshfarms.com'),
       (2, 'Organic Depot', 'sales@organicdepot.com')
ON DUPLICATE KEY UPDATE supplier_name = VALUES(supplier_name);

INSERT INTO products (product_name, product_code, category_id, supplier_id, price, quantity, expiry_date)
VALUES ('Apple', 'APL123', 1, 1, 120.00, 100, '2025-12-31'),
       ('Carrot', 'CRT456', 2, 2, 60.00, 50, '2025-08-20');

-- 7. Update Price and Quantity with Validation
UPDATE products
SET price = 130.00, quantity = 90
WHERE product_id = 1 AND quantity >= 0;

-- 8. Delete Expired Products
DELETE FROM products
WHERE expiry_date < CURDATE();

-- 9. Drop and Recreate UNIQUE Constraint on Product Code
-- First, drop the existing UNIQUE index
ALTER TABLE products DROP INDEX product_code;

-- Recreate with updated name or rule
ALTER TABLE products ADD CONSTRAINT unique_product_code UNIQUE (product_code);

-- 10. Bulk Price Update with SAVEPOINT and ROLLBACK
START TRANSACTION;

SAVEPOINT before_price_update;

UPDATE products SET price = price + 5 WHERE category_id = 1;
-- Simulate error (Uncomment to test rollback)
-- UPDATE products SET price = 'invalid' WHERE product_id = 1;

-- If error occurs:
-- ROLLBACK TO before_price_update;

COMMIT;

-- 11. Ensure Atomicity When Updating Inventory & Stock Logs
DELIMITER //

CREATE PROCEDURE UpdateInventory (
    IN p_product_id INT,
    IN p_quantity_change INT,
    IN p_reason VARCHAR(100)
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Inventory update failed, rolled back.';
    END;

    START TRANSACTION;

    -- Update product quantity
    UPDATE products
    SET quantity = quantity + p_quantity_change
    WHERE product_id = p_product_id;

    -- Insert log
    INSERT INTO stock_logs (product_id, change_amount, change_reason)
    VALUES (p_product_id, p_quantity_change, p_reason);

    COMMIT;
END;
//

DELIMITER ;

-- 12. Call the Procedure (Example)
CALL UpdateInventory(1, -10, 'Customer Purchase');
