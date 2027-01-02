const test = require("node:test");
const assert = require("node:assert/strict");
const { readFileSync } = require("node:fs");
const { join } = require("node:path");
const { runInNewContext } = require("node:vm");

const window = {};
runInNewContext(readFileSync(join(__dirname, "../../assets/js/result-import-review.js"), "utf8"), { window, AbortController });
const read = (data, key) => data?.[key] ?? data?.[key.toUpperCase()];
const listing = { STATUS: "ok", ITEMS: [
    { SUBMISSIONID: "outside-1", NUMBER: 101, NAME: "Externa" },
    { submissionId: "outside-2", number: 102, name: "Outra" }
] };

function exact(eventId) {
    return {
        STATUS: "probable",
        SOURCE: { NAME: "Prova", DISTANCES: [5000], EXPLICITSTATE: true, AUTHORIZATION: "yes" },
        EVENTS: [{ NAME: "Prova", EVENTID: eventId, STAMP: "stamp-" + eventId, SAMECITY: true, SAMEDATE: true, DISTANCES: [5000] }]
    };
}

function node() {
    return {
        children: [], dataset: {}, options: [], classList: { toggle() {} },
        append(...children) { this.children.push(...children); },
        replaceChildren(...children) { this.children = children; },
        addEventListener(name, fn) { this["on" + name] = fn; },
        setAttribute() {}, querySelector() { return null; }
    };
}

function setup(post, pageIds = [], pairButtons = []) {
    const controls = new Map(), marked = [];
    function find(key) {
        if (!controls.has(key)) controls.set(key, node());
        return controls.get(key);
    }
    const dialog = find("#result-import-review");
    Object.assign(dialog, { querySelector: find, showModal() { this.open = true; }, close() { this.open = false; this.onclose(); } });
    const buttons = pageIds.map((id, index) => ({
        hasAttribute: () => true, closest: node, dataset: { resultImportLinkOpen: id, submissionNumber: String(index) }
    }));
    const probable = find("[data-probable-open]");
    probable.hidden = true;
    window.ResultImportReview.initialize({ querySelector: find, querySelectorAll: () => pairButtons, createElement: node }, buttons, {
        read, post, candidates: data => read(data, "events"), eventId: Number, suggestionStates: {},
        markSuggestion(button) { marked.push(button.dataset.resultImportLinkOpen); }
    });
    assert.equal(probable.hidden, false);
    const control = name => find("[data-review-" + name + "]");
    return { probable, marked, control, rows: () => control("list").children };
}

test("global review works with no page buttons and saves only explicitly selected submissions", async () => {
    const calls = [];
    const { probable, control, rows, marked } = setup(async (action, params) => {
        calls.push([action, { ...params }]);
        if (action === "listar_provaveis_lote") return listing;
        if (action === "comparar_vinculo") return exact(params.submission_id === "outside-1" ? 22 : 33);
        return { STATUS: "saved" };
    });
    await probable.onclick();
    assert.equal(rows().length, 2);
    assert.deepEqual(marked, []);
    assert.equal(control("save").disabled, true);
    assert.equal(control("strong").hidden, true);
    control("strong").onclick();
    const picks = rows().map(row => row.children[0]);
    assert.deepEqual(picks.map(pick => pick.checked), [false, false]);
    picks[1].checked = true;
    picks[1].onchange();
    await control("save").onclick();
    assert.deepEqual(calls, [
        ["listar_provaveis_lote", {}],
        ["comparar_vinculo", { submission_id: "outside-1" }],
        ["comparar_vinculo", { submission_id: "outside-2" }],
        ["confirmar_vinculo_lote", { submission_id: "outside-2", event_id: 33, review_stamp: "stamp-33" }]
    ]);
});

test("each verified pair has one unchecked choice, shows the timer URLs and confirms both numbers once", async () => {
    const calls = [];
    const items = [
        { SUBMISSIONID: "first", NUMBER: 5964, PAIREDNUMBER: 5959,
            TIMERURL: "https://timer.example/data/ABC/event.json", TIMERPUBLICURL: "https://timer.example/#/abc" },
        { submissionId: "second", number: 14265, pairedNumber: 13610,
            timerUrl: "https://timer2.example/data/XYZ/event.json", timerPublicUrl: "https://timer2.example/#/xyz" },
        { submissionId: "individual", number: 4263 }
    ];
    const { probable, control, rows } = setup(async (action, params) => {
        calls.push([action, { ...params }]);
        if (action === "listar_provaveis_lote") return { status: "ok", items };
        if (action === "comparar_vinculo") return exact({ first: 39359, second: 59431, individual: 52236 }[params.submission_id]);
        return { status: "saved" };
    });
    await probable.onclick();
    assert.deepEqual(rows().map(row => row.children[0].checked), [false, false, false]);
    for (const [index, item] of items.slice(0, 2).entries()) {
        const [pick, origin] = rows()[index].children;
        const [pair, notice, urls] = origin.children.slice(-3);
        assert.equal(pair.textContent, "Um vínculo para os envios #" + read(item, "number") + " e #" + read(item, "pairedNumber"));
        assert.match(notice.textContent, /só será arquivado após importar #\d+ com sucesso/);
        assert.equal(urls.open, true);
        assert.deepEqual(urls.children.slice(1).map(line => line.textContent), [read(item, "timerUrl"), read(item, "timerPublicUrl")]);
        pick.checked = true;
        pick.onchange();
    }
    assert.equal(control("save").textContent, "Confirmar vínculos (2)");
    await control("save").onclick();
    assert.deepEqual(calls, [
        ["listar_provaveis_lote", {}],
        ["comparar_vinculo", { submission_id: "first", paired_number: 5959 }],
        ["comparar_vinculo", { submission_id: "second", paired_number: 13610 }],
        ["comparar_vinculo", { submission_id: "individual" }],
        ["confirmar_vinculo_lote", { submission_id: "first", paired_number: 5959, event_id: 39359, review_stamp: "stamp-39359" }],
        ["confirmar_vinculo_lote", { submission_id: "second", paired_number: 13610, event_id: 59431, review_stamp: "stamp-59431" }]
    ]);
});

test("discovered groups show every member and never preselect a catalogue suggestion", async () => {
    const { control, rows } = setup(async () => ({ ...exact(99), MEMBERNUMBERS: [45, 44, 42] }), ["latest"]);
    await control("open").onclick();
    control("strong").onclick();
    assert.equal(rows()[0].children[0].checked, false);
    assert.equal(control("save").disabled, true);
    assert.ok(rows()[0].children[1].children.some(item => item.textContent.includes("#45, #44, #42")));
});

test("direct pair review opens just that pair without preselecting it", async () => {
    const button = Object.assign(node(), { closest: node, dataset: { reviewPair: "latest", submissionNumber: "12" } });
    const { rows, control } = setup(async (_, params) => {
        assert.equal(params.submission_id, "latest");
        return { ...exact(99), pairedNumber: 11 };
    }, ["unrelated"], [button]);
    await button.onclick();
    assert.equal(rows().length, 1);
    assert.equal(rows()[0].children[0].checked, false);
    assert.equal(control("save").disabled, true);
});

test("page review recognizes the server pair only after comparison and never preselects it", async () => {
    const calls = [];
    const { control, rows } = setup(async (action, params) => {
        calls.push([action, { ...params }]);
        if (action === "comparar_vinculo") return {
            ...exact(99), PAIREDNUMBER: 42, TIMERURL: "https://timer.example/data/ABC/event.json",
            TIMERPUBLICURL: "https://timer.example/#/abc"
        };
        return { status: "saved" };
    }, ["newest"]);
    await control("open").onclick();
    control("strong").onclick();
    const pick = rows()[0].children[0];
    assert.equal(pick.checked, false);
    assert.equal(control("save").disabled, true);
    pick.checked = true;
    pick.onchange();
    await control("save").onclick();
    assert.deepEqual(calls, [
        ["comparar_vinculo", { submission_id: "newest" }],
        ["confirmar_vinculo_lote", { submission_id: "newest", paired_number: 42, event_id: 99, review_stamp: "stamp-99" }]
    ]);
});

test("reviewOnly also prevents preselection in ordinary page review; stale global comparisons never mark page rows", async () => {
    let release;
    const pending = new Promise(resolve => { release = resolve; });
    const { probable, control, rows, marked } = setup(async (action, params) => {
        if (action === "listar_provaveis_lote") return listing;
        if (params.submission_id.startsWith("outside")) return pending;
        return params.submission_id === "manual" ? { ...exact(5), REVIEWONLY: true } : exact(6);
    }, ["manual", "safe"]);
    const inFlight = probable.onclick();
    await new Promise(resolve => setImmediate(resolve));
    control("close").onclick();
    await control("open").onclick();
    release(exact(6));
    await inFlight;
    assert.deepEqual(marked, ["manual", "safe"]);
    assert.equal(control("strong").hidden, false);
    control("strong").onclick();
    assert.deepEqual(rows().map(row => row.children[0].checked), [false, true]);
    assert.equal(control("progress").textContent, "Analisadas 2 de 2");
});

test("closing discards a pending list; a fresh open handles errors, empty results and individual failures", async () => {
    let release;
    const pending = new Promise(resolve => { release = resolve; });
    const attempts = [pending, { ERROR: "Sem permissão" }, { status: "ok", items: [] }, listing];
    const { probable, control, rows } = setup(async action => {
        if (action === "listar_provaveis_lote") return attempts.shift();
        throw new Error("unavailable");
    });
    const first = probable.onclick();
    control("close").onclick();
    await probable.onclick();
    release(listing);
    await first;
    assert.equal(control("empty").textContent, "Sem permissão");
    assert.equal(rows().length, 0);
    control("close").onclick();
    await probable.onclick();
    assert.match(control("empty").textContent, /Nenhum vínculo/);
    control("close").onclick();
    await probable.onclick();
    assert.equal(rows().length, 2);
    assert.equal(rows()[0].children[1].children[0].textContent, "Externa");
    assert.equal(rows()[0].children[0].disabled, true);
    assert.equal(control("save").disabled, true);
});
