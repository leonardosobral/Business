// Keep both sections and their deep links usable when JavaScript is disabled.
(() => {
    const workspace = document.querySelector('.rp-events');
    const navigation = workspace?.querySelector('.rp-events-tabs');
    if (!navigation) return;
    const tabs = [...navigation.querySelectorAll('a')];
    const panels = tabs.map(tab => document.getElementById(tab.getAttribute('aria-controls')));
    const initial = workspace.hasAttribute('data-request-default') ? 1 : 0;
    const destinations = new Map([
        ['#eventos-vinculados', 0], ['#primeiro-evento', 0],
        ['#event-request-panel', 1], ['#rp-event-requests', 1]
    ]);

    navigation.setAttribute('role', 'tablist');
    tabs.forEach((tab, index) => {
        tab.setAttribute('role', 'tab');
        panels[index].setAttribute('role', 'tabpanel');
        panels[index].setAttribute('aria-labelledby', tab.id);
        panels[index].tabIndex = 0;
    });

    function show(index) {
        tabs.forEach((tab, i) => {
            tab.tabIndex = i === index ? 0 : -1;
            tab.setAttribute('aria-selected', String(i === index));
            panels[i].hidden = i !== index;
        });
    }
    function restore() {
        show(destinations.get(location.hash) ?? initial);
    }
    restore();
    window.addEventListener('hashchange', restore);

    workspace.addEventListener('click', event => {
        const link = event.target.closest('a');
        if (!link || event.defaultPrevented || event.ctrlKey || event.metaKey ||
            event.shiftKey || event.altKey || event.button !== 0) return;
        const hash = link.getAttribute('href');
        if (!destinations.has(hash)) return;
        event.preventDefault();
        const index = destinations.get(hash);
        show(index);
        if (location.hash !== hash) history.pushState(null, '', hash);
        if (!tabs.includes(link)) {
            const panel = panels[index];
            const target = link.matches('.rp-events-primary') ?
                panel.querySelector('input[name="evento_referencia"]') : null;
            (target || panel).focus({preventScroll: true});
            (target || navigation).scrollIntoView({block: 'nearest'});
        }
    });
    navigation.addEventListener('keydown', event => {
        const index = tabs.indexOf(event.target);
        if (index < 0 || event.altKey || event.metaKey || event.ctrlKey) return;
        let next;
        switch (event.key) {
            case 'Home': next = 0; break;
            case 'End': next = tabs.length - 1; break;
            case 'ArrowRight': next = (index + 1) % tabs.length; break;
            case 'ArrowLeft': next = (index + tabs.length - 1) % tabs.length; break;
            case ' ': next = index; break;
            default: return;
        }
        event.preventDefault();
        tabs[next].focus();
        tabs[next].click();
    });
})();
