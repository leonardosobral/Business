(function () {
  'use strict';
  const main=document.getElementById('content');
  const sizes=['1 a 99','100 a 499','500 a 999','1.000 a 4.999','5.000 ou mais'];
  const kinds={capital:'Capital',interior:'Interior · todos',metro:'Interior de RM ou Ride',outras:'Demais municípios'};
  const typeNames={rua:'Rua',trail:'Trail',treino:'Treino',triatlo:'Triatlo'};
  const ages=['Até 19 anos','20 a 29 anos','30 a 39 anos','40 a 49 anos','50 a 59 anos','60 a 69 anos','70 anos ou mais'];
  const kmKeys=[5,10,21,42];
  const axes=['Visão geral','Distâncias','Idade'];
  const metrics=[
    ['n','Chegadas','n',0],['growth','Crescimento','growth',0],['female','Participação feminina','pct',0],
    ['price','Menor preço geral','cash',0],['coverage','Cobertura de idade','pct',0],
    ...kmKeys.map(k=>['km'+k,k+' km','pct',1]),['other','Demais distâncias','pct',1],
    ...ages.map((v,i)=>['age'+i,v,'pct',2])
  ];
  const ageMin=80;
  const total=(rows,key)=>rows.reduce((s,r)=>s+r[key],0);
  const sizeOf=n=>n>0?String([100,500,1000,5000].filter(x=>n>=x).length):null;
  const percent=(n,d)=>d?100*n/d:null;
  const change=(a,b)=>a&&b?percent(b-a,a):null;
  const number=new Intl.NumberFormat('pt-BR',{maximumFractionDigits:2});
  const currency=new Intl.NumberFormat('pt-BR',{currency:'BRL',style:'currency'});
  const num=n=>Number.isFinite(n)?number.format(n):'—';
  const format=(n,unit)=>!Number.isFinite(n)?'—':unit==='cash'?currency.format(n):
    (unit==='growth'&&n>0?'+':'')+num(n)+(unit==='pct'||unit==='growth'?'%':'');
  const day=s=>s.split('-').reverse().join('/');
  const humanType=t=>typeNames[t]||t||'Sem modalidade';
  const sortNames=(a,b)=>a.localeCompare(b,'pt-BR');

  // Uma prova vale uma observação. Interpolação linear na série ordenada, sem arredondar os dados.
  function describe(values,target) {
    const xs=values.filter(Number.isFinite).sort((a,b)=>a-b),n=xs.length;
    const out={n,q1:null,median:null,q3:null,below:null,equal:null,percentile:null,flag:n<5?'insuficiente':n<20?'pequena':'regular'};
    if (n<5) return out;
    const q=p=>{
      const x=p*(n-1),i=Math.floor(x);
      return xs[i]+(x-i)*(xs[Math.ceil(x)]-xs[i]);
    };
    out.q1=q(.25);out.median=q(.5);out.q3=q(.75);
    if (Number.isFinite(target)) {
      out.below=0;out.equal=0;
      for (const value of xs) {
        if (value===target) out.equal++;
        else if (value<target) out.below++;
      }
      out.percentile=percent(out.below+out.equal/2,n);
    }
    return out;
  }

  // A seleção de crescimento não condiciona a amostra ao porte que a prova conseguiu atingir.
  function groups(rows,target,filters,wide=false) {
    const f=filters,current=[],growth=[];
    const size=f.size==='auto'?sizeOf(target.n):f.size;
    const base=f.base==='auto'?sizeOf(target.prev):f.base;
    for (const r of rows) {
      if (r.id===target.id||!r.n||(f.type&&r.type!==f.type)) continue;
      if (!wide) {
        if ((f.region&&r.region!==f.region)||(f.uf&&r.uf!==f.uf)||(f.month&&r.month!==Number(f.month))||
            (f.band&&r.band!==Number(f.band))||!f.km.every(k=>r.km.has(k))) continue;
        if (f.kind&&(f.kind==='interior'?!['metro','outras'].includes(r.kind):r.kind!==f.kind)) continue;
      }
      if (size===''||size===sizeOf(r.n)) current.push(r);
      if (r.prev>0&&(base===''||base===sizeOf(r.prev))) growth.push(r);
    }
    return {current,growth};
  }

  function prepare({data,eventos,pares,corte,edicao}) {
    const {territorio:t,precos_anual:p,panorama_crescimento:g,meta}=data;
    if (!t?.comparador||!p?.disponivel||!g?.escopo||!meta?.anual_r2||
        [g.edicao,p.edicao,t.edicao,data.anual_publicacao?.edicao].some(id=>id!==edicao)||
        [meta.corte,t.corte,p.corte].some(d=>d!==corte)||p.geral!==meta.inscricoes_geral.execucao||
        g.pareamento!==meta.anual_r2.pares_execucao) return;
    const types=new Map(),previous=new Map(pares.map(([a,b])=>[b.id,a])),prices=new Map();
    for (const [kind,,,ids] of g.escopo) for (const id of ids) types.set(id,kind);
    for (const [id,cents] of p.ofertas) prices.set(id,Math.min(prices.get(id)??Infinity,cents));
    const details=new Map(t.comparador.map(([id,age,dist])=>[id,{age,dist}]));
    const rows=[],allKm=new Set();
    for (const e of eventos) {
      if (e.ano!==2026||!e.n) continue;
      const extra=details.get(e.id),a=previous.get(e.id);
      if (!extra||!types.has(e.id)||extra.age.length!==8||total(extra.dist,1)!==e.n||
          extra.age.reduce((s,n)=>s+n,0)!==e.n) return;
      const known=e.n-extra.age[7];
      const row={id:e.id,name:e.nome.replace(/\s+/g,' ').trim(),city:e.cidade,date:e.data,region:e.region,uf:e.uf,
        kind:!e.chave?'':e.capital?'capital':e.rm?'metro':'outras',band:e.band,month:e.month+1,type:types.get(e.id),
        n:e.n,prev:a?.n??null,prevId:a?.id??null,growth:change(a?.n,e.n),female:percent(e.f,e.n),
        price:prices.has(e.id)?prices.get(e.id)/100:null,coverage:percent(known,e.n),km:new Set(),
        search:ui.normal(e.nome+' '+e.cidade+' '+e.uf+' '+e.id)};
      const volumes=new Map();
      for (const [km,n] of extra.dist) {
        const k=Math.floor(km);
        if (k>0) {row.km.add(k);allKm.add(k);}
        volumes.set(k,(volumes.get(k)||0)+n);
      }
      let other=e.n;
      for (const k of kmKeys) {
        const n=volumes.get(k)||0;
        row['km'+k]=percent(n,e.n);
        other-=n;
      }
      row.other=percent(other,e.n);
      ages.forEach((_,i)=>row['age'+i]=row.coverage>=ageMin?percent(extra.age[i],known):null);
      rows.push(row);
    }
    if (details.size!==rows.length||rows.length!==t.comparador.length||!rows.length||
        rows.length!==meta.anual_r2.pares.calendario[2026].com_concluintes||
        total(rows,'n')!==meta.anual_r2.pares.calendario[2026].participacoes||
        rows.filter(r=>r.prev).length!==pares.length||prices.size!==meta.inscricoes_geral.analisadas) return;
    rows.sort((a,b)=>b.n-a.n||a.id-b.id);
    const states=new Map(window.MalhaBrasil.states.map(s=>[s.uf,s.region]));
    const unique=values=>[...new Set(values.filter(Boolean))].sort(sortNames);
    return {data,rows,edicao,corte,states,regions:unique([...states.values()]),byId:new Map(rows.map(r=>[r.id,r])),
      types:unique(rows.map(r=>r.type)),km:[...allKm].sort((a,b)=>a-b)};
  }

  const clean=()=>({region:'',uf:'',kind:'',band:'',month:'',type:'',km:[],size:'auto',base:'auto'});
  const manual=()=>({prev:'800',n:'920'});
  const title=c=>c.name+' · '+(c.city||'Sem município')+' / '+(c.uf||'—');
  const quote=value=>ui.esc(String(value??''));
  const button=(name,text,active)=>`<button type="button" data-cp-action="${name}"${active==null?'':' aria-pressed="'+active+'"'}>${text}</button>`;
  const download=(key,text)=>`<button type="button" data-cp-csv="${key}">${text} ↓</button>`;
  const select=(key,label,value,options,first='')=>`<label>${label}<select data-cp="${key}">${first?ui.option('',first,value):''}${options.map(([k,v])=>ui.option(k,v,value)).join('')}</select></label>`;
  const link=(i,text)=>`<a href="#comparador${i>1?'-'+i:''}">${text} →</a>`;
  const market=c=>c.kind==='metro'||c.kind==='outras'?'interior':c.kind;
  const sizeLabel=(value,n)=>value===''?'Todos os portes':value==='auto'?(sizes[sizeOf(n)]||'Sem base')+' · automático':sizes[value];
  const dateLabels=()=>ui.months.map((m,i)=>[i+1,m]);
  const allMonths='Todos os meses';
  const modeName=c=>c.id==null?'Simulação':title(c);
  const flags={regular:'20 ou mais',pequena:'Amostra pequena',insuficiente:'Base insuficiente'};
  let ui,model,state;
  const fresh=()=>({id:null,values:manual(),filters:clean(),query:'',wide:false,tab:0,group:'current',expanded:false,page:0,details:false});
  const active=()=>state.id==null?null:model.byId.get(state.id);
  const example=()=>model.byId.get(45022)||model.rows.find(r=>r.price!=null&&r.prev)||model.rows[0];
  function choose(row) {
    state.id=row.id;
    state.query='';
    state.filters={...clean(),type:row.type,uf:row.uf||'',kind:market(row),band:row.band==null?'':String(row.band)};
    state.wide=state.expanded=false;state.page=0;
  }
  function simulation() {
    const row={id:null},errors=[];
    for (const [k,text] of Object.entries(state.values)) {
      if (!text.trim()) continue;
      const count=k==='n'||k==='prev',price=k==='price';
      const value=Number(text.trim().replace(',','.'));
      if (!(count?/^\d+$/:/^\d+(?:[.,]\d{1,2})?$/).test(text.trim())||
          !Number.isFinite(value)||value>(count||price?100000000:100)||(count&&value<1)) {
        errors.push(count?'Use chegadas inteiras positivas, sem separador de milhar.':price?'Informe um preço em reais, sem separador de milhar.':'Use percentuais de 0 a 100 com até duas casas decimais.');
      } else row[k]=value;
    }
    if (!row.n) errors.push('Informe as chegadas de 2026 para comparar.');
    row.growth=change(row.prev,row.n);
    for (const [keys,category] of [[kmKeys.map(k=>'km'+k),'distância'],[ages.map((_,i)=>'age'+i),'idade']]) {
      const sum=keys.reduce((n,k)=>n+(row[k]??0),0);
      // Cada percentual informado com duas casas pode diferir em até 0,005 ponto.
      const tolerance=keys.filter(k=>row[k]!=null).length*.005+1e-9;
      if (sum>100+tolerance) errors.push('As parcelas por '+category+' ultrapassam 100%.');
      if (category==='distância'&&keys.every(k=>row[k]!=null)) row.other=Math.max(0,Number((100-sum).toFixed(2)));
      if (category==='idade'&&keys.some(k=>row[k]!=null)) {
        if (row.coverage==null) errors.push('Informe a cobertura da idade para comparar faixas etárias.');
        if (row.coverage<ageMin) keys.forEach(k=>row[k]=null);
        if (keys.every(k=>row[k]!=null)&&sum<100-tolerance) errors.push('Se preencher as sete idades, a soma deve alcançar 100% após arredondamento.');
      }
    }
    return {row,error:errors[0]};
  }

  function comparison() {
    const {row:target,error}=active()?{row:active()}:simulation();
    if (error) return {error};
    const f=state.filters,canExpand=!!(f.region||f.uf||f.band||f.kind||f.month||f.km.length);
    const views=[false];
    if (canExpand&&state.wide) views.push(true);
    const samples=views.map(wide=>{
      const sets=groups(model.rows,target,f,wide);
      const results=metrics.map(([key,label,unit,tab])=>{
        const rows=key==='growth'?sets.growth:sets.current;
        return {key,label,unit,tab,value:target[key]??null,base:rows.length,...describe(rows.map(r=>r[key]),target[key])};
      });
      const overall=change(total(sets.growth,'prev'),total(sets.growth,'n'));
      return {...sets,wide,name:wide?'Ampliada':'Original',results,overall};
    });
    return {target,samples,canExpand};
  }

  function criteria(target,wide) {
    const f=state.filters;
    return [['Comparação',wide?'Ampliada':'Original'],['Prova',modeName(target)],['ID 2026',target.id],['ID 2025',target.prevId],
      ['Própria prova',target.id?'Excluída pelo ID':'Simulação sem exclusões'],['Chegadas 2025',target.prev],['Chegadas 2026',target.n],
      ['Porte atual · 2026',sizeLabel(f.size,target.n)],['Porte inicial · 2025',sizeLabel(f.base,target.prev)],
      ['Modalidade',f.type?humanType(f.type):'Todas'],['Região',!wide&&f.region||'Todas'],['UF',!wide&&f.uf||'Todas'],
      ['Sede',!wide&&kinds[f.kind]||'Todas'],['População',!wide&&ui.sizes[f.band]||'Todas as faixas'],
      ['Mês',!wide&&ui.months[Number(f.month)-1]||allMonths],['Distâncias em km',!wide&&f.km.length?f.km.join(' + '):'Todas']];
  }
  function matches() {
    const q=ui.normal(state.query),rows=model.byId.has(Number(q))?[model.byId.get(Number(q))]:q?model.rows.filter(r=>r.search.includes(q)):model.rows;
    const shown=rows.slice(0,60);
    if (!q&&!shown.includes(active())) shown.unshift(active());
    const text=!q?'Busque entre '+num(rows.length)+' provas ou escolha uma das maiores.':
      rows.length>shown.length?'Primeiras '+shown.length+' de '+num(rows.length)+' por volume. Refine a busca.':
      rows.length===1?'Uma prova encontrada.':num(rows.length)+' provas encontradas.';
    return `<span role="status">${text}</span>${select('race','Escolha uma prova de 2026',q?'':state.id,shown.map(r=>[r.id,title(r)+' · '+num(r.n)+' chegadas · ID '+r.id]),'Selecionar…')}`;
  }
  function fields() {
    const field=(key,title,required=false)=>`<label>${title}<input type="text" inputmode="${key==='n'||key==='prev'?'numeric':'decimal'}" data-cp-number="${key}" maxlength="13" autocomplete="off" value="${quote(state.values[key])}"${required?' required':''}></label>`;
    return `<div class="tt-query">${field('n','Chegadas em 2026',true)}${field('prev','Chegadas em 2025')+field('female','Feminino (%)')+field('price','Preço geral (R$)')}</div>
      <details data-cp-details${state.details?' open':''}><summary>Informar distâncias e faixas etárias da simulação</summary>
      ${ui.note('Distância usa a parcela de todas as chegadas. A idade usa a parcela entre as chegadas com faixa identificada. Informe a cobertura para comparar as idades. Campos em branco permanecem sem valor.')}
      <div class="tt-query">${kmKeys.map(k=>field('km'+k,k+' km (%)')).join('')}</div>
      <div class="tt-query">${field('coverage','Idade identificada (%)')+ages.map((a,i)=>field('age'+i,a+' (%)')).join('')}</div></details>
      ${ui.note('Somente as chegadas de 2026 são obrigatórias. Use vírgula para os decimais. A simulação fica nesta página e não exclui nenhuma prova da referência. Para excluir sua prova, selecione o cadastro.') }`;
  }
  function raceHeader(r) {
    const legs=[...r.km].sort((a,b)=>a-b).map(k=>k+' km').join(' · ');
    return `<div class="cp-picked"><p class="tt-lead"><b>${quote(r.name)}</b></p>
      <p>${quote(r.city)} / ${quote(r.uf)} · ${day(r.date)} · ${quote(humanType(r.type))} · ID ${r.id}</p>
      <p>${num(r.n)} chegadas em 2026 · ${r.prev?num(r.prev)+' em 2025 (ID '+r.prevId+')':'Sem par em 2025'}${legs?' · '+legs:''}</p></div>
      ${ui.note('A própria prova fica fora das duas referências. Ao escolher uma prova, sugerimos a mesma UF, capital ou interior, faixa populacional, modalidade e os portes de cada ano. Ajuste os filtros abaixo.')}`;
  }
  function controls() {
    const f=state.filters;
    const sizeOptions=[['auto','Automático'],['','Todos os portes'],...sizes.entries()];
    const pick=(key,name,opts,all)=>select(key,name,f[key],opts,all);
    const options=items=>items.map(v=>[v,v]);
    const states=ui.ufs.filter(uf=>!f.region||model.states.get(uf)===f.region);
    const kmList=[...new Set([5,10,21,42,...f.km])];
    return `<h3>Quais provas entram na referência?</h3><div class="tt-query">
      ${pick('region','Região',options(model.regions),'Todas')+pick('uf','UF',options(states),'Todas')+
        pick('kind','Tipo de sede',Object.entries(kinds),'Todas as sedes')+pick('band','Habitantes · IBGE 2025',[...ui.sizes.entries()],'Todas as faixas')+
        pick('month','Mês de encerramento',dateLabels(),allMonths)+pick('type','Modalidade',model.types.map(t=>[t,humanType(t)]),'Todas')+
        pick('size','Porte em 2026',sizeOptions)+pick('base','Porte inicial em 2025',sizeOptions)}</div>
      <div class="cp-km"><fieldset><legend>Distâncias com chegadas · exigir todas as marcadas</legend>
      ${kmList.map(k=>`<label><input type="checkbox" data-cp-km="${k}"${f.km.includes(k)?' checked':''}> ${k} km</label>`).join('')}</fieldset>
      ${select('extra','Outra distância','',model.km.filter(k=>!kmList.includes(k)).map(k=>[k,k+' km']),'Adicionar…')}</div>
      ${ui.note('Os filtros de local, mês, modalidade e distância usam 2026. O porte usa as chegadas da prova inteira no ano indicado. Para 5 km, por exemplo, entram percursos de 5 até menos de 6 km.')}
      <div class="tt-actions">${button('clear','Limpar filtros')}${button('local','Exemplo · interior de SP')}</div>`;
  }
  function setup() {
    const r=active();
    return `<p class="tt-lead">Compare sua prova com outras do mesmo porte. Escolha um evento do estudo ou simule seus números para ver onde ficam na distribuição.</p>
      <div class="tt-tabs">${button('real','Escolher prova',!!r)+button('manual','Simular',!r)+button('example','Exemplo · 800 → 920')}</div>
      ${r?`<div class="cp-search"><label>Buscar por nome, cidade, UF ou ID<input type="search" autocomplete="off" placeholder="Nome ou código da prova" data-cp-search value="${quote(state.query)}"></label><div data-cp-matches>${matches()}</div></div>${raceHeader(r)}`:fields()}
      <div data-cp-filters>${controls()}</div><div aria-live="polite" data-cp-summary>${summary()}</div>`;
  }
  function summary() {
    if (result.error) return `<p role="alert" class="cp-warning">${quote(result.error)}</p>`;
    const {target,samples:[s]}=result;
    return `<div class="cp-summary"><div><strong>${num(s.current.length)}</strong><span>Provas de referência · perfil de 2026<br>${sizeLabel(state.filters.size,target.n)}</span></div>
      <div><strong>${num(s.growth.length)}</strong><span>Pares · crescimento a partir de 2025<br>${sizeLabel(state.filters.base,target.prev)}</span></div></div>
      ${!target.prev&&state.filters.base==='auto'?ui.note('Sem volume anterior, o porte inicial automático fica sem base. Escolha um porte em 2025 para consultar o grupo, ainda que sua variação esteja ausente.'):''}
      <div class="tt-actions">${link(2,'Ver a ficha comparativa')+link(3,'Conferir as provas')}</div>`;
  }

  let result;
  function caption(wide=false) {
    const r=result.target,f=state.filters;
    const labels=[f.type?humanType(f.type):'Todas as modalidades'];
    if (wide||(!f.uf&&!f.region)) labels.push('Brasil');
    if (!wide) labels.push(f.region,f.uf,kinds[f.kind],ui.sizes[f.band],ui.months[Number(f.month)-1],
      f.km.map(n=>n+' km').join(' + '));
    const size=sizeLabel(f.size,r.n),base=sizeLabel(f.base,r.prev);
    const text=(size===base?'Porte nos dois anos · '+size:'Porte 2026 · '+size+' / Porte 2025 · '+base);
    return `<p class="tt-lead"><b>${quote(modeName(r))}</b> · ${num(r.n)} chegadas em 2026${r.prev?' · '+format(r.growth,'growth')+' desde 2025':''}</p>
      ${ui.note(quote(text+' / '+labels.filter(Boolean).join(' · '))+
        (r.id?' · A própria prova foi excluída.':' · Nenhuma prova excluída.'))}`;
  }
  function insight(s) {
    const g=s.results[1],n=s.results[0];
    const row=g.percentile!=null?g:n;
    if (row.percentile==null) return ui.note('Sem referência suficiente para posicionar a prova em volume ou crescimento. Confira as contagens e ajuste o recorte.');
    const growth=row===g;
    return `<div class="cp-insight"><div><strong>${format(row.value,row.unit)}</strong>
        <span>${growth?'Crescimento da prova':'Chegadas na prova'}</span></div>
        <div><p>${growth?'A variação':'O volume'} ficou acima de <b>${num(row.below)} de ${num(row.n)}</b> provas${row.equal?', com '+num(row.equal)+(row.equal===1?' empate':' empates'):', sem empates'}.
          A metade central ficou entre <b>${format(row.q1,row.unit)}</b> e <b>${format(row.q3,row.unit)}</b>.</p>
        ${growth?`<p>A mediana das variações foi <b>${format(g.median,'growth')}</b>. Somando as chegadas dos pares antes de calcular a taxa, a variação foi ${format(s.overall,'growth')}.</p>`:''}
        ${row.flag==='pequena'?'<p class="cp-warning">Amostra pequena. Leia com cautela.</p>':''}</div></div>`;
  }
  function indicatorTable(s) {
    const rows=s.results.filter(row=>row.tab===state.tab);
    const body=rows.map(r=>{
      const cell=n=>`<td>${format(n,r.unit)}</td>`;
      const rank=r.percentile==null?'—':`<b>${num(r.percentile)}</b><span class="cp-scale" aria-hidden="true"><i style="left:${r.percentile}%"></i></span>`;
      const note=r.flag==='regular'?'':`<small class="cp-warning">${flags[r.flag]}</small>`;
      return `<tr data-cp-metric="${r.key}"><th scope="row">${r.label}${note}</th>
        ${cell(r.value)}<td>${num(r.n)} / ${num(r.base)}</td>${cell(r.q1)+cell(r.median)+cell(r.q3)}
        <td>${rank}</td><td>${num(r.below)}</td><td>${num(r.equal)}</td></tr>`;
    }).join('');
    return `<div class="tt-scroll" tabindex="0" role="region" aria-label="Comparação ${s.name}"><table class="cp-results">
      <caption>${s.name} · ${axes[state.tab]}${s.wide?' · mesmos portes e modalidade, Brasil inteiro':''}</caption>
      <thead><tr>${['Indicador','Sua prova','Com dado / grupo','Q1','Mediana','Q3','Percentil','Abaixo','Iguais'].map(x=>`<th scope="col">${x}</th>`).join('')}</tr></thead>
      <tbody>${body}</tbody></table></div>`;
  }
  const help=[
    'Cada prova contribui uma vez. Chegadas, parcela feminina, preço e cobertura de idade usam o porte de 2026. O crescimento compara os pares pelo porte inicial de 2025 e inclui as mudanças de percurso. O preço é o menor anúncio geral ou adulto por prova, independentemente da distância, kit e lote. Não representa o valor pago.',
    'Cada parcela usa todas as chegadas da prova. Agrupamos pelo quilômetro inteiro em todas as modalidades. As demais distâncias incluem os registros fora das quatro faixas. Se uma prova não teve chegadas em uma faixa, o zero entra no cálculo. As medianas das cinco parcelas podem não somar 100%.',
    'A parcela de cada faixa usa apenas as chegadas com idade identificada. Para reduzir o efeito de lacunas, exigimos pelo menos 80% de cobertura na prova, inclusive na simulação. Confira a cobertura na visão geral. As faixas seguem a classificação do Panorama.'
  ];
  const invalid=()=>`<p class="cp-warning">${quote(result.error)}</p>${link(1,'Corrigir os valores')}`;
  function score() {
    if (result.error) return invalid();
    const {samples,canExpand}=result,s=samples[0];
    const thin=s.results.filter(r=>r.n<20).length;
    return `${caption()}${insight(s)}
      <div class="tt-tabs">${axes.map((text,i)=>button('tab'+i,text,state.tab===i)).join('')}</div>
      ${ui.note(help[state.tab])}
      ${state.tab===2&&result.target.coverage!=null&&result.target.coverage<ageMin?ui.note('A prova tem '+format(result.target.coverage,'pct')+' de idade identificada. Abaixo de 80%, mostramos somente o grupo de referência para as faixas.') : ''}
      ${samples.map(indicatorTable).join('')}
      ${ui.note('O percentil vai de 0 a 100. Conta as provas abaixo do seu valor e metade dos empates. Q1 e Q3 delimitam os 50% centrais. Com menos de 5 observações, a referência fica oculta. De 5 a 19, sinalizamos amostra pequena. O traço na sua prova indica um dado ausente ou sem cobertura suficiente.')}
      <div class="cp-expand">
        <p>${thin?'Há '+num(thin)+' de '+metrics.length+' indicadores com menos de 20 observações no recorte original. ':' '}${canExpand?
        'A ampliação mantém os dois portes e a modalidade. Retira os filtros de território, população, mês e distância, mantendo o recorte original à vista.':
        'O recorte já abrange todo o Brasil, sem restrição de mês ou distância. Para ampliar, mude o porte ou a modalidade.'}</p>
        ${canExpand?button('wide',state.wide?'Ocultar ampliação':'Comparar também com o Brasil',state.wide):''}
      </div>
      <div class="tt-actions">${download('indicadores','Todos os indicadores em CSV')+link(1,'Ajustar filtros')+link(3,'Conferir o grupo')}</div>`;
  }

  const dateName=r=>day(r.date)+' · '+r.uf;
  function list() {
    if (result.error) return invalid();
    const s=result.samples[state.expanded?1:0]||result.samples[0],isPair=state.group==='growth';
    const all=[...s[state.group]],pages=Math.ceil(all.length/10);
    if (isPair) all.sort((a,b)=>b.growth-a.growth||a.id-b.id);
    state.page=Math.max(0,Math.min(pages-1,state.page));
    const start=state.page*10;
    const table=all.length?ui.table(s.name+' · '+(isPair?'Variação das provas pareadas':'Volume de 2026'),
      ['Prova','ID 2026','Sede','Data final','Chegadas 2025','Chegadas 2026','Variação','Preço geral'],
      all.slice(start,start+10).map(r=>[r.name,String(r.id),r.city,dateName(r),num(r.prev),num(r.n),format(r.growth,'growth'),format(r.price,'cash')])):
      '<p class="tt-note">Nenhuma prova neste grupo. Ajuste os filtros para conferir outras referências.</p>';
    return `${caption(s.wide)}<div class="tt-toolbar">${select('group','Grupo de referência',state.group,[['current','Perfil de 2026'],['growth','Crescimento desde 2025']])}
      ${result.samples.length>1?select('version','Recorte',s.wide?'1':'0',[['0','Original'],['1','Ampliado']]):''}
      <span role="status"><b>${num(all.length)}</b> provas · ${isPair?'porte de 2025':'porte de 2026'}</span></div>
      ${pages>1?`<div class="tt-actions"><button type="button" data-cp-page="-1" ${start?'':'disabled'}>← Anterior</button>
        <span>Página ${state.page+1} de ${pages}</span><button type="button" data-cp-page="1" ${state.page+1<pages?'':'disabled'}>Próxima →</button></div>`:''}
      ${table}
      ${ui.note('A lista inclui os registros observados, mesmo quando faltam dados para estimar quartis. O arquivo de provas contém todas as páginas do grupo e recorte exibidos. O arquivo de critérios registra os filtros originais e a ampliação, se ativada.')}
      <div class="tt-actions">${all.length?download('provas','Provas do grupo em CSV'):''}${download('criterios','Critérios em CSV')+link(2,'Voltar à ficha')}</div>
      <details><summary>Como calculamos as referências?</summary>
        <p>${ui.period()} · Edição ${model.edicao}. Todas as provas de 2026 com ao menos uma chegada elegível podem entrar no perfil. Para o crescimento exigimos um par do Panorama e chegadas nos dois anos. A mediana dá peso igual a cada prova. A taxa conjunta pondera pelos volumes de 2025.</p>
        <p>Ordenamos os valores disponíveis por indicador. Os quartis usam interpolação linear entre as posições vizinhas de (n − 1) × 0,25, 0,50 e 0,75, contando do zero. A posição percentual é 100 × (abaixo + metade dos empates) / n. Com todos os valores iguais, o percentil é 50. Usamos os valores antes de arredondar. Um percentil alto de preço não indica melhor desempenho.</p>
        <p>As regras de tamanho de amostra e cobertura de idade são critérios editoriais de leitura. O porte é o total de chegadas do evento em todas as distâncias, inclusive as que ficaram fora do filtro de percurso. Um filtro de distância exige presença daquela faixa na prova de 2026. Preços sem oferta geral e idades sem classificação não viram zeros.</p>
        <p>A população estimada pelo IBGE em julho de 2025 e o tipo de sede seguem Geografia. O interior inclui cidades de regiões metropolitanas ou integradas e as demais, exceto capitais. O local da prova pode ser diferente da residência de quem correu. Uma mudança de cobertura pode alterar a comparação.</p>
        <div class="tt-actions"><a href="#representatividade-4">Percursos</a><a href="#mercados-4">Ficha municipal</a><a href="#inscricoes-2">Preços</a><a href="#panorama-12">Idades</a></div></details>`;
  }
  function save(key) {
    if (result.error) return;
    const {target,samples}=result;
    const head=['Edição','Corte','Prova analisada','ID 2026 da prova','Recorte'];
    const base=s=>[model.edicao,model.corte,modeName(target),target.id,s.name];
    let rows;
    if (key==='indicadores') {
      rows=[[...head,'Indicador','Unidade','Ano do porte','Sua prova','Grupo','Com dado','Q1','Mediana','Q3','Percentil','Abaixo','Iguais','Base','Variação conjunta (%)'],
        ...samples.flatMap(s=>s.results.map(r=>[...base(s),r.label,r.unit==='cash'?'R$':r.unit==='n'?'chegadas':'%',
          r.key==='growth'?2025:2026,r.value,r.base,r.n,r.q1,r.median,r.q3,r.percentile,r.below,r.equal,flags[r.flag],r.key==='growth'&&r.n>=5?s.overall:null]))];
    } else if (key==='criterios') {
      rows=[[...head,'Critério','Valor'],...samples.flatMap(s=>[...criteria(target,s.wide),
        ['Provas de perfil',s.current.length],['Pares para crescimento',s.growth.length],['Mínimo de observações',5],
        ['Amostra pequena até',19],['Cobertura mínima de idade (%)',ageMin],['Posição','100 × (abaixo + iguais / 2) / n'],
        ['Quartis','Interpolação linear em (n − 1) × p']].map(r=>[...base(s),...r]))];
    } else {
      const s=samples[state.expanded?1:0]||samples[0];
      const all=[...s[state.group]];
      if (state.group==='growth') all.sort((a,b)=>b.growth-a.growth||a.id-b.id);
      rows=[[...head,'Grupo','ID 2026','Prova','UF','Cidade','Encerramento','Modalidade','Km inteiros','ID 2025','Chegadas 2025',
        ...metrics.map(([,label,unit])=>label+(unit==='n'?'':unit==='cash'?' (R$)':' (%)'))],
        ...all.map(r=>[...base(s),state.group==='growth'?'Crescimento':'Perfil',r.id,r.name,r.uf,r.city,r.date,r.type,[...r.km].join(' / '),r.prevId,r.prev,...metrics.map(([k])=>r[k])])];
    }
    ui.csv('comparador-'+key+'-'+model.edicao,rows);
  }

  const panel=i=>main.querySelector((i===1?'#comparador':'#comparador-'+i)+' [data-cp-panel]');
  function restore(el,selector) {
    const top=el.getBoundingClientRect().top;
    return ()=>{
      const node=main.querySelector(selector);
      if (!node) return;
      node.focus({preventScroll:true});
      window.scrollBy({top:node.getBoundingClientRect().top-top,behavior:'instant'});
    };
  }
  function update(mode='summary') {
    state.page=0;
    result=comparison();
    if (mode==='all') panel(1).innerHTML=setup();
    else {
      if (mode==='filters') main.querySelector('[data-cp-filters]').innerHTML=controls();
      main.querySelector('[data-cp-summary]').innerHTML=summary();
    }
    panel(2).innerHTML=score();
    panel(3).innerHTML=list();
  }
  main.addEventListener('toggle',event=>{
    if (event.target.matches('details[data-cp-details]')&&event.target.isConnected) state.details=event.target.open;
  },true);
  main.addEventListener('input',event=>{
    const el=event.target;
    if (el.hasAttribute('data-cp-search')) {
      state.query=el.value;
      main.querySelector('[data-cp-matches]').innerHTML=matches();
    }
    if (el.dataset.cpNumber) {
      state.values[el.dataset.cpNumber]=el.value;
      update();
    }
  });
  main.addEventListener('change',event=>{
    const el=event.target,k=el.dataset.cp,v=el.value;
    if (el.dataset.cpKm) {
      const km=Number(el.dataset.cpKm);
      state.filters.km=el.checked?[...state.filters.km,km]:state.filters.km.filter(x=>x!==km);
      const focus=restore(el,kmKeys.includes(km)||el.checked?'[data-cp-km="'+km+'"]':'[data-cp="extra"]');
      update('filters');focus();return;
    }
    if (!k) return;
    const focus=restore(el,'[data-cp="'+k+'"]');
    if (k==='race') {
      if (model.byId.has(Number(v))) {choose(model.byId.get(Number(v)));update('all');focus();}
      else if (!state.query) el.value=String(state.id);
    } else if (k==='group'||k==='version') {
      if (k==='group') state.group=v;
      else state.expanded=v==='1';
      state.page=0;panel(3).innerHTML=list();focus();
    } else {
      if (k==='extra') {
        if (!v) return;
        state.filters.km.push(Number(v));
      } else state.filters[k]=v;
      if (k==='region'&&v&&model.states.get(state.filters.uf)!==v) state.filters.uf='';
      update('filters');focus();
    }
  });
  main.addEventListener('click',event=>{
    const el=event.target.closest('.cp-race button');
    if (!el) return;
    const {cpAction:k,cpCsv,cpPage}=el.dataset;
    if (cpCsv) {save(cpCsv);return;}
    if (cpPage) {
      const focus=restore(el,'[data-cp-page="'+cpPage+'"]:enabled');
      state.page+=Number(cpPage);panel(3).innerHTML=list();
      if (main.querySelector('[data-cp-page="'+cpPage+'"]:enabled')) focus();
      else main.querySelector('[data-cp-page]:enabled')?.focus({preventScroll:true});
      return;
    }
    if (!k||k==='manual'&&!active()||k==='real'&&active()) return;
    const focus=restore(el,'[data-cp-action="'+k+'"]');
    if (k.startsWith('tab')) {
      state.tab=Number(k.slice(3));panel(2).innerHTML=score();
    } else if (k==='wide') {
      state.wide=!state.wide;state.expanded=false;update();
    } else {
      if (k==='manual') {state.id=null;state.filters=clean();}
      if (k==='real'&&!active()) choose(example());
      if (k==='example') state=fresh();
      if (k==='clear') state.filters=clean();
      if (k==='local') state.filters={...clean(),uf:'SP',kind:'interior',band:'2',type:'rua'};
      state.wide=state.expanded=false;
      update('all');
    }
    focus();
  });

  window.ComparadorAnual=function (context) {
    const {root,section,data}=context;
    const target=root.getElementById('representatividade-6')||root.getElementById('panorama-7');
    if (!target) return;
    ui=context.ui;
    if (model?.data!==data||model.edicao!==context.edicao||model.corte!==context.corte) {
      model=prepare(context);
      if (!model) return;
      state=fresh();
    }
    result=comparison();
    const pages=[
      ['Como minha prova se compara?','Comparador de provas',setup],
      ['Onde sua prova se posiciona?','Indicadores e percentis',score],
      ['Quais provas formam a referência?','Provas e critérios da comparação',list]
    ];
    const template=document.createElement('template');
    template.innerHTML=pages.map(([text,,draw],i)=>section(i?'comparador-'+(i+1):'comparador','01',text,'',
      `<div data-cp-panel>${draw()}</div>`)).join('');
    Array.from(template.content.children).forEach((node,i)=>{
      node.classList.add('tt-geo','cp-race');node.dataset.label=pages[i][1];
    });
    target.after(template.content);
  };
})();
