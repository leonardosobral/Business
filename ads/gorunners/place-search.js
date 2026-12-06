(() => {
    'use strict';

    const normalize = value => value.normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase()
        .replace(/[^a-z0-9]+/g, ' ').trim();
    const types = ['Bairro', 'Distrito', 'Região administrativa'];
    const collator = new Intl.Collator('pt-BR');
    const files = new Map();

    function shard(key) {
        const first = key.charAt(0);
        if (first <= 'c') return 'ac';
        if (first <= 'h') return 'dh';
        if (first <= 'q') return 'iq';
        return 'rz';
    }

    function readPlaces(group) {
        if (files.has(group)) return files.get(group);
        const filename = group === 'cities' ? 'cidades.json' : 'locais-ibge-' + group + '.json';
        const request = fetch('/ads/gorunners/' + filename, {credentials: 'same-origin'})
            .then(response => {
                if (!response.ok) throw Error('places');
                return response.json();
            })
            .then(rows => {
                if (group === 'cities') return rows.map(([name, state, lat, lng]) =>
                    makePlace(name, '', state, 'Município', [lat, lng]));
                return rows.flatMap(([city, state, entries]) => entries.map(([name, lat, lng, kind = 0]) =>
                    makePlace(name, city, state, types[kind], [lat, lng])));
            })
            .catch(error => { files.delete(group); throw error; });
        files.set(group, request);
        return request;
    }

    function makePlace(name, city, state, kind, coordinates) {
        const context = city ? city + ' (' + state + ')' : state;
        const label = city ? name + ', ' + context : name + ' (' + state + ')';
        return {name, city, state, kind, coordinates, context, label,
            key: normalize(name), cityKey: normalize(city), stateKey: normalize(state)};
    }

    function score(place, query, segments) {
        const {key, cityKey, stateKey} = place;
        if (key === query || key + ' ' + stateKey === query) return 0;
        if (cityKey) {
            const forward = key + ' ' + cityKey;
            const reverse = cityKey + ' ' + key;
            if (query === forward || query === reverse || query === forward + ' ' + stateKey || query === reverse + ' ' + stateKey) return 0;
            if (segments.length >= 2) {
                const qualifier = segments.slice(1).join(' ');
                const cityState = cityKey + ' ' + stateKey;
                if (key.startsWith(segments[0]) && cityState.startsWith(qualifier)) return 1;
                if (cityKey === segments[0] && (key + ' ' + stateKey).startsWith(qualifier)) return 1;
            }
            if (query.length > key.length && (forward + ' ' + stateKey).startsWith(query)) return 2;
            if (query.length > cityKey.length && (reverse + ' ' + stateKey).startsWith(query)) return 2;
        }
        if (key.startsWith(query)) return 3;
        return Infinity;
    }

    async function find(raw, center, landmarks) {
        const text = raw.trim();
        const withoutPrefix = text.replace(/^bairro\s+/i, '');
        const terms = (text === withoutPrefix ? [text] : [text, withoutPrefix]).map(term => ({
            query: normalize(term), segments: term.split(/[,;]+/).map(normalize).filter(Boolean)
        })).filter(term => term.query.length >= 2);
        if (!terms.length) return [];
        const [literal, alias] = terms;
        const cities = await readPlaces('cities');
        const groups = new Set();
        for (const {query, segments} of terms) {
            groups.add(shard(query));
            // A second shard handles "cidade, bairro", including names separated only by spaces.
            if (segments[1]) groups.add(shard(segments[1]));
            else {
                for (const city of cities) {
                    if (query.startsWith(city.key + ' ')) {
                        const remainder = query.slice(city.key.length + 1);
                        if (remainder !== city.stateKey) groups.add(shard(remainder));
                    }
                }
            }
        }
        const responses = await Promise.all([...groups].map(readPlaces));
        function rank(place) {
            // Prefer an official name such as "Bairro Alto" before treating "bairro" as a qualifier.
            const literalRank = score(place, literal.query, literal.segments);
            return alias ? Math.min(literalRank, score(place, alias.query, alias.segments) + .1) : literalRank;
        }
        const suggestions = [];
        const longitudeScale = Math.cos(center.lat * Math.PI / 180);
        function add(place, match) {
            if (!Number.isFinite(match)) return;
            const [lat, lng] = place.coordinates;
            const distance = (lat - center.lat) ** 2 + ((lng - center.lng) * longitudeScale) ** 2;
            suggestions.push({place, match, distance});
        }
        for (const batch of [cities, ...responses]) {
            for (const place of batch) add(place, rank(place));
        }
        for (const landmark of landmarks) {
            const [name, region = ''] = landmark.label.split(', ');
            const match = region.match(/^(.*) \(([A-Z]{2})\)$/);
            if (!match) continue;
            const place = makePlace(name, match[1], match[2], 'Local de referência', landmark.coordinates);
            if (suggestions.some(s => s.place.key === place.key && s.place.cityKey === place.cityKey)) continue;
            const alias = terms.some(term => term.query === 'ibirapuera') && name === 'Parque Ibirapuera';
            add(place, alias ? 1 : rank(place));
        }
        suggestions.sort((a,b) => a.match - b.match || Number(b.place.kind === 'Município') - Number(a.place.kind === 'Município') ||
            a.distance - b.distance || collator.compare(a.place.label, b.place.label));
        return suggestions.slice(0, 8);
    }

    window.goRunnersPlaceSearch = ({goTo, h3, places, getCenter}) => {
        const field = document.getElementById('zone-place');
        const list = document.getElementById('zone-results');
        const status = document.getElementById('zone-search-status');
        const search = document.getElementById('zone-search');
        const locate = document.getElementById('zone-locate');
        let results = [], active = -1, revision = 0, timer;

        function dismiss() {
            clearTimeout(timer);
            revision++;
            results = [];
            active = -1;
            list.replaceChildren();
            list.hidden = true;
            field.setAttribute('aria-expanded', 'false');
            field.removeAttribute('aria-activedescendant');
        }

        function choose(place) {
            dismiss();
            field.value = place.label;
            goTo(place.coordinates, place.label);
        }

        function highlight(index) {
            active = index;
            Array.from(list.children).forEach((option,i) => option.setAttribute('aria-selected', String(i === index)));
            const option = list.children[index];
            field.setAttribute('aria-activedescendant', option.id);
            option.scrollIntoView({block: 'nearest'});
        }

        function draw(matches) {
            list.replaceChildren();
            results = matches;
            active = -1;
            field.removeAttribute('aria-activedescendant');
            list.hidden = !matches.length;
            field.setAttribute('aria-expanded', String(Boolean(matches.length)));
            for (const [index, {place}] of matches.entries()) {
                const option = document.createElement('div');
                option.id = 'zone-place-option-' + index;
                option.className = 'zone-place-option';
                option.setAttribute('role', 'option');
                option.setAttribute('aria-selected', 'false');
                const name = document.createElement('strong');
                const context = document.createElement('small');
                name.textContent = place.name;
                context.textContent = place.kind + ' · ' + place.context;
                option.append(name,context);
                option.addEventListener('mousedown', event => event.preventDefault());
                option.addEventListener('click', () => { choose(place); field.focus({preventScroll:true}); });
                list.append(option);
            }
            status.textContent = matches.length ? matches.length + (matches.length === 1 ? ' sugestão.' : ' sugestões.') :
                'Nenhum local encontrado. Tente o nome do bairro e da cidade, ou informe coordenadas.';
        }

        function direct(raw) {
            const id = raw.toLowerCase();
            if (/^[\da-f]{15}$/.test(id) && h3.isValidCell(id)) {
                return {label: 'Mapa centralizado na célula ' + id + '.', coordinates: h3.cellToLatLng(id)};
            }
            const coords = raw.match(/^(-?\d{1,2}(?:\.\d+)?)\s*[,; ]\s*(-?\d{1,3}(?:\.\d+)?)$/);
            if (coords && Math.abs(Number(coords[1])) <= 85 && Math.abs(Number(coords[2])) <= 180) {
                return {label:'Mapa centralizado nas coordenadas informadas.', coordinates:[Number(coords[1]),Number(coords[2])]};
            }
            return null;
        }

        async function lookup(submit) {
            const raw = field.value.trim();
            const request = ++revision;
            if (normalize(raw).length < 2) {
                status.textContent = submit ? 'Digite pelo menos duas letras, coordenadas ou um ID H3.' : '';
                return;
            }
            const target = direct(raw);
            if (target) {
                if (submit) { dismiss(); goTo(target.coordinates, target.label); }
                return;
            }
            try {
                const matches = await find(raw, getCenter(), places);
                if (request !== revision) return;
                if (submit && matches.length && (matches.length === 1 || (matches[0].match < 1 && matches[0].match < matches[1].match))) {
                    choose(matches[0].place);
                } else {
                    draw(matches);
                }
            } catch {
                if (request === revision) status.textContent = 'A busca de lugares não carregou. Tente novamente ou informe as coordenadas.';
            }
        }

        function submit() {
            clearTimeout(timer);
            if (active >= 0 && results[active]) choose(results[active].place);
            else lookup(true);
        }
        search?.addEventListener('click', submit);
        field.addEventListener('input', () => {
            dismiss();
            status.textContent = '';
            timer = setTimeout(() => lookup(false), 160);
        });
        field.addEventListener('keydown', event => {
            if (event.key === 'Enter') { event.preventDefault(); submit(); }
            else if (event.key === 'Escape') { dismiss(); status.textContent = ''; }
            else if (results.length && (event.key === 'ArrowDown' || event.key === 'ArrowUp')) {
                event.preventDefault();
                const index = event.key === 'ArrowDown' ? (active + 1) % results.length : (active <= 0 ? results.length - 1 : active - 1);
                highlight(index);
            }
        });
        document.addEventListener('pointerdown', event => {
            if (event.target !== field && !search?.contains(event.target) && !list.contains(event.target)) dismiss();
        });
        field.addEventListener('blur', event => {
            if (event.relatedTarget !== search && !list.contains(event.relatedTarget)) dismiss();
        });
        locate?.addEventListener('click', () => {
            dismiss();
            const request = revision;
            if (!navigator.geolocation) { status.textContent = 'Localização indisponível. Busque uma cidade ou bairro.'; return; }
            status.textContent = 'Consultando sua localização…';
            navigator.geolocation.getCurrentPosition(position => {
                if (request === revision) {
                    field.value = '';
                    goTo([position.coords.latitude, position.coords.longitude], 'Mapa centralizado na sua localização.');
                }
            }, () => {
                if (request === revision) status.textContent = 'Não foi possível obter sua localização. Busque uma cidade ou bairro.';
            }, {timeout:10000, maximumAge:60000});
        });
    };
})();
