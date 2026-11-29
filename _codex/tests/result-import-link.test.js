const test = require("node:test");
const assert = require("node:assert/strict");
const { readFileSync } = require("node:fs");
const { join } = require("node:path");
const { runInNewContext } = require("node:vm");

const source = readFileSync(join(__dirname, "../../assets/js/result-import-link.js"), "utf8");
const flush = () => new Promise(resolve => setImmediate(resolve));

function element() {
    const listeners = new Map();
    return {
        value: "", options: [], dataset: {}, disabled: false, hidden: false,
        classList: { toggle() {} },
        addEventListener(type, listener) { listeners.set(type, listener); },
        dispatch(type) { return listeners.get(type)(); },
        replaceChildren() { this.options = []; this.value = ""; },
        appendChild(option) { this.options.push(option); },
        focus() {}, closest() { return null; }, removeAttribute(name) { delete this[name]; }
    };
}

async function openExpressDraft(responses) {
    const controls = new Map();
    const control = name => {
        if (!controls.has(name)) controls.set(name, element());
        return controls.get(name);
    };
    const dialog = control("link-dialog");
    const form = control("link-form");
    dialog.querySelector = selector => control(selector.slice("[data-result-import-".length, -1));
    dialog.showModal = () => { dialog.open = true; };
    form.action = "/fila/";
    form.elements = { result_import_queue_csrf: { value: "fixture-token" } };
    const button = control("link-open");
    Object.assign(button.dataset, {
        resultImportLinkOpen: "00000000-0000-4000-8000-000000000007",
        submissionNumber: "7", linkSuggestion: JSON.stringify({ status: "no_match", events: [] })
    });

    const searches = [];
    const timers = new Map();
    let timerId = 0;
    const window = {
        document: {
            querySelector: selector => selector === "[data-result-import-link-dialog]" ? dialog : null,
            querySelectorAll: selector => selector === "[data-result-import-link-open]" ? [button] : [],
            createElement: element
        },
        location: { href: "https://example.invalid/fila/", origin: "https://example.invalid" },
        fetch: async (url, { body }) => {
            assert.equal(url, window.location.href);
            assert.equal(body.get("result_import_queue_csrf"), "fixture-token");
            const action = body.get("result_import_queue_action");
            if (action === "preparar_evento_expresso") {
                return { ok: true, json: async () => ({ STATUS: "ready", DRAFT: {
                    NAME: "Corrida da fixture", STARTDATE: "2026-11-29", UF: "PB", CITY: "JOÃO PESSSOA", CITYID: 0
                } }) };
            }
            assert.equal(action, "buscar_municipio_expresso", "the fixture must never submit a real link or event");
            const search = body.get("search");
            const uf = body.get("uf");
            searches.push([uf, search]);
            return { ok: true, json: async () => ({ CITIES: responses.get(`${uf}:${search}`) || [] }) };
        },
        setTimeout(fn) { timers.set(++timerId, fn); return timerId; },
        clearTimeout(id) { timers.delete(id); }
    };

    runInNewContext(source, { window, URL, URLSearchParams });
    button.dispatch("click");
    await control("link-create").dispatch("click");
    await flush();

    return {
        city: control("express-city"), search: control("express-city-search"),
        submit: control("express-submit"), uf: control("express-uf"), searches,
        async searchFor(term) {
            control("express-city-search").value = term;
            control("express-city-search").dispatch("input");
            for (const [id, callback] of timers) { timers.delete(id); callback(); }
            await flush();
        }
    };
}

test("the express draft selects the sole municipality and lets the operator search or choose another", async () => {
    const joaoPessoa = { CITYID: 2507507, LABEL: "João Pessoa/PB" };
    const aguaBranca = { cityId: 2500106, label: "Água Branca/PB" };
    const ui = await openExpressDraft(new Map([
        ["PB:JOÃO PESSSOA", [joaoPessoa]],
        ["PB:outro", [joaoPessoa, aguaBranca]],
        ["PB:nenhum", []]
    ]));

    assert.deepEqual(ui.searches[0], ["PB", "JOÃO PESSSOA"]);
    assert.equal(ui.city.value, "2507507");
    assert.equal(ui.city.disabled, false);
    assert.equal(ui.search.disabled, false);
    assert.equal(ui.submit.disabled, false);

    await ui.searchFor("outro");
    assert.equal(ui.city.value, "");
    assert.equal(ui.city.options.length, 3);
    assert.equal(ui.submit.disabled, true);
    ui.city.value = "2500106";
    ui.city.dispatch("change");
    assert.equal(ui.submit.disabled, false);

    await ui.searchFor("nenhum");
    assert.equal(ui.city.value, "");
    assert.equal(ui.city.options.length, 1);
    assert.equal(ui.submit.disabled, true);
});

test("the express draft only preselects a unique valid city returned for the current UF", async () => {
    const ui = await openExpressDraft(new Map([
        ["PB:JOÃO PESSSOA", [{ cityId: 2507507, label: "João Pessoa/PB" }, { CITYID: 2507507 }, { cityId: "invalid" }]],
        ["MG:JOÃO PESSSOA", []]
    ]));

    assert.equal(ui.city.value, "2507507");
    assert.equal(ui.city.options.length, 2);
    ui.uf.value = "MG";
    ui.uf.dispatch("change");
    await flush();
    assert.deepEqual(ui.searches.at(-1), ["MG", "JOÃO PESSSOA"]);
    assert.equal(ui.city.value, "");
    assert.equal(ui.submit.disabled, true);
});
