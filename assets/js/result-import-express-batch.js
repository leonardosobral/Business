(function (host) {
    "use strict";

    function initialize(page, { post, read, eventId, candidates, reloadWithFeedback }) {
        const open = page.querySelector("[data-express-batch-open]");
        const dialog = page.querySelector("#result-import-express-batch");
        if (!open || !dialog || !dialog.showModal || !host.AbortController) return;

        const find = (name, root = dialog) => root.querySelector("[data-eb-" + name + "]");
        const list = find("list"), template = find("template"), scroll = find("scroll");
        const review = find("review"), confirm = find("confirm"), back = find("back"), close = find("close");
        const empty = find("empty"), summary = find("summary"), help = find("help");
        const editHelp = "Revise e marque as provas para cadastro. Apenas Rua, Trail e Treino.";
        let rows = [], batch = [], controller, saving = false, changed = false, saved = 0;

        function note(row, text, state) {
            row.note.textContent = text;
            row.note.classList.toggle("is-success", state === "success");
            row.note.classList.toggle("is-error", state === "error");
        }

        function payload(row) {
            return {
                submission_id: row.id, review_stamp: row.stamp,
                name: row.name.value.trim(), start_date: row.start.value,
                end_date: row.end.value || row.start.value, uf: row.uf.value,
                city_id: row.city.value, event_type: row.type.value
            };
        }

        function problem(row) {
            const data = payload(row);
            if (!data.submission_id || !data.review_stamp) return "Prévia incompleta. Atualize a fila.";
            if (data.name.length < 3 || data.name.length > 180 || /[<>\x00-\x1f]/.test(data.name)) {
                return "Revise o nome da prova (3 a 180 caracteres).";
            }
            if (!data.start_date || data.end_date < data.start_date || row.end.validity.badInput) return "Confira as datas da prova.";
            if (!data.uf) return "Informe a UF.";
            if (!eventId(data.city_id)) return row.cityHint || "Selecione o município no catálogo.";
            if (!["rua", "trail", "treino"].includes(data.event_type)) return "Confira a modalidade e escolha o tipo de prova.";
            return "";
        }

        function update() {
            if (batch.length || !dialog.open) return;
            let selected = 0;
            for (const row of rows) {
                const issue = problem(row);
                row.check.disabled = row.locked || Boolean(issue);
                if (row.check.disabled) row.check.checked = false;
                if (row.check.checked) selected++;
                row.node.classList.toggle("is-marked", row.check.checked);
                if (!row.locked) note(row, issue);
            }
            summary.textContent = rows.length ? selected + " de " + rows.length + " selecionadas" : "";
            review.disabled = !selected;
        }

        function cityOptions(row, choices) {
            row.city.replaceChildren();
            const options = new Map([["", "Selecione"]]);
            for (const city of choices.slice(0, 20)) {
                const id = eventId(String(read(city, "cityId") || ""));
                if (id) options.set(id, String(read(city, "label") || id));
            }
            for (const [value, text] of options) {
                const option = page.createElement("option");
                option.value = value;
                option.textContent = text;
                row.city.append(option);
            }
            row.city.value = options.size === 2 ? [...options.keys()][1] : "";
            row.cityHint = options.size === 1 ? "Nenhum município encontrado nessa UF. Revise a busca." : "";
        }

        function stopSearch(row) {
            host.clearTimeout(row.timer);
            if (row.searchRequest) row.searchRequest.abort();
        }

        function searchCity(row, delay) {
            stopSearch(row);
            cityOptions(row, []);
            const uf = row.uf.value, search = row.search.value.trim();
            if (!uf || search.length < 2) {
                row.cityHint = "Digite ao menos duas letras do município.";
                update();
                return;
            }
            row.cityHint = "Buscando município…";
            update();
            row.timer = host.setTimeout(async () => {
                const request = row.searchRequest = new host.AbortController();
                try {
                    const data = await post("buscar_municipio_expresso", { uf, search }, request.signal);
                    if (request.signal.aborted) return;
                    if (data.error) row.cityHint = data.error;
                    else cityOptions(row, read(data, "cities"));
                } catch (error) {
                    if (request.signal.aborted) return;
                    row.cityHint = "Busca indisponível. Edite o município para tentar de novo.";
                }
                update();
            }, delay);
        }

        function addLink(link, raw) {
            try {
                const url = new URL(raw);
                if (url.protocol !== "https:" || url.username || url.password) return;
                link.href = link.title = url.href;
                link.hidden = false;
            } catch (error) { /* A missing or malformed source URL is not actionable. */ }
        }

        function addRow(item, index) {
            const value = key => String(read(item, key) || "").trim();
            const node = template.content.firstElementChild.cloneNode(true);
            const row = { node, id: value("submissionId"), stamp: value("stamp"), locked: read(item, "blocked") === true };
            for (const key of ["check", "name", "start", "end", "uf", "search", "city", "type", "note"]) {
                row[key] = find(key, node);
            }
            const title = value("name") || "Sem nome na origem";
            const number = "#" + value("number");
            find("legend", node).textContent = number + " · " + title;
            find("title", node).textContent = title;
            const date = value("startDate").split("-").reverse().join("/");
            const distances = host.ResultImportReview.formatDistances(read(item, "distances"));
            find("info", node).textContent = [date, value("place"), distances].filter(Boolean).join(" · ");
            find("warning", node).textContent = value("warning") || (row.locked ? "Confira esta prova individualmente." : "");
            const detail = find("detail", node);
            detail.textContent = "Envio " + number;
            const url = new URL(host.location.href);
            url.searchParams.set("id", row.id);
            detail.href = url.href;
            addLink(find("url", node), value("url"));
            addLink(find("public", node), value("publicUrl"));

            row.check.checked = false;
            node.disabled = row.locked;
            row.name.value = value("name");
            row.start.value = value("startDate");
            row.end.value = value("endDate") || row.start.value;
            row.end.min = row.start.value;
            row.uf.value = value("uf").toUpperCase();
            row.type.value = value("type").toLowerCase();
            row.search.value = value("city");
            const cityId = eventId(value("cityId"));
            const canonical = cityId && row.uf.value && row.search.value;
            cityOptions(row, canonical ? [{ cityId, label: row.search.value }] : []);

            let follow = row.start.value === row.end.value;
            row.start.addEventListener("input", () => {
                row.end.min = row.start.value;
                if (follow) row.end.value = row.start.value;
                update();
            });
            row.end.addEventListener("input", () => {
                follow = !row.end.value;
                update();
            });
            row.end.addEventListener("change", () => {
                if (!row.end.value && !row.end.validity.badInput) row.end.value = row.start.value;
                update();
            });
            row.search.addEventListener("input", () => searchCity(row, 250));
            row.uf.addEventListener("change", () => searchCity(row, 0));
            row.name.addEventListener("input", update);
            for (const input of [row.check, row.city, row.type]) input.addEventListener("change", update);
            rows.push(row);
            list.append(node);
            if (!canonical && !row.locked) searchCity(row, 100 * index);
        }

        function edit() {
            batch = [];
            for (const row of rows) {
                row.node.hidden = false;
                row.node.disabled = row.locked;
            }
            help.textContent = editHelp;
            review.hidden = false;
            back.hidden = confirm.hidden = confirm.disabled = true;
            update();
        }

        open.hidden = false;
        open.addEventListener("click", async () => {
            if (dialog.open || saving) return;
            const request = controller = new host.AbortController();
            rows = [];
            saved = 0;
            changed = false;
            list.replaceChildren();
            empty.hidden = false;
            empty.textContent = "Carregando a prévia…";
            close.textContent = "Fechar";
            dialog.showModal();
            edit();
            try {
                const result = await post("listar_expresso_lote", {}, request.signal);
                if (request.signal.aborted) return;
                const items = read(result, "items");
                if (result.error || read(result, "status") !== "ok" || !Array.isArray(items)) {
                    empty.textContent = result.error || "Não foi possível carregar a prévia.";
                    return;
                }
                items.forEach(addRow);
                empty.textContent = "Não há mais provas elegíveis neste lote.";
                empty.hidden = items.length > 0;
                update();
            } catch (error) {
                if (request.signal.aborted) return;
                rows.forEach(stopSearch);
                rows = [];
                list.replaceChildren();
                empty.textContent = "Não foi possível carregar a prévia. Feche e tente de novo.";
                update();
            }
        });

        review.addEventListener("click", () => {
            if (review.disabled || saving || batch.length) return;
            update();
            batch = rows.filter(row => row.check.checked).map(row => ({ row, data: payload(row) }));
            if (!batch.length) return;
            for (const row of rows) {
                row.node.disabled = true;
                row.node.hidden = !row.check.checked;
            }
            review.hidden = true;
            back.hidden = confirm.hidden = confirm.disabled = false;
            confirm.textContent = "Criar e vincular " + (batch.length === 1 ? "1 prova" : batch.length + " provas");
            help.textContent = "Revise as selecionadas abaixo. Nenhum cadastro deste lote foi gravado ainda.";
            scroll.scrollTop = 0;
            back.focus();
        });
        back.addEventListener("click", () => {
            if (saving) return;
            edit();
            scroll.focus();
        });

        confirm.addEventListener("click", async () => {
            if (!batch.length || saving || confirm.disabled) return;
            saving = back.disabled = close.disabled = confirm.disabled = true;
            let count = 0, attempted = 0;
            try {
                for (const { row, data } of batch) {
                    summary.textContent = "Cadastrando " + (++attempted) + " de " + batch.length + "…";
                    row.locked = true;
                    row.check.checked = false;
                    row.node.classList.toggle("is-marked", false);
                    try {
                        const result = await post("criar_evento_expresso_lote", data);
                        const status = read(result, "status"), id = eventId(String(read(result, "eventId") || ""));
                        if (status === "created" && !result.error && id) {
                            count++;
                            saved++;
                            changed = true;
                            note(row, "Cadastrada e vinculada · ID " + id, "success");
                        } else if (result.error) {
                            const matches = status === "duplicate" ? candidates(result).map(e => read(e, "label")).filter(Boolean) : [];
                            note(row, [result.error, ...matches].join(" · "), "error");
                            if (!["duplicate", "unavailable", "invalid", "conflict"].includes(status)) break;
                        } else throw new Error("Resposta sem confirmação");
                    } catch (error) {
                        changed = true;
                        note(row, "Sem confirmação. Confira a fila antes de tentar novamente.", "error");
                        break;
                    }
                }
            } finally {
                saving = close.disabled = back.disabled = false;
                if (changed) close.textContent = "Atualizar fila";
                confirm.hidden = true;
                back.hidden = rows.every(row => row.locked);
                help.textContent = "Confira a situação de cada prova abaixo.";
                summary.textContent = count + " cadastrada(s) · " + (attempted - count) + " sem confirmação"
                    + (attempted < batch.length ? " · " + (batch.length - attempted) + " não enviada(s)" : "");
                scroll.scrollTop = 0;
                scroll.focus();
            }
        });
        close.addEventListener("click", () => { if (!saving) dialog.close(); });
        dialog.addEventListener("cancel", event => { if (saving) event.preventDefault(); });
        dialog.addEventListener("close", () => {
            controller.abort();
            rows.forEach(stopSearch);
            if (saved) reloadWithFeedback(saved + " cadastro(s) confirmado(s).");
            else if (changed) host.location.reload();
        });
    }

    host.ResultImportExpressBatch = { initialize };
})(window);
