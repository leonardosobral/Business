(() => {
    'use strict';
    const get = id => document.getElementById('rt-' + id);
    const form = get('filters');
    const compact = window.matchMedia('(max-width: 720px)');
    const options = get('options');
    options.open = !compact.matches;
    compact.addEventListener('change', () => { options.open = !compact.matches; });
    const table = get('table');
    const body = table.tBodies[0];
    const metrics = ['total', 'runtv', 'pacote', 'recentes'];
    const filters = () => new URLSearchParams(new FormData(form));
    const numbers = new Intl.NumberFormat('pt-BR');
    const clock = new Intl.DateTimeFormat('pt-BR', { timeStyle: 'short' });
    let applied = filters();
    let page = 1;
    let pending;
    let expired = false;

    function contactLink(cell, label, href, icon) {
        if (!label) return;
        const link = document.createElement(href ? 'a' : 'div');
        if (href) {
            link.href = href;
            if (href.startsWith('https:')) {
                link.target = '_blank';
                link.rel = 'noopener noreferrer';
                link.setAttribute('aria-label', 'Abrir WhatsApp de ' + label);
            }
            const glyph = document.createElement('i');
            glyph.className = icon + ' fa-fw';
            glyph.setAttribute('aria-hidden', 'true');
            link.append(glyph);
        }
        link.append(label);
        cell.append(link);
    }

    const sending = {
        pendente: ['Envio pendente', 'wait'],
        aceito: ['Aceito pelo provedor', ''],
        enviado: ['Enviado', ''],
        falha: ['Falha no envio', 'error'],
        incerto: ['Envio sem confirmação', 'wait']
    };
    const delivery = {
        pendente: ['Entrega pendente', 'wait'],
        entregue: ['Entregue', 'ok'],
        adiada: ['Entrega adiada', 'wait'],
        devolvida: ['Devolvido', 'error'],
        bloqueada: ['Bloqueado', 'error'],
        invalida: ['Endereço inválido', 'error'],
        falha: ['Falha na entrega', 'error'],
        sem_confirmacao: ['Entrega sem confirmação', 'wait']
    };

    function mailStatus(labels, status, date) {
        const span = document.createElement('span');
        const [label, tone] = Object.hasOwn(labels, status) ? labels[status] : ['Sem histórico', ''];
        span.className = 'rt-mail-status';
        span.dataset.tone = tone;
        span.textContent = label;
        if (date) {
            const stamp = document.createElement('small');
            stamp.textContent = date;
            span.append(stamp);
        }
        return span;
    }

    function recipient(name, mail) {
        const group = document.createElement('div');
        group.className = 'rt-recipient';
        const title = document.createElement('strong');
        title.textContent = name;
        group.append(title);
        if (!mail) {
            group.append('Sem histórico');
        } else {
            group.append(mailStatus(sending, mail.envio, mail.enviado_em));
            if (mail.envio === 'falha') group.append('Entrega não se aplica');
            else group.append(mailStatus(delivery, mail.entrega, mail.entrega_em));
        }
        return group;
    }

    function renderRow(item) {
        const row = document.createElement('tr');
        function cell(value) {
            const td = row.insertCell();
            td.dataset.label = table.tHead.rows[0].cells[td.cellIndex].textContent;
            if (value !== undefined) td.textContent = value || '—';
            return td;
        }
        const [day, time] = item.recebido.split(' ');
        const receipt = cell(day);
        const hour = document.createElement('small');
        hour.textContent = time;
        receipt.append(hour);

        const pack = item.produto === 'pacote';
        const tag = document.createElement('span');
        tag.className = pack ? 'rt-product rt-package' : 'rt-product';
        tag.textContent = pack ? 'Pacote RunTV' : 'RunTV';
        cell().append(tag);
        cell(item.evento);
        cell(item.prevista);
        const contact = cell(item.nome);
        const phone = (item.telefone || '').replace(/[ ().-]/g, '');
        const digits = phone.startsWith('+') ? phone.slice(1) : (/^\d{10,11}$/.test(phone) ? '55' + phone : phone);
        const whatsapp = /^[1-9]\d{7,14}$/.test(digits) ? 'https://wa.me/' + digits : '';
        const mail = /^[^@,;\s]+@[^@,;\s]+\.[^@,;\s]+$/.test(item.email || '')
            ? 'mailto:' + encodeURIComponent(item.email).replace('%40', '@') : '';
        contactLink(contact, item.telefone, whatsapp, 'fa-brands fa-whatsapp');
        contactLink(contact, item.email, mail, 'fa-solid fa-envelope');
        cell().append(recipient('Comercial do RunnerHub', item.comercial), recipient('Organizador', item.organizador));
        return row;
    }

    function show(data) {
        page = data.pagina;
        for (const key of metrics) get(key).textContent = numbers.format(data[key]);
        body.replaceChildren(...data.pedidos.map(renderRow));
        table.hidden = data.total === 0;
        get('message').hidden = !table.hidden;
        get('message').textContent = filterCount()
            ? 'Nenhum pedido encontrado. Tente outro período ou limpe os filtros.'
            : 'Ainda não há pedidos de orçamento do RunTV.';
        get('pager').hidden = data.paginas < 2;
        get('prev').disabled = page <= 1;
        get('next').disabled = page >= data.paginas;
        get('page').textContent = 'Página ' + page + ' de ' + data.paginas;
        const count = data.total === 1 ? '1 pedido' : numbers.format(data.total) + ' pedidos';
        get('status').textContent = count + ' · Atualizado às ' + clock.format(new Date());
    }

    function clearResults() {
        body.replaceChildren();
        table.hidden = get('pager').hidden = get('message').hidden = true;
        for (const key of metrics) get(key).textContent = '—';
    }

    async function load(target, mode = 'refresh') {
        if (expired) return;
        pending?.abort();
        const controller = pending = new AbortController();
        const timeout = setTimeout(() => controller.abort(), 25000);
        const params = new URLSearchParams(applied);
        params.set('pagina', target);
        get('results').setAttribute('aria-busy', 'true');
        get('refresh').disabled = true;
        if (mode !== 'auto') get('status').textContent = 'Consultando pedidos…';
        try {
            const response = await fetch('/portal/runtv/report.cfm', {
                method: 'POST', body: params, credentials: 'same-origin', cache: 'no-store',
                headers: { Accept: 'application/json' }, signal: controller.signal
            });
            if (pending !== controller) return;
            expired = response.redirected || [401, 403].includes(response.status)
                || (response.ok && !response.headers.get('content-type')?.includes('application/json'));
            if (expired || !response.ok) throw new Error(response.status === 400 ? 'filters' : 'unavailable');
            const data = await response.json();
            if (pending !== controller) return;
            if (!data.ok || !Array.isArray(data.pedidos)) throw new Error('unavailable');
            show(data);
            if (mode === 'page') get('list-title').focus();
        } catch (error) {
            if (pending !== controller) return;
            clearResults();
            get('status').textContent = 'Consulta interrompida';
            get('message').hidden = false;
            get('message').textContent = expired ? 'Acesso indisponível. Recarregue a página e confira sua sessão.'
                : error.message === 'filters' ? 'Confira os filtros e tente novamente.'
                : 'Não foi possível carregar os pedidos. Clique em Atualizar para tentar de novo.';
            if (expired) {
                form.reset();
                get('auto').checked = false;
                get('refresh').textContent = 'Recarregar';
            }
        } finally {
            clearTimeout(timeout);
            if (pending === controller) {
                pending = null;
                get('refresh').disabled = false;
                get('results').setAttribute('aria-busy', 'false');
            }
        }
    }

    const { de, ate } = form.elements;
    function checkPeriod() {
        ate.setCustomValidity(de.value && ate.value && de.value > ate.value
            ? 'A data final deve ser igual ou posterior à inicial.' : '');
    }
    form.addEventListener('input', checkPeriod);
    function filterCount() {
        return [...applied].filter(([key, value]) => key === 'produto' ? value !== 'todos' : value).length;
    }
    function applyFilters() {
        if (expired) return;
        applied = filters();
        get('count').textContent = filterCount() ? ' (' + filterCount() + ')' : '';
        if (compact.matches) {
            options.open = false;
            options.querySelector('summary').focus();
        }
        page = 1;
        clearResults();
        load(page);
    }
    form.addEventListener('submit', event => {
        event.preventDefault();
        if (form.reportValidity()) applyFilters();
    });
    get('clear').addEventListener('click', () => {
        form.reset();
        ate.setCustomValidity('');
        applyFilters();
    });
    get('refresh').addEventListener('click', () => expired ? location.reload() : load(page));
    get('prev').addEventListener('click', () => load(page - 1, 'page'));
    get('next').addEventListener('click', () => load(page + 1, 'page'));
    function monitor() {
        if (!document.hidden && !pending && get('auto').checked && !body.contains(document.activeElement)
            && !window.getSelection()?.toString()) load(page, 'auto');
    }
    setInterval(monitor, 60000);
    document.addEventListener('visibilitychange', monitor);
    window.addEventListener('pageshow', event => {
        if (event.persisted) { clearResults(); load(page); }
    });
    load(page);
})();
