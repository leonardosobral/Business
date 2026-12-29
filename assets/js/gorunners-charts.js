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

function chartConfig(model) {
    const circle = model.type === 'doughnut';
    const horizontal = model.indexAxis === 'y';
    const valueAxis = horizontal ? 'x' : 'y';
    const categoryAxis = horizontal ? 'y' : 'x';
    const datasets = model.datasets.map(dataset => {
        const series = {label: dataset.label, data: dataset.data};
        if (circle) {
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
                labels: {boxWidth: 10}
            }
        }
    };
    if (!circle) {
        options.scales = {
            [valueAxis]: {beginAtZero: true, stacked: false},
            [categoryAxis]: {
                stacked: false,
                ticks: {autoSkip: true, maxTicksLimit: horizontal ? 16 : 9, maxRotation: 0},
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
        const {data, options} = chartConfig(model);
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
        window.BusinessVisuals.chart(Chart, canvas, {type: model.type, data, plugins: [revealAfterDraw], options});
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
