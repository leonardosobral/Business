(function () {
  'use strict';
  const {format, escape:esc, csv} = window.EstudoData;
  const count = n=>format(n,'participacoes');
  const share = (n,d,digits=1)=>d?format(100*n/d,'percentual',digits):'—';
  const change = (a,b)=>(a && b>a?'+':'')+share(b-a,a);
  const sum = entries=>entries.reduce((s,row)=>s+row.n,0);
  const valid = n=>Number.isSafeInteger(n) && n>=0;
  const files = new Map();
  let edition;

  // A base de maratonas tem filtros próprios. Os pares são a interseção
  // entre o pareamento nacional e os eventos com chegadas elegíveis de 42 km.
  function read({data,get}) {
    const extra = data.maratonas_panorama;
    const growth = data.panorama_crescimento;
    const m = data.meta.maratonas;
    const registry = data.meta.maratonas_cadastro;
    const base = data.meta.anual_r2?.pares;
    const link = data.meta.anual_r2?.pares_execucao;
    if (!extra || !m || !registry || !base?.totais || ![extra.edicao,m.execucao,registry.execucao,link].every(n=>valid(n)&&n>0) ||
        !/^2026-\d{2}-\d{2}$/.test(m.corte) || base.corte!==m.corte || registry.corte!==m.corte ||
        !Array.isArray(registry.auditoria) || !Array.isArray(registry.linhas) || !Array.isArray(extra.pares) ||
        !extra.perfil?.confere || !extra.sedes || !Array.isArray(extra.perfil.faixas) ||
        (growth && (extra.edicao!==growth.edicao || link!==growth.pareamento || !Array.isArray(growth.pares)))) return;
    const profile = extra.perfil;
    const restored = m.floripa?.status==='restaurado';
    // A primeira versão guardava a execução oficial, sem o ID do evento.
    const officialId = restored ? (profile.floripa?.id_evento ?? 34529) : null;
    if (restored && (!valid(m.floripa.execucao) || profile.floripa?.execucao!==m.floripa.execucao ||
        profile.floripa.total!==m.floripa.concluintes)) return;
    const events = new Map();
    for (const row of registry.auditoria) {
      if (!row.elegiveis) continue;
      const id = row.id_evento;
      const place = extra.sedes[id];
      if (!Array.isArray(place) || !place.every(x=>typeof x==='string' && x.trim()) || place.length!==2 ||
          events.has(id) || !valid(id) || !valid(row.elegiveis) || ![2025,2026].includes(row.ano)) return;
      // A auditoria por evento pode trazer a substituição oficial já aplicada.
      // A linha de controle do cadastro conserva a contagem operacional.
      const original = id===officialId ? m.floripa.concluintes_operacionais : row.elegiveis;
      const n = id===officialId ? m.floripa.concluintes : row.elegiveis;
      if (![original,n].includes(row.elegiveis) || (row.ano===2026 && profile.provas && profile.provas[id]!==original)) return;
      events.set(id,{id,year:row.ano,n,original,city:place[0],uf:place[1],name:row.nome_evento});
    }
    if (restored && (events.get(officialId)?.year!==2026 ||
        events.get(officialId).original!==m.floripa.concluintes_operacionais)) return;
    const years = [2025,2026].map(year=>{
      const rows = [...events.values()].filter(r=>r.year===year);
      const towns = new Set(rows.map(r=>r.uf+'-'+r.city.trim().toLocaleLowerCase('pt-BR')));
      const ufs = [...new Set(rows.map(r=>r.uf))].map(uf=>{
        const local = rows.filter(r=>r.uf===uf);
        return {uf,n:sum(local),races:local.length};
      }).sort((a,b)=>b.n-a.n);
      return {year,rows,ufs,towns:towns.size,total:sum(rows),all:base.totais[year],
        raw:rows.reduce((n,r)=>n+r.original,0)};
    });
    const [,b] = years;
    if (!years.every(y=>{
      const line=registry.linhas.find(r=>r.ano===y.year);
      return line?.elegiveis_total===y.rows.length && line.participacoes_elegiveis===y.raw && y.all>=y.total;
    })) return;
    if (!extra.pares.every(row=>Array.isArray(row)&&row.length===2)) return;
    const pairs = extra.pares.map(([x,y])=>[events.get(x),events.get(y)]);
    if (new Set(pairs.flat()).size!==2*pairs.length ||
        !pairs.every(([x,y])=>x?.year===2025 && y?.year===2026 && x.uf===y.uf)) return;
    if (growth) {
      const expected=new Map(growth.pares.map(r=>r.ids).filter(ids=>Array.isArray(ids) && ids.every(id=>events.has(id))));
      if (expected.size!==pairs.length || !pairs.every(([a,b])=>expected.get(a.id)===b.id)) return;
    }
    const paired = [0,1].map(i=>sum(pairs.map(p=>p[i])));
    const female = get('maratonas_feminino').values.reduce((s,r)=>s+r.count,0);
    if (b.total!==m.concluintes || b.rows.length!==m.eventos || !valid(female) || female>profile.F ||
        profile.total!==b.total || profile.faixas.length!==8 || !profile.faixas.every((r,i)=>
          r.ordem===i+1 && [r.total,r.M,r.F,r.ignorado].every(valid) && r.total===r.F+r.M+r.ignorado) ||
        !['F','M','ignorado','total'].every(k=>profile.faixas.reduce((s,r)=>s+r[k],0)===profile[k]) ||
        profile.idade_conhecida+profile.idade_ignorada!==profile.total || profile.idade_ignorada!==profile.faixas[7].total ||
        profile.por_nascimento+profile.por_categoria!==profile.idade_conhecida) return;
    const [,month,day]=m.corte.split('-');
    const monthName=new Date(m.corte+'T12:00:00Z').toLocaleDateString('pt-BR',{month:'long',timeZone:'UTC'});
    const special='/estudos/lancamento/maratonas-anual.cfm?ano=2026'+(extra.edicao===733?'':'&amp;edicao=atual');
    const relay=profile.revezamentos_excluidos;
    const relayNote=valid(relay)
      ? `A regra de modalidade excluiu ${count(relay)} resultados de revezamento em 2026.`
      : m.execucao===676 ? 'A revisão posterior identificou 560 resultados de revezamento ainda incluídos em 2026.' : '';
    edition={id:extra.edicao,cut:m.corte,end:day+'/'+month,until:Number(day)+' de '+monthName,
      race:m.execucao,registry:registry.execucao,link,special,official:restored?m.floripa:null,relayNote,
      calendar:/_(\d{4})(\d\d)(\d\d)(?:_|$)/.exec(base.fonte),ageCell:data.meta.idades_anual?.celula};
    return {years,pairs,paired,profile,female,top:m.top10_concluintes};
  }

  function table(heading,columns,rows) {
    return `<div class="mp-scroll" role="region" tabindex="0" aria-label="${esc(heading)}">
      <table><caption>${esc(heading)}</caption>
        <thead><tr>${columns.map(c=>`<th scope="col">${esc(c)}</th>`).join('')}</tr></thead>
        <tbody>${rows.map(([name,...values])=>`<tr><th scope="row">${esc(name)}</th>${values.map(v=>
          `<td>${typeof v==='number'?count(v):esc(v)}</td>`).join('')}</tr>`).join('')}</tbody>
      </table></div>`;
  }
  function details(id,title,body,records) {
    files.set(id,records);
    const open = document.getElementById(id)?.querySelector('details[open]');
    return `<details class="mar-details" ${open?'open':''}>
      <summary>${title}</summary>
      <button class="mp-download" type="button" data-mp-file="${id}">Baixar dados em CSV ↓</button>${body}</details>`;
  }
  function record(series,label,value,unit='participacoes') {
    return {series,label,value,unit,source:'Anual 2026 · 01/01 a '+edition.end,
      provenance:`Business · Edição ${edition.id} · Maratonas · Execução ${edition.race} · ${edition.relayNote}`.trim()};
  }
  document.getElementById('content').addEventListener('click',event=>{
    const button = event.target.closest('[data-mp-file]');
    if (!button) return;
    const id = button.dataset.mpFile;
    const url = URL.createObjectURL(new Blob([csv(files.get(id))],{type:'text/csv;charset=utf-8'}));
    const link = document.createElement('a');
    link.href=url;
    link.download=`anual-${edition.cut}-${id}.csv`;
    document.body.append(link);
    link.click();
    link.remove();
    setTimeout(()=>URL.revokeObjectURL(url),1000);
  });

  // Os controles de comparação usam a mesma navegação por setas do ranking.
  function switcher(id,label,options,panels) {
    const old = document.getElementById(id)?.querySelector('[data-mar-pick][aria-pressed=true]');
    const chosen = Number(old?.dataset.marPick || 0);
    return `<div class="mar-tabs" role="group" aria-label="${label}">${options.map((v,i)=>
      `<button type="button" data-mar-pick="${i}" aria-pressed="${chosen===i}" tabindex="${chosen===i?0:-1}">${v}</button>`).join('')}</div>
      <div aria-live="polite">${panels.map((html,i)=>`<div data-mar-panel="${i}" ${chosen===i?'':'hidden'}>${html}</div>`).join('')}</div>`;
  }

  function volume({years,pairs,paired}) {
    const [a,b] = years;
    const [x,y] = paired;
    const up = pairs.filter(([r,s])=>s.n>r.n).length;
    const down = pairs.filter(([r,s])=>s.n<r.n).length;
    const equal = pairs.length-up-down;
    const balance=y===x?'o número total de chegadas ficou estável':`houve <b>${count(Math.abs(y-x))} chegadas a ${y>x?'mais':'menos'}</b>`;
    const result = pairs.length ? `Nas ${pairs.length} provas com resultados nos dois anos, ${balance}. O volume aumentou em ${up} e diminuiu em ${down}.${equal?' Em '+equal+', o total foi o mesmo.':''}` :
      'Não houve pares com chegadas elegíveis de 42 km nos dois anos.';
    const f=edition.official;
    const gap=f?f.concluintes_operacionais-f.concluintes:0;
    const note=f?`Em Floripa, os ${count(f.concluintes)} resultados oficiais de geral e elite substituem os ${count(f.concluintes_operacionais)} operacionais.${gap?' A diferença de '+count(Math.abs(gap))+' já está '+(gap>0?'descontada':'incorporada')+' aqui e nos pares.':''}`:'';
    const rows = pairs.slice().sort(([r,s],[t,u])=>u.n-t.n-(s.n-r.n));
    const comparison = (label,values)=>`<figure class="mp-compare">
      <figcaption>${label}<b>${change(...values)}</b></figcaption>
      ${values.map((n,i)=>`<div class="mp-line"><span>${years[i].year}</span>
        <i aria-hidden="true"><u style="width:${100*n/Math.max(a.total,b.total,1)}%"></u></i><b>${count(n)}</b></div>`).join('')}</figure>`;
    const files = years.flatMap((z,i)=>[
      record('chegadas',z.year,z.total),record('provas',z.year,z.rows.length,'provas'),
      record('todas_as_distancias',z.year,z.all),record('mesmas_provas',z.year,paired[i]),
      ...rows.map(pair=>record('edicao_'+z.year,pair[1].name+' · '+pair[1].uf,pair[i].n))
    ]);
    return {
      id:'maratonas',label:'Volume e provas comparáveis',
      title:`<em>${count(b.total)} chegadas</em> em ${b.rows.length} provas de 42 km`,
      body:`<div class="mp-columns"><div class="mp-copy">
        <p>De 1º de janeiro a ${edition.until}, registramos chegadas de 42 km em <b>${a.rows.length} provas em 2025 e ${b.rows.length} em 2026</b>. A distância respondeu por ${share(a.total,a.all,2)} das chegadas em 2025 e <b>${share(b.total,b.all,2)}</b> em 2026.</p>
        <p>${result}</p>
      </div><div class="mp-comparisons">
        ${comparison('Conjunto das provas de 42 km',[a.total,b.total])}
        ${pairs.length?comparison('As mesmas '+pairs.length+' provas',paired):''}
      </div></div>
      <p class="mar-note">Parte da variação pode refletir uma coleta mais ampla em 2026. Contamos chegadas de rua de 42 a 42,2 km, e uma pessoa pode aparecer em mais de uma prova. ${edition.relayNote}</p>
      ${details('maratonas','Ver as '+pairs.length+' provas, critérios e CSV',
        `<p>De 01/01 a ${edition.end} nos dois anos. As chegadas de todas as distâncias somam ${count(a.all)} em 2025 e ${count(b.all)} em 2026. O capítulo de distâncias agrupa pelo quilômetro inteiro e usa outros filtros.</p>
        <p>Usamos o pareamento do estudo anual por município, UF, tipo e vínculo cadastral ou nome. Exigimos resultados de 42 a 42,2 km nas duas edições. O traçado pode mudar. Os nomes da tabela são os de 2026.</p>
        <p>As provas precisam ter resultados elegíveis para o ranking, com tempo positivo e sem modalidades especiais. O cadastro de 2026 registra ${count(b.raw)} chegadas. ${note}</p>
        <p>${window.LeituraAnual?.revisao?`Fontes do Business · Edição ${edition.id} · Cadastro ${edition.registry} · Pareamento ${edition.link}${f?' · Floripa '+f.execucao:''}${edition.race===676?' · Revisão de revezamentos 778':''}`:
          `Fontes · Cadastro e resultados do Road Runners, edição ${edition.id}${f?', com os resultados oficiais de Floripa':''}`}.</p>`+
        table('Chegadas nas mesmas provas',['Prova em 2026','2025','2026','Variação'],
          rows.map(([r,s])=>[s.name+' · '+s.uf,r.n,s.n,change(r.n,s.n)])),files)}
      <a class="mp-special" href="${edition.special}">Consultar tempos e desempenho no estudo de maratonas →</a>`
    };
  }

  function geography({years}) {
    const [a,b] = years;
    const malha = window.MalhaBrasil;
    const top = b.ufs.slice(0,3);
    const map = z=>{
      if (!malha) return '';
      const shades = ['#303030','#73531b','#b47e1b','#f4b120','#ffe09a'];
      const level = n=>!n?0:n<500?1:n<2000?2:n<10000?3:4;
      return `<figure class="mp-map">
        <svg viewBox="${malha.viewBox}" role="img" aria-label="Chegadas por UF em ${z.year}. Consulte os valores na tabela abaixo.">
        ${malha.states.map(state=>{
          const n = z.ufs.find(row=>row.uf===state.uf)?.n || 0;
          return `<path d="${state.path}" fill="${shades[level(n)]}" stroke="#101010" stroke-width="1.8">
            <title>${esc(state.name)} · ${n?count(n)+' chegadas':'Sem registros elegíveis'}</title></path>`;
        }).join('')}</svg>
        <figcaption>${['Sem registro','1 a 499','500 a 1.999','2.000 a 9.999','10 mil ou mais'].map((v,i)=>
          `<span><i style="background:${shades[i]}"></i>${v}</span>`).join('')}</figcaption>
      </figure>`;
    };
    const panels = [b,a].map(z=>`<div class="mp-geography">
      ${map(z)}<figure class="mp-ranking">
        <figcaption>Mais chegadas em ${z.year}<span>${z.towns} municípios · ${z.ufs.length} UFs</span></figcaption>
        ${z.ufs.slice(0,7).map(r=>`<div class="mp-line"><strong>${esc(r.uf)}</strong>
          <i aria-hidden="true"><u style="width:${100*r.n/z.ufs[0].n}%"></u></i><b>${count(r.n)}</b><span>${share(r.n,z.total)}</span></div>`).join('')}
        <p>As sete UFs com mais chegadas representam <b>${share(sum(z.ufs.slice(0,7)),z.total)}</b> das chegadas de 42 km no período.</p>
      </figure></div>`);
    const states = [...new Set([b,a].flatMap(z=>z.ufs.map(r=>r.uf)))];
    return {
      id:'maratonas-sedes',label:'Cidades e estados das provas',
      title:`De ${a.towns} para <em>${b.towns} cidades</em> com provas de 42 km`,
      body:`<div class="mp-geotext"><p>Em 2025, registramos resultados em ${a.ufs.length} UFs. Em 2026, foram ${b.ufs.length}. ${top.map(r=>esc(r.uf)).join(', ').replace(/, ([^,]+)$/, ' e $1')} concentraram <b>${share(sum(top),b.total)}</b> das chegadas.</p></div>
      ${switcher('maratonas-sedes','Ano das provas',['2026','2025'],panels)}
      <p class="mar-note">O mapa indica a sede de cada prova. A cidade de residência de quem correu pode ser outra. A ausência de resultados na base pode refletir uma lacuna de coleta.</p>
      ${details('maratonas-sedes','Ver todas as UFs, sedes e CSV',
        `<p>Fonte · Calendário do Business${edition.calendar?` de ${edition.calendar[3]}/${edition.calendar[2]}`:` da edição ${edition.id}`}, com a mesma seleção de resultados do capítulo. Municípios agrupados por nome e UF. Malha estadual do IBGE de 2022, adaptada pela Road Runners, sob licença CC BY 4.0.</p>`+
        table('Sedes com resultados elegíveis',['UF','Provas em 2025','Chegadas em 2025','Provas em 2026','Chegadas em 2026'],
          states.map(uf=>[uf,...years.flatMap(z=>{
            const row = z.ufs.find(r=>r.uf===uf);
            return [row?.races??'—',row?.n??'—'];
          })]))+
        table('Provas por sede',['Prova','Sede','Ano','Chegadas'],
          [b,a].flatMap(z=>z.rows.slice().sort((r,s)=>s.n-r.n).map(r=>[r.name,r.city+' · '+r.uf,String(z.year),r.n]))),
        years.flatMap(z=>z.rows.map(r=>record('sede_'+z.year,r.name+' · '+r.city+' / '+r.uf,r.n))))}`
    };
  }

  function people({profile:p,female,top}) {
    const ages = p.faixas.slice(0,-1);
    const central = ages[2].total+ages[3].total;
    // 1 quadrado = 1% da base conhecida. As duas fronteiras podem dividir a mesma célula.
    const cells=p.idade_conhecida?Array.from({length:100},(_,i)=>{
      const limit=n=>Math.min(100,Math.max(0,(100*n/p.idade_conhecida-i)*100));
      return `<span style="--younger:${limit(ages[2].total)}%;--central:${limit(central)}%"></span>`;
    }).join(''):'';
    const genders = [['Mulheres','F'],['Homens','M'],['Sem informação','ignorado']];
    return {
      id:'maratonas-perfil',label:'Perfil por idade e sexo',
      title:p.idade_conhecida?`<em>${share(central,p.idade_conhecida)}</em> das chegadas com idade conhecida são de pessoas de 30 a 49 anos`:'Perfil das chegadas nos <em>42 km</em>',
      body:`<div class="mp-columns">
        <div class="mp-copy">
          <p class="mp-figure"><strong>${share(p.F,p.total)}</strong> de participação feminina</p>
          <p>As mulheres somaram <b>${count(p.F)} chegadas</b> nas provas de 42 km. Nas dez maiores, a presença feminina chegou a ${share(female,top)}. Nas demais, foi de ${share(p.F-female,p.total-top)}.</p>
          <p class="mp-secondary">Os homens somaram ${count(p.M)} chegadas. Outros ${count(p.ignorado)} registros ficaram sem identificação de sexo.</p>
        </div>
        <figure class="mp-ranking">
          <figcaption>Idade em 2026<span>Entre as ${count(p.idade_conhecida)} chegadas com faixa definida</span></figcaption>
          <div class="mp-distribution">
            ${cells?`<div class="mp-grid" aria-hidden="true">${cells}</div>`:''}
            <dl>${ages.map((r,i)=>`<div class="${i===2?'mp-thirty':i===3?'mp-forty':''}">
              <dt>${esc(r.rotulo)}</dt><dd>${count(r.total)}</dd>
              <dd>${share(r.total,p.idade_conhecida,r.total*1000<p.idade_conhecida?2:1)}</dd></div>`).join('')}</dl>
          </div>
          ${cells?'<p>Cada quadrado representa 1% das chegadas com idade conhecida.</p>':''}
          <p>Foi possível determinar a faixa etária em <b>${share(p.idade_conhecida,p.total)}</b> das chegadas. As outras ${count(p.idade_ignorada)} ficaram fora do gráfico.</p>
        </figure>
      </div>
      ${details('maratonas-perfil','Ver idade por sexo, cobertura e CSV',
        `<p>Usamos a idade em 31/12/2026 quando havia data de nascimento válida (${count(p.por_nascimento)} chegadas). Nos demais casos, usamos a categoria da prova quando o intervalo inteiro cabia em uma única faixa (${count(p.por_categoria)}). ${edition.official?`As ${count(p.floripa.total)} chegadas oficiais de Floripa têm informação de sexo, mas ficaram sem faixa etária comparável.`:''}</p>
        <p>Fontes · ${window.LeituraAnual?.revisao?`${edition.official?`Execuções ${edition.race} e ${edition.official.execucao}`:'Execução '+edition.race} do Business, com a regra de idade${valid(edition.ageCell)?' da célula '+edition.ageCell:''}`:
          `Resultados do Road Runners, edição ${edition.id}${edition.official?', com os resultados oficiais de Floripa':''}`}. Os percentuais de participação feminina usam todas as chegadas de cada grupo.</p>`+
        table('Chegadas por faixa etária e sexo',['Idade','Mulheres','Homens','Sexo sem informação','Total'],
          [...p.faixas.map(r=>[r.rotulo,r.F,r.M,r.ignorado,r.total]),['Total',p.F,p.M,p.ignorado,p.total]]),
        p.faixas.flatMap(r=>genders.map(([label,key])=>record('idade_'+key,r.rotulo+' · '+label,r[key]))))}`
    };
  }

  function render(root,helpers) {
    const opening = root.querySelector('#maratonas.mar-opening');
    const old = [2,3,4,5,6,7].map(id=>root.getElementById('maratonas-'+id));
    if (!opening || !old.every(page=>page?.querySelector('.mar-details'))) return;
    const model = read(helpers);
    if (!model) return;
    const pages = [volume(model),geography(model),people(model)];
    const fragment = document.createElement('template');
    fragment.innerHTML = pages.map(({id,title,body})=>helpers.section(id,'06',title,'',body)).join('');
    Array.from(fragment.content.children).forEach((page,i)=>{
      page.classList.add('mar','mp');
      page.dataset.label=pages[i].label;
    });
    const links = ['Tempos','Sub 4h','Sub 3h','Sub 2h30','Grupos','Pódio'];
    const nav = `<nav class="mp-links" aria-label="Desempenho no estudo de maratonas">
      <a href="${edition.special}">Maratonas do Brasil · Desempenho até ${edition.end}/2026 →</a>
      <div>${links.map((label,i)=>`<a id="maratonas-${i+2}" href="${edition.special}#maratonas-${i+2}">${label}</a>`).join('')}</div></nav>`;
    opening.id='maratonas-maiores';
    opening.setAttribute('aria-labelledby',opening.id+'-title');
    opening.querySelector('h2').id=opening.id+'-title';
    // O leitor recompõe todas as seções ao mudar filtros de outros capítulos.
    // O ranking preservado tem agora outro endereço e não herda o estado do panorama.
    const previous = document.getElementById(opening.id);
    if (previous) {
      opening.querySelector('.mar-details').open = !!previous.querySelector('.mar-details[open]');
      const board = previous.querySelector('.mar-board');
      if (board) opening.querySelector('.mar-board').replaceWith(board.cloneNode(true));
    }
    opening.before(fragment.content);
    old.forEach(page=>page.remove());
    opening.querySelector('.page-content').insertAdjacentHTML('beforeend',nav);
    // Favoritos antigos continuam levando ao indicador correspondente.
    if (/^#maratonas-[2-7]$/.test(location.hash) && !document.querySelector('.mp-links')) {
      queueMicrotask(()=>document.getElementById(location.hash.slice(1))?.scrollIntoView({block:'center'}));
    }
  }
  window.PanoramaMaratonas = {render};
})();
