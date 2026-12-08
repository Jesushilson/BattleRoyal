"""Purchase, achievement, and match simulation checks that never write to the seeded database."""
import random
import unittest
from datetime import datetime
from decimal import Decimal
from unittest.mock import patch

import mysql.connector

from app import app
from backend.simulation import REGIONS, build_standings, match_score, validate_player_count


class FakeCursor:
    def __init__(self, mode, game_map, players, achievements, prior_scores=None, already=None):
        self.mode = mode
        self.game_map = game_map
        self.players = players
        self.achievements = achievements
        self.prior_scores = prior_scores or {}
        self.already = already or set()
        self.statements = []
        self.inserted_stats = []
        self.inserted_achievements = []
        self.lastrowid = 13
        self.closed = False
        self._sql = ""

    def execute(self, sql, params=None):
        self._sql = " ".join(sql.split())
        self.statements.append((self._sql, params))
        if self._sql.startswith("INSERT INTO PlayerStats"):
            self.inserted_stats.append(params)
        elif self._sql.startswith("INSERT INTO PlayerAchievements"):
            self.inserted_achievements.append(params)

    def fetchone(self):
        if "FROM GameModes" in self._sql:
            return self.mode
        if "FROM Maps" in self._sql:
            return self.game_map
        if "AS registered" in self._sql:
            return {"registered": len(self.players)}
        if "AS total_matches" in self._sql:
            return {"total_matches": 13}
        if "AS total_achievements_earned" in self._sql:
            return {"total_achievements_earned": 1}
        return None

    def fetchall(self):
        if "FROM Players" in self._sql:
            return list(self.players)
        if "SUM(score)" in self._sql:
            totals = dict(self.prior_scores)
            for player_id, _game_id, _kills, _placement, score in self.inserted_stats:
                totals[player_id] = totals.get(player_id, 0) + score
            return [
                {"player_id": player_id, "total_score": total}
                for player_id, total in totals.items()
            ]
        if "FROM Achievements" in self._sql:
            return list(self.achievements)
        if "FROM PlayerAchievements" in self._sql:
            return [
                {"player_id": player_id, "achievement_id": achievement_id}
                for player_id, achievement_id in self.already
            ]
        return []

    def close(self):
        self.closed = True


class FakeConnection:
    def __init__(self, cursor):
        self.cursor_obj = cursor
        self.committed = False
        self.rolled_back = False

    def cursor(self, dictionary=False):
        return self.cursor_obj

    def commit(self):
        self.committed = True

    def rollback(self):
        self.rolled_back = True

    def is_connected(self):
        return True

    def close(self):
        pass


class MatchRulesTests(unittest.TestCase):
    def test_score_matches_the_seed_formula(self):
        self.assertEqual(match_score(1, 5), 600)
        self.assertEqual(match_score(2, 2), 290)
        self.assertEqual(match_score(9, 0), 20)
        self.assertEqual(match_score(11, 3), 300)

    def test_solo_kills_equal_eliminations(self):
        players = [{"player_id": index, "username": f"P{index}"} for index in range(1, 5)]
        rows = build_standings(players, 1, random.Random(1))

        self.assertEqual([row["placement"] for row in rows], [1, 2, 3, 4])
        self.assertEqual(sum(row["kills"] for row in rows), 3)
        self.assertEqual(rows[-1]["kills"], 0)
        for row in rows:
            self.assertEqual(row["score"], match_score(row["placement"], row["kills"]))

    def test_squad_shares_placement(self):
        players = [{"player_id": index, "username": f"P{index}"} for index in range(1, 9)]
        rows = build_standings(players, 4, random.Random(2))

        self.assertEqual(sum(row["placement"] == 1 for row in rows), 4)
        self.assertEqual(sum(row["placement"] == 2 for row in rows), 4)
        self.assertEqual(sum(row["kills"] for row in rows), 4)
        self.assertTrue(all(row["kills"] == 0 for row in rows if row["placement"] == 2))

    def test_player_count_rules(self):
        self.assertEqual(
            validate_player_count(10, 4, 100, 16),
            "That mode needs a multiple of 4 players.",
        )
        self.assertEqual(
            validate_player_count(3, 4, 100, 16),
            "A match needs at least two full teams.",
        )
        self.assertEqual(
            validate_player_count(30, 1, 20, 40),
            "That mode allows at most 20 players.",
        )
        self.assertIsNone(validate_player_count(8, 4, 100, 16))


class MatchEndpointTests(unittest.TestCase):
    def setUp(self):
        self.client = app.test_client()

    def test_bad_mode_id_does_not_touch_the_database(self):
        with patch("backend.simulation.get_connection") as get_connection:
            response = self.client.post(
                "/api/simulate/match",
                json={"mode_id": "abc", "map_id": 1, "player_count": 4},
            )

        self.assertEqual(response.status_code, 400, response.get_data(as_text=True))
        self.assertEqual(response.get_json()["error"], "mode_id must be a positive integer.")
        get_connection.assert_not_called()

    def test_illegal_lobby_is_rejected_before_insert(self):
        cursor = FakeCursor(
            {"mode_id": 3, "mode_name": "Squad", "team_size": 4, "max_players": 100},
            {"map_id": 1, "map_name": "Emerald Island"},
            [{"player_id": index, "username": f"P{index}"} for index in range(1, 17)],
            [],
        )
        connection = FakeConnection(cursor)
        with patch("backend.simulation.get_connection", return_value=connection):
            response = self.client.post(
                "/api/simulate/match",
                json={"mode_id": 3, "map_id": 1, "player_count": 10},
            )

        self.assertEqual(response.status_code, 400, response.get_data(as_text=True))
        self.assertIn("multiple of 4", response.get_json()["error"])
        self.assertFalse(connection.committed)
        self.assertFalse(any(sql.startswith("INSERT") for sql, _params in cursor.statements))

    def test_match_saves_stats_and_new_achievements(self):
        players = [{"player_id": index, "username": f"P{index}"} for index in range(1, 5)]
        cursor = FakeCursor(
            {"mode_id": 1, "mode_name": "Solo", "team_size": 1, "max_players": 100},
            {"map_id": 1, "map_name": "Emerald Island"},
            players,
            [{"achievement_id": 1, "name": "Getting Started", "points_needed": 100}],
        )
        connection = FakeConnection(cursor)
        with patch("backend.simulation.get_connection", return_value=connection):
            response = self.client.post(
                "/api/simulate/match",
                json={"mode_id": 1, "map_id": 1, "player_count": 4},
            )

        self.assertEqual(response.status_code, 201, response.get_data(as_text=True))
        body = response.get_json()
        self.assertEqual(body["game"]["game_id"], 13)
        self.assertEqual(body["game"]["mode_name"], "Solo")
        self.assertEqual(body["game"]["map_name"], "Emerald Island")
        self.assertIn(body["game"]["region"], REGIONS)
        self.assertEqual(body["totals"], {
            "total_matches": 13,
            "total_achievements_earned": 1,
        })
        self.assertEqual(sorted(row["placement"] for row in body["standings"]), [1, 2, 3, 4])
        self.assertEqual(sum(row["kills"] for row in body["standings"]), 3)
        for row in body["standings"]:
            self.assertEqual(row["score"], match_score(row["placement"], row["kills"]))
            self.assertGreaterEqual(row["total_score"], row["score"])
        winner = next(row for row in body["standings"] if row["placement"] == 1)
        self.assertTrue(
            any(row["username"] == winner["username"] for row in body["achievements_earned"])
        )
        self.assertTrue(all(
            row["total_score"] >= row["points_needed"] for row in body["achievements_earned"]
        ))
        self.assertTrue(connection.committed)
        self.assertFalse(connection.rolled_back)
        self.assertTrue(cursor.closed)
        self.assertEqual(cursor.inserted_stats[0][1], 13)



class PurchaseCursor:
    def __init__(self, rows, lastrowid=25):
        self.rows = list(rows)
        self.statements = []
        self.lastrowid = lastrowid
        self.closed = False

    def execute(self, sql, params=None):
        self.statements.append((" ".join(sql.split()), params))

    def fetchone(self):
        if not self.rows:
            return None
        return self.rows.pop(0)

    def close(self):
        self.closed = True



class PurchaseSimulationTests(unittest.TestCase):
    def setUp(self):
        self.client = app.test_client()

    def post(self, body, rows, lastrowid=25):
        cursor = PurchaseCursor(rows, lastrowid=lastrowid)
        connection = FakeConnection(cursor)
        with patch("backend.simulation.get_connection", return_value=connection):
            response = self.client.post("/api/simulate/purchase", json=body)
        return response, cursor, connection

    def test_purchase_uses_latest_price(self):
        response, cursor, connection = self.post(
            {"player_id": 1, "skin_id": 1},
            [
                {"player_id": 1, "username": "NovaStrike"},
                {"skin_id": 1, "skin_name": "Red Knight", "rarity": "Epic"},
                {"price_paid": Decimal("12.00")},
                {"date_purchased": datetime(2026, 12, 8, 2, 54)},
            ],
        )

        self.assertEqual(response.status_code, 201, response.get_data(as_text=True))
        self.assertEqual(response.get_json(), {
            "purchase_id": 25,
            "player_id": 1,
            "username": "NovaStrike",
            "skin_id": 1,
            "skin_name": "Red Knight",
            "price_paid": 12,
            "date_purchased": "2026-12-08T02:54:00",
        })
        self.assertTrue(connection.committed)
        self.assertFalse(connection.rolled_back)
        self.assertTrue(cursor.closed)
        insert_sql, insert_params = cursor.statements[3]
        self.assertIn("INSERT INTO Purchases", insert_sql)
        self.assertEqual(insert_params, (1, 1, Decimal("12.00")))

    def test_form_values_and_unsold_skin_price(self):
        response, cursor, connection = self.post(
            {"player_id": "2", "skin_id": "random"},
            [
                {"player_id": 2, "username": "Ghost"},
                {"skin_id": 10, "skin_name": "Training Recruit", "rarity": "Common"},
                None,
                {"date_purchased": datetime(2026, 12, 8, 3, 0)},
            ],
            lastrowid=26,
        )

        self.assertEqual(response.status_code, 201, response.get_data(as_text=True))
        body = response.get_json()
        self.assertEqual(body["price_paid"], 3)
        self.assertEqual(body["skin_name"], "Training Recruit")
        self.assertIn("ORDER BY RAND()", cursor.statements[1][0])
        self.assertEqual(cursor.statements[3][1], (2, 10, Decimal("3.00")))
        self.assertTrue(connection.committed)

    def test_bad_id_does_not_touch_the_database(self):
        with patch("backend.simulation.get_connection") as get_connection:
            response = self.client.post(
                "/api/simulate/purchase",
                json={"player_id": "abc", "skin_id": 1},
            )

        self.assertEqual(response.status_code, 400, response.get_data(as_text=True))
        self.assertEqual(response.get_json()["error"], "player_id must be a positive integer.")
        get_connection.assert_not_called()

    def test_missing_player(self):
        response, cursor, connection = self.post({"player_id": 99, "skin_id": 1}, [None])

        self.assertEqual(response.status_code, 404, response.get_data(as_text=True))
        self.assertEqual(response.get_json()["error"], "Player not found.")
        self.assertFalse(connection.committed)
        self.assertEqual(len(cursor.statements), 1)



class AchievementCursor:
    def __init__(self, rows, raise_on_insert=False):
        self.rows = list(rows)
        self.statements = []
        self.closed = False
        self.raise_on_insert = raise_on_insert

    def execute(self, sql, params=None):
        statement = " ".join(sql.split())
        self.statements.append((statement, params))
        if self.raise_on_insert and statement.startswith("INSERT INTO PlayerAchievements"):
            error = mysql.connector.IntegrityError("Duplicate entry")
            error.errno = 1062
            raise error

    def fetchone(self):
        if not self.rows:
            return None
        return self.rows.pop(0)

    def close(self):
        self.closed = True



class AchievementGrantTests(unittest.TestCase):
    def setUp(self):
        self.client = app.test_client()

    def post(self, body, rows, raise_on_insert=False):
        cursor = AchievementCursor(rows, raise_on_insert=raise_on_insert)
        connection = FakeConnection(cursor)
        with patch("backend.simulation.get_connection", return_value=connection):
            response = self.client.post("/api/simulate/achievement", json=body)
        return response, cursor, connection

    def test_grant_inserts_the_selected_achievement(self):
        response, cursor, connection = self.post(
            {"player_id": 1, "achievement_id": 6},
            [
                {"player_id": 1, "username": "NovaStrike"},
                {"achievement_id": 6, "name": "Legend", "points_needed": 10000},
                None,
                {"date_earned": datetime(2026, 12, 8, 2, 54)},
            ],
        )

        self.assertEqual(response.status_code, 201, response.get_data(as_text=True))
        self.assertEqual(response.get_json(), {
            "player_id": 1,
            "username": "NovaStrike",
            "achievement_id": 6,
            "name": "Legend",
            "points_needed": 10000,
            "date_earned": "2026-12-08T02:54:00",
        })
        self.assertTrue(connection.committed)
        self.assertFalse(connection.rolled_back)
        self.assertTrue(cursor.closed)
        insert_sql, insert_params = cursor.statements[3]
        self.assertIn("INSERT INTO PlayerAchievements", insert_sql)
        self.assertEqual(insert_params, (1, 6))

    def test_random_player(self):
        response, cursor, connection = self.post(
            {"player_id": "random", "achievement_id": "6"},
            [
                {"player_id": 4, "username": "Ghost"},
                {"achievement_id": 6, "name": "Legend", "points_needed": 10000},
                None,
                {"date_earned": datetime(2026, 12, 8, 3, 0)},
            ],
        )

        self.assertEqual(response.status_code, 201, response.get_data(as_text=True))
        body = response.get_json()
        self.assertEqual(body["username"], "Ghost")
        self.assertEqual(body["player_id"], 4)
        self.assertIn("ORDER BY RAND()", cursor.statements[0][0])
        self.assertEqual(cursor.statements[3][1], (4, 6))
        self.assertTrue(connection.committed)

    def test_duplicate_is_rejected(self):
        response, cursor, connection = self.post(
            {"player_id": 1, "achievement_id": 1},
            [
                {"player_id": 1, "username": "NovaStrike"},
                {"achievement_id": 1, "name": "Getting Started", "points_needed": 100},
                {"player_id": 1, "achievement_id": 1},
            ],
        )

        self.assertEqual(response.status_code, 409, response.get_data(as_text=True))
        self.assertEqual(
            response.get_json()["error"],
            "That player already has this achievement.",
        )
        self.assertFalse(connection.committed)
        self.assertFalse(any(sql.startswith("INSERT") for sql, _params in cursor.statements))

    def test_duplicate_key_is_rejected(self):
        response, cursor, connection = self.post(
            {"player_id": 1, "achievement_id": 1},
            [
                {"player_id": 1, "username": "NovaStrike"},
                {"achievement_id": 1, "name": "Getting Started", "points_needed": 100},
                None,
            ],
            raise_on_insert=True,
        )

        self.assertEqual(response.status_code, 409, response.get_data(as_text=True))
        self.assertEqual(
            response.get_json()["error"],
            "That player already has this achievement.",
        )
        self.assertFalse(connection.committed)
        self.assertTrue(connection.rolled_back)

    def test_missing_achievement(self):
        response, cursor, connection = self.post(
            {"player_id": 1, "achievement_id": 99},
            [
                {"player_id": 1, "username": "NovaStrike"},
                None,
            ],
        )

        self.assertEqual(response.status_code, 404, response.get_data(as_text=True))
        self.assertEqual(response.get_json()["error"], "Achievement not found.")
        self.assertFalse(connection.committed)
        self.assertFalse(any(sql.startswith("INSERT") for sql, _params in cursor.statements))

    def test_bad_id_does_not_touch_the_database(self):
        with patch("backend.simulation.get_connection") as get_connection:
            response = self.client.post(
                "/api/simulate/achievement",
                json={"player_id": 1, "achievement_id": "abc"},
            )

        self.assertEqual(response.status_code, 400, response.get_data(as_text=True))
        self.assertEqual(
            response.get_json()["error"],
            "achievement_id must be a positive integer.",
        )
        get_connection.assert_not_called()



if __name__ == "__main__":
    unittest.main()
