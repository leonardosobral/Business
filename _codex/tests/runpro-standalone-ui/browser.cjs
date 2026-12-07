const {chromium} = require('playwright');
const fs = require('node:fs');
const assert = require('node:assert/strict');

const [folder, ...states] = process.argv.slice(2);
const widths = [320, 390, 768, 840, 1440];
const forms = {
    invite: ['/convites/', 'token', 'invite_csrf', 'expectedVersion'],
    support: ['/suporte/acesso/', 'action', 'csrf', 'user_id', 'confirmed'],
    active: ['/suporte/acesso/', 'action', 'csrf'],
    access: ['/saude-eventos/central/', 'saude_access_action', 'saude_access_csrf', 'id_evento', 'id_conta', 'mensagem'],
    invitation: [null, 'csrf', 'token']
};

async function serve(r) {
    const url = new URL(r.request().url());
    const path = url.pathname;
    if (url.hostname !== 'runpro.test' || r.request().method() !== 'GET') return r.abort();
    const file = /^\/[a-z]+.html$/.test(path) ? folder + path : '.' + path;
    if (!/\.(js|css|woff2|html|svg)$/.test(file) || !fs.existsSync(file)) return r.abort();
    return r.fulfill({path: file});
}

async function check(page, state, width) {
    const get = selector => page.locator(selector);
    await page.setViewportSize({width, height:900});
    const layout = await page.evaluate(async () => {
        await document.fonts.ready;
        const issue = [];
        if (document.documentElement.scrollWidth > innerWidth + 1) issue.push('viewport');
        for (const el of document.querySelectorAll('.runpro-stripes')) {
            const css = getComputedStyle(el, '::before');
            if (!css.backgroundImage.includes('106deg') || css.pointerEvents !== 'none' ||
                parseFloat(css.height) > el.clientHeight + 1) issue.push('stripes');
        }
        return issue;
    });
    assert.deepEqual(layout, [], state + ' at ' + width);
    if (forms[state]) {
        const [action, ...names] = forms[state];
        const form = get('form');
        assert.equal((await form.getAttribute('method')).toLowerCase(), 'post');
        assert.equal(await form.getAttribute('action'), action);
        for (const name of names) assert.equal(await form.locator('[name="' + name + '"]').count(), 1);
    }
    if (state === 'invite') {
        assert(await get('button[value="reject"]').isVisible());
        assert(await get('button[value="accept"]').isVisible());
    }
    if (state === 'denied' || state === 'waiting') assert.equal(await get('form').count(), 0);
    if (state === 'live') assert(await get('#eventSelector').isVisible());
    if (state === 'one' && width <= 820) assert(!(await get('#eventSelector').isVisible()));
    if (state === 'support') assert(!(await get('form').evaluate(f => f.checkValidity())));
    if (state === 'active') assert.equal(await get('[name="action"]').inputValue(), 'stop');
    if (state === 'team') assert(await get('[name="cref"]').isVisible());
    if (state === 'stats' || state === 'bi') {
        assert.equal(await get('.card').evaluate(c => getComputedStyle(c).color), 'rgb(20, 20, 20)');
    }
}

(async () => {
    const browser = await chromium.launch({channel:'chrome'});
    try {
        const page = await browser.newPage();
        await page.route('**/*', serve);
        for (const state of states) {
            await page.goto('https://runpro.test/' + state + '.html');
            for (const width of widths) await check(page, state, width);
            console.log('PASS', state);
        }
        console.log(states.length * widths.length, 'standalone layouts');
    } finally { await browser.close(); }
})().catch(error => {console.error(error); process.exitCode = 1;});
