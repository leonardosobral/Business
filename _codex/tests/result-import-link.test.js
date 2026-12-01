const test = require("node:test");
const assert = require("node:assert/strict");
const { readFileSync } = require("node:fs");
const { join } = require("node:path");
const { runInNewContext } = require("node:vm");

const source = readFileSync(join(__dirname, "../../assets/js/result-import-link.js"), "utf8");
const flush = () => new Promise(resolve => setImmediate(resolve));

function element() {
    const listeners = new Map();
    const attributes = new Map();
    return {
        value: "", options: [], dataset: {}, disabled: false, hidden: false, open: false, textContent: "",
        classList: { toggle() {} },
        addEventListener(type, listener) { listeners.set(type, listener); },
        dispatch(type, event) { return listeners.get(type)(event); },
        replaceChildren() { this.options = []; this.value = ""; },
        appendChild(option) { this.options.push(option); },
        setAttribute(name, value) { attributes.set(name, String(value)); },
        getAttribute(name) { return attributes.get(name) ?? null; },
        removeAttribute(name) { attributes.delete(name); delete this[name]; },
        set innerHTML(value) { assert.fail("External source content must be displayed as text, not HTML: " + value); },
        focus() {}, closest() { return null; }, querySelector() { return null; }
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
    dialog.close = () => { dialog.open = false; dialog.dispatch("close"); };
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
    const otherButton = control("link-open-other");
    Object.assign(otherButton.dataset, button.dataset, {
        resultImportLinkOpen: "00000000-0000-4000-8000-000000000008",
        submissionNumber: "8"
    });
    const resume = control("resume-data");
    resume.hidden = true;
    resume.dataset.resultImportResumeData = submissionId;

    const searches = [];
    const actions = [];
    const inspections = [];
    const confirms = [];
    const reloads = [];
    const storage = new Map();
    const timers = new Map();
    let timerId = 0;
    const window = {
        document: {
            querySelector: selector => selector === "[data-result-import-link-dialog]" ? dialog
                : selector === "[data-result-import-link-feedback]" ? control("link-feedback") : null,
            querySelectorAll: selector => selector === "[data-result-import-link-open]" ? (settings.withOther ? [button, otherButton] : [button])
                : selector === "[data-result-import-resume-data]" && settings.hasResume ? [resume] : [],
            createElement: element
        },
        location: { href: "https://example.invalid/fila/", origin: "https://example.invalid", reload() { reloads.push(this.href); } },
        sessionStorage: { getItem: key => storage.get(key), removeItem: key => storage.delete(key), setItem: (key, value) => storage.set(key, value) },
        confirm(message) { confirms.push(message); return settings.confirm !== false; },
        AbortController,
        fetch: async (url, { body, method, credentials, signal }) => {
            assert.equal(url, window.location.href);
            assert.equal(body.get("result_import_queue_csrf"), "fixture-token");
            const action = body.get("result_import_queue_action");
            actions.push(action);
            if (action === "inspecionar_fonte_resultado") {
                assert.equal(method, "POST");
                assert.equal(credentials, "same-origin");
                assert.deepEqual([...body.keys()].sort(), ["result_import_queue_action", "result_import_queue_csrf", "submission_id"]);
                assert.ok(signal instanceof AbortSignal);
                const request = { id: body.get("submission_id"), signal };
                inspections.push(request);
                assert.ok(settings.inspect, "unexpected source inspection in the fixture");
                const result = await settings.inspect(request, inspections.length);
                return { ok: true, json: async () => result };
            }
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
    return { button, otherButton, control, searches, actions, inspections, timers, confirms, reloads, storage };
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

function showInspection(control, open) {
    const details = control("source-details");
    details.open = open;
    return details.dispatch("toggle");
}

test("the JSON source panel loads only when opened, once per modal, and displays literal text", async () => {
    const event = '{"name":"<b>Corrida da fixture</b>"}';
    const catalogue = '{"id":"123","place":"São Paulo/SP"}';
    const { button, control, actions, inspections, reloads } = linkModalFixture(new Map(), {
        inspect: () => ({
            STATUS: "ok",
            EVENT: { STATUS: "ok", TEXT: event, TRUNCATED: false },
            CATALOGUE: { STATUS: "ok", TEXT: catalogue, TRUNCATED: false }
        })
    });
    button.dispatch("click");
    await flush();
    assert.equal(control("source-details").open, false);
    assert.deepEqual(actions, []);

    await showInspection(control, true);
    await flush();
    assert.equal(inspections.length, 1);
    assert.equal(inspections[0].id, button.dataset.resultImportLinkOpen);
    assert.match(control("source-event-text").textContent, /<b>Corrida da fixture<\/b>/);
    assert.match(control("source-catalogue-text").textContent, /São Paulo\/SP/);
    assert.equal(control("source-event-text").hidden, false);
    assert.equal(control("source-catalogue-text").hidden, false);

    await showInspection(control, false);
    await showInspection(control, true);
    await flush();
    assert.deepEqual(actions, ["inspecionar_fonte_resultado"]);

    control("link-close").dispatch("click");
    button.dispatch("click");
    assert.equal(control("source-details").open, false);
    assert.equal(inspections.length, 1);
    await showInspection(control, true);
    await flush();
    assert.equal(inspections.length, 2, "reopening the modal can read the current source again");
    assert.deepEqual(reloads, []);
});

test("source inspection keeps a valid file visible when the other result is unavailable", async () => {
    const { button, control, inspections } = linkModalFixture(new Map(), {
        inspect: (_, attempt) => attempt === 1
            ? { status: "ok", event: { status: "unavailable" }, catalogue: { status: "ok", text: '{"id":"corrida"}', truncated: true } }
            : { status: "ok", event: { status: "ok", text: '{"name":"Prova"}' }, catalogue: { status: "not_found" } }
    });
    button.dispatch("click");
    await showInspection(control, true);
    await flush();
    assert.equal(control("source-event-text").hidden, true);
    assert.ok(control("source-event-status").textContent.trim());
    assert.equal(control("source-catalogue-text").hidden, false);
    assert.match(control("source-catalogue-text").textContent, /corrida/);
    assert.match(control("source-catalogue-status").textContent, /limitad|truncad/i);
    assert.equal(control("source-retry").hidden, false);

    await control("source-retry").dispatch("click");
    await flush();
    assert.equal(inspections.length, 2);
    assert.equal(control("source-event-text").hidden, false);
    assert.match(control("source-event-text").textContent, /Prova/);
    assert.equal(control("source-catalogue-text").hidden, true);
    assert.ok(control("source-catalogue-status").textContent.trim());
});

test("a failed inspection can be retried without changing the current queue", async () => {
    const { button, control, inspections, reloads } = linkModalFixture(new Map(), {
        inspect: (_, attempt) => {
            if (attempt === 1) throw new Error("fixture network error");
            return { status: "ok", event: { status: "ok", text: '{"id":"recuperado"}' }, catalogue: { status: "not_found" } };
        }
    });
    button.dispatch("click");
    await showInspection(control, true);
    await flush();
    assert.equal(control("source-retry").hidden, false);
    assert.ok(control("source-status").textContent.trim());
    assert.doesNotMatch(control("source-status").textContent, /fixture network error/);

    await control("source-retry").dispatch("click");
    await flush();
    assert.equal(inspections.length, 2);
    assert.equal(control("source-retry").hidden, true);
    assert.match(control("source-event-text").textContent, /recuperado/);
    assert.deepEqual(reloads, []);
});

test("closing the modal aborts inspection and a late response cannot replace a different race", async () => {
    const responses = new Map();
    const { button, otherButton, control, inspections } = linkModalFixture(new Map(), {
        withOther: true,
        inspect: request => new Promise(resolve => responses.set(request.id, resolve))
    });
    const firstId = button.dataset.resultImportLinkOpen;
    const otherId = otherButton.dataset.resultImportLinkOpen;

    button.dispatch("click");
    showInspection(control, true);
    await flush();
    assert.equal(inspections.length, 1);
    await showInspection(control, false);
    showInspection(control, true);
    await flush();
    assert.equal(inspections.length, 1, "rapid toggle does not duplicate an in-flight inspection");

    control("link-close").dispatch("click");
    assert.equal(inspections[0].signal.aborted, true);
    otherButton.dispatch("click");
    assert.equal(control("source-details").open, false);
    showInspection(control, true);
    await flush();
    assert.deepEqual(inspections.map(request => request.id), [firstId, otherId]);

    responses.get(firstId)({ status: "ok", event: { status: "ok", text: '{"name":"Prova anterior"}' } });
    await flush();
    assert.doesNotMatch(control("source-event-text").textContent, /Prova anterior/);
    responses.get(otherId)({ status: "ok", event: { status: "ok", text: '{"name":"Prova atual"}' } });
    await flush();
    assert.match(control("source-event-text").textContent, /Prova atual/);
});
