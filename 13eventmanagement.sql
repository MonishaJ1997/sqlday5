-- 1. Create Database
CREATE DATABASE IF NOT EXISTS EventDB;
USE EventDB;
-- Step 1: Drop all first (if re-running)
DROP TABLE IF EXISTS tickets;
DROP TABLE IF EXISTS attendees;
DROP TABLE IF EXISTS events;

-- Step 2: Create events without CHECK
CREATE TABLE events (
    event_id INT PRIMARY KEY AUTO_INCREMENT,
    title VARCHAR(100) UNIQUE,
    event_date DATE NOT NULL,
    age_restricted BOOLEAN DEFAULT FALSE
);

-- Step 3: Create attendees
CREATE TABLE attendees (
    attendee_id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL,
    age INT NOT NULL
);

-- Step 4: Now create tickets (after both events & attendees exist)
CREATE TABLE tickets (
    ticket_id INT PRIMARY KEY AUTO_INCREMENT,
    event_id INT,
    attendee_id INT,
    ticket_type ENUM('Regular', 'VIP') DEFAULT 'Regular',
    FOREIGN KEY (event_id) REFERENCES events(event_id) ON DELETE CASCADE,
    FOREIGN KEY (attendee_id) REFERENCES attendees(attendee_id)
);


-- 5. Sample Data
INSERT INTO events (title, event_date, age_restricted) 
VALUES ('Tech Expo 2025', CURDATE() + INTERVAL 10 DAY, FALSE),
       ('Wine Festival', CURDATE() + INTERVAL 15 DAY, TRUE);

INSERT INTO attendees (name, age)
VALUES ('Ravi Kumar', 28), ('Sneha Sharma', 17); -- One minor for testing

-- 6. Insert Attendee Registration (only if age is valid)
-- Age check manually enforced for age-restricted events
INSERT INTO tickets (event_id, attendee_id, ticket_type)
SELECT 2, 1, 'VIP'
FROM DUAL
WHERE (SELECT age FROM attendees WHERE attendee_id = 1) >= 18;

-- Sneha is 17 and should be blocked from Wine Festival
-- This insert won't run because WHERE fails
INSERT INTO tickets (event_id, attendee_id, ticket_type)
SELECT 2, 2, 'Regular'
FROM DUAL
WHERE (SELECT age FROM attendees WHERE attendee_id = 2) >= 18;

-- 7. Update Ticket Type or Event Date
UPDATE tickets
SET ticket_type = 'VIP'
WHERE ticket_id = 1;

UPDATE events
SET event_date = event_date + INTERVAL 2 DAY
WHERE event_id = 1;

-- 8. Delete Expired Events and Dependent Tickets
SET SQL_SAFE_UPDATES = 0;

DELETE FROM events
WHERE event_date < CURDATE();

SET SQL_SAFE_UPDATES = 1;

-- 9. Modify UNIQUE Constraint on Event Title

-- Drop unique constraint (index)
ALTER TABLE events DROP INDEX title;

-- Reapply it (you can also apply to title + date combo if needed)
ALTER TABLE events ADD UNIQUE(title);

-- 10. Transaction: Bulk Register Multiple Attendees with Rollback on Duplicate
DELIMITER //

CREATE PROCEDURE RegisterBulkAttendees(
    IN p_event_id INT,
    IN p_attendee1_id INT,
    IN p_attendee2_id INT
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Duplicate or invalid registration. Rolled back.';
    END;

    START TRANSACTION;

    -- Ensure both are eligible (if event is age-restricted)
    IF (
        SELECT age_restricted FROM events WHERE event_id = p_event_id
    ) = TRUE THEN
        IF (
            SELECT age FROM attendees WHERE attendee_id = p_attendee1_id
        ) < 18 OR (
            SELECT age FROM attendees WHERE attendee_id = p_attendee2_id
        ) < 18 THEN
            ROLLBACK;
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'One or more attendees below age requirement.';
        END IF;
    END IF;

    -- Insert both tickets
    INSERT INTO tickets (event_id, attendee_id, ticket_type)
    VALUES (p_event_id, p_attendee1_id, 'Regular');

    INSERT INTO tickets (event_id, attendee_id, ticket_type)
    VALUES (p_event_id, p_attendee2_id, 'Regular');

    COMMIT;
END;
//

DELIMITER ;

-- 11. Call procedure (Valid)
CALL RegisterBulkAttendees(1, 1, 1);

-- 12. Call procedure (Invalid: includes Sneha who is <18 for age-restricted event)
CALL RegisterBulkAttendees(2, 1, 2); -- This will ROLLBACK due to age
