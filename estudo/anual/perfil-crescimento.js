(function () {
  'use strict';
  const {escape:esc,format}=window.EstudoData;
  const root=document.getElementById('content');
  const num=n=>format(n,'participacoes');
  const signed=n=>(n>0?'+':n<0?'−':'')+num(Math.abs(n));
  const pct=(n,d,p=1)=>d?format(100*n/d,'percentual',p):'—';
  const rate=(n,d)=>d?(n>0?'+':n<0?'−':'')+pct(Math.abs(n),d,2):'—';
  const bases={pares:'',brasil:'Base nacional',controle:''};
  const races=n=>num(n)+(n===1?' prova':' provas');
  const arrivals=n=>num(n)+(n===1?' chegada':' chegadas');
  const titles={sexo:'Gênero',idade:'Faixa etária',km:'Distância',porte:'Porte da prova'};
  const options={
    sexo:{F:'Feminino',M:'Masculino',X:'Sem classificação F/M'},
    idade:['Até 19','20–29','30–39','40–49','50–59','60–69','70+','Sem faixa'],
    porte:['1–99','100–499','500–999','1.000–4.999','5.000+'],
    km:{g0:'Até 5 km',g1:'6 a 10 km',g2:'11 a 29 km',g3:'30 km ou mais',g4:'Fora do recorte de rua'}
  };
  const individual={d5:'5 km',d10:'10 km',d21:'21 km',d42:'42 km'};
  const bins=['g0','g0','g1','g1','g2','g2','g2','g3','g3','g3','g4'];
  const singles={1:'d5',3:'d10',5:'d21',8:'d42'};
  const defaults={base:'pares',sexo:'todos',idade:'todos',km:'todos',porte:'todos',eixo:'idade'};
  const state={...defaults};
  const files=new Map();
  const integer=n=>Number.isSafeInteger(n) && n>=0;
  const sum=arr=>arr.reduce((n,x)=>n+x,0);
  let rows,pairs,complete,baseCounts,method,cut,previous,year,example;

  // Em cada universo uma chegada pertence a uma única célula. Nunca somar os universos.
  function measure({base='pares',sexo='todos',idade='todos',km='todos',porte='todos'}) {
    let a=0,b=0;
    for (const r of rows) {
      if (base!==r.base || (sexo!=='todos' && sexo!==r.sex) || (porte!=='todos' && porte!==r.size) ||
         (km!=='todos' && km!==bins[r.bin] && km!==singles[r.bin])) continue;
      const n=idade==='todos'?r.total:r.ages[idade];
      if (r.year===previous) a+=n;
      else b+=n;
    }
    return {a,b,d:b-a};
  }

  // Os pares e o controle conservam o porte inicial. A base nacional usa o porte de cada ano.
  function reconcile(data) {
    const {provas}=data.panorama_perfil, {pares,portes}=data.panorama_crescimento;
    const origins=portes.map(()=>({n:0,a:0,b:0}));
    for (const pair of pares) {
      if (!Array.isArray(pair?.km) || !pair.km.every(k=>Array.isArray(k)&&integer(k[1])&&integer(k[2]))) return false;
      const a=sum(pair.km.map(k=>k[1])),b=sum(pair.km.map(k=>k[2]));
      if (!a || !b) return false;
      const group=origins[portes.findLastIndex(p=>p.minimo<=a)];
      group.n++;
      group.a+=a;
      group.b+=b;
    }
    for (const [i,p] of portes.entries()) {
      const porte=String(i),br=measure({base:'brasil',porte}),both=measure({porte}),ctrl=measure({base:'controle',porte});
      for (const [j,key] of ['a','b'].entries()) {
        const n=provas.controle[j][i];
        if (p.anos?.[j]?.provas!==provas.brasil[j][i] || p.anos[j].chegadas!==br[key] ||
            origins[i].n!==provas.pares[j][i] || origins[i][key]!==both[key] ||
            n!==provas.controle[0][i] || n>origins[i].n || ctrl[key]<n || (!n && ctrl[key])) return false;
      }
    }
    return ['F','M','todos'].every(sexo=>{
      const serie='idades_'+(sexo==='todos'?'geral':sexo);
      const total=measure({base:'brasil',sexo}).b;
      return options.idade.slice(0,7).every((label,i)=>{
        const ref=data.comparacoes.find(r=>r.serie===serie && r.categoria===label)?.atual;
        return ref?.contagem===measure({base:'brasil',idade:i,sexo}).b &&
          (ref.denominador==null || ref.denominador===total);
      });
    });
  }

  function prepare(data) {
    const src=data.panorama_perfil, before=data.panorama_crescimento, meta=data.meta;
    const ageRun=src?.idades??meta?.idades_anual?.execucao;
    if (!src || !integer(src.edicao) || !src.edicao || before?.edicao!==src.edicao ||
        !integer(before.pareamento) || !integer(ageRun) || !Array.isArray(before.pares) ||
        !Array.isArray(before.portes) || before.portes.length!==5 ||
        ![1,100,500,1000,5000].every((n,i)=>before.portes[i]?.minimo===n) ||
        typeof src.corte!=='string' || !/^\d{4}-\d{2}-\d{2}$/.test(src.corte) || src.corte!==meta?.anual_r2?.pares?.corte ||
        !Array.isArray(src.linhas) || !src.provas || !Array.isArray(data.comparacoes)) return false;
    year=Number(src.corte.slice(0,4));
    previous=year-1;
    if (year!==meta.ano || before.corte && before.corte!==src.corte) return false;
    for (const base of Object.keys(bases)) {
      const counts=src.provas[base];
      if (!Array.isArray(counts) || counts.length!==2 ||
          counts.some(a=>!Array.isArray(a) || a.length!==5 || !a.every(integer))) return false;
    }
    const cells=new Map();
    rows=[];
    for (const entry of src.linhas) {
      if (!Array.isArray(entry) || entry.length!==13) return false;
      const [base,y,size,bin,sex,...ages]=entry;
      if (!Object.hasOwn(bases,base) || ![previous,year].includes(y) || !integer(size) || size>4 ||
          !integer(bin) || bin>=bins.length || !Object.hasOwn(options.sexo,sex) ||
          !ages.every(integer) || (base==='controle' && ages[7])) return false;
      const key=entry.slice(0,5).join('/');
      if (cells.has(key)) return false;
      cells.set(key,ages);
      rows.push({base,year:y,size:String(size),bin,sex,ages,total:sum(ages)});
    }
    // Toda chegada com cobertura completa precisa existir no par do mesmo porte.
    for (const r of rows) {
      if (r.base!=='controle') continue;
      const pair=cells.get(['pares',r.year,r.size,r.bin,r.sex].join('/'));
      if (r.ages.some((n,i)=>n>(pair?.[i]??0))) return false;
    }
    if (!reconcile(data)) return false;
    cut=src.corte;
    pairs=before.pares.length;
    complete=sum(src.provas.controle[0]);
    baseCounts=src.provas;
    bases.pares=`${races(pairs)} ${pairs===1?'comparável':'comparáveis'}`;
    bases.controle=`${races(complete)} com faixa completa`;
    method=`Business · Anual ${src.edicao} · Pareamento ${before.pareamento} · Idades ${ageRun} · 01/01 a ${cut.slice(8)}/${cut.slice(5,7)} em ${previous} e ${year}`;
    return true;
  }

  function button(key,label='Baixar CSV ↓') {
    return `<button class="pc-save" type="button" data-pg-csv="${key}">${label}</button>`;
  }
  function save(key) {
    const data=files.get(key);
    if (!data) return;
    const cell=v=>{
      const s=typeof v==='number'?String(v).replace('.',','):String(v??'').replace(/^(\s*[=+@-])/,"'$1");
      return '"'+s.replace(/"/g,'""')+'"';
    };
    const raw='\uFEFF'+data.map(r=>r.map(cell).join(';')).join('\r\n');
    const url=URL.createObjectURL(new Blob([raw],{type:'text/csv;charset=utf-8'}));
    const a=document.createElement('a');
    a.href=url;
    a.download='panorama-'+cut+'-'+key+'.csv';
    document.body.append(a);
    a.click();
    a.remove();
    setTimeout(()=>URL.revokeObjectURL(url),1000);
  }
  function table(key,caption,columns,items,context={}) {
    const header=[...columns,previous,year,'Saldo','Variação (%)'];
    files.set(key,[[...Object.keys(context),...header],...items.map(([labels,v])=>
      [...Object.values(context),...labels,v.a,v.b,v.d,v.a?Number((100*v.d/v.a).toFixed(6)):null])]);
    return `<div class="pc-scroll" tabindex="0" role="region" aria-label="${esc(caption)}"><table>
      <caption>${esc(caption)}</caption><thead><tr>${header.map(h=>`<th scope="col">${esc(h)}</th>`).join('')}</tr></thead>
      <tbody>${items.map(([labels,v])=>`<tr><th scope="row">${esc(labels[0])}</th>${labels.slice(1).map(s=>`<td>${esc(s)}</td>`).join('')}
        <td>${num(v.a)}</td><td>${num(v.b)}</td><td class="${v.d<0?'pc-neg':'pc-gold'}">${signed(v.d)}</td><td>${rate(v.d,v.a)}</td></tr>`).join('')}</tbody>
    </table></div>`;
  }
  const members={todos:'Total',...options.sexo};
  function breakdown(axis) {
    const result=[];
    for (const [base,name] of Object.entries(bases)) {
      for (const [key,label] of Object.entries(axis==='sexo'?{todos:''}:options[axis])) {
        for (const [sexo,gender] of Object.entries(members)) {
          const tags=axis==='sexo'?[name,gender]:[name,label,gender];
          result.push([tags,measure({base,[axis]:key,sexo})]);
        }
      }
    }
    return result;
  }
  function details(axis,title,note) {
    const key='perfil-'+axis,cols=axis==='sexo'?['Base','Gênero']:['Base',titles[axis],'Gênero'];
    const open=document.getElementById(key)?.open;
    return `<details class="pc-details" id="${key}" ${open?'open':''}><summary>${title} · Tabela, método e CSV</summary>
      <p>${note} Cada linha compara chegadas nos dois anos. As três bases se sobrepõem. A variação fica em branco no CSV quando a base de ${previous} é zero.</p>
      ${button(key)}${table(key,title,cols,breakdown(axis))}<small>${method}</small></details>`;
  }

  // Se há altas e baixas, a barra retrata a magnitude das variações. O saldo pode até ser zero.
  function genderPage() {
    const all=measure({}),full=measure({base:'brasil'}),women=measure({base:'brasil',sexo:'F'});
    const groups=Object.entries(options.sexo).map(([sexo,label])=>({label,...measure({sexo})}));
    const [f]=groups;
    const volume=sum(groups.map(v=>Math.abs(v.d))),mixed=volume>Math.abs(all.d);
    const leader=groups.slice().sort((x,y)=>Math.sign(all.d)*(y.d-x.d))[0];
    const share=all.a && all.b ? 100*(f.b/all.b-f.a/all.a) : 0;
    const points=format(Math.abs(share),'numero',2);
    const move=points==='0'?'':`, uma ${share>0?'alta':'queda'} de ${points} ${Math.abs(share)>1?'pontos percentuais':'ponto percentual'}`;
    const balance=all.d>0?'a mais':'a menos';
    const highlight=all.d && !mixed?pct(leader.d,all.d):signed(all.d);
    const national=women.d>0 && full.d>=women.d
      ?`o feminino somou ${arrivals(women.d)} a mais, ou ${pct(women.d,full.d)} do aumento observado`
      :`o saldo feminino foi de ${signed(women.d)} e o saldo geral foi de ${signed(full.d)}`;
    return {
      label:'Crescimento por gênero',
      title:all.d>0?'Quem puxou o crescimento <em>nas mesmas provas?</em>':'Como variaram as chegadas <em>por gênero?</em>',
      body:`<div class="pc-grid"><div class="pc-copy">
        <strong class="pc-big">${highlight}</strong>
        <p>${!pairs?'Não há provas comparáveis neste período.':all.d && !mixed?
          `do saldo de ${races(pairs)} veio do grupo “${leader.label}”. Esse grupo registrou <b>${num(Math.abs(leader.d))} de ${arrivals(Math.abs(all.d))} ${balance}</b>.`:
          `é o saldo de ${races(pairs)}. Veja a contribuição de cada grupo na comparação das duas edições.`}</p>
        ${pairs?`<p>A participação feminina passou de ${pct(f.a,all.a,2)} para ${pct(f.b,all.b,2)}${move}.</p>`:''}
      </div><figure class="pg-split">
        <figcaption>Saldo por gênero <span>${races(pairs)} · ${year} menos ${previous}</span></figcaption>
        <div class="pg-strip" aria-hidden="true">${groups.map(v=>`<i style="width:${100*Math.abs(v.d)/(volume||1)}%"></i>`).join('')}</div>
        ${groups.map(v=>`<div class="pg-gender"><div>${v.label}<small>${num(v.a)} → ${num(v.b)}</small></div>
          <strong>${signed(v.d)}</strong><span>${rate(v.d,v.a)}</span></div>`).join('')}
        ${mixed?'<small>A barra mostra o tamanho de cada variação em valor absoluto.</small>':''}
      </figure></div>
      <p class="pc-note">Na base nacional, ${national}. A cobertura de provas pode mudar entre os anos. Cada chegada conta uma participação, e a mesma pessoa pode aparecer várias vezes.</p>
      ${details('sexo','Gênero nas três bases','Usamos a classificação F ou M do resultado. Demais registros ficam separados e entram no total. Nos pares, comparamos duas edições do mesmo evento. O grupo de controle reúne as provas em que todas as chegadas tinham faixa etária definida nas duas edições.')}`
    };
  }

  function agePage() {
    const v=measure({}),u=measure({idade:'7'}),ctrl=measure({base:'controle'});
    const bands=options.idade.slice(0,7).map((label,i)=>[label,measure({base:'controle',idade:i})]);
    const max=Math.max(1,...bands.map(([,x])=>Math.abs(x.d)));
    const trends=[];
    for (const sign of [1,-1]) {
      const amount=Math.max(...bands.map(([,x])=>sign*x.d));
      if (amount<=0) continue;
      const labels=bands.filter(([,x])=>sign*x.d===amount).map(([label])=>label);
      trends.push(`${sign>0?'Maior alta':'Maior queda'} em ${labels.join(', ')} (${signed(sign*amount)}).`);
    }
    const change=u.d?`${num(Math.abs(u.d))} ${Math.abs(u.d)===1?'registro':'registros'} a ${u.d>0?'mais':'menos'} sem faixa`:'o mesmo número de registros sem faixa';
    const coverage=pairs?
      `Em ${races(pairs)}, a parcela com faixa identificada passou de <b>${pct(v.a-u.a,v.a,2)} para ${pct(v.b-u.b,v.b,2)}</b>. Houve ${change}. O saldo geral foi de ${signed(v.d)} ${Math.abs(v.d)===1?'chegada':'chegadas'}.`:
      'Não há provas comparáveis para medir a mudança na cobertura de idade.';
    return {
      label:'Idades e cobertura dos resultados',
      title:'O que mudou <em>em cada faixa etária?</em>',
      body:`<div class="pc-grid"><div class="pc-copy">
        <p>${coverage}</p>
        <p>${complete?`Para reduzir o efeito da cobertura, isolamos <b>${races(complete)}</b> com faixa identificada em todas as chegadas dos dois anos. ${trends.join(' ')||'Todas as faixas mantiveram o volume de chegadas.'}`:
          'Nenhum par tem faixa identificada em todas as chegadas dos dois anos. A tabela também mostra os dados nacionais.'}</p>
      </div><figure class="pg-ages">
        <figcaption>Saldo por idade <span>${bases.controle}</span></figcaption>
        ${bands.map(([label,g])=>`<div class="pg-age"><span>${label}</span><i aria-hidden="true"><b class="${g.d<0?'pg-left':''}" style="width:${50*Math.abs(g.d)/max}%"></b></i>
          <b class="${g.d<0?'pc-neg':'pc-gold'}">${signed(g.d)}</b></div>`).join('')}
        <div class="pg-age pg-total"><span>Total</span><span>${num(ctrl.a)} → ${num(ctrl.b)}</span><b>${signed(ctrl.d)}</b></div>
      </figure></div>
      <p class="pc-note">${complete?`O grupo de ${races(complete)} tem composição própria e inclui ${races(baseCounts.controle[0][4])} com 5 mil chegadas ou mais em ${previous}. `:''}A comparação mede chegadas de cada faixa. Uma pessoa pode mudar de faixa etária de um ano para outro.</p>
      ${details('idade','Idade e gênero nas três bases','A idade de referência é a de 31 de dezembro de cada ano. Sem nascimento plausível, usamos a categoria somente se todo o intervalo couber em uma faixa. Conservamos as lacunas e os critérios da edição congelada, inclusive nos lotes reprocessados depois da coleta. A faixa completa trata da idade das chegadas registradas e não garante que a lista da prova esteja completa.')}`
    };
  }

  function byGender(axis) {
    if (!pairs) return '<p class="pc-zero">Não há provas comparáveis nos dois anos.</p>';
    const groups=Object.entries(options[axis]).map(([key,label])=>{
      const [f,m,t]=['F','M','todos'].map(sexo=>measure({[axis]:key,sexo}));
      return {label,f,m,t};
    });
    const values=groups.flatMap(r=>[r.f.d,r.m.d]);
    const limit=Math.max(1,...values.map(Math.abs));
    const min=values.some(v=>v<0)?-limit:0;
    const max=min && !values.some(v=>v>0)?0:limit;
    const x=v=>100*(v-min)/(max-min)+'%';
    return `<figure class="pg-pair pc-pairview">
      <figcaption>Saldo de chegadas <span>${races(pairs)} · ${year} menos ${previous}</span></figcaption>
      <table class="pc-pairplot" style="--origin:${x(0)}" aria-label="Saldo de chegadas por gênero e ${titles[axis].toLowerCase()}">
        <thead><tr><th scope="col">${titles[axis]}</th>
          <th class="pc-rail" aria-hidden="true"><span class="pc-range"><span>${signed(min)}</span>${min<0&&max>0?'<span>0</span>':''}<span>${signed(max)}</span></span></th>
          <th scope="col" class="pc-first">Feminino</th><th scope="col" class="pc-second">Masculino</th><th scope="col">Total</th>
        </tr></thead>
        <tbody>${groups.map(({label,f,m,t})=>`<tr>
          <th scope="row">${label}</th>
          <td class="pc-rail" aria-hidden="true"><span class="pc-ruler" style="--a:${x(f.d)};--b:${x(m.d)}">
            <span class="pc-link${f.d>m.d?' pc-reverse':''}"><i class="pc-first"></i><i class="pc-second"></i></span>
          </span></td>
          <td class="pc-first">${signed(f.d)}</td><td class="pc-second">${signed(m.d)}</td><td>${signed(t.d)}</td>
        </tr>`).join('')}</tbody>
      </table>
    </figure>`;
  }
  const street='Nas provas de rua, agrupamos pelo quilômetro inteiro, sem arredondar. Até 5 km inclui percursos positivos abaixo de 6 km. As demais faixas começam em 6, 11 e 30 km. Os percursos de outras modalidades ou sem distância positiva aparecem em separado.';
  const sizeNote=()=>`O porte soma todas as chegadas da prova, antes dos filtros. Na base nacional usamos o porte do próprio ano. Nas mesmas provas, mantemos o porte de ${previous}.`;
  // Priorizar o maior ganho. Sem altas, mostrar a maior queda entre as faixas observadas.
  function extremes(list) {
    const present=list.filter(v=>v.a || v.b);
    const direction=present.some(v=>v.d>0)?1:-1;
    const sorted=present.sort((x,y)=>direction*(y.d-x.d) || (y.a+y.b)-(x.a+x.b));
    const lead=sorted[0];
    if (!lead) return null;
    return {...lead,tie:sorted[1]?.d===lead.d};
  }
  const road=Object.keys(options.km).slice(0,4);
  const sizeLabels=['1 a 99','100 a 499','500 a 999','1.000 a 4.999','5 mil ou mais'];
  function distancePage() {
    const top=base=>extremes(road.map(km=>({km,label:options.km[km],...measure({base,km})})));
    const lead=top('pares'),national=top('brasil');
    const change=v=>v.d>0?'ganho':'recuo';
    const title=lead?.d && !lead.tie?
      `Nas mesmas provas, o maior ${change(lead)} foi na faixa de <em>${lead.label.toLowerCase()}</em>`:
      'Como as chegadas variaram <em>por distância?</em>';
    const pairChange=()=>{
      if (!lead) return 'Não há chegadas de rua com distância identificada nos pares.';
      const women=measure({km:lead.km,sexo:'F'});
      const contribution=women.d>0 && lead.d>=women.d
        ?`O feminino respondeu por <b>${num(women.d)}</b>, ou ${pct(women.d,lead.d)} desse ganho.`
        :`Saldo feminino de <b>${signed(women.d)}</b>.`;
      return `${Math.abs(lead.d)===1?'chegada':'chegadas'} na faixa de ${lead.label.toLowerCase()} nas mesmas provas. ${contribution}${lead.d && lead.tie?' Outra faixa divide a liderança.':''}`;
    };
    const nationalChange=()=>{
      if (!national) return 'A base nacional não tem chegadas de rua com distância identificada.';
      const {km,label,d,tie}=national;
      const comparison=pairs?`No grupo de ${label.toLowerCase()} das provas comparáveis, o saldo feminino foi de <b>${signed(measure({km,sexo:'F'}).d)}</b> e o masculino de ${signed(measure({km,sexo:'M'}).d)}. `:'';
      const rank=d?`o maior ${change(national)}${tie?', em empate com outra faixa':''}`:'saldo zero';
      return `${comparison}Na base nacional, a faixa de ${label.toLowerCase()} registrou ${rank} entre as distâncias de rua (${signed(d)}).`;
    };
    return {
      label:'Gênero e distância',title,
      body:`<div class="pc-grid"><div class="pc-copy">
        <strong class="pc-big">${lead?signed(lead.d):'—'}</strong>
        <p>${pairChange()}</p>
        <p>${nationalChange()}</p>
      </div>${byGender('km')}</div>
      <p class="pc-note">As faixas de distância seguem o quilômetro inteiro das provas de rua. O total de cada linha inclui também registros sem classificação F/M. Um evento comparável pode ter distâncias diferentes nos dois anos.</p>
      ${details('km','Distância e gênero nas três bases',street)}`
    };
  }

  // Destacar a faixa de idade com maior ganho feminino e o percurso mais frequente nela.
  // Os filtros do atalho vêm dos mesmos critérios usados no texto.
  function exampleBySize() {
    const age=extremes(options.idade.slice(0,7).map((label,i)=>({
      label,idade:String(i),...measure({base:'controle',sexo:'F',idade:i})
    })));
    if (!age) {
      example={base:pairs?'pares':'brasil',eixo:'porte'};
      return {selection:[],html:'<p>Não há chegadas femininas no grupo com faixa completa. A consulta permite comparar os portes na base mais ampla.</p>'};
    }
    const byAge={base:'controle',sexo:'F',idade:age.idade,eixo:'porte'};
    const distances=road.map(km=>({km,...measure({...byAge,km})})).sort((a,b)=>(b.a+b.b)-(a.a+a.b));
    const km=distances[0].a || distances[0].b ? distances[0].km : 'todos';
    example={...byAge,km};
    const volumes=sizeLabels.map((label,i)=>({label,i,n:baseCounts.controle[0][i],
      ...measure({...example,porte:String(i)})})).filter(g=>g.a || g.b).sort((a,b)=>b.d-a.d);
    const selection=volumes.length>1?[volumes[0],volumes.at(-1)]:volumes;
    const lines=selection.map(r=>`Na faixa de ${r.label} chegadas (${races(r.n)}), o total passou de ${num(r.a)} para ${num(r.b)}.`);
    return {selection,html:`<b>Mulheres · ${age.label} anos · ${km==='todos'?'Todas as distâncias':'Rua '+options.km[km].toLowerCase()}</b>
      <p>Em ${bases.controle}, comparamos esse grupo por porte de ${previous}. ${lines.join(' ')}
        ${selection.some(r=>r.n<5)?'Amostras pequenas exigem cautela.':''}</p>`};
  }

  function sizePage() {
    const groups=sizeLabels.map((label,i)=>({label,...measure({porte:String(i),sexo:'F'})}));
    const lead=extremes(groups);
    const {selection,html}=exampleBySize();
    const rates=selection.map(({i})=>groups[i]).map(g=>g.a?
      `${g.label} (${rate(g.d,g.a)})`:`${g.label} (${signed(g.d)} sem base de comparação em ${previous})`);
    const detail=lead?.d?
      `Em ${races(pairs)}, a faixa de <b>${lead.label} chegadas</b> em ${previous} registrou o maior ${lead.d>0?'ganho':'recuo'} no feminino${lead.tie?', em empate com outra faixa':''}. ${Math.abs(lead.d)===1?'Foi':'Foram'} ${arrivals(Math.abs(lead.d))} a ${lead.d>0?'mais':'menos'}.`:
      lead?'O total feminino se manteve em todos os portes.':'Não há chegadas femininas nas provas comparáveis.';
    return {
      label:'Gênero, idade e porte da prova',
      title:lead?.d>0?'Onde o <em>feminino</em> mais avançou?':'Como variou o <em>feminino</em> por porte?',
      body:`<div class="pc-grid"><div class="pc-copy">
        <p>${detail}</p>
        ${rates.length?`<p>Variação feminina por porte nas provas comparáveis · ${rates.join(' e ')}.</p>`:''}
        <p class="pc-note">O gráfico mantém o porte de ${previous}. Os totais incluem as chegadas sem classificação F/M.</p>
      </div>${byGender('porte')}</div>
      <div class="pg-example">${html}
        <a href="#panorama-15" data-pg-example>${selection.length?'Ver esse grupo por porte':'Comparar os portes'} ↓</a>
      </div>
      ${details('porte','Porte e gênero nas três bases',sizeNote())}`
    };
  }

  const filters={base:bases,sexo:{todos:'Todos',...options.sexo},idade:['Todas',...options.idade],
    km:{todos:'Todas',...options.km,...individual},porte:['Todos',...options.porte],eixo:titles};
  function select(key,label) {
    const choices=filters[key];
    const pairs=Array.isArray(choices)?choices.map((v,i)=>[i?String(i-1):'todos',v]):Object.entries(choices);
    return `<label>${label}<select data-pg="${key}">${pairs.map(([k,v])=>
      `<option value="${k}" ${state[key]===k?'selected':''}>${esc(v)}</option>`).join('')}</select></label>`;
  }
  function results() {
    const v=measure(state);
    const {base,eixo,sexo,km,idade,porte}=state;
    const universe=measure({...state,idade:'todos'}),missing=measure({...state,idade:'7'});
    const covered=year=>universe[year]?Number((100*(1-missing[year]/universe[year])).toFixed(4)):null;
    const context={Base:bases[base],'Filtro de gênero':filters.sexo[sexo],
      'Filtro de idade':options.idade[idade]||'Todas','Filtro de distância':filters.km[km],
      'Filtro de porte':options.porte[porte]||'Todos','Ano do porte':base==='brasil'?'Cada ano':String(previous),
      [`Faixa identificada antes do filtro de idade em ${previous} (%)`]:covered('a'),
      [`Faixa identificada antes do filtro de idade em ${year} (%)`]:covered('b')};
    const list=[];
    for (const [key,label] of Object.entries(options[eixo])) {
      // Um filtro de km inteiro fica dentro da respectiva faixa, sem contar os dois.
      const single=eixo==='km' && Object.hasOwn(individual,km);
      const active=single?bins[Object.keys(singles).find(i=>singles[i]===km)]:state[eixo];
      if (active!=='todos' && active!==key) continue;
      list.push([[single?individual[km]:label],measure({...state,[eixo]:single?km:key})]);
    }
    const title=base==='brasil'?'Porte de cada ano':'Porte de '+previous;
    const caption=`${bases[base]} · ${title.toLowerCase()}`;
    const content=table('perfil-cruzamento',caption,[eixo==='porte'?title:titles[eixo]],list,context);
    const empty=!v.a && !v.b;
    const note=empty?'Nenhuma chegada nos dois anos. Altere um dos filtros.':!v.a?
      `Sem chegadas em ${previous}. Não há base para calcular a variação percentual.`:
      v.a<100?`Menos de 100 chegadas em ${previous}. Pequenas diferenças podem gerar grandes variações percentuais.`:'';
    const coverage=`Faixa etária identificada antes do filtro de idade · ${pct(universe.a-missing.a,universe.a,2)} em ${previous} e ${pct(universe.b-missing.b,universe.b,2)} em ${year}.`;
    const caution=(eixo==='idade'||idade!=='todos') && (missing.a||missing.b)
      ?` A cobertura pode afetar o saldo por idade.${complete?` Compare também com o grupo de ${bases.controle}.`:""}`:'';
    return `<p class="pg-print">${Object.values(context).slice(0,5).map(esc).join(' · ')}</p>
      <div class="pg-totais" role="status">
      ${[['Chegadas em '+previous,num(v.a)],['Chegadas em '+year,num(v.b)],['Saldo',signed(v.d)],['Variação',rate(v.d,v.a)]].map(([label,value])=>
        `<span>${label}<b class="${value.startsWith('−')?'pc-neg':''}">${value}</b></span>`).join('')}</div>
      ${note?`<p class="pg-alert">${note}</p>`:''}
      ${empty?'':`<p class="pg-coverage">${coverage}${caution}</p>`}
      ${empty?'':content}
      <div class="pg-bottom">
        <button type="button" class="pc-save" data-pg-csv="perfil-cruzamento" ${empty?'disabled':''}>Baixar seleção em CSV ↓</button>
      </div>`;
  }
  function explore() {
    return {
      label:'Cruzar gênero, idade, distância e porte',
      title:'<em>Compare os públicos</em> das provas',
      body:`<p class="pc-intro">Escolha a base e combine os filtros. Em “Detalhar por”, selecione como dividir as chegadas da sua seleção.</p>
      <div class="pg-filters">
        ${select('base','Base de comparação')+select('sexo','Gênero')+select('idade','Faixa etária')+
          select('km','Distância de rua')+select('porte','Porte em chegadas')+select('eixo','Detalhar por')}
        <button type="button" data-pg-reset>Limpar filtros</button>
      </div>
      <div class="pg-result">${results()}</div>
      <details class="pc-details" id="pg-method" ${document.getElementById('pg-method')?.open?'open':''}>
        <summary>Como interpretar os cruzamentos</summary>
        <p>${sizeNote()} A base de ${races(complete)} exige uma faixa de idade identificada em todas as chegadas de ambas as edições. A idade é medida em 31/12 de cada ano, por nascimento válido ou categoria integralmente contida na faixa.</p>
        <p>${street} As opções de 5, 10, 21 e 42 km refinam as faixas maiores. Por exemplo, 21,097 km entra em 21 km. “Todas” inclui chegadas fora do recorte de rua.</p>
        <p>Quando o eixo detalhado já tem um filtro, a tabela exibe só o item escolhido. Selecione “Todos” ou “Todas” nesse filtro para comparar as categorias. O CSV registra os critérios e as contagens do recorte. Uma célula sem chegadas em ${previous} fica sem taxa de variação.</p>
        <small>${method}</small>
      </details>`
    };
  }
  function update() {
    const panel=root.querySelector('#panorama-15');
    for (const select of panel.querySelectorAll('[data-pg]')) select.value=state[select.dataset.pg];
    panel.querySelector('.pg-result').innerHTML=results();
  }
  root.addEventListener('change',event=>{
    const key=event.target.dataset.pg;
    if (!Object.hasOwn(defaults,key)) return;
    state[key]=event.target.value;
    update();
  });
  root.addEventListener('click',event=>{
    const button=event.target.closest('[data-pg-csv],[data-pg-reset],[data-pg-example]');
    if (!button) return;
    if (button.dataset.pgCsv) return save(button.dataset.pgCsv);
    if (event.ctrlKey || event.metaKey || event.altKey || event.shiftKey) return;
    Object.assign(state,defaults);
    if (button.hasAttribute('data-pg-example'))
      Object.assign(state,example);
    update();
  });

  window.PerfilCrescimento={
    render(fragment,{data,section}) {
      const target=fragment.getElementById('panorama-7');
      if (!target || !prepare(data)) return;
      const pages=[genderPage(),agePage(),distancePage(),sizePage(),explore()];
      const template=document.createElement('template');
      template.innerHTML=pages.map((p,i)=>section('panorama-'+(11+i),'01',p.title,'',p.body)).join('');
      Array.from(template.content.children).forEach((page,i)=>{
        page.classList.add('pc991','pg-growth');
        page.dataset.label=pages[i].label;
      });
      target.before(template.content);
    }
  };
})();
