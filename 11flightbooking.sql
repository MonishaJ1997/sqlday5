-- 1. Create the Database
CREATE DATABASE IF NOT EXISTS FlightBookingDB;
USE FlightBookingDB;

-- 2. Create Flights Table
CREATE TABLE IF NOT EXISTS flights (
    flight_id INT PRIMARY KEY AUTO_INCREMENT,
    flight_number VARCHAR(20) NOT NULL,
    flight_date DATE NOT NULL,
    total_seats INT NOT NULL,
    available_seats INT NOT NULL,
    status ENUM('Scheduled', 'Departed', 'Cancelled') DEFAULT 'Scheduled',
    CHECK (flight_date >= CURRENT_DATE)
);

-- 3. Create Passengers Table
CREATE TABLE IF NOT EXISTS passengers (
    passenger_id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL,
    passport_number VARCHAR(50) UNIQUE
);

-- 4. Create Tickets Table
CREATE TABLE IF NOT EXISTS tickets (
    ticket_id INT PRIMARY KEY AUTO_INCREMENT,
    passenger_id INT,
    flight_id INT,
    seat_no VARCHAR(10) NOT NULL,
    booking_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    is_paid BOOLEAN DEFAULT FALSE,
    FOREIGN KEY (passenger_id) REFERENCES passengers(passenger_id),
    FOREIGN KEY (flight_id) REFERENCES flights(flight_id)
);

-- 5. Create Payments Table
CREATE TABLE IF NOT EXISTS payments (
    payment_id INT PRIMARY KEY AUTO_INCREMENT,
    ticket_id INT,
    amount DECIMAL(10,2),
    payment_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (ticket_id) REFERENCES tickets(ticket_id)
);

-- 6. Sample Data
INSERT INTO passengers (name, passport_number)
VALUES ('Siddharth Iyer', 'A12345678'), ('Megha Rao', 'B98765432');

INSERT INTO flights (flight_number, flight_date, total_seats, available_seats)
VALUES ('AI202', CURDATE() + INTERVAL 2 DAY, 150, 150);

-- 7. Drop and Recreate NOT NULL on seat_no
-- MySQL doesn't allow DROP CONSTRAINT for NOT NULL directly
-- So we alter column to NULL then back to NOT NULL

ALTER TABLE tickets MODIFY seat_no VARCHAR(10) NULL;
ALTER TABLE tickets MODIFY seat_no VARCHAR(10) NOT NULL;

-- 8. Transaction: Insert Ticket + Payment with ROLLBACK on Failure
DELIMITER //

CREATE PROCEDURE BookTicketWithPayment (
    IN p_passenger_id INT,
    IN p_flight_id INT,
    IN p_seat_no VARCHAR(10),
    IN p_amount DECIMAL(10,2)
)
BEGIN
    DECLARE v_ticket_id INT;
    DECLARE v_available_seats INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Booking failed, rolled back.';
    END;

    START TRANSACTION;

    -- Check seat availability
    SELECT available_seats INTO v_available_seats FROM flights WHERE flight_id = p_flight_id FOR UPDATE;

    IF v_available_seats <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No seats available.';
    END IF;

    -- Insert ticket
    INSERT INTO tickets (passenger_id, flight_id, seat_no, is_paid)
    VALUES (p_passenger_id, p_flight_id, p_seat_no, TRUE);

    SET v_ticket_id = LAST_INSERT_ID();

    -- Insert payment
    INSERT INTO payments (ticket_id, amount)
    VALUES (v_ticket_id, p_amount);

    -- Decrement available seat
    UPDATE flights SET available_seats = available_seats - 1 WHERE flight_id = p_flight_id;

    COMMIT;
END;
//

DELIMITER ;

-- 9. Call Procedure to Book Ticket with Payment
CALL BookTicketWithPayment(1, 1, '12A', 5400.00);

-- 10. Update Flight Status (e.g., Departed)
UPDATE flights
SET status = 'Departed'
WHERE flight_id = 1;

-- 11. Delete Unpaid Tickets Older Than 1 Day
DELETE FROM tickets
WHERE is_paid = FALSE AND booking_date < (NOW() - INTERVAL 1 DAY);
