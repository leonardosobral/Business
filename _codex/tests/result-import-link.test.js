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
        dispatch(type, event) { return listeners.get(type)(event); },
        replaceChildren() { this.options = []; this.value = ""; },
        appendChild(option) { this.options.push(option); },
        focus() {}, closest() { return null; }, querySelector() { return null; }, removeAttribute(name) { delete this[name]; }
    };
}

function linkModalFixture(responses = new Map(), settings = {}) {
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
    const submissionId = "00000000-0000-4000-8000-000000000007";
    const button = control("link-open");
    Object.assign(button.dataset, {
        resultImportLinkOpen: submissionId,
        submissionNumber: "7", resultImportExpressAllowed: settings.allowed === false ? "false" : "true",
        resultImportAwaitingAllowed: settings.awaitingAllowed ? "true" : "false",
        currentEventId: settings.currentEventId || "",
        linkSuggestion: JSON.stringify(settings.suggestion || { status: "no_match", events: [] })
    });
    const resume = control("resume-data");
    resume.hidden = true;
    resume.dataset.resultImportResumeData = submissionId;

    const searches = [];
    const actions = [];
    const confirms = [];
    const reloads = [];
    const storage = new Map();
    const timers = new Map();
    let timerId = 0;
    const window = {
        document: {
            querySelector: selector => selector === "[data-result-import-link-dialog]" ? dialog
                : selector === "[data-result-import-link-feedback]" ? control("link-feedback") : null,
            querySelectorAll: selector => selector === "[data-result-import-link-open]" ? [button]
                : selector === "[data-result-import-resume-data]" && settings.hasResume ? [resume] : [],
            createElement: element
        },
        location: { href: "https://example.invalid/fila/", origin: "https://example.invalid", reload() { reloads.push(this.href); } },
        sessionStorage: { getItem: key => storage.get(key), removeItem: key => storage.delete(key), setItem: (key, value) => storage.set(key, value) },
        confirm(message) { confirms.push(message); return settings.confirm !== false; },
        fetch: async (url, { body, method, credentials }) => {
            assert.equal(url, window.location.href);
            assert.equal(body.get("result_import_queue_csrf"), "fixture-token");
            const action = body.get("result_import_queue_action");
            actions.push(action);
            if (action === "preparar_evento_expresso") {
                return { ok: true, json: async () => ({ STATUS: "ready", DRAFT: settings.draft || {
                    NAME: "Corrida da fixture", STARTDATE: "2026-11-29", UF: "PB", CITY: "JOÃO PESSSOA", CITYID: 0
                } }) };
            }
            if (action === "buscar_vinculo") {
                return { ok: true, json: async () => ({ events: settings.searchResults || [] }) };
            }
            if (action === "criar_evento_expresso" && settings.duplicate) {
                return { ok: false, json: async () => settings.duplicate };
            }
            if (["aguardar_dados", "retomar_dados"].includes(action)) {
                assert.equal(method, "POST");
                assert.equal(credentials, "same-origin");
                assert.equal(body.get("submission_id"), submissionId);
                assert.deepEqual([...body.keys()].sort(), ["result_import_queue_action", "result_import_queue_csrf", "submission_id"]);
                if (settings.awaitingError) return { ok: false, json: async () => settings.awaitingError };
                return { ok: true, json: async () => action === "aguardar_dados"
                    ? { status: "awaiting_data", message: "Versões preservadas." } : { STATUS: "resumed_data", MESSAGE: "De volta às pendências." } };
            }
            assert.equal(action, "buscar_municipio_expresso", "unexpected submission action in the fixture");
            const search = body.get("search");
            const uf = body.get("uf");
            searches.push([uf, search]);
            return { ok: true, json: async () => ({ CITIES: responses.get(`${uf}:${search}`) || [] }) };
        },
        setTimeout(fn) { timers.set(++timerId, fn); return timerId; },
        clearTimeout(id) { timers.delete(id); }
    };

    runInNewContext(source, { window, URL, URLSearchParams });
    return { button, control, searches, actions, timers, confirms, reloads, storage };
}

async function openExpressDraft(responses) {
    const { button, control, searches, timers } = linkModalFixture(responses);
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

test("Cadastro expresso stays available for an unlinked race regardless of suggested matches", async () => {
    for (const state of ["probable", "review", "no_match", "insufficient", "unavailable", "unsupported"]) {
        const { button, control } = linkModalFixture(new Map(), {
            suggestion: { status: state, events: ["probable", "review"].includes(state) ? [{ eventId: 123, label: "Outra prova" }] : [] }
        });
        button.dispatch("click");
        await flush();
        assert.equal(control("link-create").hidden, false, state);
        assert.equal(control("link-create").disabled, false, state);
    }
});

test("manual search and the express draft preserve suggestions without creating an event", async () => {
    const { button, control, actions, timers } = linkModalFixture(new Map(), {
        searchResults: [{ eventId: 123, label: "Outra prova" }],
        draft: { metadataAvailable: false }
    });
    button.dispatch("click");
    const search = control("link-search");
    const choice = control("link-choice");
    const create = control("link-create");
    search.value = "corrida";
    search.dispatch("input");
    assert.equal(create.hidden, false);
    for (const [id, callback] of timers) { timers.delete(id); callback(); }
    await flush();
    assert.equal(choice.options[0].value, "123");
    assert.equal(create.hidden, false);
    choice.value = "123";
    await create.dispatch("click");
    assert.equal(control("express-fields").hidden, false);
    assert.equal(control("express-submit").disabled, true);
    assert.match(control("link-status").textContent, /Preencha e confira/);
    control("express-back").dispatch("click");
    assert.equal(control("express-fields").hidden, true);
    assert.equal(create.hidden, false);
    assert.equal(choice.options[0].value, "123");
    assert.equal(choice.value, "123");
    assert.deepEqual(actions, ["buscar_vinculo", "preparar_evento_expresso"]);
});

test("the express action is unavailable when blocked by the queue's eligibility marker", async () => {
    const { button, control, actions } = linkModalFixture(new Map(), { allowed: false, currentEventId: "123" });
    button.dispatch("click");
    assert.equal(control("link-create").hidden, true);
    assert.equal(control("link-create").disabled, true);
    await control("link-create").dispatch("click");
    assert.deepEqual(actions, []);
});

test("a duplicate response returns to the existing candidate without bypassing validation", async () => {
    const { button, control, actions } = linkModalFixture(new Map(), {
        draft: { name: "Corrida da fixture", startDate: "2026-11-29", uf: "PB", city: "João Pessoa", cityId: 2507507 },
        duplicate: { status: "duplicate", events: [{ eventId: 123, label: "Cadastro existente" }], error: "Confira o cadastro existente." }
    });
    button.dispatch("click");
    await control("link-create").dispatch("click");
    assert.equal(control("express-submit").disabled, false);
    await control("link-form").dispatch("submit", { preventDefault() {} });
    assert.equal(control("express-fields").hidden, true);
    assert.equal(control("link-create").hidden, false);
    assert.equal(control("link-choice").options[0].value, "123");
    assert.match(control("link-status").textContent, /Confira o cadastro existente/);
    assert.deepEqual(actions, ["preparar_evento_expresso", "criar_evento_expresso"]);
});

test("an eligible unlinked source is held directly without linking, creating or importing anything", async () => {
    const { button, control, actions, confirms, reloads, storage } = linkModalFixture(new Map(), { awaitingAllowed: true, confirm: false });
    button.dispatch("click");
    assert.equal(control("awaiting-data").hidden, false);
    assert.equal(control("awaiting-data").disabled, false);
    await control("awaiting-data").dispatch("click");
    assert.deepEqual(confirms, []);
    assert.deepEqual(actions, ["aguardar_dados"]);
    assert.deepEqual(reloads, ["https://example.invalid/fila/"]);
    assert.equal(JSON.parse(storage.get("business-result-import-link-feedback")).message, "Versões preservadas.");
});

test("holding is not attempted without the server marker", async () => {
    const hidden = linkModalFixture();
    hidden.button.dispatch("click");
    assert.equal(hidden.control("awaiting-data").hidden, true);
    assert.equal(hidden.control("awaiting-data").disabled, true);
    await hidden.control("awaiting-data").dispatch("click");
    assert.deepEqual(hidden.confirms, []);
    assert.deepEqual(hidden.actions, []);
});

test("returning a held source to pending shows success only after confirmation from the server", async () => {
    const accepted = linkModalFixture(new Map(), { hasResume: true });
    assert.equal(accepted.control("resume-data").hidden, false);
    await accepted.control("resume-data").dispatch("click");
    assert.deepEqual(accepted.actions, ["retomar_dados"]);
    assert.deepEqual(accepted.reloads, ["https://example.invalid/fila/"]);
    assert.equal(JSON.parse(accepted.storage.get("business-result-import-link-feedback")).message, "De volta às pendências.");

    const rejected = linkModalFixture(new Map(), { hasResume: true, awaitingError: { status: "unavailable", error: "O envio já mudou." } });
    await rejected.control("resume-data").dispatch("click");
    assert.deepEqual(rejected.actions, ["retomar_dados"]);
    assert.deepEqual(rejected.reloads, []);
    assert.equal(rejected.control("resume-data").disabled, false);
    assert.equal(rejected.control("link-feedback").textContent, "O envio já mudou.");
});
