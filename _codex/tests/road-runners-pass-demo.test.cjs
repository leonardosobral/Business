const {test} = require('node:test');
const assert = require('node:assert/strict');
const {readFileSync} = require('node:fs');
const {runInNewContext} = require('node:vm');
const PassDemo = require('../docs/road-runners-pass/simulador.js');

const emptyStats = {checks: 0, unique: 0, confirmed: 0, refused: 0, pending: 0};

function review(demo, id, scenario = 'ok') {
    assert.equal(demo.scan(scenario).ok, true);
    const result = demo.check(id);
    assert.equal(result.ok, true, result.reason);
    assert.ok(result.confirmationId);
    return result.confirmationId;
}

function redeem(demo, id, key) {
    const result = demo.confirm(review(demo, id), key);
    assert.equal(result.ok, true, result.reason);
    return result.receipt;
}

test('o modelo também funciona como script local sem DOM, armazenamento ou rede', () => {
    const browser = {};
    runInNewContext(readFileSync(require.resolve('../docs/road-runners-pass/simulador.js'), 'utf8'), browser);
    const demo = browser.PassDemo.create();
    assert.equal(redeem(demo, '1', 'um').status, 'confirmado');
    const fresh = browser.PassDemo.create();
    assert.equal(fresh.receipts.length, 0);
    assert.equal(fresh.campaigns[0].used, 0);
    assert.equal(fresh.offers().length, 0);
});

test('somente a escolha de uma campanha registra consulta, sem consumir estoque ou orçamento', () => {
    const demo = PassDemo.create();
    assert.deepEqual(demo.campaigns.map(c => c.limit), [1, 3, null, 1]);
    assert.equal(demo.check('1').ok, false);
    assert.deepEqual(demo.offers(), []);
    assert.equal(demo.scan('ok').ok, true);
    for (const c of demo.campaigns) {
        assert.equal(typeof c.id, 'string');
        assert.equal(c.active, true);
        const balance = {ok: true, reason: '', remaining: c.limit, stock: c.stock, used: 0, budgetCents: c.budgetCents};
        assert.deepEqual(demo.status(c.id), balance);
        assert.deepEqual(demo.offers().find(o => o.id === c.id), {id: c.id, ...balance});
        assert.deepEqual(demo.stats(c.id), emptyStats);
        for (let i = 0; i < 2; i++) {
            const {confirmationId, ...result} = demo.check(c.id);
            assert.ok(confirmationId);
            assert.deepEqual(result, balance);
        }
        assert.deepEqual(demo.stats(c.id), {...emptyStats, checks: 2, unique: 1});
        assert.deepEqual(demo.status(c.id), balance);
    }
    assert.equal(demo.receipts.length, 0);
});

test('leituras bloqueadas encerram a autorização anterior sem expor a atleta', () => {
    const demo = PassDemo.create();
    for (const scenario of ['denied', 'offline', 'revoked', 'inválido']) {
        const confirmationId = review(demo, '2');
        const response = demo.scan(scenario);
        assert.equal(response.ok, false);
        assert.ok(response.reason);
        assert.deepEqual(Object.keys(response).sort(), ['ok', 'reason']);
        assert.deepEqual(demo.offers(), []);
        assert.equal(demo.confirm(confirmationId, scenario).ok, false);
        assert.equal(demo.check('2').confirmationId, null);
    }
    const confirmationId = review(demo, '2');
    demo.endScan();
    assert.equal(demo.confirm(confirmationId, 'encerrada').ok, false);
    assert.equal(demo.receipts.length, 0);
});

test('inscrição e vínculo com o jogo são condições independentes e não alteram o saldo', () => {
    const demo = PassDemo.create();
    assert.equal(demo.scan('unregistered').ok, true);
    assert.equal(demo.offers().find(o => o.id === '1').ok, false);
    assert.equal(demo.offers().find(o => o.id === '4').ok, true);
    assert.match(demo.check('1').reason, /Inscrição/);
    const previous = demo.check('4').confirmationId;
    assert.equal(demo.scan('unlinked').ok, true);
    assert.equal(demo.confirm(previous, 'antiga').ok, false);
    assert.equal(demo.offers().find(o => o.id === '1').ok, true);
    assert.match(demo.check('4').reason, /Go Runners/);
    assert.deepEqual(demo.stats('1'), {...emptyStats, checks: 1, unique: 1, refused: 1});
    assert.deepEqual(demo.stats('4'), {...emptyStats, checks: 2, unique: 1, refused: 1});
    assert.equal(demo.status('4').stock, demo.campaigns[3].stock);
    assert.equal(demo.status('4').budgetCents, demo.campaigns[3].budgetCents);
});

test('apenas a última escolha da leitura vale e a confirmação dura dois minutos', () => {
    let ms = Date.parse('2027-01-10T12:00:00Z');
    const demo = PassDemo.create({now: () => new Date(ms)});
    const stale = review(demo, '1');
    const current = demo.check('2').confirmationId;
    assert.notEqual(stale, current);
    assert.equal(demo.confirm(stale, 'antiga').ok, false);
    ms += 120000;
    assert.match(demo.confirm(current, 'tarde').reason, /expirada/);
    assert.equal(demo.confirm(current, 'tarde').ok, false);
    assert.equal(demo.stats('2').refused, 1);
    const retry = demo.check('2').confirmationId;
    ms += 119999;
    assert.equal(demo.confirm(retry, 'aceita').ok, true);
    assert.equal(demo.check('2').ok, false);
    assert.deepEqual(demo.offers(), []);
});

test('repetição após a entrega recupera o mesmo recibo e outra confirmação exige nova chave', () => {
    const demo = PassDemo.create();
    const kit = demo.campaigns[0];
    const confirmationId = review(demo, kit.id);
    const first = demo.confirm(confirmationId, 'r1');
    assert.equal(first.ok, true);
    assert.match(first.receipt.at, /Z$/);
    for (const key of ['event', 'operator', 'unit', 'role', 'organization', 'benefit', 'venue', 'name', 'quantity', 'kind', 'costCents']) {
        assert.equal(first.receipt[key], kit[key]);
    }
    assert.equal(first.receipt.campaignId, kit.id);
    assert.equal(demo.confirm(confirmationId, 'r2').ok, false);
    const other = review(demo, '2');
    assert.equal(demo.confirm(other, 'r1').ok, false);
    demo.toggle(kit.id);
    assert.equal(demo.confirm(confirmationId, 'r1').receipt, first.receipt);
    assert.equal(kit.used, 1);
    assert.equal(demo.status('2').used, 0);
    assert.deepEqual(demo.receipts, [first.receipt]);
    assert.deepEqual(demo.stats(kit.id), {...emptyStats, checks: 1, unique: 1, confirmed: 1});
    demo.toggle(kit.id);
    assert.match(demo.check(kit.id).reason, /Limite/);
});

test('a quarta tentativa é bloqueada e o histórico mostra os últimos recibos primeiro', () => {
    const demo = PassDemo.create();
    const water = demo.campaigns[1];
    const initial = water.stock;
    const issued = [1, 2, 3].map(n => redeem(demo, water.id, 'água-' + n));
    assert.equal(new Set(issued.map(r => r.id)).size, 3);
    demo.scan('ok');
    assert.match(demo.check(water.id).reason, /limite/i);
    assert.equal(demo.status(water.id).remaining, 0);
    assert.equal(demo.status(water.id).stock, initial - 3);
    assert.equal(water.stock, initial);
    assert.deepEqual(demo.receipts, issued.reverse());
    assert.deepEqual(demo.stats(water.id), {checks: 4, unique: 1, confirmed: 3, pending: 0, refused: 1});
});

test('uso livre exige nova leitura, respeita o intervalo e bloqueia estoque insuficiente', () => {
    let ms = Date.parse('2027-01-10T12:00:00Z');
    const demo = PassDemo.create({now: () => new Date(ms)});
    const c = demo.add({...demo.campaigns[2], name: '  Café  ', stock: '5', quantity: '2', cooldown: '60',
        used: 9, operator: 'intruso', unit: 'outra', organization: 'outra', role: 'outra'});
    assert.equal(c.name, 'Café');
    assert.equal(c.used, 0);
    for (const [key, value] of Object.entries(demo.context)) assert.equal(c[key], value);
    redeem(demo, c.id, 'a');
    assert.equal(demo.check(c.id).ok, false);
    demo.scan('ok');
    ms += 59999;
    assert.match(demo.check(c.id).reason, /Aguarde 1 s/);
    ms += 1;
    const ready = demo.check(c.id);
    assert.equal(ready.remaining, null);
    assert.equal(ready.stock, 3);
    assert.equal(demo.confirm(ready.confirmationId, 'b').ok, true);
    demo.scan('ok');
    ms += 60000;
    assert.match(demo.check(c.id).reason, /estoque/i);
    assert.equal(demo.status(c.id).stock, 1);
    assert.equal(demo.receipts.length, 2);
});

test('o orçamento desconta o custo por resgate, independentemente da quantidade', () => {
    const demo = PassDemo.create();
    const c = demo.add({...demo.campaigns[2], quantity: 3, stock: 120, costCents: 99, budgetCents: 200});
    redeem(demo, c.id, '1');
    assert.equal(demo.status(c.id).budgetCents, 101);
    redeem(demo, c.id, '2');
    assert.equal(demo.status(c.id).budgetCents, 2);
    assert.equal(demo.status(c.id).stock, 114);
    demo.scan('ok');
    assert.match(demo.check(c.id).reason, /Orçamento/);
    assert.equal(c.used, 2);
});

test('RP e tickets exigem vínculo, reservam uma vez e só contam como entregues após retorno do jogo', () => {
    const demo = PassDemo.create();
    const points = demo.campaigns[3];
    const ticket = demo.add({...points, kind: 'ticket', quantity: 2, stock: 2, name: 'Ingressos'});
    assert.equal(demo.settle('desconhecido').ok, false);
    for (const c of [points, ticket]) {
        demo.scan('unlinked');
        assert.equal(demo.check(c.id).confirmationId, null);
        const authorization = review(demo, c.id);
        const pending = demo.confirm(authorization, c.kind).receipt;
        assert.equal(pending.status, 'pendente');
        assert.deepEqual(demo.stats(c.id), {checks: 2, unique: 1, refused: 1, confirmed: 0, pending: 1});
        const reserved = demo.status(c.id);
        assert.equal(reserved.stock, c.stock - c.quantity);
        assert.equal(reserved.budgetCents, c.budgetCents - c.costCents);
        assert.equal(demo.confirm(authorization, c.kind).receipt, pending);
        assert.equal(demo.settle(pending.id).receipt, pending);
        assert.equal(demo.settle(pending.id).receipt.status, 'confirmado');
        assert.equal(demo.confirm(authorization, c.kind).receipt.status, 'confirmado');
        assert.deepEqual(demo.status(c.id), reserved);
        assert.deepEqual(demo.stats(c.id), {checks: 2, unique: 1, refused: 1, confirmed: 1, pending: 0});
    }
    assert.equal(demo.receipts.length, 2);
});

test('a confirmação revalida pausa, alteração da campanha e solicitação antes de consumir', () => {
    const demo = PassDemo.create();
    const {id} = demo.campaigns[0];
    const paused = review(demo, id);
    assert.equal(demo.toggle(id).active, false);
    assert.match(demo.confirm(paused, 'x').reason, /pausada/i);
    assert.equal(demo.toggle(id).active, true);
    const changed = demo.check(id).confirmationId;
    demo.toggle(id);
    demo.toggle(id);
    assert.match(demo.confirm(changed, 'y').reason, /mudou/);
    assert.equal(demo.confirm(demo.check(id).confirmationId, '   ').ok, false);
    assert.equal(demo.check('inexistente').ok, false);
    assert.equal(demo.toggle('inexistente'), null);
    assert.equal(demo.receipts.length, 0);
    assert.equal(demo.stats(id).refused, 2);
});

test('recusas agrupam motivos por campanha sem contabilizar a atualização do painel', () => {
    const demo = PassDemo.create();
    demo.scan('unregistered');
    const denied = demo.check('1');
    demo.check('1');
    demo.toggle('1');
    const paused = demo.check('1');
    demo.offers();
    demo.status('1');
    assert.deepEqual(demo.refusals('1'), [{reason: denied.reason, count: 2}, {reason: paused.reason, count: 1}]);
    assert.deepEqual(demo.refusals('2'), []);
    assert.equal(demo.stats('1').refused, 3);
});

test('campos inválidos não criam campanhas e datas seguem o calendário', () => {
    const demo = PassDemo.create();
    const valid = {...demo.campaigns[0], start: '2028-02-29', end: '2028-02-29', limit: '5'};
    for (const bad of [
        {name: '  '}, {event: ''}, {venue: null}, {benefit: ''}, {limit: 0}, {limit: 1.1}, {limit: ''},
        {name: 'a'.repeat(71)}, {limit: 1000001}, {stock: 1000001}, {quantity: 0}, {quantity: 151},
        {stock: -3}, {stock: true}, {stock: '2e2'}, {stock: Number.MAX_SAFE_INTEGER + 1},
        {costCents: -1}, {costCents: 100000001}, {budgetCents: 1.5}, {budgetCents: 100000001},
        {cooldown: -1}, {cooldown: 86401}, {audience: 'outro'}, {kind: 'outro'},
        {start: '2027-02-29'}, {start: '2028-2-25'}, {end: '2028-04-31'}, {end: '2028-02-28'}
    ]) assert.throws(() => demo.add({...valid, ...bad}), Error);
    assert.equal(demo.campaigns.length, 4);
    assert.equal(demo.add(valid).limit, 5);
});

test('vigência inclui o último dia inteiro em Brasília e é conferida novamente na confirmação', () => {
    let now = '2027-01-01T02:59:59.999Z';
    const demo = PassDemo.create({now: () => new Date(now)});
    const c = demo.add({...demo.campaigns[1], start: '2027-01-01', end: '2027-01-01'});
    demo.scan('ok');
    assert.match(demo.check(c.id).reason, /ainda não começou/);
    now = '2027-01-01T03:00:00.000Z';
    assert.equal(redeem(demo, c.id, 'início').at, now);
    now = '2027-01-02T02:59:59.999Z';
    const confirmationId = review(demo, c.id);
    now = '2027-01-02T03:00:00.000Z';
    assert.match(demo.confirm(confirmationId, 'expirado').reason, /encerrada/);
    assert.equal(c.used, 1);
});
