from flask import Blueprint, jsonify
from backend.database import get_connection

analytics = Blueprint("analytics", __name__)


@analytics.route("/overview", methods=["GET"])
def get_overview():

    # TODO: Retrieve dashboard statistics

    return jsonify({"message": "Not implemented"}), 501