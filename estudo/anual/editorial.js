// Organização da edição anual. Mantemos cada seção como destino independente,
// inclusive os quadros de revisão da equipe e os pacotes antigos.
(function () {
  'use strict';
  const prices=['inscricoes-geral','inscricoes','inscricoes-2','inscricoes-3','inscricoes-geral-2','inscricoes-4'];
  const team=new Set(['maratonas-revisao','plano-anual']);
  const platform='O comportamento dos usuários do Road Runners';
  const groups={
    resumo:'Resultados e método',roteiros:'Explorar e reutilizar',panorama:'Origem do crescimento',
    'panorama-8':'Porte e perfil do público',representatividade:'Cobertura e percursos',
    comparador:'Provas semelhantes',organizadores:'Organizadores e circuitos',historico:'Evolução do mercado',
    idades:'Idades e gerações',perfil:platform,mulheres:'Participação feminina',
    distancias:'Distâncias e públicos','distancias-3':'Gerações e distâncias','distancias-5':'Evolução da oferta',
    meias:'Meias maratonas',ritmo:'Tempos e classificação',geografia:'Distribuição territorial',
    'geografia-7':'Estados e municípios',mercados:'Mercados municipais',calendario:'Meses, trimestres e estações',
    'calendario-6':'Feriados, coincidências e mudanças de mês',impacto:'Concorrência e datas',
    porte:'Tamanho dos eventos','inscricoes-geral':'1 · Preço anunciado','inscricoes-2':'2 · Mercado e porte',
    'inscricoes-3':'3 · Distância, kit e lote','inscricoes-4':'4 · Na mesma prova',
    maratonas:'Volume, sedes e público',fontes:'Método e cobertura','maratonas-revisao':'Equipe · Auditoria e pendências'
  };
  const keywords={
    perfil:'tênis equipamentos strava contas assessoria', 'perfil-2':'atividades esportes treino',
    'ritmo42-trabalho':'maratonas tempos desempenho', 'calendario-7':'coincidências município',
    'plano-anual':'equipe revisão notebook importações lançamento aprovação', 'maratonas-revisao':'equipe auditoria 42 km',
    metodologia:'glossário confiança critérios',confronto:'comparação uf municípios portes distâncias',
    'inscricoes-4':'oferta geral entrada preços', 'inscricoes-geral-2':'inscrições preços'
  };
  const normalize=text=>String(text).toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g,'');
  function matches(page,group,chapter,view,term) {
    if(view!=='tudo'&&(view==='equipe')!==team.has(page.id)) return false;
    const text=normalize([page.id,chapter,group,page.label,page.title,keywords[page.id],prices.includes(page.id)?'preços inscrições valores':''].join(' '));
    return normalize(term).trim().split(/\s+/).every(word=>text.includes(word));
  }
  function order(pages) {
    // Reordenar somente as posições dos seis quadros de preço já disponíveis.
    const byId=new Map(pages.map(p=>[p.id,p]));
    const sequence=prices.filter(id=>byId.has(id));
    let i=0;
    pages.forEach((p,j)=>{if(prices.includes(p.id)) pages[j]=byId.get(sequence[i++]);});
  }

  const count=n=>n.toLocaleString('pt-BR');
  const pct=(n,b)=>b>0?(100*n/b).toLocaleString('pt-BR',{minimumFractionDigits:2,maximumFractionDigits:2})+'%':'—';
  const valid=v=>Number.isSafeInteger(v)&&v>=0;
  const months=['Jan','Fev','Mar','Abr','Mai','Jun','Jul','Ago','Set','Out','Nov','Dez'];
  const seasons=['Verão','Outono','Inverno','Primavera'];
  const periods=[
    ['Meses','meses',months,months.map((_,i)=>[i]),'calendario-2','Comparar mês a mês'],
    ['Trimestres','trimestres',['1','2','3','4'],[[0,1,2],[3,4,5],[6,7,8],[9,10,11]],'calendario-4','Ver os meses de cada trimestre'],
    ['Estações','estacoes',seasons,[[0,1,11],[2,3,4],[5,6,7],[8,9,10]],'calendario-5','Ver a distribuição por estação']
  ];
  const sum=arr=>arr.reduce((s,n)=>s+n,0);
  function seasonModel(rows,series) {
    if(rows?.length!==12||!rows.every((r,i)=>r.mes===i+1&&valid(r.resultados_2026)&&valid(r.resultados_2025))) return;
    const totals=[2025,2026].map(y=>sum(rows.map(r=>r['resultados_'+y])));
    if(!totals[1]) return;
    const result=periods.map(([name,key,labels,sets,target,link])=>{
      const original=series(key);
      if(original?.length!==labels.length) return;
      const groups=sets.map((indices,i)=>{
        const [before,now]=[2025,2026].map(y=>sum(indices.map(j=>rows[j]['resultados_'+y])));
        const ref=original.find(r=>r.label===labels[i]);
        if(ref?.count!==now||ref.denominator!==totals[1]) return;
        const label=key==='trimestres'?labels[i]+'º tri':labels[i];
        return {label,months:indices.map(j=>months[j]).join(' · '),partial:indices.some(j=>rows[j].parcial),before,now};
      });
      if(groups.every(Boolean)) return {name,groups,target,link};
    });
    if(result.every(Boolean)) return {result,totals};
  }
  function calendarFacts({eventos,pares,feriados}) {
    const dates=new Set(feriados),cities=new Map();
    let registered=0,holiday=0,known=0;
    for(const e of eventos) {
      if(e.ano!==2026) continue;
      registered++;
      if(dates.has(e.data)) holiday++;
      if(!e.n||!e.chave) continue;
      known++;
      const key=e.data+'/'+e.chave;
      cities.set(key,(cities.get(key)||0)+1);
    }
    const overlap=sum([...cities.values()].filter(n=>n>1));
    const moved=pares.filter(([a,b])=>a.data.slice(5,7)!==b.data.slice(5,7)).length;
    return {registered,holiday,days:dates.size,known,overlap,moved,pairs:pares.length};
  }
  function intersection(byDistance,byAge) {
    if(!byDistance||!byAge||!valid(byDistance.count)||byDistance.count!==byAge.count) return;
    if(![byDistance,byAge].every(r=>valid(r.denominator)&&r.denominator>0&&r.denominator>=r.count)) return;
    return {n:byDistance.count,distance:byDistance.denominator,generation:byAge.denominator};
  }

  // O leitor comum também escreve notas de fonte fora das tabelas.
  // Preservar a data da coleta, o escopo e as ressalvas em cada ocorrência.
  const code=/Notebook · célula \d+ rev\d+ · congelamento \d+ · (?=coleta )| · notebook, execução \d+|, célula \d+(?: rev\d+)?(?: · congelamento \d+)?(?:, execução \d+)?/i;
  function notaLeitura(text) {
    return text.replace(code,'')
      .replace(/Consulta \d+ do notebook, execução congelada \d+\. /i,'')
      .replace('Os números ficam congelados no notebook até a próxima atualização.','O link fixo preserva os números desta edição.')
      .replace('Rascunho anual até ','Dados até ');
  }
  if(typeof module==='object'&&module.exports) {
    module.exports={order,matches,seasonModel,calendarFacts,intersection,prices,team,groups,notaLeitura};
    return;
  }

  const $=id=>document.getElementById(id);
  const esc=window.EstudoData.escape;
  const revisao=window.LeituraAnual?.revisao===true;
  const main=$('content');
  const link=(id,label,current)=>`<a href="#${esc(id)}"${current===id?' aria-current="location"':''}>${esc(label)}</a>`;
  function insert(page,html,after) {
    const host=after||page?.querySelector('.page-content');
    host?.insertAdjacentHTML(after?'afterend':'afterbegin',`<div class="ed17-extra ed17">${html}</div>`);
  }
  function links(root,items,current,title) {
    const anchors=items.filter(([id])=>root.getElementById(id)).map(([id,text])=>link(id,text,current));
    return anchors.length?`<nav class="ed17-jump" aria-label="${esc(title)}">${anchors.join('')}</nav>`:'';
  }
  function facts(list) {
    return `<dl class="ed17-facts">${list.map(([name,value,unit])=>`<div><dt>${esc(name)}</dt><dd><strong>${esc(value)}</strong>${esc(unit)}</dd></div>`).join('')}</dl>`;
  }

  function accounts(root,data,series) {
    const page=root.getElementById('perfil');
    if(!page) return;
    const metrics=series('perfil_cards')||[];
    const gear=metrics.find(r=>r.label==='Pares tênis ativos');
    const distance=metrics.find(r=>r.label==='Rodagem por par');
    const activities=series('outros_esportes')?.[0];
    const registered=data.meta.perfil?.contas, sample=data.comportamento_anual;
    const active=sample?.anos?.find(e=>e.ano===2026);
    const values=[];
    if(valid(registered)&&data.meta.perfil.corte) values.push(['Plataforma',count(registered),'contas cadastradas até '+window.EstudoParcial.date(data.meta.perfil.corte)]);
    if(active&&sample.corte===data.meta.corte&&sample.edicao===data.anual_publicacao?.edicao&&valid(active.contas)&&valid(active.vinculadas))
      values.push(['Vínculos',count(active.contas),'contas com '+count(active.vinculadas)+' chegadas vinculadas no período']);
    if(valid(activities?.denominator)) values.push(['Atividades',count(activities.denominator),'registros de atividade no período, incluindo corrida']);
    if(valid(gear?.denominator)&&valid(distance?.denominator))
      values.push(['Equipamentos',count(distance.denominator),'pares na análise de rodagem · '+count(gear.denominator)+' contas na média de pares ativos']);
    const topics=[['perfil','Contas e equipamentos'],['perfil-2','Atividades'],['comportamento','Vínculos'],['comportamento-2','Recorrência'],['comportamento-3','Retorno'],['comportamento-4','Progressão']];
    for(const [id] of topics) {
      const panel=root.getElementById(id);
      if(!panel) continue;
      const intro=id==='perfil'?`<h3>${platform}</h3>
        <p>Uma conta pode associar resultados, registrar várias atividades e cadastrar mais de um par de tênis. Cada indicador usa a base indicada abaixo.</p>
        ${facts(values)}<p class="ed17-note">A associação de resultados no perfil é acumulada. A análise de recorrência considera apenas vínculos elegíveis nas provas do período. Os equipamentos cadastrados não medem vendas.</p>`:
        '';
      insert(panel,intro+links(root,topics,id,platform));
    }
  }

  function generations(root,series) {
    const page=root.getElementById('distancias-3'),other=root.getElementById('distancias-4');
    const select=page?.querySelector('.dr-select');
    if(!select||!other) return;
    const distances=series('geracao_dentro_distancia_Até 5 km');
    const values=[...select.options].map(option=>{
      const name=option.textContent;
      const pair=intersection(distances?.find(r=>r.label===name),series('distancia_dentro_geracao_'+name)?.find(r=>r.label==='Até 5 km'));
      if(!pair) return '';
      const {n,distance,generation}=pair;
      return `<p class="ed17-same"><strong>${esc(name)} · ${count(n)} chegadas até 5 km</strong>
        <span><b>${pct(n,distance)}</b> das ${count(distance)} chegadas nessa distância</span>
        <span><b>${pct(n,generation)}</b> das ${count(generation)} chegadas dessa geração</span></p>`;
    });
    const topics=[['distancias-3','Por distância'],['distancias-4','Por geração']];
    for(const panel of [page,other]) {
      const byDistance=panel===page;
      const prompt=byDistance?'Em cada coluna, a base é o total de chegadas da faixa de distância.':'Em cada linha, a base é o total de chegadas da geração. Mude a geração em “Por distância” para conferir outro exemplo.';
      insert(panel,`<div class="ed17-switch">${links(root,topics,panel.id,'Alternar o denominador')}
        <p>${prompt}</p></div><div data-ed17-example aria-live="polite">${values.map((v,i)=>`<div data-ed17-cohort="${i}" ${i===select.selectedIndex?'':'hidden'}>${v}</div>`).join('')}</div>`);
    }
  }

  function agenda(root,source) {
    const page=root.getElementById('calendario');
    if(!page||!source.eventos?.length) return;
    const m=calendarFacts(source);
    const rows=[
      ['calendario-6','Feriados',m.days?m.holiday:null,`de ${count(m.registered)} provas cadastradas encerraram em um dos ${m.days} feriados nacionais`],
      ['calendario-7','Mesmo dia e cidade',m.known?m.overlap:null,`de ${count(m.known)} provas com chegadas e sede identificada coincidiram com outra com chegadas`],
      ['calendario-8','Mudança de mês',m.pairs?m.moved:null,`de ${count(m.pairs)} pares mudaram de mês em relação a 2025`]
    ].filter(([id])=>root.getElementById(id));
    if(!rows.length) return;
    insert(page,`<div class="ed17-date-head"><h3>O que pesa na escolha da data?</h3>
      <span>Brasil · 01/01 a ${esc(window.EstudoParcial.date(source.corte))} · data de encerramento</span></div>
      <div class="ed17-dates">${rows.map(([id,label,n,unit])=>`<a href="#${id}"><b>${label} ↗</b>
        <strong>${n===null?'—':count(n)}</strong>${n===null?'Sem base para o recorte':esc(unit)}</a>`).join('')}</div>
      <p class="ed17-note">Coincidência de datas indica concorrência possível. A variação de público também depende de porte, oferta de percursos e coleta.</p>`);
    for(const [id] of rows) insert(root.getElementById(id),
      links(root,[['calendario','Sazonalidade'],...rows,['impacto','Impacto das datas']],id,'Planejamento da data'));
  }

  // O gráfico de abertura já detalha os meses. Mostrar primeiro a escala seguinte.
  let periodIndex=1;
  function seasonal(root,data,series) {
    const model=seasonModel(data.comparativo?.mensais,series);
    if(!model) return;
    const {result,totals}=model;
    const tabs=result.map(({name},i)=>`<button type="button" role="tab" id="ed17-tab-${i}" aria-controls="ed17-group-${i}"
      aria-selected="${i===periodIndex}" tabindex="${i===periodIndex?0:-1}">${name}</button>`);
    const panels=result.map(({groups,name,target,link:label},i)=>{
      const peak=Math.max(...groups.flatMap(r=>[r.now,r.before]))||1;
      return `<div role="tabpanel" tabindex="0" id="ed17-group-${i}" aria-labelledby="ed17-tab-${i}" ${periodIndex===i?'':'hidden'}>
        <div class="ed17-cols" aria-hidden="true"><span>${name}</span><span>Chegadas</span><span>2025</span><span>2026</span><span>% de 2026</span></div>
        <ol>${groups.map(r=>`<li class="ed17-cols"><b>${r.label}${r.partial?'*':''}${i?`<small>${r.months}</small>`:''}</b>
          <span class="ed17-bars" aria-hidden="true"><i style="width:${100*r.before/peak}%"></i><i style="width:${100*r.now/peak}%"></i></span>
          <span><small>2025</small>${count(r.before)}</span><span><small>2026</small>${count(r.now)}</span>
          <span><small>% de 2026</small>${pct(r.now,totals[1])}</span></li>`).join('')}</ol>
        ${groups.some(r=>r.partial)?'<p class="ed17-note">* Período parcial nos dois anos. O agrupamento considera apenas os dias cobertos pelo corte.</p>':''}
        <nav class="ed17-jump" aria-label="Detalhes de ${name}">${link(target,label+' →')}${link('calendario-3','Cadastro e coleta →')}</nav></div>`;
    });
    const page=root.getElementById('calendario');
    const highlights=page?.querySelector('.ed17-dates')?.parentElement;
    insert(page,`<div class="ed17-cycle" id="sazonalidade"><div class="ed17-date-head">
      <h3>Como as chegadas se distribuem no ano?</h3>
      <div role="tablist" aria-label="Agrupar o calendário">${tabs.join('')}</div></div>
      <p class="ed17-note">Brasil · 01/01 a ${esc(window.EstudoParcial.date(data.meta.corte).slice(0,5))} em cada ano.
        A participação usa as ${count(totals[1])} chegadas de 2026. As barras usam o mesmo máximo nas duas séries de cada leitura.</p>
      ${panels.join('')}</div>`,highlights);
    for(const [id,i] of [['calendario-2',0],['calendario-3',0],['calendario-4',1],['calendario-5',2]]) {
      insert(root.getElementById(id),`<nav class="ed17-jump" aria-label="Explorar sazonalidade">
        ${result.map(({name},j)=>`<a href="#sazonalidade" data-ed17-period="${j}" ${i===j?'aria-current="true"':''}>${name}</a>`).join('')}
        ${link('calendario-6','Feriados →')}</nav>`);
    }
  }
  function choosePeriod(i,focus=false) {
    const selected=$('ed17-tab-'+i);
    if(!selected) return;
    periodIndex=i;
    periods.forEach((_,j)=>{
      const button=$('ed17-tab-'+j);
      button.tabIndex=i===j?0:-1;
      button.setAttribute('aria-selected',String(i===j));
      $('ed17-group-'+j).hidden=i!==j;
    });
    if(focus) selected.focus({preventScroll:true});
  }

  function marathon(root,data) {
    const page=root.getElementById('ritmo42-trabalho');
    if(!page) return;
    const legacy=data.anual_publicacao?.edicao===733;
    const path='/estudos/lancamento/maratonas-anual.cfm?ano=2026'+(legacy?'':'&amp;edicao=atual');
    insert(page,`<div class="ed17-context"><b class="ed17-kicker">42 km · Bases em revisão</b>
      <p>Aqui, as faixas de tempo cobrem o recorte nacional de 42 km e incluem a marca de 4h na soma até esse limite. O especial calcula o sub-4h entre as dez provas selecionadas, com tempo estritamente inferior a 4h. Confira os critérios de percurso e revezamento antes de comparar os números.</p>
      <nav class="ed17-jump" aria-label="Outras leituras de maratonas">${link('maratonas','Panorama dos 42 km')}
        ${revisao?`<a href="${path}#maratonas-2">Tempos no especial ↗</a><a href="${path}#maratonas-3">Sub-4h no especial ↗</a>`:''}</nav>
      ${revisao?`<small>${legacy?'O especial abre o arquivo da edição 733.':'Os links do especial acompanham a edição mais recente, mesmo quando o anual está fixado.'}</small>`:''}</div>`);
  }

  // Preservar a ressalva e a data da coleta em cada linha. Isolar apenas os
  // identificadores do notebook, sem mexer nas linhas de origem dos CSVs.
  function sources(root) {
    if (!revisao) {
      for (const node of root.querySelectorAll('#fontes p, .paired-method p, .data-details .detail-note, .data-details td:last-child, .data-details td:last-child small')) {
        for (const text of node.childNodes) {
          if (text.nodeType===3) text.data=notaLeitura(text.data);
        }
      }
    } else for(const details of root.querySelectorAll('details.data-details')) {
      let found=false;
      for(const node of details.querySelectorAll('td:last-child,td:last-child small,.detail-note')) {
        for(const text of [...node.childNodes]) {
          if(text.nodeType!==3) continue;
          const match=code.exec(text.data);
          if(!match) continue;
          found=true;
          const span=document.createElement('span');
          span.className='ed17-id';
          span.textContent=match[0];
          text.replaceWith(text.data.slice(0,match.index),span,text.data.slice(match.index+match[0].length));
        }
      }
      if(found) {
        const panel=details.closest('[data-series]')?.getAttribute('aria-labelledby');
        const previous=panel&&$(panel)?.closest('[data-series]')?.querySelector('[data-ed17-code][aria-expanded=true]');
        details.classList.toggle('ed17-show',!!previous);
        details.querySelector('summary')?.insertAdjacentHTML('afterend',
          `<button class="ed17-extra ed17-code" type="button" aria-expanded="${!!previous}" data-ed17-code>${previous?'Recolher':'Ver'} códigos da equipe</button>`);
      }
    }
    const list=[['fontes','Critérios'],['mapeamento','Mapeamento'],['coleta','Coleta']];
    const staff=[['maratonas-revisao','Auditoria dos 42 km'],['plano-anual','Pendências']];
    for(const [id] of [...list,...staff]) {
      const page=root.getElementById(id);
      if(!page) continue;
      const internal=team.has(id);
      const context=internal?`<b class="ed17-kicker">Equipe · Uso interno</b>
        <p>${id==='plano-anual'?'Acompanhe os pontos que exigem validação antes do fechamento.':'A triagem por prova orienta a conferência da equipe. O efeito dos critérios nos resultados é explicado no panorama de maratonas.'}</p>`:
        `<b class="ed17-kicker">Metodologia e fontes do estudo</b>`;
      insert(page,context+links(root,internal?staff:list,id,revisao?'Fontes e revisão':'Fontes e critérios')+
        (id==='plano-anual'?`<nav class="ed17-jump" aria-label="Operação da equipe"><a href="/estudo/anual/carga.cfm">Carga e importações ↗</a>
        <a href="/estudo/">Notebook ↗</a><a href="/estudo/central/?aba=lancamentos">Aprovação e lançamento ↗</a></nav>`:''));
    }
  }

  function render(root,{get,data}) {
    const ids=new Set(data.series.map(s=>s.id));
    const series=id=>ids.has(id)?get(id).values:undefined;
    accounts(root,data,series);
    generations(root,series);
    seasonal(root,data,series);
    marathon(root,data);
    sources(root);
  }

  const index=$('summary'),query=$('ed17-busca'),status=$('ed17-count');
  let view='tudo',chapters=[];
  function filter() {
    let n=0;
    for(const {container,chapter,subgroups} of chapters) {
      let entries=0;
      for(const {heading,items} of subgroups) {
        let visible=0;
        for(const item of items) {
          item.a.hidden=!matches(item,heading.textContent,chapter,view,query.value);
          if(!item.a.hidden) visible++;
        }
        heading.hidden=!visible;
        entries+=visible;
      }
      container.hidden=!entries;
      n+=entries;
    }
    const equipe=$('ed17-team');
    if (equipe) equipe.hidden=view!=='equipe'||!!query.value.trim();
    status.textContent=n?count(n)+(n===1?' seção':' seções'):'Nenhum quadro encontrado';
    for(const button of index.querySelectorAll('[data-ed17-view]'))
      button.setAttribute('aria-pressed',String(view===button.dataset.ed17View));
    index.querySelector('.index-scroll').scrollTop=0;
  }
  function resetIndex() {
    view='tudo';
    query.value='';
    filter();
  }
  function mount() {
    chapters=[...index.querySelectorAll('nav > div')].map(container=>{
      const chapter=container.querySelector('h3 a').textContent,subgroups=[];
      let active;
      for(const a of container.querySelectorAll(':scope > a')) {
        const id=a.hash.slice(1);
        if(groups[id]||!active) {
          const heading=document.createElement('h4');
          heading.textContent=groups[id]||chapter;
          heading.className=team.has(id)?'ed17-internal':'';
          active={heading,items:[]};
          subgroups.push(active);
          a.before(heading);
        }
        active.items.push({id,a,label:a.textContent,title:$(id)?.querySelector('h2')?.textContent});
      }
      return {container,chapter,subgroups};
    });
    filter();
  }
  query.addEventListener('input',filter);
  index.addEventListener('click',event=>{
    const button=event.target.closest('[data-ed17-view]');
    if(button) {
      view=button.dataset.ed17View;
      filter();
    }
    if(event.target.closest('#ed17-team a[href="#metodologia"]')) {
      const details=main.querySelector('#metodologia .ae-equipe');
      if(details) details.open=true;
    }
  });
  main.addEventListener('click',event=>{
    const button=event.target.closest('[data-ed17-code]');
    if(button) {
      const show=button.closest('details').classList.toggle('ed17-show');
      button.setAttribute('aria-expanded',String(show));
      button.textContent=(show?'Recolher':'Ver')+' códigos da equipe';
    }
    const tab=event.target.closest('.ed17-cycle [role=tab]');
    if(tab) choosePeriod(Number(tab.id.split('-').pop()));
    const jump=event.target.closest('[data-ed17-period]');
    if(jump&&!event.metaKey&&!event.ctrlKey&&!event.shiftKey) choosePeriod(Number(jump.dataset.ed17Period));
  });
  main.addEventListener('keydown',event=>{
    if(!event.target.matches('.ed17-cycle [role=tab]')) return;
    const n=periods.length;
    const index={Home:0,End:n-1,ArrowLeft:(periodIndex+n-1)%n,ArrowRight:(periodIndex+1)%n}[event.key];
    if(Number.isInteger(index)) {event.preventDefault();choosePeriod(index,true);}
  });
  main.addEventListener('change',event=>{
    if(!event.target.matches('#distancias-3 .dr-select')) return;
    for(const example of main.querySelectorAll('[data-ed17-cohort]'))
      example.hidden=Number(example.dataset.ed17Cohort)!==event.target.selectedIndex;
  });
  window.EditorialAnual={render,agenda,mount,order,resetIndex,groups};
})();
