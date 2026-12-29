const sidenav = document.getElementById("main-sidenav");
const sidenavInstance = sidenav ? mdb.Sidenav.getOrCreateInstance(sidenav) : null;
const SIDENAV_DESKTOP_BREAKPOINT = 1200;

let innerWidth = null;

const setMode = (e) => {
  // Check necessary for Android devices
  if (window.innerWidth === innerWidth) {
    return;
  }

  innerWidth = window.innerWidth;

  if (!sidenavInstance) {
    return;
  }

  if (window.innerWidth < SIDENAV_DESKTOP_BREAKPOINT) {
    sidenavInstance.changeMode("over");
    sidenavInstance.hide();
  } else {
    sidenavInstance.changeMode("side");
    sidenavInstance.show();
  }
};

setMode();

// Event listeners
window.addEventListener("resize", setMode);

const searchFocus = document.getElementById('search-focus');
const keys = [
  { keyCode: 'AltLeft', isTriggered: false },
  { keyCode: 'ControlLeft', isTriggered: false },
];

window.addEventListener('keydown', (e) => {
  if (!searchFocus) {
    return;
  }

  keys.forEach((obj) => {
    if (obj.keyCode === e.code) {
      obj.isTriggered = true;
    }
  });

  const shortcutTriggered = keys.filter((obj) => obj.isTriggered).length === keys.length;

  if (shortcutTriggered) {
    searchFocus.focus();
  }
});

window.addEventListener('keyup', (e) => {
  keys.forEach((obj) => {
    if (obj.keyCode === e.code) {
      obj.isTriggered = false;
    }
  });
});

const chartMarketingSourcesOption = {
  options: {
    plugins: {
      legend: { position: "right", labels: { boxWidth: 10 } },
      tooltip: {
        callbacks: {
          label: function (context) {
            return " WATTS: " + context.formattedValue;
          },
        },
      },
    },
  },
};

// Chart devices 1
const dataChartMarketingSources = {
  type: "pie",
  data: {
    labels: ["Kitchen", "Bedroom", "Living room"],
    datasets: [
      {
        label: "Energy consumption",
        data: [81, 53, 35],
      },
    ],
  },
};

const marketingChart = document.getElementById("chart-consumption-by-room");
if (marketingChart) {
  window.BusinessVisuals.chart(mdb.Chart, marketingChart, {...dataChartMarketingSources, ...chartMarketingSourcesOption});
}
