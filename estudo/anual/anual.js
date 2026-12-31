(function () {
  'use strict';
  // Adaptação exclusiva do rascunho. O leitor comum continua responsável pelas
  // séries, validações, gráficos, filtros, tabelas de origem e arquivos CSV.
  const reader = window.EstudoParcial;
  const revisao = window.LeituraAnual?.revisao===true;
  const {escape: esc, format: fmt} = window.EstudoData;
  const main = document.getElementById('content');
  const bar = document.querySelector('.reader-bar');
  const tabs = bar.querySelector('nav');
  const index = document.getElementById('summary');
  const continuous = document.getElementById('continuous');
  const groups = [
    ['Guia', ['resumo','metodologia','roteiros','confronto','exportacoes','edicoes']],
    ['Panorama', ['panorama', 'representatividade', 'comparador', 'organizadores', 'historico']],
    ['Quem corre', ['idades', 'publicos', 'geracoes', 'perfil', 'comportamento', 'mulheres']],
    ['Distâncias e ritmo', ['distancias', 'meias', 'ritmo', 'ritmo42-trabalho', 'faixas']],
    ['Geografia', ['geografia','mercados']],
    ['Calendário', ['calendario', 'impacto', 'porte', 'inscricoes-geral', 'inscricoes']],
    ['Maratonas', ['maratonas', 'maratonas-sedes', 'maratonas-perfil', 'maratonas-meias', 'maratonas-maiores']],
    [revisao?'Fontes e revisão':'Fontes e critérios', ['fontes', 'mapeamento', 'coleta', 'maratonas-revisao', 'plano-anual']]
  ];
  const names = {
    panorama:'Chegadas em 2025 e 2026', 'panorama-2':'Mulheres por distância', idades:'Faixas etárias',
    'idades-2':'Cobertura por idade', geracoes:'Gerações',
    distancias:'Distâncias escolhidas',
    ritmo:'Ritmo de prova', 'ritmo42-trabalho':'Ritmo nos 42 km', faixas:'Faixas CNA',
    geografia:'Regiões', 'geografia-2':'Estados', 'geografia-3':'Cidades e perfis regionais',
    'geografia-4':'Gênero por região', calendario:'Comparação com 2025', 'calendario-2':'Resultados por mês',
    'calendario-3':'Provas por mês', 'calendario-4':'Trimestres', 'calendario-5':'Estações',
    porte:'Porte das provas','inscricoes-geral':'Inscrições e kits', inscricoes:'Preço de entrada',
    maratonas:'As dez maiores', 'maratonas-6':'Melhores tempos por grupo', 'maratonas-7':'Pódio parcial',
    'maratonas-revisao':'Revisão dos 42 km', mapeamento:'Cobertura do calendário', coleta:'Coleta de resultados',
    'plano-anual':'Pendências'
  };
  const symbols = {idades:'corredores', distancias:'tenis', ritmo:'cronometro',
    calendario:'calendario', maratonas:'medalha', fontes:'prancheta'};
  let chapters = [], active, frame;
  const num = n => String(n).padStart(2, '0');
  const count = n => fmt(n, 'participacoes');
  const icon = name => `<svg class="symbol" aria-hidden="true" viewBox="0 0 128 128"><use href="/estudo/anual/simbolos.svg?v=20261217-2#${name}"/></svg>`;
  const target = () => document.getElementById(location.hash.slice(1));

  function spark(rows, key) {
    const values = rows.map(row => row[key]);
    const peak = Math.max(...values);
    if (!values.every(Number.isFinite) || peak <= 0) return '';
    return `<span class="spark" aria-hidden="true">${values.map((v,i) =>
      `<i class="${rows[i].parcial ? 'partial' : ''}" style="height:${100*v/peak}%"></i>`).join('')}</span>`;
  }

  function shell(data) {
    const cut = reader.date(data.meta.anual_r2?.corte || data.meta.corte);
    document.getElementById('cutoff').textContent = (cut.startsWith('31/12')?'Dados de 01/01 a ':'Dados parciais de 01/01 a ') + cut;
    const notice=document.getElementById('annual-update');
    const live=data.anual_publicacao;
    if (notice && live) {
      notice.hidden=live.edicao===live.recente && live.estado!=='fixada';
      if (!revisao) {
        notice.textContent=notice.hidden?'':live.estado==='fixada'?
          'Esta referência mantém os dados da edição '+live.edicao+'. Consulte as outras edições no Guia.':
          'Você está lendo a edição '+live.edicao+'. A próxima atualização está em preparação.';
      } else notice.textContent=notice.hidden?'':live.estado==='fixada'?
        'Edição fixada · '+live.edicao+' · pacote '+live.pacote+'. Consulte o histórico no Guia para acompanhar novas edições.':(live.estado==='revisar'?
        'A próxima edição aguarda conferência. ':'A próxima edição está em preparação. ')+
        'Você está lendo a edição '+live.edicao+', a última com todos os quadros conferidos.';
    }
    const [total, events, mapped] = window.EstudoData.highlights(data,'atual');
    const coverage = mapped.denominator ? `${count(mapped.count)} de ${count(mapped.denominator)} provas com UF` : 'Cobertura em revisão';
    const gauge = Number.isFinite(mapped.value) ? `<svg aria-hidden="true" viewBox="0 0 48 48">
      <circle cx="24" cy="24" r="20"/><circle cx="24" cy="24" r="20" pathLength="100" stroke-dasharray="${mapped.value} 100"/></svg>` : '';
    document.getElementById('headlines').innerHTML = [
      ['calendario-2', count(total.value), 'Participações', 'Uma por chegada', spark(data.comparativo.mensais, 'resultados_2026')],
      ['calendario-3', events.display, 'Provas cadastradas', 'Com ou sem resultados', spark(data.comparativo.provas.mensais, 'cadastradas_2026')],
      ['mapeamento', mapped.display, 'Provas mapeadas', coverage, gauge]
    ].map(([id, value, title, detail, chart]) =>
      `<a href="#${id}"><div><strong>${esc(value)}</strong><b>${title}</b><small>${esc(detail)}</small></div>${chart}</a>`).join('');
  }

  const signed = value => (value>0 ? '+' : '') + fmt(value,'percentual',2).replace('-', '−');
  const validCount = n => Number.isSafeInteger(n) && n>=0;

  // As curvas só aparecem se os meses reproduzirem os dois totais da abertura.
  function cumulative(months, totals, cut) {
    let old = 0, current = 0;
    if (!months.length || months.some((m,i)=>m.mes!==i+1 ||
      ![m.resultados_2025,m.resultados_2026].every(validCount))) return '';
    const monthName = new Intl.DateTimeFormat('pt-BR',{month:'long'});
    const points = months.map(m=>{
      old += m.resultados_2025;
      current += m.resultados_2026;
      const end = m.parcial ? cut : monthName.format(new Date(2026,m.mes-1,1));
      return {label:esc(m.rotulo), end, old, current};
    });
    if (old!==totals.resultados_2025 || current!==totals.resultados_2026) return '';
    const chosen = main.querySelector('.curve [data-chosen]')?.dataset.month;
    const selected = points[chosen] ? Number(chosen) : points.length-1;
    const interval = Math.max(1,Math.ceil(Math.max(old,current)/4e6));
    const max = interval*4e6;
    const x = i => (i+.5)*100/points.length;
    const y = value => 100-value*100/max;
    const line = key => points.map((p,i)=>x(i)+','+y(p[key])).join(' ');
    const gap = p => (p.current>p.old ? '+' : '') + count(p.current-p.old).replace('-', '−');
    const label = p => `Até ${p.end}, 2025 com ${count(p.old)} e 2026 com ${count(p.current)} chegadas acumuladas. Diferença de ${gap(p)}.`;
    return `<figure class="cumulative">
      <figcaption>Chegadas acumuladas <span>até <b>${points[selected].end}</b></span></figcaption>
      <div class="curve-values">${points.map((p,i)=>`<div ${i===selected?'':'hidden'}>
        <span>2025 <b>${count(p.old)}</b></span><span>2026 <b>${count(p.current)}</b></span>
        <span class="curve-gap">${icon('bandeira')}<span>Diferença<b>${gap(p)}</b></span></span>
      </div>`).join('')}</div>
      <div class="curve" role="group" aria-label="Selecione um mês para comparar os acumulados">
        <div class="curve-art" aria-hidden="true">
          ${[0,1,2,3,4].map(i=>`<span style="bottom:${25*i}%">${i?i*interval+' mi':'0'}</span>`).join('')}
          <svg viewBox="0 0 100 100" preserveAspectRatio="none">
            <defs><linearGradient id="gap" x1="0" y1="0" x2="0" y2="1">
              <stop stop-color="#f4b120" stop-opacity=".52"/><stop offset="1" stop-color="#f4b120" stop-opacity=".06"/>
            </linearGradient></defs>
            <polygon fill="url(#gap)" points="${line('current')} ${line('old').split(' ').reverse().join(' ')}"/>
            <polyline points="${line('old')}"/><polyline points="${line('current')}"/>
          </svg>
        </div>
        ${points.map((p,i)=>`<button type="button" aria-label="${label(p)}" aria-pressed="${i===selected}" tabindex="${i===selected?0:-1}" data-month="${i}" ${i===selected && chosen ? "data-chosen" : ""} data-end="${p.end}">
          <i style="top:${y(p.old)}%"></i><i style="top:${y(p.current)}%"></i>
          <span>${p.label}</span></button>`).join('')}
      </div>
    </figure>`;
  }

  function selectPoint(event) {
    let button = event.target.closest('.curve button');
    if (!button) return;
    const curve = button.parentElement;
    // Prévia ao mover o mouse. Ao sair, voltar ao mês escolhido ou ao corte.
    if (event.type.startsWith('pointer')) {
      if (event.pointerType!=='mouse') return;
      if (event.type==='pointerout') {
        if (curve.contains(event.relatedTarget)) return;
        button = curve.querySelector('[data-chosen]') || curve.lastElementChild;
      }
    }
    if (event.type==='keydown') {
      const keys = {ArrowRight:button.nextElementSibling,ArrowLeft:button.previousElementSibling,
        Home:curve.querySelector('button'),End:curve.lastElementChild};
      if (Object.hasOwn(keys,event.key)) {
        event.preventDefault();
        if (keys[event.key]?.matches('button')) keys[event.key].focus({preventScroll:true});
      }
      return;
    }
    if (event.type==='click' || event.type==='focusin') {
      curve.querySelector('[data-chosen]')?.removeAttribute('data-chosen');
      button.dataset.chosen = '';
    }
    if (button.getAttribute('aria-pressed')==='true') return;
    const figure = button.closest('figure');
    const rows = figure.querySelector('.curve-values').children;
    figure.querySelector('figcaption b').textContent = button.dataset.end;
    curve.querySelectorAll('button').forEach((item,i)=>{
      item.setAttribute('aria-pressed',String(item===button));
      item.tabIndex = item===button ? 0 : -1;
      rows[i].hidden = item!==button;
    });
  }
  for (const event of ['focusin','click','pointermove','pointerout','keydown']) main.addEventListener(event,selectPoint);

  // Um ponto por par, sem arredondar a distribuição. Cada cor ocupa colunas consecutivas.
  function raceField(group) {
    const {cresceram, cairam, iguais, pares} = group;
    if (![cresceram,cairam,iguais].every(validCount) || cresceram+cairam+iguais!==pares) return '';
    const rows = Math.ceil(Math.sqrt(pares/3.5)), cols = Math.ceil(pares/rows);
    let n = 0;
    const categories = [[cresceram,'em alta'],[cairam,'em queda'],[iguais,'estáveis']];
    return `<figure class="race-field">
      <figcaption>${count(pares)} provas, uma por ponto <span>Chegadas em 2026 × 2025</span></figcaption>
      <svg aria-hidden="true" viewBox="0 0 ${cols*10} ${rows*10}">
        ${categories.map(([size])=>`<path d="${Array.from({length:size},()=>{
          const x = 5+10*Math.floor(n/rows), y = 5+10*(n%rows);
          n++;
          return `M${x} ${y}h0`;
        }).join('')}"/>`).join('')}
      </svg>
      <div>${categories.map(([size,title])=>`<span><b>${count(size)}</b> ${title}</span>`).join('')}</div>
    </figure>`;
  }

  function comparison(root, {data,get}) {
    const page = root.querySelector('#panorama');
    const b = data.comparativo, totals = b.meses_completos, events = b.provas.meses_completos;
    const {resultados_2025:old,resultados_2026:current,variacao_percentual:change} = totals;
    if (!page || ![old,current].every(validCount) || !old || !Number.isFinite(change) ||
        Math.abs((current/old-1)*100-change)>1e-8) return;
    const cut = reader.date(data.meta.anual_r2.corte).slice(0,5);
    const delta = current-old;
    const difference = Math.abs(delta);
    const million = difference>=1e6 ? Math.round(difference/1e4)/100 : 0;
    const volume = million>=1 ? fmt(million,'numero',2)+(million<2?' milhão':' milhões') : count(difference);
    const unit = difference===1?'chegada':'chegadas';
    const title = delta ? `<em>${volume}</em> ${million>=1?'de ':''}${unit} a ${delta>0?'mais':'menos'}` : 'O mesmo total de chegadas';
    const heading = page.querySelector('.chapter-heading');
    heading.querySelector('h2').innerHTML = title;
    const coverage = [events.elegiveis_2025,events.elegiveis_2026].every(validCount)
      ? `O número de provas com concluintes passou de <b>${count(events.elegiveis_2025)}</b> em 2025 para <b>${count(events.elegiveis_2026)}</b> em 2026.` : '';
    heading.querySelector('p').innerHTML = `<strong>${signed(change)}</strong> nas chegadas registradas pelo estudo de 01/01 a ${cut}, em comparação com 2025. ${coverage}`;
    const chart = cumulative(b.mensais,totals,cut);
    heading.insertAdjacentHTML('beforeend',chart || `<p>2025 · ${count(old)} chegadas<br>2026 · ${count(current)} chegadas</p>`);
    heading.classList.add('pan-split');

    // Só apresentar os pares e o subconjunto se aprovados pelo leitor no calendário.
    const paired = root.querySelector('.paired-highlight .year-pair');
    const pairs = data.meta.anual_r2.pares;
    const group = pairs?.coorte_pareada;
    const changePair = paired && get('comparativo_pareadas_variacao').values.find(v=>v.label==='2026 / 2025')?.value;
    let story = '<p role="status">Comparação em revisão. Aguardamos a conferência dos pares de edições.</p>';
    if (group && Number.isFinite(changePair)) {
      const {pares,concluintes_2025:before,concluintes_2026:after} = group;
      const same = root.querySelector('[aria-label="Comparação por grupo de provas"]') && pairs.coorte_mesmos_percursos;
      const detail = same && same.variacao_pct!=null ? `<p class="same-distance">Nas <b>${count(same.pares)} provas</b> que mantiveram as mesmas distâncias cadastradas, a variação foi de <b>${signed(Number(same.variacao_pct))}</b>.</p>` : '';
      story = `<div class="pan-split paired-story">
        <div>
          <h3>E nas mesmas provas?</h3>
          <strong>${signed(changePair)}</strong>
          <p>Nas <b>${count(pares)} provas</b> comparadas nos dois anos, o total de chegadas passou de <b>${count(before)}</b> para <b>${count(after)}</b>.</p>
          ${detail}
        </div>
        ${raceField(group)}
      </div>`;
    }
    page.querySelector('.page-content').innerHTML = story+`<div class="pan-foot">
      <p>Quem conclui duas provas conta duas vezes. A cobertura varia entre os anos, por isso os totais não medem o crescimento do mercado.</p>
      <a href="#calendario">Ver comparação por mês →</a></div>`;
  }

  function profile(root, {data,get}) {
    const page = root.querySelector('#panorama-2');
    const women = data.comparativo.mulheres;
    const totals = data.comparativo.meses_completos;
    const female = get('sexo_2026').values.find(r=>r.label==='F');
    const distances = get('distancias_faixas').values;
    const labels = ['Até 5 km','6 a 10 km','11 a 29 km','+30 km'];
    const validShare = (row,base) => row && validCount(row.count) && validCount(base) && base>0 &&
      row.denominator===base && row.count<=base && Number.isFinite(row.value) && Math.abs(row.value-100*row.count/base)<1e-8;
    const base = distances[0]?.denominator;
    if (!page || !validShare(female,totals.resultados_2026) || distances.length!==labels.length ||
      !distances.every(row=>validShare(row,base)) || distances.reduce((sum,row)=>sum+row.count,0)!==base) return;
    const bands = labels.map(label=>distances.find(row=>row.label===label));
    const shares = labels.map(label=>get('sexo_dentro_distancia_'+label).values.find(row=>row.label==='F'));
    if (!shares.every((row,i)=>validShare(row,bands[i]?.count))) return;
    const previous = women?.percentual_2025;
    const before = validShare({value:previous,count:women?.contagem_2025,denominator:women?.denominador_2025},totals.resultados_2025)
      ? ` No mesmo período de 2025, eram <b>${fmt(previous)}</b>.` : '';
    const heading = page.querySelector('.chapter-heading');
    heading.querySelector('h2').innerHTML = female.value>50 && shares[0].value>50 && shares.slice(1).every(r=>r.value<50)
      ? 'Elas são maioria. <em>Até que distância?</em>' : 'A participação feminina <em>por distância</em>';
    heading.querySelector('p').remove();
    const first = shares[0], last = shares.at(-1);
    // Usar uma proporção simples só quando ela descreve o percentual com precisão.
    const ratio = (value,parts) => {
      const n = Math.round(value*parts/100);
      if (!n || n===parts || Math.abs(value-100*n/parts)>1) return;
      return (value<100*n/parts?'quase ':'')+n+' em '+parts;
    };
    const short = ratio(first.value,10), long = ratio(last.value,4);
    const takeaway = short && long
      ? `Na faixa até 5 km, <b>${short}</b> chegadas são de mulheres. A partir dos 30 km, a proporção é de <b>${long}</b>.`
      : `A participação feminina é de <b>${fmt(first.value)}</b> na faixa até 5 km e de <b>${fmt(last.value)}</b> nos 30 km ou mais.`;
    const content = page.querySelector('.page-content');
    const details = document.createElement('details');
    details.className = 'pan-details';
    details.open = !!main.querySelector('.pan-details[open]');
    details.innerHTML = '<summary>Ver distribuições completas, fontes e CSV</summary>';
    details.append(content.querySelector('.grid'));
    const gender = details.querySelector('[data-series="sexo_2026"]');
    gender.querySelector('h3').textContent = 'Chegadas por gênero';
    gender.querySelector('[data-export]').setAttribute('aria-label','Exportar chegadas por gênero');
    content.innerHTML = `<div class="pan-split women-story">
      <div>
        <strong>${fmt(female.value)}</strong>
        <p>das chegadas registradas em 2026 são de mulheres.${before}</p>
        <p>A faixa <b>até 5 km</b> concentra <b>${fmt(bands[0].value)}</b> das chegadas de rua com distância válida.</p>
      </div>
      <figure>
        <figcaption>Participação feminina <span>por distância na rua</span></figcaption>
        <div class="band-chart">
          <span aria-hidden="true">50%</span>
          ${shares.map((row,i)=>`<div class="band-column">
            <div><i class="${row.value>75?'high':''}" style="height:${row.value}%"><b>${fmt(row.value)}</b></i></div>
            <strong>${i===3?'30 km ou mais':labels[i]}</strong>
          </div>`).join('')}
        </div>
      </figure>
    </div>
    <div class="pan-pull">${icon('tenis')}<p>${takeaway}</p></div>
    <div class="pan-foot"><p>Aqui, 4 km e 5,5 km entram na mesma faixa. Na pista de “Distâncias e ritmo”, só o segundo entra na raia de 5 km. A base inclui ${count(base)} chegadas com distância válida, mesmo sem gênero informado.</p>
      <a href="#distancias">Explorar distâncias e ritmo →</a></div>`;
    content.append(details);
  }

  const questions = {
    panorama:'De onde vem o crescimento nas provas brasileiras?',
    idades:'Quais idades concentram mais chegadas?',
    distancias:'Como a escolha da distância varia entre gerações?',
    geografia:'Onde se concentram as chegadas?',
    calendario:'Em quais meses há mais provas?',
    maratonas:'Quanto cresceram os 42 km nas mesmas provas?',
    fontes:'Quais resultados entram no estudo?'
  };

  function chapterEnd(chapter, i) {
    const prev = chapters[i-1], next = chapters[i+1];
    return `<nav class="chapter-turn folio" aria-label="Fim de ${esc(chapter.label)}">
      <label class="reading-mode"><input type="checkbox" data-continuous ${continuous.checked?'checked':''}
        aria-label="Leitura contínua de todos os capítulos"> Leitura contínua</label>
      ${prev ? `<a href="#${esc(prev.id)}">← ${esc(prev.label)}</a>` : '<a href="#capa">↑ Capa</a>'}
      ${next ? `<a class="turn-next" href="#${esc(next.id)}">
        <small>Próximo capítulo · ${num(i+1)} / ${num(chapters.length-1)}</small>
        ${esc(next.label)} →<span>${esc(questions[next.id] || '')}</span></a>` :
        '<button type="button" class="turn-next" data-index><small>Fim do estudo</small>Voltar ao sumário ↑</button>'}
    </nav>`;
  }

  function restoreTables(page) {
    const previous = document.getElementById(page.id)?.querySelectorAll('details.data-details');
    page.querySelectorAll('details.data-details').forEach((details,i)=>{
      const old = previous?.[i];
      if (old?.open && old.querySelector('summary').textContent===details.querySelector('summary').textContent)
        details.open=true;
      for (const table of details.querySelectorAll('.table-scroll:not([tabindex])')) {
        table.tabIndex=0;
        table.setAttribute('role','region');
        const title = table.closest('.chart-card')?.getAttribute('aria-labelledby');
        if (title) table.setAttribute('aria-labelledby',title);
        else table.setAttribute('aria-label',details.querySelector('summary').textContent);
      }
    });
  }

  function compose(helpers) {
    const firstRender=!chapters.length;
    const template = document.createElement('template');
    window.GuiaAnual?.prepare(helpers);
    template.innerHTML = reader.render(helpers);
    const root = template.content;
    // A base é a mesma para os dois modos. Separar os quadros da equipe
    // antes de montar capítulos, busca, filtros, roteiros e exportações.
    if (!revisao) {
      root.getElementById('plano-anual')?.remove();
      root.getElementById('maratonas-revisao')?.remove();
      root.querySelectorAll('.annual-work-warning').forEach(element=>element.remove());
    }
    if (helpers.data.meta.anual_r2) {
      comparison(root, helpers);
      profile(root, helpers);
      window.CrescimentoAnual?.render(root, helpers);
      window.PerfilCrescimento?.render(root, helpers);
      window.RepresentatividadeAnual?.render(root, helpers);
      window.QuemCorreAnual?.render(root, helpers, icon);
      window.ComportamentoAnual?.render(root, helpers);
      window.MulheresAnual?.render(root, helpers);
      window.DistanciasRitmo?.render(root, helpers);
      window.EvolucaoDistancias?.render(root, helpers);
      window.CalendarioAnual?.render(root, helpers);
      window.PrecosAnual?.render(root, helpers);
      window.MaratonasAnual?.render(root, helpers);
      window.PanoramaMaratonas?.render(root, helpers);
      window.MeiasAnual?.render(root, helpers);
      window.FontesAnual?.render(root, helpers);
      stories(root, helpers);
    }
    window.MapaAnual?.render(helpers, root);
    window.TerritorioAnual?.render(root, helpers);
    window.AberturaAnual?.render(root, {...helpers,esc});
    window.ConfrontoAnual?.render(root, helpers);
    window.ExportacoesAnual?.render(root, helpers);
    window.GuiaAnual?.render(root, helpers);
    window.QualidadeAnual?.finish(root,helpers);
    window.InscricoesEditorial?.render(root,helpers);
    window.EditorialAnual?.render(root,helpers);
    if (!revisao) {
      root.querySelectorAll('.ae-equipe, a[href^="/estudos/lancamento/"], a[href^="/estudo/central/"], a[href="#plano-anual"], a[href="#maratonas-revisao"]').forEach(element=>element.remove());
    }
    const pages = Array.from(root.children);
    const pending = new Set(pages);
    chapters = groups.map(([label,keys])=>{
      const sections = keys.flatMap(key => pages.filter(page => page.id.replace(/-\d+$/,'') === key));
      window.EditorialAnual?.order(sections);
      sections.forEach(page => pending.delete(page));
      return {label, sections, id:sections[0]?.id};
    }).filter(c => c.id);
    // Manter visíveis também novos recortes adicionados pelo leitor compartilhado.
    chapters.at(-1).sections.push(...pending);
    const initial = root.getElementById(location.hash.slice(1))?.closest('section');
    active = chapters.find(c=>c.id===active?.id) || chapters.find(c=>c.sections.includes(initial)) || chapters[0];
    chapters.forEach((c, i) => {
      let subject=''; // O grupo só muda nos destinos que abrem um bloco no sumário.
      c.sections.forEach((page,j) => {
        root.append(page);
        page.dataset.topic = c.id;
        page.classList.add('section-dark');
        page.classList.toggle('chapter-start', !j);
        page.classList.toggle('off-topic', !continuous.checked && c!==active);
        page.tabIndex = -1;
        const number = page.querySelector('.section-number');
        number.textContent = `${num(i)}   /   ${c.label}`;
        const position = document.createElement('span');
        position.textContent = `${j+1} de ${c.sections.length}`;
        number.append(position);
        const start=window.EditorialAnual?.groups[page.id];
        if (start) subject=page.id==='perfil'?'Usuários do Road Runners':start;
        page.classList.toggle('va-start',!!start);
        if (subject && subject!==c.label) {
          const group=document.createElement('b');
          group.className='va-topic';
          group.textContent=subject;
          number.append(group);
        }
        restoreTables(page);
        if (j===c.sections.length-1) page.insertAdjacentHTML('beforeend',chapterEnd(c,i));
        const title = page.querySelector('h2');
        page.dataset.label = page.dataset.label || names[page.id] || title.textContent.replace(/\.$/,'');
        if (symbols[page.id] && !page.matches('.qc-age,.dr-opening,.dr-time,.cal-opening,.mar-opening,.fr-opening')) number.parentElement.insertAdjacentHTML('beforeend',icon(symbols[page.id]));
      });
    });
    // O leitor monta sua navegação por seção na mesma tarefa de renderização.
    // A edição anual só expõe os capítulos depois que essa montagem termina.
    tabs.replaceChildren();
    queueMicrotask(() => {
      tabs.innerHTML = chapters.map((c,i)=>`<a href="#${esc(c.id)}"><span>${num(i)}</span>${esc(c.label)}</a>`).join('');
      mark(active);
      window.GuiaAnual?.mount(helpers,currentSection);
      window.InscricoesEditorial?.mount(helpers);
      window.EditorialAnual?.mount(index);
      window.ExportacoesAnual?.mount(helpers);
      // O leitor comum posiciona os capítulos. Um controle pode estar dentro
      // de uma seção fechada e chegar por uma referência antiga da equipe.
      if (firstRender && revisao && target()?.matches('.cq-panel[id]')) navigate(target());
      schedule();
    });
    index.querySelector('nav').innerHTML = chapters.map((c,i) =>
      `<div><h3>${num(i)} <a href="#${esc(c.id)}">${esc(c.label)}</a></h3>
      ${c.sections.map(s=>`<a href="#${esc(s.id)}">${esc(s.dataset.label)}</a>`).join('')}</div>`).join('');
    chapters = chapters.map(({id,label})=>({id,label}));
    active = chapters.find(c=>c.id===active.id);
    document.querySelectorAll('[data-index]').forEach(button=>button.disabled=false);
    return template.innerHTML;
  }

  function stories(root, {get}) {
    const distances = root.querySelector('#distancias .page-content');
    if (distances && !root.querySelector('.dr-opening')) {
      const entries = get('distancias_detalhe').values;
      const picks = ['5 km','10 km','21 km','42 km'].map(label => entries.find(row => row.label === label));
      if (picks.every(row => Number.isFinite(row?.value) && row.value >= 0 && row.value <= 100)) {
        distances.insertAdjacentHTML('afterbegin', `<figure class="tracks">
          <figcaption><b>Quatro distâncias em foco</b>Participação nas chegadas de rua com distância válida, por quilômetro inteiro.</figcaption>
          ${picks.map((row,i) => `<div class="track">
            <svg aria-hidden="true" viewBox="0 0 120 120">
              <circle cx="60" cy="60" r="52"/><circle cx="60" cy="60" r="52" pathLength="100"
                stroke-dasharray="${row.value} 100" style="stroke:${window.EstudoCharts.colors.distance[i]}"/>
            </svg>
            <strong>${row.label}</strong><span>${fmt(row.value,'percentual',2)}</span>
          </div>`).join('')}</figure>`);
      }
    }
    const marathon = root.querySelector('#maratonas .page-content');
    if (marathon && !root.querySelector('.mar-opening')) {
      const races = get('maratonas_concluintes').values;
      const top = races.slice().sort((a,b)=>b.value-a.value).slice(0,3);
      if (races.every(v=>Number.isFinite(v.value)) && top.length===3 && top[0].value>0) {
        marathon.insertAdjacentHTML('afterbegin', `<figure class="leaders">
          <figcaption>Maiores maratonas por conclusões com tempo válido</figcaption>
          ${top.map(row=>`<div><b>${num(1+top.findIndex(v=>v.value===row.value))}</b>
            <span>${esc(row.label)}</span><i aria-hidden="true" style="--share:${100*row.value/top[0].value}%"></i>
            <strong>${count(row.value)}</strong></div>`).join('')}</figure>`);
      }
    }
  }

  function mark(chapter) {
    active = chapter;
    const idx = chapters.indexOf(chapter);
    for (const [i,link] of Array.from(tabs.children).entries()) {
      if (i===idx) link.setAttribute('aria-current','location');
      else link.removeAttribute('aria-current');
    }
    const link = tabs.children[idx];
    if (link) {
      const x = link.offsetLeft;
      if (x < tabs.scrollLeft || x + link.offsetWidth > tabs.scrollLeft + tabs.clientWidth)
        tabs.scrollLeft = x + (link.offsetWidth-tabs.clientWidth)/2;
    }
    for (const [id,destination] of [['previous',chapters[idx-1]],['following',chapters[idx+1]]]) {
      const arrow = document.getElementById(id);
      if (destination) arrow.href = '#'+destination.id;
      else arrow.removeAttribute('href');
    }
  }

  function navigate(node) {
    if (!node || !chapters.length) return;
    const section = node.closest('#content > section');
    const detail = node.closest('.cal-details,.fr-details,details.cq-panel');
    if (detail) detail.open = true;
    const chapter = chapters.find(c => c.id===section?.dataset.topic);
    if (chapter && chapter!==active) {
      mark(chapter);
      showTopics();
    }
    node.scrollIntoView({block:'start',behavior:'instant'});
    (section || node).focus({preventScroll:true});
    schedule();
  }

  function showTopics() {
    for (const page of main.children)
      page.classList.toggle('off-topic',!continuous.checked && page.dataset.topic!==active.id);
    schedule();
  }

  function schedule() {
    if (frame) return;
    frame = requestAnimationFrame(() => {
      frame = 0;
      const top = bar.offsetHeight;
      // Transferir a marca antes que a barra encubra o cabeçalho da capa.
      document.body.classList.toggle('in-study',bar.getBoundingClientRect().top<=top);
      if (!active) return;
      if (continuous.checked) {
        let current = chapters[0];
        for (const c of chapters) {
          if (document.getElementById(c.id).getBoundingClientRect().top>top+100) break;
          current = c;
        }
        if (current!==active) mark(current);
      }
      const ratio = (top-main.getBoundingClientRect().top)/Math.max(1,main.offsetHeight+top-innerHeight);
      bar.style.setProperty('--progress',Math.max(0,Math.min(1,ratio)));
    });
  }

  function currentSection() {
    if (bar.getBoundingClientRect().top>1) return null;
    const line = bar.offsetHeight+100;
    const pages = Array.from(main.children).filter(s=>!s.classList.contains('off-topic'));
    return pages.find(s=>s.getBoundingClientRect().bottom>line) || pages.at(-1);
  }

  function openIndex() {
    const current = currentSection();
    let selected;
    for (const link of index.querySelectorAll('nav div>a')) {
      if (link.hash.slice(1)===current?.id) {
        link.setAttribute('aria-current','location');
        selected = link;
      } else link.removeAttribute('aria-current');
    }
    window.EditorialAnual?.resetIndex();
    index.showModal();
    // Centralizar o destino sem mover a página atrás do sumário.
    const list = index.querySelector('.index-scroll');
    list.scrollTop=0;
    if (selected) {
      const offset = selected.getBoundingClientRect().top-list.getBoundingClientRect().top;
      if (offset+selected.offsetHeight>list.clientHeight)
        list.scrollTop = offset-(list.clientHeight-selected.offsetHeight)/2;
    }
  }

  const team = document.querySelector('.team');
  document.addEventListener('click',event=>{
    const trigger = event.target.closest('[data-index]');
    if (trigger) openIndex();
    if (team && !event.target.closest('.team summary')) team.open=false;
    const link = event.target.closest('a[href^="#"]');
    if (!link || event.ctrlKey || event.metaKey || event.altKey || event.shiftKey) return;
    if (index.open) index.close();
    if (link.hash===location.hash) {
      event.preventDefault();
      navigate(target());
    }
  });
  document.addEventListener('keydown',event=>{ if (team && event.key==='Escape') team.open=false; });
  index.querySelector('button').onclick = ()=>index.close();
  // Manter o ponto de leitura mesmo quando entram ou saem capítulos acima dele.
  function setContinuous(checked, turn) {
    const page = turn?.closest('section') || currentSection();
    const anchor = turn || page;
    const y = anchor?.getBoundingClientRect().top;
    continuous.checked = checked;
    for (const input of main.querySelectorAll('[data-continuous]')) input.checked = checked;
    const chapter = chapters.find(c=>c.id===page?.dataset.topic);
    if (chapter && chapter!==active) mark(chapter);
    showTopics();
    if (anchor) scrollBy({top:anchor.getBoundingClientRect().top-y,behavior:'instant'});
    if (!checked && page && target()?.closest('.off-topic'))
      history.replaceState(history.state,'','#'+page.id);
  }
  continuous.onchange = ()=>setContinuous(continuous.checked);
  main.addEventListener('change',event=>{
    if (event.target.matches('[data-continuous]'))
      setContinuous(event.target.checked,event.target.closest('.chapter-turn'));
  });
  window.addEventListener('hashchange',()=>navigate(target()));
  window.addEventListener('resize',schedule);
  window.addEventListener('scroll',schedule,{passive:true});
  // A carga de fontes e o desenho de cada gráfico podem alterar a altura das seções.
  new ResizeObserver(schedule).observe(main);
  document.fonts.ready.then(schedule);
  // A renderização do leitor recria todos os controles. Ancorar a posição no
  // filtro acionado mesmo quando outro quadro anterior muda de altura.
  function keepFilter(event) {
    const control = event.target.closest(event.type==='click' ? 'button[data-control]' : '#region');
    if (!control) return;
    const id = control.closest('section').id;
    const y = control.getBoundingClientRect().top;
    requestAnimationFrame(()=>{
      const filter = document.getElementById(id)?.querySelector('#region,[aria-pressed="true"][data-control]');
      if (!filter || !filter.offsetWidth) return;
      filter.focus({preventScroll:true});
      scrollBy({top:filter.getBoundingClientRect().top-y,behavior:'instant'});
    });
  }
  main.addEventListener('click',keepFilter);
  main.addEventListener('change',keepFilter);

  // A paleta dos gráficos escuros preserva a correspondência entre série e legenda.
  const palette = {'#333333':'#8b8b8b', '#666666':'#696969', '#f5b21b':'#f4b120',
    '#df4663':'#d73b5c', '#3c73cc':'#336cc5', '#334d64':'#5682a5', '#25728e':'#4785a3'};
  const shade = color => palette[color] || color;
  if (window.Chart) window.Chart.register({
    id:'edicaoAnual',
    beforeInit(chart) {
      const ring = chart.config.type==='doughnut';
      for (const set of chart.data.datasets) {
        set.backgroundColor = Array.isArray(set.backgroundColor) ? set.backgroundColor.map(shade) : shade(set.backgroundColor);
        if (ring) {
          set.borderWidth=2;
          set.borderColor='#151515';
          set.borderRadius=4;
          chart.options.cutout='64%';
        } else if (!chart.options.scales.x.stacked) {
          set.borderRadius=8;
          set.borderSkipped='start';
        }
      }
    }
  });
  // Mapear as mesmas cores antes de o navegador normalizá-las para RGB.
  const render = helpers => compose(helpers).replace(/style="background:(#[\da-f]{6})"/gi,
    (_,color) => `style="background:${shade(color)}"`);
  window.EstudoParcial = {...reader, shell, render};
})();
