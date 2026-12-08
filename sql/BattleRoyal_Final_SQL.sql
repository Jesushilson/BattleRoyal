-- BattleRoyal | CSC 436 Database Systems
-- Consolidated SQL for the database and analytics portion of the semester project.
-- Contains schema (DDL), sample data (DML), indexes, views, analytics and validation,
-- plus a commented DCL example for creating a local application account.
--
-- IMPORTANT: Execute the entire script ONLY against a fresh, empty local BattleRoyal
-- database. The seed uses fixed IDs and indexes are created only once.
-- For an existing populated database, run individual SELECT/SHOW statements instead.
-- No DROP statements or credentials are included. The DCL example is intentionally
-- commented because each teammate must choose their own local credentials.
-- The team's separate application/simulation source code may include extra SQL.


-- ======================================================================
-- 1 | DDL: DATABASE AND TABLES
-- ======================================================================

-- BattleRoyal dashboard database (MySQL 8.0+).
-- Based on the CSC 436 game_project schema; preserves original table/column names.
-- Run this before seed.sql. Does not drop existing data.
CREATE DATABASE IF NOT EXISTS BattleRoyal
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE BattleRoyal;

CREATE TABLE IF NOT EXISTS Players (
    player_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(50) NOT NULL UNIQUE,
    date_of_birth DATE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS GameModes (
    mode_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    mode_name VARCHAR(50) NOT NULL UNIQUE,
    description TEXT,
    team_size INT UNSIGNED NOT NULL,
    max_players INT UNSIGNED NOT NULL,
    difficulty VARCHAR(30),
    CONSTRAINT chk_mode_sizes CHECK (team_size > 0 AND max_players >= team_size)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS Maps (
    map_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    map_name VARCHAR(100) NOT NULL UNIQUE,
    size VARCHAR(50)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS Skins (
    skin_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    skin_name VARCHAR(100) NOT NULL UNIQUE,
    rarity VARCHAR(30) NOT NULL
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS Items (
    item_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    item_type ENUM('Weapon', 'Consumable') NOT NULL,
    rarity VARCHAR(30) NOT NULL,
    description TEXT,
    ammo_type VARCHAR(50),
    weapon_type VARCHAR(50),
    damage INT UNSIGNED,
    magazine_size INT UNSIGNED,
    reload_time DECIMAL(6,2) UNSIGNED,
    fire_rate DECIMAL(6,2) UNSIGNED,
    health_restored INT UNSIGNED,
    shield_restored INT UNSIGNED,
    use_time DECIMAL(6,2) UNSIGNED
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS Achievements (
    achievement_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE,
    description TEXT,
    points_needed INT UNSIGNED NOT NULL DEFAULT 0
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS Games (
    game_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    mode_id INT UNSIGNED NOT NULL,
    map_id INT UNSIGNED NOT NULL,
    game_date DATE NOT NULL,
    game_time TIME NOT NULL,
    region VARCHAR(50) NOT NULL,
    CONSTRAINT fk_games_mode
        FOREIGN KEY (mode_id) REFERENCES GameModes(mode_id),
    CONSTRAINT fk_games_map
        FOREIGN KEY (map_id) REFERENCES Maps(map_id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS PlayerStats (
    player_id INT UNSIGNED NOT NULL,
    game_id INT UNSIGNED NOT NULL,
    kills INT UNSIGNED NOT NULL DEFAULT 0,
    placement INT UNSIGNED NOT NULL,
    score INT UNSIGNED NOT NULL DEFAULT 0,
    PRIMARY KEY (player_id, game_id),
    CONSTRAINT chk_stats_placement CHECK (placement >= 1),
    CONSTRAINT fk_stats_player
        FOREIGN KEY (player_id) REFERENCES Players(player_id),
    CONSTRAINT fk_stats_game
        FOREIGN KEY (game_id) REFERENCES Games(game_id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS Purchases (
    purchase_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    player_id INT UNSIGNED NOT NULL,
    skin_id INT UNSIGNED NOT NULL,
    date_purchased DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    price_paid DECIMAL(10,2) UNSIGNED NOT NULL,
    CONSTRAINT fk_purchases_player
        FOREIGN KEY (player_id) REFERENCES Players(player_id),
    CONSTRAINT fk_purchases_skin
        FOREIGN KEY (skin_id) REFERENCES Skins(skin_id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS PlayerAchievements (
    player_id INT UNSIGNED NOT NULL,
    achievement_id INT UNSIGNED NOT NULL,
    date_earned DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (player_id, achievement_id),
    CONSTRAINT fk_player_achievements_player
        FOREIGN KEY (player_id) REFERENCES Players(player_id),
    CONSTRAINT fk_player_achievements_achievement
        FOREIGN KEY (achievement_id) REFERENCES Achievements(achievement_id)
) ENGINE=InnoDB;

-- Variants was referenced by the original seed file but not defined in its schema.
CREATE TABLE IF NOT EXISTS Variants (
    variant_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    skin_id INT UNSIGNED NOT NULL,
    variant_name VARCHAR(100) NOT NULL,
    head VARCHAR(100),
    torso VARCHAR(100),
    shoes VARCHAR(100),
    UNIQUE KEY uq_variant_skin_name (skin_id, variant_name),
    CONSTRAINT fk_variants_skin
        FOREIGN KEY (skin_id) REFERENCES Skins(skin_id)
) ENGINE=InnoDB;

-- ======================================================================
-- 2 | DML: SAMPLE DATA INSERTS
-- ======================================================================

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

-- ======================================================================
-- 3 | COMPOSITE INDEXES AND INDEX VERIFICATION
-- ======================================================================

-- Composite index supporting recent match history.
CREATE INDEX idx_games_date_time ON Games (game_date, game_time);

-- Composite index supporting the purchase history for a particular player.
CREATE INDEX idx_purchases_player_date ON Purchases (player_id, date_purchased);

-- Display the existing and newly created indexes.
SHOW INDEX FROM Games;
SHOW INDEX FROM Purchases;

-- ======================================================================
-- 4 | REUSABLE VIEWS AND VIEW DEMONSTRATIONS
-- ======================================================================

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

-- ======================================================================
-- 5 | LIVE PRESENTATION QUERIES
-- ======================================================================

-- 1. Total registered players.
SELECT COUNT(*) AS total_players FROM Players;

-- 2. Total matches played.
SELECT COUNT(*) AS total_matches FROM Games;

-- 3. Total revenue from skin purchases (fictional currency).
SELECT COALESCE(SUM(price_paid), 0) AS total_revenue FROM Purchases;

-- 4. Achievements earned by each player (including players with zero awards).
SELECT p.player_id, p.username,
       COUNT(pa.achievement_id) AS total_achievements
FROM Players p
LEFT JOIN PlayerAchievements pa ON p.player_id = pa.player_id
GROUP BY p.player_id, p.username
ORDER BY total_achievements DESC, p.username;

-- 5. Player leaderboard, ranked by first-place finishes.
SELECT p.player_id, p.username,
       COUNT(ps.game_id) AS matches_played,
       SUM(CASE WHEN ps.placement = 1 THEN 1 ELSE 0 END) AS total_wins
FROM Players p
LEFT JOIN PlayerStats ps ON p.player_id = ps.player_id
GROUP BY p.player_id, p.username
ORDER BY total_wins DESC, matches_played DESC, p.username;

-- 6. Most popular skins by purchase count, including unpurchased skins.
SELECT s.skin_id, s.skin_name, s.rarity,
       COUNT(p.purchase_id) AS times_purchased
FROM Skins s
LEFT JOIN Purchases p ON s.skin_id = p.skin_id
GROUP BY s.skin_id, s.skin_name, s.rarity
ORDER BY times_purchased DESC, s.skin_name;

-- 7. Most popular game modes by number of matches.
SELECT gm.mode_id, gm.mode_name,
       COUNT(g.game_id) AS total_matches
FROM GameModes gm
LEFT JOIN Games g ON gm.mode_id = g.mode_id
GROUP BY gm.mode_id, gm.mode_name
ORDER BY total_matches DESC, gm.mode_name;

-- ======================================================================
-- 6 | DASHBOARD ANALYTICS QUERIES
-- ======================================================================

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

-- ======================================================================
-- 7 | DATA AND CONSTRAINT VERIFICATION
-- ======================================================================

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

-- ======================================================================
-- 8 | DATABASE ACCESS CONTROL (DCL)
-- ======================================================================

-- DCL: example of least-privilege access for the local Flask application.
-- These are the commands used during local setup. Run only if needed as
-- a MySQL administrator. Choose your own password; never commit the password.
-- CREATE USER 'battleroyal_app'@'localhost' IDENTIFIED BY 'REPLACE_LOCALLY';
-- GRANT SELECT, INSERT, UPDATE, DELETE ON BattleRoyal.*
-- TO 'battleroyal_app'@'localhost';
-- SHOW GRANTS FOR 'battleroyal_app'@'localhost';
