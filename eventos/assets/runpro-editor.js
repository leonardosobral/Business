// Server links remain usable without JavaScript. Local sections share the live
// forms so switching between them does not discard unsaved input.
(() => {
    const editor = document.querySelector('.rp-editor');
    if (!editor) return;
    const currentId = new URL(location.href).searchParams.get('id_evento');
    for (const link of editor.querySelectorAll('.rp-event-name')) {
        if (new URL(link.href).searchParams.get('id_evento') !== currentId) continue;
        link.setAttribute('aria-current', 'page');
        link.closest('tr').classList.add('rp-editor-current');
        break;
    }
    const nav = editor.querySelector('.rp-editor-tabs');
    if (!nav) return;
    const links = [...nav.querySelectorAll('[data-editor-panel]')];
    const panel = link => document.getElementById(link.dataset.editorPanel);
    const menu = document.createElement('button');
    menu.className = 'rp-editor-menu';
    menu.type = 'button';
    menu.setAttribute('aria-controls', nav.id);
    menu.setAttribute('aria-expanded', 'false');
    nav.before(menu);
    menu.addEventListener('click', () => {
        menu.setAttribute('aria-expanded', String(menu.getAttribute('aria-expanded') !== 'true'));
    });

    function select(link) {
        for (const item of links) {
            const selected = item === link;
            if (selected) item.setAttribute('aria-current', 'page');
            else item.removeAttribute('aria-current');
            const section = panel(item);
            if (!section) continue;
            section.tabIndex = 0;
            section.classList.toggle('show', selected);
            section.classList.toggle('active', selected);
        }
        menu.textContent = 'Seção · ' + link.textContent.trim();
        menu.setAttribute('aria-expanded', 'false');
    }

    function fragmentLink() {
        const id = location.hash.slice(1);
        return links.find(link => link.dataset.editorPanel === id && panel(link));
    }
    select(fragmentLink() || links.find(link => link.hasAttribute('aria-current')) || links[0]);
    window.addEventListener('hashchange', () => {
        const link = fragmentLink();
        if (link) select(link);
    });
    for (const link of links) {
        link.addEventListener('click', event => {
            // Conversions are fetched by the server and may not exist yet.
            if (!panel(link) || event.defaultPrevented || event.button !== 0 ||
                event.metaKey || event.ctrlKey || event.altKey || event.shiftKey) return;
            event.preventDefault();
            select(link);
            // Keep filters and location selectors while changing the active
            // section for reloads and forms that POST to the current URL.
            const url = new URL(location.href);
            url.searchParams.set('sessao', new URL(link.href).searchParams.get('sessao'));
            url.hash = '';
            history.replaceState(history.state, '', url);
            if (menu.getClientRects().length) menu.focus();
        });
    }
    nav.addEventListener('keydown', event => {
        const index = links.indexOf(event.target);
        if (index < 0 || event.altKey || event.metaKey || event.ctrlKey) return;
        switch (event.key) {
            case 'ArrowLeft': links[(index + links.length - 1) % links.length].focus(); break;
            case 'ArrowRight': links[(index + 1) % links.length].focus(); break;
            case 'Home': links[0].focus(); break;
            case 'End': links[links.length - 1].focus(); break;
            case ' ': links[index].click(); break;
            case 'Escape':
                if (!menu.getClientRects().length) return;
                menu.setAttribute('aria-expanded', 'false');
                menu.focus();
                break;
            default: return;
        }
        event.preventDefault();
    });
})();
