(function () {
  'use strict';
  const {format:fmt,escape:esc} = window.EstudoData;
  const count = n=>fmt(n,'participacoes');
  const pct = (v,d=1)=>v>0 && v<.5*10**-d ? '&lt;'+fmt(10**-d,'percentual',d) : fmt(v,'percentual',d);
  const money = v=>fmt(v,'reais',2);
  const change = (v,format)=>(v>0?'+':v<0?'−':'')+format(Math.abs(v));
  const sum = (rows,key='count')=>rows.reduce((n,r)=>n+r[key],0);
  const find = (rows,label)=>rows?.find(r=>r.label===label);
  const valid = n=>Number.isSafeInteger(n) && n>=0;
  const main = document.getElementById('content');
  const months = ['Janeiro','Fevereiro','Março','Abril','Maio','Junho','Julho','Agosto','Setembro','Outubro','Novembro','Dezembro'];
  const short = i=>months[i].slice(0,3);
  const years = [2025,2026];

  // Conferir as contagens com a base de cada recorte antes de destacar uma comparação.
  function sources({data,get}) {
    const ids = new Set(data.series.map(s=>s.id));
    function read(id) {
      if (!ids.has(id)) return;
      const rows = get(id).values;
      if (rows.length && new Set(rows.map(r=>r.label)).size===rows.length) return rows;
    }
    function distribution(id,n,labels) {
      const rows = read(id);
      if (!valid(n) || !n || !rows || rows.length!==labels.length ||
          sum(rows)!==n || !rows.every(r=>valid(r.count) && r.unit==='percentual' &&
            r.denominator===n && Number.isFinite(r.value) && Math.abs(r.value-100*r.count/n)<1e-7)) return;
      const ordered = labels.map(l=>find(rows,l));
      if (ordered.every(Boolean)) return ordered;
    }
    return {read,distribution};
  }

  function present(page,label,title,body,summary,style) {
    const content = page.querySelector('.page-content');
    const warning = content.querySelector('.annual-work-warning');
    const more = document.createElement('details');
    more.className = 'cal-details';
    more.innerHTML = `<summary>${summary}</summary>`;
    more.open = !!document.getElementById(page.id)?.querySelector('.cal-details[open]');
    more.append(...content.childNodes);
    page.dataset.label = label;
    page.classList.add('cal',style);
    page.querySelector('h2').innerHTML = title;
    page.querySelector('.chapter-heading p')?.remove();
    content.innerHTML = body;
    if (warning) content.prepend(warning);
    content.append(more);
  }

  function chosen(page,initial,limit) {
    const before = document.getElementById(page.id)?.querySelector('[data-cal-pick][aria-pressed=true],.cal-select');
    const n = Number(before?.dataset.calPick ?? before?.value);
    return Number.isInteger(n) && n>=0 && n<limit ? n : initial;
  }
  const option = (i,current)=>`data-cal-pick="${i}" aria-pressed="${i===current}" tabindex="${i===current?0:-1}"`;
  const panel = (i,current,body)=>`<div data-cal-panel="${i}" ${i===current?'':'hidden'}>${body}</div>`;

  function activate(control) {
    const section = control.closest('.cal');
    const key = control.dataset.calPick ?? control.value;
    section.querySelectorAll('[data-cal-pick]').forEach(button=>{
      button.setAttribute('aria-pressed',String(button===control));
      button.tabIndex = button===control ? 0 : -1;
    });
    section.querySelectorAll('[data-cal-panel]').forEach(n=>n.hidden=n.dataset.calPanel!==key);
  }
  function select(event) {
    const button = event.target.closest('[data-cal-pick]');
    if (!button || (event.type==='pointerover' && (event.pointerType==='touch' || button.closest('.cal-tabs')))) return;
    if (event.type==='keydown') {
      const keys = {ArrowRight:button.nextElementSibling,ArrowLeft:button.previousElementSibling,
        Home:button.parentElement.firstElementChild,End:button.parentElement.lastElementChild};
      if (!Object.hasOwn(keys,event.key)) return;
      event.preventDefault();
      keys[event.key]?.focus({preventScroll:true});
    } else if (button.getAttribute('aria-pressed')!=='true') activate(button);
  }
  for (const type of ['click','focusin','pointerover','keydown']) main.addEventListener(type,select);
  main.addEventListener('change',e=>{if (e.target.matches('.cal-select')) activate(e.target);});

  // As séries exportadas, os meses e o acumulado devem usar a mesma janela.
  function calendarData({data},source) {
    const b = data.comparativo;
    const cut = data.meta.anual_r2.corte;
    const rows = b.mensais, races = b.provas.mensais;
    if (!/^2026-\d\d-\d\d$/.test(cut) || rows.length!==Number(cut.slice(5,7)) || rows.length>12 || !rows.length) return;
    const day = Number(cut.slice(-2));
    const partial = day!==new Date(2026,rows.length,0).getDate();
    const end = cut.slice(-2)+'/'+cut.slice(5,7);
    const n = b.meses_completos.resultados_2026;
    const validDate = (m,i)=>m.mes===i+1 && m.rotulo===short(i) && m.parcial===(partial && i===rows.length-1);
    const consistent = (dataset,key,id)=>years.every(y=>{
      const values = source.read(id+'_'+y);
      const k = key+'_'+y;
      return values?.length===dataset.mensais.length && dataset.mensais.every((m,i)=>
        validDate(m,i) && valid(m[k]) && find(values,m.rotulo)?.value===m[k]) &&
        sum(dataset.mensais,k)===dataset.meses_completos[k];
    });
    const validRaces = races.length===rows.length && ['cadastradas','coletadas'].every(k=>
      consistent(b.provas,k,'comparativo_provas_'+k)) && years.every(y=>
        races.every(m=>valid(m['elegiveis_'+y]) && m['elegiveis_'+y]<=m['coletadas_'+y] &&
          m['coletadas_'+y]<=m['cadastradas_'+y]) &&
        sum(races,'elegiveis_'+y)===b.provas.meses_completos['elegiveis_'+y]);
    const validResults = !!n && n===data.totais_atuais?.resultados && consistent(b,'resultados','comparativo_mensal');
    const note = `De 01/01 a ${end} em 2025 e 2026.${partial?` * ${months[rows.length-1]} parcial nos dois anos.`:''}`;
    return {n,rows,races,end,partial,note,validResults,validRaces,totals:b.provas.meses_completos};
  }

  function opening(page,{rows,races,validResults,validRaces,n,note}) {
    if (!page || !validResults) return;
    const peak = Math.max(...rows.map(m=>m.resultados_2026));
    const i = rows.findIndex(m=>m.resultados_2026===peak);
    const current = chosen(page,i,rows.length);
    const top = validRaces && races.every((r,j)=>j===i || r.cadastradas_2026<races[i].cadastradas_2026);
    const title = rows.length>1 && rows.filter(m=>m.resultados_2026===peak).length===1 ?
      `<em>${months[i]}</em> lidera em ${top?'provas e ':''}chegadas` : 'O calendário <em>mês a mês</em>';
    const lead = top ? `<b>${count(races[i].cadastradas_2026)} provas cadastradas</b> e ` : '';
    const review = page.querySelector('.paired-unavailable');
    const cursor = rows.map((m,j)=>panel(j,current,`<strong>${months[j]}${m.parcial?'*':''}</strong>
      <span>2025 <b>${count(m.resultados_2025)}</b></span>
      <span>2026 <b>${count(m.resultados_2026)}</b></span>`)).join('');
    const plot = window.VisuaisAnual.monthly(rows.map(m=>({before:m.resultados_2025,now:m.resultados_2026,partial:m.parcial})));
    const controls = rows.map((m,j)=>`<button type="button" ${option(j,current)}
      aria-label="${months[j]}${m.parcial?', parcial':''}, 2025 com ${count(m.resultados_2025)}, 2026 com ${count(m.resultados_2026)} chegadas">
      ${short(j)}${m.parcial?'*':''}</button>`).join('');
    present(page,'O mês com mais chegadas',title,`<p class="cal-note">${note} A data é a de encerramento da prova. O cadastro inclui eventos sem resultado e não garante realização.</p>`,
      'Ver a comparação de provas, pareamento, fontes e CSV','cal-opening');
    if (review) page.querySelector('.page-content').prepend(review.cloneNode(true));
    const heading = page.querySelector('.chapter-heading');
    heading.firstElementChild.insertAdjacentHTML('beforeend',`<p>Em ${months[i].toLowerCase()} de 2026, foram ${lead}<b>${count(peak)} chegadas</b>. O mês respondeu por ${pct(100*peak/n)} do total de chegadas.</p>`);
    heading.insertAdjacentHTML('beforeend',`<figure class="cal-months">
      <figcaption>Chegadas por mês</figcaption>
      <div class="months-cursor" aria-live="polite">${cursor}</div>
      <div class="va-calendar">${plot}
        <div role="group" aria-label="Comparar chegadas em 2025 e 2026">${controls}</div>
      </div>
      <p>Selecione um mês para comparar os anos.</p>
    </figure>`);
  }

  function differences(page,{rows,validResults,note}) {
    if (!page || !validResults) return;
    const diffs = rows.map(m=>m.resultados_2026-m.resultados_2025);
    const full = diffs.filter((d,i)=>!rows[i].parcial);
    if (full.length<2) return;
    const high = Math.max(...full), low = Math.min(...full);
    const peak = high>0 ? high : low;
    const index = full.indexOf(peak);
    const current = chosen(page,index,rows.length);
    const more = full.filter(d=>d>0).length;
    const title = more ? `Mais chegadas em <em>${more} de ${full.length}</em> meses completos` :
      'Como cada mês <em>se compara a 2025?</em>';
    const biggest = full.filter(d=>d===peak).length===1 ?
      `${months[index]} teve a maior ${peak>0?'alta':'queda'} em número de chegadas entre os meses completos.` :
      'A diferença considera o mesmo mês nos dois anos.';
    const margin = .20*Math.max(1,...diffs.map(Math.abs));
    const up = Math.max(margin,...diffs), down = Math.max(margin,...diffs.map(d=>-d));
    const scale = up+down;
    const bars = diffs.map((d,i)=>`<button type="button" ${option(i,current)}
      aria-label="${months[i]}${rows[i].parcial?', parcial':''}, diferença de ${change(d,count)} chegadas">
      <span><i class="${d<0?'cal-loss':''}" style="height:${100*Math.abs(d)/scale}%"></i></span>${short(i)}${rows[i].parcial?'*':''}</button>`);
    const panels = rows.map((m,i)=>panel(i,current,`<span>${months[i]}${m.parcial?' · parcial':''}</span>
      <strong class="${diffs[i]<0?'cal-loss':''}">${change(diffs[i],count)}</strong>
      <p>chegadas ${diffs[i]>0?'a mais':diffs[i]<0?'a menos':'de diferença'} em 2026${m.resultados_2025?' ('+change(100*diffs[i]/m.resultados_2025,pct)+')':''}.</p>`));
    present(page,'Diferença de chegadas por mês',title,`<div class="cal-split">
      <div class="cal-insight"><div aria-live="polite">${panels.join('')}</div><p class="cal-sub">${biggest}</p></div>
      <figure class="cal-diff">
        <figcaption>2026 em relação a 2025 <span>Diferença em chegadas</span></figcaption>
        <div class="cal-change" style="--zero:${100*up/scale}%" role="group" aria-label="Diferença mensal em chegadas">${bars.join('')}</div>
        <p>Selecione um mês. Acima da linha, mais chegadas. Abaixo, menos.</p>
      </figure>
    </div><p class="cal-note">${note} Novas coletas podem alterar os resultados de qualquer mês. A cobertura varia entre os anos.</p>`,
      'Ver o comparativo mensal, tabela, fontes e CSV','cal-variation');
  }


  function collection(page,{races,totals,end,validRaces,note}) {
    if (!page || !validRaces) return;
    const periods = [totals,...races];
    const current = chosen(page,0,periods.length);
    const label = i=>i ? months[i-1]+(periods[i].parcial?'*':'') : 'Até '+end;
    const groups = [['cadastradas','Cadastradas'],['coletadas','Com resultado coletado'],['elegiveis','Com concluintes elegíveis']];
    const panels = periods.map((m,i)=>{
      const max = Math.max(m.cadastradas_2025,m.cadastradas_2026,1);
      const a = m.cadastradas_2026 ? `<strong>${pct(100*m.coletadas_2026/m.cadastradas_2026)}</strong>
        <p>das provas cadastradas para esse período de 2026 têm algum resultado na base.</p>
        <p class="cal-sub">Em ${count(m.cadastradas_2026-m.coletadas_2026)} delas, ainda não há resultados coletados.</p>` :
        '<p>Sem provas cadastradas nesse período de 2026.</p>';
      const lines = groups.map(([key,title])=>`<div><b>${title}</b>${years.map(y=>{
        const v = m[key+'_'+y];
        return `<div><span>${y}</span><i><i style="width:${100*v/max}%"></i></i><strong>${count(v)}</strong></div>`;
      }).join('')}</div>`).join('');
      return panel(i,current,`<div class="cal-split"><div class="cal-insight">${a}</div>
        <figure class="cal-collection" aria-label="Provas de 2025 e 2026, ${label(i)}">${lines}</figure>
      </div>`);
    });
    present(page,'Cadastro e coleta por mês','Quantas provas <em>têm resultados?</em>',
      `<div aria-live="polite">${panels.join('')}</div>
      <p class="cal-note">${note} Uma coleta pode ser incompleta. A última linha conta provas com pelo menos uma chegada que atende aos critérios do estudo.</p>`,
      'Ver o calendário de provas, tabelas, fontes e CSV','cal-races');
    page.querySelector('.chapter-heading').insertAdjacentHTML('beforeend',`<label class="cal-period">Período
      <select class="cal-select">${periods.map((m,i)=>`<option value="${i}" ${i===current?'selected':''}>${label(i)}</option>`).join('')}</select>
    </label>`);
  }

  const weather = [
    '<svg class="cal-weather" aria-hidden="true" viewBox="0 0 80 80" fill="currentColor"><circle cx="40" cy="40" r="20"/><path d="M40 6v7m0 54v7M6 40h7m54 0h7M16 16l5 5m38 38 5 5M16 64l5-5m38-38 5-5" stroke="currentColor" stroke-width="6" stroke-linecap="round"/><path d="M32 28a14 14 0 0 0-6 11" fill="none" stroke="#101010" stroke-width="4" stroke-linecap="round"/></svg>',
    '<svg class="cal-weather" aria-hidden="true" viewBox="0 0 80 80" fill="currentColor"><g transform="rotate(22 40 40)" stroke-linejoin="round" stroke-linecap="round"><path d="m40 7 8 15 7-4-4 19 10-10 2 6 10-2-4 12 5 2-18 13 2 6-18-3-18 3 2-6L6 45l5-2-4-12 10 2 2-6 10 10-4-19 7 4Z" stroke="currentColor" stroke-width="3"/><path d="M40 56v17" stroke="currentColor" stroke-width="5"/><path d="M40 28v27M23 43l17 12 17-12" fill="none" stroke="#101010" stroke-width="4"/></g></svg>',
    '<svg class="cal-weather" aria-hidden="true" viewBox="0 0 80 80" fill="none" stroke="currentColor" stroke-width="5.5" stroke-linecap="round"><path d="M12 28h24a9 9 0 1 0-9-9M6 40h56a10 10 0 1 0-10-10M24 52h24a9 9 0 1 1-9 9M11 52h3m50 0h4"/></svg>',
    '<svg class="cal-weather" aria-hidden="true" viewBox="0 0 80 80" fill="currentColor"><path d="M28 20a12 12 0 0 1 24 0 12 12 0 0 1 12 20 12 12 0 0 1-12 20 12 12 0 0 1-24 0 12 12 0 0 1-12-20 12 12 0 0 1 12-20Z"/><circle cx="40" cy="40" r="12" stroke="#101010" stroke-width="5"/></svg>'
  ];

  function periods(root,{distribution},{rows,n,partial,end,validResults}) {
    if (!validResults || rows.length!==12) return;
    const series = distribution('meses',n,months.map((m,i)=>short(i)));
    if (!series || !series.every((m,i)=>m.count===rows[i].resultados_2026)) return;
    const page = root.getElementById('calendario-4');
    const quarters = distribution('trimestres',n,['1','2','3','4']);
    const high = Math.max(...series.map(r=>r.value));
    if (page && quarters?.every((r,i)=>r.count===sum(series.slice(3*i,3*i+3)))) {
      const top = [...quarters].sort((a,b)=>b.count-a.count)[0];
      const index = Number(top.label)-1;
      const title = quarters.filter(q=>q.count===top.count).length>1 ? 'As chegadas <em>por trimestre</em>' :
        `O <em>${top.label}º trimestre</em> reúne mais chegadas`;
      const tiles = quarters.map((q,i)=>`<div class="${q===top?'cal-high':''}">
        <b>${q.label}º tri${partial && i===3?'*':''}</b>
        ${series.slice(i*3,i*3+3).map((m,j)=>{
          const factor = m.value/high;
          return `<span style="--heat:${factor};color:var(${factor>.55?'--ink':'--paper'})">
            ${short(i*3+j)}${rows[i*3+j].parcial?'*':''}<b>${pct(m.value)}</b></span>`;
        }).join('')}<strong>${pct(q.value)}</strong></div>`);
      present(page,'Meses e trimestres',title,`<div class="cal-split">
        <div class="cal-insight"><strong>${pct(top.value)}</strong>
          <p>das chegadas do período ocorreram de ${months[3*index].toLowerCase()} a ${months[3*index+2].toLowerCase()}${index===3 && partial?' (parcial)':''}.</p>
          <p class="cal-sub">São ${count(top.count)} de ${count(n)} chegadas. Quanto mais amarelo, maior a participação do mês.</p>
        </div>
        <figure class="cal-grid"><figcaption>Chegadas em 2026 <span>% do período</span></figcaption>${tiles.join('')}</figure>
      </div><p class="cal-note">${partial?'* Dezembro e o quarto trimestre incluem provas encerradas até '+end+'. ':''}Os percentuais de cada mês e trimestre usam o mesmo total de chegadas.</p>`,
        'Ver os gráficos mensais e trimestrais, fontes e CSV','cal-quarters');
    }
    const seasonPage = root.getElementById('calendario-5');
    const seasons = distribution('estacoes',n,['Verão','Outono','Inverno','Primavera']);
    const ids = [[0,1,11],[2,3,4],[5,6,7],[8,9,10]];
    if (!seasonPage || !seasons?.every((s,i)=>s.count===sum(ids[i].map(j=>series[j])))) return;
    const max = Math.max(...seasons.map(s=>s.count));
    const colors = ['var(--yellow)','var(--cal-coral)','var(--paper)','var(--cal-mint)'];
    const rings = seasons.map((s,i)=>`<div style="--season:${colors[i]}">
      <div class="cal-dial">
        <svg viewBox="0 0 120 120" aria-hidden="true">
          <circle cx="60" cy="60" r="53"/><circle cx="60" cy="60" r="53" pathLength="100" stroke-dasharray="${s.value} 100"/>
        </svg>${weather[i]}
      </div>
      <b>${s.label}</b><span>${ids[i].map(short).join(' · ')}${partial && !i?'*':''}</span>
      <strong>${pct(s.value)}</strong><small>${count(s.count)} chegadas</small>
    </div>`);
    const title = seasons[3].count===max && seasons.slice(0,3).every(r=>r.count<max) ?
      'A <em>primavera</em> lidera em chegadas' : 'Como se dividem <em>as quatro estações?</em>';
    present(seasonPage,'Chegadas por estação',title,
      `<div class="cal-rings">${rings.join('')}</div>
      <p class="cal-note">Cada círculo representa as ${count(n)} chegadas do período. ${partial?'* ':''}O verão reúne janeiro, fevereiro e dezembro de 2026${partial?', com dezembro parcial até '+end:''}.</p>`,
      'Ver o gráfico das estações, tabela, fontes e CSV','cal-seasons');
  }

  function sizes(root,{distribution,read},meta) {
    const page = root.getElementById('porte');
    if (!meta || !page) return;
    const {provas,participacoes,maiores_provas,maiores_participacoes} = meta;
    const labels = ['1–99','100–499','500–999','1.000–4.999','5.000+'];
    const events = distribution('porte_provas',provas,labels);
    const arrivals = distribution('porte_participacoes',participacoes,labels);
    const median = find(read('porte_resumo'),'Mediana');
    if (events && arrivals && Number.isFinite(median?.value) && median.value===Number(meta.mediana) && median.denominator===provas) {
      const small = sum(events.slice(0,2));
      const few = sum(arrivals.slice(0,2));
      const title = 2*small>provas ? 'Mais da metade das provas tem <em>menos de 500 chegadas</em>' : 'Provas e chegadas <em>por tamanho</em>';
      const chart = labels.map((l,i)=>`<div><b>${l}</b>${[events[i],arrivals[i]].map(r=>`<span>
        <i style="width:${r.value}%"></i><strong>${pct(r.value)}</strong></span>`).join('')}</div>`).join('');
      present(page,'Porte das provas',title,`<div class="cal-split">
        <div class="cal-insight"><strong>${pct(100*small/provas)}</strong>
          <p>das provas de rua têm até 499 chegadas. Juntas, elas reúnem <b>${pct(100*few/participacoes)}</b> das chegadas da amostra.</p>
          <p class="cal-sub">A mediana é de ${fmt(median.value,'numero',1)} chegadas por prova. A média é de ${fmt(participacoes/provas,'numero',1)}.</p>
        </div>
        <figure class="cal-size">
          <figcaption>Chegadas por prova</figcaption>
          <div class="cal-legend"><span>% das provas</span><span>% das chegadas</span></div>
          ${chart}
        </figure>
      </div>
      <p class="cal-note">${count(provas)} provas de rua elegíveis ao ranking, com pelo menos uma chegada registrada. Todas as distâncias de cada evento entram juntas. A coleta incompleta pode reduzir o porte observado.</p>`,
        'Ver os gráficos de porte, fontes e CSV','cal-sizes');
    }

    const concentration = root.getElementById('porte-2');
    const split = distribution('porte_concentracao',participacoes,['10% maiores provas','Demais provas']);
    if (!concentration || !split || !valid(provas) || !provas || maiores_provas!==Math.ceil(provas/10) || split[0].count!==maiores_participacoes) return;
    const top = split[0].value;
    const field = (p,label,value)=>`<figure>
      <figcaption>${label}</figcaption>
      <div class="cal-field" aria-hidden="true">${Array.from({length:100},(_,i)=>`<i style="--fill:${Math.min(100,Math.max(0,(p-i)*100))}%"></i>`).join('')}</div>
      <b>${value}</b>
    </figure>`;
    present(concentration,'Concentração das chegadas','Quanto concentram as <em>10% maiores provas?</em>',
      `<div class="cal-fields">
        ${field(100*maiores_provas/provas,'Provas',count(maiores_provas)+' de '+count(provas))}
        <div class="cal-insight"><strong>${pct(top)}</strong><p>das chegadas de rua estão nas <b>${count(maiores_provas)} maiores provas</b> da amostra.</p></div>
        ${field(top,'Chegadas',count(maiores_participacoes)+' de '+count(participacoes))}
      </div>
      <p class="cal-note">Cada ponto representa 1% do total indicado. Ordenamos as provas pelo número de chegadas e arredondamos para cima o tamanho do grupo das maiores.</p>`,
      'Ver a concentração, quantidades, fontes e CSV','cal-concentration');
  }


  const priceLabels = ['Até R$ 50','Acima de R$ 50 até R$ 100','Acima de R$ 100 até R$ 150','Acima de R$ 150 até R$ 200','Acima de R$ 200'];
  const priceShort = ['Até R$ 50','R$ 50 a 100','R$ 100 a 150','R$ 150 a 200','Acima de R$ 200'];

  function price(page,{read,distribution},meta,general) {
    if (!page || !meta) return;
    const {analisadas,calendario} = meta;
    const prefix = general ? 'inscricoes_geral_' : 'inscricoes_';
    const summary = read(prefix+'resumo');
    const median = find(summary,'Mediana'), mean = find(summary,'Média');
    const bands = distribution(prefix+'faixas',analisadas,priceLabels);
    const known = distribution(prefix+'cobertura',calendario,general?
      ['Categoria geral identificada','Com opções, sem geral analisável','Sem opções capturadas']:
      ['Com valor informado','Sem valor informado']);
    if (!bands || !known || ![median,mean].every(r=>r?.unit==='reais' && r.denominator===analisadas &&
        Number.isFinite(r.value) && r.value>.01) || Number(meta.mediana)!==median.value ||
        Number(meta.media)!==mean.value || (general ? known[0].count!==analisadas :
          known[0].count!==analisadas+meta.simbolicas+meta.zeradas+meta.negativas)) return;
    const amount = money(median.value);
    const high = Math.max(...bands.map(r=>r.value));
    const chart = `<figure class="cal-price-chart">
      <figcaption>${general?'Menor preço geral':'Preço de entrada'}<span>${count(analisadas)} provas</span></figcaption>
      ${bands.map((r,i)=>`<div class="${r.value===high?'cal-high':''}">
        <span>${priceShort[i]}</span><i><i style="width:${r.value}%"></i></i><b>${pct(r.value)}</b>
      </div>`).join('')}
      <p>Cada faixa inclui seu limite superior. A média da amostra é ${money(mean.value)}.</p>
    </figure>`;
    const ticket = `<div class="cal-ticket">
      <div><span>Inscrição · Geral</span><strong>${amount}</strong><span>Mediana por prova</span></div>
      <i aria-hidden="true"></i></div>`;
    const left = general ?
      `${ticket}<p>Identificamos a categoria geral em <b>${pct(known[0].value,2)}</b> das provas de rua. São ${count(analisadas)} de ${count(calendario)} no calendário.</p>` :
      `<strong>${amount}</strong><p>é a mediana dos preços de entrada no cadastro. Esse campo pode incluir descontos e categorias especiais.</p>
        <p class="cal-sub">${count(known[0].count)} de ${count(calendario)} provas têm valor informado (${pct(known[0].value)}). A análise inclui ${count(analisadas)} preços acima de R$ 0,01.</p>`;
    const note = general ?
      'Usamos o menor preço acima de R$ 0,01 identificado para o público geral ou adulto em cada prova, sem somar taxas. A amostra mistura kits, lotes e distâncias. Os valores são ofertas capturadas.' :
      'A base de preços resumidos não separa categorias, kits ou lotes. A mediana inclui uma referência por prova e não indica quanto os corredores pagaram. Valores ausentes ficam fora da análise.';
    present(page,general?'Preço da categoria geral':'Preço de entrada no cadastro',
      general?'Quanto custa a <em>inscrição geral?</em>':'Que preço aparece <em>no cadastro?</em>',
      `<div class="cal-split"><div class="cal-insight">${left}</div>${chart}</div>
        <p class="cal-note">${note}</p>`,
      'Ver faixas de preço, cobertura, fontes e CSV',general?'cal-general':'cal-entry');
  }

  function offers(page,{read},meta) {
    if (!page || !meta) return;
    const cuts = ['kit','lote'].map(key=>{
      const series = part=>read('inscricoes_geral_'+key+'_'+part);
      const rows = series('mediana'), sample = series('amostra');
      if (!rows || rows.length!==sample?.length || !rows.every(r=>{
        const base = find(sample,r.label);
        return base && base.unit==='provas' && valid(base.value) && base.value>0 && base.value<=meta.analisadas &&
          r.denominator===base.value && r.unit==='reais' && Number.isFinite(r.value) && r.value>.01;
      })) return;
      return rows.sort((a,b)=>b.value-a.value);
    });
    if (!cuts.every(Boolean)) return;
    const current = chosen(page,0,2);
    const panels = cuts.map((rows,i)=>{
      const max = rows[0].value;
      return panel(i,current,`<figure class="cal-offers">
        <figcaption>${i?'Lote capturado':'Rótulo de kit'}<span>Mediana por prova</span></figcaption>
        ${rows.map(r=>`<div>
          <span>${esc(r.label.replace(' (rótulo)',''))}<small>${count(r.denominator)} ${r.denominator===1?'prova':'provas'}</small></span>
          <i><i style="width:${100*r.value/max}%"></i></i><b>${money(r.value)}</b>
        </div>`).join('')}</figure>`);
    });
    const captions = cuts.map((rows,i)=>{
      const missing = find(rows,i?'Lote não informado':'Kit não identificado');
      if (!missing) return panel(i,current,'<p>Uma mesma prova pode ter ofertas em mais de um grupo.</p>');
      return panel(i,current,`<p>Em <b>${count(missing.denominator)} das ${count(meta.analisadas)} provas</b>, encontramos pelo menos uma oferta geral sem identificação de ${i?'lote':'kit'}.</p>`);
    });
    const tabs = ['Kits','Lotes'].map((label,i)=>`<button type="button" ${option(i,current)}>${label}</button>`).join('');
    present(page,'Kits e lotes','O que muda entre <em>kits e lotes?</em>',
      `<div class="cal-split">
        <div class="cal-insight">
          <svg class="cal-shirt" aria-hidden="true" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 270 225" fill="#101010">
            <path fill="#f4b120" d="M105 0q30 7 60 0l46 15q12 4 21 14l38 44-39 31-23-22q-2 67 5 136-78 14-156 0 7-69 5-136l-23 22L0 73l38-44q9-10 21-14Z"/>
            <path d="M99 2q36 43 72 0l-6-2q-30 7-60 0Z" opacity=".24"/>
            <path d="M98 2l7-2c7 30 53 30 60 0l7 2c-8 42-66 42-74 0ZM3 69l39 31 5-5L8 64Zm264 0-39 31-5-5 39-31Z"/>
            <path d="M96 3Q68 29 62 82L49 63l7 24-14-16-7 3 21-32q7-14 40-39Zm78 0q28 26 34 79l13-19-7 24 14-16 7 3-21-32q-7-14-40-39ZM62 82q8 52 30 92l-21-25 11 57-18-44Zm146 0q-8 52-30 92l21-25-11 57 18-44Z" opacity=".12"/>
            <path d="M62 82q13-60 36-80M208 82Q195 22 172 2M58 212q77 14 154 0" stroke="#101010" opacity=".33" fill="none" stroke-width="1.5" stroke-dasharray="3 2"/>
            <path d="M161 36h12L93 212H81Zm19 0h12l-80 176h-12Z"/>
            <path fill="#fff" opacity=".23" d="m25 53 21-26 31-12-26 17Zm52-8 26-26-18 26-12 34Zm151-13 24 29-25-21-17-14ZM70 204l-6-9 2-32Zm103-13 29-21-14 17Z"/>
            <g transform="rotate(-3 135 119)">
              <rect x="84" y="86" width="106" height="73" rx="3" opacity=".24"/>
              <rect x="82" y="82" width="106" height="73" rx="3" fill="white"/>
              <path d="M100 89h70v3h-70Z"/>
              <text x="135" y="134" text-anchor="middle" style="font:800 49px var(--display,Impact,sans-serif);letter-spacing:-1px" textLength="86" lengthAdjust="spacingAndGlyphs">2026</text>
              <path d="M111 141v7m4-7v7m3-7v7m7-7v7m5-7v7m3-7v7m4-7v7m5-7v7m6-7v7m3-7v7m5-7v7m3-7v7" stroke="#101010" stroke-width="1.7"/>
              <g stroke="#101010" stroke-linecap="round">
                <path d="m87 92 5-5m86 0 5 5m0 53-5 5m-86 0-5-5" stroke-width="4.5"/>
                <path d="m87 92 5-5m86 0 5 5m0 53-5 5m-86 0-5-5" stroke="#bbb" stroke-width="1.6"/>
              </g>
            </g>
          </svg>
          <div aria-live="polite">${captions.join('')}</div>
        </div>
        <div aria-live="polite">${panels.join('')}</div>
      </div>
      <p class="cal-note">Usamos o menor preço geral por prova em cada grupo. Uma prova pode aparecer em várias linhas. Os kits variam em conteúdo e os lotes têm amostras próprias. A comparação não mede reajustes.</p>`,
      'Ver rótulos originais, médias, amostras, fontes e CSV','cal-kits');
    page.querySelector('.chapter-heading').insertAdjacentHTML('beforeend',`<div class="cal-tabs" role="group" aria-label="Comparar preços por kit ou lote">${tabs}</div>`);
  }

  window.CalendarioAnual = {
    render(root,helpers) {
      const source = sources(helpers);
      const calendar = calendarData(helpers,source);
      if (calendar) {
        opening(root.getElementById('calendario'),calendar);
        differences(root.getElementById('calendario-2'),calendar);
        collection(root.getElementById('calendario-3'),calendar);
        periods(root,source,calendar);
      }
      const meta = helpers.data.meta;
      sizes(root,source,meta.porte);
      price(root.getElementById('inscricoes-geral'),source,meta.inscricoes_geral,true);
      offers(root.getElementById('inscricoes-geral-2'),source,meta.inscricoes_geral);
      price(root.getElementById('inscricoes'),source,meta.inscricoes,false);
    }
  };
})();
