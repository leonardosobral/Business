(() => {
    const form = document.getElementById('pricing-editor');
    if (!form) return;

    const tiers = document.getElementById('pricing-tier-rows');
    const cities = document.getElementById('pricing-city-rows');
    const basePrice = document.getElementById('pricing-base_brl');
    const money = new Intl.NumberFormat('pt-BR', {style: 'currency', currency: 'BRL'});
    const field = (row, key) => row.querySelector(`[data-pricing-field="${key}"]`);

    function input(key, type, value = '', attributes = {}) {
        const control = document.createElement('input');
        control.type = type;
        control.value = value;
        control.dataset.pricingField = key;
        if (type !== 'hidden') control.className = 'form-control';
        for (const [name, setting] of Object.entries(attributes)) control.setAttribute(name, setting);
        return control;
    }

    function appendCell(row, child, heading = false) {
        const cell = document.createElement(heading ? 'th' : 'td');
        if (heading) cell.scope = 'row';
        if (child) cell.append(child);
        row.append(cell);
        return cell;
    }

    function addRemoval(row) {
        const button = document.createElement('button');
        button.type = 'button';
        button.className = 'btn btn-sm btn-outline-light';
        button.dataset.pricingRemove = '';
        button.textContent = 'Remover';
        appendCell(row, button);
    }

    function newTier(last) {
        const lower = field(last, 'min');
        const upper = field(last, 'max');
        const lastLower = lower.valueAsNumber;
        if (!Number.isSafeInteger(lastLower) || lastLower < 0) {
            lower.focus();
            lower.reportValidity();
            return null;
        }
        const lastUpper = upper.value === ''
            ? (lastLower === 0 ? 100 : Math.min(lastLower * 2, Number.MAX_SAFE_INTEGER - 1))
            : upper.valueAsNumber;
        if (!Number.isSafeInteger(lastUpper) || lastUpper < lastLower || lastUpper >= Number.MAX_SAFE_INTEGER) {
            upper.focus();
            upper.reportValidity();
            return null;
        }
        upper.value = lastUpper;

        const row = document.createElement('tr');
        row.dataset.pricingRow = '';
        const title = input('label', 'text', 'Nova faixa', {maxlength: 120, required: ''});
        const heading = appendCell(row, input('id', 'hidden'), true);
        heading.append(title);
        appendCell(row, input('min', 'number', lastUpper + 1, {min: 0, step: 1, required: ''}));
        appendCell(row, input('max', 'number', '', {min: 0, step: 1, placeholder: 'Sem limite'}));
        const multiplier = field(last, 'mult');
        appendCell(row, input('mult', 'number', multiplier.value || '1', {min: 0, step: 'any', required: ''}));
        const daily = appendCell(row);
        daily.className = 'text-nowrap';
        daily.dataset.pricingDaily = '';
        addRemoval(row);
        return row;
    }

    function newCity() {
        const row = document.createElement('tr');
        row.dataset.pricingRow = '';
        appendCell(row, input('name', 'text', '', {maxlength: 200, required: ''}), true);
        appendCell(row, input('mult', 'number', '1.2', {min: 0, step: 'any', required: ''}));
        addRemoval(row);
        return row;
    }

    function showDailyRates() {
        if (!tiers || !basePrice) return;
        for (const row of tiers.rows) {
            const daily = row.querySelector('[data-pricing-daily]');
            const amount = basePrice.valueAsNumber * field(row, 'mult').valueAsNumber;
            daily.textContent = Number.isFinite(amount) && amount >= 0 ? money.format(amount) : '—';
        }
    }

    function configureRows(type, table, createRow, labels, noun, minimum, focusKey) {
        const count = document.getElementById(`pricing-${type}-count`);
        const add = document.getElementById(`pricing-${type}-add`);
        if (!table || !count || !add) return;
        const limit = Number(count.dataset.rowLimit);

        function updateRows() {
            const rows = [...table.rows];
            count.value = rows.length;
            add.disabled = rows.length >= limit;
            rows.forEach((row, index) => {
                for (const control of row.querySelectorAll('[data-pricing-field]')) {
                    const key = control.dataset.pricingField;
                    control.name = `${type}_${key}_${index + 1}`;
                    if (control.type !== 'hidden') {
                        control.id = `pricing-${control.name}`;
                        control.setAttribute('aria-label', `${labels[key]} ${index + 1}`);
                    }
                }
                const remove = row.querySelector('[data-pricing-remove]');
                remove.disabled = rows.length <= minimum;
                remove.setAttribute('aria-label', `Remover ${noun} ${index + 1}`);
                if (type === 'tier') field(row, 'max').required = index < rows.length - 1;
            });
            if (type === 'tier') showDailyRates();
            if (type === 'city') {
                document.getElementById('pricing-city-table').hidden = rows.length === 0;
                document.getElementById('pricing-city-empty').hidden = rows.length !== 0;
            }
        }

        add.addEventListener('click', () => {
            if (table.rows.length >= limit) return;
            const row = createRow(table.rows[table.rows.length - 1]);
            if (!row) return;
            table.append(row);
            updateRows();
            field(row, focusKey).focus();
        });

        table.addEventListener('click', event => {
            const button = event.target.closest('[data-pricing-remove]');
            if (!button || table.rows.length <= minimum) return;
            const row = button.closest('[data-pricing-row]');
            const next = row.nextElementSibling || row.previousElementSibling;
            if (type === 'tier' && !row.nextElementSibling) field(next, 'max').value = '';
            row.remove();
            updateRows();
            (next ? field(next, focusKey) : add).focus();
        });

        updateRows();
    }

    configureRows('tier', tiers, newTier, {
        label: 'Nome da faixa', min: 'Início da faixa', max: 'Fim da faixa', mult: 'Fator da faixa'
    }, 'faixa', 1, 'label');
    configureRows('city', cities, newCity, {name: 'Nome da cidade', mult: 'Fator da cidade'}, 'cidade', 0, 'name');
    form.addEventListener('input', event => {
        if (event.target === basePrice || (event.target.dataset.pricingField === 'mult' && tiers?.contains(event.target))) {
            showDailyRates();
        }
    });
})();
