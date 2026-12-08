# BattleRoyal Dashboard

## Project Overview

BattleRoyal Dashboard is a web based database management and analytics application developed for our CSC 436 Database Systems final project.

The application provides an interactive dashboard for viewing and managing information from a fictional Battle Royale game. Users can explore player statistics, leaderboards, match history, skin purchases, game modes, maps, and achievements. Users can also simulate in-game events that directly modify the MySQL database.

The goal of this project is to demonstrate relational database design, SQL queries, database relationships, data manipulation, and integration between a database and a full-stack web application.

## Features

### Dashboard and Analytics

- Overview of player counts, matches, revenue, and achievements.
- Player leaderboard based on performance.
- Interactive charts displaying popular skins and game modes.
- Searchable tables displaying database records.
- Player statistics and match history.
- Skin purchase history and revenue tracking.
- Achievement statistics.

### Simulation

- Simulate Battle Royale matches.
- Register new players.
- Simulate skin purchases.
- Simulate player achievements.
- Refresh dashboard data to reflect database changes.

### Database

- Relational database containing 11 tables.
- Primary, foreign, and composite keys.
- Database constraints and referential integrity.
- SQL views and indexes.
- Aggregate functions, joins, and subqueries.
- Transaction-based database operations.
- Initial sample data and database verification queries.

## Tech Stack

| Component                 | Technologies               |
| ------------------------- | -------------------------- |
| Frontend                  | HTML, CSS, JavaScript      |
| UI Framework              | Tailwind CSS, DaisyUI      |
| Data Visualization        | Chart.js                   |
| Icons                     | Lucide                     |
| Backend                   | Python, Flask              |
| Database                  | MySQL                      |
| Database Connector        | MySQL Connector for Python |
| Environment Configuration | Python-dotenv              |
| Version Control           | Git, GitHub                |

## Getting Started

### 1. Clone the repository

```bash
git clone https://github.com/Jesushilson/BattleRoyal.git
cd BattleRoyal
```

### 2. Create a virtual environment

```bash
python3 -m venv venv
```

Activate it on Mac/Linux:

```bash
source venv/bin/activate
```

Activate it on Windows (PowerShell):

```powershell
.\venv\Scripts\Activate.ps1
```

### 3. Install dependencies

```bash
pip install -r requirements.txt
```

### 4. Set up the database

Make sure MySQL is installed and running.

Execute the following SQL files in order using MySQL Workbench or another MySQL client:

1. `sql/schema.sql` — Creates the database and tables.
2. `sql/seed.sql` — Populates the database with initial sample data.
3. `sql/indexes.sql` — Creates additional database indexes.
4. `sql/views.sql` — Creates reusable SQL views.
5. `sql/verify.sql` — Verifies the initial database setup.

Alternatively, execute `sql/BattleRoyal_Final_SQL.sql` on a fresh database to initialize the database using the consolidated SQL script.

Do not execute both initialization methods on the same database.

### 5. Configure environment variables

Copy `.env.example` into a new file called `.env`.

Update the environment variables to match your local MySQL configuration:

```env
DB_HOST=127.0.0.1
DB_PORT=3306
DB_USER=root
DB_PASSWORD=your_password
DB_NAME=BattleRoyal
```

Do not commit your `.env` file or database credentials.

### 6. Run the application

```bash
python app.py
```

Open the following address in your browser:

http://127.0.0.1:5000

If port 5000 is already in use, run the application on an alternative port:

```bash
python -m flask --app app run --port 5001
```

## Project Structure

```text
BattleRoyal/
├── backend/
│   ├── __init__.py
│   ├── database.py
│   ├── simulation.py
│   └── analytics.py
├── templates/
│   └── index.html
├── static/
│   ├── style.css
│   └── dashboard.js
├── sql/
│   ├── schema.sql
│   ├── seed.sql
│   ├── indexes.sql
│   ├── views.sql
│   ├── verify.sql
│   └── BattleRoyal_Final_SQL.sql
├── app.py
├── requirements.txt
├── .env.example
├── .gitignore
└── README.md
```

## Database Schema

The database consists of 11 relational tables.

| Table              | Description                                      |
| ------------------ | ------------------------------------------------ |
| Players            | Stores registered player information.            |
| Games              | Stores match information.                        |
| PlayerStats        | Stores individual player performance in matches. |
| GameModes          | Stores available game modes.                     |
| Maps               | Stores available game maps.                      |
| Skins              | Stores cosmetic skin information.                |
| Purchases          | Records player skin purchases.                   |
| Achievements       | Stores available achievements.                   |
| PlayerAchievements | Records achievements earned by players.          |
| Items              | Stores weapon and consumable information.        |
| Variants           | Stores cosmetic skin variations.                 |

## Team Contributions

### Frontend Development

- Designed and implemented the dashboard interface.
- Created interactive charts, statistics cards, and searchable tables.
- Developed simulation modals and user interactions.
- Integrated frontend components with backend API endpoints.
- Implemented dynamic dashboard updates using database information.

### Backend and Simulation

- Implemented database connectivity.
- Developed match simulation logic.
- Implemented player registration, skin purchases, and achievement simulations.
- Created API endpoints for modifying database records.
- Handled database operations and simulation logic.

### Database and Analytics

- Developed the relational database schema and sample data.
- Implemented SQL queries for retrieving and analyzing database information.
- Developed leaderboard calculations and player statistics.
- Created analytics API endpoints.
- Implemented database constraints, indexes, views, and verification queries.

## Database Concepts Demonstrated

This project demonstrates several concepts covered throughout CSC 436:

- Relational database design
- Entity relationships
- Data Definition Language (DDL)
- Data Manipulation Language (DML)
- Data Control Language (DCL) examples
- Primary and foreign keys
- Composite keys
- Referential integrity
- SQL joins
- Aggregate functions
- Grouping and sorting
- Subqueries
- Views
- Indexes
- Transactions
- Database and application integration

## Important Notes

- MySQL must be running before starting the application.
- Database credentials are configured locally through the `.env` file.
- The sample data is fictional and intended for demonstration purposes.
- Simulation operations modify actual database records.
- Seed data should only be inserted into a fresh database.
- The application is intended for local execution and educational purposes.
