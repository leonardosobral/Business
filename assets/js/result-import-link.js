(function (host) {
    "use strict";

    var page = host.document;
    var dialog = page.querySelector("[data-result-import-link-dialog]");
    if (!dialog || typeof dialog.showModal !== "function" || typeof host.fetch !== "function") return;

    var form = dialog.querySelector("[data-result-import-link-form]");
    var search = dialog.querySelector("[data-result-import-link-search]");
    var choice = dialog.querySelector("[data-result-import-link-choice]");
    var choiceLabel = dialog.querySelector("[data-result-import-link-choice-label]");
    var create = dialog.querySelector("[data-result-import-link-create]");
    var awaitingData = dialog.querySelector("[data-result-import-awaiting-data]");
    var picker = dialog.querySelector("[data-result-import-link-picker]");
    var title = dialog.querySelector("[data-result-import-link-title]");
    var linkHelp = dialog.querySelector("[data-result-import-link-help]");
    var express = {
        fields: dialog.querySelector("[data-result-import-express-fields]"),
        name: dialog.querySelector("[data-result-import-express-name]"),
        start: dialog.querySelector("[data-result-import-express-start]"),
        end: dialog.querySelector("[data-result-import-express-end]"),
        uf: dialog.querySelector("[data-result-import-express-uf]"),
        citySearch: dialog.querySelector("[data-result-import-express-city-search]"),
        city: dialog.querySelector("[data-result-import-express-city]"),
        cityStatus: dialog.querySelector("[data-result-import-express-city-status]"),
        type: dialog.querySelector("[data-result-import-express-type]"),
        reference: dialog.querySelector("[data-result-import-express-reference]"),
        organizer: dialog.querySelector("[data-result-import-express-organizer]"),
        routes: dialog.querySelector("[data-result-import-express-routes]"),
        url: dialog.querySelector("[data-result-import-express-url]"),
        help: dialog.querySelector("[data-result-import-express-help]"),
        back: dialog.querySelector("[data-result-import-express-back]"),
        submit: dialog.querySelector("[data-result-import-express-submit]")
    };
    var expressReady = Boolean(create && picker && title && linkHelp && Object.values(express).every(Boolean));
    var save = dialog.querySelector("[data-result-import-link-save]");
    var close = dialog.querySelector("[data-result-import-link-close]");
    var source = dialog.querySelector("[data-result-import-link-source]");
    var status = dialog.querySelector("[data-result-import-link-status]");
    var inspection = {
        details: dialog.querySelector("[data-result-import-source-details]"),
        status: dialog.querySelector("[data-result-import-source-status]"),
        content: dialog.querySelector("[data-result-import-source-content]"),
        retry: dialog.querySelector("[data-result-import-source-retry]"),
        eventStatus: dialog.querySelector("[data-result-import-source-event-status]"),
        eventText: dialog.querySelector("[data-result-import-source-event-text]"),
        catalogueStatus: dialog.querySelector("[data-result-import-source-catalogue-status]"),
        catalogueText: dialog.querySelector("[data-result-import-source-catalogue-text]")
    };
    var inspectionReady = Object.values(inspection).every(Boolean);
    var feedback = page.querySelector("[data-result-import-link-feedback]");
    var batch = page.querySelector("[data-result-import-suggestions-page]");
    var batchProgress = page.querySelector("[data-result-import-suggestions-progress]");
    var endpoint = new URL(form.action, host.location.href);
    if (endpoint.origin !== host.location.origin) return;

    var trigger = null;
    var revision = 0;
    var timer = null;
    var searchRequest = null;
    var saving = false;
    var expressMode = false;
    var preparingExpress = false;
    var pickerReturnMessage = "";
    var expressEndFollowsStart = true;
    var cityRevision = 0;
    var cityTimer = null;
    var cityRequest = null;
    var inspectionLoaded = false;
    var inspectionRequest = null;
    var savedFlashKey = "business-result-import-link-feedback";
    var inFlight = new Map();
    var suggestionStates = {
        probable: { label: "Provável vínculo", color: "success", help: "Nome, cidade e data compatíveis. Confira a prova antes de salvar o vínculo." },
        review: { label: "Conferir candidatos", color: "warning", help: "Encontrei candidatos para conferir. Selecione a prova certa ou busque outra." },
        no_match: { label: "Sem correspondência forte", color: "secondary", help: "Nenhuma correspondência forte. Confira com outro nome ou abra o cadastro expresso." },
        insufficient: { label: "Dados insuficientes", color: "secondary", help: "A origem não forneceu dados suficientes para comparar. Use a busca por nome ou ID." },
        unavailable: { label: "Origem indisponível", color: "secondary", help: "Não foi possível consultar a origem agora. Você pode buscar a prova por nome ou ID." },
        unsupported: { label: "Origem sem análise automática", color: "secondary", help: "Esta origem precisa de conferência. Busque a prova por nome ou ID." }
    };

    function read(payload, name) {
        return payload && (payload[name] ?? payload[name.toUpperCase()]);
    }

    function eventId(text) {
        return /^[1-9][0-9]{0,9}$/.test(text) && Number(text) <= 2147483647 ? text : "";
    }

    function canOpenExpress(button) {
        return Boolean(expressReady && button && button.dataset.resultImportExpressAllowed === "true");
    }

    function canAwaitData(button) {
        return Boolean(button && button.dataset.resultImportAwaitingAllowed === "true");
    }

    function message(text, danger) {
        status.textContent = text;
        status.classList.toggle("text-danger", Boolean(danger));
        status.classList.toggle("text-muted", !danger);
    }

    function restoreFeedback() {
        if (!feedback) return;
        try {
            var flash = JSON.parse(host.sessionStorage.getItem(savedFlashKey) || "null");
            if (!flash || flash.url !== host.location.href || Date.now() - flash.at > 30000) return;
            host.sessionStorage.removeItem(savedFlashKey);
            pageFeedback(flash.message);
            if (Number.isFinite(flash.x) && Number.isFinite(flash.y)) {
                host.requestAnimationFrame(function () { host.scrollTo(flash.x, flash.y); });
            }
        } catch (error) {
            // Reload still retains the URL when storage is unavailable.
        }
    }

    function pageFeedback(text, danger) {
        if (!feedback) return;
        feedback.textContent = text;
        feedback.classList.toggle("alert-danger", Boolean(danger));
        feedback.classList.toggle("alert-success", !danger);
        feedback.hidden = false;
    }

    function reloadWithFeedback(text) {
        try {
            host.sessionStorage.setItem(savedFlashKey, JSON.stringify({
                url: host.location.href, at: Date.now(), message: text,
                x: host.scrollX, y: host.scrollY
            }));
        } catch (error) {
            // Storage is optional. Do not prevent reloading the same list.
        }
        host.location.reload();
    }

    async function post(action, params, signal) {
        var body = new URLSearchParams(params);
        body.set("result_import_queue_action", action);
        body.set("result_import_queue_csrf", form.elements.result_import_queue_csrf.value);
        var response = await host.fetch(endpoint.href, {
            method: "POST", credentials: "same-origin", redirect: "error",
            headers: { Accept: "application/json" }, body: body, signal: signal
        });
        var payload = await response.json();
        if (!response.ok || read(payload, "error")) {
            return Object.assign({}, payload, { error: String(read(payload, "error") || "A fila não aceitou a solicitação.") });
        }
        return payload;
    }

    function showSourceFile(file, note, output, formatRecord) {
        var state = read(file, "status") || "unavailable";
        var help = {
            unavailable: "Não foi possível ler o arquivo na origem.",
            invalid: "O arquivo não tem o formato esperado.",
            not_found: "O catálogo não contém um registro para esta prova.",
            ambiguous: "O ID da prova aparece mais de uma vez no catálogo."
        };
        var text = read(file, "text");
        text = typeof text === "string" ? text : "";
        var truncated = read(file, "truncated") === true;
        if (formatRecord && text && !truncated && state === "ok") {
            try { text = JSON.stringify(JSON.parse(text), null, 2); } catch (error) { /* Keep the original text. */ }
        }
        var explanation = String(read(file, "message") || help[state] || "");
        if (truncated) explanation += (explanation ? " " : "") + "Visualização truncada: o arquivo excede o limite de exibição.";
        note.textContent = explanation;
        note.hidden = !explanation;
        output.textContent = text;
        output.hidden = !text;
        return state;
    }

    function resetSourceInspection() {
        if (!inspectionReady) return;
        var previous = inspectionRequest;
        inspectionRequest = null;
        if (previous && previous.controller) previous.controller.abort();
        inspectionLoaded = false;
        inspection.details.open = false;
        inspection.status.textContent = "";
        inspection.content.hidden = inspection.retry.hidden = true;
        [inspection.eventStatus, inspection.eventText, inspection.catalogueStatus, inspection.catalogueText].forEach(function (item) {
            item.hidden = true;
            item.textContent = "";
        });
    }

    async function inspectSource(force) {
        if (!inspectionReady || !dialog.open || !inspection.details.open || !trigger || inspectionRequest || (inspectionLoaded && !force)) return;
        var request = { button: trigger, controller: typeof host.AbortController === "function" ? new host.AbortController() : null };
        inspectionRequest = request;
        inspectionLoaded = true;
        inspection.status.textContent = "Consultando os arquivos da origem…";
        inspection.content.hidden = inspection.retry.hidden = true;
        function stillOpen() {
            return dialog.open && trigger === request.button && inspectionRequest === request;
        }
        try {
            var result = await post("inspecionar_fonte_resultado", { submission_id: request.button.dataset.resultImportLinkOpen },
                request.controller ? request.controller.signal : undefined);
            if (!stillOpen()) return;
            if (result.error || read(result, "status") !== "ok") {
                inspection.status.textContent = result.error || "Não foi possível consultar os dados da origem.";
                inspection.retry.hidden = false;
                return;
            }
            var eventState = showSourceFile(read(result, "event"), inspection.eventStatus, inspection.eventText, false);
            var catalogueState = showSourceFile(read(result, "catalogue"), inspection.catalogueStatus, inspection.catalogueText, true);
            inspection.content.hidden = false;
            inspection.retry.hidden = eventState !== "unavailable" && catalogueState !== "unavailable";
            inspection.status.textContent = eventState === "ok" && catalogueState === "ok" ? "Dados atuais da origem." : "Consulta concluída com avisos.";
        } catch (error) {
            if (!stillOpen()) return;
            inspection.status.textContent = "Não foi possível consultar os dados da origem.";
            inspection.retry.hidden = false;
        } finally {
            if (inspectionRequest === request) inspectionRequest = null;
        }
    }

    function updateButtons() {
        choice.hidden = !choice.options.length;
        if (choiceLabel) choiceLabel.hidden = choice.hidden;
        choice.disabled = saving || !choice.options.length;
        save.disabled = saving || expressMode || !eventId(choice.value);
        if (create) {
            create.hidden = expressMode || !canOpenExpress(trigger);
            create.disabled = create.hidden || saving || preparingExpress;
        }
        if (awaitingData) {
            awaitingData.hidden = expressMode || !canAwaitData(trigger);
            awaitingData.disabled = awaitingData.hidden || saving || preparingExpress;
        }
        if (expressReady) {
            var name = express.name.value.trim();
            var start = express.start.value;
            var end = express.end.value;
            express.end.min = start;
            express.submit.disabled = saving || !expressMode || name.length < 3 || name.length > 180 || !start || Boolean(end && end < start)
                || !express.uf.value || !eventId(express.city.value) || !express.type.value;
        }
    }

    async function changeAwaitingData(id, awaiting) {
        var result = await post(awaiting ? "aguardar_dados" : "retomar_dados", { submission_id: id });
        if (result.error) return result;
        if (read(result, "status") !== (awaiting ? "awaiting_data" : "resumed_data")) {
            throw new Error("Resposta de atualização da fila inválida");
        }
        return { message: String(read(result, "message") || (awaiting
            ? "Prova movida para Aguardando dados. Os envios continuam preservados."
            : "Prova devolvida para pendências.")) };
    }

    async function holdModalSource() {
        if (!dialog.open || expressMode || !canAwaitData(trigger) || saving || preparingExpress) return;
        var id = trigger.dataset.resultImportLinkOpen;
        clearSearch();
        saving = true;
        search.disabled = close.disabled = true;
        updateButtons();
        message("Movendo a prova para Aguardando dados…");
        try {
            var result = await changeAwaitingData(id, true);
            if (result.error) {
                message(result.error, true);
                return;
            }
            message(result.message);
            reloadWithFeedback(result.message);
        } catch (error) {
            message("Não foi possível confirmar a mudança. Atualize a fila antes de tentar novamente.", true);
        } finally {
            saving = false;
            search.disabled = close.disabled = false;
            updateButtons();
        }
    }

    function stopCitySearch() {
        cityRevision++;
        host.clearTimeout(cityTimer);
        if (cityRequest) cityRequest.abort();
        cityRequest = null;
    }

    function switchExpressMode(active) {
        if (!expressReady) return;
        stopCitySearch();
        expressMode = active;
        title.textContent = active ? "Cadastro expresso" : "Vincular prova";
        picker.hidden = linkHelp.hidden = save.hidden = active;
        express.fields.hidden = express.help.hidden = express.back.hidden = express.submit.hidden = !active;
        express.fields.disabled = !active;
        updateButtons();
    }

    function cityMessage(text, danger) {
        express.cityStatus.textContent = text;
        express.cityStatus.classList.toggle("text-danger", Boolean(danger));
    }

    function replaceCities(cities, preferred, selectUnique) {
        express.city.replaceChildren();
        var placeholder = page.createElement("option");
        placeholder.value = "";
        placeholder.textContent = "Selecione o município";
        express.city.appendChild(placeholder);
        var used = new Set();
        cities.slice(0, 20).forEach(function (item) {
            var id = eventId(String(read(item, "cityId") || ""));
            if (!id || used.has(id)) return;
            used.add(id);
            var option = page.createElement("option");
            option.value = id;
            option.textContent = String(read(item, "label") || id);
            express.city.appendChild(option);
        });
        express.city.value = used.has(preferred) ? preferred : (selectUnique && used.size === 1 ? used.values().next().value : "");
        updateButtons();
        return used.size;
    }

    async function findCities(uf, term, expectedRevision) {
        var controller = typeof host.AbortController === "function" ? new host.AbortController() : null;
        cityRequest = controller;
        function stillOpen() {
            return dialog.open && expressMode && cityRevision === expectedRevision && !saving;
        }
        try {
            var result = await post("buscar_municipio_expresso", { uf: uf, search: term }, controller ? controller.signal : undefined);
            if (!stillOpen()) return;
            if (result.error) {
                cityMessage(result.error, true);
                return;
            }
            var cities = read(result, "cities");
            if (!Array.isArray(cities)) throw new Error("Resposta de busca de município inválida");
            var available = replaceCities(cities, "", true);
            cityMessage(available === 1 ? "Município selecionado. Você pode buscar outro."
                : (available > 1 ? "Selecione o município para confirmar." : "Nenhum município encontrado nessa UF."));
        } catch (error) {
            if (stillOpen()) cityMessage("Não foi possível buscar municípios. Tente novamente.", true);
        } finally {
            if (cityRequest === controller) cityRequest = null;
        }
    }

    function scheduleCitySearch(delay) {
        stopCitySearch();
        replaceCities([]);
        var uf = express.uf.value;
        var term = express.citySearch.value.trim();
        if (!uf || term.length < 2) {
            cityMessage(uf ? "Digite ao menos duas letras do município." : "Selecione a UF para buscar.");
            return;
        }
        cityMessage("Buscando municípios…");
        var expectedRevision = cityRevision;
        if (delay) cityTimer = host.setTimeout(function () { findCities(uf, term, expectedRevision); }, delay);
        else findCities(uf, term, expectedRevision);
    }

    function setSourceReferences(draft) {
        var organizer = String(read(draft, "organizer") || "").trim();
        var routes = read(draft, "routes");
        routes = Array.isArray(routes) ? routes.filter(function (route) { return typeof route === "string" && route.trim(); }).slice(0, 12) : [];
        var publicUrl = "";
        try {
            var parsed = new URL(String(read(draft, "publicUrl") || ""));
            if (parsed.protocol === "https:" && !parsed.username && !parsed.password) publicUrl = parsed.href;
        } catch (error) { /* A non-HTTPS or malformed URL is not shown. */ }
        express.reference.hidden = !organizer && !routes.length && !publicUrl;
        express.reference.open = false;
        express.organizer.textContent = organizer ? "Organizador informado: " + organizer : "";
        express.routes.textContent = routes.length ? "Percursos informados: " + routes.join(" · ") : "";
        express.url.hidden = !publicUrl;
        if (publicUrl) express.url.href = publicUrl;
        else express.url.removeAttribute("href");
    }

    function fillExpressDraft(draft) {
        express.name.value = String(read(draft, "name") || "");
        express.start.value = String(read(draft, "startDate") || "");
        var end = String(read(draft, "endDate") || "");
        expressEndFollowsStart = !end || end === express.start.value;
        express.end.value = end || express.start.value;
        express.uf.value = String(read(draft, "uf") || "").toUpperCase();
        var city = String(read(draft, "city") || "").slice(0, 100);
        var cityId = eventId(String(read(draft, "cityId") || ""));
        express.citySearch.value = city;
        express.type.value = "rua";
        var hasCanonicalCity = Boolean(cityId && city && express.uf.value);
        replaceCities(hasCanonicalCity ? [{ cityId: cityId, label: city }] : [], cityId);
        cityMessage(hasCanonicalCity ? "Município conferido no catálogo." : "Confira ou selecione o município.");
        setSourceReferences(draft);
        switchExpressMode(true);
        message(express.name.value.length > 180 ? "Encurte o nome da prova para até 180 caracteres."
            : (read(draft, "metadataAvailable") === false ? "A origem não forneceu os dados da prova. Preencha e confira os campos antes de criar."
                : "Confira os dados da prova antes de criar."));
        if (!hasCanonicalCity && city && express.uf.value) scheduleCitySearch(0);
        if (!express.name.value) express.name.focus();
        else if (!express.uf.value) express.uf.focus();
        else if (!hasCanonicalCity) express.citySearch.focus();
        else express.name.focus();
    }

    async function prepareExpressEvent() {
        if (!canOpenExpress(trigger) || expressMode || saving || preparingExpress) return;
        pickerReturnMessage = status.textContent || "";
        clearSearch();
        var button = trigger;
        var requestRevision = revision;
        function stillOpen() {
            return dialog.open && trigger === button && revision === requestRevision && !saving;
        }
        preparingExpress = true;
        updateButtons();
        message("Buscando os dados da prova na origem…");
        try {
            var result = await post("preparar_evento_expresso", { submission_id: button.dataset.resultImportLinkOpen });
            if (!stillOpen()) return;
            var draft = read(result, "draft");
            if (result.error || read(result, "status") !== "ready" || !draft || typeof draft !== "object") {
                message(result.error || "Não foi possível preparar o cadastro. Confira a prova no importador detalhado.", true);
                return;
            }
            fillExpressDraft(draft);
        } catch (error) {
            if (stillOpen()) message("Não foi possível preparar o cadastro da prova. Tente novamente.", true);
        } finally {
            if (stillOpen()) {
                preparingExpress = false;
                updateButtons();
            }
        }
    }

    async function createExpressEvent() {
        if (!expressReady || !expressMode || !trigger || saving || express.submit.disabled) return;
        var eventName = express.name.value.trim();
        var data = {
            submission_id: trigger.dataset.resultImportLinkOpen,
            name: eventName,
            start_date: express.start.value,
            end_date: express.end.value || express.start.value,
            uf: express.uf.value,
            city_id: express.city.value,
            event_type: express.type.value
        };
        stopCitySearch();
        saving = true;
        express.fields.disabled = express.back.disabled = close.disabled = true;
        updateButtons();
        message("Criando a prova e salvando o vínculo…");
        try {
            var result = await post("criar_evento_expresso", data);
            if (read(result, "status") === "duplicate" && candidates(result).length) {
                var existing = candidates(result);
                markSuggestion(trigger, { status: "review", events: existing });
                switchExpressMode(false);
                replaceOptions(existing);
                message(result.error || "Há provas parecidas no catálogo. Confira as opções antes de criar um novo cadastro.", true);
                return;
            }
            if (result.error) {
                message(result.error, true);
                return;
            }
            if (read(result, "status") !== "created" || !eventId(String(read(result, "eventId") || ""))) {
                throw new Error("Resposta de cadastro inválida");
            }
            var confirmation = String(read(result, "message") || "Prova criada e vinculada. Nenhum resultado foi importado.");
            message(confirmation);
            reloadWithFeedback(confirmation);
        } catch (error) {
            message("Não foi possível confirmar o cadastro. Atualize a fila antes de tentar novamente.", true);
        } finally {
            saving = false;
            express.fields.disabled = !expressMode;
            express.back.disabled = close.disabled = false;
            updateButtons();
            if (!expressMode && choice.options.length) choice.focus();
        }
    }

    function replaceOptions(events, preferredEvent) {
        choice.replaceChildren();
        var used = new Set();
        events.slice(0, 20).forEach(function (event) {
            var id = eventId(String(read(event, "eventId") || ""));
            if (!id || used.has(id)) return;
            used.add(id);
            var option = page.createElement("option");
            option.value = id;
            option.textContent = String(read(event, "label") || ("ID " + id));
            choice.appendChild(option);
        });
        choice.selectedIndex = preferredEvent === true && choice.options.length === 1 ? 0 : -1;
        if (typeof preferredEvent === "string" && used.has(preferredEvent)) choice.value = preferredEvent;
        updateButtons();
    }

    function rowHint(button) {
        var row = button.closest("[data-result-import-row]");
        return row ? row.querySelector("[data-result-import-event-hint]") : null;
    }

    function cachedSuggestion(button) {
        try { return JSON.parse(button.dataset.linkSuggestion || "null"); } catch (error) { return null; }
    }

    function stateFor(data) {
        var state = read(data, "status");
        return Object.prototype.hasOwnProperty.call(suggestionStates, state) ? state : "";
    }

    function candidates(data) {
        var events = read(data, "events");
        return Array.isArray(events) ? events : [];
    }

    function markSuggestion(button, data) {
        var state = stateFor(data);
        if (!state) return;
        button.dataset.linkSuggestion = JSON.stringify(data);
        var row = button.closest("[data-result-import-row]");
        var badge = row && row.querySelector("[data-result-import-link-suggestion-badge]");
        var candidate = row && row.querySelector("[data-result-import-link-suggestion-candidate]");
        var buttonLabel = button.querySelector("[data-result-import-link-label]");
        if (badge) {
            badge.className = "badge badge-" + suggestionStates[state].color;
            badge.textContent = suggestionStates[state].label;
        }
        var top = state === "probable" ? candidates(data)[0] : null;
        if (candidate) candidate.textContent = top ? String(read(top, "label") || "") : "";
        if (buttonLabel && !(Number(button.dataset.previousEventId) > 0)) {
            buttonLabel.textContent = top ? "Confirmar vínculo" : "Vincular";
        }
    }

    function analyzeSuggestion(button) {
        var id = button.dataset.resultImportLinkOpen;
        if (!inFlight.has(id)) {
            var request = (async function () {
                try {
                    var data = await post("sugerir_vinculo", { submission_id: id });
                    if (data.error || !stateFor(data)) return { status: "unavailable" };
                    markSuggestion(button, data);
                    return data;
                } catch (error) {
                    return { status: "unavailable" };
                } finally {
                    inFlight.delete(id);
                }
            })();
            inFlight.set(id, request);
        }
        return inFlight.get(id);
    }

    function slugTerms(button) {
        var hint = rowHint(button);
        if (!hint) return [];
        var slug = hint.dataset.submittedTag || "";
        if (!slug && hint.dataset.publicUrl) {
            try {
                var url = new URL(hint.dataset.publicUrl);
                if (!/\/data\/[^/]+\/(?:event|results)\.json\/?$/i.test(url.pathname) || url.hash) {
                    var segments = (url.hash ? url.hash.slice(1) : url.pathname).split("/").filter(Boolean);
                    slug = decodeURIComponent(segments.pop() || "");
                }
            } catch (error) { return []; }
        }
        var words = slug.replace(/[-_]+/g, " ").trim().split(/\s+/);
        while (words.length && /^\d+(?:[aºªo]|\.)?$/i.test(words[0])) words.shift();
        if (words.length && /^20\d{2}$/.test(words[words.length - 1])) words.pop();
        if (words.length < 2 || !words.some(function (word) { return /\p{L}{3}/u.test(word); })) return [];
        return Array.from(new Set([words.join(" "), words.slice(-3).join(" ")])).filter(function (term) { return term.length <= 100; });
    }

    async function showInitial() {
        if (!trigger) return;
        var button = trigger;
        var requestRevision = revision;
        var current = eventId(button.dataset.currentEventId);
        if (current) {
            var prefix = Number(button.dataset.previousEventId) > 0 ? "Vínculo atual" : "Sugestão atual";
            replaceOptions([{ eventId: current, label: prefix + ": " + button.dataset.currentEventName + " · ID " + current }]);
            message("Selecione a prova exibida ou busque outra.");
            return;
        }
        function stillOpen() {
            return dialog.open && trigger === button && revision === requestRevision && !saving;
        }
        var data = cachedSuggestion(button);
        if (!stateFor(data)) {
            replaceOptions([]);
            message("Comparando a prova da origem com o catálogo…");
            data = await analyzeSuggestion(button);
            if (!stillOpen()) return;
        }
        var state = stateFor(data) || "unavailable";
        var externalLabel = read(data, "externalLabel");
        if (externalLabel) source.textContent = "Submissão #" + button.dataset.submissionNumber + " · " + externalLabel;
        var events = candidates(data);
        var best = state === "probable" && events[0] ? eventId(String(read(events[0], "eventId") || "")) : "";
        replaceOptions(events, best);
        message(suggestionStates[state].help);

        if (!choice.options.length && ["unavailable", "unsupported", "insufficient"].includes(state)) {
            var terms = slugTerms(button);
            if (!terms.length) return;
            message("Buscando alternativas pelo nome que veio na URL…");
            for (var term of terms) {
                try {
                    var results = await post("buscar_vinculo", { search: term });
                    if (!stillOpen()) return;
                    replaceOptions(candidates(results));
                    if (choice.options.length) {
                        message("Opções encontradas pelo nome da URL. Confira a data e a cidade antes de vincular.");
                        return;
                    }
                } catch (error) { break; }
            }
            if (stillOpen()) message(suggestionStates[state].help);
        }
    }

    function clearSearch() {
        revision++;
        host.clearTimeout(timer);
        if (searchRequest) searchRequest.abort();
        searchRequest = null;
        preparingExpress = false;
        updateButtons();
    }

    async function fetchEvents(term, requestRevision) {
        var controller = typeof host.AbortController === "function" ? new host.AbortController() : null;
        searchRequest = controller;
        try {
            var data = await post("buscar_vinculo", { search: term }, controller ? controller.signal : undefined);
            if (!dialog.open || revision !== requestRevision || saving) return;
            if (data.error) {
                message(data.error, true);
                return;
            }
            var events = read(data, "events");
            if (!Array.isArray(events)) throw new Error("Resposta de busca inválida");
            replaceOptions(events, Boolean(eventId(term)));
            message(choice.options.length ? "Confira o nome, a data e a cidade da prova." : "Nenhum evento ativo encontrado.");
        } catch (error) {
            if (dialog.open && revision === requestRevision && !saving) message("Não foi possível buscar as provas agora. Tente novamente.", true);
        } finally {
            if (searchRequest === controller) searchRequest = null;
        }
    }

    function scheduleSearch(delay) {
        clearSearch();
        var term = search.value.trim();
        if (!term) {
            showInitial();
            return;
        }
        replaceOptions([]);
        if (!eventId(term) && (term.length < 3 || /^[0-9]+$/.test(term))) {
            message("Digite ao menos três letras ou o ID exato.");
            return;
        }
        message("Buscando no catálogo…");
        var requestRevision = revision;
        if (delay) timer = host.setTimeout(function () { fetchEvents(term, requestRevision); }, delay);
        else fetchEvents(term, requestRevision);
    }

    var linkButtons = Array.from(page.querySelectorAll("[data-result-import-link-open]"));
    if (inspectionReady) {
        inspection.details.addEventListener("toggle", function () { return inspectSource(false); });
        inspection.retry.addEventListener("click", function () { return inspectSource(true); });
    }
    if (awaitingData) awaitingData.addEventListener("click", holdModalSource);
    var resumeButtons = Array.from(page.querySelectorAll("[data-result-import-resume-data]"));
    resumeButtons.forEach(function (button) {
        button.hidden = false;
        button.addEventListener("click", async function () {
            if (button.disabled || saving || dialog.open) return;
            if (!host.confirm("Voltar esta prova para as pendências de importação?")) return;
            button.disabled = saving = true;
            try {
                var result = await changeAwaitingData(button.dataset.resultImportResumeData, false);
                if (result.error) {
                    pageFeedback(result.error, true);
                    return;
                }
                reloadWithFeedback(result.message);
            } catch (error) {
                pageFeedback("Não foi possível confirmar o retorno para pendências. Atualize a fila antes de tentar novamente.", true);
            } finally {
                button.disabled = saving = false;
            }
        });
    });
    linkButtons.forEach(function (button) {
        button.hidden = false;
        button.addEventListener("click", function () {
            if (dialog.open || saving) return;
            trigger = button;
            resetSourceInspection();
            pickerReturnMessage = "";
            switchExpressMode(false);
            var hint = rowHint(button);
            var sourceLabel = hint ? hint.textContent.trim() : button.dataset.currentEventName;
            source.textContent = "Submissão #" + button.dataset.submissionNumber + (sourceLabel ? " · " + sourceLabel : "");
            search.value = "";
            clearSearch();
            dialog.showModal();
            search.focus();
            showInitial();
        });
    });
    var pageCandidates = linkButtons.filter(function (button) { return Boolean(button.dataset.linkSuggestion); });
    if (host.ResultImportReview) {
        host.ResultImportReview.initialize(page, pageCandidates, {
            post, read, candidates, eventId, markSuggestion, reloadWithFeedback, suggestionStates
        });
    }
    if (host.ResultImportExpressBatch) {
        host.ResultImportExpressBatch.initialize(page, { post, read, eventId, candidates, reloadWithFeedback });
    }
    if (batch && batchProgress && pageCandidates.length) {
        batch.hidden = false;
        batch.addEventListener("click", async function () {
            if (batch.disabled) return;
            batch.disabled = true;
            var checked = 0;
            var likely = 0;
            var unavailable = 0;
            batchProgress.textContent = "Analisando 0 de " + pageCandidates.length + "…";
            try {
                for (var button of pageCandidates) {
                    var data = await analyzeSuggestion(button);
                    var state = stateFor(data);
                    if (state === "probable") likely++;
                    if (state === "unavailable") unavailable++;
                    checked++;
                    batchProgress.textContent = "Analisando " + checked + " de " + pageCandidates.length + "…";
                }
                batchProgress.textContent = checked + " verificadas · " + likely + " com provável vínculo" + (unavailable ? " · " + unavailable + " indisponíveis" : "");
            } finally {
                batch.disabled = false;
            }
        });
    }
    search.addEventListener("input", function () { scheduleSearch(250); });
    search.addEventListener("keydown", function (event) {
        if (event.key === "Enter") {
            event.preventDefault();
            scheduleSearch(0);
        }
    });
    choice.addEventListener("change", updateButtons);
    if (expressReady) {
        create.addEventListener("click", prepareExpressEvent);
        express.back.addEventListener("click", function () {
            if (saving) return;
            switchExpressMode(false);
            clearSearch();
            search.focus();
            if (choice.options.length) message(pickerReturnMessage || "Confira o nome, a data e a cidade da prova.");
            else scheduleSearch(0);
        });
        express.citySearch.addEventListener("input", function () { scheduleCitySearch(250); });
        express.citySearch.addEventListener("keydown", function (event) {
            if (event.key === "Enter") {
                event.preventDefault();
                scheduleCitySearch(0);
            }
        });
        express.uf.addEventListener("change", function () { scheduleCitySearch(0); });
        express.name.addEventListener("input", updateButtons);
        express.start.addEventListener("input", function () {
            if (expressEndFollowsStart || !express.end.value) {
                expressEndFollowsStart = true;
                express.end.value = express.start.value;
            }
            updateButtons();
        });
        express.end.addEventListener("input", function () {
            expressEndFollowsStart = !express.end.value;
            updateButtons();
        });
        express.end.addEventListener("change", function () {
            if (!express.end.value) {
                expressEndFollowsStart = true;
                express.end.value = express.start.value;
                updateButtons();
            }
        });
        [express.city, express.type].forEach(function (field) { field.addEventListener("change", updateButtons); });
    }
    close.addEventListener("click", function () { if (!saving) dialog.close(); });
    dialog.addEventListener("cancel", function (event) { if (saving) event.preventDefault(); });
    dialog.addEventListener("close", function () {
        switchExpressMode(false);
        clearSearch();
        resetSourceInspection();
        if (trigger) trigger.focus();
    });
    form.addEventListener("submit", async function (event) {
        event.preventDefault();
        if (expressMode) {
            await createExpressEvent();
            return;
        }
        var id = eventId(choice.value);
        if (!trigger || saving || !id) return;
        clearSearch();
        saving = true;
        search.disabled = close.disabled = true;
        updateButtons();
        message("Salvando o vínculo…");
        try {
            var result = await post("salvar_vinculo", {
                submission_id: trigger.dataset.resultImportLinkOpen,
                event_id: id,
                previous_event_id: trigger.dataset.previousEventId || "0"
            });
            if (result.error) {
                message(result.error, true);
                return;
            }
            if (!["saved", "unchanged"].includes(read(result, "status"))) throw new Error("Resposta de vínculo inválida");
            var confirmation = String(read(result, "message") || "Vínculo salvo. Nenhum resultado foi importado.");
            message(confirmation);
            reloadWithFeedback(confirmation);
        } catch (error) {
            message("Não foi possível confirmar o salvamento. Atualize a fila antes de tentar novamente.", true);
        } finally {
            saving = false;
            search.disabled = close.disabled = false;
            updateButtons();
        }
    });
    restoreFeedback();
})(window);
