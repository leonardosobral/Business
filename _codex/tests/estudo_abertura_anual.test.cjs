// node --test _codex/tests/estudo_abertura_anual.test.cjs
'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const {conclusoes, render} = require('../../estudo/anual/abertura.js');

function amostra(edicao = 10, fim = '12-16') {
  const corte = '2026-' + fim, pareamento = edicao - 1;
  const calendario = {
    2025: {participacoes: 500, com_concluintes: 2, com_coleta: 3, cadastradas: 5},
    2026: {participacoes: 600, com_concluintes: 3, com_coleta: 4, cadastradas: 6}
  };
  const coorte_pareada = {pares: 2, cresceram: 1, cairam: 1, iguais: 0,
    concluintes_2025: 500, concluintes_2026: 520};
  const pares = {calendario, coorte_pareada, corte, referencia: '2025-' + fim};
  const eventos = [
    [3, '2025-05-10', 'A', 0, 1, 200], [4, '2026-05-10', 'A', 0, 1, 240],
    [5, '2025-03-03', 'B', 0, 1, 300], [6, '2026-03-04', 'B', 0, 1, 280],
    [7, '2026-04-06', 'C', 1, 1, 80], [8, '2026-04-09', 'D', 2, 1, 0]
  ];
  const metrica = (serie, categoria, numerador, denominador, valor) =>
    ({serie, categoria, atual: {numerador, denominador, valor}});
  return {
    anual_publicacao: {edicao, recente: edicao, estado: 'pronta'},
    meta: {corte, anual_r2: {corte, pares, pares_execucao: pareamento},
      porte: {fim: corte, ano: 2026, provas: 3, participacoes: 550, maiores_provas: 1, maiores_participacoes: 220},
      inscricoes_geral: {fim: corte, mediana: '82.0000', analisadas: 2, calendario: 5}},
    comparativo: {meses_completos: {resultados_2025: 500, resultados_2026: 600},
      mulheres: {contagem_2025: 200, contagem_2026: 300, denominador_2025: 500, denominador_2026: 600}},
    panorama_crescimento: {edicao, pareamento, pares: [{ids: [3, 4]}, {ids: [5, 6]}]},
    territorio: {edicao, corte, locais: [['SP', 'São Paulo'], ['SP', 'Santos'], ['PR', 'Outra']], eventos,
      historico: {edicao, corte, pareamento, painel: [[1, 2, 3, 4]], vinculados: [4], recentes: eventos.map(e => [e[0]]),
        anteriores: [[1, '2023-05-10', 'A', 'SP', 'São Paulo', 1, 100], [2, '2024-05-10', 'A', 'SP', 'São Paulo', 1, 150]]}},
    comportamento_anual: {edicao, corte, anos: [{ano: 2026, contas: 10, vinculadas: 45, chegadas: 600, frequencia: [5, 2, 2, 1, 0]}]},
    comparacoes: [
      metrica('sexo_2026', 'F', 300, 600),
      metrica('porte_concentracao', '10% maiores provas', 220, 550),
      metrica('distancias_detalhe', '5 km', 320, 560),
      metrica('cobertura_idades_geral', 'Faixas de 10 anos', 531, 600, '88.5000'),
      metrica('cobertura_idades_geral', 'Faixas de 5 anos', 465, 600),
      metrica('inscricoes_geral_resumo', 'Mediana', 2, 2, '82'),
      metrica('mapeamento_real', 'Provas mapeadas', 4, 5)
    ]
  };
}

function municipios(t) {
  const original = global.window;
  global.window = {MunicipiosAnual: [[1, 'SP', 'Sao Paulo'], [2, 'SP', 'Santos'], [3, 'PR', 'Outra']]};
  t.after(() => { if (original) global.window = original; else delete global.window; });
}

test('dez conclusões com evidência, limites, fonte e unidade, em texto puro para exportação', t => {
  municipios(t);
  const dados = amostra(), anterior = structuredClone(dados);
  const linhas = conclusoes(dados);
  assert.deepEqual(dados, anterior);
  assert.deepEqual(linhas.map(x => x.alvo), ['panorama', 'panorama-4', 'historico-3', 'panorama-2',
    'distancias', 'porte-2', 'geografia-9', 'idades-2', 'inscricoes-geral', 'comportamento-2']);
  assert.deepEqual(linhas.map(x => x.valor), ['+20,00%', '+4,00%', '+20,00%', '50,00%',
    '57,14%', '40,00%', '2 sedes', '88,50%', 'R$ 82,00', '50,00%']);
  assert.deepEqual([...new Set(linhas.map(x => x.confianca))],
    ['Consolidado', 'Comparável', 'Amostral', 'Exploratório']);
  assert.match(linhas[2].base, /200 em 2025 para 240 em 2026/);
  assert.match(linhas[3].base, /\+10,00 p\.p\./);
  assert.match(linhas[7].base, /77,50%/);
  assert.match(linhas[9].base, /5 de 10 contas.*7,50%/);
  for (const x of linhas) {
    assert.deepEqual(Object.keys(x), ['titulo', 'valor', 'base', 'limite', 'periodo', 'confianca', 'alvo']);
    assert.match(x.periodo, /16\/12.*2026/);
    assert.ok(Object.values(x).every(v => typeof v === 'string' && v && !/[<>#]|undefined|NaN/.test(v)));
  }
});

test('uma nova consolidação altera corte, sentido da variação e amostra sem reutilizar a edição anterior', () => {
  const dados = amostra(12, '12-31');
  dados.meta.anual_r2.pares.calendario[2025].participacoes = 750;
  dados.comparativo.meses_completos.resultados_2025 = 750;
  dados.comparativo.mulheres.denominador_2025 = 750;
  dados.comparativo.mulheres.contagem_2025 = 450;
  dados.comportamento_anual.anos[0].frequencia = [6, 1, 1, 1, 1];
  const linhas = conclusoes(dados);
  assert.ok(linhas.every(x => x.periodo.includes('31/12')));
  assert.match(linhas[0].titulo, /diminuíram/);
  assert.equal(linhas[0].valor, '−20,00%');
  assert.match(linhas.find(x => x.alvo === 'panorama-2').titulo, /caiu/);
  assert.equal(linhas.find(x => x.alvo === 'comportamento-2').valor, '40,00%');
});

test('o arquivo anterior à série histórica usa o mapeamento daquela edição', t => {
  municipios(t);
  const dados = amostra(9);
  dados.anual_publicacao = {edicao: 9, recente: 10, estado: 'arquivo'};
  delete dados.territorio.historico;
  const linhas = conclusoes(dados);
  assert.equal(linhas.length, 10);
  assert.equal(linhas.at(-1).alvo, 'mapeamento');
  assert.equal(linhas.at(-1).valor, '80,00%');
  assert.ok(!linhas.some(x => x.alvo === 'historico-3'));
});

test('omite bases ausentes, de outra edição, inconsistentes ou sem denominador', () => {
  const dados = amostra();
  dados.territorio.historico.pareamento++;
  dados.comportamento_anual.edicao++;
  dados.meta.inscricoes_geral.mediana = null;
  dados.meta.porte.maiores_provas = 2;
  dados.comparacoes.find(x => x.serie === 'distancias_detalhe').atual.denominador = 0;
  const alvos = conclusoes(dados).map(x => x.alvo);
  assert.deepEqual(alvos, ['panorama', 'panorama-4', 'panorama-2', 'idades-2', 'mapeamento']);
  dados.meta.anual_r2.pares.corte = '2026-10-10';
  assert.deepEqual(conclusoes(dados), []);
  assert.deepEqual(conclusoes({}), []);
  assert.deepEqual(conclusoes(amostra(20, '02-30')), []);
});

test('seções de abertura usam o leitor, apontam para as fontes e separam a revisão interna', t => {
  municipios(t);
  const original = global.document;
  const children = [0, 1].map(() => ({dataset: {}, classList: {add(v) { assert.equal(v, 'ae-page'); }}}));
  const template = {content: {children}};
  global.document = {createElement: name => { assert.equal(name, 'template'); return template; }};
  t.after(() => { if (original) global.document = original; else delete global.document; });
  const secoes = [], fragmentos = [];
  const root = {getElementById: id => id !== 'idades-2', append: v => fragmentos.push(v)};
  const helpers = {data: amostra(), esc: String, section(id, n, titulo, descricao, body) {
    assert.equal(n, '00');
    secoes.push(id);
    return body;
  }};
  Object.assign(helpers.data.anual_publicacao, {estado: 'fixada', pacote: 3});
  render(root, helpers);
  assert.match(template.innerHTML, /Edição 10 · Pacote 3 · Referência fixa/);
  assert.deepEqual(secoes, ['resumo', 'metodologia']);
  assert.deepEqual(fragmentos, [template.content]);
  assert.deepEqual(children.map(c => c.dataset.label), ['Resumo executivo', 'Universos e metodologia']);
  const html = template.innerHTML;
  assert.match(html, /20,00% do aumento observado/);
  assert.match(html, /5,3 milhões.*concluintes/);
  assert.match(html, /84,1%.*base de cálculo original permanece desconhecida/);
  assert.match(html, /<details class="ae-equipe">/);
  for (const id of ['metodologia', 'roteiros', 'confronto', 'exportacoes', 'edicoes', 'panorama-3',
    'panorama-4', 'panorama', 'historico-3', 'inscricoes-geral', 'geografia-9', 'coleta', 'mapeamento', 'fontes']) {
    assert.ok(html.includes('href="#' + id + '"'), id);
  }
  assert.doesNotMatch(html, /href="#idades-2"|NaN|undefined/);
  helpers.data = {};
  render(root, helpers);
  assert.match(template.innerHTML, /insuficientes/);
  assert.doesNotMatch(template.innerHTML, /NaN|undefined/);
});
