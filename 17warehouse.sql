-- 1. Create database
CREATE DATABASE IF NOT EXISTS WarehouseDB;
USE WarehouseDB;

-- 2. Drop existing tables (reverse dependency)
DROP TABLE IF EXISTS deliveries;
DROP TABLE IF EXISTS batches;
DROP TABLE IF EXISTS products;
DROP TABLE IF EXISTS suppliers;

-- 3. Suppliers table
CREATE TABLE suppliers (
    supplier_id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL,
    contact VARCHAR(50)
);

-- 4. Products table
CREATE TABLE products (
    product_id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL,
    stock INT DEFAULT 0 CHECK (stock >= 0)
);

-- 5. Batches table
CREATE TABLE batches (
    batch_id INT PRIMARY KEY AUTO_INCREMENT,
    product_id INT NOT NULL,
    manufactured_date DATE NOT NULL,
    expiry_date DATE NOT NULL,
    quantity INT NOT NULL,
    FOREIGN KEY (product_id) REFERENCES products(product_id),
    CHECK (expiry_date > manufactured_date)
);

-- 6. Deliveries table without DEFAULT CURDATE
CREATE TABLE deliveries (
    delivery_id INT PRIMARY KEY AUTO_INCREMENT,
    supplier_id INT NOT NULL,
    product_id INT NOT NULL,
    quantity INT NOT NULL,
    delivery_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (supplier_id) REFERENCES suppliers(supplier_id),
    FOREIGN KEY (product_id) REFERENCES products(product_id)
);

-- 7. Sample data
INSERT INTO suppliers (name, contact) VALUES
('FreshFarm Co.', '9991234567'),
('AgroMart Ltd.', '8887654321');

INSERT INTO products (name, stock) VALUES
('Rice', 0),
('Wheat', 0);

-- 8. Procedure to register delivery and update stock
DELIMITER //

CREATE PROCEDURE RegisterDelivery(
    IN p_supplier_id INT,
    IN p_product_id INT,
    IN p_quantity INT
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Delivery registration failed.';
    END;

    START TRANSACTION;

    INSERT INTO deliveries (supplier_id, product_id, quantity)
    VALUES (p_supplier_id, p_product_id, p_quantity);

    UPDATE products
    SET stock = stock + p_quantity
    WHERE product_id = p_product_id;

    COMMIT;
END;
//
DELIMITER ;

-- 9. Call procedure
CALL RegisterDelivery(1, 1, 100);

-- 10. Insert a batch (manually pass dates)
INSERT INTO batches (product_id, manufactured_date, expiry_date, quantity)
VALUES (1, '2024-08-01', '2025-08-01', 50);

-- 11. Delete expired batches
DELETE FROM batches
WHERE expiry_date < CURDATE();

-- 12. Drop and recreate foreign key on deliveries
ALTER TABLE deliveries DROP FOREIGN KEY deliveries_ibfk_1;

ALTER TABLE deliveries
ADD CONSTRAINT fk_supplier FOREIGN KEY (supplier_id)
REFERENCES suppliers(supplier_id);
