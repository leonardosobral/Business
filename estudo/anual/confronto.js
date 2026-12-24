/* Guia · comparação de dois recortes da mesma edição. */
(function () {
  'use strict';

  const modes = {
    uf:     {title:'Unidades da Federação', label:'UF', initial:['SP','RJ']},
    cidade: {title:'Municípios', label:'Município', initial:['3550308','3304557']},
    porte:  {title:'Portes de prova', label:'Porte', initial:['1000','5000']},
    km:     {title:'Distâncias de rua', label:'Distância', initial:['5','10']}
  };
  const sizes = [1,100,500,1000,5000];
  // Células individuais de panorama_perfil, como em perfil-crescimento.js.
  const distances = {1:5,3:10,5:21,8:42};
  const count = n => Number.isSafeInteger(n) && n >= 0;
  const total = arr => arr.reduce((a,b)=>a+b,0);
  const normal = (uf,name) => uf+':'+name.toLowerCase().normalize('NFD').replace(/[^a-z0-9]/g,'');
  const percent = (n,d) => d ? n/d*100 : null;
  const change = (a,b) => a && b ? percent(b-a,a) : null;
  const difference = (a,b) => a == null || b == null ? null : b-a;
  const number = [0,1,2].map(d => new Intl.NumberFormat('pt-BR',{minimumFractionDigits:d,maximumFractionDigits:d}));
  const fmt = (n,d=0) => n == null ? '—' : number[d].format(n);
  const signed = (n,d=0,suffix='') => {
    if (n == null) return '—';
    const sign = fmt(Math.abs(n),d) === fmt(0,d) ? '' : n < 0 ? '−' : '+';
    return sign+fmt(Math.abs(n),d)+suffix;
  };
  const empty = () => ({registered:0,collected:0,samples:[],n:0,f:0,known:0});
  function add(group,i,flag,n,f) {
    if (!group) return;
    const row = group.years[i];
    row.registered++;
    row.collected+=flag;
    row.n+=n;
    row.f+=f;
    if (n) row.samples.push(n);
  }
  function median(values) {
    if (!values.length) return null;
    values.sort((a,b)=>a-b);
    const mid = values.length >> 1;
    return values.length%2 ? values[mid] : (values[mid-1]+values[mid])/2;
  }

  // Indexa uma vez por edição, antes dos filtros. A cobertura nacional inclui
  // também sedes sem identificação suficiente para atribuir um código IBGE.
  function prepare(data,states,cities) {
    const {territorio:geo, panorama_perfil:profile, panorama_crescimento:growth} = data;
    const cut = data.meta?.corte;
    const edition = data.anual_publicacao?.edicao ?? geo?.edicao;
    if (!count(edition) || !/^\d{4}-\d{2}-\d{2}$/.test(cut) ||
        geo?.corte !== cut || profile?.corte !== cut ||
        [geo,profile,growth].some(p=>p?.edicao !== edition) ||
        ![geo?.locais,geo?.eventos,profile?.linhas,states,cities].every(Array.isArray)) return null;
    const year = Number(cut.slice(0,4)), years = [year-1,year];
    const catalog = {uf:new Map(), cidade:new Map(), porte:new Map(), km:new Map()};
    const item = (key,name,uf='',pop=0) => ({key:String(key),name,uf,pop,years:[empty(),empty()]});
    const national = item('br','Brasil');
    const source = new Map();
    for (const {uf,name} of [...states].sort((a,b)=>a.uf.localeCompare(b.uf))) {
      catalog.uf.set(uf,item(uf,name+' · '+uf,uf));
    }
    for (const [id,uf,name,pop] of cities) {
      const state = catalog.uf.get(uf);
      if (!state) continue;
      const city = item(id,name+' · '+uf,uf,pop);
      state.pop+=pop;
      catalog.cidade.set(city.key,city);
      source.set(normal(uf,name),city);
    }
    sizes.forEach((size,i)=>{
      const label = sizes[i+1] ? fmt(size)+' a '+fmt(sizes[i+1]-1) : fmt(size)+' ou mais';
      catalog.porte.set(String(size),item(size,label+' chegadas'));
    });
    for (const km of Object.values(distances)) catalog.km.set(String(km),item(km,km+' km'));
    const locations = geo.locais.map(([uf,name])=>[catalog.uf.get(uf),source.get(normal(uf,name))]);
    for (const [,date,,idx,flag,n,f] of geo.eventos) {
      const i = years.indexOf(Number(date.slice(0,4)));
      if (i<0 || date.slice(5)>cut.slice(5) || !locations[idx] ||
          ![0,1].includes(flag) || !count(n) || !count(f) || f>n) return null;
      const [state,city] = locations[idx];
      add(national,i,flag,n,f);
      add(state,i,flag,n,f);
      add(city,i,flag,n,f);
      if (n) add(catalog.porte.get(String(sizes.findLast(min=>min<=n))),i,flag,n,f);
    }
    const roads = [0,0], profileTotals = years.map(()=>sizes.map(()=>({n:0,f:0})));
    for (const [base,year,size,bin,sex,...ages] of profile.linhas) {
      // Pares e controle são subconjuntos e nunca entram nesta soma.
      if (base!=='brasil') continue;
      const i = years.indexOf(year);
      if (i<0 || !count(size) || !sizes[size] || !count(bin) || bin>10 ||
          ages.length!==8 || !ages.every(count)) return null;
      const n = total(ages), f = sex==='F'?n:0, known = n-ages[7];
      profileTotals[i][size].n+=n;
      profileTotals[i][size].f+=f;
      catalog.porte.get(String(sizes[size])).years[i].known+=known;
      if (bin<10) roads[i]+=n;
      const km = catalog.km.get(String(distances[bin]));
      if (km) {
        km.years[i].n+=n;
        km.years[i].f+=f;
        km.years[i].known+=known;
      }
    }
    for (const [i,y] of years.entries()) {
      const a = national.years[i], b = data.meta.anual_r2?.pares?.calendario?.[y];
      if (b && (a.n!==b.participacoes || a.registered!==b.cadastradas ||
          a.collected!==b.com_coleta || a.samples.length!==b.com_concluintes)) return null;
      for (const [k,size] of sizes.entries()) {
        const t = catalog.porte.get(String(size)).years[i];
        if (profileTotals[i][k].n!==t.n || profileTotals[i][k].f!==t.f) return null;
      }
    }
    const period = '01/01 a '+cut.slice(8)+'/'+cut.slice(5,7)+' de '+years.join(' e ');
    return {catalog,edition,cut,years,period,roads,national};
  }

  function parse(model,token) {
    if (!model || typeof token!=='string' || !/^(uf|cidade|porte|km)\.[A-Z0-9]{1,7}\.[A-Z0-9]{1,7}$/.test(token)) return null;
    const [mode,a,b] = token.split('.');
    const groups = model.catalog[mode];
    if (a===b || !groups.has(a) || !groups.has(b)) return null;
    return {mode,a,b};
  }
  function initial(model,mode='uf') {
    const entries = model.catalog[mode];
    const [a,b] = [...new Set([...modes[mode].initial.filter(key=>entries.has(key)),...entries.keys()])];
    return a && b ? {mode,a,b} : null;
  }
  function status(mode,r) {
    if (r.n) return '';
    if (mode==='uf'||mode==='cidade') {
      if (!r.registered) return 'Sem prova cadastrada';
      if (!r.collected) return 'Sem coleta';
    }
    return 'Sem chegadas registradas';
  }

  // Unidades e diferenças pertencem ao modelo. Tela, CSV e PNG usam os mesmos números.
  function compare(model,selection) {
    const {mode,a,b} = selection;
    const groups = [a,b].map(key=>model.catalog[mode].get(key));
    const geo = mode==='uf' || mode==='cidade';
    const km = mode==='km';
    const denominator = km ? 'Chegadas de rua com distância positiva no Brasil' : 'Chegadas no Brasil, todas as modalidades';
    const scope = geo ? 'Todas as modalidades, pela sede da prova' :
      km ? 'Provas de rua, por quilômetro inteiro' : 'Todas as modalidades, pelo porte de cada ano';
    const notes = [
      'Cada resultado conta como uma chegada. Uma pessoa pode aparecer várias vezes. A cobertura e a composição das provas podem mudar entre anos.',
      geo ? 'A coleta considera as provas com resultados sobre as cadastradas. As taxas por habitante usam a população de julho de 2025 do IBGE nos dois anos e medem a atividade na sede da prova, independentemente do domicílio do atleta.' :
      km ? 'O quilômetro inteiro é obtido sem arredondamento. Por exemplo, 21 km inclui de 21 até menos de 22 km. O denominador de rua inclui todas as distâncias positivas, mesmo as ausentes do seletor.' :
      'O porte é definido pelas chegadas da prova em cada ano. A mesma prova pode mudar de faixa. Só as provas com chegadas recebem porte.',
      'A participação feminina usa todas as chegadas do recorte, inclusive as sem gênero classificado. O traço indica base insuficiente. As diferenças usam os valores antes do arredondamento.'
    ];
    const changes = groups.map(g=>change(g.years[0].n,g.years[1].n));
    const sets = model.years.map((year,i)=>{
      const national = model.national.years[i];
      const base = km ? model.roads[i] : national.n;
      const rows = [], samples = groups.map(g=>g.years[i]);
      const metric = (label,unit,get,digits=0,showEmpty=false) => {
        const values = samples.map((r,j)=>showEmpty || r.n ? get(r,j) : null);
        const delta = difference(...values);
        rows.push({label,unit,digits,values,delta,deltaUnit:unit==='%'?'p.p.':unit});
      };
      metric('Chegadas','chegadas',r=>r.n);
      if (i) {
        metric('Saldo anual','chegadas',(r,j)=>changes[j]==null?null:r.n-groups[j].years[0].n);
        metric('Variação anual','%',(_,j)=>changes[j],1);
      }
      metric('Participação na base nacional','%',r=>percent(r.n,base),2);
      metric('Chegadas femininas','chegadas',r=>r.f);
      metric('Participação feminina','%',r=>percent(r.f,r.n),1);
      if (!km) {
        metric('Provas com chegadas','provas',r=>r.samples.length,0,geo);
        metric('Média por prova','chegadas/prova',r=>r.n/r.samples.length,1);
        metric('Mediana por prova','chegadas/prova',r=>median(r.samples),1);
      }
      if (geo) {
        metric('Provas cadastradas','provas',r=>r.registered,0,true);
        metric('Provas com coleta','provas',r=>r.collected,0,true);
        metric('Cobertura de coleta','%',r=>percent(r.collected,r.registered),1,true);
        metric('População de referência','habitantes',(_,j)=>groups[j].pop || null,0,true);
        metric('Chegadas por 100 mil habitantes','chegadas/100 mil',(r,j)=>groups[j].pop?100000*r.n/groups[j].pop:null,1);
      } else {
        metric('Com faixa etária informada','chegadas',r=>r.known);
        metric('Cobertura de faixa etária','%',r=>percent(r.known,r.n),1);
      }
      const coverage = samples.map(r=>geo && r.registered ? fmt(r.collected)+' de '+fmt(r.registered)+' provas com coleta' :
        !geo && r.n ? fmt(r.known)+' de '+fmt(r.n)+' com faixa etária' : '');
      return {year,rows,base,coverage,status:samples.map(r=>status(mode,r))};
    });
    return {edition:model.edition,cut:model.cut,period:model.period,mode,groups,scope,notes,denominator,changes,sets};
  }


  const esc = value => String(value).replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
  const letter = j => j ? 'B' : 'A';
  const maximum = view => Math.max(1,...view.sets.flatMap(s=>s.rows[0].values));
  function gap(view) {
    const [prev,now] = view.sets;
    const delta = now.rows[0].delta;
    if (delta==null) return 'Sem base para calcular a diferença de chegadas em '+now.year+'.';
    const points = now.rows[2].delta;
    return `Em ${now.year}, B tem ${delta===0?'o mesmo total que A':fmt(Math.abs(delta))+' '+(Math.abs(delta)===1?'chegada':'chegadas')+' a '+(delta>0?'mais':'menos')+' que A'}.`+
      (points==null?'':` A diferença de crescimento em relação a ${prev.year} é de ${signed(points,1,' p.p.')} (B − A).`);
  }
  function select(name,label,items,current) {
    return `<label>${esc(label)}<select data-cf16="${name}">${items.map(o=>
      `<option value="${esc(o.key)}"${o.key===current?' selected':''}>${esc(o.name)}</option>`).join('')}</select></label>`;
  }
  function citiesIn(model,uf) {
    return [...model.catalog.cidade.values()].filter(city=>city.uf===uf).sort((a,b)=>a.name.localeCompare(b.name,'pt-BR'));
  }
  function controls(model,view) {
    const mode = view.mode;
    const side = view.groups.map((g,j)=>{
      const name = letter(j).toLowerCase();
      const options = mode==='cidade' ? citiesIn(model,g.uf) : [...model.catalog[mode].values()];
      return `<div>${mode==='cidade'?select('uf'+name,'UF de '+letter(j),[...model.catalog.uf.values()],g.uf):''}
        ${select(name,letter(j)+' · '+modes[mode].label,options,g.key)}</div>`;
    });
    return `<div class="cf16-controls">
      ${select('modo','Comparar por',Object.entries(modes).map(([key,m])=>({key,name:m.title})),mode)}
      ${side.join('')}
      <div class="cf16-tools">
        <button type="button" data-cf16-swap aria-label="Inverter os recortes A e B">A ⇄ B</button>
        <button type="button" data-cf16-reset>Restaurar</button>
      </div>
    </div>`;
  }
  function chart(view) {
    const max = maximum(view);
    return `<figure class="cf16-chart">
      <figcaption>Chegadas por ano <span>Mesma escala para os dois recortes</span></figcaption>
      <div class="cf16-pair">${view.groups.map((g,j)=>`<div>
        <h3><i>${letter(j)}</i>${esc(g.name)}</h3>
        <strong>${signed(view.changes[j],1,'%')}</strong>
        <span>${view.changes[j]==null?'Variação indisponível':'Variação anual'}</span>
        ${view.sets.map(set=>{
          const n=set.rows[0].values[j];
          return `<div class="cf16-bar"><span>${set.year}</span>
            <div aria-hidden="true"><i style="width:${100*(n||0)/max}%"></i></div><b>${fmt(n)}</b></div>
            ${set.status[j]?`<small>${set.year} · ${set.status[j]}</small>`:''}`;
        }).join('')}
        <p>${view.sets[1].year} · ${view.sets[1].coverage[j]||view.sets[1].status[j]}</p>
      </div>`).join('')}</div>
      <p class="cf16-gap" role="status">${gap(view)}</p>
    </figure>`;
  }
  function table(view,set) {
    const caption = set.year+' · '+view.denominator+' · '+fmt(set.base);
    return `<div class="tt-scroll" role="region" aria-label="${caption}" tabindex="0"><table>
      <caption>${caption}</caption><thead><tr><th scope="col">Indicador</th>
      ${view.groups.map((g,j)=>`<th scope="col">${letter(j)} · ${esc(g.name)}</th>`).join('')}
      <th scope="col">B − A</th></tr></thead><tbody>
      ${set.rows.map(r=>`<tr><th scope="row">${r.label}</th>
        ${r.values.map(x=>`<td>${x==null?'—':r.label==='Variação anual'||r.label==='Saldo anual'
          ?signed(x,r.digits,r.unit==='%'?'%':''):fmt(x,r.digits)+(r.unit==='%'?'%':'')}</td>`).join('')}
        <td>${signed(r.delta,r.digits,r.deltaUnit==='p.p.'?' p.p.':'')}</td></tr>`).join('')}
      </tbody></table></div>`;
  }
  function body(model,view) {
    return `<p class="tt-lead">Compare o volume, o perfil e a cobertura de dois recortes da mesma edição.</p>
      ${controls(model,view)}
      <p class="cf16-period"><b>Edição ${view.edition}</b> · ${view.period} · ${view.scope}</p>
      ${chart(view)}
      <div class="tt-actions">
        <button type="button" data-cf16-csv>Indicadores em CSV ↓</button>
        <button type="button" data-cf16-png>Gráfico em PNG ↓</button>
        <span role="status" data-cf16-status></span>
      </div>
      <p class="tt-note">B − A mostra a diferença entre os dois recortes. As taxas são comparadas em pontos percentuais (p.p.).</p>
      ${table(view,view.sets[1])}
      <details class="cf16-before"><summary>Ver a base de ${view.sets[0].year}</summary>${table(view,view.sets[0])}</details>
      ${view.notes.map(n=>`<p class="tt-note">${n}</p>`).join('')}`;
  }

  function csv(view) {
    const [a,b] = view.groups;
    const rows = [['Edição','Corte','Período','Ano','Comparar por','Universo','Código A','A','Código B','B',
      'Indicador','Unidade','Valor A','Valor B','B − A','Unidade da diferença','Base nacional','Chegadas na base',
      'Cobertura A','Cobertura B','Observação A','Observação B','Método']];
    for (const set of view.sets) {
      for (const r of set.rows) rows.push([view.edition,view.cut,view.period,set.year,modes[view.mode].title,
        view.scope,a.key,a.name,b.key,b.name,r.label,r.unit,...r.values,r.delta,r.deltaUnit,
        view.denominator,set.base,...set.coverage,...set.status,view.notes.join(' ')]);
    }
    const field = value => {
      if (value==null) return '';
      if (typeof value==='number') return String(Number(value.toFixed(6))).replace('.',',');
      const text = /^\s*[=+@-]/.test(value)?"'"+value:value;
      return '"'+text.replaceAll('"','""')+'"';
    };
    return '\uFEFF'+rows.map(row=>row.map(field).join(';')).join('\r\n')+'\r\n';
  }

  function paint(canvas,view) {
    canvas.width=2560;
    canvas.height=1440;
    const ctx=canvas.getContext('2d');
    const gold='#f4b120', light='#f7f7f5', gray='#c1c1be';
    const rect=(x,y,w,h,color)=>{ctx.fillStyle=color;ctx.fillRect(x,y,w,h);};
    function text(value,x,y,width,size,color=light,weight=700) {
      ctx.font=weight+' '+size+'px Manrope, Arial, sans-serif';
      ctx.fillStyle=color;
      ctx.fillText(value,x,y,width);
    }
    rect(0,0,2560,1440,'#101010');
    rect(0,0,2560,18,gold);
    text('ROAD RUNNERS   /   BUSINESS      •      ESTUDO ANUAL',110,115,1430,37,gold);
    text('Edição '+view.edition+'   /   '+view.period,1580,115,870,33,gray);
    text('Chegadas por ano   /   '+modes[view.mode].title,110,260,2330,90);
    text(view.scope,110,334,2300,43,gray,500);
    const max=maximum(view);
    view.groups.forEach((g,j)=>{
      const left=110+1210*j;
      rect(left,412,1120,3,'#5c5c5b');
      text(letter(j)+'   /   '+g.name,left,499,1110,56);
      text(signed(view.changes[j],1,'%'),left,648,630,119,gold);
      text('Variação anual',left+665,640,445,44,gray,500);
      view.sets.forEach((set,i)=>{
        const n=set.rows[0].values[j], y=761+i*100;
        text(String(set.year),left,y,130,42);
        if (n) {
          rect(left+160,y-33,619,34,'#353535');
          rect(left+160,y-33,619*n/max,34,i?gold:gray);
          text(fmt(n),left+810,y,305,48);
        } else text(set.status[j],left+160,y,955,40,gray,500);
      });
      const set=view.sets[1];
      text(set.year+'   /   '+(set.coverage[j]||set.status[j]),left,956,1115,38,gray,500);
    });
    rect(110,1033,2330,3,'#5c5c5b');
    text(gap(view),110,1122,2330,49);
    text(view.denominator+'   /   '+view.sets.map(s=>s.year+' · '+fmt(s.base)).join('     '),110,1238,2330,37,gray,500);
    text('Fonte · Road Runners Business   /   Cada chegada é um resultado. A cobertura pode variar entre os anos.',110,1330,2330,34,gray,500);
  }


  function nextSelection(model,current,field,value) {
    if (field==='modo') return Object.hasOwn(modes,value) ? initial(model,value) : null;
    const {mode,a,b}=current;
    if (field==='swap') return {mode,a:b,b:a};
    if (field==='reset') return initial(model);
    const other = field.endsWith('a')?b:a;
    if (field==='ufa'||field==='ufb') {
      if (mode!=='cidade') return null;
      const cities = citiesIn(model,value).filter(c=>c.key!==other);
      if (!cities.length) return null;
      // Ao trocar a UF, abre a cidade com mais chegadas no ano do estudo.
      value=cities.reduce((a,c)=>c.years[1].n>a.years[1].n?c:a).key;
      field=field.slice(-1);
    }
    if (!['a','b'].includes(field)||!model.catalog[mode].has(value)) return null;
    return value===other ? {mode,a:b,b:a} : {...current,[field]:value};
  }

  if (typeof module!=='undefined' && module.exports) {
    module.exports={prepare,initial,parse,nextSelection,compare,body,csv,paint};
    return;
  }

  const main=document.getElementById('content');
  let source, model, current, pending;
  const selection=()=>current ? [current.mode,current.a,current.b].join('.') : '';
  function redraw(next,focus='') {
    if (!next) return false;
    current=next;
    const area=main.querySelector('[data-cf16-view]');
    if (area) {
      const open=area.querySelector('.cf16-before')?.open;
      area.innerHTML=body(model,compare(model,current));
      if (open) area.querySelector('.cf16-before').open=true;
      if (focus) area.querySelector(focus)?.focus({preventScroll:true});
    }
    return true;
  }
  function changeFilters(field,value,focus) {
    if (!model || !current) return;
    const next=nextSelection(model,current,field,value);
    redraw(next||current,focus);
    if (next) document.dispatchEvent(new CustomEvent('cf16change',{detail:{token:selection()}}));
  }
  function download(blob,name) {
    const url=URL.createObjectURL(blob);
    const a=document.createElement('a');
    a.href=url;
    a.download=name;
    document.body.append(a);
    try {a.click();}
    finally {a.remove();setTimeout(()=>URL.revokeObjectURL(url),30000);}
  }
  function exportView(button) {
    const view=compare(model,current);
    const filename='anual-'+view.cut+'-edicao-'+view.edition+'-confronto-'+selection().replaceAll('.','-');
    const status=main.querySelector('[data-cf16-status]');
    status.textContent='';
    if (button.hasAttribute('data-cf16-csv')) {
      download(new Blob([csv(view)],{type:'text/csv;charset=utf-8'}),filename+'.csv');
      return;
    }
    const canvas=document.createElement('canvas');
    paint(canvas,view);
    canvas.toBlob(blob=>{
      if (blob) download(blob,filename+'.png');
      else status.textContent='Não foi possível gerar a imagem.';
    },'image/png');
  }
  main.addEventListener('change',e=>{
    const field=e.target.dataset.cf16;
    if (field) changeFilters(field,e.target.value,`[data-cf16="${field}"]`);
  });
  main.addEventListener('click',e=>{
    const button=e.target.closest('[data-cf16-view] button');
    if (!button||!model||!current) return;
    if (button.hasAttribute('data-cf16-swap')) changeFilters('swap',null,'[data-cf16-swap]');
    else if (button.hasAttribute('data-cf16-reset')) changeFilters('reset',null,'[data-cf16-reset]');
    else if (button.matches('[data-cf16-csv],[data-cf16-png]')) exportView(button);
  });

  window.ConfrontoAnual={
    selection,
    restore(token) {
      if (!model) {
        if (typeof token!=='string'||!/^(uf|cidade|porte|km)\.[A-Z0-9]{1,7}\.[A-Z0-9]{1,7}$/.test(token)) return false;
        pending=token;
        return true;
      }
      return redraw(parse(model,token));
    },
    reset() {
      pending=null;
      return model ? redraw(initial(model)) : false;
    },
    render(root,{data,section}) {
      if (data!==source) {
        const token=pending||selection();
        source=data;
        model=prepare(data,window.MalhaBrasil?.states,window.MunicipiosAnual);
        current=model && (parse(model,token)||initial(model));
        pending=null;
      }
      const html=current ? body(model,compare(model,current)) :
        '<p class="tt-lead">Não há bases compatíveis para comparar os recortes desta edição.</p>';
      const template=document.createElement('template');
      template.innerHTML=section('confronto','00','Comparar lado a lado','',`<div data-cf16-view>${html}</div>`);
      const page=template.content.firstElementChild;
      page.classList.add('tt-geo','cf16-page');
      page.dataset.label='Comparar lado a lado';
      root.append(template.content);
    }
  };
})();

