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

const totalPlayers = document.getElementById("total-players");
const totalRevenue = document.getElementById("total-revenue");

function formatRevenue(amount) {
  return `$${Number(amount).toFixed(2)}`;
}

async function loadOverview() {
  try {
    const response = await fetch("/api/overview");
    const data = await response.json();
    if (!response.ok) {
      return;
    }
    totalPlayers.textContent = data.total_players;
    totalRevenue.textContent = formatRevenue(data.total_revenue);
  } catch (error) {
    totalPlayers.textContent = "";
    totalRevenue.textContent = "";
  }
}

loadOverview();

const registerButton = document.getElementById("confirm-player");
const playerStatus = document.getElementById("player-status");
const playerModal = document.getElementById("player-modal");
let registering = false;

playerModal.addEventListener("close", () => {
  document.getElementById("player-username").value = "";
  document.getElementById("player-dob").value = "";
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
  const dateOfBirth = document.getElementById("player-dob").value;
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
      playerStatus.textContent = data.error || "Could not register the player.";
      registering = false;
      registerButton.disabled = false;
      return;
    }

    playerStatus.textContent = `Registered ${data.username} as player ${data.player_id}.`;
    await loadOverview();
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
      purchaseStatus.textContent = data.error || "Could not record the purchase.";
      purchasing = false;
      purchaseButton.disabled = false;
      return;
    }

    purchaseStatus.textContent = `${data.username} bought ${data.skin_name} for ${formatRevenue(data.price_paid)}.`;
    await loadOverview();
    window.setTimeout(() => purchaseModal.close(), 1200);
  } catch (error) {
    purchaseStatus.textContent = "Could not record the purchase.";
    purchasing = false;
    purchaseButton.disabled = false;
  }
});
