-- STEP 1: Create Database
CREATE DATABASE IF NOT EXISTS LibraryDB;
USE LibraryDB;

-- STEP 2: Create Books Table
CREATE TABLE IF NOT EXISTS books (
    book_id INT PRIMARY KEY,
    title VARCHAR(255) NOT NULL,
    author VARCHAR(100),
    isbn VARCHAR(20) UNIQUE,
    total_stock INT NOT NULL,
    available_stock INT NOT NULL
);

-- STEP 3: Create Members Table
CREATE TABLE IF NOT EXISTS members (
    member_id INT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(100) UNIQUE
);

-- STEP 4: Create Loans Table
CREATE TABLE IF NOT EXISTS loans (
    loan_id INT PRIMARY KEY,
    book_id INT,
    member_id INT,
    loan_date DATE,
    return_date DATE,
    FOREIGN KEY (book_id) REFERENCES books(book_id),
    FOREIGN KEY (member_id) REFERENCES members(member_id)
);

-- STEP 5: Insert Sample Data
INSERT INTO books (book_id, title, author, isbn, total_stock, available_stock)
VALUES 
    (1, 'Clean Code', 'Robert C. Martin', '9780132350884', 5, 5),
    (2, 'Deep Work', 'Cal Newport', '9781455586691', 3, 3)
ON DUPLICATE KEY UPDATE title = VALUES(title), author = VALUES(author),
    isbn = VALUES(isbn), total_stock = VALUES(total_stock), available_stock = VALUES(available_stock);

INSERT INTO members (member_id, name, email)
VALUES 
    (1, 'Neha Reddy', 'neha@example.com'),
    (2, 'Ajay Kumar', 'ajay@example.com')
ON DUPLICATE KEY UPDATE name = VALUES(name), email = VALUES(email);

-- STEP 6: Trigger to limit max 3 active loans per member
DROP TRIGGER IF EXISTS check_loan_limit;

DELIMITER //

CREATE TRIGGER check_loan_limit
BEFORE INSERT ON loans
FOR EACH ROW
BEGIN
    DECLARE active_loans INT;
    SELECT COUNT(*) INTO active_loans
    FROM loans
    WHERE member_id = NEW.member_id AND return_date IS NULL;

    IF active_loans >= 3 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Member cannot borrow more than 3 active books';
    END IF;
END;
//

DELIMITER ;

-- STEP 7: Stored Procedure to loan a book with stock check and rollback
DROP PROCEDURE IF EXISTS LoanBook;

DELIMITER //

CREATE PROCEDURE LoanBook (
    IN p_loan_id INT,
    IN p_book_id INT,
    IN p_member_id INT
)
BEGIN
    DECLARE stock INT;

    -- Get current stock
    SELECT available_stock INTO stock FROM books WHERE book_id = p_book_id;

    IF stock > 0 THEN
        START TRANSACTION;

        INSERT INTO loans (loan_id, book_id, member_id, loan_date, return_date)
        VALUES (p_loan_id, p_book_id, p_member_id, CURDATE(), NULL);

        UPDATE books
        SET available_stock = available_stock - 1
        WHERE book_id = p_book_id;

        COMMIT;
    ELSE
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Not enough stock to loan this book';
    END IF;
END;
//

DELIMITER ;

-- STEP 8: Call the Procedure to Loan a Book
-- Example: Loan book_id=1 to member_id=1 with new loan_id=1001
CALL LoanBook(1001, 1, 1);

-- STEP 9: To return the book:
-- 1. Mark loan as returned
UPDATE loans
SET return_date = CURDATE()
WHERE loan_id = 1001;

-- 2. Increase stock
UPDATE books
SET available_stock = available_stock + 1
WHERE book_id = 1;
