-- SE 2230 - Sports Ladder Roles and Users

USE sports_ladder;

DROP USER IF EXISTS 'ladder_viewer'@'localhost';
DROP USER IF EXISTS 'ladder_app'@'localhost';
DROP ROLE IF EXISTS 'ladder_viewer_role';
DROP ROLE IF EXISTS 'ladder_app_role';

-- Viewer role: read-only on public views and basic tables
CREATE ROLE 'ladder_viewer_role';

GRANT SELECT ON sports_ladder.v_public_members TO 'ladder_viewer_role';
GRANT SELECT ON sports_ladder.v_ladder_standings TO 'ladder_viewer_role';
GRANT SELECT ON sports_ladder.v_open_challenges TO 'ladder_viewer_role';
GRANT SELECT ON sports_ladder.sport TO 'ladder_viewer_role';
GRANT SELECT ON sports_ladder.season TO 'ladder_viewer_role';
GRANT SELECT ON sports_ladder.venue TO 'ladder_viewer_role';
GRANT SELECT ON sports_ladder.ladder TO 'ladder_viewer_role';
GRANT SELECT ON sports_ladder.venue_sport TO 'ladder_viewer_role';
GRANT EXECUTE ON FUNCTION sports_ladder.fn_player_win_rate TO 'ladder_viewer_role';

-- App role: normal table operations and routines, no DROP/ALTER
CREATE ROLE 'ladder_app_role';

GRANT SELECT, INSERT, UPDATE, DELETE ON sports_ladder.club_member TO 'ladder_app_role';
GRANT SELECT, INSERT, UPDATE, DELETE ON sports_ladder.player TO 'ladder_app_role';
GRANT SELECT, INSERT, UPDATE, DELETE ON sports_ladder.referee TO 'ladder_app_role';
GRANT SELECT, INSERT, UPDATE, DELETE ON sports_ladder.sport TO 'ladder_app_role';
GRANT SELECT, INSERT, UPDATE, DELETE ON sports_ladder.season TO 'ladder_app_role';
GRANT SELECT, INSERT, UPDATE, DELETE ON sports_ladder.venue TO 'ladder_app_role';
GRANT SELECT, INSERT, UPDATE, DELETE ON sports_ladder.ladder TO 'ladder_app_role';
GRANT SELECT, INSERT, UPDATE, DELETE ON sports_ladder.venue_sport TO 'ladder_app_role';
GRANT SELECT, INSERT, UPDATE, DELETE ON sports_ladder.referee_certification TO 'ladder_app_role';
GRANT SELECT, INSERT, UPDATE, DELETE ON sports_ladder.ladder_enrollment TO 'ladder_app_role';
GRANT SELECT, INSERT, UPDATE, DELETE ON sports_ladder.challenge TO 'ladder_app_role';
GRANT SELECT, INSERT, UPDATE, DELETE ON sports_ladder.ladder_match TO 'ladder_app_role';
GRANT SELECT, INSERT, UPDATE, DELETE ON sports_ladder.match_set TO 'ladder_app_role';
GRANT SELECT, INSERT, UPDATE, DELETE ON sports_ladder.rank_history TO 'ladder_app_role';

GRANT SELECT ON sports_ladder.v_public_members TO 'ladder_app_role';
GRANT SELECT ON sports_ladder.v_ladder_standings TO 'ladder_app_role';
GRANT SELECT ON sports_ladder.v_open_challenges TO 'ladder_app_role';
GRANT SELECT ON sports_ladder.enrollment_audit_log TO 'ladder_app_role';

GRANT EXECUTE ON FUNCTION sports_ladder.fn_player_win_rate TO 'ladder_app_role';
GRANT EXECUTE ON PROCEDURE sports_ladder.sp_record_match_result TO 'ladder_app_role';

-- Create users and set default roles
CREATE USER 'ladder_viewer'@'localhost' IDENTIFIED BY 'ViewerPass2026!';
GRANT 'ladder_viewer_role' TO 'ladder_viewer'@'localhost';
SET DEFAULT ROLE 'ladder_viewer_role' TO 'ladder_viewer'@'localhost';

CREATE USER 'ladder_app'@'localhost' IDENTIFIED BY 'AppPass2026!';
GRANT 'ladder_app_role' TO 'ladder_app'@'localhost';
SET DEFAULT ROLE 'ladder_app_role' TO 'ladder_app'@'localhost';

FLUSH PRIVILEGES;
