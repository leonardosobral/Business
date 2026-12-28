// BROWSER_CHANNEL=chrome node --test _codex/tests/usuarios/strava-inativos-ui.test.cjs
// O navegador só recebe arquivos locais e respostas simuladas. Nenhuma conta é acessada.
const { test } = require('node:test');
const assert = require('node:assert/strict');
const { readFileSync } = require('node:fs');
const { join } = require('node:path');
const { JSDOM } = require('jsdom');

const read = file => readFileSync(join(__dirname, '../../..', file), 'utf8');
const base = 'administracao/usuarios/';
const url = 'https://business.test/' + base + '?aba=strava_inativos';
const athletes = ['Ana Costa', 'José Lima', 'Ana Gonçalves'];
const csrf = 'TESTE-CSRF';
const context = 'TESTE-CONTEXTO';
const uuid = /^[a-f0-9]{8}-[a-f0-9]{4}-4[a-f0-9]{3}-[89ab][a-f0-9]{3}-[a-f0-9]{12}$/i;
const defaults = {desafios: 'sem', go: 'sem', atividade: 'sem6', cadastro: 'antigo', vinculo: 'regular'};
const options = {
    desafios: ['sem', 'com', 'todos'], go: ['sem', 'com', 'todos'],
    atividade: ['todos', 'sem90', 'sem6', 'com90', 'com6'],
    cadastro: ['todos', 'antigo', 'recente'], vinculo: ['todos', 'regular']
};

function account(person, i) {
    const data = {activity_band: 3, rr_enabled: true, link_status: 'ativo', block_reason: '',
        ...(typeof person === 'string' ? {name: person} : person)};
    return {...data, eligible: !data.block_reason, id: String(11+i), strava_id: String(41+i), revision: `${11+i}:${41+i}:1`};
}

function renderRow(row, data, i) {
    return row
        .replace(/#qStravaInativos\.id#/gi, data.id)
        .replace(/#qStravaInativos\.strava_id#/gi, data.strava_id)
        .replace(/#encodeForHTMLAttribute\(qStravaInativos\.strava_revision\)#/gi, data.revision)
        .replace(/#encodeForHTML\(userManagerDisplayValue\(qStravaInativos\.name,[^#]+#/gi, data.name)
        .replace(/#encodeForHTML\(qStravaInativos\.email\)#/gi, `atleta${i}@example.test`)
        .replace(/#dateFormat\(qStravaInativos\.data_criacao,[^#]+#/gi, '01/01/2025')
        .replace(/#userManagerBoolean\(qStravaInativos\.(\w+)\) \? '([^']+)' : '([^']+)'#/gi,
            (_, key, yes, no) => data[key] ? yes : no)
        .replace(/#userManagerBoolean\(qStravaInativos\.eligible\)[^#]+qStravaInativos\.block_reason[^#]+#/gi,
            {shared: 'Vínculo compartilhado', deleted: 'Conta excluída', credentials: 'Sem credenciais para revogar'}[data.block_reason] ?? 'Disponível')
        .replace(/#qStravaInativos\.link_status EQ [^#]+#/gi,
            {ativo: 'Regular', reconectar: 'Reconectar', sem_permissao: 'Sem permissão'}[data.link_status])
        .replace(/#qStravaInativos\.activity_band EQ [^#]+#/gi,
            {1: 'Nos últimos 90 dias', 2: 'Entre 91 dias e 6 meses', 3: 'Sem registro em 6 meses'}[data.activity_band]);
}

// Reproduz apenas o ramo com candidatos, usando a marcação e os assets reais.
function fixture(rows = athletes.map(account), params = new URLSearchParams(), total = rows.length) {
    const source = read(base + 'includes/strava_inativos_view.cfm');
    const filters = source.match(/<form\b[^>]*id="si-filters"[^]*?<\/form>/i)[0]
        .replace(/<cfoutput>\s*<input type="hidden"[^]*?<\/cfoutput>/i, '')
        .replace(/<cfif VARIABLES\.siFilters\.(\w+) EQ "(\w+)">selected<\/cfif>/gi, (_, key, value) =>
            (params.get('si_' + key) ?? defaults[key]) === value ? 'selected' : '')
        .replace(/<\/?cfoutput>/gi, '')
        .replace('#encodeForHTMLAttribute(VARIABLES.siFilters.busca)#', params.get('si_busca') ?? '');
    assert.doesNotMatch(filters, /<cf|#\w+\(/i);
    const root = source.slice(source.indexOf('<div id="strava-inativos"'), source.indexOf('</script>') + 9)
        .replace(/<cfoutput query="qStravaInativos">([^]*?)<\/cfoutput>/i, (_, row) =>
            rows.map((person, i) => renderRow(row, person, i)).join(''))
        .replace(/<\/?cfoutput>/gi, '')
        .replace('#encodeForHTMLAttribute(VARIABLES.userManagerCsrf)#', csrf)
        .replace('#encodeForHTMLAttribute(VARIABLES.siBatchContext)#', context)
        .replaceAll('#VARIABLES.siEligibleTotal#', total)
        .replace('#qStravaInativos.recordCount#', rows.length);
    assert.doesNotMatch(root, /<cf|#[^#\n]*qStravaInativos\./i);
    return `<!doctype html><html lang="pt-br"><head><meta charset="utf-8"/>
        <meta name="viewport" content="width=device-width, initial-scale=1"/>
        <style>${read('assets/css/mdb.min.css')}</style>
        <style>${read('assets/css/business-ui.css')}</style>
        ${read(base + 'home.cfm').match(/<style>[^]*?<\/style>/i)[0]}
        ${source.match(/<link [^>]*strava-inativos\.css[^>]*>/i)[0]}</head>
        <body data-mdb-theme="dark"><section class="business-page user-manager-shell">
        <div class="business-panel si-panel">${filters}${root}</div></div></section></body></html>`;
}

test('Nenhum candidato é pré-selecionado ou pode ser enviado sem JavaScript', t => {
    const { window } = new JSDOM(fixture());
    t.after(() => window.close());
    const doc = window.document;
    assert.equal(doc.querySelectorAll('.si-pick:disabled:not(:checked)').length, athletes.length);
    assert.equal(doc.querySelectorAll('#si-all:disabled, #si-review:disabled, #si-review-all:disabled, #si-start:disabled').length, 4);
    const form = doc.querySelector('#si-filters');
    assert.equal(form.method, 'get');
    assert.equal(doc.querySelectorAll('form').length, 1);
    assert.equal(form.querySelectorAll('.si-pick,[name="user_manager_csrf"]').length, 0);
    for (const [key, values] of Object.entries(options)) {
        const field = form.elements.namedItem('si_' + key);
        assert.equal(field.value, defaults[key]);
        assert.deepEqual(Array.from(field.options, o => o.value).sort(), [...values].sort());
    }
});

async function review(page, scope = 'page') {
    await page.click(scope === 'all' ? '#si-review-all' : '#si-review');
    await page.waitForSelector('#si-dialog[open]');
    assert.ok(await page.isDisabled('#si-start'));
    assert.equal(await page.isChecked('#si-confirm'), false);
}

async function confirm(page) {
    await page.check('#si-confirm');
    await page.click('#si-start');
}

function ticket(batch, id) {
    return `${batch}a${id}`.padStart(64, '0');
}

function checkPreview(request, scope, ids) {
    assert.match(request.batch_id, uuid);
    assert.deepEqual(request, {
        user_manager_action: 'preparar_strava_lote', user_manager_csrf: csrf, strava_context: context,
        batch_id: request.batch_id, strava_scope: scope,
        strava_selection: JSON.stringify(ids.map(id => ({id: String(id), revision: `${id}:${id+30}:1`})))
    });
}

function checkPosts(posts, previews, ids) {
    assert.deepEqual(posts, ids.map(id => ({
        user_manager_action: 'desvincular_strava_lote', user_manager_csrf: csrf, strava_context: context,
        user_id: String(id), strava_revision: `${id}:${id+30}:1`, strava_ticket: ticket(previews.length, id),
        batch_id: previews.at(-1).batch_id, strava_confirmed: '1'
    })));
}

async function scenario(t, browser, replies, {width = 1280, names = athletes, more = [], preview = null, skip = []} = {}) {
    const page = await browser.newPage({ viewport: {width, height: 800}, serviceWorkers: 'block' });
    page.setDefaultTimeout(4000);
    const errors = [], posts = [], previews = [];
    const accounts = names.concat(more).map(account);
    const eligible = accounts.filter(item => item.eligible);
    const first = Promise.withResolvers();
    page.on('pageerror', error => errors.push(error.message));
    t.after(async () => {
        first.resolve();
        await page.close();
        assert.deepEqual(errors, []);
    });
    await page.route('**/*', async route => {
        const req = route.request();
        const {origin, pathname} = new URL(req.url());
        if (origin !== new URL(url).origin) return route.abort();
        if (req.method() === 'GET' && pathname === '/' + base) {
            const html = fixture(accounts.slice(0, names.length), new URL(req.url()).searchParams, eligible.length);
            return route.fulfill({contentType: 'text/html; charset=utf-8', body: html});
        }
        if (req.method() === 'GET' && /^\/administracao\/usuarios\/assets\/strava-inativos\.(js|css)$/.test(pathname))
            return route.fulfill({path: join(__dirname, '../../..', pathname)});
        if (req.method() !== 'POST' || req.url() !== url) return route.abort();
        const body = Object.fromEntries(new URLSearchParams(req.postData()));
        if (body.user_manager_action === 'preparar_strava_lote') {
            previews.push(body);
            if (preview) return route.fulfill({json: preview});
            const selected = JSON.parse(body.strava_selection);
            const matched = body.strava_scope === 'all' ? eligible : eligible.filter(a =>
                selected.some(s => a.id === s.id && a.revision === s.revision));
            const items = matched.filter(a => !skip.includes(a.id)).map(a => ({
                id: a.id, name: a.name, revision: a.revision, strava_id: a.strava_id, ticket: ticket(previews.length, a.id),
                challenge: !!a.has_challenge, go: !!a.has_go, recent: a.activity_band !== 3
            }));
            const total = body.strava_scope === 'all' ? accounts.length : selected.length;
            return route.fulfill({json: {status: 'ok', items, skipped: total - items.length}});
        }
        const i = posts.push(body) - 1;
        if (!i) await first.promise;
        const status = replies[i];
        if (status === 'network') return route.abort('failed');
        if (status === 'login') return route.fulfill({contentType: 'text/html', body: '<h1>Entrar</h1>'});
        return route.fulfill({json: {status, message: 'Resposta <b>simulada</b>'}});
    });
    await page.goto(url);
    await page.waitForSelector('#si-search:enabled');
    assert.deepEqual(posts, []);
    assert.deepEqual(previews, []);
    return {page, posts, previews, release: first.resolve};
}

// Playwright é opcional na suíte Node do projeto.
test('Lote Strava com navegador isolado', {skip: !process.env.BROWSER_CHANNEL}, async t => {
    const browser = await require('playwright').chromium.launch({channel: process.env.BROWSER_CHANNEL});
    t.after(() => browser.close());

    await t.test('Alterar um filtro suspende a seleção até aplicar a consulta', async t => {
        const {page, posts, previews} = await scenario(t, browser, []);
        const changes = {desafios: 'com', go: 'todos', atividade: 'sem90', cadastro: 'recente', vinculo: 'todos', busca: 'José Lima'};
        async function change(key, value) {
            const field = page.locator('#si-filters [name="si_' + key + '"]');
            if (key === 'busca') await field.fill(value);
            else await field.selectOption(value);
        }
        for (const [key, value] of Object.entries(changes)) {
            await page.check('#si-all');
            await change(key, value);
            assert.ok(await page.isDisabled('#si-all'), key);
            assert.ok(await page.isDisabled('#si-review'), key);
            assert.ok(await page.isDisabled('#si-review-all'), key);
            assert.ok(await page.isVisible('#si-pending'), key);
            assert.equal(await page.locator('.si-pick:enabled, .si-pick:checked').count(), 0, key);
            await page.goto(url);
        }
        for (const [key, value] of Object.entries(changes)) await change(key, value);
        await page.click('#si-filters [type="submit"]');
        await page.waitForURL(target => target.searchParams.has('si_busca'));
        const params = new URL(page.url()).searchParams;
        assert.equal(params.get('aba'), 'strava_inativos');
        for (const [key, value] of Object.entries(changes)) assert.equal(params.get('si_' + key), value);
        assert.equal(params.has('user_manager_csrf'), false);
        assert.deepEqual(posts, []);
        assert.deepEqual(previews, []);
    });

    await t.test('Inscritos e ativos entram na seleção. Bloqueados e itens que mudaram ficam de fora.', async t => {
        const names = [{name: 'Com desafio', has_challenge: true}, {name: 'Com Go', has_go: true},
            {name: 'Com registro', activity_band: 1}, {name: 'Mudou', activity_band: 2},
            {name: 'Excluída', rr_enabled: false, block_reason: 'deleted'},
            {name: 'Mesmo Strava', shared: true, block_reason: 'shared'},
            {name: 'Sem token', link_status: 'reconectar', block_reason: 'credentials'}];
        const {page, posts, previews, release} = await scenario(t, browser, ['ok', 'ok', 'ok'], {width: 360, names, skip: ['14']});
        await page.goto(url + '&si_desafios=todos&si_go=todos&si_atividade=todos&si_cadastro=todos&si_vinculo=todos');
        assert.equal(await page.locator('tr[data-eligible="0"]').count(), 3);
        assert.equal(await page.locator('.si-pick:enabled').count(), 4);
        await page.fill('#si-search', 'Mesmo Strava');
        assert.ok(await page.isDisabled('#si-all'));
        assert.ok(await page.isDisabled('#si-review'));
        assert.ok(await page.isDisabled('#si-review-all'));
        await page.fill('#si-search', '');
        await page.check('#si-all');
        assert.equal(await page.locator('.si-pick:checked').count(), 4);
        await review(page);
        assert.equal(previews.length, 1);
        checkPreview(previews[0], 'page', [11,12,13,14]);
        assert.equal(await page.locator('#si-list li').count(), 3);
        assert.doesNotMatch(await page.innerText('#si-list'), /Mudou|Excluída|Mesmo Strava|Sem token/);
        assert.match(await page.innerText('#si-risk'), /1 com registro.*1 com inscrição.*1 com Go Runners.*1 fora da revisão/);
        assert.equal(await page.innerText('#si-confirm-count'), '3 atletas');
        assert.match(await page.innerText('#si-scope'), /desta página/i);
        assert.deepEqual(posts, []);
        release();
        await confirm(page);
        await page.waitForSelector('tr[data-id="13"][data-status="ok"]');
        checkPosts(posts, previews, [11,12,13]);
    });

    await t.test('A revisão de todas as páginas inclui os atletas além dos 300 visíveis', async t => {
        const names = Array.from({length: 300}, (_, i) => 'Atleta ' + i);
        const more = [{name: 'Outra página <b>teste</b>', has_challenge: true, activity_band: 1}, {name: 'Fora da tela', has_go: true}];
        const replies = [...Array(300).fill('ok'), 'skipped', 'ok'];
        const {page, posts, previews, release} = await scenario(t, browser, replies, {names, more});
        await page.goto(url + '&si_atividade=todos&si_go=todos&si_desafios=todos');
        assert.equal(await page.locator('.si-pick').count(), 300);
        await review(page, 'all');
        checkPreview(previews[0], 'all', []);
        assert.equal(await page.locator('#si-list li').count(), 302);
        assert.equal(await page.locator('#si-list b').count(), 0);
        const nextPage = page.locator('#si-list li').nth(300);
        await nextPage.scrollIntoViewIfNeeded();
        await page.waitForFunction(() => document.querySelector('#si-list li:nth-child(301)').innerText.length > 0);
        assert.match(await nextPage.innerText(), /Outra página/);
        assert.match(await page.innerText('#si-scope'), /todas as páginas/i);
        assert.match(await page.innerText('#si-risk'), /1 com registro.*1 com inscrição.*1 com Go Runners/);
        assert.equal(await page.innerText('#si-confirm-count'), '302 atletas');
        assert.deepEqual(posts, []);
        release();
        await confirm(page);
        await page.waitForFunction(() => document.querySelector('#si-progress').value === 302, null, {timeout: 20000});
        checkPosts(posts, previews, replies.map((_, i) => 11 + i));
        assert.match(await page.innerText('#si-summary'), /301 desvinculados · 1 ignorado/);
        assert.equal(await page.locator('#si-exceptions li').count(), 1);
        assert.match(await page.textContent('#si-exceptions'), /Outra página/);
    });

    const stale = {id: '11', name: athletes[0], revision: '11:41:2', strava_id: '41', ticket: ticket(1, 11),
        recent: false, challenge: false, go: false};
    for (const [label, preview, expected] of [
        ['com erro', {status: 'error', message: 'Falha simulada na prévia'}, 'Falha simulada'],
        ['vazia', {status: 'ok', items: [], skipped: 1}, 'Nenhuma das contas'],
        ['com revisão diferente', {status: 'ok', items: [stale], skipped: 0}, 'Não foi possível validar']
    ]) await t.test(`Prévia ${label} não autoriza o envio`, async t => {
        const {page, posts, previews} = await scenario(t, browser, [], {preview});
        await page.check('tr[data-id="11"] .si-pick');
        await page.click('#si-review');
        await page.waitForSelector(`#si-preview-message:has-text("${expected}")`);
        assert.equal(await page.isVisible('#si-dialog'), false);
        checkPreview(previews[0], 'page', [11]);
        assert.deepEqual(posts, []);
    });

    for (const width of [1280, 360]) await t.test(`Filtrar, cancelar e confirmar apenas os visíveis em ${width}px`, async t => {
        const {page, posts, previews, release} = await scenario(t, browser, ['skipped', 'ok'], {width});
        assert.equal(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth), true);
        assert.ok(await page.isDisabled('#si-review'));
        await page.check('tr[data-id="12"] .si-pick');
        await page.fill('#si-search', 'ana');
        assert.ok(await page.isDisabled('#si-review'));
        await page.check('#si-all');
        await review(page);
        checkPreview(previews[0], 'page', [11,13]);
        assert.match(await page.innerText('#si-applied'), /Filtro da página “ana”/);
        assert.equal(await page.locator('#si-list li').count(), 2);
        assert.doesNotMatch(await page.innerText('#si-list'), /José/);
        await page.check('#si-confirm');
        await page.click('#si-cancel');
        assert.deepEqual(posts, []);
        await review(page);
        assert.equal(previews.length, 2);
        assert.notEqual(previews[0].batch_id, previews[1].batch_id);
        await confirm(page);
        await page.waitForSelector('#si-stop:enabled');
        assert.ok(await page.isDisabled('#si-review'));
        assert.ok(await page.isDisabled('#si-review-all'));
        assert.ok(await page.isDisabled('#si-search'));
        assert.ok(await page.isDisabled('#si-filters [name="si_atividade"]'));
        release();
        await page.waitForSelector('tr[data-status="ok"]');
        assert.equal(await page.locator('tr[data-id="11"]').getAttribute('data-status'), 'skipped');
        checkPosts(posts, previews, [11,13]);
        assert.equal(await page.locator('#si-progress').evaluate(el => el.value), 2);
        assert.match(await page.innerText('#si-summary'), /1 desvinculado · 1 ignorado/);
        assert.equal(await page.locator('.si-result b').count(), 0);
        assert.ok(await page.isDisabled('tr[data-id="11"] .si-pick'));
    });

    await t.test('Revisão por teclado de 269 contas e parada ao concluir a primeira', async t => {
        const names = Array.from({length: 269}, (_, i) => 'Atleta ' + i);
        const {page, posts, release} = await scenario(t, browser, ['ok'], {width: 360, names});
        await page.press('#si-all', 'Space');
        await page.press('#si-review', 'Enter');
        await page.waitForSelector('#si-dialog[open]');
        assert.equal(await page.locator('#si-list li').count(), 269);
        assert.equal(await page.locator('#si-dialog').evaluate(el => el.scrollWidth <= el.clientWidth), true);
        await page.keyboard.press('Escape');
        await page.click('#si-clear');
        assert.deepEqual(posts, []);
        assert.equal(await page.locator('.si-pick:checked').count(), 0);
        await page.check('#si-all');
        await review(page);
        const sent = page.waitForRequest(req => req.method() === 'POST');
        await confirm(page);
        assert.match((await sent).headers()['content-type'], /^application\/x-www-form-urlencoded/);
        await page.click('#si-stop');
        assert.deepEqual(posts.map(p => p.user_id), ['11']);
        release();
        await page.waitForSelector('tr[data-status="ok"]');
        await page.waitForSelector('#si-search:enabled');
        assert.equal(posts.length, 1);
        assert.match(await page.innerText('#si-summary'), /268 não processados/);
        assert.equal(await page.locator('.si-pick:enabled').count(), 268);
    });

    for (const result of ['error', 'uncertain', 'network', 'login']) await t.test(`Interrompe sem repetir após ${result}`, async t => {
        const {page, posts, release} = await scenario(t, browser, [result]);
        await page.check('#si-all');
        await review(page);
        release();
        await confirm(page);
        await page.waitForSelector('#si-alert:not(:empty)');
        assert.deepEqual(posts.map(p => p.user_id), ['11']);
        assert.equal(await page.locator('tr[data-id="11"]').getAttribute('data-status'), result === 'error' ? 'error' : 'uncertain');
        assert.match(await page.innerText('#si-summary'), /1 requer revisão · 2 não processados/);
        assert.ok(await page.isDisabled('#si-review'));
        assert.ok(await page.isDisabled('#si-review-all'));
        assert.equal(await page.locator('tr[data-status="ok"]').count(), 0);
    });
});
