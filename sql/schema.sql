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
