/* Guia de abertura do estudo anual. Cada chamada acompanha a edição em leitura. */
(() => {
  'use strict';
  const inteiro = new Intl.NumberFormat('pt-BR').format;
  const decimal = new Intl.NumberFormat('pt-BR', {minimumFractionDigits: 2, maximumFractionDigits: 2}).format;
  const sinal = n => (n < 0 ? '−' : n > 0 ? '+' : '') + decimal(Math.abs(n));
  const percentual = (n, d) => decimal(100 * n / d) + '%';
  const variacao = (a, b) => sinal(100 * (b - a) / a) + '%';
  const contagem = n => Number.isSafeInteger(n) && n >= 0;
  const positivo = n => contagem(n) && n > 0;
  const parte = (n, d) => contagem(n) && positivo(d) && n <= d;
  const lista = v => Array.isArray(v) ? v : [];
  const quadro = (data, serie, categoria) =>
    lista(data.comparacoes).find(x => x?.serie === serie && x.categoria === categoria)?.atual;
  const periodo = corte => /^2026-\d{2}-\d{2}$/.test(corte) && Number.isFinite(Date.parse(corte))
    && new Date(corte).toISOString().slice(0, 10) === corte ? corte.slice(5).split('-').reverse().join('/') : '';
  const edicao = data => data.anual_publicacao?.edicao ?? data.panorama_crescimento?.edicao;
  const vigente = (data, fonte) => positivo(edicao(data)) && fonte?.edicao === edicao(data)
    && fonte.corte === data.meta.corte;

  function calendario(data) {
    const r = data.meta?.anual_r2;
    const p = r?.pares;
    if (!periodo(data.meta?.corte) || r?.corte !== data.meta.corte || p?.corte !== r.corte
      || p.referencia !== r.corte.replace(/^2026/, '2025')) return {};
    const a = p.calendario?.[2025], b = p.calendario?.[2026];
    const totais = data.comparativo?.meses_completos;
    if (!positivo(a?.participacoes) || !positivo(b?.participacoes)
      || a.participacoes !== totais?.resultados_2025 || b.participacoes !== totais?.resultados_2026) return {};
    return {a, b, p};
  }

  // Somente os dois anos finais do painel. Os totais das 4 safras têm coberturas diferentes.
  function painel(data, eventos, pares) {
    const h = data.territorio?.historico;
    const linhas = lista(h?.painel);
    if (!vigente(data, h) || h.pareamento !== pares.pareamento || !linhas.length
      || ![h.anteriores, h.recentes, h.vinculados].every(Array.isArray)
      || h.recentes.length !== data.territorio.eventos.length) return;
    const anteriores = new Map(h.anteriores.filter(Array.isArray).map(e => [e[0], e]));
    const vinculos = new Map(pares.pares.map(x => [x?.ids?.[0], x?.ids?.[1]]));
    const usados = new Set();
    let a = 0, b = 0;
    for (const ids of linhas) {
      if (!Array.isArray(ids) || ids.length !== 4 || !ids.every(positivo)
        || vinculos.get(ids[2]) !== ids[3] || ids.some(id => usados.has(id))) return;
      for (let i = 0; i < 2; i++) {
        const e = anteriores.get(ids[i]);
        if (!positivo(e?.[6]) || !String(e[1]).startsWith(String(2023 + i) + '-')) return;
      }
      const ant = eventos.get(ids[2]), atual = eventos.get(ids[3]);
      if (!ant?.[1]?.startsWith('2025-') || !atual?.[1]?.startsWith('2026-')) return;
      ids.forEach(id => usados.add(id));
      a += ant[5];
      b += atual[5];
    }
    return {a, b, n: linhas.length};
  }

  // Mesma chave UF/município de territorio.js. Uma sede só entra uma vez por ano.
  function sedes(territorio, eventos) {
    const municipios = typeof window === 'undefined' ? [] : lista(window.MunicipiosAnual);
    if (!municipios.length || !Array.isArray(territorio.locais)) return;
    const chave = (uf, cidade) => uf + ':' + cidade.toLowerCase().normalize('NFD').replace(/[^a-z0-9]/g, '');
    const ibge = new Map(municipios.map(([id, uf, cidade]) => [chave(uf, cidade), id]));
    const a = new Set(), b = new Set();
    for (const [, data, , local] of eventos.values()) {
      const [uf, cidade] = territorio.locais[local] || [];
      if (typeof cidade !== 'string') continue;
      const id = ibge.get(chave(uf, cidade));
      if (id) (data.startsWith('2025-') ? a : b).add(id);
    }
    if (a.size && b.size) return {a: a.size, b: b.size};
  }

  function conclusoes(data = {}) {
    const {a, b, p} = calendario(data);
    if (!p) return [];
    const m = data.meta, corte = periodo(m.corte);
    const atual = `01/01 a ${corte} · 2026`;
    const ambos = `01/01 a ${corte} · 2025 e 2026`;
    const linhas = [];
    const incluir = (alvo, periodo, confianca, titulo, valor, base, limite) =>
      linhas.push({titulo, valor, base, limite, periodo, confianca, alvo});
    const antes = a.participacoes, agora = b.participacoes;

    if (positivo(a.com_concluintes) && positivo(b.com_concluintes) && a.com_concluintes <= antes && b.com_concluintes <= agora) {
      incluir('panorama', ambos, 'Consolidado',
        `As chegadas ${agora > antes ? 'cresceram' : agora < antes ? 'diminuíram' : 'ficaram estáveis'} na base nacional`,
        variacao(antes, agora),
        `De ${inteiro(antes)} para ${inteiro(agora)} chegadas. As provas com chegadas passaram de ${inteiro(a.com_concluintes)} para ${inteiro(b.com_concluintes)}.`,
        'A variação também reflete mudanças na cobertura. A mesma pessoa pode concluir várias provas.');
    }

    const c = p.coorte_pareada, pares = data.panorama_crescimento;
    const comparavel = positivo(c?.pares) && c.pares === lista(pares?.pares).length && pares.edicao === edicao(data)
      && positivo(pares.pareamento) && pares.pareamento === m.anual_r2.pares_execucao
      && positivo(c.concluintes_2025) && positivo(c.concluintes_2026)
      && c.concluintes_2025 <= antes && c.concluintes_2026 <= agora
      && [c.cresceram, c.cairam, c.iguais].every(contagem) && c.cresceram + c.cairam + c.iguais === c.pares;
    if (comparavel) {
      incluir('panorama-4', ambos, 'Comparável',
        `${inteiro(c.cresceram)} de ${inteiro(c.pares)} provas comparáveis ganharam público`,
        variacao(c.concluintes_2025, c.concluintes_2026),
        `O total dos pares passou de ${inteiro(c.concluintes_2025)} para ${inteiro(c.concluintes_2026)} chegadas. ${inteiro(c.cairam)} provas perderam público e ${inteiro(c.iguais)} mantiveram o volume.`,
        'Só entram provas com edições correspondentes nos dois anos. As maiores pesam mais na variação do total.');
    }

    const t = data.territorio;
    const eventos = new Map();
    if (vigente(data, t)) {
      for (const e of lista(t.eventos)) {
        if (Array.isArray(e) && positivo(e[5]) && typeof e[1] === 'string') eventos.set(e[0], e);
      }
    }
    const completos = vigente(data, t) && t.edicao === pares?.edicao && eventos.size === a.com_concluintes + b.com_concluintes;
    const h = completos && comparavel && painel(data, eventos, pares);
    if (h) {
      incluir('historico-3', ambos, 'Comparável',
        `${inteiro(h.n)} provas aparecem em quatro anos consecutivos`,
        variacao(h.a, h.b),
        `Nas provas acompanhadas de 2023 a 2026, as chegadas passaram de ${inteiro(h.a)} em 2025 para ${inteiro(h.b)} em 2026.`,
        'A exigência de quatro edições favorece provas com histórico contínuo. O percentual compara os dois últimos anos.');
    }

    const f = data.comparativo?.mulheres, sexo = quadro(data, 'sexo_2026', 'F');
    if (f?.denominador_2025 === antes && f.denominador_2026 === agora && sexo?.denominador === agora
      && f.contagem_2026 === sexo.numerador && parte(f.contagem_2025, antes) && parte(f.contagem_2026, agora)) {
      const pp = 100 * (f.contagem_2026 / agora - f.contagem_2025 / antes);
      incluir('panorama-2', ambos, 'Consolidado',
        `A participação feminina ${pp > 0 ? 'subiu' : pp < 0 ? 'caiu' : 'ficou estável'} no total de chegadas`,
        percentual(f.contagem_2026, agora),
        `${inteiro(f.contagem_2026)} de ${inteiro(agora)} chegadas em 2026. A parcela era de ${percentual(f.contagem_2025, antes)} em 2025 (${sinal(pp)} p.p.).`,
        'O denominador inclui também os resultados sem classificação de sexo.');
    }
    const km = quadro(data, 'distancias_detalhe', '5 km');
    if (parte(km?.numerador, km?.denominador) && km.denominador <= agora) {
      incluir('distancias', atual, 'Consolidado',
        km.numerador > km.denominador / 2 ? 'A faixa de 5 km reúne a maioria das chegadas de rua' : 'Quanto a faixa de 5 km representa nas ruas',
        percentual(km.numerador, km.denominador),
        `${inteiro(km.numerador)} de ${inteiro(km.denominador)} chegadas em percursos de rua com distância positiva.`,
        'A faixa começa em 5 km e termina antes dos 6 km. O agrupamento de até 5 km tem outra composição.');
    }
    const porte = m.porte, maiores = quadro(data, 'porte_concentracao', '10% maiores provas');
    if (porte?.fim === m.corte && porte.ano === 2026 && positivo(porte.provas)
      && porte.maiores_provas === Math.ceil(porte.provas / 10)
      && maiores?.numerador === porte.maiores_participacoes && maiores?.denominador === porte.participacoes
      && parte(porte.maiores_participacoes, porte.participacoes) && porte.participacoes <= agora) {
      incluir('porte-2', atual, 'Consolidado',
        'A fatia das chegadas nas 10% maiores provas de rua',
        percentual(porte.maiores_participacoes, porte.participacoes),
        `As ${inteiro(porte.maiores_provas)} maiores entre ${inteiro(porte.provas)} provas somaram ${inteiro(porte.maiores_participacoes)} de ${inteiro(porte.participacoes)} chegadas.`,
        'O ranking considera provas de rua elegíveis com chegadas e soma todos os percursos de cada prova.');
    }

    const geo = completos && sedes(t, eventos);
    if (geo) {
      incluir('geografia-9', ambos, 'Consolidado',
        `${geo.b > geo.a ? 'Mais municípios registraram' : geo.b < geo.a ? 'Menos municípios registraram' : 'O mesmo número de municípios registrou'} provas com chegadas`,
        `${inteiro(geo.b)} sedes`,
        `De ${inteiro(geo.a)} municípios em 2025 para ${inteiro(geo.b)} em 2026, com pelo menos uma chegada e sede identificada no IBGE.`,
        'O endereço é o da prova. Uma nova sede na base pode refletir uma coleta mais ampla.');
    }
    const faixa = anos => quadro(data, 'cobertura_idades_geral', `Faixas de ${anos} anos`);
    const dez = faixa(10), cinco = faixa(5);
    if ([dez, cinco].every(x => x?.denominador === agora && parte(x.numerador, agora))) {
      incluir('idades-2', atual, 'Consolidado',
        dez.numerador > cinco.numerador ? 'Faixas de dez anos permitem classificar mais chegadas' : 'Cobertura dos resultados por faixa etária',
        percentual(dez.numerador, agora),
        `${inteiro(dez.numerador)} de ${inteiro(agora)} chegadas têm idade classificável por década. Em faixas de cinco anos, a cobertura é de ${percentual(cinco.numerador, agora)}.`,
        'Quando só há uma faixa informada, ela precisa caber inteira no grupo analisado.');
    }
    const geral = m.inscricoes_geral, mediana = quadro(data, 'inscricoes_geral_resumo', 'Mediana');
    if (geral?.fim === m.corte && parte(geral.analisadas, geral.calendario) && geral.analisadas > 0
      && mediana?.numerador === geral.analisadas && /^\d+(\.\d+)?$/.test(geral.mediana)
      && Number(geral.mediana) > 0.01 && Number.isFinite(Number(geral.mediana)) && Number(mediana.valor) === Number(geral.mediana)) {
      incluir('inscricoes-geral', atual, 'Amostral',
        'Mediana do menor preço da inscrição geral',
        `R$ ${decimal(Number(geral.mediana))}`,
        `${inteiro(geral.analisadas)} de ${inteiro(geral.calendario)} provas elegíveis tinham preço geral identificado (${percentual(geral.analisadas, geral.calendario)}).`,
        'A oferta capturada pode variar por lote e kit. O valor pago por cada participante é desconhecido.');
    }

    const comportamento = data.comportamento_anual;
    const contas = lista(comportamento?.anos).find(x => x?.ano === 2026);
    const freq = lista(contas?.frequencia);
    if (vigente(data, comportamento) && contas?.chegadas === agora && parte(contas.vinculadas, agora)
      && positivo(contas.contas) && contas.contas <= contas.vinculadas && freq.length === 5
      && freq.every(contagem) && freq.reduce((total, n) => total + n, 0) === contas.contas) {
      const repetiram = contas.contas - freq[0];
      incluir('comportamento-2', atual, 'Exploratório',
        'Contas com resultados em duas ou mais provas',
        percentual(repetiram, contas.contas),
        `${inteiro(repetiram)} de ${inteiro(contas.contas)} contas vinculadas. As ${inteiro(contas.vinculadas)} chegadas vinculadas representam ${percentual(contas.vinculadas, agora)} do total nacional.`,
        'O grupo reúne contas com e-mail verificado e pode ter perfil diferente do conjunto dos corredores.');
    }
    if (linhas.length < 10) {
      const mapa = quadro(data, 'mapeamento_real', 'Provas mapeadas');
      if (parte(mapa?.numerador, mapa?.denominador)) {
        incluir('mapeamento', atual, 'Consolidado', 'Alcance do mapeamento de provas',
          percentual(mapa.numerador, mapa.denominador),
          `${inteiro(mapa.numerador)} de ${inteiro(mapa.denominador)} eventos com UF têm resultado, link ou situação conhecida.`,
          'Uma prova mapeada ainda pode estar sem coleta de resultados.');
      }
    }
    return linhas;
  }

  const quadros = {
    panorama: 'Panorama nacional',
    'panorama-4': 'Provas comparáveis',
    'historico-3': 'Painel de quatro anos',
    'panorama-2': 'Participação feminina',
    distancias: 'Distâncias de rua',
    'porte-2': 'Concentração por porte',
    'geografia-9': 'Municípios',
    'idades-2': 'Cobertura por idade',
    'inscricoes-geral': 'Inscrição geral',
    'comportamento-2': 'Frequência por conta',
    mapeamento: 'Mapeamento'
  };
  const confianca = {
    Consolidado: 'Valor conferido na base descrita. O alcance depende da cobertura do cadastro e da coleta.',
    Comparável: 'As mesmas provas aparecem nos períodos em análise. A seleção favorece eventos recorrentes.',
    Amostral: 'A informação existe para parte das provas. Os preços observados podem diferir dos demais.',
    Exploratório: 'O perfil das contas vinculadas pode afetar o resultado. É preciso validar a hipótese em outra base.'
  };
  const link = (id, texto) => `<a href="#${id}">${texto} <span aria-hidden="true">→</span></a>`;
  const rotuloEdicao = data => positivo(edicao(data)) ? 'Edição ' + edicao(data) : 'Edição em leitura';
  const citar = data => {
    const publicacao = data.anual_publicacao;
    const estado = publicacao?.estado === 'fixada' ? 'Referência fixa' : publicacao?.estado === 'arquivo' ? 'Arquivo' : '';
    const corte = periodo(data.meta?.corte);
    return [rotuloEdicao(data), positivo(publicacao?.pacote) && 'Pacote ' + publicacao.pacote, estado, corte && (corte === '31/12' ? 'Ano completo' : 'Ano parcial'),
      corte && `01/01 a ${corte} de 2026`].filter(Boolean).join(' · ');
  };

  function sintese(data, linhas) {
    const geral = linhas.find(x => x.alvo === 'panorama');
    const par = linhas.find(x => x.alvo === 'panorama-4');
    if (!geral || !par) return 'Cada conclusão indica o que foi medido, até onde vai a leitura e como chegar aos dados de origem.';
    const {a, b, p} = calendario(data);
    const c = p.coorte_pareada;
    const total = b.participacoes - a.participacoes;
    const delta = c.concluintes_2026 - c.concluintes_2025;
    if (total > 0 && delta > 0 && delta < total) {
      const pista='M 92 21 H 246 a 69 69 0 0 1 0 138 H 92 a 69 69 0 0 1 0 -138 Z';
      return `<span class="ae-pista" aria-hidden="true">
          <svg viewBox="0 0 338 180" fill="none" focusable="false">
            <rect x="7" y="5" width="324" height="170" rx="85" stroke="#484848"/>
            <rect x="13" y="11" width="312" height="158" rx="79" stroke="#484848"/>
            <path d="${pista}" stroke="#383838" stroke-width="12"/>
            <path d="${pista}" pathLength="100" stroke="var(--yellow)" stroke-width="12" stroke-dasharray="${100*delta/total} 100"/>
            <path d="M92 1v30" stroke="var(--paper)" stroke-width="2"/>
          </svg><b>${percentual(delta,total)}</b>
        </span><span><span class="ae-frase">As provas comparáveis responderam por <strong>${percentual(delta, total)} do aumento observado</strong>.</span>
          Das ${inteiro(total)} chegadas adicionais, ${inteiro(delta)} vieram do saldo dessas provas. O restante inclui mudanças de calendário e de cobertura.</span>`;
    }
    return `A base nacional teve um saldo de <strong>${inteiro(total)} chegadas</strong>. Nas provas comparáveis, o saldo foi de <strong>${inteiro(delta)}</strong>. A diferença inclui mudanças de calendário e de cobertura.`;
  }

  function resumo(data, linhas, esc) {
    return `<div class="ae-intro">
      <p class="ae-label">${citar(data)}</p>
      <p class="ae-lead">${sintese(data, linhas)}</p>
      <nav class="ae-links" aria-label="Como explorar o estudo">
        ${linhas.some(x => x.alvo === 'panorama-4') ? link('panorama-3', 'Origem do saldo') : ''}
        ${link('metodologia', 'Como ler os números')} ${link('roteiros', 'Roteiros de leitura')}
        ${link('confronto', 'Comparar')} ${link('exportacoes', 'Exportar dados')} ${link('edicoes', 'Edições')}
      </nav></div>
      ${linhas.length ? `<ol class="ae-achados">${linhas.map((x, i) => `<li>
        <div class="ae-contexto"><span class="ae-label">${String(i + 1).padStart(2, '0')} / ${esc(x.confianca)}</span>
          <span>${esc(x.periodo)}</span></div>
        <div class="ae-chamada"><strong>${esc(x.valor)}</strong><h3>${esc(x.titulo)}</h3></div>
        <p>${esc(x.base)}</p><p class="ae-limite">${esc(x.limite)}</p>
        ${link(x.alvo, quadros[x.alvo])}
      </li>`).join('')}</ol>` :
        '<p class="ae-limite">Os dados disponíveis nesta edição são insuficientes para conferir as conclusões. Consulte os quadros de origem.</p>'}`;
  }

  function universos(data) {
    const {a, b} = calendario(data), mapa = quadro(data, 'mapeamento_real', 'Provas mapeadas');
    if (![a, b].every(x => parte(x?.com_coleta, x?.cadastradas) && parte(x?.com_concluintes, x?.com_coleta))) return '';
    const series = [
      ['cadastradas', 'Provas cadastradas', 'Calendário brasileiro de eventos ativos no período, incluindo rua e trail.'],
      ['com_coleta', 'Com resultado coletado', 'Basta uma linha de resultado. A lista pode estar incompleta.'],
      ['com_concluintes', 'Com chegada elegível', 'Ao menos um resultado atende aos critérios de conclusão.'],
      ['participacoes', 'Chegadas', 'Soma de resultados homologados de concluintes em situação final válida.']
    ];
    return `<div class="ae-universos">
      <h3>Do calendário às chegadas</h3>
      <p>Usamos a data final da prova e excluímos cópias confirmadas. Os dois períodos vão de 01/01 a ${periodo(data.meta.corte)}.</p>
      <dl>${series.map(([campo, titulo, descricao]) => `<div>
        <dt>${titulo}</dt>
        <dd><span>2025 <b>${inteiro(a[campo])}</b></span><span>2026 <b>${inteiro(b[campo])}</b></span></dd>
        <dd>${descricao}</dd>
      </div>`).join('')}</dl>
      <p>${link('coleta', 'Coleta')} inclui cadastros sem UF reconhecida. Já o ${link('mapeamento', 'mapeamento')} conta uma prova com UF quando há resultado, link ou situação conhecida, mesmo sem coleta.
        ${parte(mapa?.numerador, mapa?.denominador) ? `Em 2026, são <b>${inteiro(mapa.numerador)} de ${inteiro(mapa.denominador)}</b> (${percentual(mapa.numerador, mapa.denominador)}).` : ''}</p>
    </div>`;
  }

  function revisao(data) {
    const {a} = calendario(data);
    const ate = periodo(data.meta?.corte);
    return `<div class="ae-revisao">
      <h3>O que mudou desde a publicação de 2025?</h3>
      <p>O estudo anterior citava cerca de <b>5,3 milhões de concluintes</b> no ano completo.
      ${a ? `Nesta edição, a base revisada soma <b>${inteiro(a.participacoes)} chegadas</b> entre 01/01 e ${ate} de 2025, no mesmo intervalo de 2026.` : ''}
      Uma pessoa que completou três provas soma três chegadas. Resultados incorporados depois da publicação, correções e exclusões de duplicidades podem alterar a série, mesmo no ano completo.</p>
      <p>O material de 2025 também citava <b>84,1% de provas mapeadas</b>. A base de cálculo original permanece desconhecida. Comparar diretamente esse percentual ao atual misturaria critérios de cobertura.</p>
      ${link('fontes', 'Consultar fontes e critérios')}
    </div>`;
  }

  function glossario() {
    const termos = [
      ['Prova e percurso', 'Um evento pode oferecer várias distâncias. Em Distâncias, contamos chegadas de rua em percursos com distância positiva. Em Porte, reunimos todos os percursos de cada prova de rua elegível ao ranking.'],
      ['Participação e conta', 'Cada chegada gera uma participação. Só identificamos a repetição entre provas nos resultados ligados a contas com e-mail verificado e vínculo sem contestação.'],
      ['Provas comparáveis', 'Exigimos par único por município, UF e tipo, com diferença sazonal de até 90 dias. Priorizamos vínculos cadastrados, exceto circuitos, e depois o nome normalizado. Se ambos os nomes trazem a edição, elas precisam ser consecutivas.'],
      ['Cobertura por idade', 'Usamos a idade em 31/12 do ano da prova ou um intervalo inteiramente contido na faixa. Melhor cobertura pode elevar contagens mesmo sem mudança de perfil.'],
      ['Preço de entrada e preço geral', 'A entrada considera a menor oferta válida. A categoria geral exige uma opção identificada para o público geral ou adulto. A mediana é o valor central dos preços ordenados, sem somar taxas.'],
      ['Variação e pontos percentuais', 'A variação divide o saldo pelo valor inicial. Uma parcela que passa de 40% para 50% sobe 10 pontos percentuais (p.p.) e cresce 25% em termos relativos. Calculamos antes de arredondar.']
    ];
    return `<div class="ae-glossario"><h3>Glossário e critérios</h3>
      ${termos.map(([titulo, texto]) => `<details><summary>${titulo}</summary><p>${texto}</p></details>`).join('')}
    </div>`;
  }

  function metodologia(data, linhas) {
    return `<p class="ae-lead">O calendário conta eventos. Os resultados contam chegadas. A recorrência acompanha contas vinculadas. Confira qual é a base antes de comparar dois números.</p>
      ${universos(data)}
      <div class="ae-confianca">
        <h3>O que indica a classificação de confiança?</h3>
        <p>Cada classificação descreve o alcance da evidência de cada conclusão. Uma base consolidada pode ter cobertura parcial do mercado.</p>
        <dl>${Object.entries(confianca).map(([classe, texto]) => `<div><dt>${classe}</dt><dd>${texto}</dd></div>`).join('')}</dl>
      </div>
      <div class="ae-metodos">${revisao(data)}${glossario()}</div>
      <details class="ae-equipe">
        <summary>Equipe editorial · Conferência da edição</summary>
        <p>${citar(data)} · ${linhas.length} conclusões disponíveis. A cada consolidação, o resumo recalcula os indicadores e verifica a presença das bases de origem.
        ${linhas.length < 8 ? '<b>O resumo tem menos de oito conclusões. Verifique as bases antes da publicação.</b>' : ''}
        Antes da aprovação editorial, confira os títulos, os quadros, os denominadores e a classificação de confiança para esta edição.</p>
        <div class="ae-links">${link('edicoes', 'Rever edições')} ${link('plano-anual', 'Acompanhar pendências')}</div>
      </details>`;
  }

  function render(root, {data, section, esc}) {
    const linhas = conclusoes(data).filter(x => root.getElementById(x.alvo));
    const template = document.createElement('template');
    template.innerHTML = section('resumo', '00', 'Resumo executivo', '', resumo(data, linhas, esc))
      + section('metodologia', '00', 'Como interpretar o estudo?', '', metodologia(data, linhas));
    Array.from(template.content.children).forEach((el, i) => {
      el.classList.add('ae-page');
      el.dataset.label = i === 0 ? 'Resumo executivo' : 'Universos e metodologia';
    });
    root.append(template.content);
  }

  const api = {conclusoes, render};
  if (typeof module !== 'undefined' && module.exports) module.exports = api;
  if (typeof window !== 'undefined') window.AberturaAnual = api;
})();
