const test = require('node:test');
const assert = require('node:assert/strict');
const {readFileSync} = require('node:fs');
const {resolve} = require('node:path');
const vm = require('node:vm');

function fixture(theme = 'dark') {
    const canvases = [];
    const waiting = new Set();
    const listeners = new Map();
    let resize;
    const document = {
        documentElement: {dataset: {mdbTheme: theme}},
        querySelectorAll: () => canvases.filter(el => 'businessVisual' in el.dataset),
        addEventListener: (name, fn) => listeners.set(name, fn)
    };
    class ResizeObserver {
        constructor(fn) { resize = fn; }
        observe(el) { waiting.add(el); }
        unobserve(el) { waiting.delete(el); }
    }
    const style = {getPropertyValue(name) {
        if (name === '--business-panel') return document.documentElement.dataset.mdbTheme === 'light' ? '#fefefe' : '#252525';
        return '';
    }};
    const env = {document, ResizeObserver, getComputedStyle: () => style};
    env.window = env;
    for (const script of ['business-visuals', 'ads-performance-dashboard']) {
        vm.runInNewContext(readFileSync(resolve(__dirname, '../../assets/js/' + script + '.js'), 'utf8'), env);
    }
    return {
        env, waiting,
        canvas() {
            const el = {dataset: {}, getClientRects() { return this.hidden ? [] : [{}]; }};
            canvases.push(el);
            return el;
        },
        change(next) {
            document.documentElement.dataset.mdbTheme = next;
            listeners.get('business:themechange')({detail: {theme: next}});
        },
        show(target) {
            target.hidden = false;
            resize([{target, contentRect: {width: 400, height: 200}}]);
        }
    };
}

class Chart {
    constructor(canvas, definition, config, mode) {
        this.data = definition.data;
        this.options = config.options;
        this.updates = 0;
        assert.equal(mode.darkmodeOff, null);
    }
    update(data, config) {
        assert.equal(data, null);
        this.options = config.options;
        this.updates++;
    }
}

test('Ads reuses the chart and keeps hidden series, currency callbacks and current data', () => {
    const ui = fixture();
    const ads = ui.env.AdsPerformanceDashboard;
    const model = ads.buildChartConfig([{date: '2026-12-01', clicks: 8, impressions: 40, cost: 12}]);
    const instance = ads.drawChart(Chart, ui.canvas(), model);
    const costFormat = instance.options.scales.money.ticks.callback;
    const clicks = instance.data.datasets[1];
    clicks.hidden = true;
    assert.equal(clicks.borderColor, '#f4b120');
    ui.change('light');
    assert.equal(instance.updates, 1);
    assert.equal(instance.data.datasets[1], clicks);
    assert.equal(clicks.hidden, true);
    assert.equal(clicks.data[0], 8);
    assert.equal(clicks.borderColor, '#805000');
    assert.equal(instance.options.plugins.tooltip.backgroundColor, '#fefefe');
    assert.equal(instance.options.scales.money.ticks.callback, costFormat);
    assert.equal(instance.options.scales.x.grid.display, false);
    assert.equal(instance.options.plugins.legend.labels.usePointStyle, true);
    ui.change('dark');
    assert.equal(instance.updates, 2);
    assert.equal(clicks.borderColor, '#f4b120');
});

test('A concealed chart receives only the latest palette when its tab opens', () => {
    const ui = fixture('light');
    const canvas = ui.canvas();
    const model = {type: 'doughnut', data: {labels: ['A','B'], datasets: [{data:[1,2]}]}, options: {plugins: {legend: {}}}};
    const instance = ui.env.BusinessVisuals.chart(Chart, canvas, model);
    const series = model.data.datasets[0];
    assert.equal(series.borderColor, '#fefefe');
    canvas.hidden = true;
    for (const mode of ['dark', 'light', 'dark']) ui.change(mode);
    assert.equal(instance.updates, 0);
    assert.equal(ui.waiting.size, 1);
    ui.show(canvas);
    assert.equal(instance.updates, 1);
    assert.equal(ui.waiting.size, 0);
    assert.equal(series.borderColor, '#252525');
    assert.equal(series.backgroundColor[0], '#f4b120');
});
