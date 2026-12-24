(function () {
  'use strict';
  const {escape:esc}=window.EstudoData;
  const main=document.getElementById('content');
  const labels=['Crescimento regional','Fichas das 27 UFs','Capitais e interior','Municípios com chegadas'];
  const states=new Map(window.MalhaBrasil.states.map(s=>[s.uf,s]));
  const ufs=[...states.keys()].sort();
  const regions=[...new Set(ufs.map(uf=>states.get(uf).region))];
  const months='Jan Fev Mar Abr Mai Jun Jul Ago Set Out Nov Dez'.split(' ');
  const ages=['Até 19 anos','20–29','30–39','40–49','50–59','60–69','70+','Sem faixa'];
  const distances=['Até 5 km','6 a 10 km','11 a 29 km','30 km ou mais','Fora do recorte de rua'];
  const sizes=['Até 50 mil','Mais de 50 a 100 mil','Mais de 100 a 500 mil','Mais de 500 mil'];
  const normal=v=>v.toLowerCase().normalize('NFD').replace(/[^a-z0-9]/g,'');
  const sum=(items,fn=x=>x)=>items.reduce((n,x)=>n+fn(x),0);
  const byN=(a,b)=>b.n-a.n;
  const ranked=values=>[...values].sort(byN);
  const ratio=(n,d)=>d?n/d:null;
  const growth=(a,b)=>ratio(b-a,a);
  const median=arr=>{
    if (!arr.length) return null;
    const x=[...arr].sort((a,b)=>a-b), i=x.length>>1;
    return (x.length%2?x[i]:(x[i]+x[i-1])/2);
  };
  const numeric=new Intl.NumberFormat('pt-BR',{maximumFractionDigits:1});
  const percent=new Intl.NumberFormat('pt-BR',{style:'percent',maximumFractionDigits:2});
  const fmt=n=>n==null?'—':numeric.format(n);
  const sign=n=>n>0?'+':n<0?'−':'';
  const signed=n=>n==null?'—':sign(n)+fmt(Math.abs(n));
  const pct=(n,d=1)=>n==null||!d?'—':percent.format(n/d);
  const change=n=>n==null?'—':sign(n)+pct(Math.abs(n));
  const rate=(a,b)=>change(growth(a,b));
  const source=new Map(), population=new Map(), denominators=new Map();
  for (const [id,uf,cidade,pop,capital,lat,lon,rm] of window.MunicipiosAnual) {
    const band=[50000,100000,500000].filter(limit=>pop>limit).length;
    source.set(uf+':'+normal(cidade),{chave:String(id),cidade,uf,pop,capital:!!capital,lat,lon,rm,band});
    population.set(uf,(population.get(uf)||0)+pop);
    denominators.set(uf,(denominators.get(uf)||0)+1);
  }
  const files=new Map();
  let model;
  const filters={uf:'SP',scope:'',panel:'Mercado',cityUf:'',status:'',size:'',search:'',page:0};
  const nameOf=uf=>uf?states.get(uf).name:'Brasil';
  const period=()=>model.corte.endsWith('12-31')?'Ano completo de 2025 e 2026':
    '1º de janeiro a '+Number(model.corte.slice(-2))+' de dezembro de 2025 e 2026';
  const table=(caption,headers,rows)=>`<div class="tt-scroll" tabindex="0" role="region" aria-label="${esc(caption)}"><table>
    <caption>${esc(caption)}</caption><thead><tr>${headers.map(c=>`<th scope="col">${esc(c)}</th>`).join('')}</tr></thead>
    <tbody>${rows.map(([label,...v])=>`<tr><th scope="row">${esc(label)}</th>${v.map(x=>`<td>${esc(x)}</td>`).join('')}</tr>`).join('')}</tbody></table></div>`;
  const option=(key,label,current)=>`<option value="${esc(key)}"${String(current)===String(key)?' selected':''}>${esc(label)}</option>`;
  const ufSelect=(key,all)=>`<label>${all?'Local':'Unidade da Federação'}<select data-tt="${key}">${all?option('','Brasil',filters[key]):''}${ufs.map(u=>option(u,u+' · '+nameOf(u),filters[key])).join('')}</select></label>`;
  const action=(id,text)=>`<button type="button" data-tt-file="${id}">${esc(text)} ↓</button>`;
  const note=text=>`<p class="tt-note">${text}</p>`;
  const metric=(num,label)=>`<div><strong>${esc(num)}</strong><span>${esc(label)}</span></div>`;
  function csv(name,rows) {
    const cell=v=>{
      let s=typeof v==='number'?String(Math.round(v*10000)/10000).replace('.',','):String(v??'');
      if (/^[+−]?[0-9]+(?:,[0-9]+)?%$/.test(s)) return '"'+s.replace(/^\+/,'').replace('−','-')+'"';
      if (typeof v!=='number' && /^\s*[=+@-]/.test(s)) s="'"+s;
      return '"'+s.replace(/"/g,'""')+'"';
    };
    const text=rows.map(row=>row.map(cell).join(';')).join('\r\n');
    const url=URL.createObjectURL(new Blob(['\uFEFF',text],{type:'text/csv;charset=utf-8'}));
    const link=document.createElement('a');
    link.download='anual-'+model.corte+'-'+name+'.csv';
    link.href=url;
    link.click();
    setTimeout(()=>URL.revokeObjectURL(url),2000);
  }

  function prepare(data) {
    const g=data.territorio;
    if (!g || g.edicao!==data.panorama_crescimento?.edicao || g.corte!==data.meta.corte) return null;
    if (model?.payload===g) return model;
    const places=g.locais.map(([uf,raw,...profiles])=>{
      const city=source.get(uf+':'+normal(raw));
      return {...(city||{uf,cidade:raw,chave:'',lat:null,lon:null}),profiles};
    });
    const ids=new Map(), cities=new Map();
    const eventos=g.eventos.map(([id,day,nome,idx,flag,n,f,street])=>{
      const location=places[idx];
      const {uf,cidade,chave,capital,lat,lon,rm,band}=location;
      const ano=Number(day.slice(0,4)), year=ano-2025;
      const e={id,ano,data:day,month:Number(day.slice(5,7))-1,nome,uf,cidade,chave,lat,lon,n,f,coleta:!!flag,
        road:!!street,capital,band,rm,year,location,region:states.get(uf)?.region};
      if (chave) {
        if (!cities.has(chave)) cities.set(chave,{...location,counts:[0,0],races:[0,0],volume:[0,0]});
        const c=cities.get(chave);
        c.counts[year]++;
        if (n) c.races[year]++;
        c.volume[year]+=n;
      }
      ids.set(id,e);
      return e;
    });
    const pares=data.panorama_crescimento.pares.map(({ids:[a,b]})=>[ids.get(a),ids.get(b)]);
    if (pares.some(([a,b])=>!a?.n||!b?.n||a.uf!==b.uf||a.ano!==2025||b.ano!==2026)) return null;
    const towns=[...cities.values()].filter(c=>c.races.some(Boolean));
    for (const c of towns) c.status=c.races.every(Boolean)?'Ambos':c.races[0]?'Só 2025':'Só 2026';
    towns.sort((a,b)=>b.volume[1]-a.volume[1]||b.volume[0]-a.volume[0]||a.cidade.localeCompare(b.cidade,'pt-BR'));
    return {eventos,pares,towns,corte:g.corte,payload:g};
  }

  // O perfil é somado por sede do cadastro original. Somá-lo apenas uma vez por
  // local e ano, mesmo que uma cidade tenha provas em meses diferentes.
  function stats(events) {
    const results=events.filter(e=>e.n);
    const n=sum(results,e=>e.n), f=sum(results,e=>e.f);
    const profile=Array(13).fill(0), places=new Set(), cities=new Map();
    const monthly=months.map(()=>({count:0,races:0,n:0}));
    for (const e of events) {
      const month=monthly[e.month];
      month.count++;
      if (!e.n) continue;
      month.races++;
      month.n+=e.n;
      if (!places.has(e.location)) {
        e.location.profiles[e.year].forEach((v,i)=>profile[i]+=v);
        places.add(e.location);
      }
      if (e.chave) {
        if (!cities.has(e.chave)) cities.set(e.chave,{n:0,cidade:e.cidade});
        cities.get(e.chave).n+=e.n;
      }
    }
    const top=ranked(results).slice(0,5), leaders=ranked(cities.values()).slice(0,5);
    return {n,f,profile,monthly,known:n-profile[7],top,leaders,cities:cities.size,races:results.length,
      mean:ratio(n,results.length),middle:median(results.map(e=>e.n)),count:events.length,
      collected:events.filter(e=>e.coleta).length,capital:sum(results,e=>e.capital?e.n:0),
      outside:sum(results,e=>e.chave&&!e.capital?e.n:0)};
  }
  function group(label,test) {
    const base=model.eventos.filter(test), pairs=model.pares.filter(([a])=>test(a));
    const [a,b]=[0,1].map(y=>stats(base.filter(e=>e.year===y)));
    const [x,y]=[0,1].map(i=>sum(pairs,p=>p[i].n));
    const diffs=pairs.map(([u,v])=>growth(u.n,v.n));
    return {label,a,b,x,y,delta:pairs.length?y-x:null,count:pairs.length,typical:median(diffs),
      up:diffs.filter(d=>d>0).length,down:diffs.filter(d=>d<0).length};
  }
  function calculate() {
    model.country=group('Brasil',()=>true);
    model.regions=regions.map(region=>group(region,e=>e.region===region)).sort((a,b)=>(b.delta||0)-(a.delta||0));
    model.states=new Map(ufs.map(uf=>[uf,group(uf,e=>e.uf===uf)]));
  }
  const growthHeader=['Território','Chegadas 2025','Chegadas 2026','Variação geral','Pares','2025 nos pares','2026 nos pares','Saldo','Variação nos pares','Mediana por prova','Altas','Quedas','Empates'];
  const growthRow=r=>[r.label,fmt(r.a.n),fmt(r.b.n),rate(r.a.n,r.b.n),fmt(r.count),...(
    r.count?[fmt(r.x),fmt(r.y),signed(r.delta),rate(r.x,r.y),change(r.typical),fmt(r.up),fmt(r.down),fmt(r.count-r.up-r.down)]:Array(8).fill('—'))];
  function regional() {
    const {country,regions,states}=model;
    const rows=[...regions,...states.values(),country];
    const peak=Math.max(1,...regions.map(r=>Math.abs(r.delta)));
    const winner=regions.find(r=>r.delta>0), loss=regions.findLast(r=>r.delta<0);
    files.set('regioes',()=>[growthHeader,...rows.map(r=>[r.label,r.a.n,r.b.n,rate(r.a.n,r.b.n),r.count,
      ...(r.count?[r.x,r.y,r.delta,rate(r.x,r.y),change(r.typical),r.up,r.down,r.count-r.up-r.down]:Array(8).fill(''))])]);
    return `<div class="tt-split"><div>
      <strong class="tt-punch">${signed(country.delta)}</strong>
      <p class="tt-lead">Saldo de chegadas nas <b>${fmt(country.count)} provas comparáveis</b>. ${winner?`O maior ganho em volume veio da região ${winner.label}, com ${fmt(winner.delta)} chegadas a mais.`:'Veja como o resultado se distribui pelas regiões.'}</p>
      ${loss?`<p>Na região ${loss.label}, o total variou <b>${rate(loss.x,loss.y)}</b>. A mediana por prova foi ${change(loss.typical)}. Cada prova tem o mesmo peso na mediana.</p>`:''}</div>
      <figure><figcaption>Saldo nas mesmas provas <span>2026 menos 2025</span></figcaption>
      ${regions.map(r=>`<div class="tt-delta"><span>${r.label} <small>${fmt(r.count)} pares</small></span><i aria-hidden="true"><u class="${r.delta<0?'left':''}" style="width:${50*Math.abs(r.delta)/peak}%"></u></i><strong>${signed(r.delta)}</strong></div>`).join('')}</figure></div>
      ${note(`${period()}. Os pares representam ${pct(country.y,country.b.n)} das chegadas de 2026. A cobertura varia entre regiões. Uma UF sem pares aparece sem taxa de comparação. Amostras pequenas são sensíveis a uma única prova.`)}
      <details><summary>Comparar as cinco regiões e as 27 UFs</summary>${table('Base completa e mesmas provas',growthHeader,rows.map(growthRow))}</details>
      <div class="tt-actions">${action('regioes','Baixar regiões e UFs em CSV')}<a href="#geografia-7">Explorar uma UF →</a></div>`;
  }
  const indicators=(uf,s)=>[
    ['Provas cadastradas',s.count],['Com coleta',s.collected],['Com chegadas',s.races],
    ['Cobertura de chegadas',pct(s.races,s.count)],['Chegadas',s.n],
    ['Média por prova com chegadas',s.mean],['Mediana por prova com chegadas',s.middle],
    ['Municípios com chegadas',s.cities],['Chegadas na capital',s.capital],['Chegadas no interior',s.outside],
    ['Sem município identificado',s.n-s.capital-s.outside],
    ['Parcela das cinco maiores provas',pct(sum(s.top,x=>x.n),s.n)],
    ['Parcela das cinco maiores sedes',pct(sum(s.leaders,x=>x.n),s.n)],
    ['Provas com chegadas por 100 mil hab.',ratio(s.races*100000,population.get(uf))],
    ['Chegadas por 100 mil hab.',ratio(s.n*100000,population.get(uf))],
    ['Chegadas femininas',s.f],['Participação feminina',pct(s.f,s.n)],['Cobertura de idade',pct(s.known,s.n)]
  ];
  const formatMetric=v=>typeof v==='string'?v:fmt(v);
  function stateRows(uf) {
    const {a,b,x,y,count}=model.states.get(uf);
    const row=(label,before,now)=>[label,before,now];
    const right=indicators(uf,b);
    return [...indicators(uf,a).map(([k,v],i)=>row(k,v,right[i][1])),
      row('Provas comparáveis',count,count),row('Chegadas nos pares',count?x:null,count?y:null),
      ...ages.concat(distances).map((k,i)=>row((i<8?'Idade · ':'Distância · ')+k,a.profile[i],b.profile[i])),
      ...months.flatMap((m,i)=>['count','races','n'].map((f,j)=>row(m+' · '+['cadastros','provas com chegadas','chegadas'][j],a.monthly[i][f],b.monthly[i][f]))),
      ...['top','leaders'].flatMap((field,i)=>Array.from({length:5},(_,j)=>{
        const title=(i?'Sede ':'Prova ')+(j+1), key=i?'cidade':'nome';
        return [row(title,a[field][j]?.[key],b[field][j]?.[key]),row(title+' · chegadas',a[field][j]?.n,b[field][j]?.n)];
      }).flat())];
  }
  function bars(title,items,value,legend='Chegadas em 2026') {
    const peak=Math.max(1,...items.map(value));
    return `<figure><figcaption>${esc(title)}<span>${esc(legend)}</span></figcaption>${items.map(x=>`<div class="tt-bar"><span>${esc(x.cidade||x.nome)}</span>
      <strong>${fmt(value(x))}</strong><i aria-hidden="true"><u style="width:${100*value(x)/peak}%"></u></i></div>`).join('')||'<p>Sem registros neste grupo.</p>'}</figure>`;
  }
  function timeline(r) {
    const partial=!model.corte.endsWith('-31');
    const top=Math.max(...r.b.monthly.map(m=>m.races));
    return `<figure><figcaption>Provas com chegadas <span><i class="tt-dot"></i> 2025 <i class="tt-dot now"></i> 2026</span></figcaption>
      ${window.VisuaisAnual.months(months,r.a.monthly.map(x=>x.races),r.b.monthly.map(x=>x.races),partial,fmt)}
      ${note((top?`Pico de 2026 em ${months.filter((m,i)=>r.b.monthly[i].races===top).join(', ')} com ${fmt(top)} provas.`:'')+(partial?' * Dezembro parcial nos dois anos.':''))}
      </figure>${table('Provas com chegadas e total de chegadas por mês',['Mês','Provas 2025','Provas 2026','Chegadas 2025','Chegadas 2026'],months.map((m,i)=>[m,...[r.a,r.b].map(t=>fmt(t.monthly[i].races)),...[r.a,r.b].map(t=>fmt(t.monthly[i].n))]))}`;
  }
  function profileTable(a,b,isAge) {
    const names=isAge?ages:distances;
    return table(isAge?'Idade · todas as chegadas':'Distância · todas as chegadas',
      [isAge?'Faixa':'Percurso','2025','% 2025','2026','% 2026'],names.map((label,i)=>{
        const v=isAge?i:i+8;
        return [label,...[a,b].flatMap(s=>[fmt(s.profile[v]),pct(s.profile[v],s.n)])];
      }));
  }
  const tabs=['Mercado','Perfil e distâncias','Calendário','Concentração'];
  function statePanel() {
    const {uf,panel}=filters, r=model.states.get(uf),{a,b,x,y,count}=r;
    const rows=stateRows(uf);
    files.set('ficha-'+uf,()=>[['UF','Indicador','2025','2026'],...rows.map(row=>[uf,...row])]);
    files.set('fichas-27-ufs',()=>[['UF','Indicador','2025','2026'],...ufs.flatMap(k=>stateRows(k).map(row=>[k,...row]))]);
    let content='';
    if (panel===tabs[0]) {
      content=`<div class="tt-split"><div>
        ${table('Volume, cobertura e porte',['Indicador','2025','2026'],rows.slice(0,11).map(row=>row.map(formatMetric)))}</div>
        <div>${bars('Maiores sedes',b.leaders,x=>x.n)}
        ${note(`A UF tem ${fmt(population.get(uf))} habitantes na estimativa do IBGE de julho de 2025. Em 2026, ${fmt(b.cities)} de ${fmt(denominators.get(uf))} sedes municipais registraram chegadas. As taxas indicam atividade no local da prova. Participantes podem vir de outras cidades.`)}
        ${table('Por 100 mil habitantes',['Indicador','2025','2026'],rows.slice(13,15).map(([label,...v])=>[label.split(' por 100')[0],...v.map(fmt)]))}
        </div></div>`;
    } else if (panel===tabs[1]) {
      content=`<div class="tt-split"><div>${table('Gênero e cobertura etária',['Indicador','2025','2026'],rows.slice(15,18).map(row=>row.map(formatMetric)))}
        ${profileTable(a,b,false)}</div>${profileTable(a,b,true)}</div>
        ${note('Os percentuais usam todas as chegadas da UF, inclusive as sem faixa etária. As faixas de distância agrupam provas de rua por quilômetro inteiro. Percursos sem distância válida e outras modalidades ficam na última linha. A cobertura etária pode variar entre anos.')}`;
    } else if (panel===tabs[2]) content=timeline(r);
    else content=`<div class="tt-split">${bars('Maiores provas',b.top,x=>x.n)}${bars('Maiores sedes',b.leaders,x=>x.n)}</div>
      ${table('Concentração de chegadas na UF',['Indicador','2025','2026'],rows.slice(11,13).map(row=>row.map(formatMetric)))}
      ${note('Ordenamos cada ano separadamente. O CSV inclui os nomes e volumes das cinco primeiras posições em cada ano.')}`;
    return `<div class="tt-toolbar">${ufSelect('uf',false)}<div><b>${esc(nameOf(uf))}</b> · ${states.get(uf).region} · ${period()}</div></div>
      <div class="tt-metrics">${metric(fmt(b.n),'Chegadas em 2026')+metric(rate(a.n,b.n),'Variação geral')+metric(pct(b.races,b.count),'Cadastros com chegadas')+metric(rate(x,y),count?(count===1?'Na única prova comparável':'Nas mesmas '+fmt(count)+' provas'):'Sem pares na UF')}</div>
      <p class="tt-read">${fmt(a.races)} provas com chegadas em 2025 e ${fmt(b.races)} em 2026. ${count?`Nos pares, as chegadas passaram de <b>${fmt(x)}</b> para <b>${fmt(y)}</b>, com saldo de ${signed(y-x)}. Esses pares reúnem ${pct(y,b.n)} das chegadas de 2026.`:'Não há provas com resultados comparáveis nos dois anos.'}</p>
      <div class="tt-tabs" role="group" aria-label="Indicadores da UF">${tabs.map((t,i)=>`<button type="button" data-tt-tab="${i}" aria-pressed="${panel===t}">${t}</button>`).join('')}</div>
      <div class="tt-panel">${content}</div>
      <div class="tt-actions">${action('ficha-'+uf,'Baixar ficha de '+uf+' em CSV')}${action('fichas-27-ufs','Baixar as 27 fichas em CSV')}</div>
      ${note(`Todas as modalidades. Os cadastros sem UF reconhecida ficam no Brasil (${fmt(model.country.a.count-sum([...model.states.values()],v=>v.a.count))} em 2025 e ${fmt(model.country.b.count-sum([...model.states.values()],v=>v.b.count))} em 2026). Cadastro e coleta não garantem realização ou resultados completos. A série usa a UF da edição consolidada. <a href="#geografia-9">Ver fontes municipais</a>.`)}`;
  }
  function interior() {
    const uf=filters.scope;
    const part=e=>!uf||e.uf===uf;
    const subset=(label,test)=>group(label,e=>part(e)&&test(e));
    const capital=subset('Capitais',e=>e.capital);
    const inner=subset('Interior',e=>e.chave&&!e.capital);
    const metro=subset('Interior · RM ou Ride',e=>e.chave&&!e.capital&&e.rm);
    const other=subset('Interior · demais',e=>e.chave&&!e.capital&&!e.rm);
    const pending=subset('Sem município',e=>!e.chave);
    const groups=[capital,inner,metro,other,pending];
    const total=uf?model.states.get(uf):model.country;
    const detail=['Sede','Ano','Cadastros','Com chegadas','Municípios','Chegadas','Média','Mediana','Femininas','% feminino','Com idade','Cobertura etária',...ages];
    const values=g=>[g.a,g.b].map((s,i)=>[g.label,2025+i,s.count,s.races,s.cities,s.n,s.mean,s.middle,s.f,pct(s.f,s.n),s.known,pct(s.known,s.n),...s.profile.slice(0,8)]);
    const id='interior-'+(uf||'BR');
    files.set(id,()=>[[...detail,'Pares','Chegadas nos pares'],...groups.flatMap(g=>values(g).map((row,i)=>[...row,g.count,g.count?(i?g.y:g.x):null]))]);
    const both=(g,label)=>`<div class="tt-comparison"><h3>${label}</h3>
      <strong>${signed(g.delta)}</strong><p>${g.count?`Saldo nas ${fmt(g.count)} provas comparáveis · ${rate(g.x,g.y)}`:'Sem provas comparáveis'}</p>
      <div class="tt-pair">${[g.a,g.b].map((s,i)=>`<div><span>${2025+i}</span><b>${fmt(s.n)}</b><span>${fmt(s.races)} provas</span></div>`).join('')}</div>
      <p>Em toda a base, a variação das chegadas foi ${rate(g.a.n,g.b.n)}.</p></div>`;
    return `<div class="tt-toolbar">${ufSelect('scope',true)}<span>${period()} · Todas as modalidades</span></div>
      <p class="tt-lead">Em 2026, o interior reuniu <b>${fmt(inner.b.n)} chegadas</b> (${pct(inner.b.n,total.b.n)} do total) em <b>${fmt(inner.b.cities)} municípios</b>. Em 2025, foram ${fmt(inner.a.n)} (${pct(inner.a.n,total.a.n)}) em ${fmt(inner.a.cities)} municípios.</p>
      <div class="tt-split">${both(capital,uf?'Capital':'Capitais')+both(inner,'Interior')}</div>
      ${note(`Aqui, o interior inclui todos os municípios identificados fora das capitais. O quadro anterior trata apenas das corridas de rua. Sem município identificado, ${fmt(pending.a.n)} chegadas em 2025 e ${fmt(pending.b.n)} em 2026 entram somente no total do recorte. O DF é tratado como Brasília.`)}
      ${table('Como se distribui o interior',['Local','Provas 2025','Provas 2026','Chegadas 2025','Chegadas 2026','Variação','Pares','Var. nos pares'],[metro,other,inner].map(g=>[g.label,fmt(g.a.races),fmt(g.b.races),fmt(g.a.n),fmt(g.b.n),rate(g.a.n,g.b.n),fmt(g.count),rate(g.x,g.y)]))}
      ${note('Provas com pelo menos uma chegada. A primeira linha reúne municípios de regiões metropolitanas (RM) e regiões integradas de desenvolvimento (Ride), exceto capitais. As duas primeiras linhas compõem o interior.')}
      <details><summary>Ver porte, participação feminina e idade</summary>${table('Perfil das chegadas e porte das provas',detail,groups.flatMap(values).map(row=>row.map((v,i)=>i===1?String(v):formatMetric)))}
      ${note('Média e mediana em chegadas por prova com resultado elegível. A idade só entra em uma faixa quando o intervalo conhecido cabe por inteiro nela. Compare a cobertura antes de interpretar mudanças.')}</details>
      <div class="tt-actions">${action(id,'Baixar capital e interior em CSV')}<a href="#geografia-9">Consultar os municípios →</a></div>`;
  }

  const limit=12;
  const sources=`<details><summary>Fontes e critérios municipais</summary>
    <p>Usamos a sede cadastrada, com correspondência única de nome e UF depois de padronizar acentos, espaços e pontuação. Mantemos sem classificação municipal os registros que não permitem esse vínculo. A UF segue o cadastro congelado, inclusive nos casos em revisão.</p>
    <p>Referências do IBGE para ambos os anos · <a target="_blank" rel="noopener" href="https://ftp.ibge.gov.br/Estimativas_de_Populacao/Estimativas_2025/POP2025_20260828.ods">População em julho de 2025 (ODS)</a>,
    <a target="_blank" rel="noopener" href="https://geoftp.ibge.gov.br/organizacao_do_territorio/estrutura_territorial/municipios_por_regioes_metropolitanas/Situacao_2020a2029/Composicao_RM_2025_v2.ods">composição das RM e Ride em 2025 (ODS)</a> e
    <a target="_blank" rel="noopener" href="https://www.ibge.gov.br/geociencias/organizacao-do-territorio/estrutura-territorial/27385-localidades">sedes municipais do Censo 2022</a>. As faixas populacionais são recortes deste estudo. A classificação metropolitana exclui colares, áreas de expansão e aglomerações urbanas listados separadamente.</p></details>`;
  function cityList() {
    const {cityUf,search,status,size}=filters;
    const q=normal(search);
    const rows=model.towns.filter(c=>(!cityUf||c.uf===cityUf)&&(!status||status===c.status)&&
      (!size||String(c.band)===size)&&(!q||normal(c.cidade).includes(q)));
    const pages=Math.max(1,Math.ceil(rows.length/limit));
    filters.page=Math.min(filters.page,pages-1);
    const start=filters.page*limit;
    files.set('municipios',()=>[['IBGE','Município','UF','População 2025','Capital','RM ou Ride','Com chegadas','Cadastros 2025','Cadastros 2026','Provas com chegadas 2025','Provas com chegadas 2026','Chegadas 2025','Chegadas 2026'],...rows.map(c=>[c.chave,c.cidade,c.uf,c.pop,c.capital?'Sim':'Não',c.rm,c.status,...c.counts,...c.races,...c.volume])]);
    return `<p role="status" class="tt-counter">${fmt(rows.length)} municípios · ${fmt(sum(rows,c=>c.volume[1]))} chegadas em 2026</p>
      ${rows.length?table('Municípios por volume de chegadas em 2026',['Município','Com chegadas','Pop. 2025','Provas 2025','Provas 2026','Chegadas 2025','Chegadas 2026'],rows.slice(start,start+limit).map(c=>[c.cidade+' · '+c.uf,c.status,...[c.pop,...c.races,...c.volume].map(fmt)])):'<p>Nenhum município para estes filtros.</p>'}
      <div class="tt-actions">${pages>1?`<button type="button" data-tt-page="-1" ${start?'':'disabled'}>← Anterior</button><span>${filters.page+1} de ${pages}</span>
        <button type="button" data-tt-page="1" ${filters.page+1===pages?'disabled':''}>Próxima →</button>`:''}
        ${rows.length?action('municipios','Baixar seleção em CSV'):''}</div>`;
  }
  function cities() {
    const t=model.towns, n=key=>t.filter(c=>c.status===key).length;
    const bands=sizes.map((label,i)=>{
      const cities=t.filter(c=>c.band===i);
      return [label,...[0,1].flatMap(y=>{
        const volume=sum(cities,c=>c.volume[y]);
        return [cities.filter(c=>c.volume[y]).length,volume,pct(volume,(y?model.country.b:model.country.a).n)];
      })];
    });
    const headers=['Habitantes em 2025','Sedes 2025','Chegadas 2025','% Brasil','Sedes 2026','Chegadas 2026','% Brasil'];
    files.set('porte-municipal',()=>[headers,...bands]);
    return `<p class="tt-lead">De <b>${fmt(model.country.a.cities)}</b> para <b>${fmt(model.country.b.cities)}</b> municípios com chegadas. Uma cidade pode aparecer pela primeira vez na comparação por melhora da coleta ou da identificação da sede.</p>
      <div class="tt-metrics">${metric(fmt(n('Ambos')),'Nos dois anos')+metric(fmt(n('Só 2026')),'Só em 2026')+metric(fmt(n('Só 2025')),'Só em 2025')+metric(signed(n('Só 2026')-n('Só 2025')),'Saldo de municípios')}</div>
      ${table('Concentração por tamanho do município · Brasil',headers,bands.map(row=>row.map(formatMetric)))}
      ${note('A parcela de cada faixa usa o total brasileiro, inclusive chegadas sem sede identificada. O número de provas abaixo considera somente eventos com chegadas. Um zero indica ausência de chegadas registradas na janela.')}
      <div class="tt-actions">${action('porte-municipal','Baixar faixas em CSV')}</div>${sources}
      <div class="tt-query">${ufSelect('cityUf',true)}<label>Com chegadas<select data-tt="status">${option('','Todos',filters.status)}${['Ambos','Só 2026','Só 2025'].map(x=>option(x,x,filters.status)).join('')}</select></label>
      <label>Habitantes<select data-tt="size">${option('','Todas as faixas',filters.size)}${sizes.map((x,i)=>option(i,x,filters.size)).join('')}</select></label>
      <label>Município<input type="search" value="${esc(filters.search)}" data-tt="search" placeholder="Buscar pelo nome"></label></div>
      <div data-tt-results>${cityList()}</div>`;
  }

  function update(el,draw,selector) {
    const section=el.closest('.tt-geo');
    const top=el.getBoundingClientRect().top;
    if (draw===cityList) section.querySelector('[data-tt-results]').innerHTML=draw();
    else section.querySelector('.page-content').innerHTML=draw();
    if (!selector) return;
    const dest=section.querySelector(selector)||section.querySelector('[data-tt-page]:enabled');
    if (dest) {
      dest.focus({preventScroll:true});
      window.scrollBy({top:dest.getBoundingClientRect().top-top,behavior:'instant'});
    }
  }
  main.addEventListener('click',event=>{
    const el=event.target.closest('.tt-geo button');
    if (!el) return;
    const {ttTab,ttFile,ttPage}=el.dataset;
    if (ttFile) csv(ttFile,files.get(ttFile)());
    if (ttTab) {
      filters.panel=tabs[ttTab];
      update(el,statePanel,`[data-tt-tab="${ttTab}"]`);
    }
    if (ttPage) {
      filters.page+=Number(ttPage);
      update(el,cityList,`[data-tt-page="${ttPage}"]:enabled`);
    }
  });
  main.addEventListener('change',event=>{
    const el=event.target.closest('.tt-geo select[data-tt]');
    if (!el) return;
    const key=el.dataset.tt;
    filters[key]=el.value;
    if (key==='scope'||key==='uf') update(el,key==='uf'?statePanel:interior,`[data-tt="${key}"]`);
    else {filters.page=0;update(el,cityList);}
  });
  main.addEventListener('input',e=>{
    if (e.target.matches('.tt-geo input[data-tt="search"]')) {
      filters.search=e.target.value;
      filters.page=0;
      update(e.target,cityList);
    }
  });
  window.TerritorioAnual={
    render(root,{data,section,get}) {
      const target=root.getElementById('geografia-5')||root.getElementById('geografia-4');
      const next=prepare(data);
      if (!target||!next) return;
      if (model!==next) {model=next;calculate();}
      files.clear();
      const template=document.createElement('template');
      const titles=['Onde cresceram as mesmas provas?','A corrida em cada UF','Quanto cresceu o interior?','Quais municípios aparecem nos dois anos?'];
      template.innerHTML=[regional,statePanel,interior,cities].map((draw,i)=>section('geografia-'+(6+i),'04',titles[i],'',draw())).join('');
      Array.from(template.content.children).forEach((page,i)=>{
        page.classList.add('tt-geo');
        page.dataset.label=labels[i];
      });
      target.after(template.content);
      window.QualidadeAnual?.prepare({root,data,get,eventos:model.eventos,pares:model.pares,corte:model.corte,
        ui:{esc,table,option,note,metric,csv,period,fmt,signed,ufs,pct}});
      window.MercadosAnual?.({root,section,data,eventos:model.eventos,pares:model.pares,corte:model.corte,
        edicao:model.payload.edicao,ui:{esc,table,option,note,metric,csv,ufs,sizes,months,sources,normal,period,fmt,signed,pct,rate}});
      window.ComparadorAnual?.({root,section,data,eventos:model.eventos,pares:model.pares,corte:model.corte,
        edicao:model.payload.edicao,ui:{esc,table,option,note,metric,csv,ufs,sizes,months,normal,period,fmt,signed,pct}});
      window.OrganizadoresAnual?.({root,section,data,eventos:model.eventos,pares:model.pares,corte:model.corte,
        ui:{esc,table,option,note,metric,csv,period,fmt,signed,ufs}});
      window.HistoricoAnual?.({root,section,data,eventos:model.eventos,pares:model.pares,corte:model.corte,
        ui:{esc,table,option,note,metric,csv,period,fmt,signed,ufs,normal,pct,rate,
          resolve:(uf,cidade)=>source.get(uf+':'+normal(cidade))}});
      window.PublicosAnual?.({root,section,data,eventos:model.eventos,pares:model.pares,corte:model.corte,
        ui:{esc,table,option,note,metric,csv,period,fmt,signed}});
      window.ConcorrenciaAnual?.({root,data,section,esc,ufs,csv,eventos:model.eventos,pares:model.pares,corte:model.corte,
        ui:{table,option,note,normal,period,fmt,signed,pct}});
    }
  };
})();
