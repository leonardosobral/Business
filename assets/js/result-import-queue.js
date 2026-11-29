(function (root, factory) {
    var api = factory();

    if (typeof module === "object" && module.exports) {
        module.exports = api;
    } else {
        root.ResultImportQueue = api;
    }
})(typeof globalThis !== "undefined" ? globalThis : this, function () {
    "use strict";

    function normalized(value) {
        return String(value || "").trim();
    }

    function decodeToken(value) {
        try {
            return decodeURIComponent(normalized(value));
        } catch (error) {
            return normalized(value);
        }
    }

    function parseUrl(value) {
        if (!normalized(value)) {
            return null;
        }

        try {
            return new URL(normalized(value));
        } catch (error) {
            return null;
        }
    }

    function lastSegment(value) {
        var segments = normalized(value).replace(/^#/, "").split("/").filter(Boolean);
        return segments.length ? decodeToken(segments[segments.length - 1]) : "";
    }

    function publicUrlHint(value) {
        var parsedUrl = parseUrl(value);

        if (!parsedUrl) {
            return "";
        }

        return lastSegment(parsedUrl.hash)
            || technicalUrlHint(value)
            || lastSegment(parsedUrl.pathname);
    }

    function technicalUrlHint(value) {
        var parsedUrl = parseUrl(value);
        var match = parsedUrl && parsedUrl.pathname.match(/\/data\/([^/]+)\/event\.json\/?$/i);

        return match ? decodeToken(match[1]) : "";
    }

    function eventHint(values) {
        values = values || {};

        return normalized(values.submittedTag)
            || normalized(values.externalEventId)
            || publicUrlHint(values.publicUrl)
            || technicalUrlHint(values.dataUrl);
    }

    function canDiscard(canProcess, status) {
        return Boolean(canProcess) && ["pendente", "falhou"].indexOf(normalized(status).toLowerCase()) >= 0;
    }

    function shouldList(status, selectedStatus, history) {
        var normalizedStatus = normalized(status).toLowerCase();
        var normalizedFilter = normalized(selectedStatus).toLowerCase();

        return normalizedFilter ? normalizedStatus === normalizedFilter : Boolean(history) || ["cancelado", "arquivado"].indexOf(normalizedStatus) < 0;
    }

    function payloadField(payload, key) {
        return payload && (payload[key] ?? payload[key.toUpperCase()]);
    }

    async function postRun(host, action, body) {
        var response = await host.fetch(action, {
            method: "POST",
            credentials: "same-origin",
            redirect: "error",
            headers: { Accept: "application/json" },
            body: body
        });
        var payload = await response.json();
        if (!response.ok || payloadField(payload, "error")) {
            return { error: normalized(payloadField(payload, "error")) || "A fila não aceitou a solicitação." };
        }
        return payload;
    }

    var submissionIdPattern = /^[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}$/i;
    var outcomeLabels = {
        processado: { label: "Processado", color: "success" },
        ignorado: { label: "Ignorado", color: "warning" },
        falhou: { label: "Falha", color: "danger" }
    };

    function appendRunItem(list, item, id) {
        var state = payloadField(item, "status");
        var returnedId = normalized(payloadField(item, "submissionId"));
        if (!Object.prototype.hasOwnProperty.call(outcomeLabels, state) || (returnedId && returnedId.toLowerCase() !== id.toLowerCase())) {
            throw new Error("Resposta inesperada ao processar a prova");
        }

        var document = list.ownerDocument;
        var row = document.createElement("li");
        row.className = "border-top py-2 small result-import-id";
        var badge = document.createElement("span");
        var warning = state === "processado" && payloadField(item, "warning") === true;
        var outcome = warning ? { label: "Processado com avisos", color: "warning" } : outcomeLabels[state];
        badge.className = "badge badge-" + outcome.color + " me-2";
        badge.textContent = outcome.label;
        var heading = document.createElement("strong");
        heading.textContent = normalized(payloadField(item, "label")) || "Submissão " + id;
        var message = document.createElement("div");
        message.className = "mt-1";
        message.textContent = normalized(payloadField(item, "message"));
        var link = document.createElement("a");
        link.href = "/racetag/?submission_id=" + encodeURIComponent(id);
        link.textContent = "Ver no RaceTag";
        link.className = "d-inline-block mt-1";
        link.hidden = true;
        row.append(badge, heading, message, link);
        list.appendChild(row);
        return { state: state, warning: warning, label: outcome.label };
    }

    async function runImport(form, host, modal, onItem) {
        var batch = form.hasAttribute("data-result-import-batch");
        var counts = { processado: 0, ignorado: 0, falhou: 0 };
        var warnings = 0;
        var checked = 0;

        try {
            var body = new URLSearchParams(new FormData(form));
            var ids = [body.get("submission_id")];
            if (batch) {
                var plan = await postRun(host, form.action, body);
                if (plan.error) {
                    modal.status.textContent = plan.error;
                    return;
                }
                ids = payloadField(plan, "ids");
            }
            if (!Array.isArray(ids) || ids.length > 10 || ids.some(function (id) {
                return typeof id !== "string" || !submissionIdPattern.test(id);
            })) {
                throw new Error("Resposta inesperada ao selecionar o lote");
            }
            if (ids.length === 0) {
                modal.status.textContent = "Nenhuma prova disponível para esta rodada.";
                return;
            }

            body.set("result_import_queue_action", "processar_vinculada");
            for (var id of ids) {
                if (batch) {
                    modal.status.textContent = "Conferindo autorização e processando a prova " + (checked + 1) + " de " + ids.length + "…";
                }
                body.set("submission_id", id);
                var result = await postRun(host, form.action, body);
                if (result.error) {
                    modal.status.textContent = batch ? "Rodada interrompida após " + checked + " de " + ids.length + " provas. " + result.error : result.error;
                    return;
                }
                var outcome = appendRunItem(modal.items, payloadField(result, "item"), id);
                counts[outcome.state]++;
                if (outcome.warning) warnings++;
                checked++;
                onItem(id, outcome.state);
            }
            modal.status.textContent = batch
                ? checked + (checked === 1 ? " envio conferido" : " envios conferidos") + " nesta rodada · "
                    + counts.processado + " processado(s)" + (warnings ? " (" + warnings + " com avisos)" : "")
                    + " · " + counts.ignorado + " ignorado(s) · " + counts.falhou + " com falha"
                : outcome.label;
        } catch (error) {
            var completed = batch ? " " + checked + " prova(s) com retorno confirmado." : " O resultado desta tentativa ficou indefinido.";
            modal.status.textContent = "A comunicação com a fila foi interrompida." + completed + " Atualize a fila para conferir o estado atual.";
        }
    }

    function initializeRunActions(rootNode) {
        var forms = Array.from(rootNode.querySelectorAll("[data-result-import-run]"));
        if (!forms.length) {
            return;
        }
        var host = forms[0].ownerDocument.defaultView;
        var dialog = rootNode.querySelector("[data-result-import-run-dialog]");
        if (!dialog || typeof dialog.showModal !== "function" || !host || typeof host.fetch !== "function") {
            return;
        }
        var modal = {
            title: dialog.querySelector("[data-result-import-run-title]"),
            status: dialog.querySelector("[data-result-import-run-status]"),
            items: dialog.querySelector("[data-result-import-run-items]"),
            spinner: dialog.querySelector("[data-result-import-run-spinner]"),
            close: dialog.querySelector("[data-result-import-run-close]"),
            refresh: dialog.querySelector("[data-result-import-run-refresh]")
        };
        var queueRefresh = rootNode.querySelector("[data-result-import-refresh]");
        var unavailable = new Set();
        var buttons = forms.map(function (form) { return form.querySelector('button[type="submit"]'); });
        var running = false;
        var trigger;

        function setRunning(value) {
            running = value;
            modal.close.disabled = value;
            modal.spinner.hidden = !value;
            modal.refresh.hidden = value;
            forms.forEach(function (form, index) {
                var field = form.elements.namedItem("submission_id");
                buttons[index].disabled = value || Boolean(field && unavailable.has(field.value));
            });
        }

        dialog.addEventListener("cancel", function (event) {
            if (running) {
                event.preventDefault();
            }
        });
        dialog.addEventListener("close", function () {
            var focusTarget = trigger && !trigger.disabled ? trigger : queueRefresh;
            if (focusTarget) {
                focusTarget.focus();
            }
        });
        modal.close.addEventListener("click", function () { dialog.close(); });

        forms.forEach(function (form, index) {
            var batch = form.hasAttribute("data-result-import-batch");
            buttons[index].setAttribute("aria-haspopup", "dialog");
            form.addEventListener("submit", async function (event) {
                event.preventDefault();
                if (running || dialog.open) {
                    return;
                }
                trigger = buttons[index];
                modal.items.replaceChildren();
                modal.title.textContent = batch ? form.dataset.batchLabel || "Processamento em lote" : "Processamento de resultado";
                modal.status.textContent = batch ? "Consultando as provas deste recorte…"
                    : "Conferindo autorização e processando: " + form.dataset.eventLabel;
                setRunning(true);
                try {
                    dialog.showModal();
                    modal.title.focus();
                    await runImport(form, host, modal, function (id, state) {
                        if (state === "processado") {
                            unavailable.add(id);
                        }
                    });
                } finally {
                    setRunning(false);
                    modal.items.querySelectorAll("a").forEach(function (link) { link.hidden = false; });
                }
            });
        });
        setRunning(false);
    }

    function initialize(rootElement) {
        var rootNode = rootElement || document;
        var queueElement = typeof rootNode.querySelector === "function"
            ? rootNode.querySelector("[data-result-import-queue]")
            : null;
        var selectedStatus = queueElement ? queueElement.dataset.selectedStatus : "";
        var hintElements = rootNode.querySelectorAll("[data-result-import-event-hint]");
        var rowElements = rootNode.querySelectorAll("[data-result-import-row]");
        var discardElements = rootNode.querySelectorAll("[data-result-import-discard]");

        Array.prototype.forEach.call(rowElements, function (element) {
            element.hidden = !shouldList(element.dataset.status, selectedStatus, queueElement && queueElement.dataset.history === "true");
        });

        Array.prototype.forEach.call(discardElements, function (element) {
            element.hidden = !canDiscard(element.dataset.canProcess === "true", element.dataset.status);
        });

        Array.prototype.forEach.call(hintElements, function (element) {
            var hint = eventHint({
                submittedTag: element.dataset.submittedTag,
                externalEventId: element.dataset.externalEventId,
                publicUrl: element.dataset.publicUrl,
                dataUrl: element.dataset.dataUrl
            });

            if (hint) {
                if (element.dataset.hintStyle === "title") {
                    element.textContent = hint.replace(/[-_]+/g, " ");
                    element.title = hint;
                } else {
                    element.textContent = "Evento externo: " + hint;
                }
            }
        });

        initializeRunActions(rootNode);
    }

    return {
        eventHint: eventHint,
        canDiscard: canDiscard,
        shouldList: shouldList,
        initialize: initialize
    };
});
