(function () {
  'use strict';
  const {format:fmt,escape:esc} = window.EstudoData;
  const count = n=>fmt(n,'participacoes');
  const pct = (v,d=1)=>v>0 && v<.5*10**-d ? '&lt;'+fmt(10**-d,'percentual',d) : fmt(v,'percentual',d);
  const main = document.getElementById('content');
  const valid = n=>Number.isSafeInteger(n) && n>=0;
  const sum = rows=>rows.reduce((total,r)=>total+r.value,0);
  const descending = rows=>rows.slice().sort((a,b)=>b.value-a.value);
  const leading = rows=>rows.filter(r=>r.value===rows[0].value);
  const rank = (rows,r)=>String(1+rows.findIndex(v=>v.value===r.value)).padStart(2,'0');
  const thresholds = ['sub4','sub3','sub2h30'];
  const limits = ['4h','3h','2h30'];
  const times = ['tempo_mediano','tempo_medio','tempo_menor'];
  const timeNames = ['Mediana','Média','Menor tempo'];
  const groups = ['top10','top100','top5pct','top10pct','top50pct'];
  const groupNames = ['Top 10','Top 100','Top 5%','Top 10%','Top 50%'];

  // Abreviações apenas para exibição. A chave continua sendo o rótulo integral com data.
  function race(label) {
    const [,title,date] = /^(.*?)(?: · (\d\d\/\d\d))?$/.exec(label) || [];
    let name = (title || label).replace(/ 2026$/,'')
      .replace(/^Maratona Internacional d[eo] /i,'')
      .replace(/^Maratona de /i,'')
      .replace(/^1ª MARATONA E 17ª MEIA MARATONA INTERNACIONAL DE BELO HORIZONTE$/,'Belo Horizonte')
      .replace(/^MARATONA MONUMENTAL DE BRASÍLIA$/,'Monumental de Brasília');
    if (name==='Porto Alegre' || name==='São Paulo') name = 'Internacional de '+name;
    return {label,name:esc(name),date:esc(date)};
  }
  const raceName = r=>`<span class="mar-name" title="${esc(r.label)}">${r.name}</span>`;
  const ratio = (r,n)=>r.unit==='percentual' && r.denominator===n && valid(r.count) && r.count<=n &&
    Number.isFinite(r.value) && Math.abs(100*r.count/n-r.value)<1e-7;

  // Cruzar as séries por prova, inclusive se vierem em ordens diferentes.
  function sources({get,data}) {
    const ids = new Set(data.series.map(s=>s.id));
    const read = key=>ids.has('maratonas_'+key) ? get('maratonas_'+key).values : [];
    const rows = read('concluintes');
    const meta = data.meta.maratonas;
    if (!meta || !/^\d{4}-\d\d-\d\d$/.test(meta.corte) || rows.length!==10 ||
        !rows.every(r=>r.label && valid(r.value) && r.value>0 && r.value===r.count && r.unit==='participacoes') ||
        new Set(rows.map(r=>r.label)).size!==rows.length) return;
    const races = descending(rows).map(r=>({...race(r.label),base:r.value,value:r.value}));
    const names = races.map(r=>r.name);
    races.forEach(r=>{if (names.indexOf(r.name)!==names.lastIndexOf(r.name)) r.name=esc(r.label);});
    const total = sum(races);
    if (total!==meta.top10_concluintes || !valid(meta.concluintes) || total>meta.concluintes ||
        !valid(meta.eventos) || meta.eventos<races.length) return;

    function byRace(key,check) {
      const series = read(key);
      if (series.length!==races.length) return;
      const ordered = races.map(r=>series.find(v=>v.label===r.label));
      if (ordered.every((v,i)=>v && check(v,races[i].base))) return ordered;
    }
    function duration(key,i) {
      const values = byRace(key,(v,n)=>{
        if (v.denominator!==n || !/^\d\d:[0-5]\d:[0-5]\d(?:\.\d+)?$/.test(v.value)) return false;
        if (i===undefined) return v.unit==='duracao_hh_mm_ss';
        const size = i<2 ? Math.min(n,[10,100][i]) : Math.ceil(n*[5,10,50][i-2]/100);
        return v.unit==='tempo' && v.count===size;
      });
      if (!values) return;
      const clock = values.map((v,j)=>{
        const [h,m,s] = v.value.split(':').map(Number);
        return {...races[j],clock:v.value.replace('.',','),size:v.count,value:3600*h+60*m+s};
      });
      if (clock.every(v=>v.value>0)) return clock;
    }
    function cutoff(key) {
      const shares = byRace(key+'_percentual',ratio);
      const values = byRace(key+'_contagem',(v,n)=>v.unit==='participacoes' && v.denominator===n && v.value===v.count && valid(v.value));
      if (values && shares && shares.every((s,i)=>s.count===values[i].value))
        return races.map((r,i)=>({...r,value:values[i].value,share:shares[i].value}));
    }
    return {meta,races,total,byRace,duration,cutoff};
  }

  function present(page,label,title,body,summary,style) {
    const content = page.querySelector('.page-content');
    const warning = content.querySelector('.annual-work-warning');
    const more = document.createElement('details');
    more.className = 'mar-details';
    more.innerHTML = `<summary>${summary}</summary>`;
    more.open = !!document.getElementById(page.id)?.querySelector('.mar-details[open]');
    more.append(...content.childNodes);
    page.dataset.label = label;
    page.classList.add('mar',style);
    page.querySelector('h2').innerHTML = title;
    page.querySelector('.chapter-heading p')?.remove();
    content.innerHTML = body;
    if (warning) content.prepend(warning);
    content.append(more);
  }

  function chosen(page,initial,limit) {
    const before = document.getElementById(page.id)?.querySelector('[data-mar-pick][aria-pressed=true],.mar-select');
    const n = Number(before?.dataset.marPick ?? before?.value);
    return Number.isInteger(n) && n>=0 && n<limit ? n : initial;
  }
  const option = (i,current)=>`data-mar-pick="${i}" aria-pressed="${i===current}" tabindex="${i===current?0:-1}"`;
  const panel = (i,current,body)=>`<div data-mar-panel="${i}" ${i===current?'':'hidden'}>${body}</div>`;

  function activate(control) {
    const section = control.closest('.mar');
    const key = control.dataset.marPick ?? control.value;
    section.querySelectorAll('[data-mar-pick]').forEach(button=>{
      button.setAttribute('aria-pressed',String(button===control));
      button.tabIndex = button===control ? 0 : -1;
    });
    section.querySelectorAll('[data-mar-panel]').forEach(n=>n.hidden=n.dataset.marPanel!==key);
  }
  function select(event) {
    const button = event.target.closest('[data-mar-pick]');
    if (!button) return;
    const medal = button.matches('.mar-medal');
    if (event.type==='keydown') {
      const next = button.nextElementSibling, prev = button.previousElementSibling;
      const keys = {ArrowRight:next,ArrowLeft:prev,...(medal?{ArrowDown:next,ArrowUp:prev}:{}),
        Home:button.parentElement.firstElementChild,End:button.parentElement.lastElementChild};
      if (!Object.hasOwn(keys,event.key)) return;
      event.preventDefault();
      keys[event.key]?.focus({preventScroll:!medal});
      return;
    }
    if (button.getAttribute('aria-pressed')!=='true') activate(button);
    if (medal && event.type==='click' && matchMedia('(max-width:1000px)').matches) {
      button.closest('.mar-split').querySelector('[aria-live]').scrollIntoView({block:'nearest'});
    }
  }
  for (const type of ['click','focusin','keydown']) main.addEventListener(type,select);
  main.addEventListener('change',e=>{if (e.target.matches('.mar-select')) activate(e.target);});

  function tabs(label,items,current) {
    return `<div class="mar-tabs" role="group" aria-label="${label}">${items.map((item,i)=>
      `<button type="button" ${option(i,current)}>${item}</button>`).join('')}</div>`;
  }
  function dropdown(page,races,initial) {
    const index = chosen(page,initial,races.length);
    const select = `<label class="mar-period">Prova<select class="mar-select">${races.map((r,i)=>
      `<option value="${i}" ${i===index?'selected':''}>${r.name}${r.date?' · '+r.date:''}</option>`).join('')}</select></label>`;
    page.querySelector('.chapter-heading').insertAdjacentHTML('beforeend',select);
    return index;
  }

  function opening(page,{meta,races,total,byRace}) {
    const women = byRace('feminino',ratio);
    const men = byRace('masculino',ratio);
    if (!women || !men || women.some((r,i)=>r.count+men[i].count>r.denominator)) return;
    const female = descending(races.map((r,i)=>({...r,value:women[i].value})));
    const share = 100*women.reduce((n,v)=>n+v.count,0)/total;
    const current = chosen(page,0,2);
    const panels = [races,female].map((list,i)=>{
      const best = list[0];
      const leaders = leading(list).length;
      const caption = i ? `As mulheres representam <b>${pct(share)}</b> das chegadas nas dez provas.` :
        leaders>1 ? `${leaders} provas dividem a liderança com ${count(best.value)} chegadas cada.` :
          `<b>${best.name}</b> reúne ${pct(100*best.value/total)} das chegadas entre as dez maiores.`;
      return panel(i,current,`<figure class="mar-rank">
        <figcaption>${i?'Mulheres em cada prova':'Chegadas por prova'}<span>${i?'% das chegadas':'Edição 2026'}</span></figcaption>
        ${list.map(r=>`<div class="mar-row ${r.value===best.value?'mar-first':''}">
          <small>${rank(list,r)}</small>${raceName(r)}
          <i aria-hidden="true"><u style="width:${100*r.value/(best.value||1)}%"></u></i>
          <b>${i?pct(r.value):count(r.value)}</b>
        </div>`).join('')}
        <p>${caption}</p></figure>`);
    });
    const end = meta.corte.split('-').reverse().join('/');
    present(page,'As dez maiores',`Dez maratonas concentram <em>${pct(100*total/meta.concluintes)}</em> das chegadas`,
      `<p class="mar-note">Seleção provisória até ${end}. Contamos chegadas elegíveis em provas de rua de 42 a 42,2 km. Uma pessoa pode concluir mais de uma prova.${meta.floripa?.status==='restaurado'?' Floripa usa a revisão da RaceTag.':''}</p>`,
      'Ver provas, composição, cadastro, fontes e CSV','mar-opening');
    const heading = page.querySelector('.chapter-heading');
    heading.firstElementChild.insertAdjacentHTML('beforeend',`<div class="mar-total">
      <svg xmlns="http://www.w3.org/2000/svg" class="mar-bib" viewBox="0 0 320 180" aria-hidden="true">
        <g transform="rotate(-4 160 90)" fill="#101010" text-anchor="middle" style="font-family:var(--display,'Barlow Condensed',sans-serif);font-weight:800">
          <path fill="#f4b120" d="M24 28h283v124l-14 15H24Z"/>
          <path fill="#f7f7f5" stroke="#101010" stroke-width="3" d="M24 16h272q6 0 6 6v123l-16 16H24q-6 0-6-6V22q0-6 6-6Z"/>
          <path fill="#f4b120" d="M20 53V23q0-5 5-5h270q5 0 5 5v30Z"/>
          <path stroke="#101010" stroke-width="8" stroke-dasharray="8 8" d="M48 27h64m-56 8h56m-64 8h64m96-16h64m-56 8h56m-64 8h64"/>
          <text x="160" y="46" font-size="30" letter-spacing=".5">42 KM</text>
          <path d="M20 52h280v3H20Z"/>
          <path fill-opacity=".08" d="M20 55h47L20 68Zm0 27 17 35-17-21Zm280-27-22 42 22-29ZM38 159l29-40-17 40zm250-61 12-19v38Z"/>
          <text x="160" y="125" font-size="84" letter-spacing="-.5">${count(total)}</text>
          <path stroke="#101010" stroke-dasharray="4 4" d="M20 136h280"/>
          <path stroke="#101010" stroke-width="11" stroke-dasharray="2 3 4 2 1 2 3 2 6 3 1 2 2 3 1 2" d="M103 148H217"/>
          <path fill="#f4b120" d="M47 145h45v6H47zm181 0h45v6h-45Z"/>
          <path stroke="#101010" stroke-width="2" fill="#f7f7f5" d="m286 160-2-17 17 2Z"/>
          <g stroke="#f7f7f5" stroke-width="2">
            <circle cx="33" cy="35" r="5"/><circle cx="287" cy="35" r="5"/>
          </g>
          <circle cx="33" cy="148" r="4"/><circle cx="284" cy="133" r="4"/>
        </g>
      </svg>
      <p><b>${count(total)}</b> das ${count(meta.concluintes)} chegadas nas ${count(meta.eventos)} provas com resultados elegíveis.</p></div>`);
    heading.insertAdjacentHTML('beforeend',`<div class="mar-board">
      ${tabs('Ordenar as dez maiores provas',['Chegadas','% de mulheres'],current)}
      <div aria-live="polite">${panels.join('')}</div></div>`);
  }

  function clockChart(page,clocks) {
    const current = chosen(page,0,times.length);
    const title = clocks.map((rows,i)=>{
      const under = rows.filter(r=>r.value<4*3600).length;
      const text = i===2 ? 'O menor tempo <em>de cada prova</em>' :
        `${timeNames[i]} abaixo de 4h em <em>${under} das 10 provas</em>`;
      return `<span data-mar-panel="${i}" ${i===current?'':'hidden'}>${text}</span>`;
    }).join('');
    const panels = clocks.map((values,i)=>{
      const sorted = values.slice().sort((a,b)=>a.value-b.value);
      const best = sorted[0];
      const from = 300*Math.floor(best.value/300);
      const to = Math.max(from+300,300*Math.ceil(sorted.at(-1).value/300));
      const position = seconds=>100*(seconds-from)/(to-from);
      const mark = s=>Math.floor(s/3600)+'h'+String(Math.floor(s/60)%60).padStart(2,'0');
      const guide = from<14400 && to>14400 ? `<span class="mar-guide" style="left:${position(14400)}%">4h</span>` : '';
      const tie = leading(sorted).length>1;
      const record = ['a menor mediana','a menor média','o menor tempo individual'][i];
      const text = [
        'A mediana mostra o meio do pelotão. Pelo menos metade dos concluintes fez esse tempo ou menos.',
        'A média soma todos os tempos e divide pelo número de chegadas. Os tempos extremos também pesam nessa conta.',
        'Aqui vale uma única chegada por prova. Já a mediana dá a medida de quem corre no meio do pelotão.'
      ][i];
      return panel(i,current,`<div class="mar-split">
        <div class="mar-insight"><strong class="${best.clock.length>8?'mar-precise':''}">${best.clock}</strong>
          <p>${tie?`<b>${leading(sorted).length} provas</b> dividem ${record}.`:`<b>${best.name}</b> registra ${record} entre as dez.`}</p>
          <p class="mar-sub">${text}</p></div>
        <figure class="mar-clock">
          <figcaption>${timeNames[i]} por prova<span>Menor tempo à esquerda</span></figcaption>
          <div class="mar-axis" aria-hidden="true"><div>${mark(from)}${guide}<span>${mark(to)}</span></div></div>
          ${sorted.map(r=>`<div class="mar-row ${r.value===best.value?'mar-first':''}">${raceName(r)}
            <i aria-hidden="true">${guide}<u style="left:${position(r.value)}%"></u></i>
            <b>${r.clock}</b></div>`).join('')}
        </figure></div>`);
    });
    present(page,'Mediana, média e menor tempo',title,`<div aria-live="polite">${panels.join('')}</div>
      <p class="mar-note">Os tempos descrevem quem completou cada prova. Outros fatores, como o perfil do pelotão, também influenciam o resultado.</p>`,
      'Ver os três tempos de cada prova, fontes e CSV','mar-time');
    page.querySelector('.chapter-heading').insertAdjacentHTML('beforeend',tabs('Indicador de tempo',timeNames,current));
  }

  function cutStory(page,index,values,total) {
    const limit = limits[index];
    const current = chosen(page,0,2);
    const n = sum(values);
    const absolute = descending(values);
    const relative = values.slice().sort((a,b)=>b.share-a.share);
    const best = absolute[0], high = relative[0];
    const gap = best.value-absolute[1].value;
    const decimals = index===2?2:1;
    const tied = !gap || high.share===relative[1].share;
    let title = `Quem lidera o <em>sub-${limit}?</em>`;
    if (index===1 && gap>0) title = `Sub-3h. <em>${count(gap)} ${gap===1?'chegada':'chegadas'}</em> de diferença`;
    if (index===2) title = `Sub-2h30. <em>${pct(100*n/total,2)}</em> das chegadas`;
    let text;
    if (tied) {
      text = `O maior volume foi de <b>${count(best.value)}</b> e a maior proporção foi de <b class="mar-mint">${pct(high.share,decimals)}</b>. Há empate na liderança.`;
    } else if (index===1) {
      const second = absolute[1];
      text = `<b>${best.name}</b> soma <b>${count(best.value)}</b> chegadas abaixo de ${limit}. Logo atrás vem ${second.name}, com ${count(second.value)}.`;
    } else if (best===high) {
      text = `<b>${best.name}</b> lidera em quantidade e proporção. São <b>${count(best.value)}</b> de ${count(best.base)} chegadas, ou <b class="mar-mint">${pct(best.share,decimals)}</b>.`;
    } else {
      text = `<b>${best.name}</b> lidera em quantidade (${count(best.value)}). Já a maior proporção vem de <b class="mar-mint">${high.name}</b>, com <b class="mar-mint">${pct(high.share,decimals)}</b> das chegadas da prova.`;
    }
    const panels = [absolute,relative].map((rows,i)=>panel(i,current,`<figure class="mar-pairs">
      <figcaption>Sub-${limit} por prova<span>Ordem por ${i?'proporção':'quantidade'}</span></figcaption>
      <div class="mar-pair mar-key"><span>Prova</span><span>Chegadas</span><span>% da prova</span></div>
      ${rows.map(r=>`<div class="mar-pair">
        ${raceName(r)}
        ${[r.value,r.share].map((v,j)=>{
          const max = j?high.share:best.value;
          return `<div class="mar-cell ${v===max?'mar-first':''}">
            <i aria-hidden="true"><u style="width:${100*v/(max||1)}%"></u></i>
            <b>${j?pct(v,decimals):count(v)}</b></div>`;
        }).join('')}</div>`).join('')}</figure>`));
    present(page,'Sub-'+limit,title,`<div class="mar-split">
      <div class="mar-insight">
        <strong>${count(n)}</strong>
        <p>${n===1?'chegada':'chegadas'} abaixo de ${limit} nas dez provas.${index===2?` A base é de ${count(total)} conclusões.`:` Isso representa ${pct(100*n/total,2)} do total.`}</p>
        <p class="mar-sub">${text}</p>
      </div>
      <div aria-live="polite">${panels.join('')}</div></div>
      <p class="mar-note">${index===0?'Aqui, só entram tempos abaixo de 4h nas dez maratonas selecionadas. O relógio dos 42 km abrange mais provas e inclui 4h exatas.':'Só entram tempos menores que '+limit+'. Quem faz sub-2h30 também entra no sub-3h e no sub-4h.'} Cada coluna tem escala própria.</p>`,
      'Ver quantidades, percentuais, fontes e CSV','mar-cut');
    page.querySelector('.chapter-heading').insertAdjacentHTML('beforeend',tabs('Ordenar provas do sub-'+limit,['Quantidade','Proporção'],current));
  }

  function bestGroups(page,races,sets) {
    const current = dropdown(page,races,0);
    const fastest = sets.map(rows=>Math.min(...rows.map(r=>r.value)));
    const sweep = races.find((r,i)=>sets.every((rows,k)=>rows[i].value===fastest[k] &&
      rows.filter(v=>v.value===fastest[k]).length===1));
    const lo = Math.floor(Math.min(...fastest)/900)*900;
    const hi = Math.ceil(Math.max(...sets.flat().map(r=>r.value))/900)*900;
    const pos = v=>100*(v-lo)/(hi-lo||1);
    const tick = v=>Math.floor(v/3600)+'h'+String(v/60%60).padStart(2,'0');
    const panels = races.map((race,i)=>{
      const first = sets[0][i],hundred = sets[1][i],half = sets[4][i];
      const grid = sets.map((rows,k)=>{
        const row = rows[i];
        const winners = rows.filter(v=>v.value===fastest[k]);
        const best = winners[0];
        return `<div class="mar-group">
          <span>${groupNames[k]}<small>${count(row.size)} tempos</small></span>
          <i aria-hidden="true"><u style="left:${pos(best.value)}%"></u><u style="left:${pos(row.value)}%"></u></i>
          <b>${row.clock}</b><b title="${winners.map(r=>r.name).join(', ')}">${best.clock}</b>
        </div>`;
      });
      return panel(i,current,`<div class="mar-split">
        <div class="mar-insight"><strong>${first.clock}</strong>
          <p>é a média dos ${count(first.size)} menores tempos na prova <b>${race.name}</b>.</p>
          <p class="mar-sub">Com os ${count(hundred.size)} primeiros, a média passa a <b>${hundred.clock}</b>. Na metade mais rápida, são ${count(half.size)} tempos com média de <b>${half.clock}</b>.</p>
        </div>
        <figure class="mar-groups">
          <figcaption>Médias por grupo<span>${race.name}</span></figcaption>
          <div class="mar-group mar-key"><span>Grupo</span><span>${tick(lo)}<span>${tick(hi)}</span></span><span>Prova</span><span>Melhor*</span></div>
          ${grid.join('')}
          <p>* ${sweep?`<b>${sweep.name}</b> tem a menor média nos cinco grupos.`:'Menor média entre as dez provas em cada grupo.'} Quando os tempos coincidem, os pontos se sobrepõem.</p>
        </figure>
      </div>`);
    });
    present(page,'Melhores tempos por grupo','Dos <em>10 primeiros</em> à metade mais rápida',
      `<div aria-live="polite">${panels.join('')}</div><p class="mar-note">Top 10 e Top 100 usam quantidades fixas. Nos grupos de 5%, 10% e 50%, arredondamos o número de chegadas para cima.</p>`,
      'Ver médias das dez provas, tamanhos dos grupos, fontes e CSV','mar-best');
  }

  // Mostrar a origem das medalhas apenas quando as posições explicam o quadro recebido.
  function medals(page,source,clocks,best,cuts) {
    const kinds = ['ouro','prata','bronze'];
    const sets = kinds.map(key=>source.byRace('medalhas_'+key,r=>r.unit==='numero' && valid(r.value)));
    if (sets.some(v=>!v) || source.meta.elegiveis_podio!==source.races.length) return;
    const events = source.races.map((r,i)=>({...r,score:sets.map(rows=>rows[i].value),wins:[[],[],[]]}));
    const criteria = [...timeNames,...groupNames,...limits.map(v=>'Sub-'+v)];
    [...clocks,...best,...cuts].forEach((values,k)=>{
      values.forEach((r,i)=>{
        const ahead = values.filter(s=>k<8 ? s.value<r.value : s.value>r.value).length;
        if (ahead<3) events[i].wins[ahead].push(criteria[k]);
      });
    });
    if (events.some(r=>r.score.some((n,j)=>n!==r.wins[j].length))) return;
    events.sort((a,b)=>b.score[0]-a.score[0] || b.score[1]-a.score[1] || b.score[2]-a.score[2]);
    const current = chosen(page,0,events.length);
    const panels = events.map((r,i)=>{
      const total = r.score.reduce((a,b)=>a+b,0);
      const n = r.score[0] || total;
      const description = r.score[0]?(n===1?'ouro':'ouros'):(n===1?'medalha':'medalhas');
      const winners = r.wins.map((list,k)=>list.length ?
        `<div><dt>${kinds[k]}</dt><dd>${list.join(' · ')}</dd></div>`:'').join('');
      return panel(i,current,`<div class="mar-insight">
        <div class="mar-prize" aria-hidden="true">
          <svg viewBox="0 0 220 130" fill="currentColor">
            ${['','translate(220 0) scale(-1 1)'].map(t=>`<g transform="${t}">
              <path d="M102 123Q18 104 25 24Q22 109 102 127Z"/>
              ${Array.from({length:7},(_,j)=>`<path transform="rotate(${5-j*12} 110 36) translate(25 36)" d="M0 1Q-11 -8 -11 -20Q-1 -14 0 1M0 1Q1 -12 13 -19Q11 -5 0 1"/>`).join('')}
            </g>`).join('')}
          </svg><div>${n}<span>${description}</span></div>
        </div>
        <p>${r.name}<span class="mar-sr"> · ${n} ${description}</span></p>
        ${total?`<dl>${winners}</dl>`:'<p class="mar-sub">A prova ficou fora das três primeiras posições nos onze indicadores.</p>'}
      </div>`);
    });
    const buttons = events.map((r,i)=>`<button type="button" class="mar-medal" ${option(i,current)}>
      ${raceName(r)}
      <span class="mar-dots" aria-hidden="true">${r.score.map((n,k)=>`<i class="mar-${kinds[k]}"></i>`.repeat(n)).join('')}</span>
      ${r.score.map((n,k)=>`<b class="${n?'mar-'+kinds[k]:''}">${n}<span class="mar-sr"> ${kinds[k]}</span></b>`).join('')}
    </button>`).join('');
    present(page,'Pódio parcial','O pódio dos <em>42 km</em>',
      `<div class="mar-split">
        <div aria-live="polite">${panels.join('')}</div>
        <figure class="mar-podium">
          <figcaption>Medalhas por prova<span>Classificação parcial</span></figcaption>
          <div class="mar-medal mar-key" aria-hidden="true"><span>Prova</span><span></span><span>Ouro</span><span>Prata</span><span>Bronze</span></div>
          <div role="group" aria-label="Selecione uma prova para ver os indicadores premiados">${buttons}</div>
          <p>Selecione uma prova para conferir em quais indicadores ela ganhou medalhas.</p>
        </figure></div>
        <p class="mar-note">Os 11 indicadores têm o mesmo peso. Valem os oito menores tempos e as três maiores quantidades abaixo dos limites. Os percentuais ficam fora. Empates dividem a posição e pulam a seguinte.</p>`,
      'Ver quadro original, critérios, fontes e CSV','mar-medals');
  }

  window.MaratonasAnual = {
    render(root,helpers) {
      const source = sources(helpers);
      const page = n=>root.getElementById(n===1?'maratonas':'maratonas-'+n);
      if (!source || !page(1) || source.meta.bloqueadas?.length) return;
      opening(page(1),source);
      const clocks = times.map(key=>source.duration(key));
      const best = groups.map(source.duration);
      const cuts = thresholds.map(source.cutoff);
      const cumulative = cuts.every(Boolean) && cuts.every((rows,i)=>!i || rows.every((r,j)=>r.value<=cuts[i-1][j].value));
      if (page(2) && clocks.every(Boolean)) clockChart(page(2),clocks);
      if (cumulative) cuts.forEach((values,i)=>{if (page(i+3)) cutStory(page(i+3),i,values,source.total);});
      if (page(6) && best.every(Boolean)) bestGroups(page(6),source.races,best);
      if (page(7) && cumulative && best.every(Boolean) && clocks.every(Boolean)) medals(page(7),source,clocks,best,cuts);
    }
  };
})();

