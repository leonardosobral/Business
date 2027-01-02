(() => {
    'use strict';

    const brasilia = new Intl.DateTimeFormat('sv-SE', {timeZone: 'America/Sao_Paulo'});
    const context = Object.freeze({
        operator: 'Marina Alves', unit: 'Arena Central', role: 'Operadora', organization: 'Circuito Sul'
    });
    const confirmationDuration = 120000;

    function text(value, message) {
        if (typeof value !== 'string' || !value.trim()) throw new Error(message);
        if (value.trim().length > 70) throw new Error('Use até 70 caracteres por campo.');
        return value.trim();
    }

    function integer(value, label, min = 1, max = 1000000) {
        if (typeof value === 'string' && /^\d+$/.test(value.trim())) value = Number(value);
        if (!Number.isInteger(value) || value < min || value > max) {
            throw new Error(label + ' deve ser um número inteiro de ' + min + ' a ' + max.toLocaleString('pt-BR') + '.');
        }
        return value;
    }

    function date(value, label) {
        const valid = typeof value === 'string' && /^\d{4}-\d{2}-\d{2}$/.test(value) && !value.startsWith('0000');
        const parsed = valid ? new Date(value + 'T00:00:00Z') : null;
        if (!parsed || !Number.isFinite(parsed.getTime()) || parsed.toISOString().slice(0, 10) !== value) {
            throw new Error('Informe uma data de ' + label + ' válida.');
        }
        return value;
    }

    // Todos os cenários representam a mesma atleta fictícia. Só há uma leitura aberta por vez.
    function create({now = () => new Date()} = {}) {
        const campaigns = [];
        const receipts = [];
        const decisions = [];
        const confirmed = new Map();
        const settled = new Set();
        const find = id => campaigns.find(c => c.id === id);
        let reading = null;
        let confirmation = null;

        function add(input) {
            if (!input || typeof input !== 'object') throw new Error('Preencha os dados da campanha.');
            const campaign = {
                id: String(campaigns.length + 1),
                ...context,
                name: text(input.name, 'Informe o nome da campanha.'),
                event: text(input.event, 'Informe o evento.'),
                benefit: text(input.benefit, 'Informe o benefício.'),
                venue: text(input.venue, 'Informe o local de resgate.'),
                start: date(input.start, 'início'),
                end: date(input.end, 'término'),
                limit: input.limit === null ? null : integer(input.limit, 'O limite por atleta'),
                stock: integer(input.stock, 'O estoque'),
                quantity: integer(input.quantity, 'A quantidade por resgate'),
                costCents: integer(input.costCents, 'O custo em centavos', 0, 100000000),
                budgetCents: input.budgetCents === null ? null : integer(input.budgetCents, 'O orçamento em centavos', 0, 100000000),
                cooldown: integer(input.cooldown, 'O intervalo em segundos', 0, 86400),
                audience: input.audience,
                kind: input.kind,
                active: true,
                used: 0
            };
            if (campaign.end < campaign.start) throw new Error('O término deve ser igual ou posterior ao início.');
            if (campaign.quantity > campaign.stock) throw new Error('A quantidade por resgate excede o estoque inicial.');
            if (!['todos', 'inscritos'].includes(campaign.audience)) throw new Error('Selecione o público da campanha.');
            if (!['item', 'rp', 'ticket'].includes(campaign.kind)) throw new Error('Selecione o tipo de benefício.');
            campaigns.push(campaign);
            return campaign;
        }

        function toggle(id) {
            const campaign = find(id);
            if (!campaign) return null;
            campaign.active = !campaign.active;
            if (confirmation?.decision.campaignId === id) confirmation.changed = true;
            return campaign;
        }

        function endScan() {
            reading = null;
            confirmation = null;
        }

        function scan(scenario = 'ok') {
            endScan();
            if (['ok', 'unregistered', 'unlinked'].includes(scenario)) {
                reading = scenario;
                return {ok: true, reason: ''};
            }
            if (scenario === 'offline') return {ok: false, reason: 'Sem conexão. Reconecte e faça uma nova leitura.'};
            if (scenario === 'denied') return {ok: false, reason: 'Operador sem permissão para esta unidade.'};
            if (scenario === 'revoked') return {ok: false, reason: 'Passe revogado. Solicite um passe válido.'};
            return {ok: false, reason: 'Leitura inválida. Tente novamente.'};
        }

        function unavailable(reason) {
            return {ok: false, reason, remaining: 0, stock: 0, used: 0, budgetCents: null};
        }

        function evaluate(campaign, instant, scenario) {
            if (!campaign) return unavailable('Campanha não encontrada.');
            const today = brasilia.format(instant);
            const {active, start, end, limit, used, quantity, costCents, cooldown, audience, kind} = campaign;
            const remaining = limit === null ? null : limit - used;
            const stock = campaign.stock - used * quantity;
            const budgetCents = campaign.budgetCents === null ? null : campaign.budgetCents - used * costCents;
            let reason = '';
            if (!active) reason = 'Campanha pausada.';
            else if (today < start) reason = 'A campanha ainda não começou.';
            else if (today > end) reason = 'Campanha encerrada.';
            else if (audience === 'inscritos' && scenario === 'unregistered') reason = 'Inscrição no evento não confirmada.';
            else if (kind !== 'item' && scenario === 'unlinked') reason = 'É preciso vincular a conta do Go Runners.';
            else if (stock < quantity) reason = stock ? 'Estoque insuficiente para outro resgate.' : 'Estoque esgotado.';
            else if (budgetCents !== null && budgetCents < costCents) reason = 'Orçamento insuficiente para outro resgate.';
            else if (remaining === 0) reason = 'Limite de resgates por atleta atingido.';
            else if (used && cooldown) {
                const last = receipts.find(r => r.campaignId === campaign.id);
                const seconds = Math.ceil((Date.parse(last.at) + cooldown * 1000 - instant.getTime()) / 1000);
                if (seconds > 0) reason = 'Aguarde ' + seconds + ' s para resgatar novamente.';
            }
            return {ok: !reason, reason, remaining, stock, used, budgetCents};
        }

        // Abertura e prévia do catálogo não contam como uma consulta de benefício.
        function status(id) {
            return evaluate(find(id), now());
        }

        function offers() {
            if (!reading) return [];
            const instant = now();
            return campaigns.map(c => ({id: c.id, ...evaluate(c, instant, reading)}));
        }

        function check(id) {
            confirmation = null;
            if (!reading) return {...unavailable('Faça uma nova leitura do passe.'), confirmationId: null};
            const instant = now();
            const campaign = find(id);
            const result = evaluate(campaign, instant, reading);
            if (campaign) {
                const decision = {campaignId: id, at: instant.getTime(), reason: result.reason};
                decisions.push(decision);
                if (result.ok) {
                    confirmation = {
                        id: globalThis.crypto?.randomUUID?.() || 'PREVIA-' + decisions.length,
                        decision, used: campaign.used, changed: false
                    };
                }
            }
            return {...result, confirmationId: confirmation?.id ?? null};
        }

        const fail = reason => ({ok: false, reason, receipt: null});
        const success = receipt => ({ok: true, reason: '', receipt});

        function confirm(confirmationId, requestId) {
            if (typeof requestId !== 'string' || !requestId.trim()) return fail('Identifique a solicitação de resgate.');
            const key = requestId.trim();
            const previous = confirmed.get(key);
            if (previous) {
                if (previous.confirmationId !== confirmationId) return fail('Solicitação já usada em outra confirmação.');
                return success(previous.receipt);
            }
            if (!reading || !confirmation || confirmation.id !== confirmationId) {
                return fail('Confirmação inválida ou já utilizada. Consulte o benefício novamente.');
            }

            const {decision, changed, used} = confirmation;
            confirmation = null;
            const instant = now();
            const campaign = find(decision.campaignId);
            const result = evaluate(campaign, instant, reading);
            if (instant.getTime() - decision.at >= confirmationDuration) decision.reason = 'Confirmação expirada. Consulte novamente.';
            else if (!result.ok) decision.reason = result.reason;
            else if (changed || campaign.used !== used) decision.reason = 'A campanha mudou. Consulte o benefício novamente.';
            if (decision.reason) return fail(decision.reason);

            // A reserva ocorre uma única vez, mesmo se o retorno do jogo ficar pendente.
            const {name, event, venue, benefit, kind, quantity, costCents, budgetCents, cooldown, audience} = campaign;
            const id = 'SIM-' + String(receipts.length + 1).padStart(4, '0');
            const receipt = Object.freeze({
                id, campaignId: campaign.id, ...context, name, event, venue, benefit, kind, quantity,
                costCents, budgetCents, cooldown, audience, at: instant.toISOString(),
                get status() { return kind === 'item' || settled.has(id) ? 'confirmado' : 'pendente'; }
            });
            campaign.used++;
            confirmed.set(key, {confirmationId, receipt});
            receipts.unshift(receipt);
            endScan();
            return success(receipt);
        }

        function settle(receiptId) {
            const receipt = receipts.find(r => r.id === receiptId);
            if (!receipt) return fail('Recibo não encontrado.');
            if (receipt.status === 'pendente') settled.add(receipt.id);
            return success(receipt);
        }

        function stats(id) {
            const checks = decisions.filter(d => d.campaignId === id);
            const issued = receipts.filter(r => r.campaignId === id);
            const pending = issued.filter(r => r.status === 'pendente').length;
            return {
                checks: checks.length, unique: checks.length ? 1 : 0, confirmed: issued.length - pending,
                refused: checks.filter(d => d.reason).length, pending
            };
        }

        function refusals(id) {
            const totals = new Map();
            for (const decision of decisions) {
                if (decision.campaignId !== id || !decision.reason) continue;
                const reason = decision.reason.startsWith('Aguarde ') ? 'Intervalo entre resgates.' : decision.reason;
                totals.set(reason, (totals.get(reason) || 0) + 1);
            }
            return Array.from(totals, ([reason, count]) => ({reason, count}));
        }

        const today = Date.parse(brasilia.format(now()) + 'T00:00:00Z');
        const offset = days => new Date(today + days * 86400000).toISOString().slice(0, 10);
        const defaults = {
            event: 'Corrida de verão', start: offset(-7), end: offset(30), audience: 'todos',
            kind: 'item', quantity: 1, costCents: 0, budgetCents: null, cooldown: 0
        };
        add({...defaults, name: 'Retirada de kit', benefit: 'Camiseta e número de peito', venue: 'Balcão 1',
            limit: 1, stock: 150, audience: 'inscritos', costCents: 3500, budgetCents: 525000});
        add({...defaults, name: 'Hidratação', benefit: 'Garrafa de água', venue: 'Posto de hidratação',
            limit: 3, stock: 450, costCents: 150, budgetCents: 67500});
        add({...defaults, name: 'Desconto na loja', benefit: '15% de desconto em acessórios', venue: 'Loja da arena',
            limit: null, stock: 80});
        add({...defaults, name: 'Run Points', benefit: 'Crédito no Go Runners', venue: 'Estande Go Runners',
            limit: 1, kind: 'rp', quantity: 50, stock: 5000, costCents: 500, budgetCents: 50000});

        return {context, campaigns, receipts, add, toggle, scan, endScan, status, offers, check, confirm, settle, stats, refusals};
    }

    if (typeof module !== 'undefined' && module.exports) module.exports = {create};
    else globalThis.PassDemo = {create};
})();
