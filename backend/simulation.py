from datetime import date

import mysql.connector
from flask import Blueprint, jsonify, request

from backend.database import get_connection

simulation = Blueprint("simulation", __name__)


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


@simulation.route("/match", methods=["POST"])
def simulate_match():

    # TODO: Simulate a match and save results

    return jsonify({"message": "Not implemented"}), 501