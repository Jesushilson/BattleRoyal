-- BattleRoyal database presentation: reusable SQL views.
-- Run in MySQL Workbench using an account with CREATE VIEW permission.
-- Safe to rerun: the views are replaced, not the underlying tables or records.

USE BattleRoyal;

-- View 1: player leaderboard, counting first-place finishes as wins.
-- Includes players who have never played a match.
CREATE OR REPLACE VIEW PlayerLeaderboard AS
SELECT
    p.player_id,
    p.username,
    COUNT(ps.game_id) AS matches_played,
    SUM(CASE WHEN ps.placement = 1 THEN 1 ELSE 0 END) AS total_wins
FROM Players p
LEFT JOIN PlayerStats ps ON p.player_id = ps.player_id
GROUP BY p.player_id, p.username;

-- View 2: skin popularity, measured by number of purchases.
-- Includes skins that have never been purchased.
CREATE OR REPLACE VIEW PopularSkins AS
SELECT
    s.skin_id,
    s.skin_name,
    COUNT(p.purchase_id) AS times_purchased
FROM Skins s
LEFT JOIN Purchases p ON s.skin_id = p.skin_id
GROUP BY s.skin_id, s.skin_name;

-- View 3: game mode popularity, measured by number of matches.
-- Includes game modes that have never been played.
CREATE OR REPLACE VIEW PopularGameModes AS
SELECT
    gm.mode_id,
    gm.mode_name,
    COUNT(g.game_id) AS total_matches
FROM GameModes gm
LEFT JOIN Games g ON gm.mode_id = g.mode_id
GROUP BY gm.mode_id, gm.mode_name;

-- Test 1: show players ranked from most wins to fewest.
SELECT * FROM PlayerLeaderboard
ORDER BY total_wins DESC, matches_played DESC, player_id;

-- Test 2: show skins ranked by purchase count.
SELECT * FROM PopularSkins
ORDER BY times_purchased DESC, skin_id;

-- Test 3: show game modes ranked by match count.
SELECT * FROM PopularGameModes
ORDER BY total_matches DESC, mode_id;
