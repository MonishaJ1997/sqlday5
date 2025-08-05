-- STEP 1: Create Database
CREATE DATABASE IF NOT EXISTS HotelDB;
USE HotelDB;

-- STEP 2: Create Guests Table
CREATE TABLE IF NOT EXISTS guests (
    guest_id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL,
    phone VARCHAR(15) NOT NULL UNIQUE,
    email VARCHAR(100)
);

-- STEP 3: Create Rooms Table
CREATE TABLE IF NOT EXISTS rooms (
    room_id INT PRIMARY KEY,
    room_type VARCHAR(50),
    capacity INT NOT NULL,
    status ENUM('Available', 'Occupied') DEFAULT 'Available'
);

-- STEP 4: Create Bookings Table
CREATE TABLE IF NOT EXISTS bookings (
    booking_id INT PRIMARY KEY AUTO_INCREMENT,
    guest_id INT,
    room_id INT,
    check_in DATE NOT NULL,
    check_out DATE NOT NULL,
    number_of_guests INT,
    FOREIGN KEY (guest_id) REFERENCES guests(guest_id),
    FOREIGN KEY (room_id) REFERENCES rooms(room_id),
    CONSTRAINT chk_guests_capacity CHECK (number_of_guests <= (SELECT capacity FROM rooms WHERE rooms.room_id = room_id)),
    CONSTRAINT chk_min_stay CHECK (DATEDIFF(check_out, check_in) >= 1)
);

-- STEP 5: Create Payments Table
CREATE TABLE IF NOT EXISTS payments (
    payment_id INT PRIMARY KEY AUTO_INCREMENT,
    booking_id INT,
    amount DECIMAL(10,2) NOT NULL,
    payment_date DATE,
    FOREIGN KEY (booking_id) REFERENCES bookings(booking_id) ON DELETE CASCADE
);

-- STEP 6: Sample Data
INSERT INTO guests (name, phone, email)
VALUES ('Rahul Mehta', '9876543210', 'rahul@example.com');

INSERT INTO rooms (room_id, room_type, capacity, status)
VALUES (101, 'Deluxe', 2, 'Available'),
       (102, 'Suite', 4, 'Available');

-- STEP 7: Modify CHECK Constraint (drop and recreate)
-- MySQL doesn't allow modifying CHECKs directly — drop & recreate
ALTER TABLE bookings DROP CHECK chk_min_stay;

-- New rule: minimum stay = 2 nights
ALTER TABLE bookings ADD CONSTRAINT chk_min_stay CHECK (DATEDIFF(check_out, check_in) >= 2);

-- STEP 8: Wrap Booking and Payment in a Transaction
DELIMITER //

CREATE PROCEDURE MakeBookingWithPayment (
    IN p_guest_id INT,
    IN p_room_id INT,
    IN p_check_in DATE,
    IN p_check_out DATE,
    IN p_number_of_guests INT,
    IN p_amount DECIMAL(10,2)
)
BEGIN
    DECLARE bookingId INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Transaction failed, rolled back.';
    END;

    START TRANSACTION;

    -- Insert booking
    INSERT INTO bookings (guest_id, room_id, check_in, check_out, number_of_guests)
    VALUES (p_guest_id, p_room_id, p_check_in, p_check_out, p_number_of_guests);

    SET bookingId = LAST_INSERT_ID();

    -- Insert payment
    INSERT INTO payments (booking_id, amount, payment_date)
    VALUES (bookingId, p_amount, CURDATE());

    -- Update room status to Occupied
    UPDATE rooms SET status = 'Occupied' WHERE room_id = p_room_id;

    COMMIT;
END;
//
DELIMITER ;

-- STEP 9: Call the Procedure to Test
CALL MakeBookingWithPayment(
    1,          -- guest_id
    101,        -- room_id
    CURDATE(),  -- check_in
    DATE_ADD(CURDATE(), INTERVAL 3 DAY), -- check_out
    2,          -- number_of_guests
    4500.00     -- amount
);

-- STEP 10: Delete Booking (and cascade delete payment)
-- DELETE FROM bookings WHERE booking_id = 1;
