-- SE 2230 - Sports Ladder Queries

USE sports_ladder;

-- 1. Show rankings for Fall 2026 Open Tennis Singles
SELECT le.current_rank, cm.full_name, p.skill_rating, le.enrollment_status
FROM ladder_enrollment le
JOIN ladder l ON le.ladder_id = l.ladder_id
JOIN player p ON le.player_id = p.member_id
JOIN club_member cm ON p.member_id = cm.member_id
WHERE l.ladder_name = 'Fall 2026 Open Tennis Singles'
  AND le.current_rank IS NOT NULL
ORDER BY le.current_rank ASC;

-- 2. Show finished matches with players, winner, and venue
SELECT m.match_id,
       l.ladder_name,
       cm_c.full_name AS challenger_name,
       cm_d.full_name AS defender_name,
       cm_w.full_name AS winner_name,
       v.venue_name,
       m.played_at
FROM ladder_match m
JOIN challenge c ON m.challenge_id = c.challenge_id
JOIN ladder l ON c.ladder_id = l.ladder_id
JOIN club_member cm_c ON c.challenger_id = cm_c.member_id
JOIN club_member cm_d ON c.defender_id = cm_d.member_id
JOIN club_member cm_w ON m.winner_id = cm_w.member_id
JOIN venue v ON m.venue_id = v.venue_id
WHERE m.match_status = 'COMPLETED'
ORDER BY m.played_at DESC;

-- 3. List referees and which sports they are certified for
SELECT cm.full_name AS referee_name,
       r.certification_level,
       r.license_number,
       s.sport_name,
       rc.certified_since
FROM referee r
JOIN club_member cm ON r.member_id = cm.member_id
JOIN referee_certification rc ON r.member_id = rc.referee_id
JOIN sport s ON rc.sport_id = s.sport_id
ORDER BY cm.full_name, s.sport_name;

-- 4. Count matches at each venue (including venues with 0 matches)
SELECT v.venue_id,
       v.venue_name,
       v.is_indoor,
       COUNT(m.match_id) AS total_matches
FROM venue v
LEFT JOIN ladder_match m ON v.venue_id = m.venue_id
GROUP BY v.venue_id, v.venue_name, v.is_indoor
ORDER BY total_matches DESC, v.venue_name;

-- 5. Count completed matches for each referee (including 0)
SELECT cm.full_name AS referee_name,
       r.certification_level,
       COUNT(m.match_id) AS matches_officiated
FROM referee r
JOIN club_member cm ON r.member_id = cm.member_id
LEFT JOIN ladder_match m
  ON r.member_id = m.referee_id AND m.match_status = 'COMPLETED'
GROUP BY r.member_id, cm.full_name, r.certification_level
ORDER BY matches_officiated DESC, cm.full_name;

-- 6. Ladders with more than 8 players and their average rating
SELECT l.ladder_id,
       l.ladder_name,
       COUNT(le.player_id) AS enrolled_players,
       ROUND(AVG(p.skill_rating), 2) AS avg_skill_rating
FROM ladder l
JOIN ladder_enrollment le ON l.ladder_id = le.ladder_id
JOIN player p ON le.player_id = p.member_id
GROUP BY l.ladder_id, l.ladder_name
HAVING COUNT(le.player_id) > 8;

-- 7. Players with at least 2 wins
SELECT m.winner_id AS player_id,
       cm.full_name,
       COUNT(*) AS total_wins
FROM ladder_match m
JOIN club_member cm ON m.winner_id = cm.member_id
WHERE m.match_status = 'COMPLETED'
GROUP BY m.winner_id, cm.full_name
HAVING COUNT(*) >= 2
ORDER BY total_wins DESC, cm.full_name;

-- 8. Players with a skill rating higher than the average
SELECT cm.full_name, p.skill_rating, p.dominant_hand
FROM player p
JOIN club_member cm ON p.member_id = cm.member_id
WHERE p.skill_rating > (
    SELECT AVG(skill_rating)
    FROM player
)
ORDER BY p.skill_rating DESC;

-- 9. Top rated player in each ladder
SELECT l.ladder_name, cm.full_name, p.skill_rating
FROM ladder_enrollment le
JOIN ladder l ON le.ladder_id = l.ladder_id
JOIN player p ON le.player_id = p.member_id
JOIN club_member cm ON p.member_id = cm.member_id
WHERE p.skill_rating = (
    SELECT MAX(p2.skill_rating)
    FROM ladder_enrollment le2
    JOIN player p2 ON le2.player_id = p2.member_id
    WHERE le2.ladder_id = le.ladder_id
)
ORDER BY l.ladder_name;

-- 10. Players who never sent a challenge
SELECT p.member_id, cm.full_name, p.skill_rating
FROM player p
JOIN club_member cm ON p.member_id = cm.member_id
WHERE NOT EXISTS (
    SELECT 1
    FROM challenge c
    WHERE c.challenger_id = p.member_id
)
ORDER BY p.member_id;

-- 11. Members who play Squash or referee Squash
SELECT cm.member_id, cm.full_name, 'Squash Player' AS role_type
FROM ladder_enrollment le
JOIN ladder l ON le.ladder_id = l.ladder_id
JOIN sport s ON l.sport_id = s.sport_id
JOIN club_member cm ON le.player_id = cm.member_id
WHERE s.sport_name = 'Squash' AND le.enrollment_status = 'ACTIVE'
UNION
SELECT cm.member_id, cm.full_name, 'Squash Referee' AS role_type
FROM referee_certification rc
JOIN sport s ON rc.sport_id = s.sport_id
JOIN club_member cm ON rc.referee_id = cm.member_id
WHERE s.sport_name = 'Squash'
ORDER BY member_id, role_type;

-- 12. Total sets and average score difference per sport
WITH set_stats AS (
    SELECT s.sport_name,
           ms.match_id,
           ms.set_number,
           ABS(ms.challenger_score - ms.defender_score) AS score_diff
    FROM match_set ms
    JOIN ladder_match m ON ms.match_id = m.match_id
    JOIN challenge c ON m.challenge_id = c.challenge_id
    JOIN ladder l ON c.ladder_id = l.ladder_id
    JOIN sport s ON l.sport_id = s.sport_id
    WHERE m.match_status = 'COMPLETED'
)
SELECT sport_name,
       COUNT(DISTINCT match_id) AS completed_matches,
       COUNT(*) AS total_sets,
       ROUND(AVG(score_diff), 2) AS avg_score_margin
FROM set_stats
GROUP BY sport_name
ORDER BY completed_matches DESC;

-- 13. Open challenges (pending or accepted) with rank gap
SELECT c.challenge_id,
       l.ladder_name,
       cm_c.full_name AS challenger,
       cm_d.full_name AS defender,
       (c.challenger_rank_at_issue - c.defender_rank_at_issue) AS rank_gap,
       c.status,
       c.expires_at
FROM challenge c
JOIN ladder l ON c.ladder_id = l.ladder_id
JOIN club_member cm_c ON c.challenger_id = cm_c.member_id
JOIN club_member cm_d ON c.defender_id = cm_d.member_id
WHERE c.status IN ('PENDING', 'ACCEPTED')
ORDER BY c.expires_at ASC;

-- 14. Number of upsets and bumps per player from rank_history
SELECT rh.player_id,
       cm.full_name,
       SUM(CASE WHEN rh.change_reason = 'MATCH_UPSET' THEN 1 ELSE 0 END) AS upset_count,
       SUM(CASE WHEN rh.change_reason = 'RANK_BUMP' THEN 1 ELSE 0 END) AS bump_count,
       COUNT(*) AS total_events
FROM rank_history rh
JOIN club_member cm ON rh.player_id = cm.member_id
GROUP BY rh.player_id, cm.full_name
ORDER BY upset_count DESC, total_events DESC
LIMIT 10;

-- 15. Sets that went to a tiebreak
SELECT m.match_id,
       l.ladder_name,
       cm_c.full_name AS challenger,
       cm_d.full_name AS defender,
       ms.set_number,
       ms.challenger_score,
       ms.defender_score,
       ms.tiebreak_score
FROM match_set ms
JOIN ladder_match m ON ms.match_id = m.match_id
JOIN challenge c ON m.challenge_id = c.challenge_id
JOIN ladder l ON c.ladder_id = l.ladder_id
JOIN club_member cm_c ON c.challenger_id = cm_c.member_id
JOIN club_member cm_d ON c.defender_id = cm_d.member_id
WHERE ms.tiebreak_score IS NOT NULL
ORDER BY m.match_id, ms.set_number;


-- Relational Algebra

-- Query 1:
-- π current_rank, full_name, skill_rating, enrollment_status (
--     σ ladder_name = 'Fall 2026 Open Tennis Singles' ∧ current_rank ≠ NULL (
--         ((ladder_enrollment ⋈ ladder) ⋈_{player_id = member_id} player) ⋈ club_member
--     )
-- )

-- Query 3:
-- π full_name, certification_level, license_number, sport_name, certified_since (
--     ((referee ⋈ club_member) ⋈_{member_id = referee_id} referee_certification) ⋈ sport
-- )

-- Query 10:
-- π member_id, full_name, skill_rating (
--     (
--         (π member_id (player) − ρ_{member_id / challenger_id} (π challenger_id (challenge)))
--         ⋈ player
--     ) ⋈ club_member
-- )
