/* One preference per Business host. No dependency on MDB, an account or the footer. */
(() => {
    'use strict';
    const root = document.documentElement;
    const key = 'rr_business_theme';
    if (root.hasAttribute('data-business-theme-ready')) return;
    root.setAttribute('data-business-theme-ready', '');

    function read() {
        try {
            const pair = document.cookie.split(';').find(s => s.trim().startsWith(key + '='));
            return pair?.trim() === key + '=dark' ? 'dark' : 'light';
        } catch {
            return null;
        }
    }

    // Standalone static documents also resolve the theme before rendering.
    let theme = read() || (root.dataset.mdbTheme === 'dark' ? 'dark' : 'light');
    root.dataset.mdbTheme = theme;
    let channel;
    let profileSwitch;
    let temporary = false;
    function sync(group) {
        for (const option of group.querySelectorAll('[data-business-mode]')) {
            const active = option.dataset.businessMode === theme;
            option.setAttribute('aria-checked', String(active));
            option.tabIndex = active ? 0 : -1;
        }
    }

    function apply(next) {
        const previous = theme;
        theme = next;
        if (root.dataset.mdbTheme !== theme) root.dataset.mdbTheme = theme;
        if (profileSwitch) sync(profileSwitch);
        document.querySelectorAll('meta[name="theme-color"]').forEach(meta => {
            meta.content = theme === 'dark' ? '#101010' : '#f5f5f5';
        });
        if (previous !== theme) {
            document.dispatchEvent(new CustomEvent('business:themechange', {detail: {theme, previous}}));
        }
    }

    function choose(value, group) {
        if (value !== 'light' && value !== 'dark') return;
        apply(value);
        try {
            document.cookie = key + '=' + value + '; Path=/; Max-Age=31536000; SameSite=Lax; Secure';
            temporary = read() !== value;
        } catch {
            temporary = true;
        }
        document.querySelectorAll('.business-theme-notice').forEach(node => node.remove());
        if (temporary) {
            const note = document.createElement('span');
            note.className = 'business-theme-notice';
            note.setAttribute('role', 'status');
            note.textContent = 'O navegador não salvou o tema. A escolha vale para esta página.';
            group.after(note);
            setTimeout(() => note.remove(), 6000);
        } else {
            channel?.postMessage('refresh');
        }
    }

    function restore() {
        const value = read();
        if (value !== null && value !== theme && !temporary) apply(value);
    }
    try {
        channel = new BroadcastChannel('business-appearance');
        channel.onmessage = restore;
    } catch { /* On restricted browsers, re-read when the page becomes visible. */ }
    window.addEventListener('pageshow', restore);
    document.addEventListener('visibilitychange', () => { if (!document.hidden) restore(); });

    function mount(group) {
        if (group.classList.contains('business-theme-switch')) return;
        group.classList.add('business-theme-switch');
        group.setAttribute('role', 'radiogroup');
        group.setAttribute('aria-label', 'Tema do Business');
        const icons = {
            light: '<circle cx="12" cy="12" r="4"/><path d="M12 2v2m0 16v2M2 12h2m16 0h2M5 5l1.4 1.4m11.2 11.2L19 19M5 19l1.4-1.4M17.6 6.4 19 5"/>',
            dark: '<path d="M21 13A9 9 0 0 1 11 3a9 9 0 1 0 10 10Z"/>'
        };
        for (const mode of ['light','dark']) {
            const button = document.createElement('button');
            const label = mode === 'light' ? 'Claro' : 'Escuro';
            button.type = 'button';
            button.dataset.businessMode = mode;
            button.setAttribute('role', 'radio');
            button.setAttribute('aria-label', 'Tema ' + label.toLowerCase());
            button.title = 'Tema ' + label.toLowerCase();
            button.innerHTML = '<svg viewBox="0 0 24 24" width="18" height="18" stroke="currentColor" fill="none" stroke-linecap="round" stroke-width="2" aria-hidden="true">' + icons[mode] + '</svg><span>' + label + '</span>';
            group.append(button);
        }
        sync(group);
        group.addEventListener('click', e => {
            const option = e.target.closest('[data-business-mode]');
            if (!option) return;
            e.stopPropagation();
            choose(option.dataset.businessMode, group);
        });

        // MDB handles menu arrows during document capture. Only intercept our own radio keys.
        window.addEventListener('keydown', e => {
            if (!['ArrowLeft','ArrowRight','ArrowUp','ArrowDown','Home','End'].includes(e.key)) return;
            if (e.target.closest?.('[data-business-mode]')?.closest('[data-business-theme-slot]') !== group) return;
            e.preventDefault();
            e.stopPropagation();
            const next = e.key === 'Home' ? 'light' : e.key === 'End' ? 'dark' : theme === 'light' ? 'dark' : 'light';
            choose(next, group);
            group.querySelector('[aria-checked="true"]').focus({preventScroll:true});
        }, true);
    }

    function init() {
        profileSwitch = document.querySelector('.business-theme-profile')?.querySelector(':scope > [data-business-theme-slot]');
        if (profileSwitch) mount(profileSwitch);
        apply(theme);
    }
    if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', init, {once:true});
    else init();
})();
