from flask import Flask, render_template
from backend.simulation import simulation
from backend.analytics import analytics

app = Flask(__name__)

# Register the API routes
app.register_blueprint(
    simulation,
    url_prefix="/api/simulate"
)

app.register_blueprint(
    analytics,
    url_prefix="/api"
)


@app.route("/")
def home():
    return render_template("index.html")


if __name__ == "__main__":
    app.run(debug=True)