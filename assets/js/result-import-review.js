(function (host) {
    "use strict";

    // Keep editions, years and distances: the looser catalogue matcher only proposes options.
    function normalized(text) {
        return String(text || "").normalize("NFD").replace(/\p{M}/gu, "").toLowerCase()
            .replace(/[^a-z0-9]+/g, " ").trim();
    }

    function distances(values) {
        const meters = Array.isArray(values) ? values.map(Number).filter(n => Number.isFinite(n) && n > 0) : [];
        return [...new Set(meters)].sort((a, b) => a - b);
    }

    function formatDistances(values) {
        return distances(values).map(n => n < 1000 ? n + " m" : (n / 1000).toLocaleString("pt-BR") + " km").join(" · ");
    }

    const levels = {
        match: { icon: "✓", label: "Coincide" },
        partial: { icon: "≈", label: "Parcial" },
        different: { icon: "×", label: "Diverge" },
        missing: { icon: "–", label: "Sem dados para comparar" }
    };

    function compareDates(source, event) {
        if (event.sameDate) return "match";
        const start = Date.parse(source.startDate), end = Date.parse(source.endDate);
        const otherStart = Date.parse(event.startDate), otherEnd = Date.parse(event.endDate);
        if (!(start <= end && otherStart <= otherEnd)) return "missing";
        // The catalogue also considers overlapping periods and adjacent calendar days.
        return Math.max(start - otherEnd, otherStart - end) <= 86400000 ? "partial" : "different";
    }

    function compareDistances(source, event) {
        const a = distances(source.distances), b = distances(event.distances);
        if (!a.length || !b.length) return "missing";
        if (!source.incomplete && !event.incomplete && a.join() === b.join()) return "match";
        return a.some(d => b.includes(d)) ? "partial" : "different";
    }

    function compareUrls(event) {
        if (event.urlMatch) return "match";
        const pair = [event.technicalComparison, event.publicComparison];
        if (pair.includes("match")) return "partial";
        return pair.includes("different") ? "different" : "missing";
    }

    function hasConflicts(event) {
        return Array.isArray(event?.conflicts) && event.conflicts.length > 0;
    }

    function evidence(source, event, status, count) {
        const a = normalized(source.name), b = normalized(event.name);
        const sameName = a && a === b;
        const checks = {
            UF: source.explicitState && event.stateComparison || "missing",
            Cidade: event.cityComparison || "missing",
            Nome: !a || !b ? "missing" : event.editionConflict ? "different" : sameName ? "match" :
                event.nameCandidate ? "partial" : "different",
            Data: compareDates(source, event),
            Distância: compareDistances(source, event),
            URL: compareUrls(event)
        };
        const alerts = [];
        const testSource = /(?:^|[./_-])test(?:e)?(?:[./_-]|$)/i.test(source.url || "");
        if (testSource) alerts.push("Origem de teste");
        if (count > 1) alerts.push(count + " candidatos");
        if (event.editionConflict) alerts.push("Edição diferente");
        if (event.hasResults) alerts.push("Já tem resultados");
        if (event.hasUrls && checks.URL === "missing") alerts.push("URL não comparável");
        if (source.authorization !== "yes") alerts.push(source.authorization === "no" ? "Provedor não autorizou" : "Autorização não confirmada");
        // The server compares the full timer path, not a globally unique bare ID.
        const code = event.technicalComparison === "match" &&
            source.url?.match(/\/data\/([A-Za-z0-9_-]{1,128})\/event\.json$/)?.[1];
        const sameSource = !!code && event.urlMatch && event.publicComparison === "match" &&
            count === 1 && source.authorization === "yes" && !testSource && !event.editionConflict;
        const sameDetails = status === "probable" && !alerts.length && !event.hasUrls && !event.urlMatch &&
            !!sameName && !!source.explicitState && !!event.sameCity && !!event.sameDate && checks.Distância === "match";
        return { strong: !event.reviewOnly && !hasConflicts(event) && (sameSource || sameDetails), checks, alerts, code };
    }

    function canMarkStrong(row) {
        return row.category === "strong" && !row.reviewOnly && !row.contested && !row.done && !row.error;
    }

    function markStrong(rows, visible, initial = false) {
        for (const row of rows) {
            if (initial && row.touched) continue;
            if (canMarkStrong(row) && visible(row)) row.checked = true;
        }
    }

    function initialize(page, buttons, helpers) {
        const open = page.querySelector("[data-review-open]");
        const probable = page.querySelector("[data-probable-open]");
        const dialog = page.querySelector("#result-import-review");
        const eligible = buttons.filter(b => b.hasAttribute("data-review-eligible"));
        const pairs = Array.from(page.querySelectorAll?.("[data-review-pair]") || []);
        if (!dialog || (!pairs.length && !probable && (!open || !eligible.length))) return;
        const { post, read, candidates, eventId, markSuggestion, reloadWithFeedback, suggestionStates } = helpers;
        const find = key => dialog.querySelector("[data-review-" + key + "]");
        const list = find("list"), filter = dialog.querySelector("#review-filter");
        const close = find("close"), save = find("save"), clear = find("clear"), strong = find("strong");
        const progress = find("progress"), summary = find("summary"), empty = find("empty");
        const title = dialog.querySelector("#review-title");
        const pageRows = [...pairs, ...eligible].map(button => ({
            button, id: button.dataset.reviewPair || button.dataset.resultImportLinkOpen, number: button.dataset.submissionNumber,
            title: button.closest("[data-result-import-row]").querySelector(".result-import-event-title")?.textContent.trim(),
            checked: false, touched: false, ready: false, choices: [], index: 0
        }));
        let rows = [], probableMode = false, listError = "";
        let saving = false, scanning = false, controller, saved = 0, checked = 0;

        function element(tag, text, className) {
            const node = page.createElement(tag);
            if (text) node.textContent = text;
            if (className) node.className = className;
            return node;
        }

        function fields(record) {
            const obj = {};
            for (const key of ["name", "startDate", "endDate", "place", "url", "publicUrl", "distances", "authorization",
                "explicitState", "eventId", "label", "sameCity", "sameDate", "hasUrls", "hasResults", "urlMatch", "editionConflict", "stamp", "incomplete",
                "stateComparison", "cityComparison", "nameCandidate", "technicalComparison", "publicComparison", "conflicts", "reviewOnly"]) {
                obj[key] = read(record, key);
            }
            return obj;
        }

        // Only the server can identify a confirmed pair. A shared destination alone isn't enough.
        function pairFrom(record) {
            const number = Number(read(record, "pairedNumber"));
            if (!Number.isSafeInteger(number) || number <= 0) return null;
            return { number, url: read(record, "timerUrl"), publicUrl: read(record, "timerPublicUrl") };
        }

        function submissionParams(row) {
            const params = { submission_id: row.id };
            if (row.pair) params.paired_number = row.pair.number;
            return params;
        }

        function drawConflicts(target, conflicts) {
            const reasons = { saved: "Vínculo salvo", pendente: "Pendente", processando: "Processando" };
            for (const source of conflicts) {
                const number = read(source, "number"), code = read(source, "code");
                const reason = reasons[read(source, "reason")];
                const detail = element("details");
                detail.open = true;
                detail.append(element("summary", ["Outra fonte" + (number ? " #" + number : ""),
                    code && "Código " + code, reason].filter(Boolean).join(" · "), "text-warning"));
                const url = read(source, "url"), publicUrl = read(source, "publicUrl");
                if (url) detail.append(element("div", url));
                if (publicUrl) {
                    const line = element("div", publicUrl);
                    if (/^https:\/\//i.test(publicUrl)) {
                        const link = element("a", publicUrl);
                        link.href = publicUrl;
                        link.target = "_blank";
                        link.rel = "noopener noreferrer";
                        line.replaceChildren(link);
                    }
                    detail.append(line);
                }
                target.append(detail);
            }
        }

        function details(box, item, id) {
            const day = value => String(value || "").split("-").reverse().join("/");
            const finish = item.endDate && item.endDate !== item.startDate ? " a " + day(item.endDate) : "";
            box.append(element("div", (day(item.startDate) || "Sem data") + finish + " · " + (item.place || "Sem local")));
            box.append(element("small", id + " · " + (formatDistances(item.distances) || "Sem distâncias")));
            if (item.url || item.publicUrl) {
                const urls = element("details");
                urls.append(element("summary", "Ver URLs"));
                if (item.url) urls.append(element("div", item.url));
                if (item.publicUrl) urls.append(element("div", item.publicUrl));
                box.append(urls);
            }
        }

        function drawChecks(info, proof, event) {
            const grid = element("div", "", "ri-checks");
            const description = level => (levels[level] || levels.missing).label;
            const urlDetail = "Dados: " + description(event.technicalComparison) + " · Pública: " + description(event.publicComparison);
            for (const [label, level] of Object.entries(proof.checks)) {
                const state = levels[level] ? level : "missing";
                const chip = element("span", "", "ri-check ri-" + state);
                const icon = element("span", levels[state].icon);
                icon.setAttribute("aria-hidden", "true");
                const detail = description(state) + (label === "URL" ? " · " + urlDetail : "");
                chip.title = label + ": " + detail;
                chip.append(icon, label, element("span", ": " + detail, "visually-hidden"));
                grid.append(chip);
            }
            info.append(grid);
            const notes = element("div", "", "ri-alerts");
            for (const alert of proof.alerts) notes.append(element("span", alert));
            if (proof.code) {
                notes.append(element("span", "Código RaceTag: " + proof.code, proof.strong ? "ri-strong" : ""));
            } else if (proof.strong) {
                notes.append(element("span", "Dados coincidem", "ri-strong"));
            }
            if (notes.childElementCount) info.append(notes);
        }

        function draw(row) {
            const node = row.node, event = row.choices[row.index];
            const check = element("input"), origin = element("div"), target = element("div"), info = element("div");
            check.type = "checkbox";
            check.id = "ri-pick-" + row.number;
            const label = element("label", row.source.name || row.title || "Envio #" + row.number);
            label.htmlFor = check.id;
            origin.append(label);
            details(origin, row.source, "#" + row.number);
            if (row.pair) {
                origin.append(element("div", "Um vínculo para os envios #" + row.number + " e #" + row.pair.number, "fw-bold"));
                origin.append(element("small", "O envio #" + row.pair.number + " só será arquivado após importar #" + row.number + " com sucesso."));
                const urls = element("details");
                urls.open = true;
                urls.append(element("summary", "URLs mantidas do cronometrador"));
                if (row.pair.url) urls.append(element("div", row.pair.url));
                if (row.pair.publicUrl) urls.append(element("div", row.pair.publicUrl));
                origin.append(urls);
            } else if (row.members) {
                origin.append(element("div", "Um vínculo para os envios #" + row.members.join(", #"), "fw-bold"));
                origin.append(element("small", "Só o envio mais recente será processado. Os anteriores serão arquivados após sucesso."));
            }
            node.replaceChildren(check, origin, target, info);
            row.check = check;
            row.category = "none";
            if (!event) {
                target.append(element("span", row.error || suggestionStates[row.status]?.label || "Sem sugestão", "text-muted"));
                info.append(element("small", "Use Vincular na fila para buscar ou cadastrar a prova."));
                return;
            }
            if (row.choices.length > 1) {
                const select = element("select", "", "form-select form-select-sm");
                select.setAttribute("aria-label", "Candidatos para " + label.textContent);
                row.choices.forEach((item, i) => select.add(new Option(item.label, String(i))));
                select.selectedIndex = row.index;
                select.addEventListener("change", () => {
                    row.index = select.selectedIndex;
                    row.error = "";
                    row.touched = true;
                    row.checked = false;
                    draw(row);
                    update();
                    node.querySelector("select").focus();
                });
                target.append(select);
            }
            target.append(element("strong", event.name));
            details(target, event, "ID " + event.eventId);
            if (hasConflicts(event)) drawConflicts(target, event.conflicts);
            const scope = row.pair ? " (envios #" + row.number + " e #" + row.pair.number + ")" :
                row.members ? " (envios #" + row.members.join(", #") + ")" : "";
            check.setAttribute("aria-label", "Vincular " + label.textContent + scope + " a " + event.name + " · ID " + event.eventId);
            check.addEventListener("change", () => {
                row.touched = true;
                row.checked = check.checked;
                update();
            });
            const proof = evidence(row.source, event, row.status, row.choices.length);
            if (row.reviewOnly) proof.strong = false;
            row.category = proof.strong ? "strong" : "review";
            drawChecks(info, proof, event);
            row.note = element("div", "", "ri-notes");
            info.append(row.note);
        }

        function visible(row) {
            return filter.value === "all" || filter.value === row.category ||
                (filter.value === "matches" && row.category !== "none");
        }

        const chosen = row => row.choices[row.index];
        function update() {
            const loaded = rows.filter(r => r.ready);
            const selected = loaded.filter(r => r.checked);
            const ids = selected.map(r => String(chosen(r).eventId));
            const hasDuplicates = new Set(ids).size !== ids.length;
            let shown = 0, available = 0;
            for (const row of loaded) {
                const event = chosen(row);
                row.contested = !!event && loaded.some(r => r !== row && r.choices.some(e => String(e.eventId) === String(event.eventId)));
                if (row.contested && row.category === "strong") {
                    row.category = "review";
                    row.node.querySelector(".ri-strong").classList.remove("ri-strong");
                }
                row.node.hidden = !visible(row);
                if (!row.node.hidden) shown++;
                row.node.classList.toggle("is-marked", row.checked);
                row.check.checked = row.checked;
                row.check.disabled = !event || hasConflicts(event) || saving || !!row.done;
                const select = row.node.querySelector("select");
                if (select) select.disabled = saving || !!row.done;
                if (!row.note) continue;
                const id = String(chosen(row).eventId);
                const duplicate = row.checked && ids.indexOf(id) !== ids.lastIndexOf(id);
                if (visible(row) && !row.checked && canMarkStrong(row)) available++;
                row.note.className = "ri-notes " + (row.done ? "text-success" : "text-warning");
                row.note.textContent = row.done || row.error || (hasConflicts(event) ? "Confira o vínculo individualmente na fila." :
                    duplicate ? "Desmarque o destino repetido." :
                    row.contested ? "Também sugerida para outro envio." : "");
            }
            for (const option of filter.options) {
                if (!option.dataset.label) option.dataset.label = option.textContent;
                const label = probableMode && option.value === "all" ? "Todas as prováveis" : option.dataset.label;
                option.hidden = probableMode && option.value === "strong";
                const n = loaded.filter(r => option.value === "all" || option.value === r.category ||
                    (option.value === "matches" && r.category !== "none")).length;
                option.textContent = label + " (" + n + ")";
            }
            empty.hidden = shown > 0;
            empty.textContent = listError || (scanning ? "Buscando sugestões…" :
                probableMode && !rows.length ? "Nenhum vínculo provável aguardando revisão." : "Nenhuma prova neste filtro.");
            const hidden = selected.filter(r => !visible(r)).length;
            summary.textContent = hasDuplicates ? "Mesmo evento selecionado em mais de um envio." :
                "Selecionadas: " + selected.length + (hidden ? " · " + hidden + " fora do filtro. Exiba todas para confirmar." : "") +
                (saved ? " · Vínculos confirmados: " + saved : "");
            save.textContent = "Confirmar vínculos (" + selected.length + ")";
            save.disabled = saving || scanning || !selected.length || hasDuplicates || hidden > 0;
            filter.disabled = close.disabled = saving;
            close.textContent = saved ? "Atualizar fila" : "Fechar";
            clear.disabled = saving || !selected.length;
            strong.disabled = scanning || saving || !available;
            strong.textContent = "Marcar mais seguras (" + available + ")";
        }

        async function scan(signal) {
            const pending = rows.filter(r => !r.ready);
            async function worker() {
                while (pending.length && !signal.aborted) {
                    const row = pending.shift();
                    let data;
                    try {
                        data = await post("comparar_vinculo", submissionParams(row), signal);
                    } catch (error) {
                        data = { error: "Falha ao consultar a prova." };
                    }
                    if (signal.aborted) return;
                    row.error = read(data, "error");
                    row.pair = row.pair || pairFrom(data);
                    const numbers = read(data, "memberNumbers");
                    row.members = Array.isArray(numbers) && numbers.length > 1 ? numbers : null;
                    row.reviewOnly = probableMode || !!row.pair || !!row.members || !!read(data, "reviewOnly");
                    row.source = fields(read(data, "source") || {});
                    row.status = read(data, "status");
                    if (!row.error) {
                        row.choices = candidates(data).map(fields).filter(e => eventId(String(e.eventId)) && e.stamp);
                        if (row.button && !row.button.dataset.reviewPair) markSuggestion(row.button, data);
                    }
                    row.ready = true;
                    draw(row);
                    progress.textContent = "Analisadas " + (++checked) + " de " + rows.length;
                    update();
                }
            }
            try {
                await Promise.all([worker(), worker()]);
                // A candidate in a later response can disqualify an earlier match.
                if (!signal.aborted) markStrong(rows, visible, true);
            } finally {
                if (!signal.aborted) {
                    scanning = false;
                    if (!rows.some(r => r.choices.length)) filter.value = "all";
                    update();
                }
            }
        }

        async function show(globalReview, single) {
            if (dialog.open || saving || saved) return;
            controller?.abort();
            controller = new AbortController();
            const { signal } = controller;
            probableMode = globalReview;
            rows = single ? [single] : probableMode ? [] : pageRows;
            listError = "";
            scanning = true;
            list.replaceChildren();
            filter.value = probableMode || single ? "all" : "matches";
            strong.hidden = probableMode || !!single;
            if (title) title.textContent = single ? "Revisar par de envios" : probableMode ? "Revisar vínculos prováveis" : "Revisar vínculos em lote";
            progress.textContent = probableMode ? "Buscando provas da simulação…" : "";
            update();
            dialog.showModal();
            if (probableMode) {
                let result;
                try {
                    result = await post("listar_provaveis_lote", {}, signal);
                } catch (error) {
                    result = {};
                }
                if (signal.aborted) return;
                const items = read(result, "items");
                if (read(result, "error") || read(result, "status") !== "ok" || !Array.isArray(items)) {
                    listError = read(result, "error") || "Não foi possível carregar as provas. Feche e tente novamente.";
                    scanning = false;
                    progress.textContent = "";
                    update();
                    return;
                }
                const seen = new Set();
                for (const item of items) {
                    const id = read(item, "submissionId");
                    if (!id || seen.has(id)) continue;
                    seen.add(id);
                    rows.push({ id, number: read(item, "number"), title: read(item, "name"), pair: pairFrom(item),
                        checked: false, touched: false, ready: false, choices: [], index: 0 });
                }
            }
            for (const row of rows) {
                if (!row.node) {
                    row.node = element("div", "", "ri-review-row");
                    row.node.hidden = true;
                }
                list.append(row.node);
            }
            checked = rows.filter(row => row.ready).length;
            progress.textContent = "Analisadas " + checked + " de " + rows.length;
            update();
            await scan(signal);
        }
        for (const row of pageRows) {
            if (!row.button.dataset.reviewPair) continue;
            row.button.hidden = false;
            row.button.addEventListener("click", () => show(false, row));
        }
        if (open && pageRows.length) {
            open.hidden = false;
            open.addEventListener("click", () => show(false));
        }
        if (probable) {
            probable.hidden = false;
            probable.addEventListener("click", () => show(true));
        }
        filter.addEventListener("change", update);
        strong.addEventListener("click", () => {
            markStrong(rows, visible);
            update();
        });
        clear.addEventListener("click", () => {
            rows.forEach(r => { r.checked = false; r.touched = true; });
            update();
        });
        close.addEventListener("click", () => { if (!saving) dialog.close(); });
        dialog.addEventListener("cancel", e => { if (saving) e.preventDefault(); });
        dialog.addEventListener("close", () => {
            if (dialog.open) return;
            controller.abort();
            rows.forEach(r => { r.checked = false; r.touched = false; });
            if (saved) reloadWithFeedback(saved + " vínculo(s) confirmado(s) sem importar resultados.");
        });
        save.addEventListener("click", async () => {
            if (saving || save.disabled) return;
            const batch = rows.filter(r => r.checked);
            saving = true;
            update();
            let errors = 0;
            try {
                for (const [index, row] of batch.entries()) {
                    const event = chosen(row);
                    progress.textContent = "Confirmando " + (index + 1) + " de " + batch.length;
                    try {
                        const result = await post("confirmar_vinculo_lote", {
                            ...submissionParams(row), event_id: event.eventId, review_stamp: event.stamp
                        });
                        const status = read(result, "status");
                        if (result.error || !["saved", "unchanged"].includes(status)) {
                            row.error = result.error || "Não confirmado. Atualize a fila.";
                            if (status === "conflict") {
                                event.conflicts = read(result, "conflicts");
                                if (hasConflicts(event)) {
                                    row.checked = false;
                                    draw(row);
                                    if (filter.value === "strong") filter.value = "matches";
                                }
                            }
                        } else {
                            row.done = status === "saved" ? "Vínculo salvo" : "Já vinculado";
                            row.checked = false;
                            saved++;
                        }
                    } catch (error) {
                        row.error = "Sem confirmação. Confira a fila antes de tentar de novo.";
                    }
                    if (!row.done) errors++;
                    update();
                }
            } finally {
                saving = false;
                progress.textContent = (batch.length - errors) + " confirmado(s) · " + errors + " sem confirmação";
                update();
            }
        });
    }
    host.ResultImportReview = { initialize, evidence, formatDistances, markStrong };
})(window);
