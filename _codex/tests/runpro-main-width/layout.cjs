const assert = require('node:assert/strict');

// This function also runs inside Chromium. Use the layout viewport so scrollbars
// and device pixel ratio have no bearing on the expected right edge.
function readLayout(contentSelector = '.runpro-main-content') {
    const main = document.querySelector('main');
    if (!main) return null;
    const wrapper = main.matches(contentSelector) ? main : main.querySelector(':scope > ' + contentSelector);
    const viewport = document.documentElement.clientWidth;
    const sidebar = parseFloat(getComputedStyle(main).getPropertyValue('--business-sidebar-width'));
    const expectedLeft = document.querySelector('.business-shell-header #main-sidenav') && matchMedia('(min-width: 1200px)').matches ? sidebar : 0;
    const rect = main.getBoundingClientRect();
    const content = wrapper?.getBoundingClientRect();
    const panels = ['study-page', 'saude-eventos-shell', 'rp-events', 'rp-insc', 'verified-page',
        'yt-manager', 'audience-page', 'event-interest', 'ou-page', 'comparador-admin', 'awin-admin', 'geo-guide'];
    const undersized = [];
    if (wrapper && viewport >= 1440) {
        for (const panel of wrapper.querySelectorAll(panels.map(name => '.' + name).join(','))) {
            if (!panel.getClientRects().length) continue;
            const parent = panel.parentElement;
            const style = getComputedStyle(parent);
            const available = parent.clientWidth - parseFloat(style.paddingLeft) - parseFloat(style.paddingRight);
            const actual = panel.getBoundingClientRect().width;
            if (Math.abs(actual - available) > 1) undersized.push({panel: panel.className, actual, available});
        }
    }
    return {
        viewport, expectedLeft, undersized,
        overflow: document.documentElement.scrollWidth - viewport,
        left: rect.left, right: rect.right,
        contentLeft: content?.left, contentRight: content?.right,
        gutterLeft: wrapper && parseFloat(getComputedStyle(wrapper).paddingLeft),
        gutterRight: wrapper && parseFloat(getComputedStyle(wrapper).paddingRight)
    };
}

function assertLayout(layout, context) {
    assert.ok(layout && Number.isFinite(layout.contentLeft), context + ': missing main layout wrapper');
    assert.ok(Math.abs(layout.left - layout.expectedLeft) <= 1, context + ': left edge or sidebar offset ' + JSON.stringify(layout));
    assert.ok(Math.abs(layout.right - layout.viewport) <= 1, context + ': main right edge ' + JSON.stringify(layout));
    assert.ok(Math.abs(layout.contentLeft - layout.left) <= 1 && Math.abs(layout.contentRight - layout.right) <= 1,
        context + ': content must span the available main ' + JSON.stringify(layout));
    assert.ok(layout.gutterLeft >= 0 && layout.gutterLeft <= 40 && layout.gutterLeft === layout.gutterRight,
        context + ': uneven or excessive gutters ' + JSON.stringify(layout));
    assert.ok(layout.overflow <= 1, context + ': horizontal overflow ' + JSON.stringify(layout));
    assert.deepEqual(layout.undersized, [], context + ': operational panel width');
}

module.exports = {readLayout, assertLayout};
