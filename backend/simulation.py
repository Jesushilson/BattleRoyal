import random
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

REGIONS = ("NA-West", "NA-East", "Europe")


def match_score(placement, kills):
    """Seed formula: top-10 placement points plus 100 per kill."""
    return max(0, (11 - placement) * 10) + kills * 100


def validate_player_count(player_count, team_size, max_players, registered):
    """Return an error message, or None when the lobby size is legal."""
    if player_count < team_size * 2 or player_count > registered:
        if player_count > registered:
            return "Not enough registered players for that match."
        return "A match needs at least two full teams."
    if player_count > max_players:
        return f"That mode allows at most {max_players} players."
    if player_count % team_size != 0:
        return f"That mode needs a multiple of {team_size} players."
    return None


def build_standings(players, team_size, rng):
    """Rank teams, then credit each elimination to someone who placed better."""
    ordered = list(players)
    rng.shuffle(ordered)
    teams = [ordered[index:index + team_size] for index in range(0, len(ordered), team_size)]
    rng.shuffle(teams)

    placed = []
    for placement, team in enumerate(teams, start=1):
        for player in team:
            placed.append({
                "player_id": player["player_id"],
                "username": player["username"],
                "placement": placement,
                "kills": 0,
            })

    for victim in placed:
        if victim["placement"] == 1:
            continue
        killers = [row for row in placed if row["placement"] < victim["placement"]]
        rng.choice(killers)["kills"] += 1

    for row in placed:
        row["score"] = match_score(row["placement"], row["kills"])
    placed.sort(key=lambda row: (row["placement"], -row["kills"], row["username"]))
    return placed


def _as_int(value):
    if isinstance(value, Decimal):
        return int(value)
    return int(value)


def _optional_id(body, key):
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


def _player_count(body):
    if "player_count" not in body or body["player_count"] is None or body["player_count"] == "":
        return None, (jsonify({"error": "Number of players is required."}), 400)

    value = body["player_count"]
    if isinstance(value, str):
        value = value.strip()
        if not value.isdigit():
            return None, (jsonify({"error": "Number of players must be a positive integer."}), 400)
        value = int(value)
    elif isinstance(value, bool) or not isinstance(value, int):
        return None, (jsonify({"error": "Number of players must be a positive integer."}), 400)

    if value < 1:
        return None, (jsonify({"error": "Number of players must be a positive integer."}), 400)
    return value, None


def _match_input():
    body = request.get_json(silent=True)
    if body is None:
        body = {}
    if not isinstance(body, dict):
        return None, (jsonify({"error": "Match details must be an object."}), 400)

    mode_id, error = _optional_id(body, "mode_id")
    if error is not None:
        return None, error
    map_id, error = _optional_id(body, "map_id")
    if error is not None:
        return None, error
    player_count, error = _player_count(body)
    if error is not None:
        return None, error
    return (mode_id, map_id, player_count), None


def _fetch_choice(cursor, table, columns, row_id):
    if row_id is None:
        cursor.execute(
            f"SELECT {columns} FROM {table} ORDER BY RAND() LIMIT 1"
        )
    else:
        id_column = "mode_id" if table == "GameModes" else "map_id"
        cursor.execute(
            f"SELECT {columns} FROM {table} WHERE {id_column} = %s",
            (row_id,),
        )
    return cursor.fetchone()


def insert_player_achievement(cursor, player_id, achievement_id):
    """Insert one earned achievement. Callers decide whether it is allowed."""
    cursor.execute(
        """
        INSERT INTO PlayerAchievements (player_id, achievement_id)
        VALUES (%s, %s)
        """,
        (player_id, achievement_id),
    )


def record_match(mode_id, map_id, player_count, rng=None):
    """Insert one game, its stats, and any newly earned achievements."""
    rng = rng or random.Random()
    connection = get_connection()
    cursor = None
    try:
        cursor = connection.cursor(dictionary=True)
        mode = _fetch_choice(
            cursor,
            "GameModes",
            "mode_id, mode_name, team_size, max_players",
            mode_id,
        )
        if mode is None:
            return None, "no_modes" if mode_id is None else "mode_not_found"

        game_map = _fetch_choice(cursor, "Maps", "map_id, map_name", map_id)
        if game_map is None:
            return None, "no_maps" if map_id is None else "map_not_found"

        cursor.execute("SELECT COUNT(*) AS registered FROM Players")
        registered = _as_int(cursor.fetchone()["registered"])
        team_size = _as_int(mode["team_size"])
        max_players = _as_int(mode["max_players"])
        problem = validate_player_count(player_count, team_size, max_players, registered)
        if problem is not None:
            return None, problem

        cursor.execute(
            "SELECT player_id, username FROM Players ORDER BY RAND() LIMIT %s",
            (player_count,),
        )
        players = cursor.fetchall()
        if len(players) < player_count:
            return None, "Not enough registered players for that match."

        standings = build_standings(players, team_size, rng)
        played_at = datetime.now().replace(microsecond=0)
        region = rng.choice(REGIONS)
        cursor.execute(
            """
            INSERT INTO Games (mode_id, map_id, game_date, game_time, region)
            VALUES (%s, %s, %s, %s, %s)
            """,
            (
                mode["mode_id"],
                game_map["map_id"],
                played_at.date(),
                played_at.time(),
                region,
            ),
        )
        game_id = cursor.lastrowid

        for row in standings:
            cursor.execute(
                """
                INSERT INTO PlayerStats (player_id, game_id, kills, placement, score)
                VALUES (%s, %s, %s, %s, %s)
                """,
                (row["player_id"], game_id, row["kills"], row["placement"], row["score"]),
            )

        player_ids = [row["player_id"] for row in standings]
        placeholders = ", ".join(["%s"] * len(player_ids))
        cursor.execute(
            f"""
            SELECT player_id, COALESCE(SUM(score), 0) AS total_score
            FROM PlayerStats
            WHERE player_id IN ({placeholders})
            GROUP BY player_id
            """,
            tuple(player_ids),
        )
        career_scores = {
            row["player_id"]: _as_int(row["total_score"]) for row in cursor.fetchall()
        }

        cursor.execute(
            """
            SELECT achievement_id, name, points_needed
            FROM Achievements
            ORDER BY points_needed, achievement_id
            """
        )
        achievements = cursor.fetchall()
        cursor.execute(
            f"""
            SELECT player_id, achievement_id
            FROM PlayerAchievements
            WHERE player_id IN ({placeholders})
            """,
            tuple(player_ids),
        )
        already_earned = {
            (row["player_id"], row["achievement_id"]) for row in cursor.fetchall()
        }

        earned = []
        for row in standings:
            total_score = career_scores.get(row["player_id"], row["score"])
            row["total_score"] = total_score
            for achievement in achievements:
                key = (row["player_id"], achievement["achievement_id"])
                points_needed = _as_int(achievement["points_needed"])
                if key in already_earned or total_score < points_needed:
                    continue
                insert_player_achievement(cursor, row["player_id"], achievement["achievement_id"])
                already_earned.add(key)
                earned.append({
                    "player_id": row["player_id"],
                    "username": row["username"],
                    "achievement_id": achievement["achievement_id"],
                    "name": achievement["name"],
                    "points_needed": points_needed,
                    "total_score": total_score,
                })

        cursor.execute("SELECT COUNT(*) AS total_matches FROM Games")
        total_matches = _as_int(cursor.fetchone()["total_matches"])
        cursor.execute(
            "SELECT COUNT(*) AS total_achievements_earned FROM PlayerAchievements"
        )
        total_achievements_earned = _as_int(
            cursor.fetchone()["total_achievements_earned"]
        )
        connection.commit()
        return {
            "game": {
                "game_id": game_id,
                "mode_id": mode["mode_id"],
                "mode_name": mode["mode_name"],
                "map_id": game_map["map_id"],
                "map_name": game_map["map_name"],
                "game_date": played_at.date().isoformat(),
                "game_time": played_at.time().isoformat(),
                "region": region,
                "player_count": player_count,
            },
            "standings": standings,
            "achievements_earned": earned,
            "totals": {
                "total_matches": total_matches,
                "total_achievements_earned": total_achievements_earned,
            },
        }, None
    except Exception:
        connection.rollback()
        raise
    finally:
        if cursor is not None:
            cursor.close()
        if connection.is_connected():
            connection.close()


def _match_error(problem):
    if problem == "mode_not_found":
        return jsonify({"error": "Mode not found."}), 404
    if problem == "map_not_found":
        return jsonify({"error": "Map not found."}), 404
    if problem == "no_modes":
        return jsonify({"error": "No game modes are available."}), 400
    if problem == "no_maps":
        return jsonify({"error": "No maps are available."}), 400
    if isinstance(problem, str):
        return jsonify({"error": problem}), 400
    return jsonify({"error": "Could not simulate the match."}), 500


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


def _achievement_input():
    body = request.get_json(silent=True)
    if body is None:
        body = {}
    if not isinstance(body, dict):
        return None, None, (jsonify({"error": "Achievement details must be an object."}), 400)

    player_id, error = _optional_purchase_id(body, "player_id")
    if error is not None:
        return None, None, error
    achievement_id, error = _optional_purchase_id(body, "achievement_id")
    if error is not None:
        return None, None, error
    if achievement_id is None:
        return None, None, (jsonify({"error": "achievement_id must be a positive integer."}), 400)
    return player_id, achievement_id, None


def _serialize_grant(grant):
    earned = grant["date_earned"]
    if isinstance(earned, datetime):
        earned = earned.isoformat(sep="T")
    elif isinstance(earned, date):
        earned = earned.isoformat()
    return {
        "player_id": grant["player_id"],
        "username": grant["username"],
        "achievement_id": grant["achievement_id"],
        "name": grant["name"],
        "points_needed": _as_int(grant["points_needed"]),
        "date_earned": earned,
    }


def grant_achievement(player_id, achievement_id):
    """Grant a catalog achievement. None for player_id chooses a random player."""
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

        cursor.execute(
            """
            SELECT achievement_id, name, points_needed
            FROM Achievements
            WHERE achievement_id = %s
            """,
            (achievement_id,),
        )
        achievement = cursor.fetchone()
        if achievement is None:
            return None, "achievement_not_found"

        cursor.execute(
            """
            SELECT player_id, achievement_id
            FROM PlayerAchievements
            WHERE player_id = %s AND achievement_id = %s
            """,
            (player["player_id"], achievement["achievement_id"]),
        )
        if cursor.fetchone() is not None:
            return None, "already_earned"

        try:
            insert_player_achievement(
                cursor, player["player_id"], achievement["achievement_id"]
            )
        except mysql.connector.IntegrityError as exc:
            connection.rollback()
            if exc.errno == 1062:
                return None, "already_earned"
            raise

        cursor.execute(
            """
            SELECT date_earned
            FROM PlayerAchievements
            WHERE player_id = %s AND achievement_id = %s
            """,
            (player["player_id"], achievement["achievement_id"]),
        )
        earned = cursor.fetchone()
        connection.commit()
        return {
            "player_id": player["player_id"],
            "username": player["username"],
            "achievement_id": achievement["achievement_id"],
            "name": achievement["name"],
            "points_needed": achievement["points_needed"],
            "date_earned": earned["date_earned"] if earned else None,
        }, None
    except Exception:
        connection.rollback()
        raise
    finally:
        if cursor is not None:
            cursor.close()
        if connection.is_connected():
            connection.close()


def _achievement_error(problem):
    if problem == "player_not_found":
        return jsonify({"error": "Player not found."}), 404
    if problem == "achievement_not_found":
        return jsonify({"error": "Achievement not found."}), 404
    if problem == "no_players":
        return jsonify({"error": "No players are registered."}), 400
    if problem == "already_earned":
        return jsonify({"error": "That player already has this achievement."}), 409
    return jsonify({"error": "Could not unlock the achievement."}), 500


@simulation.route("/achievement", methods=["POST"])
def create_achievement_grant():
    player_id, achievement_id, error = _achievement_input()
    if error is not None:
        return error

    try:
        grant, problem = grant_achievement(player_id, achievement_id)
    except Exception:
        return jsonify({"error": "Could not unlock the achievement."}), 500

    if problem is not None:
        return _achievement_error(problem)
    return jsonify(_serialize_grant(grant)), 201


@simulation.route("/match", methods=["POST"])
def simulate_match():
    payload, error = _match_input()
    if error is not None:
        return error

    mode_id, map_id, player_count = payload
    try:
        match, problem = record_match(mode_id, map_id, player_count)
    except Exception:
        return jsonify({"error": "Could not simulate the match."}), 500

    if problem is not None:
        return _match_error(problem)
    return jsonify(match), 201
