USE BattleRoyal;

-- Improves retrieval of matches by date and time.
CREATE INDEX idx_games_date_time
ON Games (game_date, game_time);

-- Improves retrieval of a player's purchase history.
CREATE INDEX idx_purchases_player_date
ON Purchases (player_id, date_purchased);

-- Displays the indexes associated with each table.
SHOW INDEX FROM Games;
SHOW INDEX FROM Purchases;