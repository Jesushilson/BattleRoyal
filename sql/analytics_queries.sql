-- Read-only dashboard queries for MySQL Workbench.
-- Each query also appears in backend/analytics.py.
USE BattleRoyal;

-- Overview: totals and counts
SELECT
    (SELECT COUNT(*) FROM Players) AS total_players,
    (SELECT COUNT(*) FROM Games) AS total_matches,
    (SELECT COUNT(*) FROM PlayerStats) AS total_participations,
    (SELECT COALESCE(SUM(kills), 0) FROM PlayerStats) AS total_kills,
    (SELECT COALESCE(SUM(score), 0) FROM PlayerStats) AS total_score,
    (SELECT COUNT(*) FROM Skins) AS total_skins,
    (SELECT COUNT(*) FROM Purchases) AS total_purchases,
    (SELECT COALESCE(SUM(price_paid), 0) FROM Purchases) AS total_revenue,
    (SELECT COUNT(*) FROM Achievements) AS total_achievements,
    (SELECT COUNT(*) FROM PlayerAchievements) AS total_achievements_earned;

-- Leaderboard: top 10 players by total score
SELECT p.player_id, p.username,
       COALESCE(s.matches_played, 0) AS matches_played,
       COALESCE(s.wins, 0) AS wins,
       COALESCE(s.total_kills, 0) AS total_kills,
       COALESCE(s.total_score, 0) AS total_score,
       COALESCE(ROUND(1.0 * s.total_kills / NULLIF(s.matches_played, 0), 2), 0) AS avg_kills,
       s.avg_placement,
       COALESCE(ROUND(100.0 * s.wins / NULLIF(s.matches_played, 0), 2), 0) AS win_rate,
       COALESCE(b.purchase_count, 0) AS purchase_count,
       COALESCE(b.total_spent, 0) AS total_spent,
       COALESCE(a.achievements_earned, 0) AS achievements_earned
FROM Players p
LEFT JOIN (
    SELECT player_id, COUNT(*) AS matches_played,
           SUM(CASE WHEN placement = 1 THEN 1 ELSE 0 END) AS wins,
           SUM(kills) AS total_kills, SUM(score) AS total_score,
           ROUND(AVG(placement), 2) AS avg_placement
    FROM PlayerStats
    GROUP BY player_id
) s ON s.player_id = p.player_id
LEFT JOIN (
    SELECT player_id, COUNT(*) AS purchase_count,
           SUM(price_paid) AS total_spent
    FROM Purchases
    GROUP BY player_id
) b ON b.player_id = p.player_id
LEFT JOIN (
    SELECT player_id, COUNT(*) AS achievements_earned
    FROM PlayerAchievements
    GROUP BY player_id
) a ON a.player_id = p.player_id
 ORDER BY total_score DESC, total_kills DESC, p.player_id LIMIT 10;

-- All player statistics, including players with no matches
SELECT p.player_id, p.username,
       COALESCE(s.matches_played, 0) AS matches_played,
       COALESCE(s.wins, 0) AS wins,
       COALESCE(s.total_kills, 0) AS total_kills,
       COALESCE(s.total_score, 0) AS total_score,
       COALESCE(ROUND(1.0 * s.total_kills / NULLIF(s.matches_played, 0), 2), 0) AS avg_kills,
       s.avg_placement,
       COALESCE(ROUND(100.0 * s.wins / NULLIF(s.matches_played, 0), 2), 0) AS win_rate,
       COALESCE(b.purchase_count, 0) AS purchase_count,
       COALESCE(b.total_spent, 0) AS total_spent,
       COALESCE(a.achievements_earned, 0) AS achievements_earned
FROM Players p
LEFT JOIN (
    SELECT player_id, COUNT(*) AS matches_played,
           SUM(CASE WHEN placement = 1 THEN 1 ELSE 0 END) AS wins,
           SUM(kills) AS total_kills, SUM(score) AS total_score,
           ROUND(AVG(placement), 2) AS avg_placement
    FROM PlayerStats
    GROUP BY player_id
) s ON s.player_id = p.player_id
LEFT JOIN (
    SELECT player_id, COUNT(*) AS purchase_count,
           SUM(price_paid) AS total_spent
    FROM Purchases
    GROUP BY player_id
) b ON b.player_id = p.player_id
LEFT JOIN (
    SELECT player_id, COUNT(*) AS achievements_earned
    FROM PlayerAchievements
    GROUP BY player_id
) a ON a.player_id = p.player_id
 ORDER BY p.player_id;

-- Recent match history
SELECT g.game_id, g.game_date, g.game_time, g.region,
       m.mode_id, m.mode_name, mp.map_id, mp.map_name,
       COALESCE(s.players_recorded, 0) AS players_recorded,
       COALESCE(s.total_kills, 0) AS total_kills,
       COALESCE(s.total_score, 0) AS total_score
FROM Games g
JOIN GameModes m ON m.mode_id = g.mode_id
JOIN Maps mp ON mp.map_id = g.map_id
LEFT JOIN (
    SELECT game_id, COUNT(*) AS players_recorded,
           SUM(kills) AS total_kills, SUM(score) AS total_score
    FROM PlayerStats
    GROUP BY game_id
) s ON s.game_id = g.game_id
 ORDER BY g.game_date DESC, g.game_time DESC, g.game_id DESC LIMIT 50;

-- Example match results for game 1
SELECT ps.player_id, p.username, ps.game_id, ps.kills, ps.placement, ps.score
FROM PlayerStats ps
JOIN Players p ON p.player_id = ps.player_id
 WHERE ps.game_id = 1 ORDER BY ps.placement, ps.player_id;

-- Purchase history
SELECT b.purchase_id, b.player_id, p.username, b.skin_id,
       s.skin_name, s.rarity, b.date_purchased, b.price_paid
FROM Purchases b
JOIN Players p ON p.player_id = b.player_id
JOIN Skins s ON s.skin_id = b.skin_id
 ORDER BY b.date_purchased DESC, b.purchase_id DESC LIMIT 50;

-- Skin popularity and revenue
SELECT s.skin_id, s.skin_name, s.rarity,
       COUNT(b.purchase_id) AS times_purchased,
       COALESCE(SUM(b.price_paid), 0) AS total_revenue
FROM Skins s
LEFT JOIN Purchases b ON b.skin_id = s.skin_id
GROUP BY s.skin_id, s.skin_name, s.rarity
ORDER BY times_purchased DESC, s.skin_id;

-- Achievement completion counts
SELECT a.achievement_id, a.name, a.description, a.points_needed,
       COUNT(pa.player_id) AS players_earned
FROM Achievements a
LEFT JOIN PlayerAchievements pa ON pa.achievement_id = a.achievement_id
GROUP BY a.achievement_id, a.name, a.description, a.points_needed
ORDER BY a.points_needed, a.achievement_id;

-- Earned achievement history
SELECT pa.player_id, p.username, a.achievement_id,
       a.name, a.description, a.points_needed, pa.date_earned
FROM PlayerAchievements pa
JOIN Players p ON p.player_id = pa.player_id
JOIN Achievements a ON a.achievement_id = pa.achievement_id
 ORDER BY pa.date_earned DESC, pa.player_id, pa.achievement_id;

-- Match counts by game mode
SELECT m.mode_id, m.mode_name, m.description, m.team_size,
       m.max_players, m.difficulty, COUNT(g.game_id) AS match_count
FROM GameModes m
LEFT JOIN Games g ON g.mode_id = m.mode_id
GROUP BY m.mode_id, m.mode_name, m.description, m.team_size, m.max_players, m.difficulty
ORDER BY m.mode_id;

-- Match counts by map
SELECT m.map_id, m.map_name, m.size, COUNT(g.game_id) AS match_count
FROM Maps m
LEFT JOIN Games g ON g.map_id = m.map_id
GROUP BY m.map_id, m.map_name, m.size
ORDER BY m.map_id;

-- Item catalog
SELECT item_id, name, item_type, rarity, description, ammo_type, weapon_type,
       damage, magazine_size, reload_time, fire_rate, health_restored,
       shield_restored, use_time
FROM Items
ORDER BY item_id;

-- Skin variants
SELECT v.variant_id, v.skin_id, s.skin_name,
       v.variant_name, v.head, v.torso, v.shoes
FROM Variants v
JOIN Skins s ON s.skin_id = v.skin_id
ORDER BY v.skin_id, v.variant_id;

