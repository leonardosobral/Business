(function () {
  'use strict';
  const {format,escape:esc} = window.EstudoData;
  const count = n => format(n,'participacoes');
  const pct = (v,d=1) => v>0 && v<.5*10**-d ? '&lt;'+format(10**-d,'percentual',d) : format(v,'percentual',d);
  const share = (n,base,d) => pct(100*n/base,d);
  const total = rows => rows.reduce((sum,r)=>sum+r.count,0);
  const byCount = (a,b)=>b.count-a.count;
  const find = (rows,label)=>rows.find(r=>r.label===label);
  // Centros dos rótulos na projeção da malha do IBGE (600 × 603).
  const centers = new Map([
    ['Norte', [199, 153]], ['Nordeste', [495, 207]],
    ['Centro-Oeste', [297, 305]], ['Sudeste', [432, 385]], ['Sul', [329, 490]]
  ]);
  const names = [...centers.keys()];
  let selected, selectedUf;

  // O ranking de cidades é parcial. O percentual de cada linha precisa reproduzir a contagem.
  // As demais distribuições também precisam fechar com a própria base.
  function readSeries({data,get}) {
    const ids = new Set(data.series.map(s=>s.id));
    return (id,labels,base)=>{
      if (!ids.has(id)) return;
      const rows = get(id).values;
      const n = rows[0]?.denominator;
      if (!Number.isSafeInteger(n) || n<=0 || (base!==undefined && n!==base) ||
          new Set(rows.map(r=>r.label)).size!==rows.length ||
          !rows.every(r=>r.label && r.unit==='percentual' && r.denominator===n &&
            Number.isSafeInteger(r.count) && r.count>=0 && Number.isFinite(r.value) &&
            r.value>=0 && r.value<=100 && Math.round(n*r.value/100)===r.count &&
            Math.abs(100*r.count/n-r.value)<.000051) ||
          (id==='cidades' ? total(rows)>n : total(rows)!==n)) return;
      if (!labels) return [...rows].sort(byCount);
      const ordered = labels.map(l=>find(rows,l));
      if (labels.length===rows.length && ordered.every(Boolean)) return ordered;
    };
  }

  function present(page,label,title,body,summary,style) {
    const content = page.querySelector('.page-content');
    const more = document.createElement('details');
    more.className = 'geo-details';
    more.innerHTML = `<summary>${summary}</summary>`;
    more.open = !!document.getElementById(page.id)?.querySelector('.geo-details[open]');
    more.append(...content.childNodes);
    page.classList.add('geo',style);
    page.dataset.label = label;
    page.querySelector('h2').innerHTML = title;
    page.querySelector('.chapter-heading p')?.remove();
    content.innerHTML = body;
    content.append(more);
  }

  function opening(page,map,regions,ufs,n) {
    if (!page || !map || !regions || !n) return;
    const ranked = [...regions].sort(byCount);
    const [a,b] = ranked;
    if (!centers.has(selected)) selected = a.label;
    const layers = [], buttons = [], details = [];
    for (const row of ranked) {
      const name = row.label, active = selected===name;
      const [x,y] = centers.get(name);
      const states = map.states.filter(state=>state.region===name);
      layers.push(`<g data-map-region="${name}" class="${active?'is-active':''}">
        ${states.map(state=>`<path d="${state.path}"/>`).join('')}
        <text x="${x}" y="${y}">${name}</text>
        <text x="${x}" y="${y+32}">${pct(row.value)}</text>
      </g>`);
      buttons.push(`<li><button type="button" aria-controls="mapa-ufs" data-map-region="${name}" aria-pressed="${active}">
        <span>${name}</span><i aria-hidden="true"><i style="width:${100*row.count/a.count}%"></i></i>
        <span>${count(row.count)}</span><b>${pct(row.value,2)}</b></button></li>`);
      const members = states.map(s=>ufs && find(ufs,s.uf));
      const checked = members.every(Boolean) && total(members)===row.count;
      const leaders = checked && members.sort(byCount).slice(0,3).map(r=>{
        const state = states.find(s=>s.uf===r.label);
        return `<li><abbr title="${esc(state.name)}">${esc(r.label)}</abbr> ${pct(r.value,2)}</li>`;
      }).join('');
      details.push(`<div data-map-detail="${name}" ${active?'':'hidden'}>
        <b>${name} · UFs com mais chegadas</b>
        ${leaders?`<ul>${leaders}</ul>`:'<p>Dados por UF em revisão.</p>'}
      </div>`);
    }
    const title = `<em>${a.label} e ${b.label}</em> somam ${share(a.count+b.count,n)} das chegadas`;
    present(page,'O mapa das chegadas',title,`<p class="geo-note">Contamos ${count(n)} chegadas pelo local da prova. Uma pessoa pode aparecer mais de uma vez. A cobertura da coleta varia por região.</p>`,
      'Ver os gráficos de regiões e UFs, fontes e CSV','geo-opening');
    const heading = page.querySelector('.chapter-heading');
    heading.id = 'mapa-anual';
    heading.firstElementChild.insertAdjacentHTML('beforeend',`<div class="geo-key">
      <div class="geo-key-label"><span>Região</span><span>Chegadas</span><span>% Brasil</span></div>
      <ol aria-label="Selecione uma região para ver as UFs em destaque">${buttons.join('')}</ol>
      <p>Selecione uma região para ver o peso de suas UFs no total nacional.</p>
    </div>`);
    heading.insertAdjacentHTML('beforeend',`<figure class="geo-map">
      <svg viewBox="${map.viewBox}" aria-hidden="true">${layers.join('')}</svg>
      <figcaption><a href="https://www.ibge.gov.br/geociencias/organizacao-do-territorio/malhas-territoriais/15774-malhas.html" target="_blank" rel="noopener">Malha do IBGE</a> · 2022 · <a href="https://creativecommons.org/licenses/by/4.0/deed.pt-br" target="_blank" rel="noopener">CC BY 4.0</a> · Adaptação da Road Runners</figcaption>
    </figure>
    <div id="mapa-ufs" aria-live="polite" aria-atomic="true">${details.join('')}</div>`);
  }

  function states(page,map,rows,n) {
    if (!page || !map || !rows || !n || rows.length!==map.states.length) return;
    const codes = new Map(map.states.map(s=>[s.uf,s.name]));
    if (!rows.every(r=>codes.has(r.label))) return;
    const [first,second,third] = rows;
    const together = second.count+third.count;
    const lead = first.count>together;
    const title = lead ? `<em>${first.label}</em> supera a soma de ${second.label} e ${third.label}` : 'O peso de <em>cada UF</em> nas chegadas';
    const summary = `<b>${esc(codes.get(first.label))}</b> reúne ${pct(first.value,2)} das chegadas registradas no estudo. ${second.label} e ${third.label} somam ${share(together,n,2)}.`;
    if (!codes.has(selectedUf)) selectedUf = first.label;
    const bars = rows.map((r,i)=>{
      const active = r.label===selectedUf;
      const pos = rows.findIndex(v=>v.count===r.count)+1;
      const description = `${pos}º lugar · ${esc(codes.get(r.label))} · ${count(r.count)} chegadas · ${pct(r.value,2)}`;
      return `<button type="button" data-uf="${r.label}" tabindex="${active?0:-1}" aria-pressed="${active}"
        aria-label="${description}" style="--size:${100*r.count/first.count}%">
        <span>${r.label}</span><i aria-hidden="true"></i><strong>${pct(r.value,2)}</strong>
      </button>`;
    }).join('');
    const panels = rows.map(r=>`<div data-state="${r.label}" ${r.label===selectedUf?'':'hidden'}>
      <b>${esc(codes.get(r.label))}</b> <span>${count(r.count)} chegadas</span><strong>${pct(r.value,2)}</strong>
    </div>`).join('');
    present(page,'As 27 UFs',title,`<p class="geo-lead">${summary}</p>
      <figure class="geo-states">
        <figcaption>Selecione uma UF para ver sua participação no Brasil.</figcaption>
        <div class="geo-uf-list" role="group" aria-label="Participação de cada UF em ordem decrescente">${bars}</div>
        <div class="geo-uf-result" aria-live="polite" aria-atomic="true">${panels}</div>
      </figure>`,'Ver a distribuição por UF, fonte e CSV','geo-ranking');
  }

  function cities(page,rows,n) {
    if (!page || !n || !rows || rows.length!==14 || !rows[0].count ||
        !rows.every(r=>/^.+ · [A-Z]{2}$/.test(r.label))) return;
    const name = row => esc(row.label.split(' · ')[0]);
    const [first,second] = rows;
    const bars = rows.map((r,i)=>`<li>
      <span>${String(i+1).padStart(2,'0')}</span><b>${name(r)} <small>${esc(r.label.slice(-2))}</small></b>
      <i aria-hidden="true"><i style="width:${100*r.count/first.count}%"></i></i><strong>${pct(r.value,2)}</strong>
    </li>`);
    const open = document.getElementById(page.id)?.querySelector('.geo-more[open]');
    const withFilter = page.querySelector('#region');
    present(page,withFilter?'Cidades e perfil regional':'Cidades em destaque',
      'As <em>14 cidades</em> com mais chegadas',
      `<div class="geo-split">
        <div class="geo-insight">
          <strong>${share(total(rows),n)}</strong>
          <p>das chegadas registradas no estudo aconteceram nessas 14 cidades. Juntas, <b>${name(first)} e ${name(second)}</b> somam ${share(first.count+second.count,n)} do total.</p>
          <svg xmlns="http://www.w3.org/2000/svg" class="geo-skyline" aria-hidden="true" viewBox="0 0 500 146" fill="none">
            <circle cx="264" cy="65" r="31" fill="#f4b120"/>
            <path fill="#101010" d="M262 62h40v2h-40zm-35 7h62v2h-62zm3 7h57v3h-57z"/>
            <path fill="#373737" d="M0 86q23-7 34-18c12-12 27-5 44-19s31-17 51-5l47 29c17 8 28-1 45 2 26 5 35 15 51 6 25-14 26-24 45-21 18 3 28-2 48-12 24-12 32 10 50 8 15-2 20-21 40-21 12 0 20 14 45 15v65H0Z"/>
            <path fill="#252525" d="M0 90q29-11 60-10l93-19c19-5 25 11 42 11s23 8 36 10c17 2 29 12 46 6 35-13 48-29 63-20s23 7 41 0c34-13 44 8 72-1l47-8v55H0Z"/>
            <path stroke="#aaa" stroke-width="1.8" stroke-linecap="round" d="M186 37q5-1 9 3 3-5 9-6m4 11q4-1 6 2 2-4 6-4M386 26q5-2 8 2 3-5 8-5"/>
            <path fill="#565656" d="M9 111V84h12V67h12v17h8V54h9v-6h8v19h13v29h25V59h13V45h12v8h16v11h29V52h22v14h12v20h14V69h16v22h14v-7h10v23h148V78h20V67h11V53h16v27h14V59h17v17h8V65h14v44Z"/>
            <path stroke="#151515" stroke-width="8" stroke-dasharray="2 4" d="M27 72v23m24-35v31m130-33v23m41-7v19m209-35v24m31-18v26m22-20v25"/>
            <path fill="#181818" d="M0 115V97h21V87h33v12h9V44l19-9 14 7v63h13V30h7V19h12v10h11v79h9V64l18-9 10 5v40h11V76h19v24h10V88h15v20h177V67l10-7 12 6v38h16V48h22v43h11v-5h18v15h11v14Z"/>
            <path fill="#898989" d="m63 44 19-9v75H63zm46-14h18v79h-18zm39 34 18-9v55h-18zm260 3 10-7v46h-10zm38-19h12v57h-12z"/>
            <path stroke="#151515" stroke-dasharray="3 4" stroke-width="17" d="M71 48v56m46-69v72m38-40v39"/>
            <path stroke="#777" stroke-width="2" d="M122 20V5m-7 25V16h14v14m313 18h28m-28 3h28"/>
            <path fill="#f4b120" d="M120 4h4v4h-4zM80 37l-17 9v-3l17-9zm29-9h30v3h-30zm298 38 12-8v3l-12 8z"/>
            <path stroke="var(--aqua)" stroke-width="3" stroke-dasharray="5 5" d="M89 48v27m45-34v33m38 0v22m20-14h10m-10 7h10m223-13v20m38-39v30"/>
            <path stroke="#181818" stroke-width="7" stroke-dasharray="2 4" d="M412 71v29m40-45v45"/>
            <path fill="#101010" d="M0 115v-10h24V92h24v11h15V90h37v16h18V83h21v-4h15v22h18v-8h35v14h49v11h139v-14h35V88h23v15h47v20H0Z"/>
            <path stroke="#777" stroke-width="3" stroke-dasharray="4 3" d="M29 97h16m23 0h29m-29 6h29m27-14h26m-26 6h26m28 4h24m233-5h14"/>
            <g stroke="#b3b3b3" stroke-width="1.4">
              <path d="M219 99 357 22 421 99M243 99l111-66 51 66M267 99l84-55 38 55M291 99l57-44 25 44M315 99l30-33 12 33"/>
            </g>
            <path fill="#141414" stroke="#8e8e8e" stroke-width="1.5" d="M329 114 355 15h5l-16 99Z"/>
            <path fill="#f4b120" d="M329 111 354 14h4l-20 97Z"/>
            <path fill="#636363" d="M206 100h240v5H206zm49 5h7v9h-7zm117 0h7v8h-7z"/>
            <path stroke="var(--aqua)" stroke-width="2.5" d="M208 99h237"/>
            <path stroke="var(--aqua)" stroke-width="1.5" d="M281 110h16m4 0h7m-37 4h17m104-5h8m4 0h14"/>
            <path fill="#101010" d="M0 116c86-6 157 0 231-1 63 4 155 1 269-6v27H0Z"/>
            <path fill="#161616" stroke="#858585" stroke-width="1.5" stroke-linejoin="round" d="M11 115q4-17 2-32-4 3-6 10-1-9 4-12-4-1-10 3 1-6 10-6-2-4-8-5 5-3 11 3 2-8 10-8-6 4-7 9 9-5 15 1-8-1-13 2 7 1 9 9-6-5-11-5 3 16-1 31M475 108q-4-14-1-29-5 2-9 8 0-7 7-11-5-3-12-1 4-6 14-2-1-7-9-11 9 0 12 9 7-7 14-3-9 1-10 6 10-2 14 5-9-3-14-1 6 5 4 12-3-9-7-10-2 15 2 28"/>
            <path stroke="#f4b120" stroke-width="4" d="M0 128c156 0 334-4 500-18"/>
            <path stroke="#f4b120" stroke-width="4" d="M0 139c156 0 334-4 500-18"/>
          </svg>
        </div>
        <figure class="geo-cities">
          <figcaption>Cidade da prova <span>% Brasil</span></figcaption>
          <ol>${bars.slice(0,7).join('')}</ol>
          <details class="geo-more" ${open?'open':''}>
            <summary>Do 8º ao 14º lugar</summary>
            <ol start="8">${bars.slice(7).join('')}</ol>
          </details>
        </figure>
      </div>
      <p class="geo-note">O ranking reúne ${count(total(rows))} chegadas em municípios validados. A base nacional inclui também as chegadas sem localização confirmada.</p>`,
      withFilter?'Ver cidades, perfil regional, fontes e CSV':'Ver o gráfico das 14 cidades, fonte e CSV','geo-city');
  }

  function gender(page,previous,read,regions,n,region) {
    const control = previous?.querySelector('.region-select');
    const card = control?.parentElement.querySelector('.chart-card');
    if (!page || !regions || !n || !control || !card || !names.includes(region)) return;
    const women = read('regioes_feminino_rotulos_visiveis',names);
    const men = read('regioes_masculino_rotulos_visiveis',names);
    const composition = regions.map(r=>read('sexo_por_regiao_'+r.label,['F','M','X'],r.count));
    if (!women || !men || !composition.every((rows,i)=>rows &&
        rows[0].count===women[i].count && rows[1].count===men[i].count)) return;
    const title = composition.every(rows=>rows[0].count>rows[0].denominator/2)
      ? 'Mulheres são maioria <em>nas cinco regiões</em>' : 'Quem cruza a linha <em>em cada região?</em>';
    const ranking = composition.map(([f,m,x],i)=>({f,m,x,name:names[i]})).sort((a,b)=>b.f.value-a.f.value);
    const current = ranking.find(r=>r.name===region);
    const [f,m] = [find(women,region),find(men,region)];
    const bars = ranking.map(row=>`<button type="button" data-geo-region="${row.name}" aria-pressed="${row===current}" class="geo-pair" aria-controls="geo-focus"
      aria-label="${row.name}, feminino ${pct(row.f.value)} e masculino ${pct(row.m.value)}">
      <span>${row.name}</span><b>${pct(row.f.value)}</b>
      ${strip([row.f,row.m,row.x])}<b>${pct(row.m.value)}</b>
    </button>`).join('');
    const rawGroup = control.parentElement;
    control.firstChild.textContent = 'Região ';
    control.querySelector('select').setAttribute('aria-label','Região em destaque na comparação por gênero');
    page.querySelector('.chapter-heading').append(control);
    rawGroup.parentElement.classList.remove('grid-2');
    rawGroup.remove();
    page.querySelector('.page-content').append(card);
    present(page,'Chegadas por gênero e região',title,
      `<div class="geo-split geo-groups">
        <figure class="geo-pairs">
          <figcaption>Dentro de cada região</figcaption>
          <div class="geo-legend"><span>Feminino</span><span>Masculino</span></div>
          ${bars}
          <p class="geo-note">Cada linha representa todas as chegadas da região. Outros gêneros e registros sem informação entram no total.</p>
        </figure>
        <div class="geo-focus" id="geo-focus">
          <h3>${region} <span>no Brasil</span></h3>
          <p>De todas as chegadas de cada gênero no país, quantas aconteceram nessa região?</p>
          <div class="geo-national">
            ${[f,m].map((r,i)=>`<div><strong>${pct(r.value,2)}</strong>
              <span>das ${i?'masculinas':'femininas'}</span><i><i style="width:${r.value}%"></i></i>
              <small>${count(r.count)} de ${count(r.denominator)}</small></div>`).join('')}
          </div>
        </div>
      </div>`,'Ver os dois gráficos de gênero, fontes e CSV','geo-gender');
  }

  function strip(rows) {
    return `<span class="geo-strip" aria-hidden="true">${rows.map(r=>`<i style="width:${r.value}%"></i>`).join('')}</span>`;
  }

  function capital(page,read) {
    if (!page) return;
    const sets = ['Brasil',...names].map(name=>{
      const rows = read('capital_interior_'+name);
      if (!rows || ![2,3].includes(rows.length)) return;
      const capital = find(rows,'Capital'), inner = find(rows,'Interior'), unknown = find(rows,'Não classificada');
      if (!capital || !inner || (rows.length===3 && !unknown)) return;
      return {name,capital,inner,unknown};
    });
    if (!sets.every(Boolean)) return;
    const [br,...places] = sets;
    places.sort((a,b)=>b.inner.value-a.inner.value);
    const high = places[0];
    const exclusive = high.inner.value>50 && places[1].inner.value<=50;
    const title = exclusive ? `Só no <em>${high.name}</em> o interior é maioria` : 'A corrida de rua <em>além das capitais</em>';
    const bars = [br,...places].map(({name,capital,inner,unknown})=>`<div class="geo-pair">
      <span>${name}</span><b>${pct(capital.value)}</b>
      ${strip(unknown?[capital,inner,unknown]:[capital,inner])}
      <b>${pct(inner.value)}</b><small>${unknown?pct(unknown.value,2):'0%'}</small>
    </div>`).join('');
    present(page,'Capital e interior',title,`<div class="geo-split">
      <div class="geo-insight">
        <div class="geo-sign">
          <svg viewBox="0 0 48 48" aria-hidden="true"><path d="M7 41 39 9M14 9h25v25"/></svg>
          <span>Interior · ${high.name}</span><strong>${pct(high.inner.value)}</strong>
        </div>
        <p>Em todo o Brasil, o interior responde por <b>${pct(br.inner.value)}</b> das chegadas de rua. Na região ${high.name}, são <b>${count(high.inner.count)}</b> de ${count(high.inner.denominator)}.</p>
      </div>
      <figure class="geo-pairs">
        <figcaption>Onde acontece a prova de rua?</figcaption>
        <div class="geo-legend"><span>Capital</span><span>Interior</span><span>Sem classificação</span></div>
        ${bars}
      </figure>
    </div>
    <p class="geo-note">Aqui entram só provas de rua. Interior inclui os municípios metropolitanos fora da capital. Cada linha soma 100%, inclusive as chegadas sem classificação.</p>`,
      'Ver o Brasil e cada região em detalhe, fontes e CSV','geo-capital');
  }

  function render(helpers,root) {
    const {data,state} = helpers;
    if (!root || !data.meta.anual_r2) return '';
    const read = readSeries(helpers);
    const n = data.totais_atuais?.resultados;
    const regions = read('regioes_2026',names,n);
    const ufs = read('ufs',null,n);
    const map = window.MalhaBrasil;
    const city = root.getElementById('geografia-3');
    opening(root.getElementById('geografia'),map,regions,ufs,n);
    states(root.getElementById('geografia-2'),map,ufs,n);
    gender(root.getElementById('geografia-4'),city,read,regions,n,state.region);
    cities(city,read('cidades',null,n),n);
    capital(root.getElementById('geografia-5'),read);
  }

  // Os realces do mapa e das UFs são locais. O filtro de gênero continua no leitor.
  function select(event) {
    if (event.type==='pointerover' && event.pointerType==='touch') return;
    const item = event.target.closest('#mapa-anual [data-map-region],.geo-uf-list button');
    if (!item) return;
    if (item.dataset.uf) {
      selectedUf = item.dataset.uf;
      const figure = item.closest('figure');
      figure.querySelectorAll('button').forEach(b=>{
        b.setAttribute('aria-pressed',String(b===item));
        b.tabIndex = b===item ? 0 : -1;
      });
      figure.querySelectorAll('[data-state]').forEach(row=>row.hidden=row.dataset.state!==selectedUf);
      return;
    }
    selected = item.dataset.mapRegion;
    const group = item.closest('#mapa-anual');
    group.querySelectorAll('g[data-map-region]').forEach(layer=>{
      layer.classList.toggle('is-active',layer.dataset.mapRegion===selected);
    });
    group.querySelectorAll('button[data-map-region]').forEach(b=>{
      b.setAttribute('aria-pressed',String(b.dataset.mapRegion===selected));
    });
    group.querySelectorAll('[data-map-detail]').forEach(d=>d.hidden=d.dataset.mapDetail!==selected);
  }
  function chooseRegion(event) {
    const row = event.target.closest('button[data-geo-region]');
    if (!row || row.getAttribute('aria-pressed')==='true') return;
    const filter = document.getElementById('region');
    filter.value = row.dataset.geoRegion;
    filter.dispatchEvent(new Event('change',{bubbles:true}));
    // A troca acima recria os controles. Manter o foco na linha usada.
    requestAnimationFrame(()=>{
      main.querySelector('[data-geo-region][aria-pressed=true]')?.focus({preventScroll:true});
    });
  }

  function arrows(event) {
    const button = event.target.closest('.geo-uf-list button,#mapa-anual button');
    if (!button) return;
    const list = button.closest('.geo-uf-list,ol');
    const buttons = [...list.querySelectorAll('button')];
    const i = buttons.indexOf(button);
    const style = getComputedStyle(list);
    const rows = style.gridAutoFlow==='column' ? style.gridTemplateRows.split(' ').length : 1;
    const keys = {Home:0,End:buttons.length-1,ArrowRight:i+rows,ArrowLeft:i-rows,
      ArrowDown:rows>1 && (i+1)%rows===0 ? i : i+1,ArrowUp:rows>1 && i%rows===0 ? i : i-1};
    if (Object.hasOwn(keys,event.key)) {
      event.preventDefault();
      buttons[keys[event.key]]?.focus();
    }
  }
  const main = document.getElementById('content');
  for (const event of ['pointerover','focusin','click']) main.addEventListener(event,select);
  main.addEventListener('keydown',arrows);
  main.addEventListener('click',chooseRegion);
  window.MapaAnual = {render};
})();
