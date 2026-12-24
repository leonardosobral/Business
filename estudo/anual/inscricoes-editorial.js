// Quatro perguntas de leitura para os seis quadros existentes. Os gráficos,
// percentis, filtros e CSVs continuam sob responsabilidade dos quadros de origem.
(function () {
  'use strict';

  const questions=[
    ['Qual é o preço anunciado?', [['inscricoes-geral','Categoria geral'],['inscricoes','Entrada no cadastro']]],
    ['Como varia por mercado e porte?', [['inscricoes-2','Mercado e porte']]],
    ['O que muda por distância, kit e lote?', [['inscricoes-3','Cruzar ofertas'],['inscricoes-geral-2','Kits e lotes em detalhe']]],
    ['Quanto diferem na mesma prova?', [['inscricoes-4','Na mesma prova']]]
  ];
  const count=new Intl.NumberFormat('pt-BR').format;
  const pct=new Intl.NumberFormat('pt-BR',{style:'percent',minimumFractionDigits:2}).format;
  const size=n=>count(n)+(n===1?' prova':' provas');
  const share=(n,d)=>d?pct(n/d):'—';

  // Usar o mesmo calendário de preços, inclusive onde não há chegadas. Porte
  // observado exige uma chegada. As medidas de cobertura contam IDs distintos.
  function prepare(data) {
    const {precos_anual:p,territorio:t,meta:m,anual_publicacao:live}=data;
    const e=m?.inscricoes,g=m?.inscricoes_geral;
    if (!p?.disponivel||!e||!g||!t||p.edicao!==live?.edicao||p.edicao!==t.edicao||
      p.corte!==t.corte||p.corte!==m.corte||p.corte!==e.fim||p.corte!==g.fim||
      p.entrada!==e.execucao||p.geral!==g.execucao||
      ![p.agenda,p.ofertas,p.valores,t.locais,t.eventos].every(Array.isArray)) return null;
    const agenda=new Set(p.agenda), entry=new Set(p.valores.map(row=>row[0]));
    const general=new Set(p.ofertas.map(row=>row[0]));
    if (agenda.size!==p.agenda.length||agenda.size!==e.calendario||agenda.size!==g.calendario||
      entry.size!==e.analisadas||general.size!==g.analisadas||
      [...entry,...general].some(id=>!agenda.has(id))) return null;

    const markets=new Map(),events=new Set();
    for (const [id,,,place,,arrivals] of t.eventos) {
      if (!agenda.has(id)) continue;
      if (events.has(id)||!Number.isSafeInteger(arrivals)||arrivals<0||!t.locais[place]) return null;
      events.add(id);
      for (const key of ['',t.locais[place][0]||'Sem UF']) {
        if (!markets.has(key)) markets.set(key,{total:0,known:0,entry:0,general:0,entryKnown:0,generalKnown:0});
        const area=markets.get(key);
        area.total++;
        if (arrivals>0) area.known++;
        if (entry.has(id)) {area.entry++;if(arrivals>0) area.entryKnown++;}
        if (general.has(id)) {area.general++;if(arrivals>0) area.generalKnown++;}
      }
    }
    if (events.size!==agenda.size) return null;
    return {markets,offers:p.ofertas,calendar:agenda.size,entry:entry.size,general:general.size,
      both:[...general].filter(id=>entry.has(id)).length};
  }

  // As classes de distância e os rótulos válidos seguem a tabela de precos.js.
  // Um evento com várias combinações deve contar uma vez em cada conjunto.
  const distance=k=>[3,5,10,15,21,42].includes(k)?k+' km':
    k>=1&&k<=100?'Outras distâncias':'Sem distância válida';
  function offersInView(offers,filters) {
    const found={selected:new Set(),km:new Set(),kit:new Set(),lot:new Set(),complete:new Set()};
    for (const [id,,k,kit,lot] of offers) {
      if ((filters.km&&distance(k)!==filters.km)||(filters.kit&&filters.kit!==kit)||
          (filters.lot&&filters.lot!==lot)) continue;
      found.selected.add(id);
      const km=k>=1&&k<=100;
      const hasKit=kit&&!['Composição ambígua','Kit não identificado'].includes(kit);
      const hasLot=lot&&!['Lote ambíguo','Lote não informado'].includes(lot);
      if (km) found.km.add(id);
      if (hasKit) found.kit.add(id);
      if (hasLot) found.lot.add(id);
      if (km&&hasKit&&hasLot) found.complete.add(id);
    }
    return Object.fromEntries(Object.entries(found).map(([k,v])=>[k,v.size]));
  }

  function navigation(id,available) {
    const group=questions.find(([,pages])=>pages.some(([key])=>key===id));
    const links=questions.map(([title,pages],i)=>{
      const active=pages===group[1];
      const target=active?id:pages.find(([key])=>available.has(key))?.[0];
      return target?`<a href="#${target}"${active?' aria-current="step"':''}><span>0${i+1}</span>${title}</a>`:'';
    });
    const other=group[1].find(([key])=>key!==id&&available.has(key));
    return `<div class="ed17-extra ie17">
      <nav aria-label="Perguntas sobre os preços de inscrição">${links.join('')}</nav>
      <div class="ie17-row">
        <div data-ie17-base role="status" aria-atomic="true"></div>
        ${other?`<a class="ie17-other" href="#${other[0]}">${other[1]} →</a>`:''}
      </div>
    </div>`;
  }

  function coverage(model,id,filters) {
    const result=(n,d,text)=>`<b>${share(n,d)}</b><span>${text}</span>`;
    const {general,entry,calendar,both}=model;
    if (id==='inscricoes-geral'||id==='inscricoes') {
      const regular=id==='inscricoes-geral', n=regular?general:entry;
      return result(n,calendar,`<strong>${regular?'Preço geral identificado':'Entrada acima de R$ 0,01'}</strong> em ${count(n)} de ${size(calendar)} de rua. As duas referências usam amostras próprias.`);
    }
    if (id==='inscricoes-2') {
      const area=model.markets.get(filters.uf||'');
      if (!area) return result(0,0,'Sem calendário para este recorte.');
      const type=filters.price==='entry'?'entry':'general';
      const n=area[type+'Known'], total=area[type], label=type==='entry'?'entrada':'preço geral';
      if (!total) return result(0,0,`Sem ${label} analisável neste recorte de ${size(area.total)}.`);
      const detail=area.known?
        `Cobertura desse preço entre as provas com porte · ${count(n)} de ${count(area.known)} (${share(n,area.known)}).`:
        'Nenhuma prova tem chegadas registradas neste recorte.';
      return result(n,total,`<strong>Porte observado em ${count(n)} de ${size(total)} com ${label}.</strong> ${detail}`);
    }
    if (id==='inscricoes-3'||id==='inscricoes-geral-2') {
      const counts=offersInView(model.offers,filters);
      if (id==='inscricoes-geral-2') {
        const lot=filters.tab==='1', n=lot?counts.lot:counts.kit;
        return result(n,general,`<strong>${lot?'Lote':'Kit'} identificado</strong> em pelo menos uma oferta de ${count(n)} das ${size(general)} com preço geral. Uma prova também pode ter ofertas sem identificação.`);
      }
      const {selected,complete}=counts;
      const group=['km','kit','lot'].includes(filters.group)?filters.group:'km';
      const field={km:'Distância válida',kit:'Kit identificado',lot:'Lote identificado'}[group];
      return result(selected,general,`<strong>Seleção da tabela · ${count(selected)} de ${size(general)} com preço geral.</strong> ${selected?
        `${field} em ${size(counts[group])}. Distância, kit e lote na mesma oferta em ${size(complete)}.`:
        'Nenhuma oferta corresponde aos filtros.'}`);
    }
    return result(both,calendar,`<strong>Os dois preços em ${count(both)} de ${size(calendar)}.</strong> Apenas entrada em ${size(entry-both)} e apenas preço geral em ${size(general-both)}.`);
  }

  if (typeof module!=='undefined'&&module.exports) {
    module.exports={questions,prepare,offersInView,navigation,coverage};
    return;
  }

  const main=document.getElementById('content');
  let source,model;
  function refresh(page) {
    const node=page.querySelector('[data-ie17-base]');
    if (!node||!model) return;
    const filters=Object.fromEntries([...page.querySelectorAll('select[data-pr-filter]')]
      .map(el=>[el.dataset.prFilter,el.value]));
    filters.tab=page.querySelector('[data-cal-pick][aria-pressed=true]')?.dataset.calPick;
    const text=coverage(model,page.id,filters);
    if (node.innerHTML!==text) node.innerHTML=text;
  }

  // O filtro reconstrói o conteúdo da tabela. O aviso fica fora dela e lê os
  // controles já refeitos, inclusive ao restaurar um link do Guia.
  function changed(e) {
    if (!e.target.closest('select[data-pr-filter],[data-cal-pick]')) return;
    const page=e.composedPath().find(el=>el.tagName==='SECTION');
    if (page?.isConnected&&page.id.startsWith('inscricoes')) refresh(page);
  }
  for (const type of ['change','click','focusin']) document.addEventListener(type,changed);

  function render(root,{data}) {
    if(source!==data) {
      model=prepare(data);
      source=data;
    }
    const pages=new Map();
    for (const [,items] of questions) for (const [id] of items) {
      const page=root.getElementById(id);
      if (page) pages.set(id,page);
    }
    for (const [id,page] of pages) {
      page.querySelector('.page-content')?.insertAdjacentHTML('beforebegin',navigation(id,pages));
      refresh(page);
    }
  }
  function mount() {
    for (const n of main.querySelectorAll('[data-ie17-base]')) refresh(n.closest('section'));
  }
  window.InscricoesEditorial={render,mount};
})();
