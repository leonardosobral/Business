const panel = document.querySelector("[data-challenge-daily-stats]");
const charts = panel?.querySelectorAll("[data-challenge-daily-chart]");

if (charts?.length) {
    const rows = Array.from(panel.querySelectorAll("[data-challenge-date]"));
    const daysByDate = new Map(rows.map((row) => [row.dataset.challengeDate, {
        registrations: Number(row.cells[1].textContent.trim()),
        activities: Number(row.cells[2].textContent.trim())
    }]));
    let dates = Array.from(daysByDate.keys());
    const recentThrough = panel.dataset.challengeRecentThrough;
    if (recentThrough) {
        const today = Date.parse(`${recentThrough}T00:00:00Z`);
        const dayInMs = 24 * 60 * 60 * 1000;
        dates = Array.from({ length: 14 }, (_, index) =>
            new Date(today - (13 - index) * dayInMs).toISOString().slice(0, 10));
    }
    const values = (metric) => dates.map((date) => daysByDate.get(date)?.[metric] ?? 0);
    const labels = dates.map((date) => date.slice(5).split("-").reverse().join("/"));
    const fullDates = dates.map((date) => date.split("-").reverse().join("/"));
    const colors = getComputedStyle(panel);
    const accent = colors.getPropertyValue("--business-accent").trim() || "#f4b120";
    const muted = colors.getPropertyValue("--business-muted").trim() || "#bdbdbd";
    const datasets = {
        registrations: { label: "Inscrições", data: values("registrations"), backgroundColor: "#d9d9d9", borderRadius: 3 },
        activities: { label: "Atividades registradas", data: values("activities"), backgroundColor: accent, borderRadius: 3 }
    };

    try {
        const { Chart } = await import("/assets/js/chart.es.min.js");
        for (const canvas of charts) {
            new Chart(canvas, {
                type: "bar",
                data: { labels, datasets: [datasets[canvas.dataset.challengeDailyChart]] }
            }, {
                responsive: true,
                maintainAspectRatio: false,
                interaction: { mode: "index", intersect: false },
                plugins: {
                    legend: { display: false },
                    tooltip: { callbacks: { title: (points) => fullDates[points[0].dataIndex] } }
                },
                scales: {
                    x: { grid: { display: false }, ticks: { color: muted, maxRotation: 0, maxTicksLimit: 12 } },
                    y: { beginAtZero: true, grid: { color: "rgba(255,255,255,.1)" }, ticks: { color: muted, precision: 0 } }
                }
            });
            canvas.dataset.ready = "true";
        }
    } catch (error) {
        panel.querySelector("[data-challenge-chart-area]").hidden = true;
        panel.querySelector("details").open = true;
        console.error("Não foi possível montar o gráfico diário do desafio.", error);
    }
}
