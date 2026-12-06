// Run with playwright-core, Chrome, and the sibling RoadRunners checkout available.
// NODE_PATH=/path/to/node_modules node _codex/tests/gorunners-map-browser.cjs
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { chromium } = require('playwright-core');

const app = path.resolve(__dirname, '../../ads/gorunners');
const leaflet = path.resolve(__dirname, '../../../RoadRunners/maratonadefloripa/assets');
const h3 = require(path.join(app, 'vendor/h3-js.umd.js'));
const source = name => fs.readFileSync(path.join(app, name), 'utf8');
const origin = 'https://gr-selector.test';
const picker = source('zone_map.cfm').replace(/^<cfif .*?<\/cfif>/, '').replace(/<cfparam\b[^>]*>/g, '');
function withPicker(html, simulation) {
    const conditions = {zoneMapDemo: simulation, zoneMapSelectionOnly: false};
    const enabled = [];
    const pieces = picker.split(/(<cfif !?zoneMap\w+>|<cfelse>|<\/cfif>)/);
    const rendered = pieces.filter(piece => {
        const open = piece.match(/^<cfif (!?)(zoneMap\w+)>$/);
        if (open) enabled.push(open[1] ? !conditions[open[2]] : conditions[open[2]]);
        else if (piece === '<cfelse>') enabled[enabled.length - 1] = !enabled.at(-1);
        else if (piece === '</cfif>') enabled.pop();
        else return enabled.every(Boolean);
        return false;
    }).join('');
    return html.replace('<cfinclude template="zone_map.cfm"/>', rendered)
        .replace(/<\/?cfoutput>|<cfset zoneMapDemo=(?:true|false)>/g, '')
        .replace(/(action|data-scope|value|data-initial-ids)="#[^"]*#"/g, '$1=""');
}
const demo = withPicker(source('demo.cfm').match(/<main\b[\s\S]*?<\/main>\s*<script[^>]*demo\.js[^>]*><\/script>/)[0], true);
const sale = withPicker(source('workspace.cfm').match(/<form\b[^>]*id="zone-sale"[^>]*>[\s\S]*?<\/form>/)[0], false)
    .replace('name="zone_csrf" value=""', 'name="zone_csrf" value="fixture-csrf"');
assert(!/<cf(?:if|else|set|include|output)\b/i.test(demo + sale), 'fixture contém condições CFML sem renderizar');
const tile = Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVQIHWP4z8DwHwAFAAH/iZk9HQAAAABJRU5ErkJggg==', 'base64');

async function selection(page, expected) {
    const input = page.locator('#zone-hex-ids');
    const actual = JSON.parse(await input.inputValue());
    assert(actual.every(id => h3.isValidCell(id) && h3.getResolution(id) === 9));
    assert.deepEqual([...actual].sort(), [...expected].sort());
    assert.match(await page.locator('#zone-count').textContent(), new RegExp('^' + actual.length + '\\b'));
}

async function clickCell(page, id) {
    const position = await page.evaluate(latLng => {
        const p = window.fixtureMap.latLngToContainerPoint(latLng);
        return { x: p.x, y: p.y };
    }, h3.cellToLatLng(id));
    await page.locator('#zone-map').click({position});
}

async function paintedCellAlpha(page, id) {
    return page.evaluate(async cell => {
        // Sample inside the hexagon, away from its outline and the center inspection marker.
        await new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(resolve)));
        const map = window.fixtureMap, canvas = document.querySelector('#zone-map .leaflet-overlay-pane canvas');
        const center = map.latLngToContainerPoint(h3.cellToLatLng(cell));
        const vertex = map.latLngToContainerPoint(h3.cellToBoundary(cell)[0]);
        const point = center.add(vertex.subtract(center).multiplyBy(.45));
        const frame = map.getContainer().getBoundingClientRect(), bitmap = canvas.getBoundingClientRect();
        const x = Math.round((frame.left + point.x - bitmap.left) * canvas.width / bitmap.width);
        const y = Math.round((frame.top + point.y - bitmap.top) * canvas.height / bitmap.height);
        return canvas.getContext('2d').getImageData(x, y, 1, 1).data[3];
    }, id);
}

async function centerCell(page) {
    const [lat, lng] = await page.evaluate(() => {
        const center = window.fixtureMap.getCenter();
        return [center.lat, center.lng];
    });
    return h3.latLngToCell(lat, lng, 9);
}

async function renderedCells(page) {
    return page.evaluate(() => {
        const cells = [], map = window.fixtureMap, size = map.getSize();
        map.eachLayer(layer => {
            if (!(layer instanceof L.Polygon) || (!layer.options.opacity && !layer.options.fillOpacity)) return;
            const center = layer.getBounds().getCenter();
            const point = map.latLngToContainerPoint(center);
            cells.push({
                id: h3.latLngToCell(center.lat, center.lng, 9),
                stroke: layer.options.color,
                fill: layer.options.fillColor,
                blocked: Boolean(layer.options.dashArray),
                onScreen: point.x > 50 && point.x < size.x - 15 && point.y > 15 && point.y < size.y - 20
            });
        });
        return cells;
    });
}

async function openFilters(page) {
    const filters = page.locator('#zone-filters');
    if (!await filters.evaluate(el => el.open)) await filters.locator('summary').click();
}

async function setFilter(page, field, value) {
    await openFilters(page);
    if (typeof value === 'boolean') await field.setChecked(value);
    else await field.fill(value);
    await page.locator('#zone-close-filters').click();
}

async function locate(page, value) {
    await page.locator('#zone-place').fill(value);
    await page.locator('#zone-place').press('Enter');
    await page.waitForFunction(() => !document.querySelector('#zone-status').textContent.includes('…'));
}

function inventoryFixture(url, rows, omitted, occupancyDetail, activityIssue) {
    const [w,s,e,n] = url.searchParams.get('bbox').split(',').map(Number);
    const ids = h3.polygonToCells([[[w,s],[e,s],[e,n],[w,n],[w,s]]], 9, true);
    const starts_on = url.searchParams.get('starts_on');
    const ends_on = url.searchParams.get('ends_on');
    const byId = new Map(rows.map(row => [row.hex_id, row]));
    const overlaps = interval => interval && interval.start < ends_on && starts_on < interval.end;
    const period = url.searchParams.get('activity_period');
    const year = Number(url.searchParams.get('activity_year'));
    assert(['all','7d','30d','90d','180d','365d','year'].includes(period));
    assert.equal(Boolean(year), period === 'year');
    const hexes = ids.filter(id => id !== omitted).map(hex_id => {
        const {name, nameHold, samples, ...row} = byId.get(hex_id) || {};
        const sample = samples?.[period === 'year' ? year : period] || [period === 'all' ? row.passes_total || 0 : 0, 0];
        const movement = activityIssue ? {} : {period_passes:sample[0], unique_runners:sample[1]};
        return {
            hex_id, tier_id:'base', tier_label:'Base', daily_brl:2.5, traffic:0, passes_total:0,
            zone_occupied:false, held:false, naming_right_until:overlaps(name) ? name.end : '',
            naming_right_held:occupancyDetail && Boolean(overlaps(nameHold)), ...row, ...movement
        };
    });
    return {hexes, window:{starts_on, ends_on}, occupancy_detail:occupancyDetail, activity:{period,year,available:!activityIssue,reason:activityIssue}};
}

async function inventoryReady(page) {
    await page.waitForFunction(() => document.getElementById('zone-status').textContent.includes('consultada'));
}

async function run() {
    const server = await chromium.launchServer({channel: process.env.PLAYWRIGHT_CHANNEL || 'chrome', headless: true});
    const child = server.process();
    console.log('Temporary browser', child.pid, 'started', new Date().toISOString());
    const close = () => server.close().catch(() => {});
    for (const signal of ['SIGHUP','SIGINT','SIGTERM']) process.once(signal, close);
    try {
        const browser = await chromium.connect(server.wsEndpoint());
        const context = await browser.newContext({viewport:{width:Number(process.env.ZONE_TEST_WIDTH || 1100),height:900}, serviceWorkers:'block'});
        const page = await context.newPage();
        page.setDefaultTimeout(5000);
        await page.addInitScript(() => {
            window.fixtureGpsCalls = 0;
            Object.defineProperty(navigator, 'geolocation', {value:{
                getCurrentPosition(success) {
                    window.fixtureGpsCalls++;
                    success({coords:{latitude:-27.66732,longitude:-48.53119}});
                }
            }});
        });
        const errors = [], unexpected = [], inventory = [], quotes = [], quoteRoutes = [];
        let activityIssue = null;
        let saleLoads = 0, quoteResult = {error:'Este período excede o limite do produto.'};
        const ref = 'RHGR-' + 'c'.repeat(32);
        const quoteView = '/ads/gorunners/?ref=' + ref;
        const adminPath = '/administracao/gorunners/nova-zona.cfm';
        const adminForm = adminPath + '?conta=13';
        const adminQuoteView = adminForm + '&ref=' + ref;
        let rows = [], inventoryError = null, occupancyDetail = true, omitted = null, delayed = null, submitted = [];
        page.on('pageerror', error => errors.push(error.message));
        await context.route('**/*', async route => {
            const req = route.request(), url = new URL(req.url());
            if (url.origin === origin && url.searchParams.get('inventory') === '1') {
                inventory.push({method:req.method(), url});
                if (inventoryError) return route.fulfill({status:503, json:{code:inventoryError}});
                const response = inventoryFixture(url, rows, omitted, occupancyDetail, activityIssue);
                if (delayed) {
                    const gate = delayed;
                    delayed = null;
                    await gate.release.promise;
                    try { return await route.fulfill({json:response}); }
                    finally { gate.completed.resolve(); }
                }
                return route.fulfill({json:response});
            }
            if (url.origin === origin && ['/sale', adminPath].includes(url.pathname) && req.method() === 'POST') {
                assert.equal(req.headers().accept, 'application/json');
                const data = await new Response(req.postDataBuffer(), {headers:{'content-type':req.headers()['content-type']}}).formData();
                quotes.push(Object.fromEntries(data));
                quoteRoutes.push(url.pathname + url.search);
                return route.fulfill({status:quoteResult.reference ? 200 : 422, json:quoteResult});
            }
            if (url.origin === origin && [quoteView, adminQuoteView].includes(url.pathname + url.search)) {
                return route.fulfill({contentType:'text/html',body:'<h1>Cotação de zona</h1>'});
            }
            if (url.origin === origin && ['/demo','/sale', adminPath].includes(url.pathname)) {
                if (url.pathname === '/sale') saleLoads++;
                const form = url.pathname === adminPath
                    ? sale.replace('action=""', 'action="' + adminForm + '"').replace('data-scope=""', 'data-scope="admin-13-139"')
                    : sale.replace('data-scope=""', 'data-scope="13-139"');
                return route.fulfill({contentType:'text/html',body:'<!doctype html><meta charset="utf-8">' + (url.pathname === '/demo' ? demo :
                    form.replace('data-initial-ids=""', "data-initial-ids='" + JSON.stringify(submitted) + "'"))});
            }
            if (url.origin === origin && url.pathname === '/ads/gorunners/map.js') {
                // Observe Leaflet's normal projection so mouse clicks hit the genuine H3 cell centers.
                return route.fulfill({contentType:'application/javascript',body:
                    'L.Map.addInitHook(function(){window.fixtureMap=this});\n' + source('map.js')});
            }
            if (url.origin === origin && ['/ads/gorunners/vendor/h3-js.umd.js','/ads/gorunners/demo.js','/ads/gorunners/demo-traffic.js','/ads/gorunners/cidades.json','/ads/gorunners/place-search.js','/ads/gorunners/map.css'].includes(url.pathname)) {
                return route.fulfill({path:path.join(app,url.pathname.slice('/ads/gorunners/'.length))});
            }
            if (url.origin === origin && /^\/ads\/gorunners\/locais-ibge-(ac|dh|iq|rz)\.json$/.test(url.pathname)) {
                return route.fulfill({path:path.join(app,path.basename(url.pathname))});
            }
            if (url.hostname === 'unpkg.com' && url.pathname.startsWith('/leaflet@1.9.4/dist/')) {
                const css = url.pathname.endsWith('/leaflet.css');
                const body = css ? fs.readFileSync(path.join(leaflet,'css/leaflet.css'),'utf8').replace(/\r?\n/g,'\r\n')
                    : fs.readFileSync(path.join(leaflet,'js/leaflet.js'));
                return route.fulfill({headers:{'access-control-allow-origin':'*'},contentType:css?'text/css':'application/javascript',body});
            }
            if (url.hostname === 'tile.openstreetmap.org') return route.fulfill({contentType:'image/png',body:tile});
            unexpected.push(req.method() + ' ' + url.href);
            return route.abort();
        });

        await page.goto(origin + '/demo');
        await selection(page, []);
        const theme=await page.locator('#zone-map').evaluate(map => ({
            tiles:getComputedStyle(map.querySelector('.leaflet-tile-pane')).filter,
            cells:getComputedStyle(map.querySelector('.leaflet-overlay-pane')).filter
        }));
        assert.match(theme.tiles,/invert\(1\)/);
        assert.equal(theme.cells,'none');
        assert(await page.locator('#demo-start').isHidden(), 'o filtro de período deve iniciar recolhido');
        const showEmpty = page.locator('#zone-show-empty');
        assert.equal(await showEmpty.isChecked(), false);
        assert(await page.locator('#zone-activity-controls').isHidden());
        const examples = new Map(await page.evaluate(() => window.goRunnersDemoTraffic));
        assert(examples.size > 1 && [...examples.entries()].every(([id, count]) => h3.isValidCell(id) && h3.getResolution(id) === 9 && Number.isInteger(count) && count > 0));
        const initialGrid = await renderedCells(page);
        assert(initialGrid.length > 0 && initialGrid.every(cell => examples.has(cell.id)), 'a grade inicial só contém exemplos de passagens');
        const demoStart = page.locator('#demo-start'), demoEnd = page.locator('#demo-end');
        const originalStart = await demoStart.inputValue(), originalEnd = await demoEnd.inputValue();
        const demoName = examples.keys().next().value;
        const nameStyle = initialGrid.find(cell => cell.id === demoName);
        assert(nameStyle, 'o exemplo deve incluir uma área com direito de nome');
        await setFilter(page, demoEnd, new Date(Date.parse(originalEnd) + 86400000).toISOString().slice(0,10));
        await setFilter(page, demoStart, originalEnd);
        const later = (await renderedCells(page)).find(cell => cell.id === demoName);
        assert(later && later.stroke !== nameStyle.stroke, 'o direito de nome expira no início do dia de término');
        await setFilter(page, demoStart, originalStart);
        await setFilter(page, demoEnd, originalEnd);
        const firstFree = initialGrid.find(cell => cell.onScreen && !cell.blocked);
        assert(firstFree, 'a área inicial deve permitir experimentar uma seleção');
        const center = firstFree.id;
        assert(await page.locator('#zone-busy-demo').isVisible());
        const occupiedExample = initialGrid.find(cell => cell.blocked && cell.onScreen) || initialGrid.find(cell => cell.blocked);
        assert(occupiedExample, 'fixture precisa incluir um hexágono indisponível visível');
        if (!occupiedExample.onScreen) await locate(page, occupiedExample.id);
        await clickCell(page, occupiedExample.id);
        assert.match(await page.locator('#zone-feedback').textContent(), /simula uma área ocupada/);
        await selection(page, []);
        const ocean = h3.latLngToCell(-27.68, -48.38, 9);
        await locate(page, ocean);
        assert.equal(await centerCell(page), ocean);
        assert.deepEqual(await renderedCells(page), [], 'as águas a leste do Campeche não têm passagens no simulador');
        await clickCell(page, ocean);
        await page.locator('#zone-map').focus();
        await page.keyboard.press('Enter');
        await selection(page, []);
        await setFilter(page, showEmpty, true);
        assert((await renderedCells(page)).some(cell => cell.id === ocean));
        await clickCell(page, ocean);
        assert.match(await page.locator('#zone-feedback').textContent(), /\b0 passagens\b/);
        await selection(page, [ocean]);
        await page.locator('#zone-clear').click();
        await setFilter(page, showEmpty, false);
        await locate(page, center);
        await page.locator('#zone-map').focus();
        await page.keyboard.press('Enter');
        await selection(page,[center]);
        await page.locator('#zone-place').fill('Curitiba PR');
        await page.locator('#zone-search').click();
        await page.waitForFunction(() => document.getElementById('zone-search-status').textContent.includes('Curitiba (PR)'));
        await selection(page,[center]); // Locating a city must not replace the selection.
        const place = page.locator('#zone-place');
        await place.fill('Bairro Alto, Curitiba');
        await page.getByRole('option', {name:/Bairro Alto.*Curitiba/i}).click();
        assert.match(await page.locator('#zone-search-status').textContent(), /Bairro Alto, Curitiba/);
        await place.fill('copac, rio');
        await page.getByRole('option', {name:/Copacabana.*Rio de Janeiro/i}).waitFor();
        await place.press('ArrowDown');
        await place.press('Enter');
        assert.match(await page.locator('#zone-search-status').textContent(), /Copacabana, Rio de Janeiro \(RJ\)/);
        await selection(page,[center]);
        await page.locator('#zone-place').fill(center);
        await page.locator('#zone-place').press('Enter');
        assert.equal(await centerCell(page),center);

        assert.equal(await page.evaluate(() => window.fixtureGpsCalls), 0);
        await page.locator('#zone-locate').click();
        assert.equal(await page.evaluate(() => window.fixtureGpsCalls), 1);
        assert.match(await page.locator('#zone-search-status').textContent(), /sua localização/);
        await selection(page,[center]);
        await page.locator('#demo-example').click();
        const example = JSON.parse(await page.locator('#zone-hex-ids').inputValue());
        assert(example.length > 1);
        await selection(page,example);
        await page.locator('#demo-quote').click();
        assert(await page.locator('#demo-order').isVisible());
        await page.locator('#demo-edit').click();
        await selection(page,example);
        await page.locator('#demo-quote').click();
        for (let i=0;i<4;i++) await page.locator('#demo-next').click();
        assert.match(await page.locator('#demo-title').textContent(), /pagamento simulado aprovado/i);
        await page.reload();
        await selection(page,[]);
        assert.equal(inventory.length,0,'a demonstração consultou o inventário');
        console.log('PASS demo: grade dos trajetos, oceano sem passagens, teclado, edição e compra simulada');

        const startId = h3.latLngToCell(-27.66732,-48.53119,9);
        const trafficId = h3.gridRingUnsafe(startId,1)[4];
        const pastYear = new Date().getUTCFullYear()-1;
        const historical = {hex_id:trafficId, passes_total:970, traffic:0, daily_brl:4.75, samples:{all:[970,'<5'],[pastYear]:[14,7]}};
        const recentId = h3.gridRingUnsafe(startId,1)[0];
        rows = [historical,{hex_id:recentId, samples:{'7d':[12,'<5']}}];
        await page.goto(origin + '/sale');
        const liveCenter = await centerCell(page), near = h3.gridRingUnsafe(liveCenter,1);
        assert.equal(await showEmpty.isChecked(),false);
        await inventoryReady(page);
        assert.deepEqual((await renderedCells(page)).map(cell => cell.id),[trafficId]);
        const trafficAlpha = await paintedCellAlpha(page, trafficId);
        assert(trafficAlpha > 0 && trafficAlpha <= 16, 'muito preenchimento sobre as ruas: ' + trafficAlpha);
        assert.equal((await renderedCells(page))[0].stroke, '#61ce94');
        await clickCell(page,liveCenter);
        await page.locator('#zone-map').focus();
        await page.keyboard.press('Enter');
        await selection(page,[]);
        await clickCell(page,trafficId);
        await selection(page,[trafficId]);
        const selectedAlpha = await paintedCellAlpha(page, trafficId);
        assert(selectedAlpha > 150, 'a seleção deve permanecer destacada');
        console.log('PASS alpha do hexágono · passagens', trafficAlpha, '/ 255 · selecionado', selectedAlpha, '/ 255');
        assert.match(await page.locator('#zone-feedback').textContent(), /970 passagens/);
        assert.match(await page.locator('#zone-feedback').textContent(), /R\$\s*4,75/);
        assert.equal(await page.locator('#zone-inspect-id').textContent(), trafficId);
        assert.equal(await page.locator('#zone-inspect-passes').textContent(), '970');
        assert.match(await page.locator('#zone-inspect-price').textContent(), /R\$\s*4,75/);
        assert.equal(await page.locator('#zone-inspect-tier').textContent(), 'Base');
        assert.match(await page.locator('#zone-inspect-availability').textContent(), /Disponível para patrocínio/);
        assert.equal(await page.locator('#zone-inspect-runners').textContent(), 'Menos de 5');
        assert.equal(await page.locator('#zone-inspect-period').textContent(), 'Todo o histórico');
        const activitySelect = page.locator('#zone-activity-period'), activityYear = page.locator('#zone-activity-year');
        const dates = async () => [await page.locator('#zone-start').inputValue(), await page.locator('#zone-end').inputValue()];
        const originalDates = await dates();
        await activitySelect.selectOption('7d');
        await inventoryReady(page);
        assert.deepEqual((await renderedCells(page)).map(cell=>cell.id).sort(),[recentId,trafficId].sort());
        await selection(page,[trafficId]);
        assert.equal(await page.locator('#zone-inspect-passes').textContent(), '0');
        assert.equal(await page.locator('#zone-inspect-runners').textContent(), '0');
        assert.equal(await page.locator('#zone-inspect-period').textContent(), 'Últimos 7 dias');
        assert.match(await page.locator('#zone-inspect-price').textContent(), /4,75/);
        await clickCell(page,recentId);
        assert.equal(await page.locator('#zone-inspect-passes').textContent(), '12');
        assert.equal(await page.locator('#zone-inspect-runners').textContent(), 'Menos de 5');
        await clickCell(page,recentId);
        await activitySelect.selectOption('year');
        await activityYear.selectOption(String(pastYear));
        await inventoryReady(page);
        await clickCell(page,trafficId);
        assert.equal(await page.locator('#zone-inspect-period').textContent(), 'Ano de '+pastYear);
        assert.equal(await page.locator('#zone-inspect-passes').textContent(),'14');
        assert.equal(await page.locator('#zone-inspect-runners').textContent(),'7');
        await clickCell(page,trafficId);
        assert.deepEqual(await dates(),originalDates);
        assert.equal(await centerCell(page),liveCenter);

        // On a summary outage, a period's missing data is never rendered as zero or as lifetime traffic.
        activityIssue = 'unavailable';
        await activitySelect.selectOption('30d'); await inventoryReady(page);
        assert.equal(await page.locator('#zone-inspect-passes').textContent(),'Indisponível');
        assert(await page.locator('#zone-quote').isEnabled());
        assert(await page.locator('#zone-retry').isVisible());
        await activitySelect.selectOption('all'); await inventoryReady(page);
        assert.equal(await page.locator('#zone-inspect-passes').textContent(),'970');
        assert.equal(await page.locator('#zone-inspect-runners').textContent(),'Indisponível');
        activityIssue = 'busy';
        await activitySelect.selectOption('180d'); await inventoryReady(page);
        assert.match(await page.locator('#zone-status').textContent(),/limite.*aguarde 1 minuto/i);
        assert.match(await page.locator('#zone-inspect-price').textContent(),/4,75/);
        assert.match(await page.locator('#zone-inspect-availability').textContent(),/disponível para patrocínio/i);
        assert(await page.locator('#zone-quote').isEnabled());
        await selection(page,[trafficId]);
        activityIssue = 'zoom';
        await page.locator('#zone-retry').click();
        await page.waitForFunction(()=>document.querySelector('#zone-status').textContent.includes('Aproxime o mapa'));
        assert(await page.locator('#zone-retry').isHidden());
        activityIssue = null;
        await activitySelect.selectOption('all'); await inventoryReady(page);
        assert.equal(await page.locator('#zone-inspect-runners').textContent(),'Menos de 5');
        await setFilter(page, showEmpty, true);
        await clickCell(page,liveCenter);
        await selection(page,[trafficId,liveCenter]);
        assert.equal(await page.locator('#zone-inspect-runners').textContent(), '0');
        assert.equal(await page.locator('#zone-inspect-passes').textContent(), '0');
        await setFilter(page, showEmpty, false);
        assert.deepEqual((await renderedCells(page)).map(cell => cell.id).sort(),[trafficId,liveCenter].sort());
        await clickCell(page,liveCenter);
        await selection(page,[trafficId]);
        assert.deepEqual((await renderedCells(page)).map(cell => cell.id),[trafficId]);
        await page.locator('#zone-undo').click();
        await selection(page,[trafficId,liveCenter]);
        assert((await renderedCells(page)).some(cell => cell.id === liveCenter));
        await page.locator('#zone-clear').click();
        await setFilter(page, showEmpty, true);
        const ring = near;
        for (const id of ring) await clickCell(page,id);
        await selection(page,ring); // The center of the ring must remain empty.
        await clickCell(page,ring[1]);
        await selection(page,ring.filter(id => id !== ring[1]));
        await page.locator('#zone-clear').click();
        await clickCell(page,ring[0]);
        await clickCell(page,ring[3]);
        await selection(page,[ring[0],ring[3]]); // Two separated cells, with a gap.
        await page.locator('#zone-undo').click();
        await selection(page,[ring[0]]);
        await page.locator('#zone-clear').click();
        const start = new Date(); start.setUTCDate(start.getUTCDate()+14);
        const end = new Date(start); end.setUTCDate(end.getUTCDate()+7);
        const iso = date => date.toISOString().slice(0,10);
        const nameStart = new Date(start);
        nameStart.setUTCDate(nameStart.getUTCDate()+3);
        const nameInterval = {start:iso(nameStart), end:iso(end)};
        rows = [
            historical,
            {hex_id:near[0], held:true},
            {hex_id:near[1], zone_occupied:true},
            {hex_id:near[2], name:nameInterval},
            {hex_id:near[3], nameHold:nameInterval}
        ];
        await setFilter(page, showEmpty, false);
        await setFilter(page, page.locator('[name=zone_start]'), iso(start));
        await setFilter(page, page.locator('[name=zone_end]'), iso(end));
        await inventoryReady(page);
        assert(await page.locator('#zone-busy-demo').isHidden());
        const occupancyGrid = await renderedCells(page);
        assert.deepEqual(occupancyGrid.map(cell => cell.id).sort(), [...near.slice(0,4), trafficId].sort());
        await activitySelect.selectOption('365d'); await inventoryReady(page);
        assert.deepEqual((await renderedCells(page)).map(c=>c.id).sort(),near.slice(0,4).sort(),'ocupações continuam visíveis sem movimento no período');
        await activitySelect.selectOption('all'); await inventoryReady(page);
        const style = id => occupancyGrid.find(cell => cell.id === id);
        assert.notEqual(style(near[2]).stroke, style(trafficId).stroke, 'direito de nome tem sua indicação no mapa');
        assert.notEqual(style(near[2]).stroke, style(near[1]).stroke, 'direito de nome difere de bloqueio de compra');
        await clickCell(page,near[0]);
        assert.match(await page.locator('#zone-feedback').textContent(), /reserva temporária/i);
        await clickCell(page,near[1]);
        assert.match(await page.locator('#zone-feedback').textContent(), /patrocínio|patrocinad/i);
        await selection(page,[]);
        assert(await page.locator('#zone-quote').isDisabled());
        await clickCell(page,near[3]);
        assert.match(await page.locator('#zone-feedback').textContent(), /reserva do direito de nome/i);
        await selection(page,[near[3]]);
        await page.locator('#zone-clear').click();
        await clickCell(page,near[2]);
        assert.match(await page.locator('#zone-feedback').textContent(), /direito de nome/i);
        await selection(page,[near[2]]);
        await setFilter(page, showEmpty, true);
        await clickCell(page,liveCenter);
        await selection(page,[near[2],liveCenter]);
        assert(await page.locator('#zone-quote').isEnabled());
        const posted = await page.locator('#zone-sale').evaluate(form => {
            const data = new FormData(form);
            return {ids:JSON.parse(data.get('zone_hex_ids')), polygon:data.has('zone_area')};
        });
        assert.deepEqual(posted,{ids:[near[2],liveCenter],polygon:false});
        assert(inventory.some(req => req.method==='GET' && req.url.searchParams.get('bbox') &&
            req.url.searchParams.get('starts_on')===iso(start) && req.url.searchParams.get('ends_on')===iso(end)));
        await page.locator('#zone-clear').click();
        await setFilter(page, showEmpty, false);
        await setFilter(page, page.locator('[name=zone_end]'), nameInterval.start);
        await inventoryReady(page);
        const outsideDates = [trafficId,near[0],near[1]].sort();
        assert.deepEqual((await renderedCells(page)).map(cell => cell.id).sort(), outsideDates);
        await clickCell(page,trafficId);
        assert.match(await page.locator('#zone-feedback').textContent(), /970 passagens/);
        assert.match(await page.locator('#zone-feedback').textContent(), /R\$\s*4,75/);

        // The first reply contains naming rights; the second window ends before they begin.
        const staleResponse = page.waitForRequest(request => {
            const url = new URL(request.url());
            return url.searchParams.get('inventory') === '1' && url.searchParams.get('ends_on') === iso(end);
        });
        const slow = {release:Promise.withResolvers(), completed:Promise.withResolvers()};
        delayed = slow;
        try {
            await setFilter(page, page.locator('[name=zone_end]'), iso(end));
            await staleResponse;
            await setFilter(page, page.locator('[name=zone_end]'), nameInterval.start);
            await inventoryReady(page);
        } finally { slow.release.resolve(); }
        await slow.completed.promise;
        assert.deepEqual((await renderedCells(page)).map(cell => cell.id).sort(),outsideDates);
        await selection(page,[trafficId]);

        // An omitted cell must never become an available zero-priced default.
        omitted = trafficId;
        await setFilter(page, showEmpty, true);
        await setFilter(page, page.locator('[name=zone_end]'), iso(end));
        await inventoryReady(page);
        await selection(page,[]);
        assert(!(await renderedCells(page)).some(cell => cell.id === trafficId));
        await clickCell(page,trafficId);
        await selection(page,[]);
        omitted = null;
        occupancyDetail = false;
        const fallbackEnd = new Date(end);
        fallbackEnd.setUTCDate(fallbackEnd.getUTCDate()+3);
        await setFilter(page, page.locator('[name=zone_end]'), iso(fallbackEnd));
        await inventoryReady(page);
        await clickCell(page,near[0]);
        assert.match(await page.locator('#zone-feedback').textContent(), /sem identificar o tipo/i);
        await selection(page,[]);
        occupancyDetail = true;
        rows.push({hex_id:near[5], passes_total:-1});
        const invalidEnd = new Date(end);
        invalidEnd.setUTCDate(invalidEnd.getUTCDate()+2);
        await setFilter(page, page.locator('[name=zone_end]'), iso(invalidEnd));
        await page.locator('#zone-retry').waitFor({state:'visible'});
        assert(await page.locator('#zone-quote').isDisabled());
        assert.deepEqual(await renderedCells(page),[]);
        rows.pop();
        inventoryError='history_unavailable';
        end.setUTCDate(end.getUTCDate()+1);
        await setFilter(page, page.locator('[name=zone_end]'), iso(end));
        await page.locator('#zone-retry').waitFor({state:'visible'});
        assert(await page.locator('#zone-quote').isDisabled());
        assert(await page.locator('#zone-toggle-center').isDisabled());
        assert.match(await page.locator('#zone-status').textContent(), /histórico de passagens/i);
        inventoryError='inventory_unavailable';
        await page.locator('#zone-retry').click();
        await page.locator('#zone-retry').waitFor({state:'visible'});
        assert.match(await page.locator('#zone-status').textContent(), /disponibilidade/i);
        inventoryError=null;
        await page.locator('#zone-retry').click();
        await page.waitForFunction(() => !document.getElementById('zone-toggle-center').disabled);
        const distant=h3.latLngToCell(-23.5874,-46.658,9);
        submitted=[liveCenter,near[0],distant];
        await page.reload();
        await page.waitForFunction(() => !document.getElementById('zone-toggle-center').disabled);
        await selection(page,[liveCenter,distant]); // The newly held cell was removed from this draft.
        assert(await page.locator('#zone-quote').isDisabled());
        await page.locator('#zone-review').click();
        await page.waitForFunction(() => !document.getElementById('zone-quote').disabled);
        await selection(page,[liveCenter,distant]);
        const beforeQuote = await centerCell(page);
        assert.equal(beforeQuote, distant);
        const beforeZoom = await page.evaluate(() => window.fixtureMap.getZoom());
        const beforeLoads = saleLoads;
        await page.locator('#zone-quote').click();
        await page.locator('#zone-quote-error').waitFor({state:'visible'});
        assert.equal(await page.locator('#zone-quote-error').textContent(), quoteResult.error);
        assert.equal(await page.evaluate(() => window.fixtureGpsCalls), 0, 'o formulário solicitou o GPS sem ação explícita');
        assert.equal(await centerCell(page), beforeQuote, 'o erro da cotação mudou a posição do mapa');
        assert.equal(await page.evaluate(() => window.fixtureMap.getZoom()), beforeZoom);
        assert.equal(saleLoads, beforeLoads, 'o erro da cotação recarregou o documento');
        assert.equal(quotes.length, 1);
        assert.equal(quotes[0].zone_action, 'quote');
        assert.equal(quotes[0].zone_csrf, 'fixture-csrf');
        await selection(page,[liveCenter,distant]);
        assert.deepEqual(JSON.parse(quotes[0].zone_hex_ids).sort(), [liveCenter,distant].sort());
        quoteResult = {reference:ref};
        await page.locator('#zone-quote').click();
        await page.waitForURL(origin + quoteView);
        assert.equal(quotes.length, 2);
        assert.equal(quoteRoutes.at(-1), '/sale');
        assert.equal(inventory.at(-1).url.pathname, '/ads/gorunners/');
        console.log('PASS venda: histórico independente do preço e das datas, ocupação e reserva de nome, limites de intervalo, resposta atrasada, seleção descontínua, falhas de inventário, detalhe do hexágono, audiência e cotação preservando a câmera');

        submitted = [];
        rows = [historical];
        await page.goto(origin + adminForm + '&view=nova&editar=' + ref);
        await inventoryReady(page);
        assert.equal(inventory.at(-1).url.pathname, adminPath);
        assert.equal(inventory.at(-1).url.searchParams.get('conta'), '13');
        await selection(page, []);
        await clickCell(page, trafficId);
        await selection(page, [trafficId]);
        await page.locator('#zone-quote').click();
        await page.waitForURL(origin + adminQuoteView);
        assert.equal(quoteRoutes.at(-1), adminForm);
        const drafts = await page.evaluate(() => Object.keys(sessionStorage).sort());
        assert.deepEqual(drafts, ['gorunners-quote-map:13-139', 'gorunners-quote-map:admin-13-139']);
        console.log('PASS cotação pelo admin: conta mantida no inventário, no envio e no pedido, seleção separada do modo empresa');
        assert.deepEqual(errors,[]);
        assert.deepEqual(unexpected,[]);
    } finally {
        for (const signal of ['SIGHUP','SIGINT','SIGTERM']) process.off(signal,close);
        await server.close();
        assert(child.exitCode !== null || child.signalCode !== null, 'O navegador temporário ainda está ativo');
        console.log('Temporary browser closed',child.pid);
    }
}
run().catch(error => { console.error(error); process.exitCode=1; });
