-- Run immediately after schema.sql and seed.sql on a fresh local database.
-- Read-only checks; nothing is inserted, updated or deleted.
USE BattleRoyal;

SELECT 'Players' AS table_name, COUNT(*) AS actual_rows, 15 AS expected_rows FROM Players
UNION ALL SELECT 'GameModes', COUNT(*), 5 FROM GameModes
UNION ALL SELECT 'Maps', COUNT(*), 5 FROM Maps
UNION ALL SELECT 'Skins', COUNT(*), 10 FROM Skins
UNION ALL SELECT 'Items', COUNT(*), 8 FROM Items
UNION ALL SELECT 'Achievements', COUNT(*), 6 FROM Achievements
UNION ALL SELECT 'Games', COUNT(*), 12 FROM Games
UNION ALL SELECT 'PlayerStats', COUNT(*), 104 FROM PlayerStats
UNION ALL SELECT 'Purchases', COUNT(*), 24 FROM Purchases
UNION ALL SELECT 'PlayerAchievements', COUNT(*), 52 FROM PlayerAchievements
UNION ALL SELECT 'Variants', COUNT(*), 10 FROM Variants;

-- Expected: 377 kills, 44100 score, and 12 first-place results.
SELECT SUM(kills) AS total_kills, SUM(score) AS total_score,
       SUM(CASE WHEN placement = 1 THEN 1 ELSE 0 END) AS first_place_results
FROM PlayerStats;

-- Expected: 278.00 total fictional currency spent.
SELECT SUM(price_paid) AS total_purchase_amount FROM Purchases;

-- Expected: 9 foreign key definitions.
SELECT TABLE_NAME, CONSTRAINT_NAME, COLUMN_NAME,
       REFERENCED_TABLE_NAME, REFERENCED_COLUMN_NAME
FROM information_schema.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = DATABASE()
  AND REFERENCED_TABLE_NAME IS NOT NULL
ORDER BY TABLE_NAME, CONSTRAINT_NAME;

-- Expected: two composite primary keys (PlayerStats, PlayerAchievements).
SELECT TABLE_NAME, COLUMN_NAME, ORDINAL_POSITION
FROM information_schema.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = DATABASE()
  AND CONSTRAINT_NAME = 'PRIMARY'
  AND TABLE_NAME IN ('PlayerStats', 'PlayerAchievements')
ORDER BY TABLE_NAME, ORDINAL_POSITION;

-- Expected: zero rows. Check for earned achievements without enough total score.
SELECT pa.player_id, pa.achievement_id, a.points_needed,
       COALESCE(s.total_score, 0) AS total_score
FROM PlayerAchievements pa
JOIN Achievements a ON a.achievement_id = pa.achievement_id
LEFT JOIN (
    SELECT player_id, SUM(score) AS total_score
    FROM PlayerStats GROUP BY player_id
) s ON s.player_id = pa.player_id
WHERE COALESCE(s.total_score, 0) < a.points_needed;
