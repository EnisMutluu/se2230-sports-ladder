-- SE 2230 - Sports Ladder Views, Function, Procedure, and Triggers

USE sports_ladder;

DROP TRIGGER IF EXISTS trg_enrollment_audit_after_update;
DROP TRIGGER IF EXISTS trg_challenge_rules_before_insert;
DROP PROCEDURE IF EXISTS sp_record_match_result;
DROP FUNCTION IF EXISTS fn_player_win_rate;
DROP VIEW IF EXISTS v_open_challenges;
DROP VIEW IF EXISTS v_ladder_standings;
DROP VIEW IF EXISTS v_public_members;
DROP TABLE IF EXISTS enrollment_audit_log;

-- Views

-- Public member view (hides password, email, phone, birth date)
CREATE VIEW v_public_members AS
SELECT member_id,
       full_name,
       joined_at,
       account_status
FROM club_member;

-- Standings view with wins and losses
CREATE VIEW v_ladder_standings AS
SELECT l.ladder_id,
       l.ladder_name,
       s.sport_name,
       le.current_rank,
       le.player_id,
       cm.full_name AS player_name,
       p.skill_rating,
       le.enrollment_status,
       (
           SELECT COUNT(*)
           FROM ladder_match m
           JOIN challenge c ON m.challenge_id = c.challenge_id
           WHERE c.ladder_id = l.ladder_id
             AND m.match_status = 'COMPLETED'
             AND m.winner_id = le.player_id
       ) AS wins,
       (
           SELECT COUNT(*)
           FROM ladder_match m
           JOIN challenge c ON m.challenge_id = c.challenge_id
           WHERE c.ladder_id = l.ladder_id
             AND m.match_status = 'COMPLETED'
             AND (c.challenger_id = le.player_id OR c.defender_id = le.player_id)
             AND m.winner_id <> le.player_id
       ) AS losses
FROM ladder_enrollment le
JOIN ladder l ON le.ladder_id = l.ladder_id
JOIN sport s ON l.sport_id = s.sport_id
JOIN player p ON le.player_id = p.member_id
JOIN club_member cm ON p.member_id = cm.member_id
WHERE le.current_rank IS NOT NULL;

-- Open challenges view
CREATE VIEW v_open_challenges AS
SELECT c.challenge_id,
       l.ladder_id,
       l.ladder_name,
       c.challenger_id,
       cm_c.full_name AS challenger_name,
       c.challenger_rank_at_issue,
       c.defender_id,
       cm_d.full_name AS defender_name,
       c.defender_rank_at_issue,
       (c.challenger_rank_at_issue - c.defender_rank_at_issue) AS rank_gap,
       c.status,
       c.issued_at,
       c.expires_at
FROM challenge c
JOIN ladder l ON c.ladder_id = l.ladder_id
JOIN club_member cm_c ON c.challenger_id = cm_c.member_id
JOIN club_member cm_d ON c.defender_id = cm_d.member_id
WHERE c.status IN ('PENDING', 'ACCEPTED');

-- Log table for enrollment changes
CREATE TABLE enrollment_audit_log (
    audit_id INT PRIMARY KEY AUTO_INCREMENT,
    ladder_id INT NOT NULL,
    player_id INT NOT NULL,
    old_rank INT NULL,
    new_rank INT NULL,
    old_status ENUM('ACTIVE', 'INJURED', 'WITHDRAWN') NOT NULL,
    new_status ENUM('ACTIVE', 'INJURED', 'WITHDRAWN') NOT NULL,
    changed_by VARCHAR(100) NOT NULL,
    changed_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
);

DELIMITER //

-- Win rate percentage for a player
CREATE FUNCTION fn_player_win_rate(p_player_id INT)
RETURNS DECIMAL(5, 2)
READS SQL DATA
BEGIN
    DECLARE v_total INT DEFAULT 0;
    DECLARE v_wins INT DEFAULT 0;

    SELECT COUNT(*),
           COALESCE(SUM(CASE WHEN m.winner_id = p_player_id THEN 1 ELSE 0 END), 0)
    INTO v_total, v_wins
    FROM ladder_match m
    JOIN challenge c ON m.challenge_id = c.challenge_id
    WHERE m.match_status = 'COMPLETED'
      AND (c.challenger_id = p_player_id OR c.defender_id = p_player_id);

    IF v_total = 0 THEN
        RETURN 0.00;
    END IF;

    RETURN ROUND((v_wins * 100.0) / v_total, 2);
END //

-- Record a match result and update ranks in one transaction
CREATE PROCEDURE sp_record_match_result(
    IN p_match_id INT,
    IN p_winner_id INT,
    IN p_played_at DATETIME
)
BEGIN
    DECLARE v_challenge_id INT;
    DECLARE v_ladder_id INT;
    DECLARE v_challenger_id INT;
    DECLARE v_defender_id INT;
    DECLARE v_match_status VARCHAR(20);
    DECLARE v_ch_rank INT;
    DECLARE v_def_rank INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT m.challenge_id, m.match_status, c.ladder_id, c.challenger_id, c.defender_id
    INTO v_challenge_id, v_match_status, v_ladder_id, v_challenger_id, v_defender_id
    FROM ladder_match m
    JOIN challenge c ON m.challenge_id = c.challenge_id
    WHERE m.match_id = p_match_id
    FOR UPDATE;

    IF v_challenge_id IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Match not found.';
    END IF;

    IF v_match_status <> 'SCHEDULED' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only SCHEDULED matches can be recorded.';
    END IF;

    IF p_winner_id <> v_challenger_id AND p_winner_id <> v_defender_id THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Winner must be either the challenger or the defender.';
    END IF;

    UPDATE ladder_match
    SET winner_id = p_winner_id,
        played_at = p_played_at,
        match_status = 'COMPLETED'
    WHERE match_id = p_match_id;

    UPDATE challenge
    SET status = 'COMPLETED'
    WHERE challenge_id = v_challenge_id;

    IF p_winner_id = v_challenger_id THEN
        SELECT current_rank INTO v_ch_rank
        FROM ladder_enrollment
        WHERE ladder_id = v_ladder_id AND player_id = v_challenger_id
        FOR UPDATE;

        SELECT current_rank INTO v_def_rank
        FROM ladder_enrollment
        WHERE ladder_id = v_ladder_id AND player_id = v_defender_id
        FOR UPDATE;

        IF v_ch_rank IS NOT NULL AND v_def_rank IS NOT NULL AND v_ch_rank > v_def_rank THEN
            INSERT INTO rank_history (player_id, ladder_id, match_id, old_rank, new_rank, changed_at, change_reason)
            SELECT player_id, ladder_id, p_match_id, current_rank, current_rank + 1, p_played_at, 'RANK_BUMP'
            FROM ladder_enrollment
            WHERE ladder_id = v_ladder_id
              AND current_rank >= v_def_rank
              AND current_rank < v_ch_rank;

            -- Temporary rank to avoid duplicate key error while shifting
            UPDATE ladder_enrollment
            SET current_rank = 999999
            WHERE ladder_id = v_ladder_id AND player_id = v_challenger_id;

            UPDATE ladder_enrollment
            SET current_rank = current_rank + 1
            WHERE ladder_id = v_ladder_id
              AND current_rank >= v_def_rank
              AND current_rank < v_ch_rank
            ORDER BY current_rank DESC;

            UPDATE ladder_enrollment
            SET current_rank = v_def_rank
            WHERE ladder_id = v_ladder_id AND player_id = v_challenger_id;

            INSERT INTO enrollment_audit_log (
                ladder_id, player_id, old_rank, new_rank, old_status, new_status, changed_by
            )
            VALUES (
                v_ladder_id, v_challenger_id, v_ch_rank, v_def_rank, 'ACTIVE', 'ACTIVE', CURRENT_USER()
            );

            INSERT INTO rank_history (player_id, ladder_id, match_id, old_rank, new_rank, changed_at, change_reason)
            VALUES (v_challenger_id, v_ladder_id, p_match_id, v_ch_rank, v_def_rank, p_played_at, 'MATCH_UPSET');
        END IF;
    END IF;

    COMMIT;
END //

-- Audit trigger for rank or status changes
CREATE TRIGGER trg_enrollment_audit_after_update
AFTER UPDATE ON ladder_enrollment
FOR EACH ROW
BEGIN
    IF (NEW.current_rank IS NULL OR NEW.current_rank <> 999999)
       AND (OLD.current_rank IS NULL OR OLD.current_rank <> 999999) THEN
        IF NOT (OLD.current_rank <=> NEW.current_rank)
           OR OLD.enrollment_status <> NEW.enrollment_status THEN
            INSERT INTO enrollment_audit_log (
                ladder_id, player_id, old_rank, new_rank, old_status, new_status, changed_by
            )
            VALUES (
                NEW.ladder_id, NEW.player_id, OLD.current_rank, NEW.current_rank,
                OLD.enrollment_status, NEW.enrollment_status, CURRENT_USER()
            );
        END IF;
    END IF;
END //

-- Check ladder status, active players, and max gap before inserting a challenge
CREATE TRIGGER trg_challenge_rules_before_insert
BEFORE INSERT ON challenge
FOR EACH ROW
BEGIN
    DECLARE v_ladder_status VARCHAR(20);
    DECLARE v_max_gap SMALLINT;
    DECLARE v_ch_status VARCHAR(20);
    DECLARE v_def_status VARCHAR(20);

    SELECT status, max_challenge_gap
    INTO v_ladder_status, v_max_gap
    FROM ladder
    WHERE ladder_id = NEW.ladder_id;

    IF v_ladder_status <> 'ACTIVE' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Challenges can only be issued in ACTIVE ladders.';
    END IF;

    SELECT enrollment_status INTO v_ch_status
    FROM ladder_enrollment
    WHERE ladder_id = NEW.ladder_id AND player_id = NEW.challenger_id;

    SELECT enrollment_status INTO v_def_status
    FROM ladder_enrollment
    WHERE ladder_id = NEW.ladder_id AND player_id = NEW.defender_id;

    IF v_ch_status IS NULL OR v_ch_status <> 'ACTIVE' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Challenger must be actively enrolled in this ladder.';
    END IF;

    IF v_def_status IS NULL OR v_def_status <> 'ACTIVE' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Defender must be actively enrolled in this ladder.';
    END IF;

    IF (NEW.challenger_rank_at_issue - NEW.defender_rank_at_issue) > v_max_gap THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Challenge exceeds the ladder max_challenge_gap limit.';
    END IF;
END //

DELIMITER ;
