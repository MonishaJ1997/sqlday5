-- 1. Create the Database
CREATE DATABASE IF NOT EXISTS VehicleRentalDB;
USE VehicleRentalDB;

-- 2. Create Vehicles Table
CREATE TABLE IF NOT EXISTS vehicles (
    vehicle_id INT PRIMARY KEY AUTO_INCREMENT,
    model VARCHAR(100) NOT NULL,
    mileage INT NOT NULL,
    fuel_level DECIMAL(5,2),
    is_available BOOLEAN DEFAULT TRUE
);

-- 3. Create Customers Table
CREATE TABLE IF NOT EXISTS customers (
    customer_id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL,
    license_number VARCHAR(50) UNIQUE
);

-- 4. Create Rentals Table
CREATE TABLE IF NOT EXISTS rentals (
    rental_id INT PRIMARY KEY AUTO_INCREMENT,
    vehicle_id INT,
    customer_id INT,
    rental_date DATE NOT NULL,
    return_date DATE,
    status ENUM('Ongoing', 'Completed') DEFAULT 'Ongoing',
    CHECK (return_date IS NULL OR return_date > rental_date),
    FOREIGN KEY (vehicle_id) REFERENCES vehicles(vehicle_id),
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);

-- 5. Create Invoices Table
CREATE TABLE IF NOT EXISTS invoices (
    invoice_id INT PRIMARY KEY AUTO_INCREMENT,
    rental_id INT,
    total_amount DECIMAL(10,2),
    generated_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (rental_id) REFERENCES rentals(rental_id)
);

-- 6. Sample Data
INSERT INTO vehicles (model, mileage, fuel_level)
VALUES ('Hyundai i20', 30000, 50.0),
       ('Toyota Innova', 75000, 80.0);

INSERT INTO customers (name, license_number)
VALUES ('Arjun Singh', 'MH12DLX2345'),
       ('Neha Kapoor', 'KA05MK4567');

-- 7. Procedure: Start Rental + Create Invoice with SAVEPOINT
DELIMITER //

CREATE PROCEDURE StartRentalWithInvoice (
    IN p_vehicle_id INT,
    IN p_customer_id INT,
    IN p_rental_date DATE,
    IN p_return_date DATE,
    IN p_total_amount DECIMAL(10,2)
)
BEGIN
    DECLARE v_rental_id INT;
    
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Transaction failed. Rolled back.';
    END;

    START TRANSACTION;

    -- Check if vehicle is available
    IF (SELECT is_available FROM vehicles WHERE vehicle_id = p_vehicle_id) = FALSE THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Vehicle not available';
    END IF;

    -- Insert into rentals
    INSERT INTO rentals (vehicle_id, customer_id, rental_date, return_date)
    VALUES (p_vehicle_id, p_customer_id, p_rental_date, p_return_date);

    SET v_rental_id = LAST_INSERT_ID();

    -- Set SAVEPOINT before pricing
    SAVEPOINT before_pricing;

    -- If total_amount invalid (simulate error):
    IF p_total_amount < 0 THEN
        ROLLBACK TO before_pricing;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid pricing';
    END IF;

    -- Insert into invoices
    INSERT INTO invoices (rental_id, total_amount)
    VALUES (v_rental_id, p_total_amount);

    -- Mark vehicle as not available
    UPDATE vehicles SET is_available = FALSE WHERE vehicle_id = p_vehicle_id;

    COMMIT;
END;
//

DELIMITER ;

-- 8. Call Procedure (Valid Rental)
CALL StartRentalWithInvoice(1, 1, CURDATE(), DATE_ADD(CURDATE(), INTERVAL 2 DAY), 3500.00);

-- 9. Update Vehicle After Return (mileage, fuel, mark available)
UPDATE vehicles
SET mileage = mileage + 250,
    fuel_level = 40.0,
    is_available = TRUE
WHERE vehicle_id = 1;

UPDATE rentals
SET status = 'Completed', return_date = CURDATE() + INTERVAL 1 DAY
WHERE rental_id = 1;

-- 10. Delete Completed Rentals Older than 3 Months
SET SQL_SAFE_UPDATES = 0;

DELETE FROM rentals
WHERE status = 'Completed' AND return_date < (CURDATE() - INTERVAL 3 MONTH);

SET SQL_SAFE_UPDATES = 1;

