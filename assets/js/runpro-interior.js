// Presentation only. Forms, tab activation, permissions and URLs belong to each module.
(() => {
    const shell = document.querySelector('.business-shell-header');
    const main = document.querySelector('.rp-interior-style ~ main');
    if (!shell || !main || main.classList.contains('rp-interior')) return;
    main.classList.add('rp-interior');
    const skip = document.createElement('button');
    skip.type = 'button';
    skip.className = 'rp-skip';
    skip.textContent = 'Ir para o conteúdo';
    skip.onclick = () => {
        if (!main.hasAttribute('tabindex')) main.tabIndex = -1;
        main.focus();
    };
    shell.before(skip);

    // Some older modules use h2/h3 for the page heading. Do not promote a
    // metric, dialog title or editor preview when the page has no heading.
    const legacy = /^\s*(?:FAQ$|Fornecedores$|Documentação operacional|Help Desk|Suporte Road|Leaderboard -|Notificações -|Manutenção$|Repositório de Percursos|Migração de mapas|Agendas de eventos|Portal -|Temas visuais|Ferramentas -|Treinos -|Criar campanha de evento|Editar campanha$)/i;
    const headings = [...main.querySelectorAll('h1,h2,h3,.business-page-title')];
    const title = headings.find(node =>
        (node.matches('h1,.business-page-title,.user-manager-hero h3') || legacy.test(node.textContent.trim())) &&
        !node.closest('[hidden], .d-none, .modal, dialog, [role=dialog], [contenteditable], .pending-workspace-return, .tab-pane:not(.active)')
    );
    if (title) {
        const frames = '.rp-interior-heading,.business-page-header,.admin-suite-header,.cm-hero,.ca-hero,.geo-hero,.ou-heading,.research-admin-hero,.user-manager-hero,.crm-heading,.cp-header,.business-workspace-header,.hd-header,.banner-header,.yt-header,.ei-heading,.verified-heading,.saude-eventos-hero,.catarinense-hero,.cbg-dashboard-hero';
        let frame = title.closest(frames);
        if (!frame) {
            // Only a small heading/action row can become the banner. Never
            // isolate a whole workspace, modal, chart or card in a new stack.
            frame = title.closest('header,.d-flex.justify-content-between');
            if (!frame || frame.matches('.card-body, main, form') ||
                frame.querySelector('table,canvas,iframe,.modal,[role=dialog],.card-body')) frame = title;
        }
        frame.classList.add('rp-interior-heading', 'runpro-stripes');
        title.classList.add('rp-interior-title');
        if (title.matches('h2,h3') && !main.querySelector('h1')) title.setAttribute('aria-level', '1');
    }

    // Pair plain filter labels only when the target is unambiguous. Leave
    // custom components, existing names and all submit controls untouched.
    let serial = 0;
    for (const label of main.querySelectorAll('form[method="get" i] label:not([for])')) {
        const field = label.nextElementSibling;
        if (!field?.matches('input:not([type]),input[type=text],input[type=search],input[type=date],input[type=number],select') ||
            field.hidden || label.control || field.labels?.length || field.hasAttribute('aria-label') ||
            field.hasAttribute('aria-labelledby') || field.hasAttribute('data-mdb-select-init')) continue;
        if (!field.id) {
            let id;
            do { id = 'rp-filter-' + (++serial); } while (document.getElementById(id));
            field.id = id;
        }
        if (document.getElementById(field.id) === field) label.htmlFor = field.id;
    }

    // Expose only genuinely overflowing tables as keyboard stops. Track
    // visibility changes (tabs, accordions) as well as viewport changes.
    if (!window.ResizeObserver) return;
    const managed = new WeakSet();
    const tables = new ResizeObserver(entries => {
        for (const {target} of entries) {
            const box = target.tagName === 'TABLE' ? target.parentElement : target;
            if (!box) continue;
            const scrolls = box.clientWidth && box.scrollWidth > box.clientWidth + 1;
            if (scrolls && !box.hasAttribute('tabindex') && !box.hasAttribute('role') &&
                !box.hasAttribute('aria-label') && !box.hasAttribute('aria-labelledby')) {
                box.tabIndex = 0;
                box.setAttribute('role','group');
                box.setAttribute('aria-label','Tabela com rolagem horizontal');
                managed.add(box);
            } else if (!scrolls && managed.has(box)) {
                box.removeAttribute('tabindex');
                box.removeAttribute('role');
                box.removeAttribute('aria-label');
                managed.delete(box);
            }
        }
    });
    for (const table of main.querySelectorAll(':is(.table-responsive,.table-wrapper-l,.table-wrapper,.table-wrapper-lg,.table-wrapper-sm) > table')) {
        tables.observe(table.parentElement);
        tables.observe(table);
    }
})();
