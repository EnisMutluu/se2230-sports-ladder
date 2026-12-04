-- SE 2230 Database Systems - Sports Ladder (Project 9.12)
-- Enis Mutlu, Ada Gezer, Emre Celik

DROP DATABASE IF EXISTS sports_ladder;
CREATE DATABASE sports_ladder CHARACTER SET utf8mb4;
USE sports_ladder;

CREATE TABLE club_member (
    member_id INT PRIMARY KEY AUTO_INCREMENT,
    full_name VARCHAR(100) NOT NULL,
    email VARCHAR(120) NOT NULL UNIQUE,
    phone VARCHAR(25),
    password_hash VARCHAR(255) NOT NULL,
    date_of_birth DATE NOT NULL,
    joined_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    account_status ENUM('ACTIVE', 'SUSPENDED', 'INACTIVE') NOT NULL DEFAULT 'ACTIVE',
    CONSTRAINT chk_member_email CHECK (email LIKE '%_@_%._%')
);


CREATE TABLE player (
    member_id INT PRIMARY KEY,
    skill_rating DECIMAL(6, 2) NOT NULL DEFAULT 1000.00
        CHECK (skill_rating >= 0 AND skill_rating <= 3000),
    dominant_hand ENUM('RIGHT', 'LEFT', 'BOTH') NOT NULL DEFAULT 'RIGHT',
    FOREIGN KEY (member_id) REFERENCES club_member(member_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE
);

CREATE TABLE referee (
    member_id INT PRIMARY KEY,
    certification_level ENUM('CLUB', 'REGIONAL', 'NATIONAL') NOT NULL,
    license_number VARCHAR(40) NOT NULL UNIQUE,
    years_experience SMALLINT NOT NULL DEFAULT 0
        CHECK (years_experience >= 0 AND years_experience <= 60),
    FOREIGN KEY (member_id) REFERENCES club_member(member_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE
);

CREATE TABLE sport (
    sport_id INT PRIMARY KEY AUTO_INCREMENT,
    sport_name VARCHAR(60) NOT NULL UNIQUE,
    scoring_format VARCHAR(80) NOT NULL,
    max_sets SMALLINT NOT NULL CHECK (max_sets IN (1, 3, 5, 7))
);

CREATE TABLE season (
    season_id INT PRIMARY KEY AUTO_INCREMENT,
    season_name VARCHAR(60) NOT NULL UNIQUE,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT FALSE,
    CONSTRAINT chk_season_dates CHECK (end_date > start_date)
);

CREATE TABLE venue (
    venue_id INT PRIMARY KEY AUTO_INCREMENT,
    venue_name VARCHAR(80) NOT NULL UNIQUE,
    location_address VARCHAR(200) NOT NULL,
    surface_type VARCHAR(50) NOT NULL,
    is_indoor BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE ladder (
    ladder_id INT PRIMARY KEY AUTO_INCREMENT,
    sport_id INT NOT NULL,
    season_id INT NOT NULL,
    ladder_name VARCHAR(100) NOT NULL,
    max_challenge_gap SMALLINT NOT NULL DEFAULT 3
        CHECK (max_challenge_gap BETWEEN 1 AND 10),
    response_window_days SMALLINT NOT NULL DEFAULT 5
        CHECK (response_window_days BETWEEN 1 AND 30),
    status ENUM('UPCOMING', 'ACTIVE', 'COMPLETED', 'ARCHIVED') NOT NULL DEFAULT 'ACTIVE',
    UNIQUE (sport_id, season_id, ladder_name),
    FOREIGN KEY (sport_id) REFERENCES sport(sport_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    FOREIGN KEY (season_id) REFERENCES season(season_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
);

CREATE TABLE venue_sport (
    venue_id INT,
    sport_id INT,
    court_count SMALLINT NOT NULL DEFAULT 1 CHECK (court_count BETWEEN 1 AND 50),
    PRIMARY KEY (venue_id, sport_id),
    FOREIGN KEY (venue_id) REFERENCES venue(venue_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (sport_id) REFERENCES sport(sport_id)
        ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE TABLE referee_certification (
    referee_id INT,
    sport_id INT,
    certified_since DATE NOT NULL,
    PRIMARY KEY (referee_id, sport_id),
    FOREIGN KEY (referee_id) REFERENCES referee(member_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (sport_id) REFERENCES sport(sport_id)
        ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE TABLE ladder_enrollment (
    ladder_id INT,
    player_id INT,
    current_rank INT NULL CHECK (current_rank IS NULL OR current_rank >= 1),
    joined_date DATE NOT NULL,
    enrollment_status ENUM('ACTIVE', 'INJURED', 'WITHDRAWN') NOT NULL DEFAULT 'ACTIVE',
    PRIMARY KEY (ladder_id, player_id),
    UNIQUE (ladder_id, current_rank),
    FOREIGN KEY (ladder_id) REFERENCES ladder(ladder_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    FOREIGN KEY (player_id) REFERENCES player(member_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_enroll_status_rank CHECK (
        (enrollment_status = 'WITHDRAWN' AND current_rank IS NULL)
        OR (enrollment_status <> 'WITHDRAWN' AND current_rank IS NOT NULL)
    )
);

CREATE TABLE challenge (
    challenge_id INT PRIMARY KEY AUTO_INCREMENT,
    ladder_id INT NOT NULL,
    challenger_id INT NOT NULL,
    defender_id INT NOT NULL,
    issued_at DATETIME NOT NULL,
    expires_at DATETIME NOT NULL,
    status ENUM('PENDING', 'ACCEPTED', 'DECLINED', 'EXPIRED', 'COMPLETED', 'CANCELLED')
        NOT NULL DEFAULT 'PENDING',
    challenger_rank_at_issue INT NOT NULL,
    defender_rank_at_issue INT NOT NULL,
    FOREIGN KEY (ladder_id) REFERENCES ladder(ladder_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    FOREIGN KEY (challenger_id) REFERENCES player(member_id)
        ON DELETE RESTRICT ON UPDATE RESTRICT,
    FOREIGN KEY (defender_id) REFERENCES player(member_id)
        ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT chk_diff_players CHECK (challenger_id <> defender_id),
    CONSTRAINT chk_ch_dates CHECK (expires_at > issued_at),
    CONSTRAINT chk_upward_rank CHECK (
        defender_rank_at_issue >= 1
        AND challenger_rank_at_issue > defender_rank_at_issue
    )
);

CREATE TABLE ladder_match (
    match_id INT PRIMARY KEY AUTO_INCREMENT,
    challenge_id INT NOT NULL UNIQUE,
    venue_id INT NOT NULL,
    referee_id INT NULL,
    winner_id INT NULL,
    scheduled_at DATETIME NOT NULL,
    played_at DATETIME NULL,
    match_status ENUM('SCHEDULED', 'COMPLETED', 'CANCELLED') NOT NULL DEFAULT 'SCHEDULED',
    FOREIGN KEY (challenge_id) REFERENCES challenge(challenge_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    FOREIGN KEY (venue_id) REFERENCES venue(venue_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    FOREIGN KEY (referee_id) REFERENCES referee(member_id)
        ON DELETE SET NULL ON UPDATE CASCADE,
    FOREIGN KEY (winner_id) REFERENCES player(member_id)
        ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT chk_match_time CHECK (played_at IS NULL OR played_at >= scheduled_at),
    CONSTRAINT chk_match_win CHECK (
        (match_status = 'COMPLETED' AND winner_id IS NOT NULL AND played_at IS NOT NULL)
        OR (match_status <> 'COMPLETED' AND winner_id IS NULL)
    )
);

CREATE TABLE match_set (
    match_id INT,
    set_number SMALLINT CHECK (set_number BETWEEN 1 AND 7),
    challenger_score SMALLINT NOT NULL CHECK (challenger_score >= 0),
    defender_score SMALLINT NOT NULL CHECK (defender_score >= 0),
    tiebreak_score VARCHAR(15) NULL,
    PRIMARY KEY (match_id, set_number),
    FOREIGN KEY (match_id) REFERENCES ladder_match(match_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT chk_no_tie CHECK (challenger_score <> defender_score)
);

CREATE TABLE rank_history (
    history_id INT PRIMARY KEY AUTO_INCREMENT,
    player_id INT NOT NULL,
    ladder_id INT NOT NULL,
    match_id INT NULL,
    old_rank INT NULL CHECK (old_rank IS NULL OR old_rank >= 1),
    new_rank INT NULL CHECK (new_rank IS NULL OR new_rank >= 1),
    changed_at DATETIME NOT NULL,
    change_reason ENUM('INITIAL_PLACEMENT', 'MATCH_UPSET', 'RANK_BUMP', 'WITHDRAWAL') NOT NULL,
    FOREIGN KEY (player_id) REFERENCES player(member_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    FOREIGN KEY (ladder_id) REFERENCES ladder(ladder_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    FOREIGN KEY (match_id) REFERENCES ladder_match(match_id)
        ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT chk_rank_reason CHECK (
        (change_reason = 'INITIAL_PLACEMENT' AND old_rank IS NULL AND new_rank IS NOT NULL)
        OR (change_reason = 'WITHDRAWAL' AND old_rank IS NOT NULL AND new_rank IS NULL)
        OR (change_reason IN ('MATCH_UPSET', 'RANK_BUMP')
            AND old_rank IS NOT NULL AND new_rank IS NOT NULL AND old_rank <> new_rank)
    )
);
