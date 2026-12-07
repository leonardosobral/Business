// From the repository root: node _codex/tests/runpro-main-width/browser.cjs
const {chromium} = require('playwright');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const {readLayout, assertLayout} = require('./layout.cjs');

const sheets = ['mdb.min', 'style', 'business-ui', 'business-shell', 'runpro-navbar',
    'runpro-main-width', 'runpro-module-width'];
const links = sheets.map(name => '<link rel="stylesheet" href="/assets/css/'+name+'.css">').join('');
const widths = [320, 390, 768, 1199, 1200, 1440, 2160];
const content = '<div class="row g-3"><div class="col-12 col-md-6">Eventos</div>'
    + '<div class="col-12 col-md-6">Inscrições</div></div>'
    + '<form class="mx-auto" style="max-width:32rem"><label>Nome <input></label></form>'
    + '<div class="modal d-block"><div class="modal-dialog"><div class="modal-content">'
    + 'Aprovar solicitação</div></div></div>';

async function serve(route) {
    const {hostname, pathname, searchParams} = new URL(route.request().url());
    if (route.request().method() !== 'GET' || hostname !== 'width.test') return route.abort();
    if (pathname === '/') {
        const nav = searchParams.has('sidebar') ? '<nav id="main-sidenav"></nav>' : '';
        const main = searchParams.has('nested')
            ? '<main><div class="runpro-main-content">'+content+'</div></main>'
            : '<main class="runpro-main-content">'+content+'</main>';
        return route.fulfill({contentType: 'text/html; charset=utf-8', body: '<!doctype html><html>'
            + '<head><meta name="viewport" content="width=device-width,initial-scale=1">'+links+'</head>'
            + '<body><header class="business-shell-header">'+nav+'</header>'+main+'</body></html>'});
    }
    if (pathname.startsWith('/assets/') && fs.existsSync('.'+pathname)) return route.fulfill({path: '.'+pathname});
    return route.abort();
}

function gridGeometry() {
    const bounds = selector => document.querySelector(selector).getBoundingClientRect().toJSON();
    const row = bounds('.row');
    const first = bounds('.row > :first-child');
    const last = bounds('.row > :last-child');
    const form = bounds('form');
    const modal = bounds('.modal-dialog');
    return {row, first, last, form, modal};
}

(async () => {
    const browser = await chromium.launch({channel: 'chrome'});
    let cases = 0;
    try {
        for (const javaScriptEnabled of [false, true]) {
            const page = await browser.newPage({javaScriptEnabled});
            await page.route('**/*', serve);
            for (const options of ['', 'sidebar', 'nested', 'nested&sidebar']) {
                await page.goto('https://width.test/?'+options);
                for (const width of widths) {
                    const id = [width, options, 'JS='+javaScriptEnabled].join(' ');
                    await page.setViewportSize({width, height: 850});
                    const layout = await page.evaluate(readLayout);
                    assertLayout(layout, id);
                    const {row, first, last, form, modal} = await page.evaluate(gridGeometry);
                    assert.ok(row.left >= layout.left-1 && row.right <= layout.right+1, id+' grid fits');
                    assert.ok(Math.abs(first.left-row.left) <= 1 && Math.abs(last.right-row.right) <= 1, id+' grid edges');
                    assert.ok(Math.abs(first.width-last.width) <= 1, id+' equal columns');
                    if (width >= 768) {
                        assert.ok(Math.abs(first.right-last.left) <= 1 && first.top === last.top, id+' side by side');
                        assert.ok(form.width <= 512 && modal.width <= 500, id+' locally bounded widths');
                    } else {
                        assert.ok(first.left === last.left && last.top > first.top, id+' stacked columns');
                    }
                    const middle = (layout.contentLeft+layout.contentRight)/2;
                    assert.ok(Math.abs((form.left+form.right)/2-middle) <= 1, id+' form centered inside main');
                    assert.ok(Math.abs((modal.left+modal.right)/2-width/2) <= 1, id+' dialog centered in overlay');
                    cases++;
                }
            }
            await page.close();
        }
        console.log(cases+' viewport, sidebar, grid and bounded form/dialog checks passed.');
    } finally {
        await browser.close();
    }
})().catch(error => { console.error(error); process.exitCode=1; });
