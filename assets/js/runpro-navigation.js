(function () {
    "use strict";

    const drawer = document.getElementById("main-sidenav");
    const toggle = document.querySelector('#main-navbar [data-mdb-target="#main-sidenav"]');
    const close = drawer && drawer.querySelector("[data-runpro-menu-close]");
    if (!toggle || !close) return;

    const desktop = window.matchMedia("(min-width: 1200px)");
    const search = drawer.querySelector("#business-sidenav-search-input");
    let mobileOpen = false;

    function instance() {
        return window.mdb && window.mdb.Sidenav && window.mdb.Sidenav.getInstance(drawer);
    }

    function overlayOpen() {
        return document.querySelector(".modal.show, .dropdown-menu.show, dialog[open]");
    }

    function sync() {
        const wasOpen = mobileOpen;
        const expanded = desktop.matches || toggle.getAttribute("aria-expanded") === "true";
        const focused = document.activeElement;
        mobileOpen = !desktop.matches && expanded;

        toggle.setAttribute("aria-expanded", String(expanded));
        drawer.toggleAttribute("inert", !expanded);

        if (overlayOpen()) return;
        if (mobileOpen && !wasOpen && !drawer.contains(focused)) {
            close.focus({preventScroll: true});
        } else if (!expanded && (drawer.contains(focused) || (wasOpen && focused === document.body))) {
            toggle.focus({preventScroll: true});
        }
    }

    // MDB sets aria-expanded before update, including on backdrop, swipe and Escape.
    // Wait until changeMode and show/hide have both finished during resize.
    drawer.addEventListener("update.mdb.sidenav", function () {
        queueMicrotask(sync);
    });
    close.addEventListener("click", function () {
        const menu = instance();
        if (menu && mobileOpen) menu.hide();
    });

    // Recompute Tab boundaries as search and expandable groups change the links.
    drawer.addEventListener("keydown", function (event) {
        if (!mobileOpen || event.key !== "Tab" || event.defaultPrevented || overlayOpen()) return;
        const items = Array.from(drawer.querySelectorAll("a[href], button, input, summary, [tabindex]"))
            .filter(item => !item.disabled && item.tabIndex >= 0 && item.getClientRects().length &&
                !item.closest("details:not([open]) > :not(summary)"));
        const first = items[0];
        const last = items[items.length - 1];
        if (event.target === (event.shiftKey ? first : last)) {
            event.preventDefault();
            (event.shiftKey ? last : first).focus();
        }
    });

    // Reveal the admin search before its existing Ctrl/Cmd + K shortcut runs.
    if (search) {
        document.addEventListener("keydown", function (event) {
            if (desktop.matches || mobileOpen || !(event.metaKey || event.ctrlKey) ||
                event.key.toLowerCase() !== "k" || overlayOpen()) return;
            const menu = instance();
            if (menu) {
                menu.show();
                sync();
            }
        }, true);
    }
    sync();
})();
