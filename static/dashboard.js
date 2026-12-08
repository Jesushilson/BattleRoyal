// Get data from the backend
async function fetchData(endpoint) {
  // Send a request to the API
  const response = await fetch(endpoint);

  // Check if the request was successful
  if (!response.ok) {
    throw new Error("Failed to fetch " + endpoint);
  }

  // Return the data
  return await response.json();
}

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

// Load the overview statistics
async function loadOverview() {
  // Get the data from the backend
  const response = await fetch("/api/overview");

  if (!response.ok) {
    throw new Error("Failed to load overview");
  }

  const data = await response.json();

  // Update the overview cards
  document.getElementById("total-players").textContent = data.total_players;

  document.getElementById("total-matches").textContent = data.total_matches;

  document.getElementById("total-revenue").textContent =
    "$" + data.total_revenue.toFixed(2);

  document.getElementById("total-achievements").textContent =
    data.total_achievements_earned;
}

// Load the leaderboard
async function loadLeaderboard() {
  // Get the top 5 players
  const players = await fetchData("/api/leaderboard?limit=5");

  // Get the table body
  const table = document.getElementById("leaderboard-body");

  // Clear the previous data
  table.innerHTML = "";

  // Add each player to the table
  players.forEach((player) => {
    // Set the rank color
    let rankColor = "text-slate-400";

    if (player.rank === 1) {
      rankColor = "text-warning";
    } else if (player.rank === 2) {
      rankColor = "text-slate-300";
    } else if (player.rank === 3) {
      rankColor = "text-orange-400";
    }

    // Create a new row
    const row = document.createElement("tr");
    row.className = "hover:bg-base-200";

    // Create the table cells
    const values = [
      "#" + player.rank,
      player.username,
      player.matches_played,
      player.wins,
      player.total_kills,
      player.total_score.toLocaleString(),
      player.win_rate.toFixed(1) + "%",
    ];

    values.forEach((value) => {
      const cell = document.createElement("td");
      cell.textContent = value;
      row.appendChild(cell);
    });

    // Style the rank, username and score
    row.cells[0].className = rankColor + " font-bold";
    row.cells[1].className = "font-semibold";
    row.cells[5].className = "text-success";

    // Add the row to the table
    table.appendChild(row);
  });
}

// Load the popular skins chart
async function loadPopularSkins() {
  // Get the skin data
  const skins = await fetchData("/api/skins");

  // Get the top 5 most purchased skins
  const topSkins = skins.slice(0, 5);

  // Create the chart data
  const labels = [];
  const purchases = [];

  // Get the name and purchase count of each skin
  topSkins.forEach((skin) => {
    labels.push(skin.skin_name);
    purchases.push(skin.times_purchased);
  });

  // Update the chart data
  popularSkinsChart.data.labels = labels;
  popularSkinsChart.data.datasets[0].data = purchases;

  // Refresh the chart
  popularSkinsChart.update();
}

// Load the popular game modes chart
async function loadPopularGameModes() {
  // Get the game mode data
  const modes = await fetchData("/api/modes");

  // Create the chart data
  const labels = [];
  const matches = [];

  // Get the name and match count of each mode
  modes.forEach((mode) => {
    labels.push(mode.mode_name);
    matches.push(mode.match_count);
  });

  // Update the chart data
  popularGameModesChart.data.labels = labels;
  popularGameModesChart.data.datasets[0].data = matches;

  // Refresh the chart
  popularGameModesChart.update();
}

// Populate a table with data
function populateTable(tableId, data, columns) {
  // Get the table body
  const table = document.getElementById(tableId);

  // Clear the previous data
  table.innerHTML = "";

  // Loop through each record
  data.forEach((item) => {
    // Create a new row
    const row = document.createElement("tr");
    row.className = "hover:bg-base-200";

    // Create a cell for each column
    columns.forEach((column) => {
      const cell = document.createElement("td");

      cell.textContent = item[column] ?? "-";

      row.appendChild(cell);
    });

    // Add the row to the table
    table.appendChild(row);
  });
}

// Load the players table
async function loadPlayers() {
  // Get all player records (up to 100)
  const players = await fetchData("/api/players?limit=100");

  // Format the win rate
  players.forEach((player) => {
    player.win_rate = player.win_rate.toFixed(1) + "%";
  });

  // Populate the table
  populateTable("players-table-body", players, [
    "player_id",
    "username",
    "matches_played",
    "wins",
    "total_kills",
    "total_score",
    "win_rate",
    "achievements_earned",
  ]);

  // Update the player count
  document.getElementById("players-count").textContent = players.length;
}

// Load the matches table
async function loadMatches() {
  const matches = await fetchData("/api/matches?limit=100");

  populateTable("matches-table-body", matches, [
    "game_id",
    "mode_name",
    "map_name",
    "game_date",
    "game_time",
    "region",
    "players_recorded",
    "total_kills",
    "total_score",
  ]);

  document.getElementById("matches-count").textContent = matches.length;
}

// Load the maps table
async function loadMaps() {
  const maps = await fetchData("/api/maps");

  populateTable("maps-table-body", maps, [
    "map_id",
    "map_name",
    "size",
    "match_count",
  ]);

  document.getElementById("maps-count").textContent = maps.length;
}

// Load the game modes table
async function loadGameModes() {
  const modes = await fetchData("/api/modes");

  populateTable("game-modes-table-body", modes, [
    "mode_id",
    "mode_name",
    "description",
    "team_size",
    "max_players",
    "difficulty",
    "match_count",
  ]);

  document.getElementById("game-modes-count").textContent = modes.length;
}

// Load the skins table
async function loadSkins() {
  const skins = await fetchData("/api/skins");

  // Format the revenue
  skins.forEach((skin) => {
    skin.total_revenue = "$" + skin.total_revenue.toFixed(2);
  });

  populateTable("skins-table-body", skins, [
    "skin_id",
    "skin_name",
    "rarity",
    "times_purchased",
    "total_revenue",
  ]);

  document.getElementById("skins-count").textContent = skins.length;
}

// Load the purchases table
async function loadPurchases() {
  const purchases = await fetchData("/api/purchases?limit=100");

  // Format the price
  purchases.forEach((purchase) => {
    purchase.price_paid = "$" + purchase.price_paid.toFixed(2);
  });

  populateTable("purchases-table-body", purchases, [
    "purchase_id",
    "username",
    "skin_name",
    "rarity",
    "date_purchased",
    "price_paid",
  ]);

  document.getElementById("purchases-count").textContent = purchases.length;
}

// Load the achievements table
async function loadAchievements() {
  const achievements = await fetchData("/api/achievements");

  populateTable("achievements-table-body", achievements, [
    "achievement_id",
    "name",
    "description",
    "points_needed",
    "players_earned",
  ]);

  document.getElementById("achievements-count").textContent =
    achievements.length;
}

// Load all simulation dropdowns
async function loadDropdowns() {
  // Get the data from the backend
  const players = await fetchData("/api/players?limit=100");
  const modes = await fetchData("/api/modes");
  const maps = await fetchData("/api/maps");
  const skins = await fetchData("/api/skins");

  // Match simulation dropdowns
  populateDropdown("match-mode", modes, "mode_id", "mode_name");

  populateDropdown("match-map", maps, "map_id", "map_name");

  // Purchase simulation dropdowns
  populateDropdown("purchase-player", players, "player_id", "username");

  populateDropdown("purchase-skin", skins, "skin_id", "skin_name");
}

// Load all dashboard data
async function loadDashboard() {
  // Load all components
  const results = await Promise.allSettled([
    loadOverview(),
    loadLeaderboard(),
    loadPopularSkins(),
    loadPopularGameModes(),
    loadPlayers(),
    loadMatches(),
    loadMaps(),
    loadGameModes(),
    loadSkins(),
    loadPurchases(),
    loadAchievements(),
    loadDropdowns(),
  ]);

  // Check for errors
  results.forEach((result) => {
    if (result.status === "rejected") {
      console.error(result.reason);
    }
  });
}

// Load the dashboard when the website starts
loadDashboard();

function formatRevenue(amount) {
  return "$" + Number(amount).toFixed(2);
}

const totalMatches = document.getElementById("total-matches");
const totalAchievements = document.getElementById("total-achievements");

function applyMatchTotals(totals) {
  totalMatches.textContent = totals.total_matches;
  totalAchievements.textContent = totals.total_achievements_earned;
}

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
    fillSelect(matchMode, modes, "mode_id", "mode_name", "Random Game Mode");
    fillSelect(matchMap, maps, "map_id", "map_name", "Random Map");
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
    await loadDashboard();
    matchModal.close();
    resultsModal.showModal();
  } catch (error) {
    matchStatus.textContent = "Could not simulate the match.";
    simulating = false;
    matchButton.disabled = false;
  }
});

const registerButton = document.getElementById("confirm-player");
const playerStatus = document.getElementById("player-status");
const playerModal = document.getElementById("player-modal");
let registering = false;

playerModal.addEventListener("close", () => {
  document.getElementById("player-username").value = "";
  document.getElementById("player-date-of-birth").value = "";
  playerStatus.textContent = "";
  playerStatus.hidden = true;
  registering = false;
  registerButton.disabled = false;
});

registerButton.addEventListener("click", async () => {
  if (registering) {
    return;
  }

  const username = document.getElementById("player-username").value.trim();
  const dateOfBirth = document.getElementById("player-date-of-birth").value;
  playerStatus.hidden = false;

  if (!username || !dateOfBirth) {
    playerStatus.textContent = "Username and date of birth are required.";
    return;
  }

  registering = true;
  registerButton.disabled = true;
  playerStatus.textContent = "Registering...";

  try {
    const response = await fetch("/api/simulate/player", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        username,
        date_of_birth: dateOfBirth,
      }),
    });
    const data = await response.json();
    if (!response.ok) {
      playerStatus.textContent =
        data.error || "Could not register the player.";
      registering = false;
      registerButton.disabled = false;
      return;
    }

    playerStatus.textContent = `Registered ${data.username} as player ${data.player_id}.`;
    await Promise.allSettled([loadOverview(), loadPlayers(), loadDropdowns()]);
    window.setTimeout(() => playerModal.close(), 1200);
  } catch (error) {
    playerStatus.textContent = "Could not register the player.";
    registering = false;
    registerButton.disabled = false;
  }
});
const purchaseButton = document.getElementById("confirm-purchase");
const purchaseStatus = document.getElementById("purchase-status");
const purchaseModal = document.getElementById("purchase-modal");
const purchasePlayer = document.getElementById("purchase-player");
const purchaseSkin = document.getElementById("purchase-skin");
let purchasing = false;
let purchaseOptionsRequest = 0;

async function loadPurchaseOptions() {
  const requestId = ++purchaseOptionsRequest;
  try {
    const [playersResponse, skinsResponse] = await Promise.all([
      fetch("/api/players?limit=100"),
      fetch("/api/skins"),
    ]);
    const players = await playersResponse.json();
    const skins = await skinsResponse.json();
    if (requestId !== purchaseOptionsRequest) {
      return;
    }
    if (!playersResponse.ok || !skinsResponse.ok) {
      purchaseStatus.hidden = false;
      purchaseStatus.textContent = "Could not load players and skins.";
      return;
    }
    fillSelect(purchasePlayer, players, "player_id", "username", "Random Player");
    fillSelect(purchaseSkin, skins, "skin_id", "skin_name", "Random Skin");
  } catch (error) {
    if (requestId !== purchaseOptionsRequest) {
      return;
    }
    purchaseStatus.hidden = false;
    purchaseStatus.textContent = "Could not load players and skins.";
  }
}

purchaseModal.addEventListener("toggle", (event) => {
  if (event.newState === "open") {
    loadPurchaseOptions();
  }
});

purchaseModal.addEventListener("close", () => {
  purchaseOptionsRequest += 1;
  purchasePlayer.value = "random";
  purchaseSkin.value = "random";
  purchaseStatus.textContent = "";
  purchaseStatus.hidden = true;
  purchasing = false;
  purchaseButton.disabled = false;
});

purchaseButton.addEventListener("click", async () => {
  if (purchasing) {
    return;
  }

  purchasing = true;
  purchaseButton.disabled = true;
  purchaseStatus.hidden = false;
  purchaseStatus.textContent = "Recording purchase...";

  try {
    const response = await fetch("/api/simulate/purchase", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        player_id: purchasePlayer.value,
        skin_id: purchaseSkin.value,
      }),
    });
    const data = await response.json();
    if (!response.ok) {
      purchaseStatus.textContent =
        data.error || "Could not record the purchase.";
      purchasing = false;
      purchaseButton.disabled = false;
      return;
    }

    purchaseStatus.textContent = `${data.username} bought ${data.skin_name} for ${formatRevenue(data.price_paid)}.`;
    await Promise.allSettled([
      loadOverview(),
      loadPurchases(),
      loadPopularSkins(),
    ]);
    window.setTimeout(() => purchaseModal.close(), 1200);
  } catch (error) {
    purchaseStatus.textContent = "Could not record the purchase.";
    purchasing = false;
    purchaseButton.disabled = false;
  }
});

const achievementButton = document.getElementById("confirm-achievement");
const achievementStatus = document.getElementById("achievement-status");
const achievementModal = document.getElementById("achievement-modal");
const achievementPlayer = document.getElementById("achievement-player");
const achievementPicker = document.getElementById("achievement-picker-body");
const achievementColumns = [
  "achievement_id",
  "name",
  "description",
  "points_needed",
  "players_earned",
];
let unlocking = false;
let achievementOptionsRequest = 0;
let grantableRequest = 0;
let selectedAchievementId = null;

function showAchievementStatus(message) {
  achievementStatus.hidden = false;
  achievementStatus.textContent = message;
}

function selectGrantableAchievement(row, radio, achievementId) {
  selectedAchievementId = achievementId;
  achievementButton.disabled = false;
  radio.checked = true;
  achievementPicker.querySelectorAll("tr").forEach((other) => {
    other.classList.remove("bg-primary/15");
    other.removeAttribute("aria-selected");
  });
  row.classList.add("bg-primary/15");
  row.setAttribute("aria-selected", "true");
}

function renderAchievementPicker(achievements, emptyMessage) {
  achievementPicker.replaceChildren();
  selectedAchievementId = null;
  achievementButton.disabled = true;

  if (achievements.length === 0) {
    const row = document.createElement("tr");
    const cell = document.createElement("td");
    cell.colSpan = achievementColumns.length + 1;
    cell.className = "text-slate-400";
    cell.textContent = emptyMessage;
    row.append(cell);
    achievementPicker.append(row);
    return;
  }

  achievements.forEach((achievement) => {
    const row = document.createElement("tr");
    row.className = "cursor-pointer hover:bg-base-200";
    const achievementId = Number(achievement.achievement_id);

    const selectCell = document.createElement("td");
    const radio = document.createElement("input");
    radio.type = "radio";
    radio.name = "grant-achievement";
    radio.className = "radio radio-primary";
    radio.setAttribute("aria-label", `Select ${achievement.name}`);
    radio.addEventListener("change", () => {
      selectGrantableAchievement(row, radio, achievementId);
    });
    selectCell.append(radio);
    row.append(selectCell);

    achievementColumns.forEach((column) => {
      const cell = document.createElement("td");
      cell.textContent = achievement[column] ?? "-";
      row.append(cell);
    });

    row.addEventListener("click", () => {
      selectGrantableAchievement(row, radio, achievementId);
    });

    achievementPicker.append(row);
  });
}

function fillAchievementPlayers(players) {
  const current = achievementPlayer.value;
  achievementPlayer.replaceChildren();

  const prompt = document.createElement("option");
  prompt.value = "";
  prompt.textContent = "Select a player";
  achievementPlayer.append(prompt);

  players.forEach((player) => {
    const option = document.createElement("option");
    option.value = String(player.player_id);
    option.textContent = player.username;
    achievementPlayer.append(option);
  });

  const stillThere = Array.from(achievementPlayer.options).some(
    (option) => option.value === current && current !== "",
  );
  achievementPlayer.value = stillThere ? current : "";
}

async function loadGrantableAchievements() {
  const requestId = ++grantableRequest;
  const playerId = achievementPlayer.value;
  if (!playerId) {
    renderAchievementPicker([], "Select a player to see achievements you can grant.");
    return;
  }

  try {
    const [catalogResponse, earnedResponse] = await Promise.all([
      fetch("/api/achievements"),
      fetch(`/api/player-achievements?player_id=${playerId}&limit=100`),
    ]);
    const catalog = await catalogResponse.json();
    const earned = await earnedResponse.json();
    if (requestId !== grantableRequest) {
      return;
    }
    if (!catalogResponse.ok || !earnedResponse.ok) {
      showAchievementStatus("Could not load achievements for that player.");
      renderAchievementPicker([], "Could not load achievements for that player.");
      return;
    }

    const earnedIds = new Set(earned.map((row) => Number(row.achievement_id)));
    const grantable = catalog.filter(
      (row) => !earnedIds.has(Number(row.achievement_id)),
    );
    renderAchievementPicker(
      grantable,
      "This player already has every achievement.",
    );
  } catch (error) {
    if (requestId !== grantableRequest) {
      return;
    }
    showAchievementStatus("Could not load achievements for that player.");
    renderAchievementPicker([], "Could not load achievements for that player.");
  }
}

async function loadAchievementOptions() {
  const requestId = ++achievementOptionsRequest;
  try {
    const playersResponse = await fetch("/api/players?limit=100");
    const players = await playersResponse.json();
    if (requestId !== achievementOptionsRequest) {
      return;
    }
    if (!playersResponse.ok) {
      showAchievementStatus("Could not load players.");
      return;
    }
    fillAchievementPlayers(players);
    await loadGrantableAchievements();
  } catch (error) {
    if (requestId !== achievementOptionsRequest) {
      return;
    }
    showAchievementStatus("Could not load players.");
  }
}

achievementPlayer.addEventListener("change", () => {
  achievementStatus.textContent = "";
  achievementStatus.hidden = true;
  loadGrantableAchievements();
});

achievementModal.addEventListener("toggle", (event) => {
  if (event.newState === "open") {
    loadAchievementOptions();
  }
});

achievementModal.addEventListener("close", () => {
  achievementOptionsRequest += 1;
  grantableRequest += 1;
  achievementPlayer.value = "";
  selectedAchievementId = null;
  achievementStatus.textContent = "";
  achievementStatus.hidden = true;
  unlocking = false;
  achievementButton.disabled = true;
  renderAchievementPicker([], "Select a player to see achievements you can grant.");
});

achievementButton.addEventListener("click", async () => {
  if (unlocking) {
    return;
  }

  if (!achievementPlayer.value) {
    showAchievementStatus("Select a player.");
    return;
  }
  if (selectedAchievementId == null) {
    showAchievementStatus("Select an achievement.");
    return;
  }

  unlocking = true;
  achievementButton.disabled = true;
  showAchievementStatus("Granting achievement...");

  try {
    const response = await fetch("/api/simulate/achievement", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        player_id: achievementPlayer.value,
        achievement_id: selectedAchievementId,
      }),
    });
    const data = await response.json();
    if (!response.ok) {
      showAchievementStatus(data.error || "Could not grant the achievement.");
      unlocking = false;
      achievementButton.disabled = selectedAchievementId == null;
      await loadGrantableAchievements();
      return;
    }

    showAchievementStatus(`${data.username} unlocked ${data.name}.`);
    unlocking = false;
    await Promise.allSettled([
      loadOverview(),
      loadAchievements(),
      loadPlayers(),
      loadGrantableAchievements(),
    ]);
  } catch (error) {
    showAchievementStatus("Could not grant the achievement.");
    unlocking = false;
    achievementButton.disabled = selectedAchievementId == null;
  }
});
