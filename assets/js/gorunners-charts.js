const supportedTypes = new Set(['bar', 'line', 'doughnut']);

function readChartModel(canvas) {
    const model = JSON.parse(canvas.dataset.gorunnersChart);
    const labels = model && model.labels;
    const datasets = model && model.datasets;
    if (!model || !supportedTypes.has(model.type)
        || !Array.isArray(labels) || !labels.length || !labels.every(label => typeof label === 'string')
        || !Array.isArray(datasets) || !datasets.length
        || !datasets.every(dataset => dataset && typeof dataset.label === 'string'
            && Array.isArray(dataset.data) && dataset.data.length === labels.length
            && dataset.data.every(value => value === null || Number.isFinite(value)))) {
        throw new Error('Invalid GoRunners chart data');
    }
    return model;
}

function chartTheme(canvas) {
    const styles = getComputedStyle(canvas);
    const token = (name, fallback) => styles.getPropertyValue(name).trim() || fallback;
    return {
        text: token('--business-ui-muted-strong', '#e4e4e4'),
        grid: token('--business-ui-border-strong', 'rgba(255,255,255,.18)'),
        panel: token('--business-panel', '#262626'),
        colors: [
            token('--business-accent', token('--rh-yellow', '#f4b120')),
            token('--business-muted', '#bdbdbd'),
            '#888888', '#dfdfdf', '#696969', '#f8d174'
        ]
    };
}

function chartConfig(model, theme) {
    const circle = model.type === 'doughnut';
    const horizontal = model.indexAxis === 'y';
    const valueAxis = horizontal ? 'x' : 'y';
    const categoryAxis = horizontal ? 'y' : 'x';
    const datasets = model.datasets.map((dataset, index) => {
        const color = theme.colors[index % theme.colors.length];
        const series = {label: dataset.label, data: dataset.data, backgroundColor: color, borderColor: color};
        if (circle) {
            series.backgroundColor = model.labels.map((_, position) => theme.colors[position % theme.colors.length]);
            series.borderColor = theme.panel;
            series.borderWidth = 2;
        } else if (model.type === 'line') {
            series.borderWidth = 2;
            series.pointRadius = model.labels.length > 31 ? 0 : 2;
            series.spanGaps = false;
        } else {
            series.borderWidth = 0;
            series.maxBarThickness = 30;
        }
        return series;
    });
    const options = {
        responsive: true,
        animation: false,
        locale: 'pt-BR',
        indexAxis: horizontal ? 'y' : 'x',
        aspectRatio: circle ? 1.8 : horizontal ? 1.35 : 2.5,
        plugins: {
            legend: {
                display: circle || datasets.length > 1,
                labels: {color: theme.text, boxWidth: 10}
            },
            tooltip: {
                backgroundColor: theme.panel, borderColor: theme.grid, borderWidth: 1,
                titleColor: theme.text, bodyColor: theme.text
            }
        }
    };
    if (!circle) {
        options.scales = {
            [valueAxis]: {beginAtZero: true, stacked: false, ticks: {color: theme.text}, grid: {color: theme.grid}},
            [categoryAxis]: {
                stacked: false,
                ticks: {color: theme.text, autoSkip: true, maxTicksLimit: horizontal ? 16 : 9, maxRotation: 0},
                grid: {display: false}
            }
        };
    }
    return {data: {labels: model.labels, datasets}, options};
}

function renderChart(canvas, Chart) {
    const display = canvas.style.display;
    const visibility = canvas.style.visibility;
    try {
        const model = readChartModel(canvas);
        if (!canvas.getContext('2d')) return;
        const {data, options} = chartConfig(model, chartTheme(canvas));
        const revealAfterDraw = {
            id: 'gorunners-chart-ready',
            afterRender(chart) {
                if (chart.width > 0 && chart.height > 0) {
                    canvas.hidden = false;
                    canvas.style.visibility = visibility;
                }
            }
        };

        // Give Chart.js a measurable canvas without displaying an empty chart.
        canvas.style.visibility = 'hidden';
        canvas.style.display = 'block';
        new Chart(canvas, {type: model.type, data, plugins: [revealAfterDraw]}, {options}, {darkmodeOff: null});
    } catch {
        canvas.hidden = true;
        canvas.style.display = display;
        canvas.style.visibility = visibility;
    }
}

async function drawCharts() {
    const canvases = document.querySelectorAll('canvas[data-gorunners-chart]');
    if (!canvases.length) return;
    try {
        const {Chart} = await import('/assets/js/chart.es.min.js');
        for (const canvas of canvases) renderChart(canvas, Chart);
    } catch {
        // The tables render independently of the optional chart bundle.
    }
}

drawCharts();
