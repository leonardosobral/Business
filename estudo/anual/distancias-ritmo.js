(function () {
  'use strict';
  const {escape:esc,format:fmt} = window.EstudoData;
  const count = n => fmt(n,'participacoes');
  const pct = (n,d=1) => n>0 && n<.5*10**-d ? '&lt;'+fmt(10**-d,'percentual',d) : fmt(n,'percentual',d);
  const find = (rows,label) => rows.find(row=>row.label===label);
  const sum = rows => rows.reduce((n,r)=>n+r.count,0);
  const groups = ['Até 5 km','6 a 10 km','11 a 29 km','+30 km'];
  const bands = ['Até 5 km','6 a 10 km','11 a 29 km','30 km ou mais'];
  const cohorts = ['Alfa','Geração Z','Millennials','Geração X','Boomers','Anteriores a 1946'];
  const distances = ['5 km','10 km','21 km','42 km'];
  const colors = ['var(--yellow)','var(--dr-mint)','var(--dr-coral)','var(--paper)'];
  const main = document.getElementById('content');

  // Validar cada distribuição separadamente. A mesma distância pode ter
  // populações diferentes no perfil, nos tempos e nas faixas do CNA.
  function distribution(rows,labels) {
    if (!rows || !rows.length) return;
    const base = rows[0].denominator;
    const ordered = labels ? labels.map(name=>find(rows,name)) : rows;
    if (ordered.length!==rows.length || new Set(rows.map(r=>r.label)).size!==rows.length || !Number.isSafeInteger(base) || base<=0 ||
        !ordered.every(r=>r && r.unit==='percentual' && r.denominator===base &&
          Number.isSafeInteger(r.count) && r.count>=0 && Number.isFinite(r.value) && r.value>=0 && r.value<=100 &&
          Math.abs(r.value-100*r.count/base)<.000051) || sum(ordered)!==base) return;
    return ordered;
  }

  function present(page,label,title,html,detail,style) {
    const content = page.querySelector('.page-content');
    const warning = content.querySelector('.annual-work-warning');
    const more = document.createElement('details');
    more.className = 'dr-details';
    more.innerHTML = `<summary>${detail}</summary>`;
    more.open = !!document.getElementById(page.id)?.querySelector('.dr-details[open]');
    more.append(...content.childNodes);
    page.dataset.label = label;
    page.classList.add('dr',style);
    page.querySelector('h2').innerHTML = title;
    page.querySelector('.chapter-heading p')?.remove();
    content.innerHTML = html;
    if (warning) content.prepend(warning);
    content.append(more);
  }

  // As escolhas locais acompanham a remontagem do leitor ao mudar o gênero.
  function chosen(id,limit) {
    const n = Number(document.getElementById(id)?.querySelector('.dr-choices [aria-pressed="true"]')?.dataset.pick);
    return Number.isInteger(n) && n>=0 && n<limit ? n : 0;
  }

  function choices(label,buttons,active) {
    return `<div class="dr-choices" role="group" aria-label="${esc(label)}">${buttons.map((text,i)=>
      `<button type="button" data-pick="${i}" aria-pressed="${i===active}" tabindex="${i===active?0:-1}">${text}</button>`
    ).join('')}</div>`;
  }

  const panel = (i,active,body) => `<div data-panel="${i}" ${i===active?'':'hidden'}>${body}</div>`;

  function activate(option) {
    const section = option.closest('.dr');
    const index = option.dataset.pick ?? option.value;
    section.querySelectorAll('[data-pick]').forEach(button=>{
      button.setAttribute('aria-pressed',String(button===option));
      button.tabIndex = button===option ? 0 : -1;
    });
    section.querySelectorAll('[data-panel]').forEach(node=>node.hidden=node.dataset.panel!==index);
    section.querySelectorAll('[data-lane]').forEach(path=>path.classList.toggle('is-current',path.dataset.lane===index));
  }

  main.addEventListener('click',event=>{
    const button = event.target.closest('.dr-choices button');
    const track = event.target.closest('.dr-oval [data-track]');
    if (button) activate(button);
    if (track) activate(track.closest('.dr').querySelector('[data-pick="'+track.dataset.track+'"]'));
  });
  main.addEventListener('change',event=>{
    if (event.target.matches('.dr-select')) activate(event.target);
  });
  main.addEventListener('keydown',event=>{
    const button = event.target.closest('.dr-choices button');
    if (!button) return;
    const keys = {ArrowLeft:button.previousElementSibling,ArrowRight:button.nextElementSibling,
      Home:button.parentElement.firstElementChild,End:button.parentElement.lastElementChild};
    if (!Object.hasOwn(keys,event.key)) return;
    event.preventDefault();
    const next = keys[event.key];
    if (next) { next.focus({preventScroll:true}); activate(next); }
  });

  function overview(root,read) {
    const page = root.getElementById('distancias');
    const all = read('distancias_detalhe');
    if (!page || !all) return;
    const rows = distances.map(d=>find(all,d));
    if (rows.some(r=>!r)) return;
    const [five,ten] = rows;
    const active = chosen(page.id,4);
    const ratio = ten.count ? five.count/ten.count : 0;
    const lead = five.value>50 ? 'Os <em>5 km</em> superam todas as outras distâncias juntas' : 'O peso dos <em>5 km</em> nas corridas de rua';
    const text = ratio>=1.1 ? `São <b>${fmt(ratio,'numero',1)} vezes</b> o total dos 10 km.` :
      `Os 10 km reúnem <b>${pct(ten.value)}</b> das chegadas.`;
    const track = `<figure class="dr-track">
      <div class="dr-oval">
        <svg viewBox="0 0 540 264" aria-hidden="true">
          ${rows.map((row,i)=>{
            const radius = 120-i*16;
            const path = `M270 ${132-radius} H408 a${radius} ${radius} 0 1 1 0 ${2*radius} H132 a${radius} ${radius} 0 1 1 0 -${2*radius} Z`;
            return `<path d="${path}" data-track="${i}"/><path d="${path}" data-lane="${i}" class="${i===active?'is-current':''}" pathLength="100"
              style="stroke:${colors[i]}" stroke-dasharray="${row.value} 100"/>`;
          }).join('')}
          <defs><pattern id="dr-check" width="10" height="10" patternUnits="userSpaceOnUse">
            <rect width="10" height="10" fill="#151515"/><path fill="#fff" d="M0 0h5v5H0zM5 5h5v5H5z"/></pattern></defs>
          <rect x="260" y="4" width="10" height="64" fill="url(#dr-check)"/>
        </svg>
        <div class="dr-track-read" aria-live="polite">${rows.map((r,i)=>panel(i,active,
          `<b style="color:${colors[i]}">${r.label}</b><span>${count(r.count)} chegadas</span>`)).join('')}</div>
      </div>
      <figcaption>Selecione a distância para ver o total de chegadas</figcaption>
      ${choices('Distâncias em destaque',rows.map((r,i)=>`<span style="--lane:${colors[i]}">${r.label}</span><b>${pct(r.value,2)}</b>`),active)}
    </figure>`;
    present(page,'Distâncias escolhidas',lead,`<p class="dr-note">Cada raia mostra a parcela de uma distância nas ${count(five.denominator)} chegadas. Contamos os quilômetros inteiros. Um percurso de 5,5 km entra em 5 km.</p>`,
      'Ver todas as distâncias, gênero por faixa e CSV','dr-opening');
    const heading = page.querySelector('.chapter-heading');
    heading.firstElementChild.insertAdjacentHTML('beforeend',`<p>Os 5 km concentram <b>${pct(five.value,2)}</b> das chegadas de rua com distância válida. ${text}</p>`);
    heading.insertAdjacentHTML('beforeend',track);
  }

  function gender(root,read) {
    const page = root.getElementById('distancias-2');
    const f = read('distancia_dentro_sexo_F',groups);
    const m = read('distancia_dentro_sexo_M',groups);
    if (!page || !f || !m) return;
    const common = [f,m].every(rows=>rows.slice(1).every(r=>r.count<rows[0].count));
    const title = common ? 'A faixa <em>até 5 km</em> lidera nos dois grupos' : 'Quais distâncias <em>mulheres e homens</em> correm?';
    const gap = f[0].value-m[0].value;
    const comparison = Math.abs(gap)>=.05 ?
      `<strong>${fmt(Math.abs(gap),'numero',1)} <small>p.p.</small></strong>
       <p>É a diferença na faixa até 5 km. Ela reúne <b>${pct(f[0].value)}</b> das chegadas femininas e <b>${pct(m[0].value)}</b> das masculinas.</p>` :
      '<p>Os dois grupos têm praticamente a mesma concentração de chegadas na faixa até 5 km.</p>';
    present(page,'Distâncias por gênero',title,`<div class="dr-split">
      <div class="dr-insight">${comparison}
        <p class="dr-sub">Cada lado soma 100% do próprio grupo. A comparação usa ${count(f[0].denominator)} chegadas femininas e ${count(m[0].denominator)} masculinas.</p>
      </div>
      <figure class="dr-mirror">
        <figcaption><span>Feminino</span><span>Masculino</span></figcaption>
        ${bands.map((name,i)=>`<div>
          <b>${pct(f[i].value)}</b><i aria-hidden="true"><i style="width:${f[i].value}%"></i></i>
          <span>${name}</span>
          <i aria-hidden="true"><i style="width:${m[i].value}%"></i></i><b>${pct(m[i].value)}</b>
        </div>`).join('')}
      </figure></div>
      <p class="dr-note">As faixas usam quilômetros inteiros. A primeira reúne percursos com menos de 6 km, inclusive os mais curtos que 5 km.</p>`,
      'Ver os valores por gênero, fontes e CSV','dr-gender');
  }


  function selector(label,options,active) {
    return `<label class="dr-filter">${label}<select class="dr-select">${options.map((name,i)=>
      `<option value="${i}" ${active===i?'selected':''}>${esc(name)}</option>`).join('')}</select></label>`;
  }
  function selected(id,options,initial) {
    const n = Number(document.getElementById(id)?.querySelector('.dr-select')?.value);
    return options[n] ? n : initial;
  }

  function generations(root,read) {
    const page = root.getElementById('distancias-3');
    const categories = cohorts.concat(['Menos de 14','Geração indeterminada','Sem idade informada']);
    const sets = groups.map(b=>read('geracao_dentro_distancia_'+b,categories));
    if (!page || !sets.every(Boolean)) return;
    const active = selected(page.id,cohorts,2);
    const scale = Math.max(10,10*Math.ceil(Math.max(...sets.flatMap(rows=>rows.slice(0,6).map(r=>r.value)))/10));
    const panels = cohorts.map((name,i)=>{
      const rows = sets.map(set=>set[i]);
      const diff = rows[3].value-rows[0].value;
      const summary = Math.abs(diff)<.05 ? '<p>O grupo tem praticamente o mesmo peso nas duas faixas extremas.</p>' :
        `<strong>${diff>0?'+':'−'}${fmt(Math.abs(diff),'numero',1)} <small>p.p.</small></strong>
        <p>Nos percursos de 30 km ou mais, essa geração responde por <b>${pct(rows[3].value)}</b> das chegadas. Nos de até 5 km, por <b>${pct(rows[0].value)}</b>.</p>`;
      return panel(i,active,`<div class="dr-split">
        <div class="dr-insight">${summary}</div>
        <figure class="dr-columns">
          <figcaption>${name} <span>% das chegadas em cada faixa</span></figcaption>
          <div>${rows.map((r,j)=>`<div><div style="--height:${100*r.value/scale}%">
            <i></i><b>${pct(r.value)}</b></div><span>${bands[j]}</span></div>`).join('')}</div>
        </figure></div>`);
    }).join('');
    present(page,'Gerações em cada distância','Quem cruza a linha <em>em cada distância?</em>',
      `<div aria-live="polite">${panels}</div>
       <p class="dr-note">A base de cada coluna inclui todas as chegadas da faixa, mesmo as que ficaram sem classificação de geração.</p>`,
      'Ver a composição completa de cada distância, fontes e CSV','dr-cohorts');
    page.querySelector('.chapter-heading').insertAdjacentHTML('beforeend',selector('Geração',cohorts,active));
  }

  function heatmap(root,read) {
    const page = root.getElementById('distancias-4');
    const sets = cohorts.map(name=>read('distancia_dentro_geracao_'+name,groups));
    if (!page || !sets.every(Boolean)) return;
    const short = ['Alfa','Geração Z','Millennials','Geração X','Boomers','Pré-1946'];
    const most = sets.every(rows=>rows.slice(1).every(r=>r.count<rows[0].count));
    const ordered = sets.map((rows,i)=>({name:short[i],value:rows[0].value})).sort((a,b)=>a.value-b.value);
    const low = ordered[0], high = ordered.at(-1);
    const title = most ? 'Uma faixa une <em>as seis gerações</em>' : 'Quais distâncias <em>cada geração corre?</em>';
    const takeaway = most ?
      `<strong>Até 5 km</strong><p>É a faixa mais frequente em todas as gerações. Sua participação vai de <b>${pct(low.value)} (${low.name})</b> a <b>${pct(high.value)} (${high.name})</b>.</p>` :
      '<p>A cor mais intensa de cada linha indica a distância mais frequente naquela geração.</p>';
    present(page,'Distâncias de cada geração',title,`<div class="dr-split">
      <div class="dr-insight">${takeaway}
        <p class="dr-sub">Agora, cada linha soma 100% das chegadas de uma geração. Quanto mais amarelo, maior a participação.</p></div>
      <table class="dr-matrix" aria-label="Distribuição das distâncias dentro de cada geração">
        <thead><tr><th scope="col">Geração</th>${bands.map(name=>`<th scope="col">${name}</th>`).join('')}</tr></thead>
        <tbody>${sets.map((rows,i)=>`<tr><th scope="row">${short[i]}</th>${rows.map(r=>{
          const alpha = Math.pow(r.value/100,.58);
          return `<td style="--intensity:${alpha};color:var(${alpha>.56?'--ink':'--paper'})">${pct(r.value)}</td>`;
        }).join('')}</tr>`).join('')}</tbody>
      </table></div>`,'Ver os gráficos por geração, fontes e CSV','dr-heat');
  }

  function finishClock(time) {
    const segments = [
      'M6 0H32L36 4 31 9H7L2 4Z',
      'M37 5 38 6V28L34 32 29 27V13Z',
      'M34 34 38 38V60L37 61 29 53V39Z',
      'M7 57H31L36 62 32 66H6L2 62Z',
      'M4 34 9 39V53L1 61 0 60V38Z',
      'M1 5 9 13V27L4 32 0 28V6Z',
      'M5 33 10 29H28L33 33 28 37H10Z'
    ];
    const masks = [63, 6, 91, 79, 102, 109, 125, 7, 127, 111];
    const digits = time.replaceAll(':', '').split('').map((digit, i) => {
      const led = segments.map((d, bit) => `<path d="${d}"${masks[digit] & (1 << bit) ? '' : ' fill="#262626"'}/>`).join('');
      return `<g transform="translate(${57 + 44 * i + 14 * Math.floor(i / 2)} 17)">${led}</g>`;
    }).join('');
    const end = `<path fill="#aaa" d="${[18, 34, 50, 66].map(y => `M15 ${y}h8v8h-8Zm8 8h8v8h-8Zm8-8h8v8h-8Z`).join('')}"/>
      <path stroke="#343434" d="M47 13v74"/>
      <g fill="#555"><circle cx="9" cy="9" r="2.8"/><circle cx="9" cy="91" r="2.8"/></g>
      <path stroke="#202020" stroke-width="1.4" d="m7.5 10.5 3-3m-3 85 3-3"/>`;
    return `<svg class="dr-clock" viewBox="0 0 400 100" aria-hidden="true" fill="#f4b120">
      <rect x="1.5" y="1.5" width="397" height="97" rx="7" fill="#141414" stroke="#484848" stroke-width="3"/>
      ${end}<g transform="translate(400 0) scale(-1 1)">${end}</g>
      ${digits}<path d="M145 32h8v8h-8Zm0 28h8v8h-8ZM247 32h8v8h-8Zm0 28h8v8h-8Z"/>
    </svg>`;
  }

  // O limite superior de cada intervalo entra na contagem acumulada.
  const times = [
    {key:'5k',clock:'00:30:00',cut:3,limit:'30 minutos',
      labels:['Até 20min','20–25min','25–30min','30+min'],
      display:['Até 20 min','20 a 25 min','25 a 30 min','Mais de 30 min']},
    {key:'10k',clock:'01:00:00',cut:3,limit:'1 hora',
      labels:['Até 40min','40–50min','50–60min','60+min'],
      display:['Até 40 min','40 a 50 min','50 a 60 min','Mais de 60 min']},
    {key:'21k',clock:'02:00:00',cut:2,limit:'2 horas',
      labels:['Até 1:30','1:30–2:00','2:00–2:30','2:30+'],
      display:['Até 1h30','1h30 a 2h','2h a 2h30','Mais de 2h30']},
    {key:'42k',clock:'04:00:00',cut:3,limit:'4 horas',
      labels:['Até 3:00','3:00–3:30','3:30–4:00','4:00–4:30','4:30+'],
      display:['Até 3h','3h a 3h30','3h30 a 4h','4h a 4h30','Mais de 4h30']}
  ];

  function finish(root,read,filter,marathon) {
    const page = root.getElementById(marathon?'ritmo42-trabalho':'ritmo');
    if (!page) return;
    const events = marathon ? times.slice(3) : times.slice(0,3);
    const sets = events.map(t=>read(`performance_${t.key}_${filter}`,t.labels));
    if (!sets.every(Boolean)) return;
    const active = chosen(page.id,events.length);
    const panels = sets.map((rows,i)=>{
      const {limit,clock,cut,display} = events[i];
      const distance = distances[marathon?3:i];
      const n = sum(rows.slice(0,cut));
      const base = rows[0].denominator;
      return panel(i,active,`<div class="dr-split">
        <div class="dr-insight">${finishClock(clock)}
          <p><b>${pct(100*n/base)}</b> das chegadas nos ${distance} ocorreram em até ${limit}.</p>
          <p class="dr-sub">${count(n)} de ${count(base)} chegadas com tempo válido.</p>
        </div>
        <figure class="dr-bars">
          <figcaption>Tempo de prova <span>${distance} · ${{geral:'Geral',F:'Feminino',M:'Masculino'}[filter]}</span></figcaption>
          ${rows.map((r,j)=>`<div class="${j<cut?'dr-in':''}"><span>${display[j]}</span>
            <i aria-hidden="true"><i style="width:${r.value}%"></i></i><b>${pct(r.value)}</b></div>`).join('')}
          <p>As faixas em amarelo somam as chegadas em até ${limit}.</p>
        </figure></div>`);
    }).join('');
    const title = marathon ? 'Os <em>42 km</em> no relógio' : 'Quanto tempo <em>até a chegada?</em>';
    present(page,marathon?'Tempos nos 42 km':'Tempos de chegada',title,
      `${marathon?'':choices('Distância da prova',distances.slice(0,3),active)}
       <div aria-live="polite">${panels}</div>
       <p class="dr-note">${marathon?'<b>Distância efetiva e modalidade em revisão.</b> A marca de 4h exatas entra no grupo de até 4h.':'O relógio considera chegadas com tempo válido. Nos 5 e 10 km, só entram percursos com a distância exata. O tempo no limite de uma faixa conta na que termina ali.'}</p>`,
      marathon?'Ver o gráfico de 42 km, fonte e CSV':'Ver os três gráficos de tempo, fontes e CSV','dr-time');
  }

  function classification(root,read,palette) {
    const page = root.getElementById('faixas');
    const names = ['Branca','Laranja','Amarela','Azul','Vermelha','Marrom','Preta','Mestre'];
    const sets = times.map(t=>read('cna_'+t.key,names));
    if (!page || !sets.every(Boolean)) return;
    const active = selected(page.id,names,0);
    const first = sets.every(rows=>rows.slice(1).every(r=>r.count<rows[0].count));
    const title = first ? 'A faixa <em>branca</em> lidera nas quatro distâncias' : 'As cores das <em>faixas CNA</em>';
    const tracks = sets.map((rows,i)=>`<div class="dr-belt">
      <b>${distances[i]}</b>
      <div class="dr-strip" aria-hidden="true">${rows.map((r,j)=>
        `<i style="width:${r.value}%;background:${palette[j]};--mid:${100*(sum(rows.slice(0,j))+r.count/2)/r.denominator}%" data-lane="${j}" class="${j===active?'is-current':''}"></i>`).join('')}</div>
      <div>${rows.map((r,j)=>panel(j,active,`<b>${pct(r.value,2)}</b><span>${count(r.count)} chegadas</span>`)).join('')}</div></div>`).join('');
    present(page,'Faixas do Corrida no Ar',title,`<div class="dr-belt-head">
        <p>Classificação do <b>Corrida no Ar</b></p>
        ${selector('Faixa',names,active)}</div>
      <figure class="dr-belts" aria-live="polite">
        ${tracks}
        <figcaption>${names.map((name,i)=>`<span style="--lane:${palette[i]}">${name}</span>`).join('')}</figcaption>
      </figure>
      <p class="dr-note">Cada barra reúne todas as chegadas classificadas naquela distância, sem filtro de gênero. A base é própria do CNA. Os critérios de participação e a identificação de pessoas com deficiência estão em revisão.</p>`,
      'Ver todas as faixas por distância, fontes e CSV','dr-cna');
  }

  window.DistanciasRitmo = {
    render(root,{data,state,get,faixaColors}) {
      const ids = new Set(data.series.map(s=>s.id));
      const read = (id,labels) => ids.has(id) ? distribution(get(id).values,labels) : null;
      overview(root,read);
      gender(root,read);
      generations(root,read);
      heatmap(root,read);
      finish(root,read,state.performance,false);
      finish(root,read,state.performance,true);
      classification(root,read,faixaColors);
    }
  };
})();
