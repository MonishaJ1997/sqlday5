-- 1. Create Database
CREATE DATABASE IF NOT EXISTS ShoppingDB;
USE ShoppingDB;

-- 2. Users Table
CREATE TABLE IF NOT EXISTS users (
    user_id INT PRIMARY KEY AUTO_INCREMENT,
    username VARCHAR(100) NOT NULL UNIQUE,
    email VARCHAR(100)
);

-- 3. Products Table
CREATE TABLE IF NOT EXISTS products (
    product_id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL,
    price DECIMAL(10, 2) NOT NULL,
    stock INT NOT NULL
);

-- 4. Cart Items Table
CREATE TABLE IF NOT EXISTS cart_items (
    cart_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT,
    product_id INT,
    quantity INT CHECK (quantity BETWEEN 1 AND 10),
    added_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(user_id, product_id), -- uniqueness constraint
    FOREIGN KEY (user_id) REFERENCES users(user_id),
    FOREIGN KEY (product_id) REFERENCES products(product_id)
);

-- 5. Orders Table
CREATE TABLE IF NOT EXISTS orders (
    order_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT,
    order_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    total_amount DECIMAL(10, 2),
    FOREIGN KEY (user_id) REFERENCES users(user_id)
);

-- 6. Sample Data
INSERT INTO users (username, email) VALUES ('john_doe', 'john@example.com');
INSERT INTO products (name, price, stock) 
VALUES ('Laptop', 65000.00, 10), ('Mouse', 500.00, 50);

-- 7. Insert Cart Item (FK check and quantity check enforced)
INSERT INTO cart_items (user_id, product_id, quantity)
VALUES (1, 1, 2); -- 2 Laptops

-- 8. Update Quantity and Total (manually calculated, or can be done at order time)
UPDATE cart_items
SET quantity = 3
WHERE user_id = 1 AND product_id = 1;

-- 9. Delete Abandoned Carts (older than 7 days)
DELETE FROM cart_items
WHERE added_at < (NOW() - INTERVAL 7 DAY);

-- 10. Drop & Recreate UNIQUE Constraint on (user_id, product_id)
ALTER TABLE cart_items DROP INDEX user_id; -- may need to check actual name
-- Or drop like this:
ALTER TABLE cart_items DROP INDEX `user_id_product_id`;
-- Then recreate it
ALTER TABLE cart_items ADD UNIQUE(user_id, product_id);

-- 11. Transaction: Place Order + Update Stock + Clear Cart
DELIMITER //

CREATE PROCEDURE PlaceOrder(IN p_user_id INT)
BEGIN
    DECLARE done INT DEFAULT FALSE;
    DECLARE v_product_id INT;
    DECLARE v_quantity INT;
    DECLARE v_price DECIMAL(10,2);
    DECLARE v_total DECIMAL(10,2) DEFAULT 0;
    DECLARE v_cursor CURSOR FOR
        SELECT product_id, quantity FROM cart_items WHERE user_id = p_user_id;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = TRUE;

    START TRANSACTION;

    -- Calculate total
    OPEN v_cursor;
    read_loop: LOOP
        FETCH v_cursor INTO v_product_id, v_quantity;
        IF done THEN
            LEAVE read_loop;
        END IF;

        -- Get price
        SELECT price INTO v_price FROM products WHERE product_id = v_product_id;

        -- Check stock
        IF (SELECT stock FROM products WHERE product_id = v_product_id) < v_quantity THEN
            ROLLBACK;
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Insufficient stock';
        END IF;

        SET v_total = v_total + (v_price * v_quantity);

        -- Update product stock
        UPDATE products SET stock = stock - v_quantity WHERE product_id = v_product_id;
    END LOOP;
    CLOSE v_cursor;

    -- Insert order
    INSERT INTO orders (user_id, total_amount)
    VALUES (p_user_id, v_total);

    -- Clear user's cart
    DELETE FROM cart_items WHERE user_id = p_user_id;

    COMMIT;
END;
//

DELIMITER ;

-- 12. Call Procedure to Place Order
CALL PlaceOrder(1);
