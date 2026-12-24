(function () {
  'use strict';
  const main=document.getElementById('content');
  const {escape:esc}=window.EstudoData;
  const distances=[5,10,21],years=[2025,2026];
  const ages=['Até 19 anos','20–29','30–39','40–49','50–59','60–69','70+','Sem faixa'];
  const sex={F:'Feminino',M:'Masculino',X:'Sem classificação F/M'};
  const sizes=['1–99','100–499','500–999','1.000–4.999','5.000+'];
  const cohorts={
    dupla:['5 e 10 km',[5,10]],trio:['5, 10 e 21 km',distances],
    so5:['Somente 5 km',[5]],so10:['Somente 10 km',[10]],soDupla:['Somente 5 e 10 km',[5,10]],
    com5:['Com 5 km',[5]],com10:['Com 10 km',[10]],com21:['Com 21 km',[21]]
  };
  const changes={pp:'Alta nas duas',mm:'Queda nas duas',pm:'Alta nos 5 e queda nos 10',mp:'Queda nos 5 e alta nos 10',zero:'Estabilidade em ao menos uma'};
  const defaults={grupo:'dupla',regiao:'',uf:'',porte:'',movimento:'',listas:'',divisao:'regiao'};
  const filters={...defaults};
  let model,axis='genero',base='pares';
  const files=new Map();
  const integer=n=>Number.isSafeInteger(n)&&n>=0;
  const sum=(rows,get=v=>v)=>rows.reduce((n,r)=>n+get(r),0);
  const num=n=>n.toLocaleString('pt-BR');
  const dec=n=>n.toLocaleString('pt-BR',{minimumFractionDigits:2,maximumFractionDigits:2});
  const ratio=(n,d)=>d?100*n/d:null;
  const percent=v=>v==null?'—':dec(v)+'%';
  const change=([a,b])=>ratio(b-a,a);
  const sign=n=>n>0?'+':n<0?'−':'';
  const signed=n=>sign(n)+num(Math.abs(n));
  const rate=v=>v==null?'—':sign(v)+percent(Math.abs(v));
  const races=n=>num(n)+(n===1?' prova':' provas');
  const add=(rows,select)=>[0,1].map(i=>sum(rows,r=>select(r)[i]));
  const combine=(row,km)=>add(km,k=>row.v[k]);
  const volume=(rows,km)=>add(rows,r=>combine(r,km));
  const total=(rows)=>add(rows,r=>r.total);
  const has=(row,km)=>km.every(k=>row.v[k].every(v=>v>0));
  const direction=([a,b])=>b>a?'p':b<a?'m':'0';
  function included(r,group) {
    const k=cohorts[group][1];
    if (!has(r,k)) return false;
    // A restrição é sobre distâncias com chegadas, inclusive em outras faixas.
    return !group.startsWith('so') || combine(r,k).every((v,i)=>v===r.total[i]);
  }
  function makeRow(pair,regions) {
    const v={5:[0,0],10:[0,0],21:[0,0]},total=[0,0];
    for (const [distance,x,y] of pair.km) {
      const k=Math.floor(Number(distance));
      total[0]+=x; total[1]+=y;
      if (Object.hasOwn(v,k)) {v[k][0]+=x; v[k][1]+=y;}
    }
    const d=direction(v[5])+direction(v[10]);
    // O produto cruzado compara as fatias sem arredondar antes de classificar.
    const shift=Math.sign(v[5][1]*v[10][0]-v[5][0]*v[10][1]);
    return {...pair,v,total,shift,regiao:regions.get(pair.uf),porte:sizes[[100,500,1000,5000].filter(n=>total[0]>=n).length],
      movimento:d.includes('0')?'zero':d};
  }
  function prepare(data) {
    const g=data.panorama_crescimento,p=data.panorama_perfil,duo=p?.dupla;
    if (!duo || !g || p.edicao!==g.edicao || p.corte!==data.meta.corte || !Array.isArray(duo.linhas) ||
        (data.anual_publicacao && data.anual_publicacao.edicao!==g.edicao) ||
        (data.meta.anual_r2?.pares_execucao!=null && g.pareamento!==Number(data.meta.anual_r2.pares_execucao)) ||
        !integer(duo.pares) || !integer(duo.controle) || duo.controle>duo.pares) return null;
    if (model?.source===data) return model;
    const map=window.MalhaBrasil.states;
    const regions=new Map(map.map(s=>[s.uf,s.region]));
    const all=g.pares.filter(q=>q.tipo==='rua').map(r=>makeRow(r,regions));
    const both=all.filter(r=>included(r,'dupla')),three=both.filter(r=>included(r,'trio'));
    const byKm=distances.map((k,i)=>{
      const band=[1,3,5][i];
      const counts=group=>years.map(y=>sum(p.linhas.filter(r=>r[0]===group&&r[1]===y&&r[3]===band),r=>sum(r.slice(5))));
      const rows=all.filter(r=>has(r,[k]));
      return {k,rows,br:counts('brasil'),pairs:counts('pares'),matched:volume(rows,[k])};
    });
    if (both.length!==duo.pares || all.some(q=>!q.regiao) ||
        byKm.some(c=>volume(all,[c.k]).some((n,i)=>n!==c.pairs[i] || n>c.br[i]))) return null;
    for (const k of [5,10]) for (const [i,y] of years.entries()) {
      const count=group=>sum(duo.linhas.filter(r=>r[0]===group && r[1]===y && r[2]===k),r=>sum(r.slice(4)));
      if (count('pares')!==volume(both,[k])[i] || count('controle')>count('pares')) return null;
    }
    return {source:data,all,both,three,duo,byKm,map,cut:p.corte,id:g.edicao};
  }

  function download(key,label,header,rows) {
    files.set(key,{header,rows});
    return `<button class="pc-save" type="button" data-dx-csv="${key}"${rows.length?'':' disabled'}>${label} em CSV</button>`;
  }
  function save(key) {
    const file=files.get(key);
    if (!file?.rows.length) return;
    const cell=value=>{
      const raw=Number.isFinite(value)?String(+value.toFixed(4)).replace('.',','):String(value??'').replace(/^(?=\s*[=+@-])/,"'");
      return '"'+raw.replaceAll('"','""')+'"';
    };
    const content=[['Edição','Corte',...file.header],...file.rows.map(row=>[model.id,model.cut,...row])]
      .map(row=>row.map(cell).join(';')).join('\r\n');
    const a=document.createElement('a');
    a.href=URL.createObjectURL(new Blob(['\uFEFF',content],{type:'text/csv;charset=utf-8'}));
    a.download=`distancias-${key}-${model.id}-${model.cut}.csv`;
    a.click();
    setTimeout(()=>URL.revokeObjectURL(a.href),2000);
  }
  const cols=['2025','2026','Saldo','Variação (%)'];
  const values=v=>[...v,v[1]-v[0],change(v)];
  const show=v=>[num(v[0]),num(v[1]),signed(v[1]-v[0]),rate(change(v))];
  function table(label,heads,rows) {
    return `<div class="pc-scroll" tabindex="0" role="region" aria-label="${esc(label)}"><table>
      <caption>${esc(label)}</caption><thead><tr>${heads.map(h=>`<th scope="col">${esc(h)}</th>`).join('')}</tr></thead>
      <tbody>${rows.map(([h,...cells])=>`<tr><th scope="row">${esc(String(h))}</th>${cells.map(c=>`<td>${esc(String(c))}</td>`).join('')}</tr>`).join('')}</tbody>
      </table></div>`;
  }
  const detail=(label,content)=>`<details class="pc-details"><summary>${label}</summary>${content}</details>`;
  const note=content=>`<p class="pc-note">${content}</p>`;
  const noSample='<p class="pc-zero">Nenhuma prova atende a este recorte nos dois anos.</p>';
  const warn=n=>n>0&&n<10?note('Apenas '+races(n)+' neste recorte. Uma única prova pode determinar a variação do grupo.'):'';
  const totalLine=(name,v)=>`<div><span>${name}<small>${num(v[0])} → ${num(v[1])} chegadas</small></span>
    <b class="${v[1]<v[0]?'pc-neg':'pc-gold'}">${rate(change(v))}</b></div>`;
  function comparison(items) {
    const rows=items.map(c=>({k:c.k,n:c.rows.length,br:change(c.br),pair:change(c.matched)}));
    const values=rows.flatMap(r=>[r.br,r.pair]).filter(Number.isFinite);
    const limit=Math.max(1,Math.ceil(Math.max(...values.map(Math.abs))));
    const min=values.some(v=>v<0)?-limit:0;
    const max=min && !values.some(v=>v>0)?0:limit;
    const x=v=>100*(v-min)/(max-min)+'%';
    const tick=v=>sign(v)+num(Math.abs(v))+'%';
    // Sem base em 2025 não há taxa. Só os valores observados recebem um marcador.
    const points=(a,b)=>a==null && b==null?'':`<span class="pc-ruler" style="--a:${x(a??b)};--b:${x(b??a)}">
      <span class="pc-link${a!=null && b!=null && a>b?' pc-reverse':''}${a==null || b==null?' pc-single':''}">
        ${a==null?'':'<i class="pc-first"></i>'}${b==null?'':'<i class="pc-second"></i>'}
      </span></span>`;
    return `<table class="pc-pairplot dx-versus" style="--origin:${x(0)}" aria-label="Variação das chegadas por distância">
      <thead><tr><th scope="col">Distância</th>
        <th class="pc-rail" aria-hidden="true"><span class="pc-range"><span>${tick(min)}</span>${min<0&&max>0?'<span>0%</span>':''}<span>${tick(max)}</span></span></th>
        <th scope="col" class="pc-first">Brasil</th><th scope="col" class="pc-second">Mesmas provas</th>
      </tr></thead>
      <tbody>${rows.map(({k,n,br,pair})=>`<tr>
        <th scope="row">${go('com'+k,k+' km')}<small>${races(n)}</small></th>
        <td class="pc-rail" aria-hidden="true">${points(br,pair)}</td>
        <td class="pc-first">${rate(br)}</td><td class="pc-second">${rate(pair)}</td>
      </tr>`).join('')}</tbody>
      </table>
      ${values.length<rows.length*2?'<small>— Sem chegadas em 2025 para calcular a variação.</small>':''}`;
  }
  const go=(key,label,motion='')=>`<a href="#distancias-9" data-dx-go="${key}" data-dx-motion="${motion}">${label} →</a>`;
  const coverage='Usamos o quilômetro inteiro das chegadas de rua. Por exemplo, 5,5 km entra em 5 km e 21,1 km entra em 21 km. O percurso e a cobertura dos resultados podem mudar.';
  function overview() {
    const items=model.byKm;
    const divergent=items.find(r=>change(r.br)*change(r.matched)<0);
    const focus=divergent||items.find(c=>c.rows.length);
    if (!focus) return noSample;
    const rows=items.flatMap(c=>[
      [c.k+' km','Brasil',null,c.br],[c.k+' km','Distância nos dois anos',c.rows.length,c.matched]]);
    const heading=['Distância','Base','Pares',...cols];
    return `<div class="pc-grid">
      <div class="pc-copy"><strong class="pc-big">${rate(change(focus.matched))}</strong>
        <p>foi a variação dos <b>${focus.k} km</b> nas ${races(focus.rows.length)} com chegadas nessa distância em 2025 e 2026. No conjunto nacional, a variação foi de <b>${rate(change(focus.br))}</b>.</p>
        <p>${divergent?'O sinal se inverte quando acompanhamos a mesma distância nas mesmas provas.':'Ao acompanhar as mesmas provas, mantemos a distância na comparação.'} A base nacional também reflete mudanças na oferta e na coleta.</p></div>
      <figure class="pc-pairview"><figcaption>Variação das chegadas <span>2026 em relação a 2025</span></figcaption>
      ${comparison(items)}</figure></div>
      ${note(`Cada linha seleciona as provas com chegadas naquela distância em ambos os anos. Uma prova pode entrar em mais de uma linha. ${coverage} Período de 01/01 a ${model.cut.slice(-2)}/${model.cut.slice(5,7)} de cada ano.`)}
      ${detail('Chegadas e variação em cada base',table('Comparação por distância',heading,rows.map(([k,g,n,v])=>[k,g,n==null?'—':num(n),...show(v)])))}
      ${download('evolucao','Comparação',heading,rows.map(([k,g,n,v])=>[k,g,n,...values(v)]))}`;
  }

  const pp=n=>n==null?'—':sign(n)+dec(Math.abs(n))+' p.p.';
  const shares=(five,ten)=>five.map((v,i)=>ratio(v,v+ten[i]));
  const split=(rows,km)=>km.map(k=>[k+' km',volume(rows,[k])]);
  function grouped(rows,km) {
    const current=volume(rows,km),all=total(rows);
    return [...split(rows,km),['Soma das distâncias escolhidas',current],['Demais distâncias',all.map((v,i)=>v-current[i])],['Provas inteiras',all]];
  }
  const volumeTable=(title,rows)=>table(title,['Recorte',...cols],rows.map(([name,v])=>[name,...show(v)]));
  function two() {
    const list=model.both;
    if (!list.length) return noSample;
    const rows=grouped(list,[5,10]),[five,ten,both,rest,all]=rows.map(r=>r[1]);
    const gained=list.filter(r=>r.shift>0),lost=list.filter(r=>r.shift<0);
    const tied=list.length-gained.length-lost.length;
    const less=gained.filter(r=>r.v[5][1]<r.v[5][0]).length;
    const [s,t]=shares(five,ten);
    const cross=Object.entries(changes).map(([key,label])=>[key,label,list.filter(r=>r.movimento===key).length]);
    const csv=[
      ...rows.map(([name,v])=>[name,'Chegadas',...values(v),null]),
      ['Fatia dos 5 km','%',s,t,t-s,null,null],
      ...[['Fatia dos 5 km em alta',gained.length],['Fatia em queda',lost.length],['Fatia estável',tied],
        ['Fatia em alta com menos chegadas de 5 km',less],...cross.map(([,l,n])=>[l,n])].map(([l,n])=>[l,'Provas',null,null,null,null,n])
    ];
    return `<div class="pc-grid"><div class="pc-copy">
      <strong class="pc-big">${percent(ratio(gained.length,list.length))}</strong>
      <p>das ${races(list.length)} com as duas distâncias em ambos os anos ganharam participação nos 5 km. Foram <b>${races(gained.length)} em alta</b> e ${races(lost.length)} em queda. ${tied?'A fatia se manteve em '+races(tied)+'.':'Não houve empates.'}</p>
      <p>Somando as chegadas de 5 e 10 km, a parcela dos 5 km passou de <b>${percent(s)} para ${percent(t)}</b>. ${less?`Em ${races(less)}, essa parcela cresceu mesmo com menos chegadas nos 5 km.`:''}</p></div>
      <figure><figcaption>Variação em volume <span>Chegadas em 2026 frente a 2025</span></figcaption>
      <div class="dx-cross">${cross.map(([key,label,n])=>`<a href="#distancias-9" data-dx-go="dupla" data-dx-motion="${key}"><strong>${num(n)}</strong><span>${label} →</span></a>`).join('')}</div></figure></div>
      <p class="dx-call">Os 5 km variaram <b>${rate(change(five))}</b> e os 10 km, <b>${rate(change(ten))}</b>. Saldo de <b>${signed(both[1]-both[0])}</b> chegadas nos 5 e 10 km juntos (${rate(change(both))}). Os demais percursos somam ${signed(rest[1]-rest[0])}. Com todas as distâncias, o saldo das mesmas provas é de <b>${signed(all[1]-all[0])}</b> (${rate(change(all))}).</p>
      ${note('Cada prova conta uma vez no quadro de variações. A fatia calculada sobre o total de chegadas dá mais peso às provas maiores. Os resultados não permitem acompanhar trocas individuais de percurso.')}
      ${detail('Ver o volume de cada distância',volumeTable('Chegadas nas provas com 5 e 10 km',rows))}
      ${download('dupla','Volumes e movimentos',['Indicador','Unidade','2025','2026','Saldo ou pontos percentuais','Variação (%)','Provas'],csv)}${warn(list.length)}`;
  }
  function three() {
    const list=model.three;
    if (!list.length) return noSample;
    const rows=grouped(list,distances);
    const vs=rows.slice(0,3),joint=rows[3][1],medium=vs[2][1];
    const fractions=medium.map((v,i)=>ratio(v,joint[i]));
    const stable=list.filter(r=>r.km.every(([,a,b])=>a>0&&b>0));
    const same=volume(stable,[21]);
    return `<div class="pc-grid"><div class="pc-copy">
       <strong class="pc-big">${rate(change(medium))}</strong>
       <p>foi a variação dos <b>21 km</b> nas ${races(list.length)} com chegadas de 5, 10 e 21 km nos dois anos. A participação dos 21 km na soma das três distâncias passou de <b>${percent(fractions[0])} para ${percent(fractions[1])}</b>.</p>
       <p>Nos três percursos juntos, o saldo foi de ${signed(joint[1]-joint[0])} chegadas. ${go('trio','Consultar as provas')}</p></div>
       <figure><figcaption>O mesmo grupo de eventos <span>Chegadas de 2025 → 2026</span></figcaption>
       <div class="pc-ledger">${vs.map(([k,v])=>totalLine(k,v)).join('')}${totalLine('As três distâncias',joint)}</div></figure></div>
       ${note(`As provas também podem ter outros percursos. ${stable.length?`Em ${races(stable.length)} o conjunto completo de distâncias registradas permaneceu idêntico, inclusive nas casas decimais. Nesse grupo, os 21 km variaram ${rate(change(same))}.`:''} Uma chegada entre 21 km e menos de 22 km entra nos 21 km, independentemente da certificação da distância.`)}
       ${detail('Ver os saldos e demais percursos',volumeTable('Chegadas nas provas com 5, 10 e 21 km',rows))}
       ${download('trio','Três distâncias',['Recorte','Provas',...cols],[...rows.map(([label,v])=>[label,list.length,...values(v)]),
         ['21 km com conjunto idêntico',stable.length,...values(same)]])}${warn(list.length)}`;
  }

  function select(field,label,selected,items) {
    return `<label>${label}<select data-dx="${field}">${items.map(([k,v])=>`<option value="${esc(k)}"${k===selected?' selected':''}>${esc(v)}</option>`).join('')}</select></label>`;
  }
  const pairsOf=items=>items.map(v=>[v,v]);
  function profiles() {
    const d=model.duo;
    const rows=d.linhas.filter(r=>r[0]===base);
    if (!d[base]) return noSample;
    function count(k,y,gender,age) {
      return sum(rows.filter(r=>r[1]===y && r[2]===k && (!gender || r[3]===gender)),
        r=>age==null?sum(r.slice(4)):r[4+age]);
    }
    const labels=axis==='genero'?Object.entries(sex):ages.map((name,i)=>[i,name]);
    const valuesByGroup=labels.map(([key,name])=>{
      const [five,ten]=[5,10].map(k=>years.map(y=>axis==='genero'?count(k,y,key):count(k,y,null,key)));
      const [s,t]=shares(five,ten);
      return {name,five,ten,s,t,delta:s==null||t==null?null:t-s};
    });
    const known=years.map(y=>{
      const n=count(5,y)+count(10,y),missing=count(5,y,null,7)+count(10,y,null,7);
      return percent(ratio(n-missing,n));
    });
    const header=[axis==='genero'?'Gênero':'Faixa','5 km em 2025','5 km em 2026','10 km em 2025','10 km em 2026','Fatia de 5 km em 2025 (%)','Fatia de 5 km em 2026 (%)','Mudança (p.p.)'];
    return `<div class="dx-profile"><figure>
      <figcaption>Variação das chegadas <span>${races(d[base])} · 2026 frente a 2025</span></figcaption>
      <div class="dx-prof-row dx-legend"><span>${header[0]}</span><span>5 km</span><span>10 km</span><span>Fatia dos 5 km</span></div>
      ${valuesByGroup.map(({name,five,ten,s,t,delta})=>`<div class="dx-prof-row"><span>${name}</span>
        ${[five,ten].map(v=>`<span class="${v[1]<v[0]?'pc-neg':'pc-gold'}">${rate(change(v))}<small>${num(v[0])} → ${num(v[1])}</small></span>`).join('')}
        <span>${pp(delta)}<small>${percent(s)} → ${percent(t)}</small></span></div>`).join('')}</figure>
       <div class="pc-copy"><p><b>${known[0]} → ${known[1]}</b></p>
       <p>das chegadas de 5 e 10 km têm faixa etária identificada, de 2025 para 2026.</p>
       ${note(base==='pares'?`A cobertura pode mudar o perfil. Para comparar idades, consulte as ${races(d.controle)} com idade identificada em todas as chegadas de ambas as edições.`:'O controle exige faixa etária identificada em todos os percursos das duas edições. O grupo tem composição própria e pode diferir das demais provas.')}
       </div></div>
       ${note('Em cada linha, a fatia é a parcela de chegadas dos 5 km sobre a soma dos 5 e 10 km do grupo. A diferença é medida em pontos percentuais. Traços indicam ausência de base para calcular o percentual.')}
       ${download('perfil','Perfil selecionado',['Base','Provas',...header,'Variação dos 5 km (%)','Variação dos 10 km (%)'],valuesByGroup.map(r=>[base==='pares'?'Dupla':'Idade completa',d[base],r.name,...r.five,...r.ten,r.s,r.t,r.delta,change(r.five),change(r.ten)]))}${warn(d[base])}`;
  }
  function profilePage() {
    return `<div class="pc-filters dx-filters">
      ${select('axis','Detalhar por',axis,[['genero','Gênero'],['idade','Faixa etária']])}
      ${select('base','Provas com 5 e 10 km',base,[['pares','Todas as comparáveis da dupla'],['controle','Faixa etária completa nos dois anos']])}
    </div><div data-dx-profile aria-live="polite">${profiles()}</div>`;
  }

  const breakdowns={regiao:'Região',uf:'UF',porte:'Porte em 2025'};
  const order=(a,b)=>a.localeCompare(b,'pt-BR');
  const volumesByKm=km=>km.flatMap(k=>[k+' km 2025',k+' km 2026',k+' km (%)']);
  const kmCells=(rows,km,csv=false)=>km.flatMap(k=>{
    const v=volume(rows,[k]);
    return csv?[...v,change(v)]:[...v.map(num),rate(change(v))];
  });
  function explorer() {
    const {grupo,regiao,uf,porte,movimento,listas,divisao}=filters;
    const [name,km]=cohorts[grupo];
    const states=model.map.filter(s=>!regiao||s.region===regiao).map(s=>s.uf).sort();
    const regions=[...new Set(model.map.map(s=>s.region))].sort(order);
    const list=model.all.filter(r=>included(r,grupo) && (!regiao||r.regiao===regiao) && (!uf||r.uf===uf)
      && (!porte||r.porte===porte) && (!movimento||r.movimento===movimento) && (!listas||r[listas]));
    const fields=`<div class="pc-filters dx-filters dx-search">
      ${select('grupo','Distâncias nos dois anos',grupo,Object.entries(cohorts).map(([k,v])=>[k,v[0]]))}
      ${select('regiao','Região',regiao,[['','Todas'],...pairsOf(regions)])}
      ${select('uf','UF',uf,[['','Todas'],...pairsOf(states)])}
      ${select('porte','Porte em 2025',porte,[['','Todos'],...pairsOf(sizes)])}
      ${km.length>1?select('movimento','Volume de 5 e 10 km',movimento,[['','Todos os movimentos'],...Object.entries(changes)]):''}
      ${select('listas','Qualidade do par',listas,[['','Todos os pares'],['completas','Listas completas'],['vinculo','Vínculo direto']])}
      ${select('divisao','Agrupar por',divisao,Object.entries(breakdowns))}
      <button type="button" data-dx-clear>Limpar filtros</button></div>`;
    const help=note('“Somente” exige que não haja chegadas em outras distâncias nos dois anos. Os demais grupos admitem outros percursos. O porte usa todas as chegadas da prova em 2025. Uma prova pode integrar vários grupos. A variação usa os volumes somados.'+(km.length>1?' A última coluna do quadro agrupado mostra a mudança da participação dos 5 km na soma de 5 e 10 km, em pontos percentuais.':''));
    if (!list.length) return fields+noSample+help;
    const selected=volume(list,km),whole=total(list);
    const groups=new Map();
    for (const r of list) {
      const key=r[divisao];
      if (!groups.has(key)) groups.set(key,[]);
      groups.get(key).push(r);
    }
    const keys=[...groups.keys()].sort((a,b)=>divisao==='porte'?sizes.indexOf(a)-sizes.indexOf(b):order(a,b));
    const compare=[...keys.map(k=>[k,groups.get(k)]),['Total',list]];
    const complete=list.filter(r=>r.completas).length;
    const focus=`<div class="pc-summary" aria-live="polite">
      <span><b>${races(list.length)}</b> · ${name}</span>
      <span>Distâncias selecionadas <b>${num(selected[0])} → ${num(selected[1])} (${rate(change(selected))})</b></span>
      <span>Provas inteiras <b>${rate(change(whole))}</b></span>
      <span>Listas completas nos dois anos <b>${num(complete)} de ${num(list.length)}</b></span></div>`;
    const shareHead=km.length>1?['Fatia de 5 km na dupla (p.p.)']:[];
    const delta=(rows,csv=false)=>{
      if (!shareHead.length) return [];
      const [a,b]=shares(volume(rows,[5]),volume(rows,[10]));
      return [csv?b-a:pp(b-a)];
    };
    const header=[breakdowns[divisao],'Provas',...km.map(k=>k+' km'),'Seleção','Prova inteira',...shareHead];
    const body=compare.map(([key,rows])=>[key,num(rows.length),...km.map(k=>rate(change(volume(rows,[k])))),
      rate(change(volume(rows,km))),rate(change(total(rows))),...delta(rows)]);
    const context=['Seleção','Região filtrada','UF filtrada','Porte filtrado','Movimento','Critério'];
    const criteria=[name,regiao,uf,porte,changes[movimento],listas];
    const totals=['Seleção','Prova inteira'].flatMap(label=>cols.map(col=>label+' · '+col));
    const general=download('grupos','Grupos',[...context,breakdowns[divisao],'Provas',...volumesByKm(km),...totals,...shareHead],
      compare.map(([key,rows])=>[...criteria,key,rows.length,...kmCells(rows,km,true),...values(volume(rows,km)),...values(total(rows)),...delta(rows,true)]));
    const events=download('provas','Provas',[...context,'ID 2025','ID 2026','Prova 2025','Prova 2026','Cidade','UF','Região','Porte 2025','Listas completas','Vínculo direto',...volumesByKm(km),...totals],
      list.map(r=>[...criteria,...r.ids,...r.nomes,r.cidade,r.uf,r.regiao,r.porte,r.completas?'Sim':'Não',r.vinculo?'Sim':'Não',
        ...kmCells([r],km,true),...values(combine(r,km)),...values(r.total)]));
    const preview=list.map(r=>[r.nomes[1],r.cidade+' / '+r.uf,r.porte,...kmCells([r],km),rate(change(combine(r,km))),rate(change(r.total))]);
    return fields+focus+warn(list.length)+table('Variação das chegadas de 2025 para 2026',header,body)
      +detail('Ver as provas e os volumes por distância',table('Provas da seleção',['Prova em 2026','Cidade / UF','Porte em 2025',...volumesByKm(km),'Seleção','Prova inteira'],preview))
      +`<div class="pc-actions">${general}${events}</div>`+help;
  }
  function updateExplorer(focus) {
    const target=main.querySelector('[data-dx-explorer]');
    if (!target) return;
    target.innerHTML=explorer();
    if (focus) target.querySelector(`[data-dx="${focus}"]`)?.focus({preventScroll:true});
  }
  main.addEventListener('change',event=>{
    const key=event.target.dataset.dx;
    if (!model||!key) return;
    const value=event.target.value;
    if (key==='axis'||key==='base') {
      if (key==='axis') {
        axis=value;
        base=axis==='idade'&&model.duo.controle?'controle':'pares';
        main.querySelector('[data-dx="base"]').value=base;
      } else base=value;
      main.querySelector('[data-dx-profile]').innerHTML=profiles();
    } else if (Object.hasOwn(defaults,key)) {
      filters[key]=value;
      if (key==='regiao') filters.uf='';
      if (key==='grupo' && cohorts[value][1].length===1) filters.movimento='';
      updateExplorer(key);
    }
  });
  main.addEventListener('click',event=>{
    const trigger=event.target.closest('[data-dx-csv],[data-dx-clear],[data-dx-go]');
    if (!trigger || !model) return;
    if (trigger.dataset.dxCsv) return save(trigger.dataset.dxCsv);
    if (event.ctrlKey||event.metaKey||event.shiftKey||event.altKey) return;
    Object.assign(filters,defaults);
    const {dxGo,dxMotion}=trigger.dataset;
    if (dxGo) Object.assign(filters,{grupo:dxGo,movimento:dxMotion});
    updateExplorer(dxGo?null:'grupo');
  });
  window.EvolucaoDistancias={
    render(root,{data,section}) {
      const target=root.getElementById('distancias-4');
      if (!target) return;
      const next=prepare(data);
      if (!next) return;
      model=next;
      files.clear();
      const pages=[
        ['O que muda nas mesmas provas?','Evolução por distância',overview()],
        ['5 e 10 km na mesma prova','5 e 10 km juntos',two()],
        ['5, 10 e 21 km nas mesmas provas','As três distâncias juntas',three()],
        ['O público dos 5 e dos 10 km','Público dos 5 e 10 km',profilePage()],
        ['Compare grupos de provas','Grupos de provas',`<div data-dx-explorer>${explorer()}</div>`]
      ];
      const template=document.createElement('template');
      template.innerHTML=pages.map(([title,,body],i)=>section('distancias-'+(i+5),'03',title,'',body)).join('');
      Array.from(template.content.children).forEach((node,i)=>{
        node.classList.add('pc991','dx-evolution');
        node.dataset.label=pages[i][1];
      });
      target.after(template.content);
    }
  };
})();
