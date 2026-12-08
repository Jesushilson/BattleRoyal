"""Read-only integration checks for a freshly seeded local MySQL database.

Run from the repository root after installing requirements and configuring .env:
    python -m unittest discover -s tests -v
These assertions use the exact starter dataset. Run before simulating changes.
"""
import unittest
from datetime import date, datetime, timedelta
from decimal import Decimal
from unittest.mock import patch

from mysql.connector import Error
from app import app
from backend.analytics import _json_value


class AnalyticsIntegrationTests(unittest.TestCase):
    def setUp(self):
        self.client = app.test_client()

    def get(self, url, expected_status=200):
        response = self.client.get("/api" + url)
        self.assertEqual(response.status_code, expected_status, response.get_data(as_text=True))
        return response.get_json()

    def test_overview(self):
        self.assertEqual(self.get("/overview"), {
            "total_players": 15, "total_matches": 12, "total_participations": 104,
            "total_kills": 377, "total_score": 44100, "total_skins": 10,
            "total_purchases": 24, "total_revenue": 278,
            "total_achievements": 6, "total_achievements_earned": 52,
        })

    def test_leaderboard_and_sorting(self):
        rows = self.get("/leaderboard?limit=3")
        self.assertEqual([row["rank"] for row in rows], [1, 2, 3])
        self.assertEqual((rows[0]["username"], rows[0]["total_score"]), ("NovaStrike", 4020))
        for option, column in [("kills", "total_kills"), ("wins", "wins"), ("win_rate", "win_rate")]:
            rows = self.get(f"/leaderboard?sort={option}&limit=15")
            values = [row[column] for row in rows]
            self.assertEqual(values, sorted(values, reverse=True))

    def test_players_include_no_activity(self):
        rows = self.get("/players")
        self.assertEqual(len(rows), 15)
        player = self.get("/players/15")
        self.assertEqual(player["username"], "NewPlayer")
        for key in ("matches_played", "wins", "total_kills", "total_score",
                    "purchase_count", "total_spent", "achievements_earned", "win_rate"):
            self.assertEqual(player[key], 0)
        self.assertIsNone(player["avg_placement"])
        self.assertEqual(self.get("/players/15/matches"), [])
        self.get("/players/999999", 404)
        self.get("/players/999999/matches", 404)

    def test_aggregates_do_not_double_count(self):
        rows = self.get("/players")
        self.assertEqual(sum(p["matches_played"] for p in rows), 104)
        self.assertEqual(sum(p["total_kills"] for p in rows), 377)
        self.assertEqual(sum(p["total_score"] for p in rows), 44100)
        self.assertEqual(sum(p["purchase_count"] for p in rows), 24)
        self.assertEqual(sum(p["total_spent"] for p in rows), 278)
        self.assertEqual(sum(p["achievements_earned"] for p in rows), 52)
        p = self.get("/players/1")
        self.assertEqual((p["matches_played"], p["wins"], p["total_score"], p["total_spent"]), (8, 8, 3700, 40))

    def test_match_history(self):
        rows = self.get("/matches")
        self.assertEqual(len(rows), 12)
        self.assertEqual(rows[0]["game_id"], 12)
        self.assertEqual(rows[0]["game_date"], "2026-10-12")
        self.assertEqual(rows[0]["game_time"], "16:00:00")
        self.assertEqual(sum(row["players_recorded"] for row in rows), 104)
        results = self.get("/matches/1/players")
        self.assertEqual(len(results), 9)
        self.assertEqual(results[0]["placement"], 1)
        self.assertEqual(len(self.get("/players/1/matches")), 8)
        self.get("/matches/999999/players", 404)

    def test_purchases(self):
        self.assertEqual(len(self.get("/purchases")), 24)
        rows = self.get("/purchases?player_id=1")
        self.assertEqual(len(rows), 3)
        self.assertTrue(all(row["player_id"] == 1 for row in rows))
        self.assertEqual(sum(row["price_paid"] for row in rows), 40)
        self.assertEqual(len(self.get("/purchases?limit=2")), 2)

    def test_catalogs_and_achievements(self):
        self.assertEqual(len(self.get("/modes")), 5)
        self.assertEqual(sum(m["match_count"] for m in self.get("/maps")), 12)
        self.assertEqual(len(self.get("/items")), 8)
        self.assertEqual(len(self.get("/variants")), 10)
        skins = self.get("/skins")
        self.assertEqual(len(skins), 10)
        self.assertEqual(sum(s["total_revenue"] for s in skins), 278)
        self.assertEqual(next(s for s in skins if s["skin_id"] == 10)["times_purchased"], 0)
        achievements = self.get("/achievements")
        self.assertEqual(len(achievements), 6)
        self.assertEqual(achievements[-1]["players_earned"], 0)
        self.assertEqual(len(self.get("/player-achievements?limit=100")), 52)
        self.assertEqual(len(self.get("/player-achievements?player_id=1")), 4)

    def test_invalid_parameters(self):
        for url in ("/leaderboard?sort=invalid", "/leaderboard?limit=0",
                    "/matches?limit=101", "/players?limit=nope",
                    "/purchases?player_id=0", "/purchases?player_id=abc",
                    "/player-achievements?player_id=-1"):
            self.get(url, 400)

    def test_database_failure_is_json(self):
        with patch("backend.analytics.get_connection", side_effect=Error("test failure")):
            self.get("/overview", 503)


class SerializationTests(unittest.TestCase):
    def test_mysql_types(self):
        self.assertEqual(_json_value(Decimal("12.00")), 12)
        self.assertEqual(_json_value(Decimal("8.25")), 8.25)
        self.assertEqual(_json_value(date(2026, 10, 1)), "2026-10-01")
        self.assertEqual(_json_value(datetime(2026, 10, 1, 9, 30)), "2026-10-01T09:30:00")
        self.assertEqual(_json_value(timedelta(hours=13, minutes=10)), "13:10:00")


if __name__ == "__main__":
    unittest.main()
