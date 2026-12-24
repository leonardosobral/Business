'use strict';
const {test} = require('node:test');
const assert = require('node:assert/strict');
const {especiais, precos, simular} = require('./modelo.cjs');
const anual = 'brasil-2026', passe = 'passe-2027', combo = 'combo-2027', trio = 'trio-2027';
const conta = 'exemplo';
const selecao = ['elas', 'meias', 'maratonas'];
const publicacoes = selecao.map(id => ({id, ano: 2027, status: 'PUBLICADO'}));
const beneficio = {conta, produto_codigo:'anual-2026', status:'ELIGIBLE', percentual:50, origemAtiva:true, vigente:true};
const pedido = (oferta, dados = {}) => ({conta, pedido:'teste-' + oferta, oferta, pago:precos[oferta], status:'PAGO', ...dados});
const sim = (oferta, dados = {}) => simular({conta, oferta, publicacoes, ...dados});

test('cotação interna discrimina o anual e o passe', () => {
  for (const [id, valor, incluiAnual, incluiPasse] of [
    [anual,19900,true,false], [passe,39900,false,true], [combo,49900,true,true],
    [trio,24900,false,false], ['elas',9900,false,false]
  ]) {
    const r = sim(id, id === trio ? {selecao} : {});
    assert.equal(r.simulacao, true);
    assert.equal(r.diferenca, valor);
    assert.equal(r.situacao, 'ESTIMATIVA');
    assert.equal(r.incluiAnual, incluiAnual);
    assert.equal(r.incluiPasse, incluiPasse);
    assert.equal(r.desconto + r.credito, 0);
  }
  assert.deepEqual(sim(anual).especiaisPublicados, []);
});

test('o passe abrange apenas especiais publicados no ano da coleção', () => {
  const futuros = especiais.map(id => ({id, ano:2027, status:'PREVISTO'}));
  const recorte = [...publicacoes, ...futuros, publicacoes[0],
    {id:'interior', ano:2028, status:'PUBLICADO'}, {id:'longevidade', ano:2026, status:'PUBLICADO'},
    {id:anual, ano:2027, status:'PUBLICADO'}];
  for (const id of [passe, combo]) {
    assert.deepEqual(simular({conta, oferta:id}).especiaisPublicados, []);
    assert.deepEqual(sim(id, {publicacoes:recorte}).especiaisPublicados, selecao);
  }
  for (const id of ['interior','organizadores','precos']) {
    assert.throws(() => sim(id, {publicacoes:recorte}), /publicações/);
    assert.throws(() => sim(passe, {publicacoes:recorte, compras:[pedido(id)]}), /histórico/);
  }
});

test('trio exige exatamente três especiais já publicados e distintos', () => {
  assert.deepEqual(sim(trio, {selecao}).especiaisPublicados, selecao);
  for (const itens of [[], ['elas','meias'], ['elas','elas','meias'], [...selecao,'interior'],
    ['elas','meias',anual], ['elas','meias','precos']]) {
    assert.throws(() => sim(trio, {selecao:itens}), /trio|publicações/);
  }
  assert.throws(() => sim(passe, {selecao}), /trio/);
  assert.throws(() => sim(trio, {selecao, compras:[pedido('elas')]}), /ainda não tem/);
});

test('ABRACEO reduz somente o anual avulso e não acumula benefícios', () => {
  const beneficios = [beneficio, {...beneficio}];
  assert.equal(sim(anual, {beneficios}).diferenca, 9950);
  for (const oferta of [passe, combo, 'elas', trio]) {
    const r = sim(oferta, {beneficios, selecao:oferta === trio ? selecao : []});
    assert.equal(r.desconto, 0);
    assert.equal(r.diferenca, precos[oferta]);
  }
  assert.deepEqual(sim(combo, {beneficios}).alternativa, {ofertas:[anual,passe], diferenca:49850});
});

test('benefício sem confirmação, de terceiro, de outra edição ou revogado não se aplica', () => {
  for (const dados of [{conta:'outra'}, {status:'REVOKED'}, {percentual:100}, {origemAtiva:false},
    {vigente:false}, {vigente:undefined}, {produto_codigo:'anual-2025'}]) {
    assert.equal(sim(anual, {beneficios:[{...beneficio,...dados}]}).diferenca, 19900);
  }
});

test('upgrade pelo valor pago funciona nos dois sentidos', () => {
  for (const [adquirido, faltante, saldo] of [[anual,passe,30000], [passe,anual,10000]]) {
    const compras = [pedido(adquirido)];
    assert.equal(sim(combo, {compras}).diferenca, saldo);
    assert.deepEqual(sim(faltante, {compras}).alternativa, {ofertas:[combo], diferenca:saldo});
  }
  const compras = [pedido(anual, {pago:9950})];
  const r = sim(combo, {compras, beneficios:[beneficio]});
  assert.equal(r.credito, 9950);
  assert.equal(r.diferenca, 39950);
  assert.deepEqual(r.alternativa, {ofertas:[passe], diferenca:39900});
});

test('avulsos e trio entram pelo valor efetivo na migração para o passe ou o combo', () => {
  assert.equal(sim(passe, {compras:[pedido('elas')]}).diferenca, 30000);
  const compras = [pedido(trio, {selecao})];
  assert.equal(sim(passe, {compras}).diferenca, 15000);
  assert.equal(sim(combo, {compras}).diferenca, 25000);
  compras.push(pedido(passe, {pago:15000}));
  assert.equal(sim(combo, {compras}).diferenca, 10000);
});

test('pedido pendente, recusado, estornado ou de outra conta não gera crédito', () => {
  for (const dados of [{status:'PENDENTE'}, {status:'RECUSADO'}, {status:'ESTORNADO'}, {conta:'outra'}]) {
    assert.equal(sim(combo, {compras:[pedido(anual,dados)]}).diferenca, 49900);
  }
});

test('a mesma leitura não volta à cobrança, inclusive nos próximos lançamentos', () => {
  const compras = [pedido(combo)];
  for (const oferta of [anual,passe,combo,'elas',trio]) {
    const r = sim(oferta,{compras,selecao:oferta === trio ? selecao : []});
    assert.equal(r.situacao, 'JA_INCLUIDO');
    assert.equal(r.diferenca, 0);
  }
  assert.equal(sim('interior', {compras, publicacoes:[{id:'interior', ano:2027, status:'PUBLICADO'}]}).situacao, 'JA_INCLUIDO');
  assert.equal(sim('elas', {compras:[pedido(trio, {selecao})]}).diferenca, 0);
});

test('saturação do crédito exige revisão e não cria saldo negativo', () => {
  const compras = especiais.slice(0,5).map(id => pedido(id));
  const r = sim(passe, {compras, publicacoes:especiais.map(id => ({id, ano:2027, status:'PUBLICADO'}))});
  assert.equal(r.diferenca, 0);
  assert.equal(r.credito, 39900);
  assert.equal(r.situacao, 'REVISAR_MIGRACAO');
});

test('recusa créditos duplicados, entradas imprecisas e identificadores estranhos', () => {
  for (const valor of [0, -1, 1.25, 20000, NaN, '19900']) {
    assert.throws(() => sim(combo, {compras:[pedido(anual, {pago:valor})]}), /valor/);
  }
  for (const compras of [[pedido(anual),pedido(anual)], [pedido(anual),pedido(anual,{status:'ESTORNADO'})],
    [pedido('elas'),pedido(trio,{selecao})], [pedido(anual),pedido(anual,{pedido:'outro'})]]) {
    assert.throws(() => sim(combo,{compras}), /identificação|repetid/);
  }
  assert.throws(() => sim(combo, {conta:''}), /conta/);
  for (const id of ['brasil-2025','anual-2026','__proto__','constructor']) assert.throws(() => sim(id), /Oferta/);
});
