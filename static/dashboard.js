// Get all navigation buttons
const buttons = document.querySelectorAll(".nav-button");

// Get all pages
const pages = document.querySelectorAll(".page");

// Add a click event to each button
buttons.forEach((button) => {
  button.addEventListener("click", () => {
    // Get the selected page
    const pageId = button.dataset.page;

    // Hide all pages
    pages.forEach((page) => {
      page.classList.add("hidden");
    });

    // Remove the active style from all buttons
    buttons.forEach((btn) => {
      btn.classList.remove("menu-active");
    });

    // Show the selected page
    document.getElementById(pageId).classList.remove("hidden");

    // Highlight the selected button
    button.classList.add("menu-active");
  });
});

Chart.register(ChartDataLabels);
// Get the popular skins chart
const skinsChart = document.getElementById("popular-skins-chart");

// Create the chart
const popularSkinsChart = new Chart(skinsChart, {
  type: "doughnut",

  // Chart data
  data: {
    labels: [
      "Shadow Assassin",
      "Golden Knight",
      "Crimson Ghost",
      "Neon Warrior",
      "Other Skins",
    ],

    datasets: [
      {
        data: [8, 6, 5, 3, 2],

        backgroundColor: [
          "#38bdf8",
          "#818cf8",
          "#f87171",
          "#2dd4bf",
          "#64748b",
        ],

        borderWidth: 0,
        spacing: 4,
        hoverOffset: 8,
      },
    ],
  },

  // Chart settings
  options: {
    responsive: true,
    maintainAspectRatio: false,
    cutout: "72%",

    plugins: {
      legend: {
        position: "bottom",
        labels: {
          color: "#94a3b8",
          padding: 20,
          usePointStyle: true,
          pointStyle: "circle",
        },
      },

      // Display percentages on each slice
      datalabels: {
        color: "#111827",

        font: {
          weight: "bold",
          size: 13,
        },

        formatter: (value, context) => {
          // Get all purchase counts
          const data = context.dataset.data;

          // Calculate total purchases
          const total = data.reduce((sum, count) => sum + count, 0);

          // Calculate the percentage
          if (total === 0) {
            return "";
          }

          const percentage = (value / total) * 100;

          return percentage.toFixed(1) + "%";
        },
      },
    },
  },
});

// Get the game modes chart
const gameModesChart = document.getElementById("game-modes-chart");

// Create the chart
const popularGameModesChart = new Chart(gameModesChart, {
  type: "bar",

  // Chart data
  data: {
    labels: ["Solo", "Duo", "Squad", "Ranked", "Custom"],

    datasets: [
      {
        label: "Matches Played",
        data: [5, 3, 2, 1, 1],

        backgroundColor: [
          "#38bdf8",
          "#818cf8",
          "#2dd4bf",
          "#f87171",
          "#fbbf24",
        ],

        borderRadius: 6,
        borderSkipped: false,
        maxBarThickness: 50,
      },
    ],
  },

  // Chart settings
  options: {
    responsive: true,
    maintainAspectRatio: false,

    scales: {
      x: {
        ticks: {
          color: "#94a3b8",
        },

        grid: {
          display: false,
        },
      },

      y: {
        beginAtZero: true,
        grace: "15%",

        ticks: {
          color: "#94a3b8",
          precision: 0,
        },

        grid: {
          color: "#263244",
        },
      },
    },

    plugins: {
      legend: {
        display: false,
      },

      // Display match count above each bar
      datalabels: {
        color: "#e2e8f0",
        anchor: "end",
        align: "top",

        font: {
          weight: "bold",
          size: 13,
        },
      },
    },
  },
});

// Enable searching for a table
function setupTableSearch(searchId, tableId) {
  // Get the search input and table
  const search = document.getElementById(searchId);
  const table = document.getElementById(tableId);

  // Listen for changes in the search input
  search.addEventListener("input", () => {
    const query = search.value.toLowerCase();
    const rows = table.querySelectorAll("tr");

    // Check each row
    rows.forEach((row) => {
      const text = row.textContent.toLowerCase();

      // Show or hide the row
      if (text.includes(query)) {
        row.classList.remove("hidden");
      } else {
        row.classList.add("hidden");
      }
    });
  });
}

// Setup search for all tables
setupTableSearch("players-search", "players-table-body");

setupTableSearch("matches-search", "matches-table-body");

setupTableSearch("maps-search", "maps-table-body");

setupTableSearch("game-modes-search", "game-modes-table-body");

setupTableSearch("skins-search", "skins-table-body");

setupTableSearch("purchases-search", "purchases-table-body");

setupTableSearch("achievements-search", "achievements-table-body");

const totalMatches = document.getElementById("total-matches");
const totalAchievements = document.getElementById("total-achievements");
const achievementsBody = document.getElementById("achievements-table-body");
const achievementsCount = document.getElementById("achievements-count");

function applyMatchTotals(totals) {
  totalMatches.textContent = totals.total_matches;
  totalAchievements.textContent = totals.total_achievements_earned;
}

async function loadMatchOverview() {
  try {
    const response = await fetch("/api/overview");
    const data = await response.json();
    if (!response.ok) {
      return;
    }
    applyMatchTotals(data);
  } catch (error) {
    totalMatches.textContent = "";
    totalAchievements.textContent = "";
  }
}

function renderAchievements(rows) {
  achievementsBody.replaceChildren();
  rows.forEach((row) => {
    const tr = document.createElement("tr");
    tr.className = "hover:bg-base-300";

    const idCell = document.createElement("td");
    idCell.textContent = `#${row.achievement_id}`;

    const nameCell = document.createElement("td");
    nameCell.className = "font-semibold";
    nameCell.textContent = row.name;

    const descriptionCell = document.createElement("td");
    descriptionCell.textContent = row.description || "";

    const unlockedCell = document.createElement("td");
    unlockedCell.className = "text-primary";
    const players = Number(row.players_earned);
    unlockedCell.textContent = players === 1 ? "1 Player" : `${players} Players`;

    tr.append(idCell, nameCell, descriptionCell, unlockedCell);
    achievementsBody.append(tr);
  });

  const label = rows.length === 1 ? "Achievement" : "Achievements";
  achievementsCount.textContent = `${rows.length} ${label}`;
}

async function loadAchievements() {
  try {
    const response = await fetch("/api/achievements");
    const rows = await response.json();
    if (!response.ok || !Array.isArray(rows)) {
      return;
    }
    renderAchievements(rows);
  } catch (error) {
    achievementsCount.textContent = "";
  }
}

loadMatchOverview();
loadAchievements();

function fillSelect(select, rows, valueKey, labelKey, randomLabel) {
  const current = select.value;
  select.replaceChildren();

  const randomOption = document.createElement("option");
  randomOption.value = "random";
  randomOption.textContent = randomLabel;
  select.append(randomOption);

  rows.forEach((row) => {
    const option = document.createElement("option");
    option.value = String(row[valueKey]);
    option.textContent = row[labelKey];
    select.append(option);
  });

  const stillThere = Array.from(select.options).some(
    (option) => option.value === current
  );
  select.value = stillThere ? current : "random";
}

const matchButton = document.getElementById("confirm-match");
const matchStatus = document.getElementById("match-status");
const matchModal = document.getElementById("match-modal");
const matchMode = document.getElementById("match-mode");
const matchMap = document.getElementById("match-map");
const matchPlayerCount = document.getElementById("match-player-count");
const resultsModal = document.getElementById("match-results-modal");
let simulating = false;
let matchOptionsRequest = 0;

async function loadMatchOptions() {
  const requestId = ++matchOptionsRequest;
  try {
    const [modesResponse, mapsResponse] = await Promise.all([
      fetch("/api/modes"),
      fetch("/api/maps"),
    ]);
    const modes = await modesResponse.json();
    const maps = await mapsResponse.json();
    if (requestId !== matchOptionsRequest) {
      return;
    }
    if (!modesResponse.ok || !mapsResponse.ok) {
      matchStatus.hidden = false;
      matchStatus.textContent = "Could not load game modes and maps.";
      return;
    }
    fillSelect(matchMode, modes, "mode_id", "mode_name", "Random");
    fillSelect(matchMap, maps, "map_id", "map_name", "Random");
  } catch (error) {
    if (requestId !== matchOptionsRequest) {
      return;
    }
    matchStatus.hidden = false;
    matchStatus.textContent = "Could not load game modes and maps.";
  }
}

function addCell(row, text, className) {
  const cell = document.createElement("td");
  if (className) {
    cell.className = className;
  }
  cell.textContent = text;
  row.append(cell);
}

function showMatchResults(match) {
  const game = match.game;
  document.getElementById("match-results-summary").textContent =
    `${game.mode_name} on ${game.map_name} in ${game.region} at ${game.game_time}.`;
  document.getElementById("match-results-totals").textContent =
    `Total matches are now ${match.totals.total_matches}. This game added one.`;

  const standingsBody = document.getElementById("match-results-standings");
  standingsBody.replaceChildren();
  match.standings.forEach((row) => {
    const tr = document.createElement("tr");
    addCell(tr, String(row.placement));
    addCell(tr, row.username, "font-semibold");
    addCell(tr, String(row.kills));
    addCell(tr, String(row.score));
    addCell(tr, String(row.total_score));
    standingsBody.append(tr);
  });

  const achievements = document.getElementById("match-results-achievements");
  achievements.replaceChildren();
  if (match.achievements_earned.length === 0) {
    const item = document.createElement("li");
    item.textContent = "No achievements unlocked.";
    achievements.append(item);
    return;
  }

  match.achievements_earned.forEach((row) => {
    const item = document.createElement("li");
    item.textContent =
      `${row.username} unlocked ${row.name} (${row.points_needed} points, career score ${row.total_score}).`;
    achievements.append(item);
  });
}

matchModal.addEventListener("toggle", (event) => {
  if (event.newState === "open") {
    loadMatchOptions();
  }
});

matchModal.addEventListener("close", () => {
  matchOptionsRequest += 1;
  matchStatus.textContent = "";
  matchStatus.hidden = true;
  simulating = false;
  matchButton.disabled = false;
});

matchButton.addEventListener("click", async () => {
  if (simulating) {
    return;
  }

  const playerCount = Number(matchPlayerCount.value);
  matchStatus.hidden = false;
  if (!Number.isInteger(playerCount) || playerCount < 2) {
    matchStatus.textContent = "Number of players must be at least 2.";
    return;
  }

  simulating = true;
  matchButton.disabled = true;
  matchStatus.textContent = "Simulating match...";

  try {
    const response = await fetch("/api/simulate/match", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        mode_id: matchMode.value,
        map_id: matchMap.value,
        player_count: playerCount,
      }),
    });
    const data = await response.json();
    if (!response.ok) {
      matchStatus.textContent = data.error || "Could not simulate the match.";
      simulating = false;
      matchButton.disabled = false;
      return;
    }

    applyMatchTotals(data.totals);
    showMatchResults(data);
    await loadAchievements();
    matchModal.close();
    resultsModal.showModal();
  } catch (error) {
    matchStatus.textContent = "Could not simulate the match.";
    simulating = false;
    matchButton.disabled = false;
  }
});
