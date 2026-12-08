USE BattleRoyal;

-- 1. Displays the total number of registered players.
SELECT COUNT(*) AS total_players
FROM Players;


-- 2. Displays the total number of matches played.
SELECT COUNT(*) AS total_matches
FROM Games;


-- 3. Calculates the total revenue generated from skin purchases.
SELECT COALESCE(SUM(price_paid), 0) AS total_revenue
FROM Purchases;


-- 4. Displays the total number of achievements earned by each player.
-- Includes players who have not earned any achievements.
SELECT
    p.player_id,
    p.username,
    COUNT(pa.achievement_id) AS total_achievements
FROM Players p
LEFT JOIN PlayerAchievements pa
    ON p.player_id = pa.player_id
GROUP BY p.player_id, p.username
ORDER BY total_achievements DESC, p.username;


-- 5. Creates a leaderboard ranking players by their total wins.
-- A player earns a win when their match placement is first.
-- Also displays the total number of matches played by each player.
SELECT
    p.player_id,
    p.username,
    COUNT(ps.game_id) AS matches_played,
    SUM(CASE WHEN ps.placement = 1
        THEN 1 ELSE 0 END) AS total_wins
FROM Players p
LEFT JOIN PlayerStats ps
    ON p.player_id = ps.player_id
GROUP BY p.player_id, p.username
ORDER BY total_wins DESC, matches_played DESC, p.username;


-- 6. Displays the most popular skins based on purchase frequency.
-- Includes the skin name, rarity, and total number of purchases.
-- Skins that have never been purchased are also included.
SELECT
    s.skin_id,
    s.skin_name,
    s.rarity,
    COUNT(p.purchase_id) AS times_purchased
FROM Skins s
LEFT JOIN Purchases p
    ON s.skin_id = p.skin_id
GROUP BY s.skin_id, s.skin_name, s.rarity
ORDER BY times_purchased DESC, s.skin_name;


-- 7. Displays the most popular game modes based on matches played.
-- Ranks game modes from most played to least played.
SELECT
    gm.mode_id,
    gm.mode_name,
    COUNT(g.game_id) AS total_matches
FROM GameModes gm
LEFT JOIN Games g
    ON gm.mode_id = g.mode_id
GROUP BY gm.mode_id, gm.mode_name
ORDER BY total_matches DESC, gm.mode_name;