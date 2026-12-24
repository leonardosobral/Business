'use strict';

// Proposta para a equipe. Sem cadastro de produtos, reserva, cobrança ou concessão de acesso.
const ANUAL = 'brasil-2026';
const PASSE = 'passe-2027';
const COMBO = 'combo-2027';
const TRIO = 'trio-2027';
const especiais = Object.freeze([
  'elas', 'meias', 'maratonas', 'interior', 'longevidade', 'calendario', 'organizadores', 'precos'
]);
const precos = Object.freeze({
  [ANUAL]: 19900, [PASSE]: 39900, [COMBO]: 49900, [TRIO]: 24900,
  ...Object.fromEntries(especiais.map(id => [id, 9900]))
});

function validarOferta(oferta) {
  if (typeof oferta !== 'string' || !Object.hasOwn(precos, oferta)) throw Error('Oferta desconhecida.');
}

function validarSelecao(oferta, selecao) {
  if (!Array.isArray(selecao) || selecao.length !== (oferta === TRIO ? 3 : 0) ||
      new Set(selecao).size !== selecao.length || !selecao.every(id => especiais.includes(id))) {
    throw Error('Só o trio admite uma seleção de três especiais distintos.');
  }
}

// Histórico hipotético já conciliado, com uma linha por pedido e o valor líquido daquela compra.
function historico(conta, compras) {
  const pedidos = new Set(), avulsos = new Set();
  let anual = false, passe = false, combo = false, pagoAnual = 0, pagoEspeciais = 0;
  for (const compra of compras) {
    if (compra.conta !== conta) continue;
    const {pedido, oferta, pago, selecao = []} = compra;
    if (typeof pedido !== 'string' || !pedido.trim() || pedidos.has(pedido)) {
      throw Error('Conferir identificação do pedido conciliado.');
    }
    pedidos.add(pedido);
    if (compra.status !== 'PAGO') continue;
    validarOferta(oferta);
    validarSelecao(oferta, selecao);
    if (!Number.isSafeInteger(pago) || pago <= 0 || pago > precos[oferta]) {
      throw Error('Conferir valor do pedido conciliado.');
    }
    if (oferta === ANUAL) {
      if (anual) throw Error('Compra anual repetida.');
      anual = true;
      pagoAnual = pago;
    } else if (oferta === COMBO) {
      if (combo) throw Error('Combo repetido.');
      combo = true;
    } else {
      if (oferta === PASSE) {
        if (passe) throw Error('Passe repetido.');
        passe = true;
      } else {
        for (const id of oferta === TRIO ? selecao : [oferta]) {
          if (avulsos.has(id)) throw Error('Especial repetido no histórico.');
          avulsos.add(id);
        }
      }
      pagoEspeciais += pago;
    }
  }
  if (combo && anual && passe) throw Error('Conta com pagamento redundante do combo.');
  return {anual: anual || combo, passe: passe || combo, avulsos, pagoAnual, pagoEspeciais};
}

function simular({conta, oferta, selecao = [], publicacoes = [], compras = [], beneficios = []}) {
  if (typeof conta !== 'string' || !conta.trim()) throw Error('Identifique uma conta fictícia.');
  validarOferta(oferta);
  validarSelecao(oferta, selecao);
  const {anual, passe, avulsos, pagoAnual, pagoEspeciais} = historico(conta, compras);
  const publicados = especiais.filter(id => publicacoes.some(p =>
    p.id === id && p.ano === 2027 && p.status === 'PUBLICADO'));
  if ([...avulsos].some(id => !publicados.includes(id))) {
    throw Error('Conferir a publicação de 2027 de cada especial no histórico.');
  }
  const incluiPasse = oferta === COMBO || oferta === PASSE;
  const incluiAnual = oferta === COMBO || oferta === ANUAL;
  const titulos = incluiPasse ? publicados : oferta === TRIO ? selecao : incluiAnual ? [] : [oferta];
  if (titulos.some(id => !publicados.includes(id))) throw Error('Especial fora das publicações de 2027.');
  const coberto = id => passe || avulsos.has(id);
  const repetida = incluiPasse ? passe && (!incluiAnual || anual)
    : incluiAnual ? anual : titulos.every(coberto);
  if (oferta === TRIO && !repetida && titulos.some(coberto)) {
    throw Error('Escolha três especiais que a conta ainda não tem.');
  }

  // A elegibilidade real será conferida no servidor. Aqui a validade é uma hipótese do cenário.
  const elegivel = beneficios.some(b => b.conta === conta && b.produto_codigo === 'anual-2026' &&
    b.percentual === 50 && b.status === 'ELIGIBLE' && b.origemAtiva === true && b.vigente === true);
  const anualSeparado = elegivel ? precos[ANUAL] / 2 : precos[ANUAL];
  const tabela = precos[oferta];
  const desconto = oferta === ANUAL && !repetida ? tabela - anualSeparado : 0;
  const saldoPago = incluiPasse ? pagoEspeciais + (incluiAnual ? pagoAnual : 0) : 0;
  const credito = repetida ? 0 : Math.min(tabela, saldoPago);
  const diferenca = repetida ? 0 : tabela - desconto - credito;
  const resultado = {
    oferta, simulacao: true, tabela, desconto, credito, diferenca,
    situacao: repetida ? 'JA_INCLUIDO' : diferenca === 0 ? 'REVISAR_MIGRACAO' : 'ESTIMATIVA',
    incluiAnual, incluiPasse, especiaisPublicados: [...titulos]
  };

  // Comparar propostas distintas, sem aplicar o benefício do anual ao combo.
  if (oferta === COMBO && !repetida) {
    const separados = (anual ? 0 : anualSeparado) + (passe ? 0 : Math.max(0, precos[PASSE] - pagoEspeciais));
    if (separados < diferenca) resultado.alternativa = {
      ofertas: [anual ? null : ANUAL, passe ? null : PASSE].filter(Boolean),
      diferenca: separados
    };
  } else if ((oferta === ANUAL && passe && !anual) || (oferta === PASSE && anual && !passe)) {
    const migracao = Math.max(0, precos[COMBO] - pagoAnual - pagoEspeciais);
    if (migracao < diferenca) resultado.alternativa = {ofertas: [COMBO], diferenca: migracao};
  }
  return resultado;
}

module.exports = {especiais, precos, simular};

if (require.main === module) {
  const conta = 'exemplo';
  const beneficio = {conta, produto_codigo: 'anual-2026', percentual: 50, status: 'ELIGIBLE', origemAtiva: true, vigente: true};
  const compras = [{conta, pedido: 'exemplo-1', oferta: ANUAL, pago: precos[ANUAL], status: 'PAGO'}];
  const reais = valor => (valor / 100).toLocaleString('pt-BR', {style: 'currency', currency: 'BRL'});
  console.log('Simulação interna · sem oferta pública ou cobrança');
  for (const cenario of [{oferta: ANUAL}, {oferta: PASSE}, {oferta: COMBO},
    {oferta: COMBO, compras}, {oferta: ANUAL, beneficios: [beneficio]}, {oferta: COMBO, beneficios: [beneficio]}]) {
    const r = simular({conta, ...cenario});
    console.log(r.oferta, cenario.compras ? 'com o anual' : cenario.beneficios ? 'ABRACEO' : 'avulso',
      reais(r.diferenca), r.alternativa ? '· separados ' + reais(r.alternativa.diferenca) : '');
  }
}
