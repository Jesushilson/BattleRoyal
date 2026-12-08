from datetime import date, datetime
from decimal import Decimal

import mysql.connector
from flask import Blueprint, jsonify, request

from backend.database import get_connection

simulation = Blueprint("simulation", __name__)

# Skins have no catalog price. Unsold skins use the seed rarity amounts.
RARITY_PRICES = {
    "Common": Decimal("3.00"),
    "Uncommon": Decimal("5.00"),
    "Rare": Decimal("8.00"),
    "Epic": Decimal("15.00"),
    "Legendary": Decimal("20.00"),
}


def register_player(username, date_of_birth):
    connection = get_connection()
    cursor = None
    try:
        cursor = connection.cursor()
        cursor.execute(
            "INSERT INTO Players (username, date_of_birth) VALUES (%s, %s)",
            (username, date_of_birth),
        )
        connection.commit()
        return cursor.lastrowid
    except Exception:
        connection.rollback()
        raise
    finally:
        if cursor is not None:
            cursor.close()
        if connection.is_connected():
            connection.close()


def _registration_input():
    body = request.get_json(silent=True)
    if not isinstance(body, dict):
        return None, (jsonify({"error": "Username and date of birth are required."}), 400)

    username = body.get("username")
    date_of_birth = body.get("date_of_birth")
    if not isinstance(username, str) or not username.strip() or len(username.strip()) > 50:
        return None, (jsonify({"error": "Username must be 1 to 50 characters."}), 400)
    if not isinstance(date_of_birth, str):
        return None, (jsonify({"error": "Date of birth is required."}), 400)
    try:
        parsed = date.fromisoformat(date_of_birth)
    except ValueError:
        return None, (jsonify({"error": "Date of birth must be YYYY-MM-DD."}), 400)
    return (username.strip(), parsed.isoformat()), None


@simulation.route("/player", methods=["POST"])
def create_player():
    payload, error = _registration_input()
    if error is not None:
        return error

    username, date_of_birth = payload
    try:
        player_id = register_player(username, date_of_birth)
    except mysql.connector.IntegrityError as exc:
        if exc.errno == 1062:
            return jsonify({"error": "That username is already registered."}), 409
        return jsonify({"error": "Could not register the player."}), 500
    except Exception:
        return jsonify({"error": "Could not register the player."}), 500

    return jsonify(
        {
            "player_id": player_id,
            "username": username,
            "date_of_birth": date_of_birth,
        }
    ), 201


def _optional_purchase_id(body, key):
    """None means pick a random row. A bad id is a 400 response."""
    if key not in body or body[key] is None or body[key] == "" or body[key] == "random":
        return None, None

    value = body[key]
    if isinstance(value, str):
        value = value.strip()
        if not value.isdigit():
            return None, (jsonify({"error": f"{key} must be a positive integer."}), 400)
        value = int(value)
    elif isinstance(value, bool) or not isinstance(value, int):
        return None, (jsonify({"error": f"{key} must be a positive integer."}), 400)

    if not 1 <= value <= 4294967295:
        return None, (jsonify({"error": f"{key} must be a positive integer."}), 400)
    return value, None


def _purchase_input():
    body = request.get_json(silent=True)
    if body is None:
        body = {}
    if not isinstance(body, dict):
        return None, None, (jsonify({"error": "Purchase details must be an object."}), 400)

    player_id, error = _optional_purchase_id(body, "player_id")
    if error is not None:
        return None, None, error
    skin_id, error = _optional_purchase_id(body, "skin_id")
    if error is not None:
        return None, None, error
    return player_id, skin_id, None


def _money(value):
    if isinstance(value, Decimal):
        return value
    return Decimal(str(value))


def _serialize_purchase(purchase):
    price = _money(purchase["price_paid"])
    price_paid = int(price) if price == price.to_integral_value() else float(price)
    purchased = purchase["date_purchased"]
    if isinstance(purchased, datetime):
        purchased = purchased.isoformat(sep="T")
    elif isinstance(purchased, date):
        purchased = purchased.isoformat()
    return {
        "purchase_id": purchase["purchase_id"],
        "player_id": purchase["player_id"],
        "username": purchase["username"],
        "skin_id": purchase["skin_id"],
        "skin_name": purchase["skin_name"],
        "price_paid": price_paid,
        "date_purchased": purchased,
    }


def record_purchase(player_id, skin_id):
    """Insert a purchase. None for either id chooses a random row."""
    connection = get_connection()
    cursor = None
    try:
        cursor = connection.cursor(dictionary=True)
        if player_id is None:
            cursor.execute(
                "SELECT player_id, username FROM Players ORDER BY RAND() LIMIT 1"
            )
            player = cursor.fetchone()
            if player is None:
                return None, "no_players"
        else:
            cursor.execute(
                "SELECT player_id, username FROM Players WHERE player_id = %s",
                (player_id,),
            )
            player = cursor.fetchone()
            if player is None:
                return None, "player_not_found"

        if skin_id is None:
            cursor.execute(
                "SELECT skin_id, skin_name, rarity FROM Skins ORDER BY RAND() LIMIT 1"
            )
            skin = cursor.fetchone()
            if skin is None:
                return None, "no_skins"
        else:
            cursor.execute(
                "SELECT skin_id, skin_name, rarity FROM Skins WHERE skin_id = %s",
                (skin_id,),
            )
            skin = cursor.fetchone()
            if skin is None:
                return None, "skin_not_found"

        cursor.execute(
            """
            SELECT price_paid FROM Purchases
            WHERE skin_id = %s
            ORDER BY date_purchased DESC, purchase_id DESC
            LIMIT 1
            """,
            (skin["skin_id"],),
        )
        price_row = cursor.fetchone()
        if price_row is not None:
            price_paid = _money(price_row["price_paid"])
        else:
            price_paid = RARITY_PRICES.get(skin["rarity"])
            if price_paid is None:
                return None, "unknown_rarity"

        cursor.execute(
            """
            INSERT INTO Purchases (player_id, skin_id, price_paid)
            VALUES (%s, %s, %s)
            """,
            (player["player_id"], skin["skin_id"], price_paid),
        )
        purchase_id = cursor.lastrowid
        connection.commit()

        cursor.execute(
            "SELECT date_purchased FROM Purchases WHERE purchase_id = %s",
            (purchase_id,),
        )
        purchased = cursor.fetchone()
        return {
            "purchase_id": purchase_id,
            "player_id": player["player_id"],
            "username": player["username"],
            "skin_id": skin["skin_id"],
            "skin_name": skin["skin_name"],
            "price_paid": price_paid,
            "date_purchased": purchased["date_purchased"] if purchased else None,
        }, None
    except Exception:
        connection.rollback()
        raise
    finally:
        if cursor is not None:
            cursor.close()
        if connection.is_connected():
            connection.close()


def _purchase_error(problem):
    if problem == "player_not_found":
        return jsonify({"error": "Player not found."}), 404
    if problem == "skin_not_found":
        return jsonify({"error": "Skin not found."}), 404
    if problem == "no_players":
        return jsonify({"error": "No players are registered."}), 400
    if problem == "no_skins":
        return jsonify({"error": "No skins are available."}), 400
    if problem == "unknown_rarity":
        return jsonify({"error": "That skin has no price."}), 400
    return jsonify({"error": "Could not record the purchase."}), 500


@simulation.route("/purchase", methods=["POST"])
def create_purchase():
    player_id, skin_id, error = _purchase_input()
    if error is not None:
        return error

    try:
        purchase, problem = record_purchase(player_id, skin_id)
    except Exception:
        return jsonify({"error": "Could not record the purchase."}), 500

    if problem is not None:
        return _purchase_error(problem)
    return jsonify(_serialize_purchase(purchase)), 201


@simulation.route("/match", methods=["POST"])
def simulate_match():

    # TODO: Simulate a match and save results

    return jsonify({"message": "Not implemented"}), 501