(() => {
    const form = document.getElementById('pricing-preview');
    if (!form) return;

    const product = document.getElementById('pricing-product');
    const territories = form.querySelector('[data-pricing-territories]');
    const targets = form.querySelector('[data-pricing-targets]');
    const hexes = document.getElementById('pricing-hex-ids');
    const count = document.getElementById('pricing-target-count');

    function showOptions() {
        territories.hidden = product.value === 'sponsored_competition';
        targets.hidden = product.value !== 'sponsored_challenge';
        hexes.disabled = territories.hidden;
        count.disabled = targets.hidden;
    }

    product.addEventListener('change', showOptions);
    hexes.addEventListener('input', () => {
        if (!count.disabled && hexes.value.trim()) count.value = '';
    });
    count.addEventListener('input', () => {
        if (!count.value.trim() || !hexes.value.trim()) return;
        hexes.value = '';
        hexes.dispatchEvent(new Event('change', { bubbles: true }));
    });
    showOptions();

    const presets = document.getElementById('pricing-presets');
    if (!presets) return;

    const firstDay = document.getElementById('pricing-start');
    const lastDay = document.getElementById('pricing-end');
    const low = document.getElementById('pricing-preset-low');
    const mixed = document.getElementById('pricing-preset-mixed');
    const viewportHint = document.getElementById('pricing-viewport-hint');
    const feedback = document.getElementById('pricing-preset-feedback');
    const zonePanel = document.getElementById('pricing-zone-presets');
    const zoneSearch = document.getElementById('pricing-zone-search');
    const zoneFind = document.getElementById('pricing-zone-find');
    const zoneList = document.getElementById('pricing-zone-list');
    const zoneUse = document.getElementById('pricing-zone-use');
    const zoneMore = document.getElementById('pricing-zone-more');
    const zoneFeedback = document.getElementById('pricing-zone-feedback');

    const errors = {
        invalid_input: 'Confira os filtros da seleção automática.',
        invalid_period: 'Confira as datas de início e término da simulação.',
        days_out_of_range: 'O período informado está fora dos limites deste produto.',
        bbox_too_large: 'Aproxime o mapa para escolher áreas por faixa de tráfego.',
        too_many_hexes: 'Esta zona tem mais de 96 áreas. Use o mapa para selecionar parte dela.',
        no_hexes: 'Esta zona não tem áreas cadastradas.',
        invalid_zone_geometry: 'A área cadastrada desta zona está indisponível. Selecione as áreas no mapa.',
        not_found: 'A zona selecionada não está mais disponível. Busque novamente.',
        forbidden: 'A seleção automática está disponível no contexto global do Business.',
        insufficient_scope: 'A integração não tem acesso a esta seleção de áreas.',
        login: 'A sessão expirou. Atualize a página para continuar.',
        unavailable: 'Não foi possível consultar as áreas do GoRunners. Tente novamente.'
    };
    const areaCount = new Intl.NumberFormat('pt-BR');
    const maxAreas = 96;
    let bbox = '';
    let selectionRequest;
    let catalogRequest;
    let loadedQuery = '';
    let zones = [];
    let nextZone = null;
    let zonesLoaded = false;

    function validPeriod() {
        return firstDay.value && lastDay.value && lastDay.value > firstDay.value;
    }

    function canUseZone(zone) {
        return zone && zone.cell_count > 0 && zone.cell_count <= maxAreas
            && (product.value !== 'naming_right' || zone.cell_count === 1);
    }

    function updateControls() {
        low.disabled = mixed.disabled = !bbox || !validPeriod() || Boolean(selectionRequest);
        viewportHint.textContent = !bbox ? 'Aproxime o mapa para escolher áreas por faixa de tráfego.'
            : (!validPeriod() ? errors.invalid_period : 'A seleção por faixa usa a região visível e o período informado.');
        zoneList.disabled = Boolean(catalogRequest) || !zones.length;
        zoneUse.disabled = Boolean(selectionRequest) || zoneList.disabled
            || !canUseZone(zones.find(zone => String(zone.id) === zoneList.value));
        zoneMore.hidden = !nextZone;
        zoneMore.disabled = Boolean(catalogRequest);
    }

    function renderZoneOptions() {
        const current = zoneList.value;
        const options = zones.map(zone => {
            const size = zone.cell_count === 1 ? '1 área' : `${areaCount.format(zone.cell_count)} áreas`;
            const reason = !zone.cell_count ? ' · Sem áreas'
                : zone.cell_count > maxAreas ? ' · Acima do limite de 96'
                : product.value === 'naming_right' && zone.cell_count !== 1 ? ' · Selecione uma área no mapa' : '';
            const option = new Option(`${zone.name} (${size})${reason}`, String(zone.id));
            option.disabled = !canUseZone(zone);
            return option;
        });
        zoneList.replaceChildren(new Option('Selecione uma zona', ''), ...options);
        if (options.some(option => option.value === current && !option.disabled)) zoneList.value = current;
        updateControls();
    }

    async function fetchPreset(params, signal) {
        const response = await fetch(`${presets.dataset.endpoint}?${new URLSearchParams(params)}`, {
            method: 'GET', credentials: 'same-origin', cache: 'no-store', signal,
            headers: {Accept: 'application/json'}
        });
        if (response.redirected) throw new Error('login');
        const data = await response.json();
        if (!response.ok) throw new Error(Object.hasOwn(errors, data?.error) ? data.error : 'unavailable');
        return data;
    }

    async function loadZones(more = false) {
        if (more && !nextZone) return;
        if (selectionRequest?.target === 'zone') cancelSelection();
        catalogRequest?.abort();
        const current = new AbortController();
        catalogRequest = current;
        const q = more ? loadedQuery : zoneSearch.value.trim();
        const params = {target: 'zones'};
        if (q) params.q = q;
        if (more) params.before_id = nextZone;
        if (!more) {
            zones = [];
            nextZone = null;
            renderZoneOptions();
        }
        zoneFeedback.textContent = 'Carregando zonas…';
        updateControls();
        try {
            const data = await fetchPreset(params, current.signal);
            if (catalogRequest !== current) return;
            if (!Array.isArray(data?.zones)) throw new Error('unavailable');
            zones = [...zones, ...data.zones];
            nextZone = data.next_before_id || null;
            loadedQuery = q;
            zonesLoaded = true;
            zoneFeedback.textContent = zones.length ? '' : 'Nenhuma zona encontrada.';
            renderZoneOptions();
        } catch (error) {
            if (catalogRequest === current) zoneFeedback.textContent = errors[error.message] || errors.unavailable;
        } finally {
            if (catalogRequest === current) catalogRequest = null;
            updateControls();
        }
    }

    function cancelSelection() {
        if (!selectionRequest) return;
        selectionRequest.controller.abort();
        selectionRequest = null;
        feedback.textContent = '';
        updateControls();
    }

    async function selectPreset(params) {
        cancelSelection();
        const current = {controller: new AbortController(), target: params.target};
        selectionRequest = current;
        feedback.textContent = 'Buscando áreas…';
        updateControls();
        try {
            const data = await fetchPreset(params, current.controller.signal);
            if (selectionRequest !== current) return;
            const ids = data?.hex_ids;
            const limit = product.value === 'naming_right' ? 1 : maxAreas;
            if (!Array.isArray(ids) || ids.length > limit || ids.some(id => typeof id !== 'string' || !/^89[0-9a-f]{13}$/.test(id))) {
                throw new Error(ids?.length > 1 && product.value === 'naming_right' ? 'single' : 'unavailable');
            }
            if (!ids.length) {
                feedback.textContent = 'Nenhuma área disponível para esta faixa na região e no período selecionados.';
                return;
            }
            selectionRequest = null;
            const focus = new CustomEvent('gorunners-pricing:focus', {detail: {ids}, cancelable: true});
            if (document.dispatchEvent(focus)) {
                hexes.value = ids.join('\n');
                hexes.dispatchEvent(new Event('input', {bubbles: true}));
                hexes.dispatchEvent(new Event('change', {bubbles: true}));
            }
            feedback.textContent = ids.length === 1 ? '1 área selecionada.' : `${areaCount.format(ids.length)} áreas selecionadas.`;
        } catch (error) {
            if (selectionRequest === current) {
                feedback.textContent = error.message === 'single' ? 'Para direito de nome, selecione uma área.'
                    : (errors[error.message] || errors.unavailable);
            }
        } finally {
            if (selectionRequest === current) selectionRequest = null;
            updateControls();
        }
    }

    function chooseTraffic(mode) {
        if (!bbox || !validPeriod()) return;
        return selectPreset({target: 'areas', mode, bbox, product: product.value, starts_on: firstDay.value, ends_on: lastDay.value});
    }

    document.addEventListener('gorunners-pricing:viewport', event => {
        const incoming = typeof event.detail?.bbox === 'string' ? event.detail.bbox : '';
        if (incoming !== bbox && selectionRequest?.target === 'areas') cancelSelection();
        bbox = incoming;
        updateControls();
    });
    product.addEventListener('change', () => {
        cancelSelection();
        feedback.textContent = '';
        renderZoneOptions();
    });
    for (const field of [firstDay, lastDay]) field.addEventListener('change', () => {
        cancelSelection();
        updateControls();
    });
    for (const field of [hexes, count]) field.addEventListener('input', cancelSelection);
    low.addEventListener('click', () => chooseTraffic('low'));
    mixed.addEventListener('click', () => chooseTraffic('mixed'));
    zonePanel.addEventListener('toggle', () => {
        if (zonePanel.open && !zonesLoaded && !catalogRequest) loadZones();
    });
    zoneFind.addEventListener('click', () => loadZones());
    zoneSearch.addEventListener('keydown', event => {
        if (event.key !== 'Enter') return;
        event.preventDefault();
        loadZones();
    });
    zoneMore.addEventListener('click', () => loadZones(true));
    zoneList.addEventListener('change', () => {
        cancelSelection();
        updateControls();
    });
    zoneUse.addEventListener('click', () => {
        if (zoneList.value && !zoneUse.disabled) selectPreset({target: 'zone', id: zoneList.value});
    });
    presets.hidden = false;
    updateControls();
    document.dispatchEvent(new Event('gorunners-pricing:request-viewport'));
})();
