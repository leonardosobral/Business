(function () {
  'use strict';
  const years=[2025,2026],ranks=[1,5,10,20];
  const positive=x=>Number.isSafeInteger(x)&&x>0;
  const validList=(xs,check)=>Array.isArray(xs)&&new Set(xs).size===xs.length&&xs.every(check);
  const title=name=>name.replace(/\b(2025|2026)\b/g,' ').replace(/\b\d+\s*[ªº°]\s*edi[çc][ãa]o\b/gi,' ')
    .replace(/^\s*\d+\s*[ªº°](?!\s*etapa\b)\s*/i,'').normalize('NFD').toLowerCase()
    .replace(/[\u0300-\u036f]/g,'').replace(/[^a-z0-9]+/g,' ').trim();
  const scopeOf=e=>e.uf||'?';
  const total=()=>({events:0,n:0});
  const add=(item,e)=>{item.events++;item.n+=e.n;};

  // Os papéis ficam em colunas distintas. Nem fornecedores nem circuitos
  // alteram o número de linhas do calendário ou o mapa de pares.
  function prepare({data,eventos,pares,corte}) {
    const geo=data.territorio,m=geo?.mercado,g=data.panorama_crescimento;
    const edition=data.anual_publicacao?.edicao;
    if (!edition||!m||!g||m.edicao!==edition||geo.edicao!==edition||g.edicao!==edition||
        !corte||m.corte!==corte||geo.corte!==corte||data.meta?.corte!==corte||!g.pareamento||
        m.pareamento!==g.pareamento||m.pareamento!==data.meta.anual_r2?.pares_execucao||
        !Array.isArray(m.linhas)||m.linhas.length!==eventos.length||!Array.isArray(m.circuitos)) return null;
    const labels=new Map(),byId=new Map(),index=new Map(eventos.map(e=>[e.id,e]));
    for (const ref of m.circuitos) {
      if (!Array.isArray(ref)||ref.length!==2||ref.some(x=>typeof x!=='string'||!x.trim())||labels.has(ref[0])) return null;
      labels.set(ref[0],ref[1]);
    }
    for (const line of m.linhas) {
      if (!Array.isArray(line)||line.length!==6) return null;
      const [id,status,bi,fornecedor,crono,tags]=line,e=index.get(id);
      if (!e||byId.has(id)||!years.includes(e.ano)||!Number.isSafeInteger(e.n)||e.n<0||
          ![0,1,2,3,4].includes(status)||(status===4?!positive(bi):bi!==0)||
          !validList(fornecedor,positive)||!validList(crono,positive)||!validList(tags,t=>labels.has(t))) return null;
      byId.set(id,{e,status,bi:bi?[bi]:[],fornecedor,crono,tags});
    }
    for (const [a,b] of pares) {
      const left=byId.get(a?.id),right=byId.get(b?.id);
      if (!left||!right||left.partner||right.partner||left.e.ano!==2025||right.e.ano!==2026||
          !left.e.n||!right.e.n||left.e.uf!==right.e.uf) return null;
      left.partner=right;
      right.partner=left;
    }
    const rows=[...byId.values()];
    return {rows,labels,edition,corte,linked:rows.filter(r=>r.tags.length)};
  }

  function selected(model,{uf='',scope='todas',source='bi',tag=''},circuits=false) {
    return (circuits?model.linked:model.rows).filter(r=>
      (!uf||scopeOf(r.e)===uf)&&(!circuits||!tag||r.tags.includes(tag))&&
      (scope!=='chegadas'||r.e.n>0)&&(scope!=='pares'||(r[source].length&&r.partner?.[source].length)));
  }

  function coverage(model,f={}) {
    const result=years.map(year=>({year,total:total(),bi:total(),fornecedor:total(),crono:total(),circuito:total(),
      multi:total(),ambos:total(),sem:total(),exclusivoBI:total(),exclusivoFornecedor:total(),
      variasRedes:total(),pista:total(),status:Array.from({length:5},total)}));
    for (const {e,bi,fornecedor,crono,tags,status} of selected(model,f)) {
      const obj=result[e.ano-2025];
      add(obj.total,e);
      add(obj.status[status],e);
      if (bi.length) add(obj.bi,e);
      if (fornecedor.length) add(obj.fornecedor,e);
      if (fornecedor.length>1) add(obj.multi,e);
      add(bi.length?(fornecedor.length?obj.ambos:obj.exclusivoBI):(fornecedor.length?obj.exclusivoFornecedor:obj.sem),e);
      if (crono.length) add(obj.crono,e);
      if (tags.length) add(obj.circuito,e);
      else if (/\bcircuito\b/i.test(e.nome)) add(obj.pista,e);
      if (tags.length>1) add(obj.variasRedes,e);
    }
    return result;
  }

  // Cada unidade recebe um vínculo por prova. Só o cálculo das participações
  // usa pesos fracionários. Os maiores por provas e por chegadas podem diferir.
  function concentration(model,f={}) {
    const source=f.source||'bi';
    const sets=years.map(year=>({year,total:total(),assigned:total(),units:new Map()}));
    for (const r of selected(model,f)) {
      const x=sets[r.e.ano-2025],keys=r[source];
      add(x.total,r.e);
      if (!keys.length) continue;
      add(x.assigned,r.e);
      for (const key of keys) {
        if (!x.units.has(key)) x.units.set(key,{count:0,events:0,n:0});
        const item=x.units.get(key);
        item.count++;item.events+=1/keys.length;item.n+=r.e.n/keys.length;
      }
    }
    return sets.map(({year,total,assigned,units})=>{
      const distribution=[0,0,0,0],values=[...units.values()];
      for (const {count} of values) distribution[count===1?0:count<5?1:count<10?2:3]++;
      const top=ranks.map(k=>({k}));
      for (const axis of ['events','n']) {
        values.sort((a,b)=>b[axis]-a[axis]);
        for (const row of top) row[axis]=row.k>=values.length?assigned[axis]:
          values.slice(0,row.k).reduce((s,x)=>s+x[axis],0);
      }
      return {year,total,assigned,active:units.size,distribution,top};
    });
  }

  function footprint(model,f={}) {
    const summaries=years.map(year=>({year,...total(),cities:new Set(),regions:new Set(),states:new Set(),
      tags:new Set(),missing:0,duplicate:0}));
    const cities=new Map(),regions=new Map();
    const row=key=>({key,years:years.map(total)});
    for (const {e,tags} of selected(model,f,true)) {
      const i=e.ano-2025,x=summaries[i];
      add(x,e);
      if (!f.tag&&tags.length>1) x.duplicate++;
      if (e.uf) x.states.add(e.uf);
      if (e.region) x.regions.add(e.region);
      const region=e.region||'Sem região';
      if (!regions.has(region)) regions.set(region,row(region));
      add(regions.get(region).years[i],e);
      for (const t of tags) if (!f.tag||f.tag===t) x.tags.add(t);
      if (!e.chave) {x.missing++;continue;}
      x.cities.add(e.chave);
      if (!cities.has(e.chave)) cities.set(e.chave,{...row(e.chave),uf:e.uf,name:e.cidade,region});
      add(cities.get(e.chave).years[i],e);
    }
    return {years:summaries,cities:[...cities.values()],regions:[...regions.values()]};
  }

  // A unidade aqui passa a ser a associação entre prova e circuito. Um par
  // oficial só é recorrente na rede quando as duas edições têm a mesma tag.
  function stages(model,f={}) {
    const rows=[];
    for (const {e,tags,partner} of selected(model,f,true)) for (const tag of tags) {
      if (f.tag&&tag!==f.tag) continue;
      const same=partner?.tags.includes(tag);
      if (same&&e.ano===2026) continue;
      const a=e.ano===2025?e:null,b=same?partner.e:e.ano===2026?e:null;
      const x=a&&title(a.nome),y=b&&title(b.nome);
      const changed=x&&y?x!==y:null;
      rows.push({tag,a,b,changed,other:!same&&partner?partner.e:null});
    }
    return rows;
  }

  if (typeof module!=='undefined'&&module.exports) {
    module.exports={prepare,coverage,concentration,footprint,stages,title};
    return;
  }

  const main=document.getElementById('content');
  let model,source,filters,ui,downloads;
  const scopes={todas:'Todas as cadastradas',chegadas:'Com chegadas',pares:'Pares com atribuição nos dois anos'};
  const sources={bi:'Nomes padronizados no BI',fornecedor:'Fornecedores de organização'};
  const statuses={'':'Todas as etapas',ambos:'Recorrentes no circuito',mudou:'Recorrentes com título diferente',
    '2025':'Vínculo apenas em 2025','2026':'Vínculo apenas em 2026'};
  const initial=()=>[{uf:'',scope:'todas'},{uf:'',scope:'todas',source:'bi'},{uf:'',scope:'todas',tag:''},
    {uf:'',scope:'todas',tag:'',status:'',page:0}];
  const decimals=new Intl.NumberFormat('pt-BR',{minimumFractionDigits:2,maximumFractionDigits:2});
  const fmt=x=>ui.fmt(x);
  const volume=x=>Number.isInteger(x)?fmt(x):decimals.format(x);
  const ratio=(n,d)=>d?100*n/d:null;
  const pct=(n,d)=>d?decimals.format(ratio(n,d))+'%':'—';
  const arrow=(a,b,format=fmt)=>format(a)+' → '+format(b);
  const clean=x=>String(x).replace(/\s+/g,' ').trim();
  const loc=uf=>uf==='?'?'Sem UF':uf||'Brasil';
  const sample=f=>loc(f.uf)+' · '+scopes[f.scope];
  const allUF=()=>['',...ui.ufs,'?'];
  const directory=()=>[...model.labels.entries()].sort((a,b)=>a[1].localeCompare(b[1],'pt-BR'));
  const tagName=tag=>tag?model.labels.get(tag):'Todos os circuitos';
  function controls(i,keys) {
    const f=filters[i];
    const options={uf:allUF().map(uf=>[uf,loc(uf)]),scope:Object.entries(scopes).slice(0,i===1?3:2),
      source:Object.entries(sources),tag:[['',tagName('')],...directory()],status:['','ambos','mudou','2025','2026'].map(k=>[k,statuses[k]])};
    const labels={uf:'Local da prova',scope:'Provas',source:'Fonte da atribuição',tag:'Circuito',status:'Presença na comparação'};
    return `<div class="tt-query om-fields">${keys.map(k=>`<label>${labels[k]}
      <select data-om-key="${k}">${options[k].map(([key,name])=>ui.option(key,name,f[k])).join('')}</select></label>`).join('')}</div>`;
  }
  const csv=(key,label,make)=>{
    downloads[key]=make;
    return `<button type="button" data-om-csv="${key}">${label} · CSV ↓</button>`;
  };
  const stats=items=>`<div class="tt-metrics" aria-live="polite">${items.map(([n,label])=>ui.metric(n,label)).join('')}</div>`;
  const percentText=n=>n==null?'—':decimals.format(n)+'%';
  function pointsChange(a,b) {
    if (a==null||b==null) return 'Sem comparação';
    const delta=b-a;
    if (Math.abs(delta)<=Number.EPSILON*Math.max(a,b)*4) return '0,00 p.p.';
    if (Math.abs(delta)<.005) return (delta>0?'Alta':'Queda')+' &lt; 0,01 p.p.';
    return (delta>0?'+':'−')+decimals.format(Math.abs(delta))+' p.p.';
  }
  function trajectories(title,list) {
    const rows=list.map(([label,before,after])=>{
      const a=ratio(...before),b=ratio(...after);
      // As duas métricas usam a mesma escala. Zero tem ponto e base ausente não tem.
      const line=a==null||b==null?'':`<svg viewBox="0 0 100 100" preserveAspectRatio="none" focusable="false">
        <line x1="0" y1="${100-a}" x2="100" y2="${100-b}" vector-effect="non-scaling-stroke"/></svg>`;
      const point=(n,i)=>n==null?'':`<i class="om-y${i}" style="bottom:${n}%"></i>`;
      const value=(n,i)=>`<div class="om-year om-y${i}"><small>${years[i]}</small> <strong>${percentText(n)}</strong></div>`;
      return `<div class="om-track">
        <div class="om-measure"><span>${ui.esc(label)}</span><span>${pointsChange(a,b)}</span></div>
        <div class="om-points">
          ${value(a,0)}
          <div class="om-slope" aria-hidden="true">${line}${point(a,0)}${point(b,1)}</div>
          ${value(b,1)}
        </div>
      </div>`;
    });
    return `<figure class="om-trends"><figcaption>${title}<span>Escala de 0% a 100%</span></figcaption>${rows.join('')}</figure>`;
  }
  const overviewRows=({total,bi,fornecedor,crono,circuito,ambos,exclusivoBI,exclusivoFornecedor,sem,multi,status,pista,variasRedes})=>[
    ['Base',total],['Organização · BI',bi],['Organização · fornecedor',fornecedor],['Cronometragem · fornecedor',crono],
    ['Circuito cadastrado',circuito],['Ambas as fontes de organização',ambos],['Somente BI',exclusivoBI],
    ['Somente fornecedor',exclusivoFornecedor],['Sem organização nas duas fontes',sem],['Vários fornecedores de organização',multi],
    ['Organizador em branco',status[0]],['Texto genérico',status[1]],['Sem correspondência exata',status[2]],
    ['Padrão ambíguo ou inválido',status[3]],['Circuito só no título',pista],['Mais de um circuito',variasRedes]];
  function coverageCSV(f) {
    const out=[['Local','Seleção','Ano','Indicador','Provas','% das provas','Chegadas','% das chegadas','Total de provas','Total de chegadas']];
    for (const uf of f.uf?[f.uf]:allUF()) for (const year of coverage(model,{...f,uf})) {
      const t=year.total;
      for (const [name,v] of overviewRows(year)) out.push([loc(uf),scopes[f.scope],year.year,name,v.events,
        ratio(v.events,t.events),v.n,ratio(v.n,t.n),t.events,t.n]);
    }
    return out;
  }
  function overview() {
    const f=filters[0],[a,b]=coverage(model,f);
    const rows=overviewRows(a),next=overviewRows(b);
    const grid=(caption,start,end)=>ui.table(caption,['Indicador','Provas','% das provas','Chegadas','% das chegadas'],
      rows.slice(start,end).map(([label,x],i)=>{
        const y=next[start+i][1];
        return [label,arrow(x.events,y.events),pct(x.events,a.total.events)+' → '+pct(y.events,b.total.events),
          arrow(x.n,y.n),pct(x.n,a.total.n)+' → '+pct(y.n,b.total.n)];
      }));
    return `<p class="tt-lead">O Business identifica a organização pelo nome padronizado no BI ou pelo cadastro de fornecedores. Confira quanto do calendário cada fonte cobre antes de comparar os maiores organizadores.</p>
      ${controls(0,['uf','scope'])}
      ${ui.note(ui.period()+'. A UF é a sede do evento. Cada prova entra uma vez em cada indicador. As linhas podem se sobrepor.')}
      ${stats([[fmt(a.total.events),'Provas em 2025'],[fmt(b.total.events),'Provas em 2026'],
        [fmt(a.total.n),'Chegadas em 2025'],[fmt(b.total.n),'Chegadas em 2026']])}
      <div class="tt-split">
        ${trajectories('Organização identificada no BI',[['Provas',[a.bi.events,a.total.events],[b.bi.events,b.total.events]],
          ['Chegadas',[a.bi.n,a.total.n],[b.bi.n,b.total.n]]])}
        <div class="tt-comparison"><h3>O que fica sem atribuição?</h3>
          <p class="tt-read">Em 2026, ficaram sem nome padronizado no BI <b>${fmt(b.total.events-b.bi.events)} de ${fmt(b.total.events)} provas</b>.
            O cadastro de fornecedores identifica a organização em ${fmt(b.exclusivoFornecedor.events)} delas.</p>
          ${ui.note('A falta de um vínculo pode refletir o preenchimento do cadastro. Usamos o nome original exato e um único padrão específico do BI de cada ano. Uma mudança na cobertura pode alterar a concentração observada.')}
        </div></div>
      ${grid('Cobertura dos vínculos · 2025 → 2026',1,5)}
      <details><summary>Como os registros de organização se cruzam?</summary>
        ${grid('Presença em cada fonte · 2025 → 2026',5,9)}
        ${grid('Por que uma prova ficou sem padrão no BI?',10,14)}
        <p>As duas fontes podem apontar responsáveis diferentes. As grafias livres sem correspondência exata ficam de fora. Um nome genérico como “Prefeitura Municipal” poderia reunir cidades diferentes. Um mesmo padrão pode representar uma marca ou parceria.</p>
        <p>O cadastro distingue organização (tipo 1) e cronometragem (tipo 2). Uma empresa pode exercer os dois papéis. O site de resultados não determina o responsável. O vínculo de organização também pode vir de um preenchimento automático por palavras. Há ${arrow(a.multi.events,b.multi.events)} provas com vários fornecedores de organização, o que exige conferência antes de afirmar coorganização.</p>
      </details>
      <div class="tt-actions">${csv('cobertura',f.uf?'Cobertura local':'Brasil e UFs',()=>coverageCSV(f))}
        <a href="#organizadores-2">Conferir a concentração →</a></div>`;
  }


  const categories=['1 prova','2 a 4 provas','5 a 9 provas','10 ou mais'];
  const axes={events:'Provas',n:'Chegadas'};
  function percentages(x,axis,value) {
    const t=x.total[axis],v=x.assigned[axis];
    return v?[ratio(value,v),ratio(value,t),ratio(value+t-v,t)]:[null,null,null];
  }
  function sharesCSV(f) {
    const out=[['Local','Base','Fonte','Ano','Ativos',...categories,'Unidade','Até N maiores','Volume dos maiores',
      'Volume atribuído','Volume sem atribuição','Volume total','% atribuído no total','% dos maiores no atribuído',
      '% dos maiores no total','% máximo hipotético no total']];
    for (const uf of f.uf?[f.uf]:allUF()) for (const x of concentration(model,{...f,uf})) {
      for (const [axis,label] of Object.entries(axes)) for (const top of x.top) {
        const v=x.assigned[axis],t=x.total[axis];
        out.push([loc(uf),scopes[f.scope],sources[f.source],x.year,x.active,...x.distribution,label,top.k,
          v?top[axis]:null,v,t-v,t,ratio(v,t),...percentages(x,axis,top[axis])]);
      }
    }
    return out;
  }
  function shares() {
    const f=filters[1],values=concentration(model,f),[a,b]=values;
    const paired=f.scope==='pares'?values:concentration(model,{...f,scope:'pares'});
    const label=f.source==='bi'?'nomes padronizados':'fornecedores';
    const unit=f.source==='bi'?'Nomes ativos':'Fornecedores ativos';
    const series=Object.entries(axes).map(([axis,label])=>[label,...values.map(x=>[x.top[2][axis],x.assigned[axis]])]);
    const topTable=(axis,label)=>ui.table(label+' · maiores por ano',
      ['Até','Volume 2025 → 2026','% no atribuído','% no total','% máximo hipotético'],
      ranks.map((k,i)=>{
        const calc=values.map(x=>percentages(x,axis,x.top[i][axis]));
        return [k===1?'1 maior':k+' maiores',values.map(x=>x.assigned[axis]?volume(x.top[i][axis]):'—').join(' → '),
          ...calc[0].map((v,j)=>arrow(v,calc[1][j],percentText))];
      }));
    return `<p class="tt-lead">${b.assigned.n?`Em 2026, o grupo dos maiores (até 10) respondeu por <b>${pct(b.top[2].n,b.assigned.n)}</b> das chegadas atribuídas. O mesmo volume representa <b>${pct(b.top[2].n,b.total.n)}</b> de todas as chegadas da seleção.`:
        'Em 2026, a seleção não tem chegadas atribuídas. Confira a cobertura ou escolha outra fonte para comparar os maiores.'}</p>
      ${controls(1,['uf','scope','source'])}
      ${ui.note(sample(f)+' · '+ui.period()+'. As fontes são alternativas. A cobertura desigual e os vínculos automáticos limitam a comparação. Por isso, as posições individuais ficam fora do estudo.')}
      ${stats([[fmt(a.active),unit+' em 2025'],[fmt(b.active),unit+' em 2026'],
        [pct(a.assigned.n,a.total.n),'Chegadas atribuídas em 2025'],[pct(b.assigned.n,b.total.n),'Chegadas atribuídas em 2026']])}
      <div class="tt-split">
        ${trajectories('Até 10 maiores no volume atribuído',series)}
        <div class="tt-comparison"><h3>Nas mesmas provas</h3>
        ${paired[0].total.events?`<p class="tt-read">Com atribuição nos dois anos, há <b>${fmt(paired[0].total.events)} ${paired[0].total.events===1?'par':'pares'}</b>. Nesse conjunto, a parcela dos maiores (até 10) passou de <b>${paired.map(x=>pct(x.top[2].events,x.total.events)).join(' para ')}</b> das provas e de <b>${paired.map(x=>pct(x.top[2].n,x.total.n)).join(' para ')}</b> das chegadas.</p>`:
          ui.note('Nenhum par tem atribuição por esta fonte nos dois anos para a seleção.')}
        ${ui.note('O par exige chegadas em ambos os anos. O responsável pode ter mudado. A seleção reduz a influência da cobertura e descreve apenas esse grupo.')}
        </div>
      </div>
      ${ui.table('Base do cálculo · '+sources[f.source],['Ano','Provas','Atribuídas','Sem atribuição','Chegadas','Atribuídas','Sem atribuição'],
        values.map(x=>[x.year,...Object.keys(axes).flatMap(k=>[fmt(x.total[k]),fmt(x.assigned[k]),fmt(x.total[k]-x.assigned[k])])]))}
      ${ui.table('Em quantas provas aparece cada organizador?',['Atividade','Ativos em 2025','% em 2025','Ativos em 2026','% em 2026'],
        categories.map((name,i)=>[name,...values.flatMap(x=>[fmt(x.distribution[i]),pct(x.distribution[i],x.active)])]))}
      ${ui.note(`Contamos ${label} com pelo menos uma prova na seleção. A atividade considera cada vínculo distinto uma vez. ${f.source==='bi'?
        'O nome padronizado é a unidade observada. Uma marca pode envolver várias empresas e um nome pode reunir parceiros.':
        'Reunimos registros empresariais pelo mesmo número de CNPJ, quando utilizável. Nos demais casos, vale o identificador do fornecedor. Para calcular concentração, os fornecedores vinculados dividem igualmente uma prova e suas chegadas.'}`)}
      <details><summary>Ver a concentração por número de provas</summary>${topTable('events','Provas')}</details>
      <details><summary>Ver a concentração por número de chegadas</summary>${topTable('n','Chegadas')}</details>
      <p class="tt-read">Nas tabelas de concentração, o máximo hipotético atribui todas as lacunas aos maiores observados. A distância até esse máximo mostra a incerteza do cadastro. A participação real de mercado e o faturamento permanecem desconhecidos.</p>
      ${ui.note('Ordenamos separadamente por provas e por chegadas em cada ano. Se houver menos ativos que o limite, o cálculo inclui todos. Sem volume atribuído, o traço indica que não há base para calcular a concentração. Empates no limite têm o mesmo peso.')}
      <div class="tt-actions">${csv('concentracao',f.uf?'Concentração local':'Concentração por UF e Brasil',()=>sharesCSV(f))}
        <a href="#organizadores">Ver cobertura</a></div>`;
  }


  const presence=([a,b])=>a.events&&b.events?'Ambos os anos':a.events?'Só em 2025':'Só em 2026';
  const stageOf=({a,b})=>a&&b?'ambos':a?'2025':'2026';
  const counts=({years:[a,b]},key)=>[a[key].size,b[key].size];
  const common=(a,b)=>[...a].filter(k=>b.has(k)).length;
  function reach() {
    const f=filters[2],where=tagName(f.tag),fp=footprint(model,f);
    const [a,b]=fp.years,all=coverage(model,f);
    const kept=common(a.cities,b.cities),newCities=b.cities.size-kept,lost=a.cities.size-kept;
    const circuits=(f.tag?[[f.tag,where]]:directory()).map(([tag,label])=>({tag,label,fp:footprint(model,{...f,tag})}))
      .filter(x=>x.fp.years.some(y=>y.events));
    const growing=circuits.filter(x=>x.fp.years.every(y=>y.events)&&x.fp.years[1].cities.size>x.fp.years[0].cities.size);
    const gain=x=>x.fp.years[1].cities.size-x.fp.years[0].cities.size;
    const example=growing.sort((x,y)=>gain(y)-gain(x))[0];
    const byPlace=fp.cities.sort((x,y)=>x.uf.localeCompare(y.uf)||x.name.localeCompare(y.name,'pt-BR'));
    const placesTable=(caption,rows)=>ui.table(caption,['Sede','Presença','Provas','Chegadas'],rows.map(x=>
      [x.name?x.name+' · '+x.uf:x.key,presence(x.years),arrow(...x.years.map(y=>y.events)),arrow(...x.years.map(y=>y.n))]));
    const overviewCSV=()=>{
      const out=[['Local','Seleção','Circuito','Identificador','Ano','Provas vinculadas','Chegadas em provas vinculadas',
        'Municípios','UFs','Regiões','Provas sem município resolvido','Total de provas','Total de chegadas',
        'Municípios em ambos os anos','Provas em múltiplos circuitos na união',
        'Provas sem vínculo de circuito na base','Chegadas sem vínculo de circuito na base','Independência confirmada']];
      const items=f.tag?[{label:where,tag:f.tag,fp}]:[{label:where,tag:'',fp},...circuits];
      for (const item of items) item.fp.years.forEach((y,i)=>out.push([loc(f.uf),scopes[f.scope],item.label,item.tag,y.year,
        y.events,y.n,y.cities.size,y.states.size,y.regions.size,y.missing,all[i].total.events,all[i].total.n,
        common(item.fp.years[0].cities,item.fp.years[1].cities),item.tag?null:y.duplicate,
        all[i].total.events-all[i].circuito.events,all[i].total.n-all[i].circuito.n,'Sem informação']));
      return out;
    };
    const locationsCSV=()=>[['Local','Seleção','Circuito','Recorte','Região','UF','Sede','Código','Presença','Provas 2025',
      'Provas 2026','Chegadas 2025','Chegadas 2026'],...[...fp.regions,...byPlace].map(x=>
      [loc(f.uf),scopes[f.scope],where,x.name?'Município':'Região',x.region||x.key,x.uf,x.name,x.name?x.key:null,
        presence(x.years),...x.years.map(y=>y.events),...x.years.map(y=>y.n)])];
    const change=(key,label)=>{
      const [x,y]=counts(fp,key),both=common(a[key],b[key]);
      return [label,fmt(x),fmt(y),fmt(both),fmt(x-both),fmt(y-both)];
    };
    return `<p class="tt-lead">Uma prova pode aparecer em mais de um circuito. A visão conjunta conta cada prova uma vez. Os totais incluem todas as distâncias do evento, mesmo quando o circuito só reconhece uma delas.</p>
      ${controls(2,['uf','scope','tag'])}
      ${ui.note(ui.period()+' · '+sample(f)+'. Só entra o vínculo explícito com um cadastro do tipo circuito.')}
      ${stats([[fmt(a.events),'Provas vinculadas em 2025'],[fmt(b.events),'Provas vinculadas em 2026'],
        [fmt(a.n),'Chegadas nessas provas em 2025'],[fmt(b.n),'Chegadas nessas provas em 2026']])}
      <div class="tt-split">
        <figure><figcaption>Municípios com provas vinculadas<span>${ui.esc(where)}</span></figcaption>
          ${[['Só em 2025',lost],['Nos dois anos',kept],['Só em 2026',newCities]].map(([label,n])=>
            `<div class="tt-bar"><span>${label}</span><strong>${fmt(n)}</strong><i aria-hidden="true"><u style="width:${100*n/Math.max(1,lost,kept,newCities)}%"></u></i></div>`).join('')}
        </figure>
        <div class="tt-comparison"><h3>O que mudou no mapa?</h3>
          ${a.events||b.events?`<p class="tt-read">A presença passou de <b>${fmt(a.cities.size)} para ${fmt(b.cities.size)} municípios</b>.
            O saldo foi de <b>${ui.signed(newCities-lost)}</b> sedes, com ${fmt(newCities)} observadas apenas em 2026 e ${fmt(lost)} apenas em 2025.</p>`:
            ui.note('Não há provas vinculadas nesta seleção. Escolha outra UF ou outro circuito.')}
          ${ui.note(`Uma mudança de cadastro pode alterar o mapa. Provas sem município identificado entram nos totais, fora da contagem de sedes (${arrow(a.missing,b.missing)}).`)}
        </div>
      </div>
      ${ui.table('Presença territorial e de circuitos',['Recorte','2025','2026','Ambos','Só 2025','Só 2026'],
        [change('cities','Municípios'),change('states','UFs'),change('regions','Regiões'),change('tags','Circuitos')])}
      ${!f.tag&&example?`<p class="tt-read">Entre os circuitos presentes nos dois anos, um exemplo de expansão é <b>${ui.esc(example.label)}</b>, com ${arrow(...counts(example.fp,'cities'))} municípios e ${arrow(...example.fp.years.map(x=>x.n))} chegadas nas provas vinculadas.</p>`:''}
      ${fp.regions.length?placesTable('Por região · 2025 → 2026',fp.regions):''}
      ${byPlace.length?`<details><summary>Ver os ${fmt(byPlace.length)} municípios identificados</summary>
        ${placesTable('Sedes · 2025 → 2026',byPlace)}</details>`:''}
      ${!f.tag&&circuits.length?`<details><summary>Comparar os circuitos com provas nesta seleção</summary>
        ${ui.table('Por circuito · não somar as linhas',['Circuito','Provas','Chegadas','Municípios','UFs','Regiões'],
          circuits.map(({label,fp:x})=>[label,arrow(...x.years.map(y=>y.events)),arrow(...x.years.map(y=>y.n)),
            ...['cities','states','regions'].map(k=>arrow(...counts(x,k)))]))}
        ${ui.note(`Provas vinculadas a mais de um circuito no recorte de 2025 e 2026, respectivamente, ${arrow(a.duplicate,b.duplicate)}.`)}</details>`:''}
      <div class="om-context"><p class="tt-read">Prova independente ou vínculo desconhecido?</p>
        ${ui.note(`O cadastro não possui uma marcação de independência. Por isso, a ausência de vínculo fica como desconhecida. O quadro abaixo considera todos os circuitos da base selecionada, mesmo quando você consulta apenas um deles.`)}
        ${ui.table('Vínculos na seleção · 2025 → 2026',['Situação','Provas','Chegadas'],[
          ['Circuito confirmado',arrow(...all.map(y=>y.circuito.events)),arrow(...all.map(y=>y.circuito.n))],
          ['Vínculo desconhecido',arrow(...all.map(y=>y.total.events-y.circuito.events)),arrow(...all.map(y=>y.total.n-y.circuito.n))],
          ['Independência confirmada','Sem informação','Sem informação']])}
        ${ui.note(`Entre as provas sem vínculo, ${arrow(...all.map(y=>y.pista.events))} trazem “circuito” no título. São pistas para revisão.`)}
      </div>
      <div class="tt-actions">${csv('circuitos','Circuitos',overviewCSV)}
        ${csv('sedes','Regiões e municípios',locationsCSV)}
        <a href="#organizadores-4" data-om-follow>Conferir etapas desta seleção →</a></div>`;
  }


  function stageList() {
    const f=filters[3],all=stages(model,f),matched=all.filter(r=>r.a&&r.b);
    const changed=matched.filter(x=>x.changed).length;
    const side=k=>all.filter(x=>stageOf(x)===k);
    const onlyA=side('2025'),onlyB=side('2026');
    const candidates=onlyA.filter(x=>x.other),previous=onlyB.filter(x=>x.other);
    const list=all.filter(x=>!f.status||(f.status==='mudou'?x.changed:stageOf(x)===f.status));
    const order=r=>r.changed?0:r.a&&r.b?1:r.other?2:3;
    list.sort((x,y)=>order(x)-order(y)||x.tag.localeCompare(y.tag)||(x.a||x.b).data.localeCompare((y.a||y.b).data));
    const limit=10,last=Math.max(0,Math.ceil(list.length/limit)-1);
    f.page=Math.max(0,Math.min(last,f.page));
    const range=list.slice(limit*f.page,limit*(f.page+1));
    const info=r=>r.a&&r.b?(r.changed==null?'Título indisponível':r.changed?'Título diferente':'Título mantido'):
      (r.a?'Só em 2025':'Só em 2026')+(r.other?' · par sem este vínculo':' · sem par no mapa');
    const entry=e=>e?clean(e.nome)+' · '+e.data.split('-').reverse().join('/'):'—';
    const detail=e=>e?[e.id,clean(e.nome),e.data,e.n]:[null,null,null,null];
    const rowsCSV=()=>[['Circuito','Identificador','UF','Sede','Presença do vínculo','ID 2025','Prova 2025','Data 2025',
      'Chegadas 2025','ID 2026','Prova 2026','Data 2026','Chegadas 2026','ID do par sem este vínculo',
      'Título do par sem este vínculo','Data do par sem este vínculo','Chegadas no par sem este vínculo','Provas','Filtro'],
      ...list.map(r=>[tagName(r.tag),r.tag,(r.a||r.b).uf,(r.a||r.b).cidade,info(r),...detail(r.a),...detail(r.b),
        ...detail(r.other),scopes[f.scope],statuses[f.status]])];
    // Uma mesma prova pode ter mais de um circuito em comum com seu par.
    const distinct=new Map(matched.map(({a,b})=>[a.id,[a,b]]));
    const volumes=[0,1].map(i=>[...distinct.values()].reduce((n,pair)=>n+pair[i].n,0));
    return `<p class="tt-lead">Uma etapa é recorrente quando as duas edições de uma prova comparável estão vinculadas ao mesmo circuito. A consulta permite conferir as datas, as mudanças de título e os vínculos ausentes.</p>
      ${controls(3,['uf','scope','tag'])}
      ${ui.note(ui.period()+'. Cada associação entre prova e circuito conta uma vez por ano. Uma prova pode pertencer a mais de um circuito.')}
      ${stats([[fmt(matched.length+onlyA.length),'Vínculos em 2025'],[fmt(matched.length+onlyB.length),'Vínculos em 2026'],
        [fmt(matched.length),'Recorrentes no mesmo circuito'],[fmt(changed),'Recorrentes com título diferente']])}
      ${distinct.size?`<p class="tt-read">Em <b>${fmt(distinct.size)} pares de provas</b> com ao menos um circuito em comum, foram <b>${arrow(...volumes)}</b> chegadas, contando cada prova uma única vez.</p>`:
        ui.note('Nenhum par do mapa anual tem o mesmo vínculo nos dois anos nesta seleção.')}
      ${ui.note(`Vínculos registrados só em 2025 somam ${fmt(onlyA.length)}. Entre eles, ${fmt(candidates.length)} têm uma edição pareada em 2026 sem esse vínculo. No sentido inverso, são ${fmt(previous.length)} de ${fmt(onlyB.length)}. A ausência no mapa pode refletir falta de resultados, mudança de cadastro ou de data. Não comprova estreia ou encerramento.`)}
      <div class="tt-toolbar">${controls(3,['status'])}
        <span aria-live="polite">${fmt(list.length)} registros na consulta</span></div>
      <div class="om-stages">${range.length?ui.table('Etapas · '+tagName(f.tag),['Circuito','Sede','Situação','Edição de 2025','Chegadas','Edição de 2026','Chegadas','Par sem este vínculo¹'],
        range.map(r=>[tagName(r.tag),(r.a||r.b).cidade+' · '+loc(scopeOf(r.a||r.b)),info(r),entry(r.a),fmt(r.a?.n),
          entry(r.b),fmt(r.b?.n),entry(r.other)])):ui.note('Nenhuma etapa com esses filtros. Escolha outro circuito, UF ou situação.')}</div>
      <div class="tt-actions">${list.length?`<button type="button" data-om-turn="-1" ${f.page===0?'disabled':''}>← Anterior</button>
        <span>Página ${f.page+1} de ${last+1}</span><button type="button" data-om-turn="1" ${f.page===last?'disabled':''}>Próxima →</button>`:''}
        ${csv('etapas','Etapas filtradas',rowsCSV)}</div>
      ${ui.note('¹ O par consta no mapa de edições, mas sem vínculo registrado com esse circuito na outra data. O traço indica ausência de registro na coluna. O CSV contém todas as páginas da consulta.')}
      <details><summary>Como conferimos os títulos e as edições?</summary>
        <p>Partimos dos pares do Panorama, que exigem chegadas nos dois anos. Um grupo de edições da mesma prova não é um circuito. Conferimos o mesmo identificador de circuito nos dois lados, independentemente da grafia do título.</p>
        <p>Para comparar títulos, desconsideramos caixa, acentos, pontuação, ano e ordinal de edição. Mantemos o número da etapa e as distâncias. Uma diferença de título indica um caso a examinar, sem afirmar mudança de marca.</p>
      </details>`;
  }


  const pages=[
    ['Quem organiza as provas?','Organização e cronometragem',overview],
    ['Quanto concentram os maiores organizadores?','Concentração de mercado',shares],
    ['Onde os circuitos estão presentes?','Circuitos e alcance territorial',reach],
    ['Quais etapas se repetem?','Recorrência das etapas',stageList]
  ];
  function draw(panel,el) {
    const y=el?.getBoundingClientRect().top;
    panel.innerHTML=pages[Number(panel.dataset.omPanel)][2]();
    if (!el) return;
    const target=el.dataset.omKey?'[data-om-key="'+el.dataset.omKey+'"]':'[data-om-turn="'+el.dataset.omTurn+'"]';
    let next=panel.querySelector(target);
    if (next?.disabled) next=panel.querySelector('[data-om-turn]:enabled');
    if (next) {
      next.focus({preventScroll:true});
      window.scrollBy({top:next.getBoundingClientRect().top-y,behavior:'instant'});
    }
  }
  main.addEventListener('change',event=>{
    const el=event.target;
    if (!el.matches('select[data-om-key]')) return;
    const panel=el.closest('[data-om-panel]'),f=filters[Number(panel.dataset.omPanel)];
    f[el.dataset.omKey]=el.value;
    if ('page' in f) f.page=0;
    draw(panel,el);
  });
  main.addEventListener('click',event=>{
    const el=event.target.closest('[data-om-csv],[data-om-turn],[data-om-follow]');
    if (!el) return;
    if (el.hasAttribute('data-om-follow')) {
      filters[3]={...initial()[3],...filters[2]};
      draw(main.querySelector('[data-om-panel="3"]'));
    } else if (el.dataset.omCsv) {
      const key=el.dataset.omCsv;
      ui.csv('organizadores-'+key+'-'+model.edition,downloads[key]());
    } else {
      filters[3].page+=Number(el.dataset.omTurn);
      draw(el.closest('[data-om-panel]'),el);
    }
  });

  window.OrganizadoresAnual=function(context) {
    const {root,section,data}=context;
    const target=root.getElementById('comparador-3')||root.getElementById('representatividade-6')||root.getElementById('panorama-7');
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
    template.innerHTML=pages.map(([text,,render],i)=>section(i?'organizadores-'+(i+1):'organizadores','01',text,'',
      `<div data-om-panel="${i}">${render()}</div>`)).join('');
    Array.from(template.content.children).forEach((el,i)=>{
      el.classList.add('tt-geo','om-study');
      el.dataset.label=pages[i][1];
    });
    target.after(template.content);
  };
})();
