(function () {
  'use strict';
  const main=document.getElementById('content');
  const years=[2025,2026];
  const kinds={capital:'Capital',metro:'Interior de RM ou Ride',outras:'Demais municípios'};
  const presence={ambos:'Nos dois anos',anterior:'Só 2026 · já com cadastro em 2025',nova:'Só 2026 · sem cadastro em 2025',
    saida:'Só 2025',nenhum:'Sem chegadas nos dois anos'};
  const bins=['1 a 99','100 a 499','500 a 999','1.000 a 4.999','5.000 ou mais'];
  const axes=[1,0,-1], races=['Mais provas','Mesma quantidade','Menos provas'], averages=['Média maior','Média igual','Média menor'];
  const movements=Object.fromEntries(axes.flatMap((x,i)=>axes.map((y,j)=>[x+':'+y,races[i]+' · '+averages[j].toLowerCase()])));
  const ratio=(n,d)=>d?n/d:null;
  const sum=(values,f)=>values.reduce((s,v)=>s+f(v),0);
  const median=values=>{
    const v=values.filter(x=>x!=null).sort((x,y)=>x-y),i=v.length>>1;
    return !v.length?null:v.length%2?v[i]:(v[i-1]+v[i])/2;
  };
  const total=(a,b)=>a.n-b.n;
  const desc=(a,b)=>b.n-a.n||a.id-b.id;
  const label=c=>c.cidade+' · '+c.uf;
  const alphabetical=(a,b)=>a.cidade.localeCompare(b.cidade,'pt-BR')||a.uf.localeCompare(b.uf);
  const volume=(a,b)=>total(b.b,a.b)||total(b.a,a.a)||alphabetical(a,b);

  function stats(events,repeated,pop) {
    const list=events.filter(e=>e.n>0),races=list.length,n=sum(list,e=>e.n);
    const bins=[0,0,0,0,0],monthly=Array(12).fill(0);
    let repeat=0,top=null;
    for (const e of list) {
      monthly[e.month]+=e.n;
      bins[e.n>=5000?4:e.n>=1000?3:e.n>=500?2:e.n>=100?1:0]++;
      if (repeated.has(e.id)) repeat++;
      if (!top||desc(e,top)<0) top=e;
    }
    return {count:events.length,collected:events.filter(e=>e.coleta).length,races,n,
      mean:ratio(n,races),median:median(list.map(e=>e.n)),coverage:ratio(races,events.length),
      monthly,active:monthly.filter(Boolean).length,top,share:ratio(top?.n,n),repeat,
      recurrence:ratio(repeat,races),bins,raceRate:ratio(races*100000,pop),volumeRate:ratio(n*100000,pop)};
  }

  // A identificação é a mesma de Geografia. Registros sem chave nunca formam uma sede ou um par local.
  function prepare({eventos,pares,corte,edicao}) {
    const repeated=new Set(),byId=new Map(),unknown={chave:'',events:[[],[]]},annual=[[],[]];
    for (const [a,b] of pares) if (a.chave&&a.chave===b.chave) {
      repeated.add(a.id);
      repeated.add(b.id);
    }
    for (const e of eventos) {
      if (e.chave&&!byId.has(e.chave)) {
        const {chave,cidade,uf,capital,rm,band}=e;
        byId.set(chave,{chave,cidade,uf,rm,band,pop:e.location.pop,kind:capital?'capital':rm?'metro':'outras',events:[[],[]]});
      }
      (byId.get(e.chave)||unknown).events[e.year].push(e);
      annual[e.year].push(e);
    }
    const cities=[...byId.values()];
    for (const c of [...cities,unknown]) {
      const [a,b]=c.events.map(events=>stats(events,repeated,c.pop));
      c.a=a;c.b=b;c.delta=b.n-a.n;
      c.status=a.n?(b.n?'ambos':'saida'):b.n?(a.count?'anterior':'nova'):'nenhum';
      // Comparar frações sem arredondar as médias. Empate de volume é uma terceira dimensão.
      c.trend=c.chave&&a.n&&b.n?Math.sign(b.races-a.races)+':'+Math.sign(b.n*a.races-a.n*b.races):'';
    }
    return {cities:cities.sort(volume),byId,unknown,repeated,all:annual.map(events=>stats(events,repeated)),corte,edicao};
  }

  let model,ui,selected,place,band;
  const files=new Map(),pageSize=10;
  const defaults=()=>({q:'',uf:'',kind:'',band:'',status:'',trend:'',change:'',order:'volume',page:0});
  let filters=defaults();
  const number=new Intl.NumberFormat('pt-BR',{maximumFractionDigits:2});
  const decimal=v=>v==null?'—':number.format(v);
  const format=(v,percent=false)=>percent?ui.pct(v):decimal(v);
  const plain=s=>ui.esc(String(s??''));
  const jump=(key,value,text)=>`<a href="#mercados-5" data-mk-filter="${key}" data-mk-value="${plain(value)}">${plain(text)} →</a>`;
  const actions=(...items)=>`<div class="tt-actions">${items.join('')}</div>`;
  const options=(field,title,value,entries,first='')=>`<label>${title}<select data-mk="${field}">${first?ui.option('',first,value):''}${entries.map(([key,label])=>ui.option(key,label,value)).join('')}</select></label>`;
  function file(key,title,headers,rows) {
    files.set(key,()=>[headers,...rows()]);
    return `<button type="button" data-mk-file="${key}">${title} ↓</button>`;
  }
  function summarize(title,rows,other=false) {
    const [a,b]=[0,1].map(i=>stats(rows.flatMap(c=>c.events[i]),model.repeated));
    return {title,rows,a,b,delta:b.n-a.n,count:other?null:rows.length};
  }
  const baseHeaders=['Cadastros','Com coleta','Provas com chegadas','Cobertura (%)','Chegadas','Média por prova','Mediana por prova'];
  const asPct=x=>x==null?null:x*100;
  const baseFields=s=>[s.count,s.collected,s.races,asPct(s.coverage),s.n,s.mean,s.median];
  const headers=['Grupo','Municípios',...years.flatMap(y=>baseHeaders.map(h=>h+' '+y)),'Saldo de chegadas'];
  const values=g=>[g.title,g.count,...baseFields(g.a),...baseFields(g.b),g.delta];
  const raceCols=['ID','Ano','Data final','Prova','UF','Local cadastrado','Com coleta','Chegadas','Par na mesma sede'];
  const raceRows=c=>c.events.flat().map(e=>[e.id,e.ano,e.data,e.nome,e.uf,model.payload.locais[model.eventIndex.get(e.id)][1],
    e.coleta?'Sim':'Não',e.n,model.repeated.has(e.id)?'Sim':'Não']);

  function origin() {
    const {fmt,signed,pct,table,note}=ui,{cities,unknown,all:[a,b]}=model;
    const rows=Object.entries(presence).map(([key,name])=>summarize(name,cities.filter(c=>c.status===key)));
    const [both,prior,fresh,exit]=rows,extra=prior.count+fresh.count;
    const missing=summarize('Sem sede identificada',[unknown],true);
    const country={title:'Brasil',count:cities.length,a,b,delta:b.n-a.n};
    const parts=[...rows,missing],full=[...parts,country];
    const contributions=parts.filter(g=>g.a.n||g.b.n).map(g=>[g.title,g.delta]);
    return `<p class="tt-lead">Em <b>${fmt(both.count)} municípios</b> com chegadas nos dois anos, o saldo foi de
      <b>${signed(both.delta)} chegadas</b>${country.delta?', o equivalente a <b>'+pct(both.delta,country.delta)+'</b> do saldo nacional':''}. As sedes observadas só em 2026 somaram <b>${fmt(prior.b.n+fresh.b.n)}</b>.
      Nas que só aparecem em 2025, o saldo foi de <b>${signed(exit.delta)}</b>.</p>
      <div class="tt-split"><div><strong class="tt-punch">${signed(country.delta)}</strong>
      <p class="tt-read">Saldo nacional de chegadas · todas as modalidades</p>
      <p>Das ${fmt(extra)} sedes com chegadas apenas em 2026, <b>${fmt(prior.count)}</b> já tinham cadastro em 2025.
      Uma melhora da coleta ou da identificação da sede pode explicar parte dessa mudança.</p>
      ${note(ui.period()+' · Cada município entra uma vez. Uma prova pode ter cadastro e até coleta sem nenhuma chegada elegível.')}</div>
      <figure><figcaption>Contribuição para o saldo <span>Chegadas</span></figcaption>
        ${window.VisuaisAnual.balance(contributions,country.delta,signed)}</figure></div>
      ${table('Como os grupos compõem o saldo nacional',['Presença de chegadas','Municípios','Chegadas 2025','Chegadas 2026','Saldo','% do saldo'],
        full.map(g=>[g.title,fmt(g.count),fmt(g.a.n),fmt(g.b.n),signed(g.delta),country.delta?pct(g.delta,country.delta):'—']))}
      ${note(`O Brasil inclui ${fmt(cities.length)} sedes com cadastro em pelo menos um ano e as chegadas sem identificação municipal. Os ${fmt(missing.a.count)} e ${fmt(missing.b.count)} cadastros sem sede de 2025 e 2026 ficam fora da contagem de municípios. A participação no saldo usa o total líquido nacional.`)}
      ${actions(file('presenca','Saldo municipal em CSV',[...headers,'Participação no saldo (%)'],()=>full.map(g=>[...values(g),asPct(ratio(g.delta,country.delta))])),
        file('sem-sede','Cadastros sem sede em CSV',raceCols,()=>raceRows(unknown)),jump('status','anterior','Ver sedes com cadastro anterior'))}`;
  }

  function distribution(rows) {
    return axes.map(x=>rows.filter(c=>Math.sign(c.delta)===x).length);
  }
  function trajectory() {
    const {table,fmt,note,signed,pct}=ui,{matrix,comparable:g,cities}=model;
    const count=key=>matrix.get(key).count;
    const more=axes.reduce((s,y)=>s+count('1:'+y),0);
    const focus=matrix.get('1:-1');
    const controls=axes.map((x,i)=>`<tr><th scope="row">${races[i]}</th>${axes.map(y=>{
      const key=x+':'+y,n=count(key);
      return `<td><button type="button" data-mk-cell="${key}" aria-label="${movements[key]} · ${fmt(n)} municípios" aria-pressed="${place===key}">${fmt(n)}</button></td>`;
    }).join('')}</tr>`).join('');
    return `<p class="tt-lead">Em ${fmt(more)} municípios houve mais provas com chegadas. A média por prova caiu em
      <b>${fmt(focus.count)}</b> deles. Mesmo assim, <b>${fmt(distribution(focus.rows)[0])}</b> desses municípios registraram mais chegadas no total.</p>
      <div class="tt-split">
        <div><div class="tt-scroll mk-grid"><table><caption>Selecione um grupo · número de municípios</caption>
          <thead><tr><th scope="col">Provas</th>${averages.map(x=>`<th scope="col">${x}</th>`).join('')}</tr></thead>
          <tbody>${controls}</tbody></table></div>
          ${note(`Comparamos as ${fmt(g.count)} sedes com chegadas nos dois anos. As ${fmt(cities.length-g.count)} demais sedes cadastradas ficam fora da matriz. O cálculo da média usa os valores sem arredondamento.`)}
        </div>
        <div class="tt-comparison" data-mk-detail aria-live="polite">${detail()}</div>
      </div>
      <details><summary>Conferir os nove grupos, os empates e a cobertura</summary>
      ${table('Cada prova com chegadas tem o mesmo peso na mediana',['Provas e média','Sedes','Chegadas 2025','Chegadas 2026','Saldo','Mediana 2025','Mediana 2026','Cobertura 2025','Cobertura 2026'],
        [...matrix.values(),g].map(r=>[r.title,fmt(r.count),fmt(r.a.n),fmt(r.b.n),signed(r.delta),fmt(r.a.median),fmt(r.b.median),pct(r.a.coverage),pct(r.b.coverage)]))}
      ${note('A cobertura mede a parcela dos cadastros com chegadas. O volume é a soma das chegadas da sede. As comparações incluem todas as modalidades.')}</details>
      ${note('Mais provas e média maior sugerem expansão. Mais provas e média menor podem indicar fragmentação. Menos provas e média maior sugerem concentração. Queda nos dois indicadores pode apontar retração. São hipóteses a verificar com a cobertura e a composição do calendário.')}
      ${actions(file('movimentos','Nove grupos em CSV',[...headers,'Sedes com alta de volume','Com empate','Com queda'],
        ()=>[...matrix.values()].map(r=>[...values(r),...distribution(r.rows)])),jump('trend','sem','Ver sedes sem comparação'))}`;
  }
  function detail() {
    const r=model.matrix.get(place),{fmt,table,pct,signed}=ui;
    if (!r.count) return `<h3>${r.title}</h3><p>Nenhuma sede neste grupo. Selecione outra combinação.</p>`;
    const [up,equal,down]=distribution(r.rows);
    return `<h3>${r.title}</h3><strong>${signed(r.delta)}</strong>
      <p>Saldo de chegadas · ${fmt(r.count)} municípios</p>
      ${table('Indicadores do grupo',['Indicador','2025','2026'],[
        ['Provas com chegadas',fmt(r.a.races),fmt(r.b.races)],['Chegadas',fmt(r.a.n),fmt(r.b.n)],
        ['Mediana por prova',fmt(r.a.median),fmt(r.b.median)],['Cobertura',pct(r.a.coverage),pct(r.b.coverage)]])}
      <p>O volume subiu em <b>${fmt(up)}</b> sedes, ficou igual em <b>${fmt(equal)}</b> e caiu em <b>${fmt(down)}</b>.</p>
      ${actions(jump('trend',place,'Consultar este grupo'))}`;
  }

  function areaRows() {
    const {cities}=model;
    const group=(key,i)=>summarize([kinds[key],ui.sizes[i]].filter(Boolean).join(' · '),
      cities.filter(c=>(key==null||c.kind===key)&&(i==null||c.band===i)));
    const territories=i=>Object.keys(kinds).map(key=>group(key,i));
    return {types:[territories(),...ui.sizes.map((_,i)=>territories(i))],bands:ui.sizes.map((_,i)=>group(null,i))};
  }
  function reach(g) {
    const {a,b,rows}=g;
    const n=key=>rows.filter(c=>c[key].races).length;
    return [n('a'),n('b'),rows.filter(c=>c.trend).length,rows.filter(c=>c.status==='anterior'||c.status==='nova').length,
      rows.filter(c=>c.status==='saida').length,a.repeat,rows.filter(c=>c.b.repeat).length];
  }
  // Cada sede com chegadas tem peso um nas medianas locais, independentemente do volume.
  function localIndicators(group,year) {
    const active=group.rows.map(c=>c[year]).filter(s=>s.races);
    return [active.filter(s=>s.races===1).length,active.filter(s=>s.active===12).length,
      ...['active','share','recurrence','raceRate','volumeRate'].map(k=>median(active.map(s=>s[k])))];
  }
  const localCols=['Com uma prova','Com 12 meses ativos','Mediana de meses','Mediana da maior prova (%)',
    'Mediana da recorrência (%)','Mediana de provas por 100 mil','Mediana de chegadas por 100 mil'];
  function localExport(g) {
    return ['a','b'].flatMap(year=>localIndicators(g,year).map((x,i)=>i===3||i===4?asPct(x):x));
  }
  function territory() {
    const {table,fmt,pct,signed,note,sizes}=ui,{types,bands}=model.areas;
    const report=(caption,items)=>table(caption,['Grupo','Sedes 2025','Sedes 2026','Nos dois','Só 2026','Só 2025','Sedes com pares','Saldo'],
      items.map(g=>{const [a,b,both,first,last,,repeat]=reach(g);
        return [g.title,...[a,b,both,first,last,repeat].map(fmt),signed(g.delta)];}));
    const chosen=types[Number(band)+1];
    const max=Math.max(1,...chosen.map(g=>g.b.n));
    const active=model.cities.filter(c=>c.b.races);
    const typical=chosen.flatMap(g=>['a','b'].map((key,i)=>{
      const [single,full,months,share,repeat,races,n]=localIndicators(g,key);
      return [g.title,years[i],fmt(single),fmt(full),fmt(months),pct(share),pct(repeat),decimal(races),decimal(n)];
    }));
    return `<p class="tt-lead">Onde a atividade se repete? Há <b>${fmt(model.all[1].repeat)} pares de provas</b> com a mesma sede identificada nos dois anos,
      distribuídos por <b>${fmt(model.cities.filter(c=>c.b.repeat).length)} municípios</b>. Uma cidade pode ter chegadas nos dois anos com provas diferentes.</p>
      <div class="tt-toolbar">${options('area','Habitantes em julho de 2025',band,[['-1','Todas as faixas'],...sizes.entries()])}<span>Faixa aplicada ao gráfico e aos quadros por território</span></div>
      <figure class="mk-territories"><figcaption>Chegadas em 2026 <span>Por tipo de sede · todas as modalidades</span></figcaption>
        ${chosen.map((g,i)=>`<div class="mk-bar"><span>${Object.values(kinds)[i]}</span><strong>${fmt(g.b.n)}</strong>
          <i aria-hidden="true"><u style="width:${100*g.b.n/max}%"></u></i>
          <small>${fmt(g.b.races)} provas · ${pct(g.b.coverage)} de cobertura · ${pct(g.b.recurrence)} com par na mesma sede</small></div>`).join('')}</figure>
      ${report('Municípios com chegadas por território',chosen)}
      <details><summary>Comparar duração do calendário, concentração e recorrência por território</summary>
        ${table('Sedes com chegadas na faixa selecionada',['Território','Ano','Uma prova','12 meses ativos','Meses ativos','Maior prova','Recorrência','Provas / 100 mil','Chegadas / 100 mil'],typical)}
        ${note('As colunas “Uma prova” e “12 meses ativos” contam sedes. As cinco seguintes mostram medianas dos indicadores municipais. Cada sede com chegadas no ano pesa uma vez. O gráfico acima reúne todas as provas do grupo. A ficha municipal detalha os cálculos.')}</details>
      <p class="tt-read">No conjunto das faixas, <b>${fmt(active.filter(c=>c.b.races===1).length)} das ${fmt(active.length)}</b> sedes com chegadas em 2026 tiveram uma única prova com resultados elegíveis. Nelas, uma prova concentra todo o volume observado.</p>
      ${report('Todas as sedes identificadas · faixas de habitantes',bands)}
      ${note('A capital tem prioridade na classificação. O interior de região metropolitana (RM) ou região integrada de desenvolvimento (Ride) exclui as capitais. O saldo considera apenas chegadas com sede identificada. A cobertura usa os cadastros do grupo. A parcela com par usa as provas com chegadas de 2026.')}
      ${note('A sede indica onde a prova aconteceu. Visitantes e chegadas repetidas da mesma pessoa entram no volume. Para conhecer a residência dos participantes seria necessária outra fonte.')}
      ${actions(file('territorios','Territórios e faixas em CSV',[...headers,'Sedes 2025','Sedes 2026','Nos dois','Só 2026','Só 2025','Pares locais','Sedes com pares',...years.flatMap(y=>localCols.map(h=>h+' '+y))],
        ()=>[...types[0],...bands,...types.slice(1).flat()].map(g=>[...values(g),...reach(g),...localExport(g)])),
        '<a href="#mercados-4">Comparar uma sede →</a>')}${ui.sources}`;
  }

  const indicators=[
    ['count','Cadastros'],['collected','Com coleta'],['races','Provas com chegadas'],['coverage','Cobertura',true],
    ['n','Chegadas'],['mean','Média por prova'],['median','Mediana por prova'],['raceRate','Provas por 100 mil hab.'],
    ['volumeRate','Chegadas por 100 mil hab.'],['active','Meses ativos'],['share','Parcela da maior prova',true],
    ['repeat','Provas com par local'],['recurrence','Recorrência observada',true]
  ];
  const cityHeaders=['IBGE','Município','UF','Tipo de sede','RM ou Ride','População jul/2025','Faixa populacional','Presença','Provas e média','Saldo de chegadas'];
  const identity=c=>[c.chave,c.cidade,c.uf,kinds[c.kind],c.rm,c.pop,ui.sizes[c.band],presence[c.status],movements[c.trend]||'Sem comparação',c.delta];
  const fields=[...indicators.map(([,title,p])=>title+(p?' (%)':'')),...bins.map(x=>'Provas de '+x+' chegadas')];
  const rawStats=s=>[...indicators.map(([key,,p])=>p?asPct(s[key]):s[key]),...s.bins];
  const selectedHeaders=[...cityHeaders,...years.flatMap(y=>fields.map(h=>h+' '+y))];
  const exportCity=c=>[...identity(c),...rawStats(c.a),...rawStats(c.b)];
  const matching=c=>model.cities.filter(t=>t!==c&&t.band===c.band&&t.kind===c.kind);
  function reference(c) {
    const others=matching(c);
    const peers=['a','b'].map(key=>others.filter(t=>t[key].races).map(t=>t[key]));
    const rows=indicators.map(([key,title,p])=>[title,p,c.a[key],c.b[key],...peers.map(list=>median(list.map(s=>s[key])))]);
    return {peers,rows,others};
  }
  function record() {
    const {fmt,table,pct,note,signed,sizes,months}=ui,c=model.byId.get(selected);
    if (!c) return '<p>Sem município identificado nesta edição.</p>';
    const {a,b}=c,{rows,peers,others}=reference(c),[na,nb]=peers.map(v=>v.length);
    const local=model.cities.filter(t=>t.uf===c.uf).sort(alphabetical);
    const top=(s,i)=>s.top?`<p><b>${years[i]} · ${pct(s.share)}</b> · ${plain(s.top.nome)} (${fmt(s.top.n)} chegadas)</p>`:
      `<p>${years[i]} · Sem chegadas observadas.</p>`;
    const partial=!model.corte.endsWith('-31');
    return `<div class="tt-toolbar">${options('state','UF',c.uf,model.states.map(uf=>[uf,uf]))}
      ${options('city','Município',selected,local.map(t=>[t.chave,t.cidade]))}
      <a href="#mercados-5">Buscar por nome ou indicador →</a></div>
      <p class="tt-lead"><b>${plain(label(c))}</b> · ${fmt(c.pop)} habitantes · ${kinds[c.kind]}${c.rm?' · '+plain(c.rm):''}</p>
      <p>${presence[c.status]} · ${movements[c.trend]||'Sem base para comparar as médias'}</p>
      <div class="tt-metrics">${ui.metric(fmt(b.races),'Provas com chegadas em 2026')+ui.metric(fmt(b.n),'Chegadas em 2026')+
        ui.metric(signed(c.delta),'Saldo de chegadas')+ui.metric(pct(b.recurrence),'Provas de 2026 com par local')}</div>
      <p class="tt-read">Referência · ${sizes[c.band]} habitantes · ${kinds[c.kind]}</p>
      ${note(`Cada referência é a mediana de outras sedes brasileiras do mesmo tipo e faixa de população com chegadas no ano. São ${fmt(na)} em 2025 e ${fmt(nb)} em 2026. A cidade selecionada fica fora do cálculo. ${Math.min(na,nb)<5?'Há menos de cinco referências em pelo menos um ano. Leia com cautela. Sem outras sedes, a referência fica em branco.':''}`)}
      ${table('Atividade local e mediana das demais sedes',['Indicador','Local 2025','Local 2026','Ref. 2025','Ref. 2026'],
        rows.map(([name,p,...values])=>[name,...values.map(v=>format(v,p))]))}
      <div class="tt-split"><figure><figcaption>Chegadas por mês <span><i class="tt-dot"></i> 2025 <i class="tt-dot now"></i> 2026</span></figcaption>
        ${window.VisuaisAnual.months(months,a.monthly,b.monthly,partial,fmt)}
        ${partial?note('* Dezembro parcial nos dois anos.') : ''}
        <details><summary>Ver valores por mês</summary>${table('Data final cadastrada',['Mês','2025','2026'],months.map((m,i)=>[m,fmt(a.monthly[i]),fmt(b.monthly[i])]))}</details>
        </figure>
        <div>${table('Distribuição das provas por porte',['Chegadas por prova','2025','2026'],bins.map((name,i)=>[name,fmt(a.bins[i]),fmt(b.bins[i])]))}</div></div>
      <div class="tt-comparison"><h3>Quanto pesa a maior prova?</h3>${top(a,0)}${top(b,1)}</div>
      ${note('A parcela corresponde à maior prova dividida pelo volume local. Com uma só prova ela é 100%. Em caso de empate mostramos o menor ID. Mês ativo é o mês de encerramento de pelo menos uma prova com chegadas. A recorrência divide as provas pareadas na mesma sede pelas provas com chegadas do ano. Um evento sem par pode ter outra edição fora da janela ou sem vínculo confirmado.')}
      ${note('A população estimada pelo IBGE em 1º de julho de 2025 é fixa nos dois anos. As taxas por 100 mil habitantes medem a atividade sediada e incluem visitantes. Nenhum indicador isolado comprova saturação ou demanda reprimida. Um zero descreve a base observada. O traço indica cálculo sem denominador ou sem referência.')}
      ${actions(file('ficha','Ficha em CSV',[...cityHeaders,'Indicador','Local 2025','Local 2026','Ref. 2025','Ref. 2026','Sedes ref. 2025','Sedes ref. 2026'],
        ()=>[...rows,...bins.map((x,i)=>['Porte · '+x,false,a.bins[i],b.bins[i],null,null]),
          ...months.map((m,i)=>['Chegadas · '+m,false,a.monthly[i],b.monthly[i],null,null])]
          .map(([name,p,...v])=>[...identity(c),name+(p?' (%)':''),...v.map(x=>p?asPct(x):x),na,nb])),
        file('referencias','Sedes de referência em CSV',['IBGE da sede selecionada',...cityHeaders,'Ano',...fields],()=>others.flatMap(t=>[t.a,t.b].flatMap((s,i)=>s.races?[[c.chave,...identity(t),years[i],...rawStats(s)]]:[]))),
        file('provas','Provas da sede em CSV',raceCols,()=>raceRows(c)))}`;
  }

  function search() {
    const {normal}=ui,q=normal(filters.q);
    const compare={volume,alpha:alphabetical,gain:(a,b)=>b.delta-a.delta||volume(a,b),loss:(a,b)=>a.delta-b.delta||volume(a,b),
      intensity:(a,b)=>b.b.volumeRate-a.b.volumeRate||volume(a,b)};
    return model.cities.filter(c=>(!q||normal(c.cidade+' '+c.uf).includes(q)||c.chave.includes(q))&&
      (!filters.uf||filters.uf===c.uf)&&(!filters.band||Number(filters.band)===c.band)&&
      (!filters.kind||filters.kind===c.kind)&&(!filters.status||filters.status===c.status)&&
      (!filters.trend||(filters.trend==='sem'?!c.trend:filters.trend===c.trend))&&
      (!filters.change||c.trend&&String(Math.sign(c.delta))===filters.change)).sort(compare[filters.order]);
  }
  function list() {
    const rows=search(),pages=Math.ceil(rows.length/pageSize),{fmt,signed,pct}=ui;
    filters.page=Math.max(0,Math.min(pages-1,filters.page));
    const start=filters.page*pageSize;
    const controls=`<div class="tt-actions"><button type="button" data-mk-step="-1" ${start?'':'disabled'}>← Anterior</button>
      <span>Página ${filters.page+1} de ${pages}</span><button type="button" data-mk-step="1" ${filters.page+1<pages?'':'disabled'}>Próxima →</button></div>`;
    const items=rows.slice(start,start+pageSize).map(c=>`<article class="mk-row">
      <div><a href="#mercados-4" data-mk-id="${c.chave}">${plain(label(c))} →</a><small>${kinds[c.kind]} · ${fmt(c.pop)} habitantes</small>
        <small>${movements[c.trend]||presence[c.status]}</small></div>
      <div><small>Provas</small><b>${fmt(c.a.races)} → ${fmt(c.b.races)}</b></div>
      <div><small>Chegadas</small><b>${fmt(c.a.n)} → ${fmt(c.b.n)}</b></div>
      <div><small>Saldo</small><b>${signed(c.delta)}</b></div>
      <div><small>Cobertura em 2026</small><b>${pct(c.b.coverage)}</b></div></article>`).join('');
    return `<div class="tt-actions"><span role="status"><b>${fmt(rows.length)}</b> de ${fmt(model.cities.length)} municípios ·
      ${fmt(sum(rows,c=>c.b.n))} chegadas em 2026</span>
      ${rows.length?file('municipios','Toda a seleção em CSV',selectedHeaders,()=>rows.map(exportCity)):''}</div>
      ${pages>1?controls:''}<div class="mk-results">${items||'<p>Nenhum município nesta seleção. Altere ou limpe os filtros.</p>'}</div>`;
  }
  function finder() {
    const {sizes,fmt}=ui,select=(key,title,entries,first='Todos')=>options(key,title,filters[key],entries,first);
    return `<p class="tt-lead">Abra uma ficha para ver o calendário, o porte das provas e a comparação com outras sedes.
      A busca inclui <b>${fmt(model.cities.filter(c=>c.status==='nenhum').length)} municípios</b> com cadastro e sem chegadas nos dois anos.</p>
      <div class="tt-query"><label>Município ou código IBGE<input type="search" data-mk="q" placeholder="Buscar" value="${plain(filters.q)}"></label>
      ${select('uf','UF',model.states.map(u=>[u,u]),'Todas')}
      ${select('kind','Tipo de sede',Object.entries(kinds))}
      ${select('band','Habitantes',[...sizes.entries()],'Todas as faixas')}
      ${select('status','Com chegadas',Object.entries(presence))}
      ${select('trend','Provas e média',[...Object.entries(movements),['sem','Sem comparação']])}
      ${select('change','Volume nos dois anos',[['1','Aumentou'],['0','Empatou'],['-1','Diminuiu']])}
      ${select('order','Ordenar por',[['volume','Chegadas em 2026'],['alpha','Nome'],['gain','Maior saldo'],['loss','Menor saldo'],['intensity','Chegadas por 100 mil em 2026']],'')}</div>
      ${actions('<button type="button" data-mk-clear>Limpar filtros</button>')}
      ${ui.note('A variação de volume exige chegadas nos dois anos. Provas e chegadas aparecem na ordem 2025 → 2026. O CSV inclui todas as páginas da seleção, com os indicadores anuais e as cinco faixas de porte.')}
      <div data-mk-results>${list()}</div>`;
  }

  function redraw(id,draw,control) {
    const area=main.querySelector('#'+id+' [data-mk-panel]');
    const top=control?.getBoundingClientRect().top;
    area.innerHTML=draw();
    if (!control) return;
    const replacement=area.querySelector(control.dataset.mk?'[data-mk="'+control.dataset.mk+'"]':'[data-mk-clear]');
    if (replacement) {
      replacement.focus({preventScroll:true});
      window.scrollBy({top:replacement.getBoundingClientRect().top-top,behavior:'instant'});
    }
  }
  function updateResults() {
    main.querySelector('[data-mk-results]').innerHTML=list();
  }
  main.addEventListener('input',event=>{
    if (event.target.dataset.mk!=='q') return;
    filters.q=event.target.value;filters.page=0;updateResults();
  });
  main.addEventListener('change',event=>{
    const el=event.target,key=el.dataset.mk;
    if (!key||key==='q') return;
    if (key==='area') {
      band=el.value;
      redraw('mercados-3',territory,el);
    } else if (key==='state'||key==='city') {
      selected=key==='state'?model.cities.find(c=>c.uf===el.value).chave:el.value;
      redraw('mercados-4',record,el);
    } else {
      filters[key]=el.value;filters.page=0;updateResults();
    }
  });
  main.addEventListener('click',event=>{
    const el=event.target.closest('.mk-geo :is(button,a)');
    if (!el||event.ctrlKey||event.metaKey||event.shiftKey||event.altKey) return;
    const {mkFile,mkStep,mkCell,mkId,mkFilter,mkValue,mkClear}=el.dataset;
    if (mkFile) ui.csv('mercados-'+mkFile+'-'+model.edicao,files.get(mkFile)());
    if (mkCell) {
      place=mkCell;
      for (const node of main.querySelectorAll('[data-mk-cell]')) node.setAttribute('aria-pressed',node===el);
      main.querySelector('[data-mk-detail]').innerHTML=detail();
    }
    if (mkStep) {
      filters.page+=Number(mkStep);updateResults();
      const target=main.querySelector('[data-mk-step="'+mkStep+'"]:enabled')||main.querySelector('[data-mk-step]:enabled');
      target?.focus({preventScroll:true});
    }
    if (mkId) {selected=mkId;redraw('mercados-4',record);}
    if (mkFilter||mkClear!=null) {
      filters=defaults();
      if (mkFilter) filters[mkFilter]=mkValue;
      redraw('mercados-5',finder,mkFilter?null:el);
    }
  });

  window.MercadosAnual=function (context) {
    const {root,section,data,edicao,corte}=context,target=root.getElementById('geografia-9');
    if (!target||data.anual_publicacao?.edicao!==edicao||data.meta.corte!==corte) return;
    ui=context.ui;
    if (model?.payload!==data.territorio||model.edicao!==edicao||model.corte!==corte) {
      const next=prepare(context);
      const ref=data.meta.anual_r2.pares;
      if (next.all.some((s,i)=>{
        const y=ref.calendario[years[i]];
        return s.count!==y.cadastradas||s.collected!==y.com_coleta||s.races!==y.com_concluintes||s.n!==y.participacoes;
      })||context.pares.length!==ref.coorte_pareada.pares) return;
      model=next;
      model.payload=data.territorio;
      model.eventIndex=new Map(data.territorio.eventos.map(row=>[row[0],row[3]]));
      model.states=[...new Set(model.cities.map(c=>c.uf))].sort();
      model.matrix=new Map(Object.entries(movements).map(([key,title])=>[key,summarize(title,model.cities.filter(c=>c.trend===key))]));
      model.comparable=summarize('Sedes comparáveis',model.cities.filter(c=>c.trend));
      model.areas=areaRows();
      place=model.matrix.get('1:-1').count?'1:-1':[...model.matrix.keys()].find(k=>model.matrix.get(k).count)||'1:1';
      selected=model.cities[0]?.chave;
      filters=defaults();band='-1';
    }
    files.clear();
    const pages=[
      ['De onde vem o crescimento municipal?','Saldo por presença municipal',origin],
      ['Mais provas, mais chegadas?','Provas e média por município',trajectory],
      ['Onde as provas voltam a acontecer?','Recorrência e território',territory],
      ['Como a cidade se compara às semelhantes?','Ficha do mercado municipal',record],
      ['Explore os mercados municipais','Consulta de municípios',finder]
    ];
    const template=document.createElement('template');
    template.innerHTML=pages.map(([title,,draw],i)=>section(i?'mercados-'+(i+1):'mercados','04',title,'',
      `<div data-mk-panel>${draw()}</div>`)).join('');
    Array.from(template.content.children).forEach((node,i)=>{
      node.classList.add('tt-geo','mk-geo');
      node.dataset.label=pages[i][1];
    });
    target.after(template.content);
  };
})();
