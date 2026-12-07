(() => {
    const root = document.querySelector('.rp-insc');
    if (!root) return;

    const eventPicker = root.querySelector('#inscricoes-evento');
    eventPicker.addEventListener('change', () => {
        const active = root.querySelector('[role="tab"][aria-selected="true"]');
        if (active && active.hash !== '#ex1-pills-1') eventPicker.form.action = '/inscricoes/' + active.hash;
        eventPicker.form.submit();
    });
    root.querySelector('#insc-filter-help').hidden = false;
    eventPicker.form.querySelector('button').hidden = true;

    const nav = root.querySelector('.rp-insc-tabs');
    if (!nav) return;
    const tabs = [...nav.querySelectorAll('a')];
    const panels = tabs.map(tab => document.getElementById(tab.getAttribute('aria-controls')));
    const search = root.querySelector('#rp-insc-search');
    function normalize(text) {
        return text.toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g, '').trim();
    }
    function filter() {
        const report = panels.find(panel => !panel.hidden);
        const rows = [...report.querySelectorAll('[data-insc-coupon]')];
        if (!rows.length) return;
        const term = normalize(search.value);
        let count = 0;
        for (const row of rows) {
            row.hidden = !normalize(row.querySelector('th span').textContent).includes(term);
            const editor = row.nextElementSibling;
            if (editor?.matches('.rp-insc-edit')) editor.hidden = row.hidden;
            if (!row.hidden) count++;
        }
        report.querySelector('.rp-insc-scroll').hidden = !count;
        report.querySelector('.rp-insc-matches').textContent = !term ? '' :
            count ? count + ' de ' + rows.length + ' cupons' : 'Nenhum cupom encontrado. Tente outro nome.';
    }
    function show() {
        const index = Math.max(0, tabs.findIndex(tab => tab.hash === location.hash));
        tabs.forEach((tab, i) => {
            tab.tabIndex = i === index ? 0 : -1;
            tab.setAttribute('aria-selected', String(i === index));
            panels[i].hidden = i !== index;
        });
        filter();
    }
    nav.setAttribute('role', 'tablist');
    tabs.forEach((tab, i) => {
        tab.setAttribute('role', 'tab');
        panels[i].setAttribute('role', 'tabpanel');
        panels[i].tabIndex = 0;
        panels[i].querySelector('h3').hidden = true;
        tab.addEventListener('click', event => {
            if (event.ctrlKey || event.metaKey || event.shiftKey || event.altKey) return;
            event.preventDefault();
            if (location.hash !== tab.hash) history.pushState(null, '', tab.hash);
            show();
        });
        tab.addEventListener('keydown', event => {
            if (event.altKey || event.metaKey || event.ctrlKey) return;
            const offsets = { Home: 0, End: tabs.length - 1, ArrowLeft: (i + tabs.length - 1) % tabs.length,
                ArrowRight: (i + 1) % tabs.length, ' ': i };
            if (!(event.key in offsets)) return;
            event.preventDefault();
            const target = tabs[offsets[event.key]];
            target.focus();
            target.click();
        });
    });
    search.parentElement.hidden = false;
    search.addEventListener('input', filter);
    window.addEventListener('hashchange', show);
    window.addEventListener('pageshow', show);
    show();
})();
