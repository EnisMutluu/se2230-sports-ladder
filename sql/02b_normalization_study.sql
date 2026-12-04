USE sports_ladder;


DROP VIEW IF EXISTS flat_match_sheet_v;
DROP TABLE IF EXISTS norm_match_set;
DROP TABLE IF EXISTS norm_match;
DROP TABLE IF EXISTS norm_player;
DROP TABLE IF EXISTS norm_venue;
DROP TABLE IF EXISTS norm_ladder;
DROP TABLE IF EXISTS norm_sport;
DROP TABLE IF EXISTS flat_match_sheet;

CREATE TABLE flat_match_sheet (
    match_id INT,
    set_number SMALLINT,
    ladder_id INT NOT NULL,
    ladder_name VARCHAR(100) NOT NULL,
    sport_id INT NOT NULL,
    sport_name VARCHAR(60) NOT NULL,
    max_sets SMALLINT NOT NULL,
    venue_id INT NOT NULL,
    venue_name VARCHAR(80) NOT NULL,
    challenger_id INT NOT NULL,
    challenger_name VARCHAR(100) NOT NULL,
    challenger_score SMALLINT NOT NULL,
    defender_score SMALLINT NOT NULL,
    PRIMARY KEY (match_id, set_number)
);

INSERT INTO flat_match_sheet VALUES
(1, 1, 1, 'Fall 2026 Open Tennis Singles', 1, 'Tennis', 3, 1, 'Center Court Complex', 4, 'Elif Arslan', 6, 4),
(1, 2, 1, 'Fall 2026 Open Tennis Singles', 1, 'Tennis', 3, 1, 'Center Court Complex', 4, 'Elif Arslan', 3, 6),
(1, 3, 1, 'Fall 2026 Open Tennis Singles', 1, 'Tennis', 3, 1, 'Center Court Complex', 4, 'Elif Arslan', 7, 6),
(2, 1, 1, 'Fall 2026 Open Tennis Singles', 1, 'Tennis', 3, 1, 'Center Court Complex', 3, 'Mert Demir', 4, 6),
(2, 2, 1, 'Fall 2026 Open Tennis Singles', 1, 'Tennis', 3, 1, 'Center Court Complex', 3, 'Mert Demir', 5, 7),
(3, 1, 1, 'Fall 2026 Open Tennis Singles', 1, 'Tennis', 3, 2, 'Clay Pavilion', 6, 'Zeynep Aydin', 6, 3),
(3, 2, 1, 'Fall 2026 Open Tennis Singles', 1, 'Tennis', 3, 2, 'Clay Pavilion', 6, 'Zeynep Aydin', 6, 4),
(4, 1, 1, 'Fall 2026 Open Tennis Singles', 1, 'Tennis', 3, 2, 'Clay Pavilion', 8, 'Derya Celik', 6, 7),
(4, 2, 1, 'Fall 2026 Open Tennis Singles', 1, 'Tennis', 3, 2, 'Clay Pavilion', 8, 'Derya Celik', 3, 6),
(5, 1, 1, 'Fall 2026 Open Tennis Singles', 1, 'Tennis', 3, 6, 'Lakeside Tennis Courts', 10, 'Irem Yildiz', 7, 5),
(5, 2, 1, 'Fall 2026 Open Tennis Singles', 1, 'Tennis', 3, 6, 'Lakeside Tennis Courts', 10, 'Irem Yildiz', 4, 6),
(5, 3, 1, 'Fall 2026 Open Tennis Singles', 1, 'Tennis', 3, 6, 'Lakeside Tennis Courts', 10, 'Irem Yildiz', 6, 2),
(17, 1, 3, 'Fall 2026 Squash Open', 2, 'Squash', 5, 3, 'North Squash Hall', 2, 'Selin Kaya', 11, 8),
(17, 2, 3, 'Fall 2026 Squash Open', 2, 'Squash', 5, 3, 'North Squash Hall', 2, 'Selin Kaya', 9, 11),
(17, 3, 3, 'Fall 2026 Squash Open', 2, 'Squash', 5, 3, 'North Squash Hall', 2, 'Selin Kaya', 11, 7),
(17, 4, 3, 'Fall 2026 Squash Open', 2, 'Squash', 5, 3, 'North Squash Hall', 2, 'Selin Kaya', 11, 6),
(18, 1, 3, 'Fall 2026 Squash Open', 2, 'Squash', 5, 3, 'North Squash Hall', 22, 'Nilufer Tekin', 7, 11),
(18, 2, 3, 'Fall 2026 Squash Open', 2, 'Squash', 5, 3, 'North Squash Hall', 22, 'Nilufer Tekin', 8, 11),
(18, 3, 3, 'Fall 2026 Squash Open', 2, 'Squash', 5, 3, 'North Squash Hall', 22, 'Nilufer Tekin', 6, 11),
(20, 1, 4, 'Fall 2026 Badminton Singles', 3, 'Badminton', 3, 4, 'East Badminton Arena', 7, 'Burak Sahin', 21, 18),
(20, 2, 4, 'Fall 2026 Badminton Singles', 3, 'Badminton', 3, 4, 'East Badminton Arena', 7, 'Burak Sahin', 21, 16),
(22, 1, 4, 'Fall 2026 Badminton Singles', 3, 'Badminton', 3, 4, 'East Badminton Arena', 11, 'Arda Aksoy', 21, 19),
(22, 2, 4, 'Fall 2026 Badminton Singles', 3, 'Badminton', 3, 4, 'East Badminton Arena', 11, 'Arda Aksoy', 18, 21),
(22, 3, 4, 'Fall 2026 Badminton Singles', 3, 'Badminton', 3, 4, 'East Badminton Arena', 11, 'Arda Aksoy', 21, 15);


SELECT ladder_id
FROM flat_match_sheet
GROUP BY ladder_id
HAVING COUNT(DISTINCT ladder_name, sport_id) > 1;

SELECT sport_id
FROM flat_match_sheet
GROUP BY sport_id
HAVING COUNT(DISTINCT sport_name, max_sets) > 1;

SELECT COUNT(*) AS total_rows,
       COUNT(DISTINCT match_id, set_number) AS distinct_keys
FROM flat_match_sheet;


CREATE TABLE norm_sport (
    sport_id INT PRIMARY KEY,
    sport_name VARCHAR(60) NOT NULL UNIQUE,
    max_sets SMALLINT NOT NULL
);

CREATE TABLE norm_ladder (
    ladder_id INT PRIMARY KEY,
    ladder_name VARCHAR(100) NOT NULL,
    sport_id INT NOT NULL,
    FOREIGN KEY (sport_id) REFERENCES norm_sport(sport_id)
);

CREATE TABLE norm_venue (
    venue_id INT PRIMARY KEY,
    venue_name VARCHAR(80) NOT NULL UNIQUE
);

CREATE TABLE norm_player (
    challenger_id INT PRIMARY KEY,
    challenger_name VARCHAR(100) NOT NULL
);

CREATE TABLE norm_match (
    match_id INT PRIMARY KEY,
    ladder_id INT NOT NULL,
    venue_id INT NOT NULL,
    challenger_id INT NOT NULL,
    FOREIGN KEY (ladder_id) REFERENCES norm_ladder(ladder_id),
    FOREIGN KEY (venue_id) REFERENCES norm_venue(venue_id),
    FOREIGN KEY (challenger_id) REFERENCES norm_player(challenger_id)
);

CREATE TABLE norm_match_set (
    match_id INT,
    set_number SMALLINT,
    challenger_score SMALLINT NOT NULL,
    defender_score SMALLINT NOT NULL,
    PRIMARY KEY (match_id, set_number),
    FOREIGN KEY (match_id) REFERENCES norm_match(match_id)
);


INSERT INTO norm_sport
SELECT DISTINCT sport_id, sport_name, max_sets
FROM flat_match_sheet;

INSERT INTO norm_ladder
SELECT DISTINCT ladder_id, ladder_name, sport_id
FROM flat_match_sheet;

INSERT INTO norm_venue
SELECT DISTINCT venue_id, venue_name
FROM flat_match_sheet;

INSERT INTO norm_player
SELECT DISTINCT challenger_id, challenger_name
FROM flat_match_sheet;

INSERT INTO norm_match
SELECT DISTINCT match_id, ladder_id, venue_id, challenger_id
FROM flat_match_sheet;

INSERT INTO norm_match_set
SELECT DISTINCT match_id, set_number, challenger_score, defender_score
FROM flat_match_sheet;

CREATE VIEW flat_match_sheet_v AS
SELECT ms.match_id, ms.set_number,
       l.ladder_id, l.ladder_name,
       s.sport_id, s.sport_name, s.max_sets,
       v.venue_id, v.venue_name,
       p.challenger_id, p.challenger_name,
       ms.challenger_score, ms.defender_score
FROM norm_match_set ms
JOIN norm_match m USING (match_id)
JOIN norm_ladder l USING (ladder_id)
JOIN norm_sport s USING (sport_id)
JOIN norm_venue v USING (venue_id)
JOIN norm_player p USING (challenger_id);

SELECT COUNT(*) AS flat_rows FROM flat_match_sheet;
SELECT COUNT(*) AS joined_rows FROM flat_match_sheet_v;

SELECT * FROM flat_match_sheet_v
EXCEPT
SELECT * FROM flat_match_sheet;

SELECT * FROM flat_match_sheet
EXCEPT
SELECT * FROM flat_match_sheet_v;
