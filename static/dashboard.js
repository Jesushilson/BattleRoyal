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
