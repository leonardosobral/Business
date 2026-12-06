(function () {
    "use strict";

    function normalize(text) {
        return text.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase().trim();
    }

    document.querySelectorAll("[data-account-picker]").forEach(function (picker) {
        picker.querySelectorAll("img.account-access-logo, img.business-account-option-logo").forEach(function (img) {
            function showFallback() {
                img.hidden = true;
            }
            img.addEventListener("error", showFallback, {once: true});
            if (img.complete && !img.naturalWidth) showFallback();
        });

        const options = Array.from(picker.querySelectorAll(".account-options form, .business-account-modal-grid form"),
            function (form) {
                const mode = form.querySelector('[name="accessMode" i]');
                return {form, mode: mode ? mode.value : "", text: normalize(form.textContent)};
            });
        const total = options.length;
        const search = picker.querySelector("[data-picker-search]");
        const input = search && search.querySelector('input[type="search"]');
        const clear = picker.querySelector("[data-picker-clear]");
        const count = picker.querySelector("[data-picker-count]");
        const empty = picker.querySelector("[data-picker-empty]");
        const totalText = total === 1 ? "1 acesso" : total + " acessos";

        if (count) count.textContent = totalText;
        if (!input || total < 5) return;

        const modes = picker.querySelector("[data-picker-modes]");
        const present = new Set(options.map(option => option.mode).filter(Boolean));
        const buttons = [];
        let selectedMode = "";
        if (modes && present.size > 1) {
            modes.hidden = false;
            modes.querySelectorAll("[data-picker-mode]").forEach(function (button) {
                const mode = button.dataset.pickerMode || button.value || "";
                button.hidden = Boolean(mode && !present.has(mode));
                buttons.push({button, mode});
                button.addEventListener("click", function (event) {
                    event.preventDefault();
                    selectedMode = mode;
                    filter();
                });
            });
        }

        function filter() {
            const query = normalize(input.value);
            const terms = query ? query.split(/\s+/) : [];
            let visible = 0;
            options.forEach(function (option) {
                const matches = (!selectedMode || option.mode === selectedMode) &&
                    terms.every(term => option.text.includes(term));
                option.form.hidden = !matches;
                if (matches) visible++;
            });
            buttons.forEach(({button, mode}) => button.setAttribute("aria-pressed", String(mode === selectedMode)));
            if (count) count.textContent = (query || selectedMode ? visible + " de " : "") + totalText;
            if (empty) empty.hidden = visible !== 0;
            if (clear) clear.hidden = input.value === "";
        }

        function reset() {
            input.value = "";
            filter();
        }

        input.addEventListener("input", filter);
        input.addEventListener("keydown", function (event) {
            if (event.key === "Enter" && !event.isComposing) event.preventDefault();
        });
        if (clear) clear.addEventListener("click", function (event) {
            event.preventDefault();
            reset();
            input.focus();
        });
        const modal = picker.closest(".modal");
        if (modal) modal.addEventListener("hidden.mdb.modal", reset);

        search.hidden = false;
        filter();
    });
})();
