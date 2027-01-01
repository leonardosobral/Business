(function () {
    'use strict';

    const root = document.getElementById('rr-recap');
    if (!root) return;
    const el = name => root.querySelector('#recap-' + name);
    const form = el('filters');
    const fields = form.elements;
    const results = el('results');
    const tabs = Array.from(root.querySelectorAll('[role="tab"]'));
    const query = new URLSearchParams(location.search);
    const zone = 'America/Sao_Paulo';
    const date = new Intl.DateTimeFormat('sv-SE', {timeZone: zone});
    const clock = new Intl.DateTimeFormat('pt-BR', {timeZone: zone, timeStyle: 'short'});
    const count = new Intl.NumberFormat('pt-BR');
    const percent = new Intl.NumberFormat('pt-BR', {style: 'percent', maximumFractionDigits: 1});
    const formatDay = day => day.split('-').reverse().join('/');
    const rate = (n, base) => base > 0 ? percent.format(n / base) : '—';
    const scale = (n, base) => (base > 0 ? Math.min(n * 100 / base, 100) : 0) + '%';
    const item = (tag, text) => {
        const node = document.createElement(tag);
        if (text !== undefined) node.textContent = text;
        return node;
    };
    let activeRequest;

    function selectTab(name) {
        for (const tab of tabs) {
            const active = tab.dataset.tab === name;
            tab.setAttribute('aria-selected', String(active));
            tab.tabIndex = active ? 0 : -1;
            el(tab.dataset.tab).hidden = !active;
        }
        query.set('aba', name);
        history.replaceState(null, '', '?' + query);
    }

    tabs.forEach((tab, i) => {
        tab.addEventListener('click', () => selectTab(tab.dataset.tab));
        tab.addEventListener('keydown', event => {
            const offsets = {ArrowLeft: i - 1, ArrowRight: i + 1, Home: 0, End: tabs.length - 1};
            if (!Object.hasOwn(offsets, event.key)) return;
            event.preventDefault();
            const next = tabs[(offsets[event.key] + tabs.length) % tabs.length];
            selectTab(next.dataset.tab);
            next.focus();
        });
    });

    function renderStages(row) {
        const stages = [
            ['Abertura do modal', row.opened],
            ['Prévia carregada', row.previews],
            ['Vídeo pronto', row.ready],
            ['Download ou compartilhamento acionado', row.converted]
        ];
        el('stages').replaceChildren(...stages.map(([name, value]) => {
            const line = item('li');
            const track = item('div');
            const bar = item('span');
            bar.style.width = scale(value, row.opened);
            track.append(bar);
            line.append(item('span', name), item('strong', count.format(value)), item('span', rate(value, row.opened)), track);
            return line;
        }));
    }

    // As colunas de contagens recebem a chave. As demais têm uma função de apresentação.
    function table(target, title, columns, rows, emptyMessage) {
        const region = el(target);
        if (!rows.length) {
            region.replaceChildren(item('p', emptyMessage));
            return;
        }
        const wrapper = item('div');
        wrapper.className = 'recap-scroll';
        wrapper.tabIndex = 0;
        wrapper.setAttribute('role', 'region');
        wrapper.setAttribute('aria-label', title);
        const grid = item('table');
        grid.setAttribute('aria-label', title);
        const header = grid.createTHead().insertRow();
        columns.forEach(([label]) => {
            const th = item('th', label);
            th.scope = 'col';
            header.append(th);
        });
        const body = grid.createTBody();
        for (const row of rows) {
            const tr = body.insertRow();
            columns.forEach(([, key], i) => {
                const value = typeof key === 'function' ? key(row) : count.format(row[key]);
                const cell = item(i === 0 ? 'th' : 'td', value);
                if (i === 0) cell.scope = 'row';
                tr.append(cell);
            });
        }
        wrapper.append(grid);
        region.replaceChildren(wrapper);
    }

    function renderEvolution(days) {
        const peak = Math.max(0, ...days.map(row => row.opened));
        const plot = item('div');
        const dates = item('div');
        for (const [i, row] of days.entries()) {
            const label = formatDay(row.day);
            const column = item('div');
            const opened = item('span');
            const converted = item('span');
            opened.style.height = scale(row.opened, peak);
            converted.style.height = scale(row.converted, peak);
            column.title = label + ' · Aberturas ' + count.format(row.opened) + ' · Conversões ' + count.format(row.converted);
            column.append(opened, converted);
            plot.append(column);
            if (i === 0 || i === days.length - 1 || (days.length > 4 && i === Math.floor(days.length / 2))) {
                dates.append(item('span', label));
            }
        }
        el('chart').replaceChildren(plot, dates);
    }

    const stages = {preview_error: 'Prévia', generate_error: 'Geração', share_error: 'Compartilhamento'};
    const reasons = {
        load: 'Carregamento', session: 'Sessão', timeout: 'Tempo esgotado', unsupported: 'Recurso incompatível',
        audio: 'Áudio', encode: 'Codificação', incomplete: 'Vídeo incompleto', finalize: 'Finalização',
        share: 'Compartilhamento', other: 'Outro motivo'
    };
    const devices = {MOBILE: 'Celular', DESKTOP: 'Computador', TABLET: 'Tablet', UNKNOWN: 'Desconhecido'};
    const systems = {android: 'Android', ios: 'iOS', windows: 'Windows', macos: 'macOS', linux: 'Linux'};
    const browsers = {
        chrome: 'Chrome', safari: 'Safari', firefox: 'Firefox', edge: 'Edge', opera: 'Opera',
        samsung: 'Samsung Internet', instagram: 'Instagram', facebook: 'Facebook'
    };
    const errorTotal = row => row.previewerror + row.failed + row.shareerror;

    function renderReport(data) {
        const row = data.summary;
        root.querySelectorAll('[data-count]').forEach(node => {
            node.textContent = count.format(row[node.dataset.count]);
        });
        root.querySelectorAll('[data-rate]').forEach(node => {
            const [key, base] = node.dataset.rate.split('/');
            node.textContent = rate(row[key], row[base]);
        });
        el('both').textContent = count.format(row.downloaded + row.shared - row.converted);
        renderStages(row);
        const conversion = [
            ['Atletas', 'athletes'], ['Aberturas', 'opened'], ['Iniciaram geração', 'started'],
            ['Geraram vídeo', 'completed'], ['Usaram cache', 'cached'], ['Vídeo pronto', 'ready'],
            ['Baixar', 'downloaded'], ['Compartilhar', 'shared'], ['Conversões', 'converted'],
            ['Conversão', r => rate(r.converted, r.opened)]
        ];
        table('badges', 'Aberturas por selo', [
            ['Selo', r => r.badge === 'com' ? 'Com selo' : 'Sem selo'], ...conversion
        ], data.badges, 'Sem registros de selo neste período.');
        renderEvolution(data.daily);
        table('days', 'Aberturas por dia', [
            ['Dia', r => formatDay(r.day)], ...conversion
        ], data.daily.slice().reverse(), 'Sem registros diários neste período.');
        table('errors', 'Erros por etapa e motivo', [
            ['Etapa', r => stages[r.kind] || 'Outra'], ['Motivo', r => reasons[r.reason] || 'Outro motivo'], ['Total', 'total']
        ], data.errors.slice().sort((a, b) => b.total - a.total), 'Nenhum erro registrado no período.');
        table('devices', 'Erros por dispositivo, navegador e sistema', [
            ['Dispositivo', r => devices[r.device] || 'Desconhecido'], ['Navegador', r => browsers[r.browser] || 'Outro'],
            ['Sistema', r => systems[r.os] || 'Outro'], ['Aberturas', 'opened'], ['Tentativas', 'attempts'],
            ['Sucesso', r => rate(r.success, r.attempts)], ['Erro na prévia', 'previewerror'],
            ['Erro na geração', 'failed'], ['Erro ao compartilhar', 'shareerror']
        ], data.devices.slice().sort((a, b) => errorTotal(b) - errorTotal(a) || b.opened - a.opened),
        'Nenhum dispositivo registrado no período.');
    }

    function setFilters(values) {
        for (const name of ['de', 'ate', 'ano', 'selo', 'ambiente']) fields[name].value = values[name];
        fields.internos.checked = String(values.internos) === '1';
        fields.de.max = fields.ate.max = values.hoje;
    }

    function message(text, isError = false) {
        el('status').textContent = text;
        el('status').classList.toggle('recap-warning', isError);
    }

    async function refresh() {
        if (activeRequest) activeRequest.abort();
        const controller = new AbortController();
        activeRequest = controller;
        results.hidden = true;
        el('updated').textContent = '';
        const span = (fields.ate.valueAsNumber - fields.de.valueAsNumber) / 86400000;
        if (!form.checkValidity() || span < 0 || span >= 90) {
            message('Revise os filtros. Selecione de 1 a 90 dias, incluindo a data inicial e a final, até hoje.', true);
            results.setAttribute('aria-busy', 'false');
            return;
        }
        const params = new URLSearchParams(new FormData(form));
        params.set('internos', fields.internos.checked ? '1' : '0');
        results.setAttribute('aria-busy', 'true');
        message('Consultando o funil…');
        try {
            const response = await fetch('report.cfm?' + params, {
                credentials: 'same-origin', cache: 'no-store', signal: controller.signal, headers: {Accept: 'application/json'}
            });
            if (response.redirected || response.status === 401 || response.status === 403) {
                message('A consulta requer acesso administrativo. Entre novamente no Business e atualize a página.', true);
                return;
            }
            if (!response.ok) throw new Error();
            const data = await response.json();
            if (controller.signal.aborted) return;
            if (!data.ok || !Number.isFinite(data.summary.opened)) throw new Error();
            const filters = data.filters;
            setFilters(filters);
            for (const key of params.keys()) query.set(key, filters[key]);
            history.replaceState(null, '', '?' + query);
            const origin = fields.ambiente.selectedOptions[0].textContent + (fields.internos.checked ? ' com internos' : ' sem internos');
            const period = origin + ' · ' + formatDay(filters.de) + ' a ' + formatDay(filters.ate) + ' · Horário de Brasília';
            el('updated').textContent = 'Atualizado às ' + clock.format(new Date()) + ' · Brasília';
            if (!data.summary.opened) {
                message(period + ' · Nenhuma abertura registrada com estes filtros. Experimente outro período ou ambiente.');
                return;
            }
            renderReport(data);
            message(period + (data.firstday ? ' · Primeira abertura neste período em ' + formatDay(data.firstday) : ''));
            results.hidden = false;
        } catch (error) {
            if (!controller.signal.aborted) message('Não foi possível consultar o funil. Confira os filtros e tente novamente.', true);
        } finally {
            if (controller === activeRequest) results.setAttribute('aria-busy', 'false');
        }
    }

    const today = date.format(new Date());
    const start = new Date(today + 'T00:00:00Z');
    start.setUTCDate(start.getUTCDate() - 29);
    const year = Number(today.slice(0, 4));
    for (let i = year; i >= 2026; i--) fields.ano.add(new Option(i, i));
    const environment = query.get('ambiente') || 'prod';
    setFilters({
        hoje: today, de: query.get('de') || start.toISOString().slice(0, 10), ate: query.get('ate') || today,
        ano: query.get('ano') || '2026', selo: query.get('selo') || 'todos', ambiente: environment,
        internos: query.get('internos') ?? (environment === 'dev' ? '1' : '0')
    });
    fields.ambiente.addEventListener('change', () => {
        fields.internos.checked = fields.ambiente.value === 'dev';
    });
    form.addEventListener('submit', event => {
        event.preventDefault();
        refresh();
    });
    selectTab(tabs.some(tab => tab.dataset.tab === query.get('aba')) ? query.get('aba') : 'funil');
    refresh();
})();
