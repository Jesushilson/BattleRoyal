# BattleRoyal Dashboard

## Project Overview

A web-based dashboard for our CSC 436 final database project. The application displays information from our Battle Royale MySQL database and allows users to simulate matches, skin purchases, player registrations, and achievements. The goal is to demonstrate database operations and relationships through an interactive application.

## Tech Stack

- Frontend: HTML, CSS, JavaScript
- Backend: Python, Flask
- Database: MySQL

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

- Make sure MySQL is installed and running.
- Run `sql/schema.sql` in MySQL Workbench.
- Run `sql/seed.sql` to populate the database.
- Copy `.env.example` into a new file called `.env`.
- Update the database credentials in `.env` to match your local MySQL setup.

Do not commit your `.env` file.

### 5. Run the application

```bash
python app.py
```

Open http://127.0.0.1:5000 in your browser.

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
│   └── seed.sql
├── app.py
├── requirements.txt
├── .env.example
├── .gitignore
└── README.md
```

## Team Responsibilities

### Frontend

- Dashboard design and layout
- Tables, charts, and statistics
- Simulation buttons and user interaction
- Connecting the frontend to API endpoints

### Backend / Simulation

- Database connection
- Match simulation
- Player registration
- Skin purchase simulation
- Achievement simulation
- API endpoints for modifying data

### Database / Analytics

- SQL queries
- Leaderboards and player statistics
- Match and purchase history
- API endpoints for retrieving data
- Database integrity and constraints

## Git Workflow

Everyone should work on their own branch rather than directly on `main`.

Create your branch:

```bash
git checkout -b your-branch-name
git push -u origin your-branch-name
```

Branch names:

- `frontend`
- `simulation`
- `analytics`

Save and push your changes:

```bash
git add .
git commit -m "Description of changes"
git push
```

Get the latest changes from main:

```bash
git fetch origin
git merge origin/main
```

When your feature is ready, create a pull request on GitHub to merge it into `main`.

## Important Notes

- Everyone should use their own local MySQL database.
- Do not push passwords or credentials.
- Communicate before modifying shared files or changing the database schema.
- Agree on API endpoints and JSON response formats before implementation.
- Test your changes before merging into main.
