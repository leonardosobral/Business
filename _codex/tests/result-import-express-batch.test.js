const test = require("node:test");
const assert = require("node:assert/strict");
const { readFileSync } = require("node:fs");
const { join } = require("node:path");
const { runInNewContext } = require("node:vm");
const source = path => readFileSync(join(__dirname, "../..", path), "utf8");
const markup = source("administracao/importacoes-resultados/includes/express-batch.cfm");
const script = source("assets/js/result-import-express-batch.js");
const review = source("assets/js/result-import-review.js");
const item = number => ({
    SUBMISSIONID: "id-" + number, NUMBER: number, STAMP: "stamp-" + number,
    NAME: "Corrida " + number, STARTDATE: "2026-12-31", CITY: "João Pessoa", CITYID: 123,
    UF: "PB", TYPE: "rua", PLACE: "JOÃO PESSOA - PB", DISTANCES: [500, 1000, 5000]
});

function element() {
    const listeners = {}, controls = new Map();
    return {
        value: "", children: [], hidden: false, disabled: false, validity: { badInput: false },
        classList: { toggle() {} }, focus() {},
        append(node) { this.children.push(node); },
        replaceChildren() { this.children = []; },
        addEventListener(name, fn) { listeners[name] = fn; },
        emit(name, event) { return listeners[name](event); },
        querySelector(selector) {
            const key = selector.slice(1, -1);
            assert.ok(markup.includes(key), "missing control: " + key);
            if (!controls.has(key)) controls.set(key, element());
            return controls.get(key);
        },
        get(name) { return this.querySelector("[data-eb-" + name + "]"); },
        set innerHTML(value) { assert.fail("unsafe HTML: " + value); }
    };
}

function modal(items, respond = () => assert.fail("unexpected action")) {
    const open = element(), dialog = element(), calls = [], messages = [], timers = new Set();
    dialog.get("template").content = { firstElementChild: { cloneNode: element } };
    dialog.showModal = () => { dialog.open = true; };
    dialog.close = () => { dialog.open = false; dialog.emit("close"); };
    const page = {
        createElement: element,
        querySelector: selector => ({ "[data-express-batch-open]": open, "#result-import-express-batch": dialog })[selector]
    };
    const window = {
        location: { href: "https://example.test/fila/?pagina=4", reload: () => messages.push("reload") },
        AbortController,
        setTimeout: fn => { timers.add(fn); return fn; }, clearTimeout: fn => timers.delete(fn)
    };
    runInNewContext(review, { window });
    runInNewContext(script, { window, URL });
    window.ResultImportExpressBatch.initialize(page, {
        read: (object, key) => object[key] ?? object[key.toUpperCase()],
        candidates: result => result.events,
        eventId: id => /^[1-9][0-9]*$/.test(id) ? id : "",
        reloadWithFeedback: message => messages.push(message),
        post: async (action, data, signal) => {
            calls.push({ action, data: { ...data }, signal });
            if (action === "listar_expresso_lote") return { STATUS: "ok", ITEMS: items };
            return respond(action, data, signal);
        }
    });
    return {
        calls, messages, dialog, open: () => open.emit("click"),
        click: name => dialog.get(name).emit("click"),
        row: index => dialog.get("list").children[index],
        tick() { const [fn] = timers; timers.delete(fn); return fn(); }
    };
}

function select(row) {
    const check = row.get("check");
    assert.equal(check.disabled, false);
    check.checked = true;
    check.emit("change");
}

test("the initial 26 are read-only until selection and separate explicit confirmation", async () => {
    const items = Array.from({ length: 26 }, (_, i) => item(i + 1));
    Object.assign(items[0], { URL: "javascript:alert(1)", PUBLICURL: "https://example.test/prova/" });
    const ui = modal(items, () => ({ STATUS: "created", EVENTID: 902 }));
    await ui.open();
    const first = ui.row(0);
    assert.equal(ui.dialog.get("list").children.length, 26);
    assert.ok(ui.dialog.get("list").children.every(node => !node.get("check").checked));
    assert.equal(first.get("url").href, undefined);
    assert.equal(first.get("public").href, items[0].PUBLICURL);
    assert.match(first.get("detail").href, /pagina=4&id=id-1/);
    assert.match(first.get("info").textContent, /500 m · 1 km · 5 km/);
    assert.equal(ui.dialog.get("review").disabled, true);
    select(first);
    await ui.click("confirm");
    ui.click("review");
    assert.equal(first.disabled, true);
    assert.equal(ui.row(1).hidden, true);
    ui.click("back");
    assert.equal(first.disabled, false);
    first.get("start").value = "2027-01-01";
    first.get("start").emit("input");
    assert.equal(first.get("end").value, "2027-01-01");
    first.get("name").value = "  Corrida da Virada ";
    ui.click("review");
    assert.deepEqual(ui.calls.map(call => call.action), ["listar_expresso_lote"]);
    await Promise.all([ui.click("confirm"), ui.click("confirm")]);
    assert.deepEqual(ui.calls.map(call => call.action), ["listar_expresso_lote", "criar_evento_expresso_lote"]);
    assert.deepEqual(ui.calls[1].data, {
        submission_id: "id-1", review_stamp: "stamp-1", name: "Corrida da Virada",
        start_date: "2027-01-01", end_date: "2027-01-01", uf: "PB", city_id: "123", event_type: "rua"
    });
    assert.match(first.get("note").textContent, /ID 902/);
    ui.click("back");
    assert.equal(first.get("check").disabled, true);
    ui.click("close");
    assert.match(ui.messages[0], /^1 cadastro/);
});

test("blocked sports stay read-only; unknown types, invalid dates and missing stamps cannot be selected", async () => {
    const ui = modal([{ ...item(1), BLOCKED: true, WARNING: "MTB", CITYID: 0 }, { ...item(2), TYPE: "" }, { ...item(3), STAMP: "" }]);
    await ui.open();
    assert.equal(ui.row(0).disabled, true);
    assert.equal(ui.row(0).get("warning").textContent, "MTB");
    assert.equal(ui.row(2).get("check").disabled, true);
    const row = ui.row(1);
    assert.equal(row.get("check").disabled, true);
    row.get("type").value = "trail";
    row.get("type").emit("change");
    select(row);
    row.get("end").value = "2026-01-01";
    row.get("end").emit("input");
    assert.equal(row.get("check").checked, false);
    assert.equal(row.get("check").disabled, true);
    ui.click("close");
    assert.equal(ui.calls.length, 1);
    assert.equal(ui.messages.length, 0);
});

test("changing UF clears a selected city; late lookups cannot replace the unique current match", async () => {
    let finish;
    const ui = modal([item(1)], (action, data) => {
        assert.equal(action, "buscar_municipio_expresso");
        if (data.uf === "SP") return new Promise(resolve => { finish = resolve; });
        return { CITIES: [{ CITYID: 42, LABEL: "Curvelo/MG" }] };
    });
    await ui.open();
    const row = ui.row(0);
    select(row);
    row.get("uf").value = "SP";
    row.get("uf").emit("change");
    const slow = ui.tick();
    assert.equal(row.get("check").checked, false);
    assert.equal(row.get("city").value, "");
    row.get("uf").value = "MG";
    row.get("search").value = "CURVELO";
    row.get("uf").emit("change");
    await ui.tick();
    finish({ cities: [{ cityId: 11, label: "Teste/SP" }] });
    await slow;
    assert.equal(ui.calls[1].signal.aborted, true);
    assert.equal(row.get("city").value, "42");
    assert.equal(row.get("check").checked, false);
    assert.equal(row.get("check").disabled, false);
});

test("a duplicate names the candidate; uncertain transport stops the batch without retrying", async () => {
    const ui = modal([item(1), item(2), item(3)], (_, data) => {
        if (data.submission_id === "id-1") return { status: "duplicate", error: "Já existe.", events: [{ label: "Corrida · ID 10" }] };
        throw new Error("no response");
    });
    await ui.open();
    [0, 1, 2].forEach(i => select(ui.row(i)));
    ui.click("review");
    await ui.click("confirm");
    assert.match(ui.row(0).get("note").textContent, /ID 10/);
    assert.match(ui.row(1).get("note").textContent, /Sem confirmação/);
    assert.match(ui.dialog.get("summary").textContent, /1 não enviada/);
    assert.equal(ui.calls.length, 3);
    ui.click("back");
    assert.equal(ui.row(1).disabled, true);
    assert.equal(ui.row(2).disabled, false);
    ui.click("close");
    assert.deepEqual(ui.messages, ["reload"]);
});
