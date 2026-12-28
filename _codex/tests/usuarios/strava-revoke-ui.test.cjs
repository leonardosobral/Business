const { test } = require('node:test');
const assert = require('node:assert/strict');
const { readFileSync } = require('node:fs');
const { join } = require('node:path');
const { JSDOM } = require('jsdom');

const source = readFileSync(join(__dirname, '../../../administracao/usuarios/home.cfm'), 'utf8');

async function page(t) {
    const form = source.match(/<form\b[^>]*\bdata-strava-revoke\b[^>]*>[\s\S]*?<\/form>/i);
    const script = [...source.matchAll(/<script>([\s\S]*?)<\/script>/gi)]
        .find(([, code]) => code.includes('form[data-confirm]'));
    assert.ok(form, 'Formulário de revogação ausente na tela de usuários');
    assert.ok(script, 'Script de confirmação ausente na tela de usuários');
    const { window } = new JSDOM(`
        <div data-user-integrations>
            ${form[0]}
            <form data-strava-sync><button type="submit">Sincronizar</button><span data-strava-feedback></span></form>
        </div>
        <form id="normal"><button type="submit">Salvar conta</button></form>
        <form id="other" data-confirm="Confirma?"><button type="submit">Alterar acesso</button></form>
    `, { runScripts: 'outside-only' });
    t.after(() => window.close());
    const prompts = [];
    let accepted = false;
    window.confirm = message => {
        prompts.push(message);
        return accepted;
    };
    window.eval(script[1]);
    await new Promise(resolve => window.addEventListener('load', resolve, { once: true }));
    const revoke = window.document.querySelector('form[data-strava-revoke][data-confirm]');
    assert.equal(revoke.method, 'post');
    assert.equal(revoke.elements.namedItem('strava_confirmed').type, 'hidden');
    return {
        window, revoke, prompts,
        button: revoke.querySelector('button[type="submit"]'),
        confirmed: () => new window.FormData(revoke).get('strava_confirmed'),
        respond(value) { accepted = value; },
        submit(target = revoke) {
            return target.dispatchEvent(new window.SubmitEvent('submit', {
                bubbles: true, cancelable: true, submitter: target.querySelector('button[type="submit"]')
            }));
        }
    };
}

test('Cancelar mantém a revogação sem confirmação e permite tentar novamente', async t => {
    const ui = await page(t);
    assert.equal(ui.confirmed(), '0');
    assert.equal(ui.submit(), false);
    assert.deepEqual(ui.prompts, [ui.revoke.dataset.confirm]);
    assert.equal(ui.confirmed(), '0');
    assert.equal(ui.button.disabled, false);
    ui.respond(true);
    assert.equal(ui.submit(), true);
    assert.equal(ui.confirmed(), '1');
    assert.equal(ui.prompts.length, 2);
});

test('Confirmar autoriza um único envio e bloqueia a segunda submissão', async t => {
    const ui = await page(t);
    ui.respond(true);
    assert.equal(ui.submit(), true);
    assert.equal(ui.confirmed(), '1');
    const data = new ui.window.FormData(ui.revoke);
    assert.equal(data.get('user_manager_action'), 'desvincular_strava');
    for (const name of ['user_manager_csrf', 'user_id', 'strava_revision']) assert.ok(data.get(name), name);
    assert.equal(ui.button.disabled, true);
    assert.equal(ui.revoke.getAttribute('aria-busy'), 'true');
    assert.equal(ui.submit(), false);
    assert.deepEqual(ui.prompts, [ui.revoke.dataset.confirm]);
});

test('Voltar pelo histórico exige nova confirmação da revogação', async t => {
    const ui = await page(t);
    ui.respond(true);
    assert.equal(ui.submit(), true);
    ui.window.dispatchEvent(new ui.window.PageTransitionEvent('pageshow', { persisted: true }));
    assert.equal(ui.confirmed(), '0');
    assert.equal(ui.button.disabled, false);
    assert.equal(ui.revoke.hasAttribute('aria-busy'), false);
    ui.respond(false);
    assert.equal(ui.submit(), false);
    assert.equal(ui.prompts.length, 2);
    assert.equal(ui.confirmed(), '0');
});

test('Sincronização em curso bloqueia a revogação antes da confirmação', async t => {
    const ui = await page(t);
    const sync = ui.window.document.querySelector('form[data-strava-sync]');
    sync.setAttribute('aria-busy', 'true');
    ui.respond(true);
    assert.equal(ui.submit(), false);
    assert.equal(ui.prompts.length, 0);
    assert.equal(ui.confirmed(), '0');
    sync.removeAttribute('aria-busy');
    assert.equal(ui.submit(), true);
    assert.equal(ui.confirmed(), '1');
});

test('Outros formulários mantêm o envio normal e suas próprias confirmações', async t => {
    const ui = await page(t);
    const normal = ui.window.document.getElementById('normal');
    const other = ui.window.document.getElementById('other');
    assert.equal(ui.submit(normal), true);
    assert.equal(ui.prompts.length, 0);
    assert.equal(ui.submit(other), false);
    ui.respond(true);
    assert.equal(ui.submit(other), true);
    assert.equal(ui.submit(other), true);
    assert.deepEqual(ui.prompts, ['Confirma?', 'Confirma?', 'Confirma?']);
    assert.equal(other.querySelector('button').disabled, false);
    assert.equal(ui.confirmed(), '0');
});
