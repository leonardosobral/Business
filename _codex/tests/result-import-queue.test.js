const test = require("node:test");
const assert = require("node:assert/strict");
const { readFileSync } = require("node:fs");
const { runInNewContext } = require("node:vm");

function loadQueue() {
    try {
        return require("../../assets/js/result-import-queue.js");
    } catch (error) {
        assert.fail("result-import-queue.js precisa existir e exportar a regra da fila");
    }
}

test("extracts the RaceTag event slug from the public URL fragment", () => {
    const queue = loadQueue();

    assert.equal(queue.eventHint({
        publicUrl: "https://resultados.exemplo.com/#/mogeiro-run-2026"
    }), "mogeiro-run-2026");
});

test("prefers submitted event identifiers over URL-derived hints", () => {
    const queue = loadQueue();

    assert.equal(queue.eventHint({
        submittedTag: "mogeiro-road-runners",
        externalEventId: "racezone-981",
        publicUrl: "https://resultados.exemplo.com/#/mogeiro-run-2026"
    }), "mogeiro-road-runners");
    assert.equal(queue.eventHint({
        externalEventId: "racezone-981",
        publicUrl: "https://resultados.exemplo.com/#/mogeiro-run-2026"
    }), "racezone-981");
});

test("falls back to the final public URL path segment", () => {
    const queue = loadQueue();

    assert.equal(queue.eventHint({
        publicUrl: "https://resultados.exemplo.com/eventos/t-explore-queimadas-2026/?origem=rr"
    }), "t-explore-queimadas-2026");
});

test("extracts the external ID from a technical event.json URL", () => {
    const queue = loadQueue();

    assert.equal(queue.eventHint({
        dataUrl: "https://resultados.exemplo.com/data/47116/event.json"
    }), "47116");
    assert.equal(queue.eventHint({
        publicUrl: "https://resultados.exemplo.com/data/47116/event.json"
    }), "47116");
});

test("returns no event hint for missing or malformed sources", () => {
    const queue = loadQueue();

    assert.equal(queue.eventHint({}), "");
    assert.equal(queue.eventHint({ publicUrl: "nao-e-url" }), "");
});

test("allows discarding only pending or failed submissions with process permission", () => {
    const queue = loadQueue();

    assert.equal(queue.canDiscard(true, "pendente"), true);
    assert.equal(queue.canDiscard(true, "falhou"), true);
    assert.equal(queue.canDiscard(false, "pendente"), false);
    assert.equal(queue.canDiscard(true, "processando"), false);
    assert.equal(queue.canDiscard(true, "processado"), false);
    assert.equal(queue.canDiscard(true, "cancelado"), false);
});

test("hides cancelled submissions only from the unfiltered queue", () => {
    const queue = loadQueue();

    assert.equal(queue.shouldList("cancelado", ""), false);
    assert.equal(queue.shouldList("cancelado", "cancelado"), true);
    assert.equal(queue.shouldList("pendente", ""), true);
    assert.equal(queue.shouldList("arquivado", ""), false);
    assert.equal(queue.shouldList("arquivado", "arquivado"), true);
    assert.equal(queue.shouldList("arquivado", "", true), true);
    assert.equal(queue.shouldList("cancelado", "", true), true);
});

test("renders the external event hint in unlinked queue rows", () => {
    const queue = loadQueue();
    const hintElement = {
        dataset: {
            submittedTag: "",
            externalEventId: "",
            publicUrl: "https://resultados.exemplo.com/#/mogeiro-run-2026",
            dataUrl: ""
        },
        textContent: "aguardando identificação"
    };
    const root = {
        querySelectorAll(selector) {
            return selector === "[data-result-import-event-hint]" ? [hintElement] : [];
        }
    };

    queue.initialize(root);

    assert.equal(hintElement.textContent, "Evento externo: mogeiro-run-2026");
});

test("uses the external event as the compact row title without replacing the original hint", () => {
    const queue = loadQueue();
    const hint = { dataset: { hintStyle: "title", publicUrl: "https://resultados.exemplo.com/#/mogeiro-run-2026" } };
    queue.initialize({ querySelectorAll(selector) { return selector === "[data-result-import-event-hint]" ? [hint] : []; } });
    assert.equal(hint.textContent, "mogeiro run 2026");
    assert.equal(hint.title, "mogeiro-run-2026");
});

test("applies discard and default-list rules to queue elements", () => {
    const queue = loadQueue();
    const cancelledRow = { dataset: { status: "cancelado" }, hidden: false };
    const processedForm = {
        dataset: { canProcess: "true", status: "processado" },
        hidden: false
    };
    const root = {
        querySelector(selector) {
            return selector === "[data-result-import-queue]"
                ? { dataset: { selectedStatus: "" } }
                : null;
        },
        querySelectorAll(selector) {
            if (selector === "[data-result-import-row]") {
                return [cancelledRow];
            }
            if (selector === "[data-result-import-discard]") {
                return [processedForm];
            }
            return [];
        }
    };

    queue.initialize(root);

    assert.equal(cancelledRow.hidden, true);
    assert.equal(processedForm.hidden, true);
});

test("opens progress and posts a batch directly without a browser confirmation", async () => {
    const steps = [];
    const parts = {
        title: { focus() {} },
        status: {},
        items: { replaceChildren() {}, querySelectorAll() { return []; } },
        spinner: {},
        close: { addEventListener() {} },
        refresh: {}
    };
    const dialog = {
        open: false,
        addEventListener() {},
        showModal() { this.open = true; steps.push("modal"); },
        querySelector(selector) { return parts[selector.slice("[data-result-import-run-".length, -1)]; }
    };
    const host = {
        confirm() { assert.fail("batch processing must not open a native confirmation"); },
        async fetch(action, request) {
            steps.push("fetch");
            assert.equal(action, "/administracao/importacoes-resultados/?vinculo=com");
            assert.equal(request.method, "POST");
            assert.equal(request.credentials, "same-origin");
            assert.equal(request.body.get("result_import_queue_action"), "processar_lote");
            assert.equal(request.body.get("result_import_queue_csrf"), "test-token");
            return { ok: true, json: async () => ({ ids: [] }) };
        }
    };
    const button = { setAttribute() {} };
    let submit;
    const form = {
        action: "/administracao/importacoes-resultados/?vinculo=com",
        ownerDocument: { defaultView: host },
        dataset: { batchLabel: "Processar em lote" },
        elements: { namedItem() { return null; } },
        hasAttribute(name) { return name === "data-result-import-batch"; },
        querySelector() { return button; },
        addEventListener(type, listener) { if (type === "submit") submit = listener; }
    };
    const root = {
        querySelector(selector) { return selector === "[data-result-import-run-dialog]" ? dialog : null; },
        querySelectorAll(selector) { return selector === "[data-result-import-run]" ? [form] : []; }
    };
    const context = { URLSearchParams, FormData: function () {
        return [["result_import_queue_action", "processar_lote"], ["result_import_queue_csrf", "test-token"]];
    } };
    runInNewContext(readFileSync(require.resolve("../../assets/js/result-import-queue.js"), "utf8"), context);
    context.ResultImportQueue.initialize(root);

    await submit({ preventDefault() { steps.push("prevented"); } });

    assert.deepEqual(steps, ["prevented", "modal", "fetch"]);
    assert.equal(parts.title.textContent, "Processar em lote");
    assert.equal(parts.status.textContent, "Nenhuma prova disponível para esta rodada.");
    assert.equal(parts.close.disabled, false);
});
