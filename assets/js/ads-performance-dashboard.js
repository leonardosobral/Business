(function (root, factory) {
    const dashboard = factory();

    if (typeof module === "object" && module.exports) {
        module.exports = dashboard;
    } else {
        root.AdsPerformanceDashboard = dashboard;
    }
})(typeof globalThis !== "undefined" ? globalThis : this, function () {
    "use strict";

    function number(value) {
        const parsed = Number(value);
        return Number.isFinite(parsed) ? parsed : 0;
    }

    function summarize(rows) {
        const totals = (Array.isArray(rows) ? rows : []).reduce(function (summary, row) {
            summary.impressions += number(row.impressions);
            summary.clicks += number(row.clicks);
            summary.billableClicks += number(row.billableClicks);
            summary.cost += number(row.cost);
            return summary;
        }, { impressions: 0, clicks: 0, billableClicks: 0, cost: 0 });

        totals.cost = Math.round((totals.cost + Number.EPSILON) * 100) / 100;
        totals.ctr = totals.impressions > 0 ? totals.clicks * 100 / totals.impressions : 0;
        totals.averageCpc = totals.billableClicks > 0 ? totals.cost / totals.billableClicks : 0;
        return totals;
    }

    function percentageChange(current, previous) {
        const currentValue = number(current);
        const previousValue = number(previous);
        if (previousValue === 0) return currentValue === 0 ? 0 : 100;
        return (currentValue - previousValue) * 100 / previousValue;
    }

    function shortDate(value) {
        const parts = String(value || "").split("-");
        return parts.length === 3 ? parts[2] + "/" + parts[1] : String(value || "");
    }

    function buildChartConfig(rows) {
        const safeRows = Array.isArray(rows) ? rows : [];
        return {
            type: "bar",
            data: {
                labels: safeRows.map(function (row) { return shortDate(row.date); }),
                datasets: [
                    {
                        label: "Impressões",
                        data: safeRows.map(function (row) { return number(row.impressions); }),
                        yAxisID: "traffic",
                        borderWidth: 1,
                        borderRadius: 3
                    },
                    {
                        label: "Cliques",
                        data: safeRows.map(function (row) { return number(row.clicks); }),
                        yAxisID: "traffic",
                        type: "line",
                        borderWidth: 3,
                        pointRadius: 3,
                        pointHoverRadius: 5,
                        tension: 0.25
                    },
                    {
                        label: "Investimento",
                        data: safeRows.map(function (row) { return number(row.cost); }),
                        yAxisID: "money",
                        type: "line",
                        borderDash: [5, 4],
                        borderWidth: 2,
                        pointRadius: 2,
                        tension: 0.25
                    }
                ]
            },
            options: {
                responsive: true,
                maintainAspectRatio: false,
                interaction: { mode: "index", intersect: false },
                plugins: {
                    legend: {
                        labels: { usePointStyle: true }
                    },
                    tooltip: {
                        callbacks: {
                            label: function (context) {
                                if (context.dataset.yAxisID === "money") {
                                    return context.dataset.label + ": " + number(context.parsed.y).toLocaleString("pt-BR", { style: "currency", currency: "BRL" });
                                }
                                return context.dataset.label + ": " + number(context.parsed.y).toLocaleString("pt-BR");
                            }
                        }
                    }
                },
                scales: {
                    y: { display: false },
                    x: {
                        grid: { display: false },
                        ticks: { maxRotation: 0, autoSkip: true, maxTicksLimit: 10 }
                    },
                    traffic: {
                        beginAtZero: true,
                        position: "left",
                        ticks: { precision: 0 }
                    },
                    money: {
                        beginAtZero: true,
                        position: "right",
                        grid: { drawOnChartArea: false },
                        ticks: {
                            callback: function (value) {
                                return number(value).toLocaleString("pt-BR", { style: "currency", currency: "BRL", maximumFractionDigits: 0 });
                            }
                        }
                    }
                }
            }
        };
    }

    function toMdbChartArguments(config) {
        return [
            { type: config.type, data: config.data },
            config.options
        ];
    }

    return {
        drawChart: function (Chart, canvas, config) {
            return window.BusinessVisuals.chart(Chart, canvas, config, ['traffic', 'link', 'money']);
        },
        summarize: summarize,
        percentageChange: percentageChange,
        buildChartConfig: buildChartConfig,
        toMdbChartArguments: toMdbChartArguments
    };
});
