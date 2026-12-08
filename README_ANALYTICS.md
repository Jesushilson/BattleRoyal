# BattleRoyal — Database and Analytics

CSC 436 database/analytics contributor: Rodrigo Gomes

## Install these files

This update targets the existing `analytics` branch. Copy its contents into the root of your cloned BattleRoyal repository. It replaces the previously empty SQL files and analytics starter code, and adds SQL examples, tests, and the correctly spelled environment-name template. It does not replace app.py, database.py, simulation.py, or frontend files.

Ask the other teammates to review the schema and API contracts below before merging into main. The original CSC 436 game_project table and column names are preserved; the configured local database name is BattleRoyal to match the team's existing environment template.

## 1. Set up MySQL Workbench

Use MySQL Server 8.0.16 or newer with MySQL Workbench.

1. Connect to your local MySQL server.
2. Open and execute sql/schema.sql using File > Open SQL Script and the lightning bolt.
3. Refresh the Schemas panel and confirm that BattleRoyal has 11 tables.
4. Open and execute sql/seed.sql **once on a fresh, empty BattleRoyal database**. The seed uses explicit IDs from the original course data and must not be rerun against existing records. It does not drop or overwrite tables. If you see an error during seeding, stop and run ROLLBACK in the same connection before retrying or ask for help.
5. Run sql/verify.sql and compare actual_rows against expected_rows.
6. Open sql/analytics_queries.sql to execute individual dashboard SELECT statements.

The seed is fictional and includes 15 players, 5 modes, 5 maps, 10 skins, 8 items, 6 achievement definitions, 12 games, 104 participation rows, 24 purchases, 52 earned achievements and 10 variants.

## 2. Connect Flask

From the repository root in PowerShell:

```powershell
py -m venv venv
.\venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
Copy-Item .env.example .env
```

If PowerShell blocks activation, use `venv\Scripts\python.exe` in place of `python` for the remaining commands. If an existing .env file is already configured, do not overwrite it.

Edit .env so DB_USER and DB_PASSWORD match your local MySQL credentials. Leave DB_NAME=BattleRoyal if you used the provided SQL files. Never commit .env. The existing .env.exemple file is left unchanged for compatibility.

```powershell
python app.py
```

Open http://127.0.0.1:5000/api/overview to see the database totals as JSON. The main dashboard page and write/simulation endpoints are your teammates' responsibility.

## 3. Read-only API contract

An object is returned for overview and individual player details; the other endpoints return arrays directly. Numbers are JSON numbers, dates use YYYY-MM-DD, game times use HH:MM:SS, and purchase/achievement timestamps use YYYY-MM-DDTHH:MM:SS. No API includes passwords or player dates of birth. Invalid query parameters return HTTP 400, missing player or game details return 404, and MySQL errors return 503 with a generic error message.

| GET path | Optional query parameters | Purpose |
|---|---|---|
| /api/overview | none | Overall dashboard totals |
| /api/leaderboard | sort=score, kills, wins, win_rate; limit=10 | Ranked player stats |
| /api/players | limit=50 | Player stats and history counts |
| /api/players/1 | none | Individual player details |
| /api/players/1/matches | limit=50 | Individual match history |
| /api/matches | limit=50 | Recent games, modes, maps and participation totals |
| /api/matches/1/players | none | Recorded participants and results in a game |
| /api/purchases | player_id, limit=50 | Skin purchases |
| /api/achievements | none | Achievement definitions and completion counts |
| /api/player-achievements | player_id, limit=50 | Earned achievement history |
| /api/skins | none | Skin catalog, purchase counts and revenue |
| /api/modes | none | Game modes and match counts |
| /api/maps | none | Maps and match counts |
| /api/items | none | Item catalog |
| /api/variants | none | Cosmetic skin variants |

Limits must be integers from 1 to 100. Leaderboard sorting is limited to the four documented values. Win rate is a percentage from 0 to 100. A win is a recorded placement of 1. Average placement is null when a player has no recorded results. All totals use recorded players only; the seed does not include every participant in every match. Monetary values represent fictional currency.

Example response from /api/overview for the starter data:

```json
{
  "total_players": 15,
  "total_matches": 12,
  "total_participations": 104,
  "total_kills": 377,
  "total_score": 44100,
  "total_skins": 10,
  "total_purchases": 24,
  "total_revenue": 278,
  "total_achievements": 6,
  "total_achievements_earned": 52
}
```

Each leaderboard and player row contains player_id, username, matches_played, wins, total_kills, total_score, avg_kills, avg_placement, win_rate, purchase_count, total_spent, and achievements_earned. Leaderboard rows also have rank. For chart data, use /api/modes, /api/maps and /api/skins.

## 4. Simulation teammate: schema relationships

Use the existing column names rather than creating duplicate tables. Games is the match table.

- Players: player_id, username (unique), date_of_birth (optional).
- Games: game_id, mode_id (FK), map_id (FK), game_date, game_time, region.
- PlayerStats: composite primary key (player_id, game_id), kills, placement, score. Insert a Games record before inserting its PlayerStats rows. Placement must be positive.
- Purchases: purchase_id, player_id (FK), skin_id (FK), date_purchased (default current timestamp), price_paid (nonnegative decimal). The schema has no player balance or catalog price; agree on a simulated price policy before implementing purchasing.
- Achievements: achievement_id, name, description, points_needed.
- PlayerAchievements: composite primary key (player_id, achievement_id), date_earned (default current timestamp). Award only if total PlayerStats.score meets points_needed; the composite key prevents duplicate awards. The application should enforce score eligibility.
- Variants belongs to Skins through skin_id and is unique per skin and variant name.

Use parameterized INSERT queries, commit successful write transactions, and roll back on failure. PlayerStats, Purchases, Games and PlayerAchievements are the main tables that the simulations will populate. Foreign keys require existing matching IDs. Team-based match details are not separately modeled; the seed records individual player placements.

## 5. Run tests

Immediately after fresh seeding and before simulations or other edits:

```powershell
python -m unittest discover -s tests -v
```

The tests call the actual Flask endpoints against the locally configured MySQL database. They assert expected starter totals, ordering, empty player records, history and filters, bad requests, and JSON serialization. The tests do not modify database records.

Development validation: the SQL files were parsed as MySQL syntax. All 10 test cases passed using a compatibility-translated SQLite database populated with the seed data; the translated constraints also rejected duplicate and orphan inserts. A running MySQL Server was not available in the development environment, so execute the included tests on your local MySQL Server before merging.

## 6. Publish

In GitHub Desktop, confirm the current branch is analytics, review the changed files, commit with the message "Implement MySQL schema, seed data and analytics API", and push origin. Have your teammates review the schema and response formats before opening or merging a pull request to main.
