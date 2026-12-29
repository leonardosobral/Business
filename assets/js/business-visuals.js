// Canvas pixels do not inherit CSS changes. Keep the live data and chart instances.
(() => {
    'use strict';

    function palette() {
        const root = document.documentElement;
        const light = root.dataset.mdbTheme === 'light';
        const style = getComputedStyle(root);
        const color = (name, fallback) => style.getPropertyValue('--business-' + name).trim() || fallback;
        const accent = color('accent', '#f4b120');
        const link = color('link', light ? '#805000' : accent);
        const muted = color('muted', light ? '#525252' : '#bdbdbd');
        return {
            text: color('text', light ? '#151515' : '#fafafa'),
            panel: color('panel', light ? '#fff' : '#262626'),
            grid: color('ui-border-strong', light ? '#dadada' : '#494949'),
            link, muted, accent,
            traffic: light ? '#006579' : '#62c7d8',
            trafficFill: light ? 'rgba(0,101,121,.72)' : 'rgba(98,199,216,.62)',
            audience: light ? '#225f9d' : '#81b8f4',
            money: color('success', light ? '#11643b' : '#73c99b'),
            series: light
                ? [link, muted, '#917000', '#222222', '#707070', '#aa5700']
                : [accent, muted, '#909090', '#dfdfdf', '#a07831', '#f8d174']
        };
    }

    // A hidden tab has no drawing area. Observe it only until it is shown again.
    const redraw = new WeakMap();
    const deferred = typeof ResizeObserver === 'function' && new ResizeObserver(entries => {
        for (const {target, contentRect} of entries) {
            if (!contentRect.width || !contentRect.height) continue;
            deferred.unobserve(target);
            redraw.get(target)?.(palette());
        }
    });
    function onThemeChange(element, paint) {
        redraw.set(element, paint);
        element.dataset.businessVisual = '';
    }
    document.addEventListener('business:themechange', () => {
        const elements = document.querySelectorAll('[data-business-visual]');
        if (!elements.length) return;
        const colors = palette();
        elements.forEach(element => {
            const paint = redraw.get(element);
            if (!paint) return;
            if (deferred && !element.getClientRects().length) {
                deferred.observe(element);
                return;
            }
            if (deferred) deferred.unobserve(element);
            paint(colors);
        });
    });

    function chart(Chart, canvas, model, tones = []) {
        const {options, ...definition} = model;
        const {type, data} = definition;
        const circular = type === 'doughnut' || type === 'pie';
        function apply(colors) {
            data.datasets.forEach((dataset, index) => {
                if (circular) {
                    dataset.backgroundColor = data.labels.map((_, i) => colors.series[i % colors.series.length]);
                    dataset.borderColor = colors.panel;
                } else {
                    const tone = tones[index];
                    const color = colors[tone] || colors.series[index % colors.series.length];
                    dataset.borderColor = color;
                    dataset.backgroundColor = tone === 'traffic' ? colors.trafficFill : color;
                }
            });
            options.color = colors.text;
            for (const [id, axis] of Object.entries(options.scales || {})) {
                if (axis.display === false) continue;
                axis.ticks = {...axis.ticks, color: id === 'money' ? colors.money : colors.muted};
                axis.grid = {...axis.grid, color: colors.grid};
            }
            const plugins = options.plugins;
            plugins.legend.labels = {...plugins.legend.labels, color: colors.text};
            plugins.tooltip = {
                ...plugins.tooltip, backgroundColor: colors.panel, borderColor: colors.grid,
                borderWidth: 1, titleColor: colors.text, bodyColor: colors.text
            };
        }
        apply(palette());
        // MDB's automatic observer reads localStorage.theme independently of Business.
        const instance = new Chart(canvas, definition, {options}, {darkmodeOff: null});
        onThemeChange(canvas, colors => {
            apply(colors);
            instance.update(null, {options});
        });
        return instance;
    }

    window.BusinessVisuals = {chart, palette, onThemeChange};
})();
