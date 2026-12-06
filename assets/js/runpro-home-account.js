(() => {
    "use strict";
    const root = document.querySelector(".business-account-dashboard");
    const nav = root && root.querySelector(".account-tabs");
    if (!nav) return;

    const tabs = Array.from(nav.querySelectorAll("[role=tab]"));
    const panels = tabs.map(tab => document.getElementById(tab.getAttribute("aria-controls")));
    function select(index, updateAddress) {
        tabs.forEach((tab, i) => {
            tab.tabIndex = i === index ? 0 : -1;
            tab.setAttribute("aria-selected", String(i === index));
            panels[i].hidden = i !== index;
        });
        if (updateAddress) history.replaceState(history.state, "", "#" + panels[index].id);
    }
    function followAnchor() {
        const target = document.getElementById(location.hash.slice(1));
        const index = panels.findIndex(panel => panel === target || panel.contains(target));
        if (index < 0) {
            if (!location.hash) select(0, false);
            return;
        }
        select(index, false);
        (panels[index] === target ? nav : target).scrollIntoView();
    }
    tabs.forEach((tab, index) => {
        tab.addEventListener("click", () => select(index, true));
        tab.addEventListener("keydown", event => {
            const keys = {
                ArrowLeft: (index + tabs.length - 1) % tabs.length,
                ArrowRight: (index + 1) % tabs.length,
                Home: 0,
                End: tabs.length - 1
            };
            if (!(event.key in keys)) return;
            event.preventDefault();
            tabs[keys[event.key]].focus();
            select(keys[event.key], true);
        });
    });

    root.querySelectorAll("[data-business-list-toggle]").forEach(button => {
        const list = document.getElementById(button.dataset.businessListToggle);
        const extraItems = Array.from(list.children).slice(2);
        function expand(open) {
            list.classList.toggle("is-expanded", open);
            extraItems.forEach(item => item.hidden = !open);
            button.setAttribute("aria-expanded", String(open));
            button.textContent = open ? "Ver menos" : "Ver mais";
        }
        button.hidden = false;
        expand(false);
        button.addEventListener("click", () => {
            const open = !list.classList.contains("is-expanded");
            expand(open);
            if (open) extraItems[0].querySelector("a").focus();
            else button.focus();
        });
    });
    nav.hidden = false;
    select(0, false);
    followAnchor();
    window.addEventListener("hashchange", followAnchor);
})();
