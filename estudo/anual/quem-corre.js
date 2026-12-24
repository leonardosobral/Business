(function () {
  'use strict';
  const {escape:esc,format:fmt} = window.EstudoData;
  const count = n => fmt(n,'participacoes');
  const pct = n => fmt(n,'percentual',1);
  const find = (rows,label) => rows.find(r=>r.label===label);
  const total = rows => rows.reduce((sum,r)=>sum+r.count,0);
  const slice = key => ({geral:'Todos',F:'Feminino',M:'Masculino'})[key];
  const date = iso => window.EstudoParcial.date(iso).slice(0,5);

  function shares(rows,base,complete=false) {
    return Number.isSafeInteger(base) && base>0 && rows.length>0 && rows.every(r=>
      r && r.unit==='percentual' && r.denominator===base && Number.isSafeInteger(r.count) &&
      r.count>=0 && r.count<=base && Number.isFinite(r.value) && Math.abs(r.value-100*r.count/base)<.000051
    ) && (!complete || total(rows)===base);
  }

  // A apresentação só entra depois da validação do leitor. Cada seção conserva
  // seus próprios gráficos, notas, tabelas e exportadores no mesmo destino.
  function present(page, title, story, detail, type='') {
    const content = page.querySelector('.page-content');
    const more = document.createElement('details');
    more.className = 'qc-details';
    more.innerHTML = `<summary>${detail}</summary>`;
    more.append(...content.childNodes);
    const expanded = document.querySelector('#'+page.id+' .qc-details')?.open;
    if (expanded) more.open = true;
    page.classList.add('qc');
    if (type) page.classList.add(type);
    page.querySelector('h2').innerHTML = title;
    page.querySelector('.chapter-heading p')?.remove();
    content.innerHTML = story;
    content.append(more);
  }

  function ages(root,{data,state,get},icon) {
    const page = root.getElementById('idades'), coverage = root.getElementById('idades-2');
    const key = state.age;
    // idades.js confere as três séries juntas antes de emitir os dois quadros.
    if (!data.meta.idades_anual || !coverage || !page?.querySelector(`[data-series="idades_${key}"]`)) return;
    const records = get('idades_'+key).values;
    const groups = ['Até 19','20–29','30–39','40–49','50–59','60–69','70+'];
    const rows = groups.map(label=>find(records,label) || (label==='Até 19' && find(records,'Até 19 anos')));
    const widths = get('cobertura_idades_'+key).values;
    const five = find(widths,'Faixas de 5 anos'), ten = find(widths,'Faixas de 10 anos');
    const base = ten?.denominator;
    if (!shares(rows,base) || !shares([five,ten],base) || !ten.count) return;
    const middle = rows[2].count + rows[3].count;
    const cut = date(data.meta.idades_anual.corte);
    const peak = Math.max(...rows.map(r=>r.count));
    const previous = main.querySelector('.qc-columns [data-picked]');
    const selected = previous ? Number(previous.dataset.picked) : rows.findIndex(r=>r.count===peak);
    // A mesma referência vertical permite comparar os recortes ao trocar o filtro.
    const max = Math.max(30,...data.series.filter(s=>/^idades_(geral|F|M)$/.test(s.id)).flatMap(s=>get(s.id).values)
      .map(r=>Number.isFinite(r.value) && r.value<=100 ? Math.ceil(r.value/5)*5 : 0));
    const read = (r,i) => `${groups[i]} anos · ${count(r.count)} chegadas`;
    const heading = `<em>${pct(100*middle/base)}</em> das chegadas são de quem tem <b>30 a 49 anos</b>`;
    const plot = `<figure class="qc-ages">
      <figcaption>Participação por idade <span>Selecione uma faixa</span></figcaption>
      <div class="qc-columns" role="group" aria-label="Escolha uma faixa para consultar o número de chegadas">
        ${rows.map((r,i)=>`<button type="button" data-text="${read(r,i)}" aria-label="${read(r,i)}, ${pct(r.value)}"
          aria-pressed="${i===selected}" tabindex="${i===selected?0:-1}" ${previous && i===selected?'data-picked="'+i+'"':''} class="${i===2 || i===3?'qc-middle':''}">
          <span class="qc-stem" style="--height:${100*r.value/max}%"><i></i><b>${pct(r.value)}</b></span>
          <span>${groups[i]}</span></button>`).join('')}
      </div>
      <output aria-live="polite">${read(rows[selected],selected)}</output>
    </figure>`;
    present(page,heading,`<p class="qc-note">A idade de referência é a de 31/12. Entram no total as <b>${count(base-ten.count)}</b> chegadas sem faixa identificada.</p>`,
      'Ver todas as faixas, fontes e CSV','qc-age');
    const header = page.querySelector('.chapter-heading');
    const title = header.firstElementChild;
    title.querySelector('em').insertAdjacentHTML('beforeend',icon('corredores'));
    title.insertAdjacentHTML('beforeend',`<p>${count(middle)} de ${count(base)} participações<br>De 01/01 a ${cut} de 2026 · ${slice(key)}</p>`);
    header.insertAdjacentHTML('beforeend',plot);

    const gain = ten.count-five.count;
    const answer = gain ? `<strong>+${count(gain)}</strong> chegadas com faixa identificada` :
      `<strong>${pct(ten.value)}</strong> de cobertura nos dois casos`;
    present(coverage,'Por que agrupar <em>por década?</em>',`<div class="qc-pair">
      <div><h3>${answer}</h3>
        <p>Uma categoria de 30 a 39 anos cabe em uma década. Para dividi-la em grupos de cinco anos, seria preciso conhecer a idade de cada pessoa.</p></div>
      <figure class="qc-coverage">
        <figcaption>Chegadas com faixa identificada <span>${slice(key)}</span></figcaption>
        ${[five,ten].map((r,i)=>`<div><span>${i?'10 anos':'5 anos'}</span>
          <i aria-hidden="true"><i style="width:${r.value}%"></i></i><b>${pct(r.value)}</b></div>`).join('')}
      </figure></div>`,'Ver origem das idades, critérios e CSV','qc-method');
  }

  function selectAge(event) {
    const button = event.target.closest('.qc-columns button');
    if (!button) return;
    const figure = button.closest('figure');
    if (event.type==='keydown') {
      const keys = {ArrowLeft:button.previousElementSibling,ArrowRight:button.nextElementSibling,
        Home:button.parentElement.firstElementChild,End:button.parentElement.lastElementChild};
      if (Object.hasOwn(keys,event.key)) {
        event.preventDefault();
        keys[event.key]?.focus({preventScroll:true});
      }
      return;
    }
    const last = figure.querySelector('[aria-pressed="true"]');
    last.setAttribute('aria-pressed','false');
    last.tabIndex = -1;
    delete last.dataset.picked;
    button.dataset.picked = Array.from(button.parentElement.children).indexOf(button);
    button.setAttribute('aria-pressed','true');
    button.tabIndex = 0;
    figure.querySelector('output').textContent = button.dataset.text;
  }
  const main = document.getElementById('content');
  for (const event of ['focusin','click','keydown']) main.addEventListener(event,selectAge);

  function generations(root,{data,state,get}) {
    const key = state.generation;
    const page = root.getElementById('geracoes');
    if (!page?.querySelector(`[data-series="geracoes_2026_${key}"]`) || data.meta.geracoes_metodo!=='proximidade_v2') return;
    const all = get('geracoes_2026_'+key).values;
    const base = all[0]?.denominator;
    const cohorts = [
      ['Alfa','2010–2012'],['Geração Z','1997–2009'],['Millennials','1981–1996'],
      ['Geração X','1965–1980'],['Boomers','1946–1964'],['Anteriores a 1946','Até 1945']
    ];
    const rows = cohorts.map(([label])=>find(all,label));
    if (!shares(all,base,true) || rows.some(r=>!r) || !total(rows)) return;
    const high = Math.max(...rows.map(r=>r.count));
    const best = rows.findIndex(r=>r.count===high);
    const lead = rows[best];
    const xz = rows[1].count+rows[3].count;
    const finding = lead.label==='Millennials' && lead.count>xz && pct(lead.value)!==pct(100*xz/base)
      ? `Os millennials somam <b>${pct(lead.value)}</b> das chegadas. As gerações X e Z juntas representam ${pct(100*xz/base)}.`
      : `Essa geração reúne <b>${pct(lead.value)}</b> das chegadas.`;
    const title = rows.filter(r=>r.count===high).length===1 ?
      `<em>${esc(lead.label)}</em> na frente` : 'As gerações <em>na corrida</em>';
    present(page,title,`<div class="qc-pair">
      <div><div class="qc-bib"><small>Ano de nascimento</small><strong>${cohorts[best][1]}</strong></div>
        <p class="qc-lead">${finding}</p>
        <p>${esc(lead.label)} · ${count(lead.count)} de ${count(base)} chegadas</p>
      </div>
      <figure class="qc-rank qc-cohorts">
        <figcaption>Participação por geração <span>${slice(key)}</span></figcaption>
        ${rows.map((r,i)=>`<div class="${r.count===high?'qc-first':''}">
          <span>${i===5?'Pré-1946':esc(r.label)}<small>${cohorts[i][1]}</small></span>
          <i aria-hidden="true"><i style="width:${100*r.count/high}%"></i></i>
          <b>${pct(r.value)}</b></div>`).join('')}
      </figure></div>
      <p class="qc-note">Alfa começa aos 14 anos. As ${count(base-total(rows))} chegadas de menores de 14 anos ou sem geração definida permanecem no total.</p>`,
      'Ver distribuição completa, fontes e CSV','qc-gen');

    const method = root.querySelector(`[data-series="geracao_criterio_2026_${key}"]`)?.closest('section');
    const comparison = root.querySelector(`[data-series="alfa_z_variacao_pp_${key}"]`)?.closest('section');
    if (comparison) {
      const change = find(get('alfa_z_variacao_pp_'+key).values,'Versus 2025');
      const young = rows[0].count+rows[1].count;
      const current = 100*young/base;
      // A série traz a diferença em pontos percentuais, não uma taxa de crescimento.
      const previous = current-change?.value;
      if (Number.isFinite(change?.value) && change.denominator===base && change.count===young && previous>=0 && previous<=100) {
        const delta = change.value;
        const variation = Math.abs(delta)<.005 && delta!==0 ? 'Menos de 0,01' :
          (delta>0?'+':'')+fmt(delta,'numero',2).replace('-','−');
        const caption = Math.round(current)!==Math.round(previous) ?
          `A cada 100 chegadas, cerca de <b>${Math.round(previous)}</b> eram das gerações Alfa e Z em 2025. Em 2026, foram <b>${Math.round(current)}</b>.` :
          'A comparação considera a participação conjunta das gerações Alfa e Z em todas as chegadas do recorte.';
        const trend = delta>0 ? 'ganharam espaço' : delta<0 ? 'perderam espaço' : 'mantiveram a participação';
        present(comparison,`Alfa e Z <em>${trend}</em>`,`<div class="qc-pair">
          <div><strong class="qc-delta">${variation} <small>p.p.</small></strong>
            <p class="qc-change">${caption}</p>
            <p>De 01/01 a ${date(data.meta.anual_r2.corte)} nos dois anos. A geração Alfa entra a partir dos 14 anos. Em 2026, mais um ano de nascimento atinge essa idade mínima.</p></div>
          <figure class="qc-years"><figcaption>Alfa e Z juntas <span>${slice(key)}</span></figcaption>
            ${[previous,current].map((v,i)=>`<div><span>${2025+i}</span><b>${fmt(v,'percentual',2)}</b>
              <svg aria-hidden="true" viewBox="0 0 200 125">
                ${Array.from({length:100},(_,n)=>`<circle cx="${10+20*(n%10)}" cy="${6+12.5*Math.floor(n/10)}" r="4.6"${n<Math.round(v)?' fill="currentColor"':''}/>`).join('')}
              </svg></div>`).join('')}
          </figure>
        </div><p class="qc-note">Cada ponto equivale a uma chegada em 100, com arredondamento. A parcela de 2025 vem da diferença em pontos percentuais (p.p.) informada no estudo.</p>`,
        'Ver comparação, método e CSV','qc-young');
        comparison.dataset.label = 'Alfa e Z em dois anos';
        page.after(comparison);
      }
    }
    if (!method) return;
    const criteria = get('geracao_criterio_2026_'+key).values;
    const names = ['Nascimento individual','Faixa contida numa geração','Faixa atribuída por proximidade','Indeterminada ou ausente'];
    const ordered = names.map(name=>find(criteria,name));
    if (!shares(ordered,base,true)) return;
    method.dataset.label = 'Critérios de geração';
    present(method,'Como identificamos <em>a geração?</em>',`<div class="qc-pair">
      <p>Em <b>${pct(ordered[2].value)}</b> das chegadas, usamos uma aproximação. Quando a categoria abrange duas gerações, a idade central pode indicar a qual delas atribuir o resultado.</p>
      <figure class="qc-criteria">
        <figcaption>Origem da classificação <span>${slice(key)}</span></figcaption>
        <div aria-hidden="true">${ordered.map(r=>`<i style="width:${r.value}%"></i>`).join('')}</div>
        <ul>${ordered.map((r,i)=>`<li>${['Nascimento','Faixa contida','Aproximação','Sem classificação'][i]} <b>${pct(r.value)}</b></li>`).join('')}</ul>
      </figure></div>`,'Ver regras de classificação, fontes e CSV','qc-method');
  }

  function sportIcon(label) {
    let drawing;
    switch (label) {
      case 'Fortalecimento':
        drawing = '<g transform="rotate(-45 32 32)"><path d="M3 32h4m10 0h30m10 0h4M7 23v18m50-18v18"/><rect x="10" y="17" width="8" height="30" rx="2"/><rect x="46" y="17" width="8" height="30" rx="2"/></g>';
        break;
      case 'Caminhada':
        drawing = '<circle cx="37" cy="9" r="5.5" fill="currentColor" stroke="none"/><path d="m14 36 7-11 12-5 8 10 10 2M33 20l-5 16 12 8 4 14M28 36l-4 12-11 10" stroke-width="5.5"/>';
        break;
      case 'Treino livre':
        drawing = '<circle cx="32" cy="37" r="21"/><path d="M25 6h14m-7 0v10m16 7 5-5m-2-2 4 4M32 25v12l9 5"/>';
        break;
      case 'Pedal':
        drawing = '<g stroke-width="4"><circle cx="14" cy="42" r="11"/><circle cx="50" cy="42" r="11"/><path d="M14 42h18l12-18H25Zm18 0L22 17m-5 0h10m23 25L41 14h9q6 0 3 5"/></g>';
        break;
      case 'Natação':
        drawing = '<circle cx="47" cy="25" r="6" fill="currentColor" stroke="none"/><path d="m8 19 14-7 19 24M29 21 13 36M5 43q7-7 14 0t13 0 13 0 14 0M5 54q7-7 14 0t13 0 13 0 14 0"/>';
        break;
      default:
        drawing = '<path d="M38 5 12 36h17l-4 23 27-32H35Z"/>';
    }
    return `<svg class="qc-sport-icon" viewBox="0 0 64 64" aria-hidden="true" fill="none" stroke="currentColor" stroke-width="4.5" stroke-linecap="round" stroke-linejoin="round">${drawing}</svg>`;
  }

  function platform(root,{data,get},icon) {
    const page = root.querySelector('[data-series="perfil_cards"]')?.closest('section');
    if (!page || !data.meta.perfil?.corte) return;
    const metrics = get('perfil_cards').values;
    const accounts = data.meta.perfil.contas;
    const actions = [
      ['Associaram resultados','Associaram resultados'],['Incluíram provas ao calendário','Incluíram provas no calendário'],
      ['Com equipe/assessoria','Têm equipe ou assessoria'],['Desafios virtuais','Inscreveram-se em desafios'],
      ['Vincularam ao Strava','Conectaram o Strava']
    ];
    const rows = actions.map(([name,label])=>({...find(metrics,name),label}));
    if (!shares(rows,accounts)) return;
    const [results,calendar] = rows;
    rows.sort((a,b)=>b.count-a.count);
    const max = rows[0].count || 1;
    const pairs = find(metrics,'Pares tênis ativos');
    const distance = find(metrics,'Rodagem por par');
    const available = row => Number.isFinite(row?.value) && row.value>=0 && Number.isSafeInteger(row.denominator) && row.denominator>0;
    const shoes = available(pairs) && available(distance) ? `<div class="qc-gear">
        <div><strong>${fmt(pairs.value,'numero',1)} <small>pares</small></strong>
          <b>de tênis ativos por conta</b><span>Média de ${count(pairs.denominator)} contas</span></div>
        ${icon('tenis')}
        <div><strong>${count(distance.value)} <small>km</small></strong>
          <b>de rodagem por par</b><span>Média de ${count(distance.denominator)} pares</span></div>
      </div>` : '';
    page.dataset.label = 'Perfil Road Runners';
    present(page,'Do resultado à <em>próxima prova</em>',`<div class="qc-pair">
      <div><strong class="qc-accounts">${count(accounts)}</strong>
        <p class="qc-lead">contas na Road Runners até ${esc(window.EstudoParcial.date(data.meta.perfil.corte))}.</p>
        <p><b>${count(results.count)}</b> associaram resultados e <b>${count(calendar.count)}</b> incluíram provas no calendário. Uma conta pode aparecer em mais de uma ação.</p></div>
      <figure class="qc-rank qc-actions">
        <figcaption>Parcela das contas <span>por ação ou vínculo</span></figcaption>
        ${rows.map(r=>`<div class="${r.count===max?'qc-first':''}"><span>${r.label}</span>
          <i aria-hidden="true"><i style="width:${100*r.count/max}%"></i></i><b>${pct(r.value)}</b></div>`).join('')}
      </figure></div>${shoes}`,'Ver todos os indicadores, bases e CSV','qc-platform');
  }

  function activities(root,{data,get}) {
    const page = root.querySelector('[data-series="outros_esportes"]')?.closest('section');
    if (!page) return;
    const rows = get('outros_esportes').values;
    const base = rows[0]?.denominator;
    if (!shares(rows,base) || total(rows)>base || rows.length<4) return;
    const top = rows.slice().sort((a,b)=>b.count-a.count).slice(0,4);
    if (!top[3].count) return;
    const leader = top[0];
    const title = leader.count>top[1].count ? `<em>${esc(leader.label)}</em> em primeiro lugar` : 'O que fazem <em>além de correr?</em>';
    // A área do círculo é proporcional ao total de atividades, não o diâmetro.
    page.dataset.label = 'Além da corrida';
    present(page,title,`<p class="qc-sport-intro">Além da corrida, quais atividades aparecem na Road Runners? Estas quatro lideram entre as ${rows.length} modalidades analisadas.</p>
      <figure class="qc-bubbles">
        ${top.map(r=>`<div>
          <div class="qc-orbit"><i style="width:${100*Math.sqrt(r.count/leader.count)}%">${sportIcon(r.label)}</i></div>
          <h3>${esc(r.label)}</h3><strong>${fmt(r.value,'percentual',2)}</strong><span>${count(r.count)} atividades</span>
        </div>`).join('')}
        <figcaption>Os percentuais consideram todas as <b>${count(base)} atividades</b> de 01/01 a ${date(data.meta.anual_r2.corte)} de 2026, inclusive corrida. Cada registro conta uma vez.</figcaption>
      </figure>`,`Ver as ${rows.length} modalidades, fontes e CSV`,'qc-sports');
  }

  window.QuemCorreAnual = {
    render(root,helpers,icon) {
      ages(root,helpers,icon);
      generations(root,helpers);
      platform(root,helpers,icon);
      activities(root,helpers);
    }
  };
})();
