(function () {
  'use strict';
  const {escape:esc,format:fmt} = window.EstudoData;
  const main = document.getElementById('content');
  const count = n=>fmt(n,'provas');
  const pct = n=>fmt(n,'percentual',1);
  const valid = n=>Number.isSafeInteger(n) && n>=0;
  const date = s=>esc(window.EstudoParcial.date(s));
  const sum = (rows,key)=>rows.reduce((n,r)=>n+r[key],0);
  const ratio = (v,n)=>v?.unit==='percentual' && valid(v.count) && v.count<=n && v.denominator===n &&
    Number.isFinite(v.value) && Math.abs(100*v.count/n-v.value)<1e-7;
  const years = [2025,2026];
  const modes = ['Todas as modalidades','Rua/trail'];
  const previous = page=>document.getElementById(page.id);

  // Cada seção conserva seu quadro original quando uma das bases não confere.
  function sources({data,get}) {
    const ids = new Set(data.series.map(s=>s.id));
    const read = key=>ids.has(key)?get(key).values:[];
    const cut = data.meta.anual_r2.corte;
    const end = date(cut).slice(0,5);
    const rows = ['eventos_cadastrados','eventos_coletados','eventos_concluintes','cobertura_cadastral']
      .map(id=>read('coleta_'+id));
    function collection(mode,year) {
      const label = `${year} · até ${end} · ${mode}`;
      const selected = rows.map(list=>list.find(v=>v.label===label));
      const [registered,collected,eligible,rate] = selected;
      const n = registered?.value;
      if (!valid(n) || !n || !selected.slice(0,3).every(r=>r?.unit==='numero' && valid(r.value) &&
          r.value===r.count && r.denominator===n) || !ratio(rate,n) || rate.count!==collected.value ||
          eligible.value>collected.value) return;
      return {numbers:[n,collected.value,eligible.value],rate:rate.value};
    }
    const sets = modes.map(mode=>years.map(y=>collection(mode,y)));
    const total = data.totais_atuais;
    const coverage = data.comparativo?.provas?.meses_completos;
    const measures = ['cadastradas','coletadas','elegiveis'];
    const agreed = rows.every(list=>list.length===years.length*modes.length) && sets[0].every((record,i)=>
      record && record.numbers.every((v,j)=>v===coverage?.[measures[j]+'_'+years[i]]));
    const comparison = agreed && sets[1].every((record,i)=>record && record.numbers.every((v,j)=>v<=sets[0][i].numbers[j]));
    const current = agreed && sets[0][1].numbers[0]===total?.eventos ? sets[0][1] : null;
    return {read,cut,end,sets,meta:data.meta,total,current,comparison:comparison && current};
  }

  function present(page,style,label,title,body,summary) {
    const content = page.querySelector('.page-content');
    const warning = content.querySelector('.annual-work-warning');
    const more = document.createElement('details');
    more.className = 'fr-details';
    more.innerHTML = `<summary>${summary}</summary>`;
    more.open = !!previous(page)?.querySelector('.fr-details[open]');
    more.append(...content.childNodes);
    page.dataset.label = label;
    page.classList.add('fr',style);
    page.querySelector('h2').innerHTML = title;
    page.querySelector('.chapter-heading p')?.remove();
    content.innerHTML = body;
    if (warning) content.prepend(warning);
    content.append(more);
  }

  function selected(page,n) {
    const before = previous(page)?.querySelector('[data-fr-pick][aria-pressed=true]');
    const index = Number(before?.dataset.frPick);
    return valid(index) && index<n ? index : 0;
  }
  const pick = (i,current)=>`type="button" data-fr-pick="${i}" aria-pressed="${i===current}"`;
  const show = (i,current)=>`data-fr-panel="${i}" ${i===current?'':'hidden'}`;

  function choose(button) {
    const section = button.closest('.fr');
    const key = button.dataset.frPick;
    section.querySelectorAll('[data-fr-pick]').forEach(n=>n.setAttribute('aria-pressed',String(n===button)));
    section.querySelectorAll('[data-fr-panel]').forEach(n=>n.hidden=n.dataset.frPanel!==key);
    section.querySelectorAll('[data-fr-arc]').forEach(n=>n.classList.toggle('fr-muted',key!=='0' && n.dataset.frArc!==key));
    const list = section.querySelector('.fr-list');
    if (list) {
      list.querySelectorAll('[data-fr-case]').forEach(n=>n.hidden=key!=='0' && n.dataset.frCase!==key);
      list.open = true;
    }
  }
  main.addEventListener('click',e=>{
    const arc = e.target.closest('[data-fr-arc]');
    const button = arc ? arc.closest('.fr').querySelector(`[data-fr-pick="${arc.dataset.frArc}"]`) : e.target.closest('[data-fr-pick]');
    if (!button) return;
    choose(button);
    // Trazer o começo da lista filtrada para a tela sem levar o foco das setas.
    if (button.matches('.fr-reason,.fr-all')) {
      button.closest('.fr').querySelector('.fr-case:not([hidden])>summary')?.scrollIntoView({block:'nearest',behavior:'instant'});
    }
  });
  main.addEventListener('keydown',e=>{
    const button = e.target.closest('[data-fr-pick]');
    if (!button) return;
    const options = Array.from(button.closest('.fr').querySelectorAll('[data-fr-pick]'));
    const i = options.indexOf(button);
    const keys = {Home:0,End:options.length-1,ArrowRight:i+1,ArrowLeft:i-1,ArrowUp:i-1,ArrowDown:i+1};
    if (!Object.hasOwn(keys,e.key)) return;
    e.preventDefault();
    const next = options[keys[e.key]];
    if (next) {
      choose(next);
      next.focus();
    }
  });

  function opening(page,{meta,current,total,cut}) {
    if (!page || !current || !valid(total.resultados) || total.resultados<current.numbers[2] ||
        total.resultados!==meta.anual_r2.pares?.calendario?.[2026]?.participacoes) return;
    const wrap = page.querySelector('.method-grid');
    const criteria = wrap?.lastElementChild;
    if (!criteria || !wrap.querySelector('h2')) return;
    const intro = wrap.firstElementChild;
    const steps = ['provas cadastradas','com resultado coletado','com chegada elegível'];
    const currentYear = meta.ano;
    const sources = [['Calendário',meta.totais_fontes?.eventos],['Participações',meta.totais_fontes?.resultados]]
      .map(([name,text])=>text?`<p><b>${name}</b> · ${esc(text)}</p>`:'').join('');
    page.classList.add('fr','fr-opening');
    page.dataset.label = 'Como contamos as chegadas';
    page.setAttribute('aria-labelledby','fontes-title');
    wrap.classList.remove('method-grid');
    const heading = document.createElement('div');
    heading.className = 'chapter-heading';
    heading.append(intro);
    const title = intro.querySelector('h2');
    title.id = 'fontes-title';
    title.innerHTML = `Como contamos <em>${count(total.resultados)}</em> chegadas`;
    intro.insertAdjacentHTML('beforeend',`<p>Quem completa três provas soma <b>três participações</b>. Cada chegada precisa estar homologada e marcada como concluída.</p>`);
    heading.insertAdjacentHTML('beforeend',`<figure class="fr-course">
      <figcaption>Do cadastro à chegada <span>Brasil · ${esc(currentYear)}</span></figcaption>
      <div class="fr-finish">
        <ol>${steps.map((text,i)=>`<li><strong>${count(current.numbers[i])}</strong>${text}</li>`).join('')}</ol>
        <svg xmlns="http://www.w3.org/2000/svg" class="fontes-chegada" viewBox="0 0 200 280" aria-hidden="true" fill="#f7f7f5">
          <g stroke-linejoin="round" stroke-linecap="round">
            <path fill="#777" d="M96 46C70 14 61 57 34 32c4 12 13 17 23 17l-13 1c17 11 34-2 47 7Z"/>
            <path fill="#292929" d="M95 49C78 25 66 54 45 43c14 14 33-3 47 12Z"/>
            <path fill="#ababaa" d="M81 81c-7-4-15-3-18-6l-16-8c-3-10-11-18-18-26l-3-10-7-8-4-1-9 8 2 7 6 7 7 3c5 14 10 24 16 31l22 14 17 8Zm44 1 11-6 18-22c-1-11 4-22 4-33l-3-6 3-10 4-3 12 3 3 7-4 8-5 4c4 18 1 32-1 38l-21 31-12 6Z"/>
            <path fill="#eee" d="M9 30l8-7 5 4-6 4-3 6-2-5Zm12 16 6 1 16 25 24 15-5 2-23-13c-7-8-13-19-18-30Zm139-25-3-7 3-8 4-2-2 10 6 5Zm-5 34c0-11 4-20 4-30l4 1-1 25-5 9-14 16-9 3Z"/>
            <path fill="none" stroke="#323232" stroke-width="2" d="m16 39 2-5 6-2m-6 2-4-4m150-18 7 2 1 4m-1-4 2-6m-7 5 2-7"/>
            <path fill="#494949" d="m29 43 15 21-3-10Zm18 26 16 6 13 4-4 12-10-7Zm99 21 19-29-3-4-9 18-17 10Zm19-36 3-27-3 10Z"/>
            <path fill="#aaa" d="M88 81c10-2 10-6 9-17l16 1c-2 9 0 12 10 15l-3 22-27 1Z"/>
            <path fill="#484848" d="M97 64q1 10-3 14l19 13-7-12 6-5 1-8Z"/>
            <path fill="#aaa" d="M92 58q-5-7 1-15l23-4 3 11 4 5-4 2q0 13-8 16c-7 2-13-5-16-9Z"/>
            <path d="m114 45 4 7-4 4 3 5-6 3-3 7 8-3 3-11 4-2-4-5-3-11Z"/>
            <path fill="#272727" stroke="#777" stroke-width="1.5" d="M95 65c-10-7-10-23 0-28q13-8 23 2l3 5-8-3 2 3-11-1-8 12-4-1q-3 4 3 11Z"/>
            <path fill="none" stroke="#222" stroke-width="1.7" d="m105 50 6-2m-4 5 4-1m-2 11q4 2 7-2"/>
            <path fill="#b4b4b2" d="m99 165 30 2c6 15 8 29 5 43-1 14-6 31-15 45l-11-3c2-17 1-30 4-40-9-14-14-27-13-47Z"/>
            <path fill="#555" d="M105 176q7 28 15 34l-5 8 2 4-8 30 1-28 2-12-14-33Z"/>
            <path fill="#e3e3e0" d="m127 179 4 14v18l-9 26 4-24-3-5Z"/>
            <path d="M109 241l13 4-4 11 8 6 11 4 4 6-6 3h-26l-7-4 2-8Z"/>
            <path fill="#232323" d="m107 249 12 3-3 5 9 6-10-2-9 5 1-7-4 7Zm-3 19 14 3 21-2-3 3-26 1Z"/>
            <path fill="#262626" stroke="#aaa" stroke-width="2" d="m83 137-8 22-7 18 32 9 5-10 2 10 28-6q-1-17-12-35Z"/>
            <path fill="#080808" d="m82 158-10 16 20-9 9 16 5-11 4 12 16-3-10-7-8-12-8-3-7 8Z"/>
            <path d="m84 148 6 1-6 12-10 13 8-18Zm38 5 5 2 8 24-6 1Z"/>
            <path fill="#c3c3c1" d="M97 188q-3 9-10 17l-16 23-13-3c-2-14 2-31 4-44q4-14 18-11 16 2 17 18Z"/>
            <path fill="#555" d="M96 182q4 9-5 18l-21 29-6-5 10-20 10-9-5-3 8-3-2-11Z"/>
            <path d="m62 190 7-12 8-3-8 2-6 5Zm3 1 5 4-10 20Z"/>
            <path d="m57 214 18 5-6 9c0 7-9 13-20 15l-11-2 1-7 8-4 9-8Z"/>
            <path fill="#202020" d="m55 225 11 4 5-6-12-3-1 4-8 6 5-1 6 5-2-5Zm-16 12 10 1 18-5-6 5-15 3-7-2Z"/>
            <path d="m79 79 12-1q8 15 17 15 7 0 9-15l12 2q-1 18 11 24c-9 14-17 24-15 41l-3 10-43-5c4-15 2-24-12-44q14-9 12-27Z"/>
            <path fill="#444" d="M79 81q0 17-12 25l13 23-1-15 11-4-9 1-7-7q8-9 5-23Zm50 7c1 8 5 13 11 16l-16 30-2-19 7-6-14 4 15-9Z"/>
            <path fill="#aaa" d="m87 96 23 5-14 1Zm22 29 16-10-8 12-8 6 6-8-19 4Z"/>
            <path fill="#f4b120" d="M1 121c19 1 28 9 42 23l-8 16c-10-7-19-10-31-10l8-13Zm149 6c21 4 40-6 49-19l-4 18 5 11q-23 16-49 10Z"/>
            <path fill="#ac680c" d="M23 129c16 8 30 6 48-1l-13 23-23 9Zm120-5c14 9 28 10 40 5-6 5-9 17-23 25l-26-5Z"/>
            <path fill="#f4b120" d="M35 160q5-15 18-24c29-21 69-19 107 0l-8 9 8 9c-42-12-82-11-125 6Z"/>
            <path fill="#ffcf56" d="M44 150q34-33 91-19-54-9-91 19Z"/>
            <path fill="#777" d="M16 247h30l-4 3H11zm16 8h42l-3 2H28zm108-36h29l-3 3h-31zm-6 9h17l-3 2h-17z"/>
          </g>
        </svg>
      </div>
    </figure>`);
    const content = document.createElement('div');
    content.className = 'page-content';
    content.innerHTML = `<p class="fr-note">Provas de 01/01 a ${date(cut)}, pela data de encerramento.${meta.ultima_data_evento?` A última prova com chegadas registradas é de ${date(meta.ultima_data_evento)}.`:''} A comparação com 2025 usa o mesmo período.</p>
      <details class="fr-details"><summary>Ver fontes, critérios e limites da comparação</summary>
        <div class="fr-method"><div><h3>Origem dos totais</h3>${sources}
          <p>As tabelas de cada gráfico trazem a fonte e a base de cálculo. O CSV preserva a precisão dos valores.</p>
          <a href="#coleta">Comparar a coleta dos dois anos →</a></div></div>
      </details>`;
    content.querySelector('details').open = !!previous(page)?.querySelector('.fr-details[open]');
    content.querySelector('.fr-method').append(criteria);
    wrap.replaceChildren(heading,content);
  }

  function mapping(page,{read,meta,cut}) {
    if (!page || meta.mapeamento?.corte!==cut) return;
    const rows = read('mapeamento_real');
    const keys = ['Provas mapeadas','Com resultado coletado','Sem coleta, com link',
      'Sem coleta/link, situação conhecida','Sem resultado, link ou situação conhecida'];
    const categories = keys.map(key=>rows.find(r=>r.label===key));
    const [mapped,...parts] = categories;
    const base = mapped?.denominator;
    if (!valid(base) || !base || rows.length!==keys.length || !categories.every(r=>ratio(r,base)) ||
        sum(parts,'count')!==base || sum(parts.slice(0,3),'count')!==mapped.count) return;
    const current = selected(page,5);
    const names = ['Com resultado coletado','Com link, sem coleta','Situação conhecida','Sem informação suficiente'];
    const descriptions = [
      'Basta uma linha de resultado. A coleta pode ser parcial.',
      'Há um link para o resultado, mas o portal ainda não tem os registros da prova.',
      'A situação está identificada, por exemplo, prova cancelada ou sem resultado. Não há coleta ou link.',
      'Faltam resultado, link e situação reconhecida. Uma busca sem sucesso mantém a prova pendente.'
    ];
    const extra = mapped.count-parts[0].count;
    let start = 0;
    const arcs = parts.map((r,i)=>{
      const offset = start;
      start+=r.value;
      return `<circle cx="110" cy="110" r="92" pathLength="100" data-fr-arc="${i+1}"
        class="fr-c${i} ${current && current!==i+1?'fr-muted':''}"
        stroke-dasharray="${r.value} 100" stroke-dashoffset="-${offset}"/>`;
    });
    const list = parts.map((r,i)=>`<button ${pick(i+1,current)} class="fr-part fr-c${i}">
      <i></i><span>${names[i]}</span><b>${count(r.count)}</b><span>${pct(r.value)}</span></button>`);
    const copy = [`Das <b>${count(mapped.count)}</b> provas mapeadas, <b>${count(extra)}</b> têm link ou situação conhecida, mesmo sem resultados coletados.`,...descriptions];
    present(page,'fr-mapping','Cobertura do calendário','O que conta como <em>prova mapeada?</em>',
      `<div class="fr-split">
        <figure class="fr-wheel">
          <svg viewBox="0 0 220 220" aria-hidden="true" fill="none" stroke-width="29" transform="rotate(-90)">${arcs.join('')}</svg>
          <button ${pick(0,current)} aria-label="Ver o total mapeado, ${pct(mapped.value)}"><strong>${pct(mapped.value)}</strong>mapeadas</button>
        </figure>
        <figure class="fr-legend">
          <figcaption>${count(base)} provas com UF identificada</figcaption>
          <div role="group" aria-label="Detalhar a situação das provas">${list.join('')}</div>
          <div class="fr-explain" aria-live="polite">${copy.map((v,i)=>`<p ${show(i,current)}>${v}</p>`).join('')}</div>
        </figure>
      </div>
      <p class="fr-note">Selecione uma situação para ver o critério. O centro do gráfico volta ao total. Cada prova entra uma vez, na primeira categoria que se aplica. A cobertura se refere ao calendário conhecido do portal.</p>`,
      'Ver categorias originais, critérios, fontes e CSV');
  }

  function collection(page,{sets,comparison,end}) {
    if (!page || !comparison) return;
    const current = selected(page,modes.length);
    const panels = sets.map(([before,now],i)=>{
      const delta = now.rate-before.rate;
      const difference = Math.abs(delta)<.05 && delta!==0 ? (delta>0?'&lt;0,1':'&gt;−0,1') :
        (delta>0?'+':'')+fmt(delta,'numero',1).replace('-','−');
      const collected = now.numbers[1];
      const missing = collected-now.numbers[2];
      const percent = n=>fmt(n,'percentual',2);
      const trend = delta===0 ? 'A proporção de provas com coleta ficou em <b>'+percent(now.rate)+'</b> nos dois anos.' :
        `A coleta passou de <b>${percent(before.rate)}</b> das provas em 2025 para <b>${percent(now.rate)}</b> em 2026.`;
      const gauges=[before,now].map(({rate},k)=>`<div>
        <svg viewBox="0 0 200 104" fill="none" stroke-width="13" aria-hidden="true" focusable="false">
          <path d="M8 100a92 92 0 0 1 184 0" stroke="#393939"/>
          <path d="M8 100a92 92 0 0 1 184 0" stroke="currentColor" pathLength="100" stroke-dasharray="${rate} 100"/>
        </svg><b>${percent(rate)}</b><span>${years[k]}</span>
      </div>`);
      const lines=['Cadastradas','Com resultado coletado','Com chegada elegível'].map((label,j)=>
        `<tr><th scope="row">${label}</th>${[before,now].map(v=>`<td>${count(v.numbers[j])}</td>`).join('')}</tr>`);
      return `<div ${show(i,current)}><div class="fr-split">
        <div class="fr-insight"><strong>${difference} <small>p.p.</small></strong>
          <p>${trend}</p>
          <p class="fr-sub">${missing ? `Em ${count(missing)} ${missing===1?'prova':'provas'} de 2026, há resultados coletados, mas nenhuma chegada atende aos critérios do estudo.` :
            'Em 2026, todas as provas com resultados coletados têm ao menos uma chegada elegível.'}</p>
        </div>
        <figure class="fr-coverage">
          <figcaption>Coleta entre as provas cadastradas <span>01/01 a ${end}</span></figcaption>
          <div class="fr-gauges">${gauges.join('')}</div>
          <table><thead><tr><th scope="col">Provas no período</th>${years.map(y=>`<th scope="col">${y}</th>`).join('')}</tr></thead>
          <tbody>${lines.join('')}</tbody></table>
        </figure>
      </div></div>`;
    });
    present(page,'fr-collection','Coleta de resultados','Quanto do calendário <em>tem resultados?</em>',
      `<div aria-live="polite">${panels.join('')}</div>
      <p class="fr-note">Aqui entram também os cadastros sem UF reconhecida. Uma linha de resultado já conta como coleta, mesmo que a lista esteja incompleta. As provas de rua e trail fazem parte do total.</p>`,
      'Ver períodos, modalidades, fontes e CSV');
    page.querySelector('.chapter-heading').insertAdjacentHTML('beforeend',`<div class="fr-tabs" role="group" aria-label="Modalidades da comparação">
      ${['Todas as modalidades','Rua e trail'].map((v,i)=>`<button ${pick(i,current)}>${v}</button>`).join('')}</div>`);
  }

  // As linhas em revisão não entram como novas chegadas. Reutilizar evidências e links do leitor.
  function review(page,{meta,cut,read}) {
    const m = meta.maratonas_revisao;
    if (!page || m?.corte!==cut || !m.casos?.length || !m.resumo?.length) return;
    const cases = m.casos;
    const summary = read('maratonas_revisao_situacoes');
    const events = read('maratonas_revisao_eventos');
    const articles = Array.from(page.querySelectorAll('.review-card'));
    const groups = m.resumo.slice().sort((a,b)=>b.eventos-a.eventos);
    const size = cases.length;
    if (size!==m.total || size!==articles.length || events.length!==size ||
        groups.length!==summary.length || sum(groups,'eventos')!==size ||
        !valid(m.com_historico) || !valid(m.sem_historico) || m.com_historico+m.sem_historico!==size ||
        new Set(groups.map(r=>r.grupo)).size!==groups.length ||
        !groups.every(r=>{
          const n = cases.filter(c=>c.grupo===r.grupo && c.situacao===r.situacao).length;
          const value = summary.find(v=>v.label===r.situacao);
          return r.eventos===n && value?.value===n && value.count===n && value.denominator===size;
        }) ||
        !cases.every((c,i)=>valid(c.id_evento) && valid(c.elegiveis) && valid(c.linhas_brutas) && c.elegiveis<=c.linhas_brutas &&
          articles[i].querySelector('h4')?.textContent===c.nome_evento && articles[i].querySelector('details>summary') &&
          events.some(r=>r.label==='#'+c.id_evento+' · '+c.nome_evento && r.count===c.elegiveis && r.value===c.situacao))) return;
    const current = selected(page,groups.length+1);
    const rows = groups.map((group,i)=>`<button class="fr-reason" ${pick(i+1,current)} aria-controls="fr-cases">
      <span>${esc(group.situacao)}</span>
      <span class="fr-dots" aria-hidden="true">${'<i></i>'.repeat(group.eventos)}</span>
      <b>${count(group.eventos)}</b>
    </button>`);
    const options = [{situacao:'Todos os eventos',eventos:size},...groups];
    const filters = options.map((g,i)=>`<span ${show(i,current)}>${esc(g.situacao)} · ${count(g.eventos)}</span>`);
    const history = m.com_historico && m.data_evidencias ?
      `As evidências de ${date(m.data_evidencias)} em ${count(m.com_historico)} eventos precisam de nova conferência.`:'';
    present(page,'fr-review','Revisão dos 42 km','<em>42 km</em> no resultado. E no cadastro?',
      `<div class="fr-split">
        <div class="fr-insight">
          <strong>${count(size)}</strong>
          <p>${size===1?'evento tem':'eventos têm'} resultados marcados como <b>42 km</b> sem percurso de rua correspondente no cadastro.</p>
          <p class="fr-sub">${m.sem_historico?`<b>${count(m.sem_historico)}</b> ${m.sem_historico===1?'aguarda':'aguardam'} a primeira revisão. `:''}${history}</p>
        </div>
        <figure class="fr-reasons">
          <figcaption>Triagem dos eventos <span>1 ponto = 1 evento</span></figcaption>
          <div role="group" aria-label="Filtrar eventos pela situação">${rows.join('')}
            <button class="fr-all" ${pick(0,current)} aria-controls="fr-cases">Todos os eventos <b>${count(size)}</b></button>
          </div>
          <p>Selecione uma situação para consultar as provas e as evidências.</p>
        </figure>
      </div>
      <p class="fr-note">Triagem de ${date(m.verificado_em)}. Mesmo com a distância confirmada, ainda é preciso verificar terreno, modalidade e conclusão individual. A lista é para auditoria e não acrescenta chegadas ao estudo.</p>
      <details class="fr-list" id="fr-cases"><summary>Consultar casos <span aria-live="polite">${filters.join('')}</span></summary></details>`,
      'Ver critérios da triagem, fontes e CSV');
    const list = page.querySelector('.fr-list');
    const old = previous(page);
    list.open = !!old?.querySelector('.fr-list[open]');
    cases.forEach((c,i)=>{
      const index = groups.findIndex(g=>g.grupo===c.grupo)+1;
      const detail = articles[i].querySelector('details');
      detail.className = 'fr-case';
      detail.dataset.frCase = index;
      detail.dataset.event = c.id_evento;
      detail.hidden = current!==0 && current!==index;
      detail.open = !!old?.querySelector(`.fr-case[data-event="${c.id_evento}"][open]`);
      detail.querySelector('summary').innerHTML = `<span><b>${esc(c.nome_evento)}</b>
        <small>${date(c.data_final)} · ${esc(c.cidade)}/${esc(c.estado)} · #${c.id_evento}</small>
        <small>${esc(c.situacao)}</small></span>
        <span><b>${count(c.elegiveis)} ${c.elegiveis===1?'linha':'linhas'} pela regra atual</b><small>${count(c.linhas_brutas)} ${c.linhas_brutas===1?'linha bruta':'linhas brutas'}</small></span>`;
      list.append(detail);
    });
    page.querySelector('.review-cards').remove();
    page.querySelector('.marathon-review-metrics')?.remove();
    const card = page.querySelector('.fr-details [data-series]');
    card.querySelector('.chart-subtitle').textContent = 'O CSV e a tabela incluem todos os casos, independentemente do filtro.';
  }

  function plan(page,{meta,cut},root) {
    const work = meta.edicao_trabalho;
    const topics = work?.temas;
    if (!page || !topics?.length || !work.periodo_alvo_fim) return;
    const articles = Array.from(page.querySelectorAll('.annual-work-grid article'));
    if (articles.length!==topics.length || !topics.every((t,i)=>t.status && t.titulo &&
        articles[i].querySelector('h3')?.textContent===t.titulo && articles[i].querySelector('a'))) return;
    const targets = {idade_anual:'idades-2',inscricoes:'inscricoes-geral',cna:'faixas',ritmo42:'ritmo42-trabalho',
      maratonas:'maratonas-revisao',floripa:'maratonas',q4:'calendario'};
    const groups = Array.from(new Set(topics.map(t=>t.status))).map(status=>({
      status,items:topics.filter(t=>t.status===status)
    })).sort((a,b)=>b.items.length-a.items.length);
    const current = selected(page,groups.length);
    const old = previous(page);
    const filters = groups.map((g,i)=>`<button class="fr-status fr-c${i%4}" ${pick(i,current)}>
      <i></i><span>${esc(g.status)}</span><b>${count(g.items.length)}</b></button>`);
    const blocks = groups.map((g,i)=>`<div ${show(i,current)}><h3>${esc(g.status)}</h3></div>`);
    const content = page.querySelector('.page-content');
    page.classList.add('fr','fr-plan');
    page.dataset.label = 'Pendências da edição';
    page.querySelector('h2').innerHTML = 'O que falta para <em>fechar a edição?</em>';
    page.querySelector('.chapter-heading p')?.remove();
    content.innerHTML = `<div class="fr-split">
      <figure class="fr-summary">
        <figcaption>${count(topics.length)} temas no plano anual</figcaption>
        <div class="fr-track" aria-hidden="true">${groups.map((g,i)=>`<i class="fr-c${i%4}"></i>`.repeat(g.items.length)).join('')}</div>
        <div role="group" aria-label="Consultar temas por situação">${filters.join('')}</div>
        <p>Selecione uma situação para consultar os temas e os critérios de conclusão.</p>
      </figure>
      <div class="fr-topics" aria-live="polite">${blocks.join('')}</div>
    </div>
    <p class="fr-note">O notebook reúne os dados e o plano de revisão. A base vai até ${date(cut)}. O fechamento depende da carga até ${date(work.periodo_alvo_fim)} e da aprovação editorial.</p>`;
    const panels = page.querySelectorAll('[data-fr-panel]');
    topics.forEach((t,i)=>{
      const panel = panels[groups.findIndex(g=>g.status===t.status)];
      const topic = document.createElement('details');
      topic.className = 'fr-topic';
      topic.dataset.topicIndex = i;
      const prior = old?.querySelector(`.fr-topic[data-topic-index="${i}"]`);
      topic.open = prior ? prior.open : !panel.querySelector('details');
      topic.innerHTML = `<summary>${esc(t.titulo)}</summary>`;
      topic.append(...articles[i].querySelectorAll('p'));
      const criterion = topic.querySelector('p b');
      if (criterion?.textContent==='Para entrar:') criterion.textContent = 'Critério de conclusão';
      const links = document.createElement('div');
      const target = targets[t.id];
      if (target && root.getElementById(target)) links.innerHTML = `<a href="#${target}">Ver no estudo →</a>`;
      links.append(...articles[i].querySelectorAll('a,small'));
      if (t.celulas?.length===1 && links.querySelector('small'))
        links.querySelector('small').textContent = 'Célula '+t.celulas[0];
      topic.append(links);
      panel.append(topic);
    });
  }

  window.FontesAnual = {
    render(root,helpers) {
      const source = sources(helpers);
      opening(root.getElementById('fontes'),source);
      mapping(root.getElementById('mapeamento'),source);
      collection(root.getElementById('coleta'),source);
      review(root.getElementById('maratonas-revisao'),source);
      plan(root.getElementById('plano-anual'),source,root);
    }
  };
})();
