from flask import Blueprint, jsonify
from backend.database import get_connection

simulation = Blueprint("simulation", __name__)


@simulation.route("/match", methods=["POST"])
def simulate_match():

    # TODO: Simulate a match and save results

    return jsonify({"message": "Not implemented"}), 501