"""Purchase simulation checks that never write to the seeded database."""
import unittest
from datetime import datetime
from decimal import Decimal
from unittest.mock import patch

from app import app


class FakeCursor:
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


class PurchaseSimulationTests(unittest.TestCase):
    def setUp(self):
        self.client = app.test_client()

    def post(self, body, rows, lastrowid=25):
        cursor = FakeCursor(rows, lastrowid=lastrowid)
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


if __name__ == "__main__":
    unittest.main()
