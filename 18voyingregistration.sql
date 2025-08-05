-- 1. Create database
CREATE DATABASE IF NOT EXISTS VotingDB;
USE VotingDB;

-- 2. Drop old tables if any (reverse dependency)
DROP TABLE IF EXISTS votes;
DROP TABLE IF EXISTS candidates;
DROP TABLE IF EXISTS elections;
DROP TABLE IF EXISTS voters;

-- 3. Create voters table
CREATE TABLE voters (
    voter_id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL,
    national_id VARCHAR(20) UNIQUE NOT NULL,
    age INT NOT NULL,
    CHECK (age >= 18)
);

-- 4. Create elections table
CREATE TABLE elections (
    election_id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL,
    is_test_mode BOOLEAN DEFAULT FALSE
);

-- 5. Create candidates table
CREATE TABLE candidates (
    candidate_id INT PRIMARY KEY AUTO_INCREMENT,
    election_id INT NOT NULL,
    name VARCHAR(100) NOT NULL,
    party VARCHAR(100),
    FOREIGN KEY (election_id) REFERENCES elections(election_id) ON DELETE CASCADE
);

-- 6. Create votes table
CREATE TABLE votes (
    vote_id INT PRIMARY KEY AUTO_INCREMENT,
    voter_id INT NOT NULL,
    election_id INT NOT NULL,
    candidate_id INT NOT NULL,
    vote_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (voter_id) REFERENCES voters(voter_id) ON DELETE CASCADE,
    FOREIGN KEY (election_id) REFERENCES elections(election_id) ON DELETE CASCADE,
    FOREIGN KEY (candidate_id) REFERENCES candidates(candidate_id)
);

-- 7. Sample voters
INSERT INTO voters (name, national_id, age) VALUES
('Alice', 'ABC1234567', 25),
('Bob', 'XYZ7654321', 30);

-- 8. Sample election and candidates
INSERT INTO elections (name, is_test_mode) VALUES
('Presidential Election 2025', FALSE),
('Mock Test Election', TRUE);

INSERT INTO candidates (election_id, name, party) VALUES
(1, 'John Smith', 'Unity Party'),
(1, 'Jane Doe', 'Progressive Party'),
(2, 'Mock Candidate 1', 'Mockers'),
(2, 'Mock Candidate 2', 'Fakers');

-- 9. Create procedure to cast a vote with test-mode check
DELIMITER //

CREATE PROCEDURE CastVote (
    IN p_voter_id INT,
    IN p_election_id INT,
    IN p_candidate_id INT
)
BEGIN
    DECLARE is_test BOOLEAN;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Vote failed. Rolled back.';
    END;

    START TRANSACTION;

    -- Check if election is test
    SELECT is_test_mode INTO is_test
    FROM elections WHERE election_id = p_election_id;

    -- In real elections, disallow re-voting
    IF NOT is_test THEN
        IF EXISTS (
            SELECT 1 FROM votes
            WHERE voter_id = p_voter_id AND election_id = p_election_id
        ) THEN
            ROLLBACK;
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'You have already voted in this election.';
        END IF;
    ELSE
        -- In test mode, delete old vote and allow new one
        DELETE FROM votes WHERE voter_id = p_voter_id AND election_id = p_election_id;
    END IF;

    -- Insert vote
    INSERT INTO votes (voter_id, election_id, candidate_id)
    VALUES (p_voter_id, p_election_id, p_candidate_id);

    COMMIT;
END;
//
DELIMITER ;

-- 10. Call procedure (examples)

-- Cast a real vote (should work only once)
CALL CastVote(1, 1, 1);

-- Cast a test vote (can redo)
CALL CastVote(1, 2, 3);
CALL CastVote(1, 2, 4);  -- Overrides previous mock vote
