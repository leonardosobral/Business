(function () {
  'use strict';
  const main=document.getElementById('content');
  const {escape:esc}=window.EstudoData;
  const years=[2025,2026];
  const types={mar:'Com maratona elegível',solo:'Independente no cadastro',open:'Sem confirmação'};
  const shared={mar:'Maratona nos dois anos',once:'Maratona em um ano',solo:'Independentes nos dois',open:'Demais pares sem confirmação'};
  const ages=['Até 19 anos','20–29','30–39','40–49','50–59','60–69','70+','Sem faixa'];
  const states=new Map(window.MalhaBrasil.states.map(s=>[s.uf,s.region]));
  const normal=s=>s.toLowerCase().normalize('NFD').replace(/[^a-z0-9]/g,'');
  const cities=new Map(window.MunicipiosAnual.map(([,uf,name])=>[uf+normal(name),name]));
  const files=new Map();
  const filters={scope:'br',group:'',region:'',uf:'',city:'',axis:'region',rank:'volume',limit:'5'};
  let model;
  const sum=(rows,pick=r=>r)=>rows.reduce((s,r)=>s+pick(r),0);
  const integer=n=>Number.isSafeInteger(n)&&n>=0;
  const qty=n=>n.toLocaleString('pt-BR');
  const decimal=n=>n.toLocaleString('pt-BR',{minimumFractionDigits:2,maximumFractionDigits:2});
  const percent=(x,y)=>y?100*x/y:null;
  const pct=(x,y)=>y?decimal(percent(x,y))+'%':'—';
  const sign=n=>n>0?'+':n<0?'−':'';
  const signed=n=>sign(n)+qty(Math.abs(n));
  const rate=(a,b)=>a?sign(b-a)+pct(Math.abs(b-a),a):'—';
  const pairLabel=n=>qty(n)+(n===1?' par':' pares');
  const raceLabel=n=>qty(n)+(n===1?' prova':' provas');
  const alpha=(a,b)=>a.localeCompare(b,'pt-BR');
  const unique=(rows,key)=>[...new Set(rows.map(r=>r[key]))].sort(alpha);
  const paired=(pairs,pick=r=>r.n)=>[0,1].map(i=>sum(pairs,p=>pick(p.events[i])));
  const both=(a,b)=>a.kind==='mar'&&b.kind==='mar'?'mar':a.kind==='mar'||b.kind==='mar'?'once':
    a.kind==='solo'&&b.kind==='solo'?'solo':'open';
  const byGain=(a,b)=>b.diff-a.diff||a.b.id-b.b.id;
  const byVolume=(a,b)=>b.n-a.n||a.id-b.id;
  const byYear=list=>years.map(y=>list.filter(r=>r.year===y));

  function prepare(data) {
    if (model?.data===data) return model;
    const {panorama_perfil:p,panorama_crescimento:g,territorio:t,maratonas_panorama:m,meta}=data;
    const h=p?.meias,c=meta?.maratonas_cadastro;
    if (!h||!m||!c||!g||!t||!Array.isArray(h.perfis)||!Array.isArray(h.provas)||
      ![t.edicao,p.edicao,m.edicao,data.anual_publicacao?.edicao].every(v=>v===g.edicao) ||
      ![t.corte,p.corte,c.corte].every(v=>v===meta.corte) || g.pareamento!==Number(meta.anual_r2.pares_execucao)) return;
    const eventMap=new Map(t.eventos.map(r=>[r[0],r]));
    const audit=new Map(c.auditoria.map(r=>[r.id_evento,r]));
    const official=m.perfil.floripa;
    const marathons=c.auditoria.filter(r=>r.elegiveis>0).map(r=>({
      id:r.id_evento,year:r.ano,n:r.id_evento===official?.id_evento?official.total:r.elegiveis,
      name:r.nome_evento
    }));
    const registry=new Map(marathons.map(r=>[r.id,r]));
    const profiles=new Map(h.perfis.map(r=>[r[0],r]));
    const entries=new Map();
    for (const [id,five,ten,n,raw,narrow,cad,large,scope,complete] of h.provas) {
      const item=eventMap.get(id),profile=profiles.get(id);
      if (!item || !item[7] || !profile || entries.has(id) || !n || n!==profile[1] || narrow>n ||
          ![five,ten,n,raw,narrow,profile[2],profile[3]].every(integer) ||
          ![cad,large,scope,complete].every(x=>x===0||x===1) || five+ten+n+raw>item[5] ||
          profile[2]+profile[3]>n || profile[4].length!==8 || !profile[4].every(integer) || sum(profile[4])!==n) return;
      const [,date,name,place,,total]=item;
      const [uf,local]=t.locais[place];
      const year=Number(date.slice(0,4)),region=states.get(uf);
      if (!region || !years.includes(year)) return;
      const city=(cities.get(uf+normal(local))||local)+' / '+uf;
      // A faixa de 42 km não substitui a seleção revisada de maratonas.
      const kind=registry.has(id)?'mar':cad && narrow===n && scope && complete && !large && !raw && !audit.has(id)?'solo':'open';
      entries.set(id,{id,year,name,uf,region,city,total,n,f:profile[2],m:profile[3],ages:profile[4],
        five,ten,raw,narrow,cad,large,scope,complete,kind,signal:audit.has(id)});
    }
    const events=[...entries.values()];
    if (entries.size!==profiles.size || profiles.size!==h.perfis.length) return;
    const annual=byYear(events);
    for (const [i,y] of years.entries()) {
      const bins=p.linhas.filter(r=>r[0]==='brasil'&&r[1]===y&&r[3]===5);
      if (sum(annual[i],r=>r.n)!==sum(bins,r=>sum(r.slice(5))) ||
          sum(annual[i],r=>r.f)!==sum(bins.filter(r=>r[4]==='F'),r=>sum(r.slice(5)))) return;
    }
    const matches=new Map(m.pares.map(([a,b])=>[a,b]));
    const pairs=[];
    for (const q of g.pares) {
      if (q.tipo!=='rua') continue;
      const [a,b]=q.ids.map(id=>entries.get(id));
      const legs=q.km.filter(([km])=>Math.floor(Number(km))===21);
      if ([a,b].some((v,i)=>sum(legs,r=>r[i+1])!==(v?.n||0))) return;
      if (!a || !b) continue;
      const group=both(a,b);
      if (a.year!==2025 || b.year!==2026 || (group==='mar')!==(matches.get(a.id)===b.id)) return;
      a.group=b.group=group;
      pairs.push({a,b,group,events:[a,b],diff:b.n-a.n});
    }
    const joined=pairs.filter(p=>p.group==='mar');
    const marathonPairs=m.pares.map(ids=>ids.map(id=>registry.get(id)));
    if (marathonPairs.some(ab=>!ab[0]||!ab[1]) ||
        marathonPairs.filter(ab=>ab.every(e=>entries.has(e.id))).length!==joined.length) return;
    return {data,events,annual,pairs,joined,marathons,marathonPairs,entries,registry,id:g.edicao,cut:p.corte,
      date:h.consulta.split('-').reverse().join('/'),end:p.corte.slice(-2)+'/'+p.corte.slice(5,7)};
  }

  function table(title,heads,rows,stack=false) {
    const cell=v=>esc(String(v));
    return `<div class="pc-scroll${stack?' hm-stack':''}" tabindex="0" role="region" aria-label="${cell(title)}"><table>
      <caption>${cell(title)}</caption><thead><tr>${heads.map(h=>`<th scope="col">${cell(h)}</th>`).join('')}</tr></thead>
      <tbody>${rows.map(([h,...cells])=>`<tr><th scope="row">${cell(h)}</th>${cells.map((v,i)=>`<td data-label="${cell(heads[i+1])}">${cell(v)}</td>`).join('')}</tr>`).join('')}</tbody></table></div>`;
  }
  const note=text=>`<p class="pc-note">${text}</p>`;
  const box=(title,body)=>`<details class="pc-details"><summary>${title}</summary>${body}</details>`;
  const none='<p class="pc-zero">Não há provas com chegadas neste recorte.</p>';
  const cols=['2025','2026','Saldo','Variação (%)'];
  const numbers=([a,b])=>[a,b,b-a,percent(b-a,a)];
  const show=([a,b])=>[qty(a),qty(b),signed(b-a),rate(a,b)];
  const action=(key,label,columns,rows)=>{
    files.set(key,{columns,rows});
    return `<button type="button" class="pc-save" data-hm-save="${key}"${rows.length?'':' disabled'}>${label} em CSV</button>`;
  };
  function save(key) {
    const {columns,rows}=files.get(key);
    if (!rows.length) return;
    const cell=value=>{
      const raw=Number.isFinite(value)?String(+value.toFixed(4)).replace('.',','):String(value??'').replace(/^(?=\s*[=+@-])/,"'");
      return '"'+raw.replaceAll('"','""')+'"';
    };
    const content=[['Edição','Corte','Cadastro consultado em',...columns],...rows.map(r=>[model.id,model.cut,model.date,...r])]
      .map(row=>row.map(cell).join(';')).join('\r\n');
    const a=document.createElement('a');
    a.href=URL.createObjectURL(new Blob(['\uFEFF',content],{type:'text/csv;charset=utf-8'}));
    a.download=`meias-${key}-${model.id}-${model.cut}.csv`;
    a.click();
    setTimeout(()=>URL.revokeObjectURL(a.href),2000);
  }

  const tally=list=>list.map(rows=>sum(rows,r=>r.n));
  const counts=list=>list.map(rows=>rows.length);
  const line=(label,v,detail='')=>`<div><span>${label}<small>${detail}${qty(v[0])} → ${qty(v[1])}</small></span>
    <b class="${v[1]<v[0]?'pc-neg':'pc-gold'}">${rate(...v)}</b></div>`;
  // A escala simétrica conserva o zero quando há grupos em queda ou sem base.
  function changes(rows) {
    const values=rows.map(([,,[a,b]])=>percent(b-a,a));
    const bound=Math.max(5,5*Math.ceil(Math.max(...values.map(Math.abs))/5));
    return `<div class="hm-changes">${rows.map(([name,count,v],i)=>{
      const value=values[i];
      return `<div class="hm-change${value<0?' hm-loss':''}">
        <span>${esc(name)}<small>${pairLabel(count)} · ${qty(v[0])} → ${qty(v[1])}</small></span>
        <strong>${rate(...v)}</strong>
        <i aria-hidden="true">${value===null?'':`<b style="width:${50*Math.abs(value)/bound}%"></b>`}</i>
      </div>`;
    }).join('')}<div class="hm-range" aria-hidden="true"><span>−${qty(bound)}%</span><span>0%</span><span>+${qty(bound)}%</span></div></div>`;
  }
  function places(rows) {
    const max=Math.max(1,...rows.flatMap(([,p,q])=>[p.n,q.n]));
    return `<div class="hm-places">
      <div class="hm-years"><span>Chegadas</span><b>2025</b><b>2026</b></div>
      ${rows.map(([label,p,q])=>{
        const a=100*p.n/max,b=100*q.n/max;
        return `<div class="hm-place"><span>${esc(label)}</span><b><span class="hm-year">2025 · </span>${qty(p.n)}</b><b><span class="hm-year">2026 · </span>${qty(q.n)}</b>
          <i aria-hidden="true" style="--from:${a}%;--to:${b}%"><u style="left:${Math.min(a,b)}%;width:${Math.abs(a-b)}%"></u></i>
        </div>`;
      }).join('')}
      <div class="hm-range" aria-hidden="true"><span>0</span><span>${qty(max)}</span></div>
    </div>`;
  }
  function presence(rows,total) {
    if (!total) return none;
    return `<div class="hm-presence">${rows.map(([label,,,count])=>`<div>
      <span>${esc(label)}</span>
      <div><svg aria-hidden="true" viewBox="0 0 100 100" fill="none" stroke-width="7">
        <circle cx="50" cy="50" r="45" stroke="var(--line)"/>
        <circle cx="50" cy="50" r="45" stroke="currentColor" pathLength="100" stroke-dasharray="${percent(count,total)} 100" transform="rotate(-90 50 50)"/>
      </svg><strong>${qty(count)}</strong></div>
      <b>${pct(count,total)}</b>
    </div>`).join('')}</div>`;
  }
  const actions=(...buttons)=>`<div class="pc-actions">${buttons.join('')}</div>`;
  function overview() {
    const {annual,events,pairs}=model;
    const volumes=tally(annual),matched=paired(pairs),sizes=counts(annual);
    const breakdown=[...Object.entries(types).map(([key,label])=>[label,byYear(events.filter(r=>r.kind===key))]),['Brasil',annual]];
    const rows=breakdown.map(([label,lists])=>[label,counts(lists),tally(lists)]);
    const extra=annual.map(list=>sum(list,r=>r.n-r.narrow));
    const included=annual.map(list=>sum(list,r=>r.cad));
    const headings=['Situação','Provas 2025','Provas 2026','Chegadas 2025','Chegadas 2026','Saldo','Variação (%)'];
    const csv=[...rows,['21 km nos dois anos',[pairs.length,pairs.length],matched]];
    const yn=v=>v?'Sim':'Não';
    return `<div class="pc-grid"><div class="pc-copy"><strong class="pc-big">${qty(volumes[1])}</strong>
      <p>chegadas na faixa dos <b>21 km</b> em ${raceLabel(sizes[1])} de rua até ${model.end}/2026. No mesmo período de 2025, foram ${qty(volumes[0])} em ${raceLabel(sizes[0])}.</p>
      <p>Nas ${raceLabel(pairs.length)} que registraram a distância nos dois anos, o saldo foi de <b>${signed(matched[1]-matched[0])}</b> chegadas. <a href="#meias-2">Ver a comparação →</a></p></div>
      <figure><figcaption>O alcance dos 21 km <span>2025 → 2026</span></figcaption>
        <div class="pc-ledger">${line('Provas com chegadas',sizes)}${line('Chegadas no Brasil',volumes)}${line('Chegadas nas mesmas provas',matched)}</div></figure></div>
      ${table('Provas e chegadas por situação da maratona',headings,rows.map(([label,n,v])=>[label,...n.map(qty),...show(v)]),true)}
      ${note(`O recorte acompanha a <a href="#distancias-5">faixa de 21 a menos de 22 km</a>. Inclui ${qty(extra[0])} chegadas acima de 21,1 km em 2025 e ${qty(extra[1])} em 2026. O intervalo não assegura a certificação de meia maratona. O grupo sem confirmação reflete lacunas no cadastro e pode mudar com a coleta. Cada evento entra uma vez por ano.`)}
      ${box('Como separamos os três grupos',`<p>O cadastro de rua em km, consultado em ${model.date}, indica percursos de 21 a 21,1 km em ${raceLabel(included[0])} da base de 2025 e ${raceLabel(included[1])} da base de 2026.</p>
        <p><b>Com maratona elegível</b> reúne eventos com ao menos uma chegada aceita pelo <a href="#maratonas">capítulo de maratonas</a>. A classificação segue o identificador do evento, sem deduzir a distância pelo nome.</p>
        <p><b>Independente no cadastro</b> exige registro de 21 a 21,1 km, todas as chegadas da faixa nesse intervalo, lista completa, evento ativo e apto ao recorte do ranking. Excluímos indícios de 42 km no cadastro, nos resultados e na auditoria de maratonas. A classificação depende da cobertura desses dados.</p>
        <p><b>Sem confirmação</b> inclui todos os casos restantes. Uma mudança de cadastro pode deslocar provas entre os grupos. Uma organização pode cadastrar distâncias do mesmo festival sob identificadores distintos.</p>`)}
      ${actions(action('panorama','Panorama',headings,csv.map(([label,n,v])=>[label,...n,...numbers(v)])),
        action('eventos','Cadastro por evento',['Ano','ID','Prova','Sede','Grupo','21 km','21 a 21,1 km','Cadastro 21 a 21,1','Cadastro 42 a menos de 43','Chegadas 42 a menos de 43','Na auditoria dos 42','Escopo do ranking','Lista completa','5 km','10 km','Evento inteiro'],
          events.map(r=>[r.year,r.id,r.name,r.city,types[r.kind],r.n,r.narrow,yn(r.cad),yn(r.large),r.raw,yn(r.signal),yn(r.scope),yn(r.complete),r.five,r.ten,r.total])))}`;
  }
  function comparison() {
    const {pairs,joined}=model;
    if (!pairs.length) return none;
    const groups=Object.entries(shared).map(([k,label])=>[label,pairs.filter(p=>p.group===k)]);
    const rows=[...groups,['Todos os pares',pairs]].map(([label,list])=>[label,list.length,paired(list)]);
    const volumes=paired(pairs),net=volumes[1]-volumes[0];
    const delta=sum(joined,p=>p.diff),remaining=pairs.length-joined.length;
    const up=pairs.filter(p=>p.diff>0),down=pairs.filter(p=>p.diff<0);
    const headings=['Situação','Pares',...cols,'Fatia do saldo (%)'];
    return `<div class="pc-grid">
      <div class="pc-copy"><strong class="pc-big">${net>0 && delta>0?pct(delta,net):signed(delta)}</strong>
        <p>${net>0&&delta>0?'do saldo líquido dos 21 km veio das':'chegadas de saldo nos 21 km nas'} <b>${raceLabel(joined.length)}</b> que também tiveram maratona elegível nos dois anos.</p>
        <p>O saldo desse grupo foi de <b>${signed(delta)}</b> chegadas. Nos outros ${pairLabel(remaining)}, foi de <b>${signed(net-delta)}</b>.</p>
      </div><figure><figcaption>Variação nos 21 km <span>Mesmas provas em 2025 e 2026</span></figcaption>
        ${changes(rows.slice(0,-1))}</figure></div>
      <p class="hm-call">Das ${raceLabel(pairs.length)}, <b>${qty(up.length)}</b> cresceram, <b>${qty(down.length)}</b> recuaram e ${qty(pairs.length-up.length-down.length)} mantiveram o volume dos 21 km. <a href="#meias-4">Conferir os maiores ganhos →</a></p>
      ${note('A participação no saldo divide a diferença do grupo pela diferença de todos os pares. Pode ultrapassar 100% se houver perdas em outros grupos. A associação com os 42 km não demonstra que a maratona provocou a mudança.')}
      ${box('Saldos e contribuição de cada grupo',table('Chegadas nos 21 km por grupo de pares',headings,rows.map(([label,n,v])=>[label,qty(n),...show(v),pct(v[1]-v[0],net)])))}
      ${action('pares','Pares por grupo',headings,rows.map(([label,n,v])=>[label,n,...numbers(v),percent(v[1]-v[0],net)]))}`;
  }


  const select=(key,label,options)=>`<label>${label}<select data-hm="${key}">${options.map(([value,text])=>
    `<option value="${esc(value)}"${filters[key]===value?' selected':''}>${esc(text)}</option>`).join('')}</select></label>`;
  const options=(items,label)=>[['',label],...items.map(v=>[v,v])];
  const axes={region:'Região',uf:'UF',city:'Sede'};
  function profile(rows) {
    const n=sum(rows,r=>r.n),f=sum(rows,r=>r.f),m=sum(rows,r=>r.m);
    const counts=ages.map((_,i)=>sum(rows,r=>r.ages[i]));
    return {count:rows.length,n,f,m,sex:f+m,known:n-counts[7],counts};
  }
  function geography() {
    const {scope,group,region,uf,city,axis}=filters;
    const fixed=scope==='pares',labels=fixed?shared:types;
    const source=fixed?model.pairs.flatMap(p=>p.events):model.events;
    const base=source.filter(r=>!group||(fixed?r.group:r.kind)===group);
    const area=base.filter(r=>!region||r.region===region);
    const state=area.filter(r=>!uf||r.uf===uf);
    const rows=state.filter(r=>!city||r.city===city);
    const keys=unique(rows,axis);
    const controls=`<div class="pc-filters hm-search">
      ${select('scope','Base',[['br','Brasil'],['pares','Mesmas provas']])}
      ${select('group','Situação',[['','Todos os grupos'],...Object.entries(labels)])}
      ${select('region','Região',options(unique(base,'region'),'Todas'))}
      ${select('uf','UF',options(unique(area,'uf'),'Todas'))}
      ${select('city','Sede',options(unique(state,'city'),'Todas as sedes'))}
      ${select('axis','Agrupar por',Object.entries(axes))}
      <button type="button" data-hm-reset>Limpar filtros</button></div>`;
    if (!rows.length) return controls+none;
    const lists=byYear(rows),[a,b]=lists.map(profile);
    const subtitle=fixed?'Mesmas provas':'Base nacional';
    const headline=`<div class="pc-summary" aria-live="polite"><span>${subtitle} · <b>${qty(a.count)} → ${raceLabel(b.count)}</b></span>
      <span>Chegadas <b>${qty(a.n)} → ${qty(b.n)} (${rate(a.n,b.n)})</b></span>
      <span>Participação feminina <b>${pct(a.f,a.n)} → ${pct(b.f,b.n)}</b></span></div>`;
    const units=keys.map(k=>[k,...byYear(rows.filter(r=>r[axis]===k)).map(profile)]).sort((x,y)=>y[2].n-x[2].n||alpha(x[0],y[0]));
    const groups=[...units,['Total',a,b]];
    const summarise=(name,p,q)=>[name,qty(p.count),qty(q.count),qty(p.n),qty(q.n),signed(q.n-p.n),rate(p.n,q.n),pct(p.f,p.n),pct(q.f,q.n)];
    const leading=[...units].sort((x,y)=>(y[2].n-y[1].n)-(x[2].n-x[1].n))[0];
    const best=leading[2].n-leading[1].n;
    const subtitle2=units.length>1 && best>0?`Maior ganho · ${esc(leading[0])} (${signed(best)})`:'Chegadas por local';
    const head=[axes[axis],'Provas 2025','Provas 2026','2025','2026','Saldo','Variação','Fem. 2025','Fem. 2026'];
    const full=table('Provas, chegadas e participação feminina',head,groups.map(v=>summarise(...v)));
    const rowsByAge=ages.map((name,i)=>[name,qty(a.counts[i]),pct(a.counts[i],a.n),qty(b.counts[i]),pct(b.counts[i],b.n)]);
    const stats=[['Feminino',a.f,b.f],['Masculino',a.m,b.m],['Sem classificação F/M',a.n-a.sex,b.n-b.sex],['Idade identificada',a.known,b.known]];
    const details=table('Perfil das chegadas selecionadas',['Grupo','2025','Fatia 2025','2026','Fatia 2026'],
      [...stats.map(([name,x,y])=>[name,qty(x),pct(x,a.n),qty(y),pct(y,b.n)]),...rowsByAge]);
    const metrics=groups.flatMap(([key,p,q])=>[p,q].map((v,i)=>[subtitle,labels[group]||'Todos',region,uf,city,key,years[i],v.count,v.n,v.f,v.m,
      v.n-v.sex,percent(v.f,v.n),percent(v.sex,v.n),percent(v.known,v.n),...v.counts]));
    return `${controls}${headline}
      <div class="hm-geography">
       <figure><figcaption>${subtitle2}<span>${qty(keys.length)} ${keys.length===1?axes[axis].toLowerCase().replace('uf','UF'):axis==='uf'?'UFs':axis==='region'?'regiões':'sedes'} no recorte</span></figcaption>
        ${places(units.slice(0,5))}
        ${note('Até cinco locais com mais chegadas em 2026, ordenados por volume. A sede indica o local do evento.')}
       </figure>
       <figure><figcaption>Cobertura do perfil <span>2025 → 2026</span></figcaption>
         <div class="pc-ledger">${[['Classificação F/M',a.sex,b.sex],['Faixa etária',a.known,b.known]].map(([name,x,y])=>
           `<div><span>${name}<small>${qty(x)} → ${qty(y)} chegadas</small></span><b>${pct(x,a.n)} → ${pct(y,b.n)}</b></div>`).join('')}</div>
         ${note('A participação feminina e as faixas usam todas as chegadas da seleção. A cobertura pode mudar de um ano para o outro.')}
       </figure></div>
       ${box('Ver todas as localidades e variações',full)}
       ${box('Ver gênero, faixas etárias e registros sem classificação',details)}
       ${action('perfil','Perfil por local',['Base','Situação','Região selecionada','UF selecionada','Sede selecionada',axes[axis],'Ano','Provas','Chegadas','Feminino','Masculino','Sem classificação F/M','Feminino (%)','F/M conhecido (%)','Idade conhecida (%)',...ages],metrics)}`;
  }

  function rankings() {
    const {pairs,annual}=model;
    const positive=pairs.filter(p=>p.diff>0).sort(byGain);
    const gross=sum(positive,p=>p.diff),net=sum(pairs,p=>p.diff),k=Number(filters.limit);
    const top=positive.slice(0,k),removed=new Set(top);
    const rest=pairs.filter(p=>!removed.has(p));
    const gain=sum(top,p=>p.diff),other=paired(rest);
    const leaders=[...annual[1]].sort(byVolume),volume=sum(leaders,r=>r.n);
    const topVolume=leaders.slice(0,k),size=sum(topVolume,r=>r.n);
    const best=filters.rank==='ganhos',rows=best?top:topVolume;
    const rowsOnScreen=best?rows.map(p=>[p.b.name,p.b.city,qty(p.a.n),qty(p.b.n),signed(p.diff),rate(p.a.n,p.b.n)]):
      rows.map(r=>[r.name,r.city,types[r.kind],qty(r.n),pct(r.n,volume)]);
    const header=best?['Prova em 2026','Sede','2025','2026','Ganho','Variação']:['Prova em 2026','Sede','Situação','21 km','Fatia do Brasil'];
    const controls=`<div class="pc-filters hm-ranking">
      ${select('rank','Ordenar por',[['volume','Maiores volumes de 2026'],['ganhos','Maiores ganhos nos pares']])}
      ${select('limit','Quantidade',[['5','Até 5 provas'],['10','Até 10 provas']])}</div>`;
    const summary=best&&!top.length?'Nenhum par apresentou ganho absoluto de chegadas.':best?`As ${raceLabel(top.length)} com os maiores ganhos somaram <b>${signed(gain)}</b> chegadas${net>0?' ('+pct(gain,net)+' do saldo líquido)':''}. Os ganhos brutos foram de ${qty(gross)} chegadas. A parcela dessas provas foi de <b>${pct(gain,gross)}</b>.`:
      `As ${raceLabel(topVolume.length)} com mais chegadas nos 21 km reuniram <b>${qty(size)}</b> das ${qty(volume)} chegadas nacionais de 2026.`;
    const balance=rest.length?`Nos <b>${pairLabel(rest.length)}</b> restantes, as chegadas passaram de ${qty(other[0])} para ${qty(other[1])}, saldo de <b>${signed(other[1]-other[0])}</b> (${rate(...other)}).`:'Não restaram pares para a comparação.';
    const all=[...pairs].sort(byGain);
    return `${controls}
       <div class="hm-stat"><b>${best?pct(gain,gross):pct(size,volume)}</b><p>${summary}</p></div>
       ${rows.length?table(best?'Maiores ganhos absolutos nos 21 km':'Maiores volumes de 21 km em 2026',header,rowsOnScreen,true):none}
       ${top.length?`<p class="hm-call"><b>Sem os ${qty(top.length)} maiores ganhos.</b> ${balance}</p>`:note('Sem ganhos positivos para retirar da comparação.')}
       ${note('O teste retira apenas saldos positivos, em ordem decrescente de ganho absoluto. Empates seguem a ordem crescente do ID de 2026. As perdas reduzem o saldo líquido. Por isso os maiores ganhos podem superar 100% do saldo.')}
       ${actions(action('maiores','Volumes nacionais',['Ordem','ID 2026','Prova','Sede','Situação','21 km em 2026','Fatia (%)','No destaque'],
          leaders.map((r,i)=>[i+1,r.id,r.name,r.city,types[r.kind],r.n,percent(r.n,volume),i<k?'Sim':'Não'])),
         action('saldos','Saldos dos pares',['Ordem','ID 2025','ID 2026','Prova 2025','Prova 2026','Sede','Grupo',...cols,'Fora do teste','Fatia do saldo (%)','Fatia dos ganhos brutos (%)'],
          all.map((p,i)=>[i+1,p.a.id,p.b.id,p.a.name,p.b.name,p.b.city,shared[p.group],...numbers([p.a.n,p.b.n]),removed.has(p)?'Sim':'Não',percent(p.diff,net),p.diff>0?percent(p.diff,gross):null])))}`;
  }

  function companions() {
    const {pairs,annual,joined,registry}=model;
    const recurring=byYear(pairs.flatMap(p=>p.events));
    const choices=[['5 km',r=>r.five],['10 km',r=>r.ten],['5 e 10 km juntos',r=>r.five&&r.ten?r.five+r.ten:0],
      ['Faixa de 42 km',r=>r.raw],['Maratona elegível',r=>registry.get(r.id)?.n||0],['Somente 21 km',r=>r.n===r.total?r.n:0]];
    const figures=lists=>choices.map(([label,get])=>[label,
      lists.map(rows=>rows.filter(r=>get(r)>0).length),lists.map(rows=>sum(rows,get)),pairs.filter(p=>p.events.every(r=>get(r)>0)).length]);
    const all=figures(annual),same=figures(recurring);
    const head=['Percurso','Provas 2025','Provas 2026','Chegadas 2025','Chegadas 2026'];
    const fmt=([label,n,v])=>[label,...n.map(qty),...v.map(qty)];
    const chart=same.filter((_,i)=>[0,1,2,4].includes(i));
    const csv=[['Brasil',all],['Pares de 21 km',same]].flatMap(([group,rows],i)=>rows.map(([label,n,v,k])=>[group,label,...n,...v,i?k:null]));
    return `<div class="pc-grid"><div class="pc-copy">
      <strong class="pc-big">${qty(same[2][3])}</strong>
      <p>das ${raceLabel(pairs.length)} com 21 km em ambos os anos também registraram chegadas nos <b>5 e 10 km</b> nas duas edições. <a href="#distancias-7">Comparar as três distâncias →</a></p>
      <p>Em ${raceLabel(same[5][3])}, só houve chegadas de 21 km nos dois anos. Já ${raceLabel(joined.length)} também tiveram maratona elegível. <a href="#maratonas-meias">Partir dos 42 km →</a></p></div>
      <figure><figcaption>Presença nos dois anos <span>Base de ${pairLabel(pairs.length)}</span></figcaption>
       ${presence(chart,pairs.length)}
       ${note('Uma prova pode aparecer em mais de um percurso.')}</figure></div>
      ${table('Percursos nos eventos com 21 km em ambos os anos',head,same.map(fmt),true)}
      ${note('As linhas se sobrepõem. A tabela conta provas e chegadas em cada percurso por ano, mesmo quando ele aparece em um ano só. “Somente 21 km” exige que todas as chegadas do evento naquele ano estejam nessa faixa. A presença de resultados não descreve toda a oferta. A faixa de 42 a menos de 43 km e a seleção de maratonas seguem regras distintas.')}
      ${box('Consultar os percursos na base nacional',table('Eventos de rua com 21 km em cada ano',head,all.map(fmt)))}
      ${action('percursos','Percursos',['Base',...head,'Presença nos dois anos entre os pares'],csv)}`;
  }
  function reciprocal() {
    const {marathons,marathonPairs,entries,joined,pairs,registry}=model;
    const totals=byYear(marathons),withHalf=totals.map(rows=>rows.filter(r=>entries.has(r.id)));
    const bothYears=joined.map(p=>p.events.map(e=>registry.get(e.id)));
    const registered=paired(joined,r=>registry.get(r.id).n);
    const half=paired(joined);
    const intersection=byYear(bothYears.flat());
    const compare=(label,sets)=>[label,...counts(sets),...tally(sets)];
    const rows=[compare('Maratonas elegíveis',totals),compare('Com chegadas nos 21 km',withHalf),
      compare('Sem chegadas nos 21 km',totals.map(rows=>rows.filter(r=>!entries.has(r.id)))),
      compare('Maratonas com 21 km nos dois anos',intersection)];
    const header=['Grupo','Provas 2025','Provas 2026','Maratona 2025','Maratona 2026'];
    return `<div class="pc-grid"><div class="pc-copy">
      <strong class="pc-big">${pct(withHalf[1].length,totals[1].length)}</strong>
      <p>das maratonas de 2026 também registraram chegadas nos 21 km. Foram <b>${qty(withHalf[1].length)} de ${raceLabel(totals[1].length)}</b>, ante ${qty(withHalf[0].length)} de ${qty(totals[0].length)} em 2025 (${pct(withHalf[0].length,totals[0].length)}).</p>
      <p>Os ${pairLabel(joined.length)} com as duas distâncias correspondem a <b>${pct(joined.length,marathonPairs.length)}</b> dos ${pairLabel(marathonPairs.length)} de maratonas e a <b>${pct(joined.length,pairs.length)}</b> dos ${pairLabel(pairs.length)} de 21 km.</p></div>
      <figure><figcaption>As mesmas provas <span>${pairLabel(joined.length)} · 2025 → 2026</span></figcaption>
        <div class="pc-ledger">${line('Chegadas de 21 km',half)}${line('Chegadas de maratona',registered)}</div>
        <p class="hm-call"><a href="#meias-2">Ver a participação das maratonas no saldo dos 21 km →</a></p></figure></div>
      ${table('Provas e chegadas elegíveis de maratona',header,rows.map(([label,...v])=>[label,...v.map(qty)]),true)}
      ${note('A última linha exige 21 km e maratona nos dois anos sob os mesmos IDs em cada edição. As chegadas de maratona seguem a auditoria deste capítulo e eventuais substituições oficiais. Os 21 km seguem a faixa de 21 a menos de 22 km.')}
      ${actions(action('maratonas','Cruzamento por prova',['Ano','ID','Prova','Chegadas de maratona','Chegadas de 21 km','Par com 21 e maratona nos dois anos'],
        marathons.map(r=>[r.year,r.id,r.name,r.n,entries.get(r.id)?.n||0,entries.get(r.id)?.group==='mar'?'Sim':'Não'])),
        '<a href="/estudos/lancamento/maratonas-anual.cfm?ano=2026&amp;edicao=atual">Desempenho no estudo de maratonas →</a>')}`;
  }

  function update(key) {
    const rank=key==='rank'||key==='limit';
    const pane=main.querySelector(rank?'[data-hm-ranking]':'[data-hm-geo]');
    if (!pane) return;
    pane.innerHTML=rank?rankings():geography();
    pane.querySelector(`[data-hm="${key}"]`)?.focus({preventScroll:true});
  }
  main.addEventListener('change',event=>{
    const key=event.target.dataset.hm;
    if (!model||!Object.hasOwn(filters,key)) return;
    filters[key]=event.target.value;
    const keys=['scope','group','region','uf','city'];
    if (keys.includes(key)) for (const next of keys.slice(keys.indexOf(key)+1)) filters[next]='';
    update(key);
  });
  main.addEventListener('click',event=>{
    const trigger=event.target.closest('[data-hm-save],[data-hm-reset]');
    if (!model||!trigger) return;
    if (trigger.dataset.hmSave) return save(trigger.dataset.hmSave);
    Object.assign(filters,{scope:'br',group:'',region:'',uf:'',city:'',axis:'region'});
    update('scope');
  });
  window.MeiasAnual={render(root,{data,section}) {
    const after=root.getElementById('distancias-9');
    const mar=root.getElementById('maratonas-perfil');
    if (!after||!mar) return;
    const next=prepare(data);
    if (!next) return;
    model=next;
    files.clear();
    function add(target,chapter,pages) {
      const template=document.createElement('template');
      template.innerHTML=pages.map(([id,title,,body])=>section(id,chapter,title,'',body)).join('');
      Array.from(template.content.children).forEach((node,i)=>{
        node.classList.add('pc991','hm');
        node.dataset.label=pages[i][2];
      });
      target.after(template.content);
    }
    add(after,'03',[
      ['meias','Meias maratonas no Brasil','Panorama das meias maratonas',overview()],
      ['meias-2','Como variaram os 21 km?','Os 21 km com e sem maratona',comparison()],
      ['meias-3','Quem corre os 21 km e onde?','Sedes e perfil dos 21 km',`<div data-hm-geo>${geography()}</div>`],
      ['meias-4','As maiores e as que mais cresceram','Concentração dos 21 km',`<div data-hm-ranking>${rankings()}</div>`],
      ['meias-5','O que se corre além dos 21 km?','Percursos junto aos 21 km',companions()]
    ]);
    add(mar,'06',[['maratonas-meias','Maratonas com 21 km','Os 21 km nas maratonas',reciprocal()]]);
  }};
})();
