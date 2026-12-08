-- Fictional starter data from the original CSC 436 project.
-- Run once on a fresh BattleRoyal database, after schema.sql.
-- Explicit IDs preserve the original relationships; do not rerun over live data.
USE BattleRoyal;
START TRANSACTION;

-- 15 fictional players; 
INSERT INTO Players (player_id, username, date_of_birth)
VALUES
    (1, 'JayG', '1998-02-02'),
    (2, 'ShadowFox', '1999-03-03'),
    (3, 'NovaStrike', '2000-04-04'),
    (4, 'PixelKnight', '2001-05-05'),
    (5, 'StormRunner', '2002-06-06'),
    (6, 'LunaByte', '2003-07-07'),
    (7, 'GhostArrow', '2004-08-08'),
    (8, 'BlazeWolf', '1997-09-09'),
    (9, 'FrostMage', '1998-10-10'),
    (10, 'EchoPulse', '1999-11-11'),
    (11, 'SolarFlare', '2000-12-12'),
    (12, 'CyberHawk', '2001-01-13'),
    (13, 'RookieRay', '2002-02-14'),
    (14, 'QuietComet', '2003-03-15'),
    (15, 'NewPlayer', '2004-04-16');

-- 5 modes.
INSERT INTO GameModes (mode_id, mode_name, description, team_size, max_players, difficulty)
VALUES
    (1, 'Solo', 'Every player competes individually.', 1, 100, 'Normal'),
    (2, 'Duo', 'Players compete in teams of two.', 2, 100, 'Normal'),
    (3, 'Squad', 'Players compete in teams of four.', 4, 100, 'Normal'),
    (4, 'Ranked Solo', 'Competitive individual matches.', 1, 100, 'Hard'),
    (5, 'Practice', 'Small individual training matches.', 1, 20, 'Easy');

-- 5 maps.
INSERT INTO Maps (map_id, map_name, size)
VALUES
    (1, 'Emerald Island', 'Large'),
    (2, 'Desert Outpost', 'Medium'),
    (3, 'Frozen Valley', 'Large'),
    (4, 'Neon City', 'Medium'),
    (5, 'Training Grounds', 'Small');

-- 10 skins; skins 9 and 10 have no purchases.
INSERT INTO Skins (skin_id, skin_name, rarity)
VALUES
    (1, 'Red Knight', 'Epic'),
    (2, 'Shadow Ninja', 'Rare'),
    (3, 'Galaxy Ranger', 'Legendary'),
    (4, 'Arctic Scout', 'Rare'),
    (5, 'Desert Raider', 'Uncommon'),
    (6, 'Neon Samurai', 'Epic'),
    (7, 'Forest Guardian', 'Rare'),
    (8, 'Cyber Pilot', 'Epic'),
    (9, 'Solar Champion', 'Legendary'),
    (10, 'Training Recruit', 'Common');

-- 6 achievements based on cumulative PlayerStats.score; Legend remains unearned.
INSERT INTO Achievements (achievement_id, name, description, points_needed)
VALUES
    (1, 'Getting Started', 'Earn 100 total match score.', 100),
    (2, 'Rising Star', 'Earn 500 total match score.', 500),
    (3, 'Seasoned Player', 'Earn 1000 total match score.', 1000),
    (4, 'Elite Competitor', 'Earn 2000 total match score.', 2000),
    (5, 'Champion', 'Earn 5000 total match score.', 5000),
    (6, 'Legend', 'Earn 10000 total match score.', 10000);

-- 12 matches; recorded statistics cover selected accounts, not every match participant.
INSERT INTO Games (game_id, mode_id, map_id, game_date, game_time, region)
VALUES
    (1, 1, 1, '2026-10-01', '13:00:00', 'NA-West'),
    (2, 2, 2, '2026-10-02', '14:00:00', 'Europe'),
    (3, 3, 3, '2026-10-03', '15:00:00', 'NA-East'),
    (4, 4, 4, '2026-10-04', '16:00:00', 'NA-West'),
    (5, 5, 5, '2026-10-05', '17:00:00', 'Europe'),
    (6, 1, 1, '2026-10-06', '18:00:00', 'NA-East'),
    (7, 2, 2, '2026-10-07', '19:00:00', 'NA-West'),
    (8, 3, 3, '2026-10-08', '12:00:00', 'Europe'),
    (9, 4, 4, '2026-10-09', '13:00:00', 'NA-East'),
    (10, 5, 5, '2026-10-10', '14:00:00', 'NA-West'),
    (11, 1, 1, '2026-10-11', '15:00:00', 'Europe'),
    (12, 2, 2, '2026-10-12', '16:00:00', 'NA-East');

-- Match participation and performance; one row per player per game.
INSERT INTO PlayerStats (player_id, game_id, kills, placement, score)
VALUES
    (1, 1, 5, 1, 600),
    (3, 1, 2, 2, 290),
    (4, 1, 5, 3, 580),
    (6, 1, 2, 4, 270),
    (7, 1, 5, 5, 560),
    (9, 1, 2, 6, 250),
    (10, 1, 5, 7, 540),
    (12, 1, 2, 8, 230),
    (13, 1, 5, 9, 520),
    (2, 2, 1, 1, 200),
    (3, 2, 4, 2, 490),
    (5, 2, 1, 3, 180),
    (6, 2, 4, 4, 470),
    (8, 2, 1, 5, 160),
    (9, 2, 4, 6, 450),
    (11, 2, 1, 7, 140),
    (12, 2, 4, 8, 430),
    (1, 3, 0, 1, 100),
    (2, 3, 3, 2, 390),
    (4, 3, 0, 3, 80),
    (5, 3, 3, 4, 370),
    (7, 3, 0, 5, 60),
    (8, 3, 3, 6, 350),
    (10, 3, 0, 7, 40),
    (11, 3, 3, 8, 330),
    (13, 3, 0, 9, 20),
    (1, 4, 2, 1, 300),
    (3, 4, 8, 2, 890),
    (4, 4, 2, 3, 280),
    (6, 4, 8, 4, 870),
    (7, 4, 2, 5, 260),
    (9, 4, 8, 6, 850),
    (10, 4, 2, 7, 240),
    (12, 4, 8, 8, 830),
    (13, 4, 2, 9, 220),
    (2, 5, 7, 1, 800),
    (3, 5, 1, 2, 190),
    (5, 5, 7, 3, 780),
    (6, 5, 1, 4, 170),
    (8, 5, 7, 5, 760),
    (9, 5, 1, 6, 150),
    (11, 5, 7, 7, 740),
    (12, 5, 1, 8, 130),
    (1, 6, 6, 1, 700),
    (2, 6, 0, 2, 90),
    (4, 6, 6, 3, 680),
    (5, 6, 0, 4, 70),
    (7, 6, 6, 5, 660),
    (8, 6, 0, 6, 50),
    (10, 6, 6, 7, 640),
    (11, 6, 0, 8, 30),
    (13, 6, 6, 9, 620),
    (1, 7, 8, 1, 900),
    (3, 7, 5, 2, 590),
    (4, 7, 8, 3, 880),
    (6, 7, 5, 4, 570),
    (7, 7, 8, 5, 860),
    (9, 7, 5, 6, 550),
    (10, 7, 8, 7, 840),
    (12, 7, 5, 8, 530),
    (13, 7, 8, 9, 820),
    (2, 8, 4, 1, 500),
    (3, 8, 7, 2, 790),
    (5, 8, 4, 3, 480),
    (6, 8, 7, 4, 770),
    (8, 8, 4, 5, 460),
    (9, 8, 7, 6, 750),
    (11, 8, 4, 7, 440),
    (12, 8, 7, 8, 730),
    (1, 9, 3, 1, 400),
    (2, 9, 6, 2, 690),
    (4, 9, 3, 3, 380),
    (5, 9, 6, 4, 670),
    (7, 9, 3, 5, 360),
    (8, 9, 6, 6, 650),
    (10, 9, 3, 7, 340),
    (11, 9, 6, 8, 630),
    (13, 9, 3, 9, 320),
    (1, 10, 5, 1, 600),
    (3, 10, 2, 2, 290),
    (4, 10, 5, 3, 580),
    (6, 10, 2, 4, 270),
    (7, 10, 5, 5, 560),
    (9, 10, 2, 6, 250),
    (10, 10, 5, 7, 540),
    (12, 10, 2, 8, 230),
    (13, 10, 5, 9, 520),
    (2, 11, 1, 1, 200),
    (3, 11, 4, 2, 490),
    (5, 11, 1, 3, 180),
    (6, 11, 4, 4, 470),
    (8, 11, 1, 5, 160),
    (9, 11, 4, 6, 450),
    (11, 11, 1, 7, 140),
    (12, 11, 4, 8, 430),
    (1, 12, 0, 1, 100),
    (2, 12, 3, 2, 390),
    (4, 12, 0, 3, 80),
    (5, 12, 3, 4, 370),
    (7, 12, 0, 5, 60),
    (8, 12, 3, 6, 350),
    (10, 12, 0, 7, 40),
    (11, 12, 3, 8, 330),
    (13, 12, 0, 9, 20);

-- 24 purchases; players 11 through 15 have no purchases. Prices are fictional currency amounts.
INSERT INTO Purchases (purchase_id, player_id, skin_id, date_purchased, price_paid)
VALUES
    (1, 1, 1, '2026-10-01 15:30:00', 12.00),
    (2, 2, 2, '2026-10-02 15:30:00', 8.00),
    (3, 3, 3, '2026-10-03 15:30:00', 20.00),
    (4, 4, 4, '2026-10-04 15:30:00', 8.00),
    (5, 5, 5, '2026-10-05 15:30:00', 5.00),
    (6, 6, 6, '2026-10-06 15:30:00', 15.00),
    (7, 7, 7, '2026-10-07 15:30:00', 8.00),
    (8, 8, 8, '2026-10-08 15:30:00', 15.00),
    (9, 9, 1, '2026-10-09 15:30:00', 12.00),
    (10, 10, 2, '2026-10-10 15:30:00', 8.00),
    (11, 1, 2, '2026-10-11 15:30:00', 8.00),
    (12, 2, 3, '2026-10-12 15:30:00', 20.00),
    (13, 3, 4, '2026-10-13 15:30:00', 8.00),
    (14, 4, 5, '2026-10-14 15:30:00', 5.00),
    (15, 5, 6, '2026-10-15 15:30:00', 15.00),
    (16, 6, 7, '2026-10-16 15:30:00', 8.00),
    (17, 7, 8, '2026-10-17 15:30:00', 15.00),
    (18, 8, 1, '2026-10-18 15:30:00', 12.00),
    (19, 9, 2, '2026-10-19 15:30:00', 8.00),
    (20, 10, 3, '2026-10-20 15:30:00', 20.00),
    (21, 1, 3, '2026-10-01 15:30:00', 20.00),
    (22, 2, 4, '2026-10-02 15:30:00', 8.00),
    (23, 3, 5, '2026-10-03 15:30:00', 5.00),
    (24, 4, 6, '2026-10-04 15:30:00', 15.00);

-- Awards match the cumulative score thresholds; players 14 and 15 have none.
INSERT INTO PlayerAchievements (player_id, achievement_id, date_earned)
VALUES
    (1, 1, '2026-10-01 23:00:00'),
    (1, 2, '2026-10-01 23:00:00'),
    (1, 3, '2026-10-04 23:00:00'),
    (1, 4, '2026-10-07 23:00:00'),
    (2, 1, '2026-10-02 23:00:00'),
    (2, 2, '2026-10-03 23:00:00'),
    (2, 3, '2026-10-05 23:00:00'),
    (2, 4, '2026-10-09 23:00:00'),
    (3, 1, '2026-10-01 23:00:00'),
    (3, 2, '2026-10-02 23:00:00'),
    (3, 3, '2026-10-04 23:00:00'),
    (3, 4, '2026-10-07 23:00:00'),
    (4, 1, '2026-10-01 23:00:00'),
    (4, 2, '2026-10-01 23:00:00'),
    (4, 3, '2026-10-06 23:00:00'),
    (4, 4, '2026-10-07 23:00:00'),
    (5, 1, '2026-10-02 23:00:00'),
    (5, 2, '2026-10-03 23:00:00'),
    (5, 3, '2026-10-05 23:00:00'),
    (5, 4, '2026-10-09 23:00:00'),
    (6, 1, '2026-10-01 23:00:00'),
    (6, 2, '2026-10-02 23:00:00'),
    (6, 3, '2026-10-04 23:00:00'),
    (6, 4, '2026-10-07 23:00:00'),
    (7, 1, '2026-10-01 23:00:00'),
    (7, 2, '2026-10-01 23:00:00'),
    (7, 3, '2026-10-06 23:00:00'),
    (7, 4, '2026-10-07 23:00:00'),
    (8, 1, '2026-10-02 23:00:00'),
    (8, 2, '2026-10-03 23:00:00'),
    (8, 3, '2026-10-05 23:00:00'),
    (8, 4, '2026-10-09 23:00:00'),
    (9, 1, '2026-10-01 23:00:00'),
    (9, 2, '2026-10-02 23:00:00'),
    (9, 3, '2026-10-04 23:00:00'),
    (9, 4, '2026-10-07 23:00:00'),
    (10, 1, '2026-10-01 23:00:00'),
    (10, 2, '2026-10-01 23:00:00'),
    (10, 3, '2026-10-06 23:00:00'),
    (10, 4, '2026-10-07 23:00:00'),
    (11, 1, '2026-10-02 23:00:00'),
    (11, 2, '2026-10-05 23:00:00'),
    (11, 3, '2026-10-05 23:00:00'),
    (11, 4, '2026-10-09 23:00:00'),
    (12, 1, '2026-10-01 23:00:00'),
    (12, 2, '2026-10-02 23:00:00'),
    (12, 3, '2026-10-04 23:00:00'),
    (12, 4, '2026-10-07 23:00:00'),
    (13, 1, '2026-10-01 23:00:00'),
    (13, 2, '2026-10-01 23:00:00'),
    (13, 3, '2026-10-06 23:00:00'),
    (13, 4, '2026-10-07 23:00:00');


-- 10 cosmetic variants.
INSERT INTO Variants (skin_id, variant_name, head, torso, shoes)
VALUES
    (1, 'Classic Red', 'Red Helmet', 'Red Armor', 'Red Boots'),
    (1, 'Dark Knight', 'Black Helmet', 'Black Armor', 'Black Boots'),
    (2, 'Midnight', 'Black Hood', 'Ninja Robe', 'Silent Boots'),
    (2, 'Crimson', 'Red Hood', 'Crimson Robe', 'Red Boots'),
    (3, 'Cosmic', 'Galaxy Helmet', 'Star Suit', 'Space Boots'),
    (4, 'Snow Camo', 'White Beanie', 'Winter Jacket', 'Snow Boots'),
    (5, 'Sandstorm', 'Desert Scarf', 'Tan Vest', 'Desert Boots'),
    (6, 'Neon Pink', 'Pink Visor', 'Neon Armor', 'Glowing Boots'),
    (7, 'Woodland', 'Leaf Crown', 'Forest Tunic', 'Leather Boots'),
    (8, 'Chrome', 'Pilot Helmet', 'Chrome Jacket', 'Metal Boots');

-- Sample items (original schema defined Items but did not populate it).
INSERT INTO Items (item_id, name, item_type, rarity, description,
                   ammo_type, weapon_type, damage, magazine_size, reload_time, fire_rate)
VALUES
    (1, 'Ranger Rifle', 'Weapon', 'Rare', 'Balanced assault rifle.', 'Medium', 'Rifle', 32, 30, 2.40, 5.50),
    (2, 'Scatter Blaster', 'Weapon', 'Epic', 'Close range shotgun.', 'Shells', 'Shotgun', 90, 5, 4.00, 0.85),
    (3, 'Longshot', 'Weapon', 'Legendary', 'Long range precision rifle.', 'Heavy', 'Sniper', 110, 3, 3.20, 0.65),
    (4, 'Sidearm', 'Weapon', 'Common', 'Light backup pistol.', 'Light', 'Pistol', 22, 15, 1.50, 4.00);

INSERT INTO Items (item_id, name, item_type, rarity, description,
                   health_restored, shield_restored, use_time)
VALUES
    (5, 'Med Kit', 'Consumable', 'Uncommon', 'Restores health.', 100, 0, 10.00),
    (6, 'Shield Potion', 'Consumable', 'Rare', 'Restores shield.', 0, 50, 5.00),
    (7, 'Bandage', 'Consumable', 'Common', 'Restores a small amount of health.', 15, 0, 3.00),
    (8, 'Energy Drink', 'Consumable', 'Epic', 'Restores health and shield.', 25, 25, 4.00);

COMMIT;
