(() => {
    'use strict';
    const byId = id => document.getElementById(id);
    const refFormat = /^RHGR-[0-9a-f]{32}$/;
    const stateKey = scope => 'gorunners-quote-map:' + scope;
    function savedQuote(scope, reference) {
        if (!scope || !refFormat.test(reference || '')) return null;
        try {
            const state = JSON.parse(sessionStorage.getItem(stateKey(scope)));
            return state?.scope === scope && state.reference === reference ? state : null;
        } catch { return null; }
    }
    const returnLink = byId('zone-return');
    if (returnLink) {
        returnLink.hidden = !savedQuote(returnLink.dataset.scope, returnLink.dataset.ref);
        return;
    }
    const picker = byId('zone-picker');
    if (!picker) return;
    const selectionOnly = picker.hasAttribute('data-selection-field');
    const selectionField = selectionOnly ? byId(picker.dataset.selectionField) : null;
    if (selectionOnly && !selectionField) return;
    const pricingSelection = selectionOnly && picker.dataset.selectionField === 'pricing-hex-ids';
    const demo = Boolean(byId('zone-demo'));
    const demoLegend = byId('zone-busy-demo');
    if (demo && demoLegend) demoLegend.hidden = false;
    const showEmpty = byId('zone-show-empty');
    const emptyLegend = byId('zone-key-empty');
    const demoTraffic = new Map(demo ? window.goRunnersDemoTraffic : []);
    const demoReservations = new Set([...demoTraffic.keys()].filter((_, i) => i % 7 === 2));
    const start = byId(demo ? 'demo-start' : 'zone-start');
    const end = byId(demo ? 'demo-end' : 'zone-end');
    const quote = byId(demo ? 'demo-quote' : 'zone-quote');
    const status = byId('zone-status');
    const feedback = byId('zone-feedback');
    const hidden = byId('zone-hex-ids');
    const centerButton = byId('zone-toggle-center');
    const retry = byId('zone-retry');
    const leaflet = window.L;
    const h3 = window.h3;
    if (!leaflet || !h3?.latLngToCell) {
        status.textContent = 'Não foi possível carregar o mapa e a grade de hexágonos.';
        retry.hidden = false;
        retry.addEventListener('click', () => location.reload());
        return;
    }

    const places = [
        {label: 'Campeche, Florianópolis (SC)', coordinates: [-27.66732, -48.53119]},
        {label: 'Centro, Florianópolis (SC)', coordinates: [-27.5969, -48.5494]},
        {label: 'Parque Ibirapuera, São Paulo (SP)', coordinates: [-23.5874, -46.6580]}
    ];
    const resolution = 9;
    const selectionCap = Number(picker.dataset.selectionLimit);
    const maxSelection = selectionOnly ? (Number.isInteger(selectionCap) && selectionCap > 0 && selectionCap <= 2500 ? selectionCap : 96) : 2500;
    const selectionLimit = () => pricingSelection && byId('pricing-product')?.value === 'naming_right' ? 1 : maxSelection;
    const maxVisible = 3200;
    const money = new Intl.NumberFormat('pt-BR', {style: 'currency', currency: 'BRL'});
    const number = new Intl.NumberFormat('pt-BR');
    const dayMs = 86400000;
    const todayParts = new Intl.DateTimeFormat('en-CA', {timeZone: 'America/Sao_Paulo', year: 'numeric', month: '2-digit', day: '2-digit'}).formatToParts(new Date());
    const datePart = type => todayParts.find(part => part.type === type).value;
    const today = `${datePart('year')}-${datePart('month')}-${datePart('day')}`;
    const addDays = (date, days) => new Date(Date.parse(date + 'T00:00:00Z') + days * dayMs).toISOString().slice(0, 10);
    const form = selectionOnly ? null : byId('zone-sale');
    const scope = form?.dataset.scope;
    const formAction = form && new URL(form.action, location.href);
    const workspaceUrl = new URL('/ads/gorunners/', location.href);
    if (formAction && formAction.origin === location.origin && formAction.pathname === '/administracao/gorunners/nova-zona.cfm') {
        workspaceUrl.pathname = formAction.pathname;
        workspaceUrl.searchParams.set('conta', formAction.searchParams.get('conta') || '');
    }
    const historyDraft = history.state?.goRunnersQuoteMap;
    const draft = scope && (savedQuote(scope, new URLSearchParams(location.search).get('editar')) || (historyDraft?.scope === scope && historyDraft));
    const activityPeriod = byId('zone-activity-period');
    const activityYear = byId('zone-activity-year');
    let activityIssue = '';
    if (!demo && !selectionOnly) {
        const currentYear = Number(datePart('year'));
        for (let y = currentYear; y >= 1900; y--) activityYear.add(new Option(String(y), String(y)));
        if ([...activityPeriod.options].some(option => option.value === draft?.activityPeriod)) activityPeriod.value = draft.activityPeriod;
        if (Number.isInteger(draft?.activityYear) && draft.activityYear >= 1900 && draft.activityYear <= currentYear) activityYear.value = String(draft.activityYear);
        activityYear.hidden = activityPeriod.value !== 'year';
        byId('zone-activity-controls').hidden = false;
    }
    function activityLabel() {
        return activityPeriod.value === 'year' ? 'Ano de ' + activityYear.value : activityPeriod.selectedOptions[0].textContent;
    }
    if (!selectionOnly) {
        if (!start.value && /^\d{4}-\d{2}-\d{2}$/.test(draft?.start)) start.value = draft.start;
        if (!end.value && /^\d{4}-\d{2}-\d{2}$/.test(draft?.end)) end.value = draft.end;
        start.min = today;
        if (!start.value) start.value = today;
        if (!end.value) end.value = addDays(today, demo ? 7 : 30);
    }

    const map = leaflet.map('zone-map', {
        preferCanvas: true, maxBounds: [[-85, -180], [85, 180]], maxBoundsViscosity: 1
    }).setView(places[0].coordinates, 15);
    leaflet.tileLayer('https://tile.openstreetmap.org/{z}/{x}/{y}.png', {
        maxZoom: 19, noWrap: true,
        attribution: '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a>'
    }).addTo(map);
    const grid = leaflet.layerGroup().addTo(map);
    const layers = new Map();
    const selected = new Set();
    if (!demo && !selectionOnly) {
        try {
            const submitted = JSON.parse(form.dataset.initialIds || '[]');
            const initial = submitted.length ? submitted : draft?.ids;
            if (Array.isArray(initial) && initial.length <= maxSelection) {
                for (const id of initial) {
                    if (typeof id === 'string' && h3.isValidCell(id) && h3.getResolution(id) === resolution) selected.add(id);
                }
                if (selected.size) {
                    const camera = draft?.camera;
                    const [lat, lng, zoom] = Array.isArray(camera) ? camera : [];
                    if (!submitted.length && Number.isFinite(lat) && Math.abs(lat) <= 85 && Number.isFinite(lng) && Math.abs(lng) <= 180 && Number.isInteger(zoom) && zoom >= 0 && zoom <= 19) {
                        if (typeof draft.place === 'string') byId('zone-place').value = draft.place.slice(0, 180);
                        if (showEmpty) { showEmpty.checked = draft.showEmpty === true; emptyLegend.hidden = !showEmpty.checked; }
                        map.setView([lat, lng], zoom, {animate: false});
                    } else frameSelection(true);
                    announce('Seleção recuperada. Conferindo a disponibilidade para essas datas.');
                }
            }
        } catch { /* A malformed submitted selection cannot be restored. */ }
    }
    const previous = [];
    const inspector = byId('zone-inspect');
    const emptyInspector = byId('zone-inspect-empty');
    let reviewPage = 0;
    let quotePending = false;
    let inspectedId = typeof draft?.inspected === 'string' && h3.isValidCell(draft.inspected) ? draft.inspected : '';
    let overview = false;
    const checked = new Map(); // Inventory for selected or previously edited cells, scoped to the chosen dates.
    let visible = new Map();
    let available = false;
    let sequence = 0;
    let pending = null;
    let timer;
    let lastDates = '';
    let syncedAreaText;
    let pricingViewport = '';

    let inspectorMarker;
    function announce(message, shownInInspector = false) {
        feedback.classList.toggle('visually-hidden', shownInInspector);
        feedback.textContent = message;
    }
    function updateControls() {
        const ids = [...selected];
        if (hidden) hidden.value = JSON.stringify(ids);
        byId('zone-id-list').value = ids.join('\n');
        byId('zone-count').textContent = ids.length === 1 ? '1 hexágono selecionado' : number.format(ids.length) + ' hexágonos selecionados';
        byId('zone-clear').disabled = !ids.length;
        byId('zone-copy').disabled = !ids.length;
        byId('zone-undo').disabled = !previous.length || !available;
        const center = cellAtCenter();
        centerButton.disabled = !available || !layers.has(center);
        centerButton.title = selected.has(center) ? 'Remover célula do centro' : 'Marcar célula do centro';
        centerButton.setAttribute('aria-label', centerButton.title);
        byId('zone-fit').hidden = !ids.length;
        byId('zone-edit').hidden = !ids.length && !previous.length;
        const reviewDetails = byId('zone-selection-details');
        reviewDetails.hidden = !ids.length;
        if (reviewDetails.open) updateReview(ids);
        if (!selectionOnly) {
            const unverified = ids.filter(id => !checked.has(id) || checked.get(id).unavailableReason);
            const review = byId('zone-review');
            review.hidden = !unverified.length;
            review.textContent = 'Rever próxima região · ' + number.format(unverified.length) + ' por conferir';
            quote.disabled = quotePending || !(available || overview) || !ids.length || unverified.length > 0;
        }
    }
    function updateReview(ids = [...selected]) {
        const perPage = 6;
        const pages = Math.max(1, Math.ceil(ids.length / perPage));
        reviewPage = Math.min(reviewPage, pages - 1);
        const list = byId('zone-review-list');
        list.replaceChildren();
        ids.slice(reviewPage * perPage, (reviewPage + 1) * perPage).forEach(id => {
            const button = document.createElement('button');
            button.type = 'button';
            button.dataset.hex = id;
            button.className = 'zone-link';
            button.textContent = id;
            button.setAttribute('aria-label', 'Localizar hexágono ' + id + ' no mapa');
            list.appendChild(button);
        });
        byId('zone-review-pager').hidden = pages === 1;
        byId('zone-review-previous').disabled = reviewPage === 0;
        byId('zone-review-next').disabled = reviewPage === pages - 1;
        byId('zone-review-page').textContent = (reviewPage + 1) + ' de ' + pages;
    }
    byId('zone-selection-details').addEventListener('toggle', event => {
        if (event.currentTarget.open) updateReview();
    });
    byId('zone-review-previous').addEventListener('click', () => { reviewPage = Math.max(0, reviewPage - 1); updateReview(); });
    byId('zone-review-next').addEventListener('click', () => { reviewPage++; updateReview(); });
    byId('zone-review-list').addEventListener('click', event => {
        const id = event.target.dataset.hex;
        if (!selected.has(id)) return;
        inspectedId = id;
        map.setView(h3.cellToLatLng(id), 15, {animate: false});
        if (available) inspect(id);
    });
    function cellAtCenter() {
        const center = map.getCenter();
        return h3.latLngToCell(center.lat, center.lng, resolution);
    }
    function frameSelection(restoring = false) {
        if (!selected.size) return;
        const points = [...selected].map(id => h3.cellToLatLng(id));
        const bounds = leaflet.latLngBounds(points);
        if (points.length === 1 || (restoring && map.getBoundsZoom(bounds, false, [48, 48]) < 14)) {
            map.setView(points[0], 15, {animate: false});
        } else {
            map.fitBounds(bounds, {padding: [32, 32], maxZoom: 15, animate: false});
        }
    }
    function showOverview() {
        overview = true;
        selected.forEach(id => {
            const center = h3.cellToLatLng(id);
            if (!map.getBounds().contains(center)) return;
            leaflet.circleMarker(center, {radius: 5, color: '#ffe294', weight: 1.5, fillColor: '#ffb515', fillOpacity: .85})
                .on('click', () => map.setView(center, 15, {animate: false})).addTo(grid);
        });
        updateControls();
    }
    function showMetric(target, count) {
        const value = byId(target);
        value.toggleAttribute('data-missing', count == null);
        value.textContent = count == null ? 'Indisponível' : count === '<5' ? 'Menos de 5' : number.format(count);
    }
    function inspect(id) {
        const cell = visible.get(id);
        const shown = cell && layers.has(id);
        inspector.hidden = !shown;
        emptyInspector.hidden = Boolean(shown);
        if (inspectorMarker) { grid.removeLayer(inspectorMarker); inspectorMarker = null; }
        if (!shown) return;
        inspectedId = id;
        inspectorMarker = leaflet.circleMarker(h3.cellToLatLng(id), {
            radius: 3.5, color: '#fff', weight: 2, fillColor: '#252525', fillOpacity: 1, interactive: false
        }).addTo(grid);
        byId('zone-inspect-id').textContent = id;
        if (selectionOnly) return;
        byId('zone-inspect-period').textContent = demo ? 'Movimento simulado' : activityLabel();
        showMetric('zone-inspect-passes', cell.passes);
        showMetric('zone-inspect-runners', cell.runners);
        byId('zone-audience-note').textContent = demo ? 'Corredores únicos indisponíveis na simulação.' : '';
        byId('zone-inspect-price').textContent = money.format(cell.daily);
        byId('zone-inspect-tier').textContent = cell.tier || 'Não informada';
        const occupancy = [cell.unavailableReason || 'Disponível para patrocínio no período.'];
        if (cell.namingUntil) occupancy.push('Direito de nome até ' + cell.namingUntil.split('-').reverse().join('/') + ' (término exclusivo).');
        if (cell.namingHeld) occupancy.push('Direito de nome reservado no período.');
        byId('zone-inspect-availability').textContent = occupancy.join(' ');
    }
    function styleFor(id, cell) {
        if (selected.has(id)) return {color: '#ffe294', fillColor: '#ffb515', opacity: 1, weight: 3, fillOpacity: .76, dashArray: null};
        if (cell.unavailableReason) return {color: '#ffac9d', fillColor: '#e06462', opacity: 1, weight: 2, fillOpacity: .58, dashArray: '4 3'};
        if (cell.namingUntil || cell.namingHeld) return {color: '#cfacff', fillColor: '#9758c5', opacity: 1, weight: 3, fillOpacity: .42, dashArray: null};
        if (cell.passes > 0) return {color: '#61ce94', fillColor: '#35aa72', opacity: 1, weight: 1.6, fillOpacity: .05, dashArray: null};
        return {color: '#8c9aa5', fillColor: '#727e89', weight: 1, opacity: .51, fillOpacity: .04, dashArray: null};
    }
    function paint(id) {
        const cell = visible.get(id);
        if (!cell) return;
        const layer = layers.get(id);
        if (showEmpty && !showEmpty.checked && !cell.passes && !cell.unavailableReason && !cell.namingUntil && !cell.namingHeld && !selected.has(id)) {
            if (layer) {
                grid.removeLayer(layer);
                layers.delete(id);
            }
            return;
        }
        const style = styleFor(id, cell);
        if (layer) layer.setStyle(style);
        else layers.set(id, leaflet.polygon(h3.cellToBoundary(id), {...style, interactive: false, smoothFactor: 0}).addTo(grid));
    }
    function renderSelection(changed) {
        if (overview) { grid.clearLayers(); showOverview(); }
        else changed.forEach(paint);
        updateControls();
    }
    function publishPricingViewport(bounds = []) {
        pricingViewport = bounds.map(coordinate => coordinate.toFixed(7)).join(',');
        document.dispatchEvent(new CustomEvent('gorunners-pricing:viewport', { detail: { bbox: pricingViewport } }));
    }
    function applyPricingPreset(event) {
        const ids = event.detail?.ids;
        if (selectionField.disabled || !Array.isArray(ids) || !ids.length || ids.length > selectionLimit() ||
            ids.some(id => typeof id !== 'string' || !/^89[0-9a-f]{13}$/.test(id) || !h3.isValidCell(id))) return;
        event.preventDefault();
        const next = new Set(ids);
        const added = [...next].filter(id => !selected.has(id));
        const removed = [...selected].filter(id => !next.has(id));
        if (added.length || removed.length) edit(added, removed);
        else selectionChanged([]);
        selectionField.dispatchEvent(new Event('change', { bubbles: true }));
        frameSelection();
    }
    function readSelectionField() {
        if (selectionField.value === syncedAreaText) return true;
        const ids = new Set(selectionField.value.toLowerCase().split(/[\s,;]+/).filter(Boolean));
        if (ids.size > maxSelection || [...ids].some(id => !/^89[0-9a-f]{13}$/.test(id) || !h3.isValidCell(id))) return false;
        const changed = new Set([...selected, ...ids]);
        selected.clear();
        ids.forEach(id => selected.add(id));
        previous.length = 0;
        syncedAreaText = selectionField.value;
        renderSelection(changed);
        return true;
    }
    function canEditSelection() {
        if (!selectionOnly) return true;
        if (selectionField.disabled) return false;
        if (readSelectionField()) return true;
        announce('Revise os IDs H3 no campo de áreas para continuar selecionando no mapa.');
        return false;
    }
    function selectionChanged(changed) {
        if (selectionOnly) {
            selectionField.value = [...selected].join('\n');
            syncedAreaText = selectionField.value;
            renderSelection(changed);
            selectionField.dispatchEvent(new Event('input', {bubbles: true}));
            return;
        }
        byId('zone-quote-error').hidden = true;
        renderSelection(changed);
        hidden.dispatchEvent(new Event('change', {bubbles: true}));
    }
    function edit(added, removed) {
        previous.push({added, removed});
        if (previous.length > 50) previous.shift();
        added.forEach(id => selected.add(id));
        removed.forEach(id => selected.delete(id));
        selectionChanged([...added, ...removed]);
    }
    function toggle(id) {
        if (!available || !visible.has(id)) return;
        if (!layers.has(id)) {
            announce('Esta área está oculta pelo filtro. Para vê-la, marque “Mostrar áreas sem passagens”.');
            return;
        }
        const cell = visible.get(id);
        inspect(id);
        if (selectionOnly) {
            if (!canEditSelection()) return;
            const limit = selectionLimit();
            if (limit === 1 && (selected.size !== 1 || !selected.has(id))) {
                edit(selected.has(id) ? [] : [id], [...selected].filter(current => current !== id));
                announce('Hexágono selecionado.');
                return;
            }
            if (selected.has(id)) { edit([], [id]); announce('Hexágono removido da seleção.'); return; }
            if (selected.size >= limit) { announce(`Selecione até ${number.format(limit)} hexágonos por simulação.`); return; }
            edit([id], []);
            announce('Hexágono selecionado.');
            return;
        }
        const periodText = activityPeriod.value === 'all' ? ' no histórico' : ' · ' + activityLabel();
        const passages = cell.passes == null ? 'Movimento indisponível' :
            number.format(cell.passes) + (cell.passes === 1 ? ' passagem' : ' passagens') + periodText;
        let naming = '';
        if (cell.namingUntil) naming = ' Há direito de nome nas datas escolhidas, com término em ' + cell.namingUntil.split('-').reverse().join('/') + ' (fim exclusivo).';
        if (cell.namingHeld) naming += ' Há uma reserva do direito de nome nas datas escolhidas.';
        if (cell.unavailableReason) {
            announce(cell.unavailableReason + naming + ' ' + passages + '.', true);
            return;
        }
        if (selected.has(id)) {
            edit([], [id]);
            announce('Hexágono removido da seleção.');
            return;
        }
        if (selected.size >= maxSelection) {
            announce('A zona pode ter até 2.500 hexágonos.');
            return;
        }
        checked.set(id, cell);
        edit([id], []);
        announce(`${id} · ${passages} · ${money.format(cell.daily)} por dia${demo ? ' (simulado)' : ' antes dos ajustes da cotação'}.` + naming + (naming ? ' O patrocínio da zona pode coexistir com o direito de nome.' : ''), true);

    }
    function resetGrid() {
        grid.clearLayers();
        layers.clear();
        visible = new Map();
        available = false;
        overview = false;
        inspector.hidden = true;
        emptyInspector.hidden = false;
        retry.hidden = true;
        updateControls();
    }
    function invalidate() {
        sequence++;
        clearTimeout(timer);
        pending?.abort();
        resetGrid();
        status.textContent = 'Atualizando a grade para esta região…';
    }
    function viewport() {
        if (map.getZoom() < 12) return null;
        const box = map.getBounds();
        // The inventory includes cells whose centres fall inside the query box.
        // Pad by more than one res-9 radius to include all clickable edge cells.
        const latPad = .0035;
        const lngPad = latPad / Math.max(.085, Math.cos(map.getCenter().lat * Math.PI / 180));
        const bounds = [Math.max(-180, box.getWest() - lngPad), Math.max(-85, box.getSouth() - latPad),
            Math.min(180, box.getEast() + lngPad), Math.min(85, box.getNorth() + latPad)].map(n => Number(n.toFixed(7)));
        const [w, s, e, n] = bounds;
        const area = (e - w) * (n - s);
        if (w >= e || s >= n || area > .1 || e - w > 1 || n - s > 1 || area * 120000 * Math.cos(map.getCenter().lat * Math.PI / 180) > maxVisible * 1.4) return null;
        const cells = h3.polygonToCells([[[w, s], [e, s], [e, n], [w, n], [w, s]]], resolution, true);
        return cells.length <= maxVisible ? {bounds, cells} : null;
    }
    function demoCells(ids) {
        const namingCell = demoTraffic.keys().next().value;
        const namingEnd = addDays(today, 7);
        const namingInPeriod = start.value < namingEnd && today < end.value;
        return new Map(ids.map(id => [id, {
            unavailableReason: demoReservations.has(id) ? 'Este hexágono simula uma área ocupada para você testar a seleção.' : null,
            namingUntil: id === namingCell && namingInPeriod ? namingEnd : '',
            passes: demoTraffic.get(id) || 0,
            tier: 'Simulada', daily: 10
        }]));
    }
    function parseInventory(data, ids) {
        const validPrice = price => typeof price === 'number' && Number.isFinite(price) && price >= 0;
        if (!Array.isArray(data?.hexes) || typeof data.occupancy_detail !== 'boolean' ||
            data.window?.starts_on !== start.value || data.window?.ends_on !== end.value) throw Error('inventory');
        const activity = data.activity;
        if (activity && (activity.period !== activityPeriod.value || typeof activity.available !== 'boolean' ||
            (activity.period === 'year' && activity.year !== Number(activityYear.value)))) throw Error('inventory');
        activityIssue = activity?.available ? '' : activity?.reason || 'unavailable';
        const requested = new Set(ids);
        const cells = new Map();
        for (const row of data.hexes) {
            if (!row || typeof row.hex_id !== 'string' || !h3.isValidCell(row.hex_id) || h3.getResolution(row.hex_id) !== resolution ||
                !validPrice(row.daily_brl) || !Number.isSafeInteger(row.passes_total) || row.passes_total < 0 ||
                typeof row.zone_occupied !== 'boolean' || typeof row.held !== 'boolean' || typeof row.naming_right_held !== 'boolean' ||
                (row.naming_right_until !== '' && !/^\d{4}-\d{2}-\d{2}$/.test(row.naming_right_until)) || cells.has(row.hex_id)) throw Error('inventory');
            if (!requested.has(row.hex_id)) continue;
            let unavailableReason = null;
            if (row.zone_occupied) unavailableReason = 'Este hexágono já tem um patrocínio no período escolhido.';
            else if (row.held) unavailableReason = data.occupancy_detail
                ? 'Este hexágono tem uma reserva temporária de zona. A área fica bloqueada até a liberação da reserva.'
                : 'O GoRunners informa uma reserva vigente, sem identificar o tipo. A venda desta zona aguarda confirmação.';
            let passes = activityPeriod.value === 'all' ? row.passes_total : null;
            let runners = null;
            if (!activityIssue) {
                if (!Number.isSafeInteger(row.period_passes) || row.period_passes < 0 ||
                    (row.unique_runners !== '<5' && !(Number.isSafeInteger(row.unique_runners) && row.unique_runners >= 0))) throw Error('inventory');
                passes = row.period_passes;
                runners = row.unique_runners > 0 && row.unique_runners < 5 ? '<5' : row.unique_runners;
            }
            cells.set(row.hex_id, {unavailableReason, namingUntil: row.naming_right_until, namingHeld: row.naming_right_held, passes, runners, daily: row.daily_brl, tier: row.tier_label});
        }
        return cells;
    }
    function describeView() {
        if (selectionOnly) {
            status.textContent = '';
            return;
        }
        const partial = !demo && Boolean(activityIssue);
        const unknownPasses = partial && activityPeriod.value !== 'all';
        byId('zone-empty-option').textContent = unknownPasses ? 'Mostrar áreas sem dados de movimento' : 'Mostrar áreas sem passagens';
        byId('zone-key-empty-label').textContent = unknownPasses ? 'Movimento indisponível' : 'Sem passagens';
        if (partial) {
            const metric = unknownPasses ? 'o movimento do período' : 'os corredores únicos';
            if (activityIssue === 'zoom') status.textContent = 'Aproxime o mapa para consultar ' + metric + '.';
            else if (activityIssue === 'busy') status.textContent = 'Disponibilidade consultada. O limite de consultas de movimento foi atingido. Aguarde 1 minuto para tentar novamente.';
            else status.textContent = 'Disponibilidade consultada. O GoRunners não informou ' + metric + ' nesta região.';
            retry.hidden = activityIssue === 'zoom';
            return;
        }
        if (!demo && !visible.size) {
            status.textContent = 'O GoRunners não retornou hexágonos para esta região.';
            return;
        }
        if (showEmpty && !showEmpty.checked && !layers.size) {
            status.textContent = demo ? 'Nenhum trajeto de exemplo nesta região. Use o botão “Usar área de exemplo” para explorar o mapa.' :
                'Nenhuma passagem neste período ou ocupação nas datas da campanha nesta região. Para ver as outras áreas, marque “Mostrar áreas sem passagens”.';
            return;
        }
        status.textContent = demo ? 'Passagens e disponibilidade simuladas para este teste.' : 'Disponibilidade consultada para o período escolhido.';
    }
    function display(cells, requested) {
        visible = cells;
        let removed = 0;
        for (const id of requested) {
            const cell = cells.get(id);
            if (!cell) checked.delete(id);
            else if (selected.has(id) || checked.has(id)) checked.set(id, cell);
            if ((!cell || cell.unavailableReason) && selected.delete(id)) removed++;
            if (cell) paint(id);
        }
        available = true;
        const focus = inspectedId && map.getBounds().contains(h3.cellToLatLng(inspectedId)) && layers.has(inspectedId) ? inspectedId : cellAtCenter();
        inspect(focus);
        describeView();
        if (removed) {
            announce(`${number.format(removed)} hexágono(s) ficaram indisponíveis e saíram da seleção.`);
        }
        updateControls();
        if (removed) hidden.dispatchEvent(new Event('change', {bubbles: true}));
    }
    async function refresh() {
        invalidate();
        if (!selectionOnly && (!start.checkValidity() || !end.checkValidity())) {
            status.textContent = 'Escolha um período válido para consultar os hexágonos.';
            return;
        }
        const version = sequence;
        try {
            const view = viewport();
            if (pricingSelection) publishPricingViewport(view?.bounds);
            if (!view) {
                status.textContent = 'Aproxime o mapa para ver os hexágonos desta região.';
                if (selected.size) showOverview();
                return;
            }
            if (selectionOnly) {
                display(new Map(view.cells.map(id => [id, {}])), view.cells);
                return;
            }
            if (demo) { display(demoCells(view.cells), view.cells); return; }
            status.textContent = 'Consultando disponibilidade no GoRunners…';
            const controller = new AbortController();
            pending = controller;
            const timeout = setTimeout(() => controller.abort(), 28000);
            try {
                const inventoryUrl = new URL(workspaceUrl);
                const query = inventoryUrl.searchParams;
                query.set('inventory', '1');
                query.set('bbox', view.bounds.join(','));
                query.set('starts_on', start.value);
                query.set('ends_on', end.value);
                query.set('activity_period', activityPeriod.value);
                if (activityPeriod.value === 'year') query.set('activity_year', activityYear.value);
                const response = await fetch(inventoryUrl, {credentials: 'same-origin', cache: 'no-store', headers: {Accept: 'application/json'}, signal: controller.signal});
                if (!response.headers.get('content-type')?.includes('application/json')) throw Error('inventory');
                const data = await response.json();
                if (!response.ok) throw Error(response.status === 503 && data?.code === 'history_unavailable' ? 'history_unavailable' : 'inventory');
                if (version === sequence) display(parseInventory(data, view.cells), view.cells);
            } finally { clearTimeout(timeout); if (pending === controller) pending = null; }
        } catch (error) {
            if (version !== sequence) return;
            resetGrid();
            status.textContent = error.message === 'history_unavailable'
                ? 'O GoRunners ainda não confirmou o histórico de passagens desta região.'
                : 'Não foi possível conferir a disponibilidade desta região.';
            retry.hidden = false;
        }
    }
    function datesChanged() {
        const dates = start.value + '/' + end.value;
        if (dates === lastDates) return;
        end.min = start.value && Number.isFinite(start.valueAsNumber) ? addDays(start.value, 1) : today;
        end.max = start.value && Number.isFinite(start.valueAsNumber) ? addDays(start.value, 730) : '';
        if (lastDates) {
            if (selected.size) announce('O período mudou. Conferindo os hexágonos para as novas datas.');
            else announce('');
            previous.length = 0; checked.clear();
        }
        const shortDate = date => date.slice(8, 10) + '/' + date.slice(5, 7);
        byId('zone-period').textContent = start.value && end.value ? shortDate(start.value) + ' – ' + shortDate(end.value) : 'Período';
        byId('zone-quote-error').hidden = true;
        lastDates = dates;
        refresh();
    }
    function activityChanged() {
        activityYear.hidden = activityPeriod.value !== 'year';
        announce('');
        refresh();
    }
    activityPeriod?.addEventListener('change', activityChanged);
    activityYear?.addEventListener('change', activityChanged);
    map.on('movestart', () => {
        if (pricingSelection && pricingViewport) publishPricingViewport();
        invalidate();
    });
    map.on('moveend', () => { clearTimeout(timer); timer = setTimeout(refresh, 160); });
    map.on('click', event => toggle(h3.latLngToCell(event.latlng.lat, event.latlng.lng, resolution)));
    showEmpty?.addEventListener('change', () => {
        emptyLegend.hidden = !showEmpty.checked;
        if (!available) return;
        for (const id of visible.keys()) paint(id);
        inspect(inspectedId);
        announce('');
        describeView();
        updateControls();
    });
    byId('zone-map').addEventListener('keydown', event => {
        if (event.target === byId('zone-map') && (event.key === 'Enter' || event.key === ' ')) {
            event.preventDefault(); toggle(cellAtCenter());
        }
    });
    centerButton.addEventListener('click', () => toggle(cellAtCenter()));
    byId('zone-fit').addEventListener('click', () => frameSelection());
    const filters = byId('zone-filters');
    const filtersToggle = filters?.querySelector('summary');
    const closeFilters = () => { filters.open = false; filtersToggle.focus(); };
    byId('zone-close-filters')?.addEventListener('click', () => {
        const invalid = [start, end].find(field => !field.checkValidity());
        if (invalid) invalid.reportValidity();
        else closeFilters();
    });
    filters?.addEventListener('keydown', event => { if (event.key === 'Escape') closeFilters(); });
    if (filters) document.addEventListener('click', event => { if (filters.open && !filters.contains(event.target)) filters.open = false; });
    byId('zone-undo').addEventListener('click', () => {
        if (!available || !canEditSelection() || !previous.length) return;
        const {added, removed} = previous.pop();
        added.forEach(id => selected.delete(id));
        const limit = selectionLimit();
        removed.forEach(id => {
            if ((selectionOnly || (checked.has(id) && !checked.get(id).unavailableReason)) && selected.size < limit) selected.add(id);
        });
        selectionChanged([...added, ...removed]);
        announce('Última alteração desfeita.');
    });
    byId('zone-clear').addEventListener('click', () => {
        if (!canEditSelection()) return;
        if (selected.size) edit([], [...selected]);
        announce('Seleção limpa.');
    });
    byId('zone-copy').addEventListener('click', async () => {
        try { await navigator.clipboard.writeText([...selected].join('\n')); announce('IDs copiados.'); }
        catch {
            const ids = byId('zone-id-list');
            ids.classList.replace('visually-hidden', 'form-control');
            ids.focus();
            ids.select();
            announce('IDs destacados. Use o comando de copiar do seu dispositivo.');
        }
    });
    byId('zone-review')?.addEventListener('click', () => {
        const next = [...selected].find(id => !checked.has(id) || checked.get(id).unavailableReason);
        if (!next) return;
        const center = h3.cellToLatLng(next);
        map.setView(center, 15, {animate: false});
        refresh();
    });
    retry.addEventListener('click', refresh);
    for (const field of [start, end]) { field?.addEventListener('input', datesChanged); field?.addEventListener('change', datesChanged); }
    if (!demo && !selectionOnly) {
        form.addEventListener('submit', async event => {
            event.preventDefault();
            if (quote.disabled || quotePending || !form.reportValidity()) return;
            const body = new FormData(form);
            body.set('zone_action', 'quote');
            const center = map.getCenter();
            const mapDraft = {scope, ids: [...selected], start: start.value, end: end.value,
                camera: [center.lat, center.lng, map.getZoom()], place: byId('zone-place').value,
                inspected: inspectedId, showEmpty: showEmpty.checked, activityPeriod: activityPeriod.value, activityYear: Number(activityYear.value)};
            const errorBox = byId('zone-quote-error');
            const label = quote.textContent;
            errorBox.hidden = true;
            quotePending = true;
            quote.disabled = true;
            quote.textContent = 'Consultando cotação…';
            form.inert = true;
            form.setAttribute('aria-busy', 'true');
            const controller = new AbortController();
            const timeout = setTimeout(() => controller.abort(), 45000);
            try {
                if (formAction.origin !== location.origin) throw Error('workspace');
                const response = await fetch(formAction, {method: 'POST', body, credentials: 'same-origin', headers: {Accept: 'application/json'}, signal: controller.signal});
                if (!response.headers.get('content-type')?.includes('application/json')) throw Error('response');
                const result = await response.json();
                if (!response.ok || !refFormat.test(result?.reference || '')) {
                    errorBox.textContent = (typeof result?.error === 'string' && result.error) || 'O Business não conseguiu confirmar o preço para esta seleção.';
                    errorBox.hidden = false;
                    return;
                }
                try { history.replaceState({...history.state, goRunnersQuoteMap: mapDraft}, ''); } catch { /* Storage may be disabled. */ }
                try { sessionStorage.setItem(stateKey(scope), JSON.stringify({...mapDraft, reference: result.reference})); } catch { /* Back still restores history.state. */ }
                const detailUrl = new URL(workspaceUrl);
                detailUrl.searchParams.set('ref', result.reference);
                window.location.assign(detailUrl);
            } catch {
                errorBox.textContent = 'Não foi possível confirmar a cotação. Sua seleção foi preservada.';
                errorBox.hidden = false;
            } finally {
                clearTimeout(timeout);
                quotePending = false;
                form.inert = false;
                form.removeAttribute('aria-busy');
                quote.textContent = label;
                updateControls();
                if (!errorBox.hidden) errorBox.focus({preventScroll: true});
            }
        });
        window.addEventListener('pageshow', event => { if (event.persisted) refresh(); });
    }

    function goTo(coordinates, label) {
        map.setView(coordinates, 15, {animate: false});
        byId('zone-search-status').textContent = label;
    }
    window.goRunnersPlaceSearch?.({goTo, h3, places, getCenter: () => map.getCenter()});
    if (demo) {
        const example = byId('demo-example');
        example.disabled = false;
        example.addEventListener('click', () => {
            const location = places[2];
            goTo(location.coordinates, location.label);
            refresh(); // Demo inventory and H3 cells are built locally, synchronously.
            if (!available) { announce('Escolha um período válido para usar a área de exemplo.'); return; }
            const candidates = h3.gridDisk(cellAtCenter(), 3).filter(id => visible.get(id)?.passes > 0 && !visible.get(id).unavailableReason).slice(0, 5);
            if (!candidates.length) { announce('Não foi possível carregar a área de exemplo.'); return; }
            const added = candidates.filter(id => !selected.has(id));
            const removed = [...selected].filter(id => !candidates.includes(id));
            candidates.forEach(id => checked.set(id, visible.get(id)));
            if (added.length || removed.length) edit(added, removed);
            inspect(candidates[0]);
            announce('Área de exemplo selecionada no Parque Ibirapuera, em São Paulo.');
        });
    }
    if (pricingSelection) {
        document.addEventListener('gorunners-pricing:request-viewport', () => {
            document.dispatchEvent(new CustomEvent('gorunners-pricing:viewport', { detail: { bbox: pricingViewport } }));
        });
        document.addEventListener('gorunners-pricing:focus', applyPricingPreset);
    }
    if (selectionOnly) {
        selectionField.addEventListener('change', () => { readSelectionField(); });
        readSelectionField();
        const mapElement = byId('zone-map');
        let sized = false;
        new ResizeObserver(([entry]) => {
            if (!entry.contentRect.width || !entry.contentRect.height) {
                if (pricingSelection && pricingViewport) publishPricingViewport();
                return;
            }
            map.invalidateSize({pan: false});
            if (!sized && selected.size) frameSelection(true);
            sized = true;
            refresh();
        }).observe(mapElement);
    } else {
        datesChanged();
    }
})();
