"""Read-only MySQL analytics API for the BattleRoyal dashboard.

The schema uses Games and PlayerStats (not Matches). Every endpoint is
registered under /api by app.py. Query data is never modified here.
"""
from contextlib import closing
from datetime import date, datetime, time, timedelta
from decimal import Decimal

from flask import Blueprint, current_app, jsonify, request
from mysql.connector import Error
from backend.database import get_connection

analytics = Blueprint("analytics", __name__)

OVERVIEW_SQL = """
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
    (SELECT COUNT(*) FROM PlayerAchievements) AS total_achievements_earned
"""

# Separate grouping prevents the join from multiplying match rows by purchases
# or earned achievements when a player has several of each.
PLAYER_STATS_SQL = """
SELECT p.player_id, p.username, p.date_of_birth,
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
"""

MATCHES_SQL = """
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
"""

MATCH_PLAYERS_SQL = """
SELECT ps.player_id, p.username, ps.game_id, ps.kills, ps.placement, ps.score
FROM PlayerStats ps
JOIN Players p ON p.player_id = ps.player_id
"""

PURCHASES_SQL = """
SELECT b.purchase_id, b.player_id, p.username, b.skin_id,
       s.skin_name, s.rarity, b.date_purchased, b.price_paid
FROM Purchases b
JOIN Players p ON p.player_id = b.player_id
JOIN Skins s ON s.skin_id = b.skin_id
"""

ACHIEVEMENTS_SQL = """
SELECT a.achievement_id, a.name, a.description, a.points_needed,
       COUNT(pa.player_id) AS players_earned
FROM Achievements a
LEFT JOIN PlayerAchievements pa ON pa.achievement_id = a.achievement_id
GROUP BY a.achievement_id, a.name, a.description, a.points_needed
ORDER BY a.points_needed, a.achievement_id
"""

PLAYER_ACHIEVEMENTS_SQL = """
SELECT pa.player_id, p.username, a.achievement_id,
       a.name, a.description, a.points_needed, pa.date_earned
FROM PlayerAchievements pa
JOIN Players p ON p.player_id = pa.player_id
JOIN Achievements a ON a.achievement_id = pa.achievement_id
"""

SKINS_SQL = """
SELECT s.skin_id, s.skin_name, s.rarity,
       COUNT(b.purchase_id) AS times_purchased,
       COALESCE(SUM(b.price_paid), 0) AS total_revenue
FROM Skins s
LEFT JOIN Purchases b ON b.skin_id = s.skin_id
GROUP BY s.skin_id, s.skin_name, s.rarity
ORDER BY times_purchased DESC, s.skin_id
"""

MODES_SQL = """
SELECT m.mode_id, m.mode_name, m.description, m.team_size,
       m.max_players, m.difficulty, COUNT(g.game_id) AS match_count
FROM GameModes m
LEFT JOIN Games g ON g.mode_id = m.mode_id
GROUP BY m.mode_id, m.mode_name, m.description, m.team_size, m.max_players, m.difficulty
ORDER BY m.mode_id
"""

MAPS_SQL = """
SELECT m.map_id, m.map_name, m.size, COUNT(g.game_id) AS match_count
FROM Maps m
LEFT JOIN Games g ON g.map_id = m.map_id
GROUP BY m.map_id, m.map_name, m.size
ORDER BY m.map_id
"""

ITEMS_SQL = """
SELECT item_id, name, item_type, rarity, description, ammo_type, weapon_type,
       damage, magazine_size, reload_time, fire_rate, health_restored,
       shield_restored, use_time
FROM Items
ORDER BY item_id
"""

VARIANTS_SQL = """
SELECT v.variant_id, v.skin_id, s.skin_name,
       v.variant_name, v.head, v.torso, v.shoes
FROM Variants v
JOIN Skins s ON s.skin_id = v.skin_id
ORDER BY v.skin_id, v.variant_id
"""

LEADERBOARD_SORTS = {
    "score": "total_score",
    "kills": "total_kills",
    "wins": "wins",
    "win_rate": "win_rate",
}


class InvalidQuery(ValueError):
    """Invalid URL parameter in a read-only endpoint."""


def _json_value(value):
    """Convert connector values to JSON numbers or ISO-style date/time strings."""
    if isinstance(value, Decimal):
        # MySQL SUM(INT) returns Decimal. Preserve whole numbers as integers.
        return int(value) if value == value.to_integral_value() else float(value)
    if isinstance(value, datetime):
        return value.isoformat(sep="T")
    if isinstance(value, (date, time)):
        return value.isoformat()
    if isinstance(value, timedelta):
        # MySQL TIME values are returned as timedelta by the connector.
        seconds = int(value.total_seconds())
        sign = "-" if seconds < 0 else ""
        hours, remaining = divmod(abs(seconds), 3600)
        minutes, seconds = divmod(remaining, 60)
        return f"{sign}{hours:02d}:{minutes:02d}:{seconds:02d}"
    return value


def _query(sql, params=()):
    """Run a parameterized SELECT, close resources, and serialize rows."""
    with closing(get_connection()) as conn:
        with closing(conn.cursor(dictionary=True)) as cursor:
            cursor.execute(sql, params)
            rows = cursor.fetchall()
    return [{k: _json_value(v) for k, v in row.items()} for row in rows]


def _limit(default=50, maximum=100):
    raw = request.args.get("limit")
    if raw is None:
        return default
    try:
        limit = int(raw)
    except (ValueError, OverflowError):
        raise InvalidQuery(f"limit must be an integer from 1 to {maximum}")
    if not 1 <= limit <= maximum:
        raise InvalidQuery(f"limit must be an integer from 1 to {maximum}")
    return limit


def _optional_id(name):
    raw = request.args.get(name)
    if raw is None:
        return None
    try:
        value = int(raw)
    except (ValueError, OverflowError):
        raise InvalidQuery(f"{name} must be a positive integer")
    if not 1 <= value <= 4294967295:
        raise InvalidQuery(f"{name} must be a valid positive ID")
    return value


def _not_found(label):
    return jsonify({"error": f"{label} not found"}), 404


@analytics.errorhandler(InvalidQuery)
def invalid_query(error):
    return jsonify({"error": str(error)}), 400


@analytics.errorhandler(Error)
def database_error(error):
    current_app.logger.error("Analytics database error: %s", error)
    return jsonify({"error": "Database query failed. Check the local MySQL setup."}), 503


@analytics.route("/overview", methods=["GET"])
def get_overview():
    return jsonify(_query(OVERVIEW_SQL)[0])


@analytics.route("/leaderboard", methods=["GET"])
def get_leaderboard():
    sort = request.args.get("sort", "score")
    sort_column = LEADERBOARD_SORTS.get(sort)
    if sort_column is None:
        raise InvalidQuery("sort must be score, kills, wins, or win_rate")
    # Only allowlisted column names enter the SQL string.
    order = list(dict.fromkeys([sort_column, "total_score", "total_kills"]))
    order_by = ", ".join(f"{column} DESC" for column in order)
    sql = PLAYER_STATS_SQL + f" ORDER BY {order_by}, p.player_id ASC LIMIT %s"
    rows = _query(sql, (_limit(default=10),))
    for rank, row in enumerate(rows, start=1):
        row["rank"] = rank
    return jsonify(rows)


@analytics.route("/players", methods=["GET"])
def get_players():
    sql = PLAYER_STATS_SQL + " ORDER BY p.player_id LIMIT %s"
    return jsonify(_query(sql, (_limit(),)))


@analytics.route("/players/<int:player_id>", methods=["GET"])
def get_player(player_id):
    rows = _query(PLAYER_STATS_SQL + " WHERE p.player_id = %s", (player_id,))
    return jsonify(rows[0]) if rows else _not_found("Player")


@analytics.route("/players/<int:player_id>/matches", methods=["GET"])
def get_player_matches(player_id):
    limit = _limit()
    if not _query("SELECT player_id FROM Players WHERE player_id = %s", (player_id,)):
        return _not_found("Player")
    sql = """
    SELECT g.game_id, g.game_date, g.game_time, g.region,
           m.mode_name, mp.map_name, ps.kills, ps.placement, ps.score
    FROM PlayerStats ps
    JOIN Games g ON g.game_id = ps.game_id
    JOIN GameModes m ON m.mode_id = g.mode_id
    JOIN Maps mp ON mp.map_id = g.map_id
    WHERE ps.player_id = %s
    ORDER BY g.game_date DESC, g.game_time DESC, g.game_id DESC LIMIT %s
    """
    return jsonify(_query(sql, (player_id, limit)))


@analytics.route("/matches", methods=["GET"])
def get_matches():
    return jsonify(_query(MATCHES_SQL + """
        ORDER BY g.game_date DESC, g.game_time DESC, g.game_id DESC LIMIT %s
    """, (_limit(),)))


@analytics.route("/matches/<int:game_id>/players", methods=["GET"])
def get_match_players(game_id):
    if not _query("SELECT game_id FROM Games WHERE game_id = %s", (game_id,)):
        return _not_found("Match")
    return jsonify(_query(MATCH_PLAYERS_SQL + """
        WHERE ps.game_id = %s ORDER BY ps.placement, ps.player_id
    """, (game_id,)))


@analytics.route("/purchases", methods=["GET"])
def get_purchases():
    player_id = _optional_id("player_id")
    sql = PURCHASES_SQL
    params = []
    if player_id is not None:
        sql += " WHERE b.player_id = %s"
        params.append(player_id)
    sql += " ORDER BY b.date_purchased DESC, b.purchase_id DESC LIMIT %s"
    params.append(_limit())
    return jsonify(_query(sql, tuple(params)))


@analytics.route("/achievements", methods=["GET"])
def get_achievements():
    return jsonify(_query(ACHIEVEMENTS_SQL))


@analytics.route("/player-achievements", methods=["GET"])
def get_player_achievements():
    player_id = _optional_id("player_id")
    sql = PLAYER_ACHIEVEMENTS_SQL
    params = []
    if player_id is not None:
        sql += " WHERE pa.player_id = %s"
        params.append(player_id)
    sql += " ORDER BY pa.date_earned DESC, pa.player_id, pa.achievement_id LIMIT %s"
    params.append(_limit())
    return jsonify(_query(sql, tuple(params)))


@analytics.route("/skins", methods=["GET"])
def get_skins():
    return jsonify(_query(SKINS_SQL))


@analytics.route("/modes", methods=["GET"])
def get_modes():
    return jsonify(_query(MODES_SQL))


@analytics.route("/maps", methods=["GET"])
def get_maps():
    return jsonify(_query(MAPS_SQL))


@analytics.route("/items", methods=["GET"])
def get_items():
    return jsonify(_query(ITEMS_SQL))


@analytics.route("/variants", methods=["GET"])
def get_variants():
    return jsonify(_query(VARIANTS_SQL))
