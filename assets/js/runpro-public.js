(() => {
    "use strict";
    const find = selector => document.querySelector(selector);
    const menu = find("[data-main-nav]");
    const toggle = find("[data-menu-toggle]");
    const modal = find("[data-login-modal]");
    const background = document.querySelectorAll(".skip-link, .site-header, main, footer");
    let returnFocus;

    function setMenu(open) {
        menu.classList.toggle("is-open", open);
        toggle.setAttribute("aria-expanded", String(open));
    }
    toggle.addEventListener("click", () => setMenu(!menu.classList.contains("is-open")));
    document.addEventListener("click", event => {
        if (!toggle.contains(event.target)) setMenu(false);
    });
    document.addEventListener("focusin", event => {
        if (!toggle.contains(event.target) && !menu.contains(event.target)) setMenu(false);
    });

    function openLogin() {
        setMenu(false);
        returnFocus = document.activeElement === document.body ? find("[data-login-open]") : document.activeElement;
        modal.classList.add("is-open");
        modal.setAttribute("aria-hidden", "false");
        document.body.classList.add("modal-open");
        find(".modal-close").focus();
        background.forEach(item => item.inert = true);
    }
    function closeLogin() {
        background.forEach(item => item.inert = false);
        document.body.classList.remove("modal-open");
        returnFocus.focus();
        modal.classList.remove("is-open");
        modal.setAttribute("aria-hidden", "true");
    }
    document.querySelectorAll("[data-login-open]").forEach(button => button.addEventListener("click", openLogin));
    document.querySelectorAll("[data-login-close]").forEach(button => button.addEventListener("click", closeLogin));
    document.addEventListener("keydown", event => {
        if (event.key !== "Escape") return;
        if (modal.classList.contains("is-open")) closeLogin();
        else if (menu.classList.contains("is-open")) {
            setMenu(false);
            toggle.focus();
        }
    });

    const tabs = Array.from(document.querySelectorAll(".profiles [role=tab]"));
    const panels = tabs.map(tab => document.getElementById(tab.getAttribute("aria-controls")));
    function selectProfile(index, updateHash) {
        tabs.forEach((tab, i) => {
            tab.setAttribute("aria-selected", String(i === index));
            tab.tabIndex = i === index ? 0 : -1;
            panels[i].hidden = i !== index;
        });
        if (updateHash) history.replaceState(history.state, "", "#" + panels[index].id);
    }
    tabs.forEach((tab, index) => {
        tab.addEventListener("click", () => selectProfile(index, true));
        tab.addEventListener("keydown", event => {
            const keys = { ArrowLeft: -1, ArrowRight: 1, Home: -index, End: tabs.length - 1 - index };
            if (!(event.key in keys)) return;
            event.preventDefault();
            const next = (index + keys[event.key] + tabs.length) % tabs.length;
            tabs[next].focus();
            selectProfile(next, true);
        });
    });
    function followAnchor() {
        const index = panels.findIndex(panel => "#" + panel.id === location.hash);
        if (index >= 0) {
            selectProfile(index, false);
            find(".profiles").scrollIntoView();
        }
        if (location.hash === "#inteligencia") find("#inteligencia").open = true;
    }
    selectProfile(0, false);
    document.documentElement.classList.add("interactive");
    followAnchor();
    window.addEventListener("hashchange", followAnchor);
    if (new URLSearchParams(location.search).get("login") === "1") openLogin();

    const path = find("#route-line");
    const arrows = find("#route-arrows");
    const elevation = find("#altitude");
    const demo = {
        10: [path.getAttribute("d"), arrows.getAttribute("d"), elevation.getAttribute("d"), 48],
        5: [
            "M162 111L208 98Q222 94 237 100Q265 110 293 103L324 209L200 244Z",
            "M304 149l5 9 5-11M267 217l-7 10 11 5",
            "M0 35L15 32 27 34 48 24 60 19 73 22 93 12 101 14 108 9 121 17 130 16 151 29 166 27 183 32 200 35", 19
        ],
        21: [
            "M162 111L208 98Q222 94 237 100Q265 110 292 103L363 82Q382 77 398 82L442 95Q473 105 499 80L547 128L412 256L375 194L111 270L78 211Q100 200 113 174L133 136Q141 117 162 111Z",
            "M325 85l10 5-6 9M483 177v12h12M291 210l-7 10 11 5",
            "M0 35L8 31 16 32 25 22 34 19 40 12 48 10 59 24 76 30 91 27 107 16 115 19 122 9 128 12 134 2 141 6 152 22 162 26 172 21 184 31 192 29 200 35", 112
        ]
    };
    const choices = document.querySelectorAll("[data-route]");
    choices.forEach(button => button.addEventListener("click", () => {
        const km = button.dataset.route;
        const [line, direction, chart, gain] = demo[km];
        choices.forEach(item => item.setAttribute("aria-pressed", String(button === item)));
        path.setAttribute("d", line);
        arrows.setAttribute("d", direction);
        elevation.setAttribute("d", chart);
        find("#distance").textContent = km + " km";
        find("#gain").textContent = gain + " m";
    }));
})();
