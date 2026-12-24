(function () {
  'use strict';
  const years=[2023,2024,2025,2026],km=[5,10,21,42];
  const count=n=>Number.isSafeInteger(n)&&n>=0;
  const flag=n=>n===0||n===1;
  const day=s=>typeof s==='string'&&/^\d{4}-\d{2}-\d{2}$/.test(s)&&Number.isFinite(Date.parse(s))&&
    new Date(s).toISOString().slice(0,10)===s;
  const ratio=(n,d)=>n==null||!d?null:100*n/d;
  const change=(a,b)=>a&&b!=null?ratio(b-a,a):null;
  const difference=(a,b)=>a==null||b==null?null:b-a;
  const normalize=text=>text.normalize('NFD').toLowerCase().replace(/[^a-z0-9]/g,'');
  const methods={'':'Todos os vínculos',vinculo:'Vínculo cadastrado',nome:'Nome normalizado'};
  const trends={'':'Todas as trajetórias',alta:'Alta nos três intervalos',queda:'Queda nos três intervalos',
    igual:'Mesmo volume nos quatro anos',misto:'Demais trajetórias'};
  function trajectory(values) {
    const signs=values.slice(1).map((n,i)=>Math.sign(n-values[i]));
    return signs.every(v=>v===1)?'alta':signs.every(v=>v===-1)?'queda':signs.every(v=>!v)?'igual':'misto';
  }

  // 2025 e 2026 mantêm os eventos do mapa da edição. Apenas as distâncias
  // chegam à parte. Nos anos anteriores a sede usa a mesma referência do mapa.
  function prepare({data,eventos,pares,corte,ui}) {
    const geo=data.territorio,h=geo?.historico,g=data.panorama_crescimento,edition=data.anual_publicacao?.edicao;
    if (!h||!g||!edition||h.edicao!==edition||geo.edicao!==edition||g.edicao!==edition||
        !day(corte)||h.corte!==corte||geo.corte!==corte||data.meta?.corte!==corte||!day(h.apurado)||
        !g.pareamento||h.pareamento!==g.pareamento||h.pareamento!==data.meta.anual_r2?.pares_execucao||
        ![h.anteriores,h.recentes,h.painel,h.vinculados].every(Array.isArray)||h.recentes.length!==eventos.length) return null;
    const review=h.revisao||[];
    if (!Array.isArray(review)||review.some((r,i)=>!Array.isArray(r)||r.length!==5||r[0]!==years[i]||!r.every(count))) return null;
    const index=new Map(),recent=new Map(eventos.map(e=>[e.id,e]));
    function add(e,volumes) {
      const {id,ano,data:date,n,f,coleta,road}=e;
      const valid=volumes[4],dist=volumes.slice(0,4);
      if (!count(id)||!id||index.has(id)||!day(date)||Number(date.slice(0,4))!==ano||date.slice(5)>corte.slice(5)||
          !count(n)||!count(f)||f>n||(n&&!coleta)||!volumes.every(count)||valid>(road?n:0)||
          dist.reduce((s,v)=>s+v,0)>valid) return false;
      index.set(id,{...e,valid,dist});
      return true;
    }
    for (const line of h.anteriores) {
      if (!Array.isArray(line)||line.length!==14) return null;
      const [id,date,nome,uf,cidade,col,n,f,street,...volumes]=line;
      if (![date,nome,uf,cidade].every(x=>typeof x==='string')||!flag(col)||!flag(street)) return null;
      const ano=Number(date.slice(0,4)),place=ui.resolve(uf,cidade);
      if (![2023,2024].includes(ano)||!add({id,ano,data:date,nome,uf,cidade:place?.cidade||cidade,chave:place?.chave||'',
          coleta:!!col,n,f,road:!!street},volumes)) return null;
    }
    for (const line of h.recentes) {
      if (!Array.isArray(line)||line.length!==6) return null;
      const e=recent.get(line[0]);
      if (!e||![2025,2026].includes(e.ano)||!add(e,line.slice(1))) return null;
    }
    const used=new Set(),panel=[],linked=new Set(h.vinculados);
    const pairs=new Map(pares.map(([a,b])=>[a.id,b.id]));
    if (linked.size!==h.vinculados.length) return null;
    for (const ids of h.painel) {
      if (!Array.isArray(ids)||ids.length!==4) return null;
      const group=ids.map(id=>index.get(id)),last=group[3];
      if (!last||pairs.get(ids[2])!==last.id||group.some((e,i)=>!e?.n||used.has(e.id)||e.ano!==years[i]||e.uf!==last.uf||e.road!==last.road)) return null;
      ids.forEach(id=>used.add(id));
      const values=group.map(e=>e.n);
      const method=linked.delete(last.id)?'vinculo':'nome';
      panel.push({group,last,method,values,trend:trajectory(values),delta:last.n-values[0],
        search:normalize(group.map(e=>[e.nome,e.cidade,e.id].join(' ')).join(' '))});
    }
    if (linked.size) return null;
    return {edition,corte,asOf:h.apurado,map:h.pareamento,review,events:Array.from(index.values()),panel};
  }

  function summarize(rows) {
    const sets=years.map(year=>({year,registered:0,collected:0,races:0,n:0,f:0,road:0,valid:0,dist:[0,0,0,0],
      missing:0,cities:new Set(),large:0,sizes:[]}));
    for (const e of rows) {
      const v=sets[e.ano-years[0]];
      v.registered++;
      if (e.coleta) v.collected++;
      if (!e.n) continue;
      v.races++;
      v.n+=e.n;
      v.f+=e.f;
      if (e.road) v.road+=e.n;
      v.valid+=e.valid;
      e.dist.forEach((n,i)=>v.dist[i]+=n);
      if (e.chave) v.cities.add(e.chave);
      else v.missing++;
      if (e.n>=1000) v.large++;
      v.sizes.push(e.n);
    }
    return sets.map(({cities,sizes,...v})=>{
      sizes.sort((a,b)=>a-b);
      const j=sizes.length>>1;
      return {...v,cities:cities.size,median:sizes.length?(sizes[j]+sizes[(sizes.length-1)>>1])/2:null,
        mean:v.races?v.n/v.races:null,coverage:ratio(v.collected,v.registered),eligible:ratio(v.races,v.registered),
        female:ratio(v.f,v.n),shares:v.dist.map(n=>ratio(n,v.valid)),big:ratio(v.large,v.races)};
    });
  }
  const fits=(e,f)=>(!f.uf||e.uf===f.uf)&&(!f.scope||e.road);
  const selected=(r,f)=>fits(r.last,f)&&(!f.method||f.method===r.method);
  function series(model,f={}) {
    const base=summarize(model.events.filter(e=>fits(e,f)));
    const groups=model.panel.filter(r=>selected(r,f)),panel=summarize(groups.flatMap(r=>r.group));
    return {base,groups,panel};
  }
  function search(model,f={}) {
    const term=normalize(f.search||'');
    const list=model.panel.filter(r=>selected(r,f)&&(!f.trend||f.trend===r.trend)&&(!term||r.search.includes(term)));
    return list.sort((a,b)=>(f.sort==='nome'?0:f.sort==='saldo'?b.delta-a.delta:b.last.n-a.last.n)||
      a.last.nome.localeCompare(b.last.nome,'pt-BR')||a.last.id-b.last.id);
  }
  if (typeof module!=='undefined'&&module.exports) {
    module.exports={prepare,series,search,trajectory};
    return;
  }


  const main=document.getElementById('content');
  let ui,source,model,filters,downloads;
  const initial=()=>[{}, {}, {method:''}, {method:'',page:0,search:'',trend:'',sort:'volume'}].map(f=>({uf:'',scope:'',...f}));
  const fmt=n=>ui.fmt(n);
  const decimals=new Intl.NumberFormat('pt-BR',{minimumFractionDigits:2,maximumFractionDigits:2});
  const percent=v=>v==null?'—':decimals.format(v)+'%';
  const signed=(v,unit='%')=>v==null?'—':(v<0?'−':v>0?'+':'')+decimals.format(Math.abs(v))+unit;
  const span=v=>signed(v,' p.p.');
  const date=s=>s.split('-').reverse().join('/');
  const scope=f=>f.scope?'Rua':'Todas';
  const period=()=>`De 1º de janeiro a ${Number(model.corte.slice(-2))} de dezembro de cada ano, pela data de encerramento.`;
  const origin=year=>year<2025?'Acervo de '+date(model.asOf)+' · triagem de duplicidades, com casos em revisão':'Mapa anual consolidado e revisado';
  const sourceHeader=['Ano','Corte','UF','Modalidades','Fonte','Edição','Mapa'];
  const ref=(f,y)=>[y,y+model.corte.slice(4),f.uf||'Brasil',scope(f),origin(y),model.edition,model.map];
  const csv=(key,title,make,disabled=false)=>{
    downloads[key]=make;
    return `<button type="button" data-hx-csv="${key}" ${disabled?'disabled':''}>${title} · CSV ↓</button>`;
  };
  const choose=(f,key,title,options)=>`<label>${title}<select data-hx-key="${key}">${
    options.map(([k,label])=>ui.option(k,label,f[key])).join('')}</select></label>`;
  function controls(f,extra='') {
    return `<div class="tt-query hx-filters">${choose(f,'uf','Local da prova',[['','Brasil'],...ui.ufs.map(uf=>[uf,uf])])}
      ${choose(f,'scope','Modalidades',[['','Todas as modalidades'],['rua','Somente corrida de rua']])}${extra}</div>`;
  }
  const stats=items=>`<div class="tt-metrics" aria-live="polite">${items.map(([v,name])=>ui.metric(v,name)).join('')}</div>`;
  const table=(title,headers,rows)=>ui.table(title,['Ano',...headers],
    rows.map((row,i)=>[String(years[i]),...row]));
  // A posição dos anos é fixa. Um ano sem referência interrompe a trajetória.
  function timeline(title,sub,series,format,limit=0) {
    const paired=series.length>1;
    const max=limit||Math.max(paired?100:1,...series.flatMap(s=>s.values).filter(Number.isFinite));
    const x=i=>(i+.5)*100/years.length;
    const y=v=>100-100*v/max;
    const paths=series.map(({values,tone})=>{
      const segments=values.map((v,i)=>{
        const before=values[i-1];
        if (!Number.isFinite(before)||!Number.isFinite(v)) return '';
        const line=`M${x(i-1)} ${y(before)} L${x(i)} ${y(v)}`;
        const area=paired?'':`<path class="hx-area" d="${line} V100 H${x(i-1)} Z"/>`;
        return `${area}<path class="hx-line" d="${line}" vector-effect="non-scaling-stroke"/>`;
      }).join('');
      return `<g class="hx-${tone}">${segments}</g>`;
    }).join('');
    const points=series.map(({values,tone})=>values.map((v,i)=>Number.isFinite(v)?
      `<i class="hx-point hx-${tone}" style="left:${x(i)}%;top:${y(v)}%"></i>`:'').join('')).join('');
    const legend=paired?`<div class="hx-legend">${series.map(({name,tone})=>
      `<span class="hx-${tone}">${name}</span>`).join('')}</div>`:'';
    const guide=paired?100:limit===100?50:null;
    const values=years.map((year,i)=>`<div><span>${year}</span>${series.map(({values,tone,name})=>
      `<strong class="hx-${tone}">${paired?`<span class="hx-only">${name} </span>`:''}${format(values[i])}</strong>`).join('')}</div>`).join('');
    return `<figure class="hx-series${paired?' hx-paired':''}">
      <figcaption>${title}<span>${sub}</span></figcaption>${legend}
      <div class="hx-plot" aria-hidden="true">
        ${years.map((_,i)=>`<i class="hx-guide" style="left:${x(i)}%"></i>`).join('')}
        ${guide==null?'':`<div class="hx-level" style="top:${y(guide)}%"><span>${paired?guide:'50%'}</span></div>`}
        <svg viewBox="0 0 100 100" preserveAspectRatio="none" focusable="false">${paths}</svg>${points}
      </div>
      <div class="hx-years">${values}</div></figure>`;
  }
  const presence=(base,what='registered')=>{
    const absent=base.filter(v=>!v[what]).map(v=>v.year);
    return absent.length?ui.note(`Sem ${what==='registered'?'cadastros':'chegadas'} nesta seleção em ${absent.join(', ')}. O traço indica falta de referência para a comparação.`):'';
  };
  const field=(v,key)=>v.registered?v[key]:null;
  const changeAt=(rows,i,k)=>i?change(field(rows[i-1],k),field(rows[i],k)):null;

  function audit() {
    if (!model.review.length) return '';
    const total=col=>fmt(model.review.reduce((s,row)=>s+row[col],0));
    return ui.note(`No Brasil, em 2023 e 2024, contabilizamos uma única vez as fichas com cópia integral. Foram ${total(1)} cópias, com ${total(2)} chegadas. Ainda há ${total(3)} pares em revisão, com ${total(4)} coincidências parciais. Mantivemos esses registros nas bases anuais e fora do painel de quatro anos.`);
  }
  function overview() {
    const f=filters[0],{base}=series(model,f),first=base[0],last=base[3];
    const overviewCSV=()=>[[...sourceHeader,'Cadastros','Com coleta','% com coleta','Com chegadas','% com chegadas',
      'Chegadas','Variação anual em %','Média por prova com chegadas','Mediana','Municípios com chegadas',
      'Provas com chegadas sem sede identificada'],...base.map((v,i)=>[...ref(f,v.year),v.registered,
      ...[v.collected,v.coverage,v.races,v.eligible,v.n,changeAt(base,i,'n'),v.mean,v.median,v.cities,v.missing]
        .map(x=>v.registered?x:null)])];
    const growth=change(first.n,field(last,'n'));
    const intro=growth==null?'Compare o volume de chegadas e a cobertura de cada ano na seleção.':
      `De 2023 a 2026, as chegadas registradas passaram de <b>${fmt(first.n)}</b> para <b>${fmt(last.n)}</b> (${signed(growth)}).
      A parcela do calendário com alguma coleta passou de ${percent(first.coverage)} para ${percent(last.coverage)}.`;
    return `<p class="tt-lead" aria-live="polite">${intro}</p>
      ${controls(f)}
      ${ui.note(period()+' Consultamos o acervo de 2023 e 2024 em '+date(model.asOf)+' e verificamos possíveis duplicidades. Para 2025 e 2026, usamos o mapa revisado do estudo. A variação combina mudanças na participação, no cadastro e na coleta.')}
      ${presence(base)}
      <div class="tt-split">
        ${timeline('Chegadas registradas','Todas as conclusões elegíveis',[{values:base.map(v=>field(v,'n')),tone:'gold'}],fmt)}
        ${timeline('Cobertura da coleta','Provas com coleta ÷ cadastradas',[{values:base.map(v=>v.coverage),tone:'aqua'}],percent,100)}
      </div>
      ${table('Do cadastro à chegada',['Cadastradas','Com coleta','Com chegadas','% com chegadas','Chegadas','Variação anual','Municípios'],
        base.map((v,i)=>[fmt(v.registered),fmt(field(v,'collected')),fmt(field(v,'races')),percent(v.eligible),
          fmt(field(v,'n')),signed(changeAt(base,i,'n')),fmt(field(v,'cities'))]))}
      ${ui.note('Uma linha de resultado já conta como coleta, mesmo parcial. Para contar uma chegada, o resultado precisa estar homologado e marcado como concluído, com status final zero. Uma pessoa pode somar várias chegadas.')}
      ${audit()}
      <details><summary>Quais são os limites da série?</summary>
        ${model.review.length?`<p>Uma triagem por amostragem aponta provas no mesmo dia e UF para conferir. Comparamos número de peito, percurso, tempo, sexo e nome. Para tratar duas fichas como cópias integrais, cada chegada de uma precisa ter uma única correspondente na outra e vice-versa, sem conflito com outros pares. Correspondências parciais são indícios e não representam uma contagem de chegadas duplicadas confirmadas.</p>
        ${ui.table('Revisão do acervo · Brasil, todas as modalidades',['Ano','Cópias integrais','Chegadas nas cópias','Pares em revisão','Coincidências parciais'],
          model.review.map(([year,...values])=>[String(year),...values.map(fmt)]))}`:''}
        <p>Cada identificador de evento entra uma vez no calendário brasileiro. A consulta de 2023 e 2024 usa o cadastro ativo e os resultados disponíveis na data da apuração. Essa reconstrução pode mudar com revisões e não teve a mesma conferência editorial dos anos seguintes.</p>
        <p>Em 2025 e 2026, o mapa ${model.map} preserva a revisão da edição ${model.edition}. A cobertura mede a presença de resultados entre os cadastros conhecidos. O estudo não estima quantas provas ficaram de fora do calendário.</p>
        <p>Contamos cada município com chegadas uma vez por ano, mediante correspondência de nome e UF na mesma referência do IBGE. Uma prova sem sede identificada conserva suas chegadas no total.</p>
        ${table('Distribuição das provas com chegadas',['Média de chegadas','Mediana','Sem sede identificada'],
          base.map(v=>[fmt(v.mean),fmt(v.median),fmt(field(v,'missing'))]))}
      </details>
      <div class="tt-actions">${csv('serie','Série anual',overviewCSV)}
        <a href="#historico-2">Ver o perfil e as distâncias →</a><a href="#fontes">Consultar as fontes →</a></div>`;
  }
  const distanceHeader=km.flatMap(k=>[k+' km','% de '+k+' km na rua com distância válida']);
  const distValues=v=>v.dist.flatMap((n,i)=>[n,v.shares[i]]);
  function profile() {
    const f=filters[1],{base}=series(model,f),first=base[0],last=base[3];
    const profileCSV=()=>[[...sourceHeader,'Chegadas','Femininas','% feminino em todas as chegadas','Chegadas de rua',
      'Rua com distância válida',...distanceHeader,'Outras distâncias válidas de rua'],...base.map(v=>[...ref(f,v.year),
      ...[v.n,v.f,v.female,v.road,v.valid,...distValues(v),v.valid-v.dist.reduce((n,x)=>n+x,0)].map(x=>v.registered?x:null)])];
    const dist=v=>v.valid?v.shares.map(percent):km.map(()=>'—');
    const advances=base.slice(1).filter((v,i)=>v.female!=null&&base[i].female!=null&&v.female>base[i].female).length;
    const lead=base.every(v=>v.n)?`Entre 2023 e 2026, a participação feminina variou <b>${span(difference(first.female,last.female))}</b>.
      ${['Não houve alta em nenhum dos três intervalos anuais.','Houve alta em um dos três intervalos anuais.','Houve alta em dois dos três intervalos anuais.','A parcela aumentou nos três intervalos anuais.'][advances]}`:
      'Compare a participação feminina no conjunto selecionado e a distribuição das chegadas de rua por distância.';
    return `<p class="tt-lead" aria-live="polite">${lead}</p>
      ${controls(f)}
      ${ui.note(period()+' A participação feminina usa todas as chegadas da seleção. As distâncias usam apenas chegadas de rua com percurso válido, inclusive na opção de todas as modalidades.')}
      ${presence(base,'n')}
      <div class="tt-split">
        ${timeline('Participação feminina','Sobre todas as chegadas da seleção',[{values:base.map(v=>v.female),tone:'coral'}],percent,100)}
        ${timeline('Chegadas de 5 km','Sobre as de rua com distância válida',[{values:base.map(v=>v.shares[0]),tone:'gold'}],percent,100)}
      </div>
      ${table('Participação por distância de rua',['Base válida',...km.map(k=>k+' km'),'Demais'],
        base.map(v=>[fmt(field(v,'valid')),...dist(v),percent(ratio(v.valid-v.dist.reduce((n,x)=>n+x,0),v.valid))]))}
      ${stats(km.map((k,i)=>[span(difference(first.shares[i],last.shares[i])),k+' km · mudança de 2023 a 2026']))}
      ${ui.note('As variações em pontos percentuais (p.p.) usam as proporções antes do arredondamento. Usamos a parte inteira da distância em quilômetros. Assim, 21,1 km entram em 21 km e 42,195 km entram em 42 km. A distribuição também depende dos percursos oferecidos e da cobertura do acervo.')}
      <details><summary>Quantas chegadas há em cada grupo?</summary>
        ${table('Volumes observados',['Chegadas','Femininas','Rua','Rua válida',...km.map(k=>k+' km')],
          base.map(v=>[v.n,v.f,v.road,v.valid,...v.dist].map(n=>fmt(v.registered?n:null))))}
        <p>A diferença entre as duas colunas de rua corresponde aos percursos ausentes ou sem distância positiva. A participação feminina considera os registros classificados como femininos sobre o total, mesmo quando há chegadas sem classificação.</p>
      </details>
      <div class="tt-actions">${csv('perfil','Gênero e distâncias',profileCSV)}
        <a href="#historico-3">Comparar as mesmas provas →</a></div>`;
  }


  const methodField=f=>choose(f,'method','Como ligamos as edições',Object.entries(methods));
  const criteria=()=>`<details><summary>Como identificamos as mesmas provas?</summary>
    <p>Partimos das provas comparáveis de 2025 e 2026. Procuramos uma edição por ano na mesma sede e modalidade, com chegadas no período, datas a até 90 dias do aniversário e numeração de edição compatível quando disponível.</p>
    <p>O vínculo cadastrado exige o mesmo agrupamento de edições nos quatro anos. Um circuito por si só não identifica a prova. A alternativa usa o mesmo nome normalizado, com pelo menos três palavras e 15 caracteres, sem conflito de vínculos. Esses grupos são estimativas. Filtre por vínculo cadastrado para verificar quanto a conclusão depende do nome.</p>
  </details>`;
  const zeroPanel='Não há provas com quatro edições identificadas nesta seleção. A falta de resultados ou de um vínculo não comprova que uma prova deixou de acontecer.';
  const panelRow=(v,base)=>[v.races,v.n,v.mean,v.median,v.large,v.big,v.cities,v.f,v.female,v.valid,...distValues(v),
    ratio(v.races,base.races),ratio(v.n,base.n)];
  function paired() {
    const f=filters[2],{base,panel,groups}=series(model,f);
    const linked=groups.filter(r=>r.method==='vinculo').length;
    const panelCSV=()=>[[...sourceHeader,'Amostra','Método do painel','Com chegadas','Chegadas','Média','Mediana',
      'Provas com 1.000+','% de provas com 1.000+','Municípios','Femininas','% feminino','Rua com distância válida',
      ...distanceHeader,'% das provas com chegadas da base','% das chegadas da base','Variação anual em %','Índice de chegadas (2023 = 100)'],
      ...[base,panel].flatMap((rows,j)=>rows.map((v,i)=>[...ref(f,v.year),j?'Painel fixo':'Base anual',j?methods[f.method]:'',
        ...[...panelRow(v,base[i]),changeAt(rows,i,'n'),ratio(v.n,rows[0].n)].map(x=>v.registered?x:null)]))];
    const lead=`<p class="tt-lead">Ao manter as mesmas provas nos quatro anos, podemos observar o que mudou dentro delas. A base anual inclui também provas novas e aquelas sem uma série completa.</p>${controls(f,methodField(f))}${ui.note(period()+' O filtro de vínculo afeta somente o painel. A base anual mantém todas as provas da localidade e modalidade selecionadas.')}`;
    const actions=`<div class="tt-actions">${csv('painel','Base anual e painel',panelCSV)}
      <a href="#historico-4" data-hx-follow>Ver as provas desta seleção →</a></div>`;
    if (!groups.length) return lead+ui.note(zeroPanel)+criteria()+actions;
    let sensitivity='';
    if (linked&&linked<groups.length) {
      const rates=['vinculo','nome'].map(method=>{
        const subset=groups.filter(r=>r.method===method);
        const total=i=>subset.reduce((n,r)=>n+r.values[i],0);
        return signed(change(total(2),total(3)));
      });
      const byLink=groups.filter(r=>r.method==='vinculo'&&r.last.dist[3]>0).length;
      const byName=groups.filter(r=>r.method==='nome'&&r.last.dist[3]>0).length;
      const composition=byLink+byName?
        ` Em 2026, houve chegadas na faixa de 42 km em ${fmt(byLink)} das ${fmt(linked)} provas do primeiro grupo e em ${fmt(byName)} das ${fmt(groups.length-linked)} do segundo. A composição dos grupos também influencia a comparação.`:'';
      sensitivity=`<p class="tt-read">De 2025 a 2026, a variação de <b>${signed(change(panel[2].n,panel[3].n))}</b> no painel reúne dois grupos.
        Nas provas com vínculo cadastrado, as chegadas variaram <b>${rates[0]}</b>. Nas provas identificadas pelo nome, a variação foi de <b>${rates[1]}</b>.${composition}</p>`;
    }
    const baseIndex=base.map(v=>ratio(v.n,base[0].n)),panelIndex=panel.map(v=>ratio(v.n,panel[0].n));
    const compare=(name,key,format=fmt)=>[name,...years.map((_,i)=>format(base[i][key])+' / '+format(panel[i][key]))];
    const matrix=(title,rows)=>ui.table(title+' · base anual / painel',['Indicador',...years.map(String)],rows);
    return lead+`
      ${stats([[fmt(groups.length),'Provas acompanhadas'],[fmt(linked),'Por vínculo cadastrado'],
        [fmt(groups.length-linked),'Estimadas pelo nome'],[percent(ratio(panel[3].n,base[3].n)),'Das chegadas de 2026 no painel']])}
      <p class="tt-read">De 2023 a 2026, a variação das chegadas foi de <b>${signed(change(base[0].n,base[3].n))}</b> na base anual e
        <b>${signed(change(panel[0].n,panel[3].n))}</b> no painel. O painel cobre ${percent(ratio(panel[3].races,base[3].races))} das provas com chegadas de 2026.</p>
      ${timeline('Índice de chegadas','2023 = 100',[
        {name:'Base anual',values:baseIndex,tone:'gold'},
        {name:'Mesmas provas',values:panelIndex,tone:'aqua'}
      ],fmt)}
      ${table('Variação de um ano para o seguinte',['Chegadas na base','Variação','Chegadas no painel','Variação','% das chegadas no painel'],
        base.map((v,i)=>[fmt(v.n),signed(changeAt(base,i,'n')),fmt(panel[i].n),signed(changeAt(panel,i,'n')),percent(ratio(panel[i].n,v.n))]))}
      ${sensitivity}
      <div class="tt-comparison hx-selection"><h3>O que muda ao manter só as provas recorrentes?</h3>
        <p class="tt-read">Em 2026, a prova mediana teve <b>${fmt(base[3].median)} chegadas</b> na base anual e
          <b>${fmt(panel[3].median)}</b> no painel. A parcela das provas com pelo menos mil chegadas foi de ${percent(base[3].big)} e ${percent(panel[3].big)}, respectivamente.</p>
        ${ui.note('A seleção favorece provas recorrentes com coleta e identificação consistentes. Poucas provas grandes podem pesar muito. A diferença de crescimento entre os dois grupos não mede, sozinha, a entrada de novas provas.')}
      </div>
      <details><summary>Comparar a composição da base anual e do painel</summary>
      ${matrix('Composição da amostra',[compare('Provas com chegadas','races'),compare('Municípios','cities'),compare('Mediana de chegadas','median'),
        compare('Provas com 1.000+','big',percent),compare('Parcela feminina','female',percent)])}</details>
      <details><summary>Como a seleção afeta as distâncias?</summary>
        ${matrix('Participação nas chegadas de rua',[compare('Chegadas de rua com distância válida','valid'),
          ...km.map((k,j)=>[k+' km',...years.map((_,i)=>percent(base[i].shares[j])+' / '+percent(panel[i].shares[j]))])])}
        <p>Os percentuais de cada coluna usam o total de chegadas de rua com distância válida da respectiva amostra. O traço indica falta de base para calcular a proporção.</p>
      </details>
      ${criteria()}${actions}`;
  }

  const clean=s=>s.replace(/\s+/g,' ').trim();
  function races() {
    const f=filters[3],rows=search(model,f);
    const pageSize=10,last=Math.max(0,Math.ceil(rows.length/pageSize)-1);
    f.page=Math.max(0,Math.min(last,f.page));
    const slice=rows.slice(f.page*pageSize,(f.page+1)*pageSize);
    const racesCSV=()=>[[...sourceHeader,'ID do grupo (edição 2026)','Vínculo','Trajetória das chegadas','ID da prova',
      'Data de encerramento','Prova','Estado','Município','Código IBGE','Corrida de rua','Chegadas','Femininas','% feminino',
      'Rua com distância válida',...distanceHeader,'Saldo 2023 a 2026 do grupo'],
      ...rows.flatMap(r=>r.group.map(e=>[...ref(f,e.ano),r.last.id,methods[r.method],trends[r.trend],e.id,e.data,
        clean(e.nome),e.uf,clean(e.cidade),e.chave,e.road?'Sim':'Não',e.n,e.f,ratio(e.f,e.n),e.valid,
        ...e.dist.flatMap(n=>[n,ratio(n,e.valid)]),r.delta]))];
    const groupRow=r=>`<tr><th scope="row"><details><summary>${ui.esc(r.last.nome||'Prova '+r.last.id)}</summary>
      ${r.group.map(e=>`<span><b>${date(e.data)} · ID ${e.id}</b>${ui.esc(e.nome)}</span>`).join('')}
      </details><span>${ui.esc(r.last.cidade)} · ${ui.esc(r.last.uf)} · ${methods[r.method]}</span></th>
      ${r.values.map(v=>`<td>${fmt(v)}</td>`).join('')}<td>${ui.signed(r.delta)}</td>
      <td>${signed(change(r.values[0],r.last.n))}</td></tr>`;
    const result=`<div class="tt-scroll hx-races" tabindex="0" role="region" aria-label="Provas acompanhadas e chegadas anuais"><table>
      <caption>Chegadas por edição · saldo e variação de 2023 a 2026</caption>
      <thead><tr>${['Prova de 2026',...years,'Saldo','Variação'].map(v=>`<th scope="col">${v}</th>`).join('')}</tr></thead>
      <tbody>${slice.map(groupRow).join('')}</tbody></table></div>`;
    return `<p class="tt-read" aria-live="polite">${fmt(rows.length)} ${rows.length===1?'prova na seleção':'provas na seleção'}${
      rows.length?' · '+fmt(rows.filter(r=>r.trend==='alta').length)+' com alta nos três intervalos':''}</p>
      ${rows.length?result:ui.note(f.search||f.trend?'Nenhuma prova com esses filtros. Ajuste a busca ou a trajetória.':zeroPanel)}
      <div class="tt-actions">${last?`<button type="button" data-hx-turn="-1" ${!f.page?'disabled':''}>← Anterior</button>
        <span aria-live="polite">Página ${f.page+1} de ${last+1}</span><button type="button" data-hx-turn="1" ${f.page===last?'disabled':''}>Próxima →</button>`:''}
        ${csv('provas','Provas filtradas',racesCSV,!rows.length)}</div>`;
  }
  function directory() {
    const f=filters[3];
    return `<p class="tt-lead">Busque uma prova pelo nome usado em qualquer ano, pelo município ou pelo identificador. Abra o título na tabela para conferir as quatro datas e os nomes originais.</p>
      ${controls(f,methodField(f)+`<label>Nome, município ou ID<input type="search" data-hx-key="search" value="${ui.esc(f.search)}" placeholder="Buscar prova"></label>`+
        choose(f,'trend','Evolução das chegadas',Object.entries(trends))+
        choose(f,'sort','Ordenar por',[['volume','Mais chegadas em 2026'],['saldo','Maior saldo de chegadas'],['nome','Nome da prova']]))}
      ${ui.note(period()+' As ligações por nome são estimativas. A alta nos três intervalos exige mais chegadas em cada ano do que no ano anterior. O CSV inclui todas as páginas da seleção, com uma linha por edição de cada prova.')}
      <div data-hx-results>${races()}</div>${criteria()}`;
  }

  const pages=[
    ['O que mudou em quatro anos?','Série histórica de 2023 a 2026',overview],
    ['Quem corre e quais distâncias escolhe?','Gênero e distâncias em quatro anos',profile],
    ['Como evoluíram as mesmas provas?','Painel de quatro edições',paired],
    ['Quais provas acompanhamos?','Consulta das provas recorrentes',directory]
  ];
  function refresh(panel,el) {
    const i=Number(panel.dataset.hxPanel);
    if (i!==3) {
      const old=el.getBoundingClientRect().top;
      panel.innerHTML=pages[i][2]();
      const next=panel.querySelector('[data-hx-key="'+el.dataset.hxKey+'"]');
      next.focus({preventScroll:true});
      window.scrollBy({top:next.getBoundingClientRect().top-old,behavior:'instant'});
      return;
    }
    const results=panel.querySelector('[data-hx-results]');
    results.innerHTML=races();
    if (el.dataset.hxTurn) {
      const next=results.querySelector('[data-hx-turn="'+el.dataset.hxTurn+'"]:enabled')||results.querySelector('[data-hx-turn]:enabled');
      next?.focus({preventScroll:true});
      results.scrollIntoView({block:'start',behavior:'instant'});
    }
  }
  function apply(el) {
    const panel=el.closest('[data-hx-panel]'),f=filters[Number(panel.dataset.hxPanel)];
    f[el.dataset.hxKey]=el.value;
    if ('page' in f) f.page=0;
    refresh(panel,el);
  }
  main.addEventListener('input',event=>{
    if (event.target.matches('input[data-hx-key]')) apply(event.target);
  });
  main.addEventListener('change',event=>{
    if (event.target.matches('select[data-hx-key]')) apply(event.target);
  });
  main.addEventListener('click',event=>{
    const el=event.target.closest('[data-hx-csv],[data-hx-turn],[data-hx-follow]');
    if (!el) return;
    if (el.hasAttribute('data-hx-follow')) {
      filters[3]={...initial()[3],...filters[2]};
      main.querySelector('[data-hx-panel="3"]').innerHTML=directory();
    } else if (el.dataset.hxCsv) {
      const key=el.dataset.hxCsv;
      ui.csv('historico-'+key+'-'+model.edition,downloads[key]());
    } else {
      filters[3].page+=Number(el.dataset.hxTurn);
      refresh(el.closest('[data-hx-panel]'),el);
    }
  });
  window.HistoricoAnual=function(context) {
    const {root,section,data}=context;
    const target=root.getElementById('organizadores-4')||root.getElementById('comparador-3')||root.getElementById('panorama-7');
    if (!target) return;
    ui=context.ui;
    if (source!==data||model?.edition!==data.anual_publicacao?.edicao||model?.corte!==context.corte) {
      model=prepare(context);
      source=data;
      filters=initial();
      downloads={};
    }
    if (!model) return;
    const template=document.createElement('template');
    template.innerHTML=pages.map(([title,,render],i)=>section(i?'historico-'+(i+1):'historico','01',title,'',
      `<div data-hx-panel="${i}">${render()}</div>`)).join('');
    Array.from(template.content.children).forEach((el,i)=>{
      el.classList.add('tt-geo','hx-study');
      el.dataset.label=pages[i][1];
    });
    target.after(template.content);
  };
})();
