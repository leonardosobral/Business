(function () {
  'use strict';

  const radii=[0,25,50,100], windows=['day','weekend','7','14'], bases=['results','all','similar'];
  const labels=['Sem coincidência','Só em 2026','Só em 2025','Nos dois anos'];
  const sizes=['1 a 99','100 a 499','500 a 999','1.000 a 4.999','5.000 ou mais'];
  const periodName={day:'Mesmo dia',weekend:'Fim de semana',7:'±7 dias',14:'±14 dias'};
  const baseName={results:'Com chegadas',all:'Todos os cadastros',similar:'Perfil feminino próximo'};
  const area=r=>r?'Até '+r+' km':'Mesmo município';
  const dateKey=d=>Date.parse(d)/86400000;
  const point=e=>Number.isFinite(e.lat)&&Number.isFinite(e.lon);
  const rate=(x,y)=>100*(y-x)/x;
  const volume=e=>[100,500,1000,5000].filter(n=>e.n>=n).length;
  const clean=v=>v.toLowerCase().normalize('NFD').replace(/[^a-z0-9]/g,'');
  const total=(rows,get)=>rows.reduce((s,r)=>s+get(r),0);

  // O calendário de vizinhos é nacional, mesmo ao filtrar os pares de uma UF.
  // Indexar só as datas relevantes para cada alvo. A mesma lista serve aos 48 cenários.
  function prepare({eventos,pares,corte,data,distance}) {
    const dates=new Map(),ids=new Set(),coverage=[];
    for (const year of [2025,2026]) {
      const start=dateKey(year+'-01-01'),end=dateKey(year+corte.slice(4));
      const c={year,start,end,all:0,results:0,places:0,located:0,points:0,locatedPoints:0};
      coverage.push(c);
      for (const e of eventos) {
        if (e.ano!==year||ids.has(e.id)) continue;
        const t=dateKey(e.data);
        if (!(start<=t&&t<=end)) continue;
        ids.add(e.id);
        c.all++;
        if (e.n>0) c.results++;
        if (!e.chave) continue;
        c.places++;
        if (e.n>0) c.located++;
        if (point(e)) {c.points++;if (e.n>0) c.locatedPoints++;}
        if (!dates.has(t)) dates.set(t,[]);
        dates.get(t).push(e);
      }
    }
    function index(e) {
      const t=dateKey(e.data),dow=new Date(e.data).getUTCDay(),year=coverage[e.ano-2025];
      const margin=Math.min(t-year.start,year.end-t);
      const saturday=dow===6?t:dow===0?t-1:null;
      const weekend=saturday!=null&&saturday>=year.start&&saturday+1<=year.end;
      const hits=[];
      for (let day=Math.max(year.start,t-14);day<=Math.min(year.end,t+14);day++) {
        const list=dates.get(day);
        if (!list) continue;
        for (const other of list) {
          if (other.id===e.id) continue;
          const local=e.chave===other.chave;
          if (!local&&(!point(e)||!point(other)||Math.abs(e.lat-other.lat)>1)) continue;
          const km=local?0:distance(e,other);
          if (!(km>=0&&km<=100)) continue;
          // Comparação de frações antes de arredondar, inclusive no limite de dez pontos.
          const similar=other.n>0&&10*Math.abs(e.f*other.n-other.f*e.n)<=e.n*other.n;
          hits.push({other,local,km,similar,days:day-t,weekend:weekend&&(day===saturday||day===saturday+1)});
        }
      }
      hits.sort((a,b)=>Math.abs(a.days)-Math.abs(b.days)||a.km-b.km||a.other.id-b.other.id);
      return {hits,margin,weekend};
    }
    const rows=[];
    pares.forEach(([a,b],i)=>{
      if (!a.chave||!b.chave||!ids.has(a.id)||!ids.has(b.id)||!a.n||!b.n) return;
      const left=index(a),right=index(b);
      const p=data.panorama_crescimento.pares[i];
      const km=new Set(p.km.filter(([,x,y])=>y>0).map(([k])=>Math.floor(Number(k))).filter(Number.isFinite));
      rows.push({a,b,left,right,km,size:volume(a),moved:a.month!==b.month,
        variation:rate(a.n,b.n),coords:point(a)&&point(b),weekend:left.weekend&&right.weekend,
        margin:Math.min(left.margin,right.margin),search:[a.id,b.id,a.nome,b.nome,a.cidade,b.cidade,b.uf].map(v=>clean(String(v))).join(' ')});
    });
    return {rows,coverage,count:pares.length,corte};
  }

  function inWindow(h,w) {
    return w==='day'?h.days===0:w==='weekend'?h.weekend:Math.abs(h.days)<=Number(w);
  }
  function matches(h,f) {
    return (f.radius?h.km<=f.radius:h.local)&&inWindow(h,f.window)&&
      (f.base==='all'||(f.base==='similar'?h.similar:h.other.n>0));
  }
  function measure(model,f) {
    const rows=[],span=Number(f.window)||0;
    for (const r of model.rows) {
      if ((f.radius&&!r.coords)||(f.window==='weekend'&&!r.weekend)) continue;
      const partial=r.margin<span;
      if (partial&&f.full) continue;
      const before=r.left.hits.filter(h=>matches(h,f)),after=r.right.hits.filter(h=>matches(h,f));
      rows.push({...r,before,after,partial,group:(before.length?2:0)+(after.length?1:0)});
    }
    return rows;
  }
  function stats(rows) {
    const n=rows.length,x=total(rows,r=>r.a.n),y=total(rows,r=>r.b.n);
    const sorted=rows.map(r=>rate(r.a.n,r.b.n)).sort((a,b)=>a-b);
    const q=p=>{
      if (!n) return null;
      const k=p*(n-1),i=Math.floor(k);
      return sorted[i]+(sorted[Math.ceil(k)]-sorted[i])*(k-i);
    };
    const down=sorted.filter(v=>v<0).length,equal=sorted.filter(v=>v===0).length;
    return {n,x,y,delta:y-x,down,equal,up:n-down-equal,median:q(.5),q1:q(.25),q3:q(.75),
      growth:n?rate(x,y):null,partial:rows.filter(r=>r.partial).length};
  }
  const split=rows=>labels.map((_,i)=>stats(rows.filter(r=>r.group===i)));
  if (typeof module!=='undefined'&&module.exports) {
    module.exports={prepare,measure,stats};
    return;
  }

  const main=document.getElementById('content');
  let source,model,ui,esc,options,view;
  const initial=()=>({radius:0,window:'day',base:'results',full:false,uf:'',size:'',month:'',move:'',km:'',
    axis:'size',matrix:'1',group:'',search:'',race:null});
  const optionsFor=items=>items.map(v=>[v,v]);
  const labelSize=sizes.map((s,i)=>[String(i),s]);
  const distances=[5,10,21,42];
  const axes={size:'Porte em 2025',month:'Mês em 2026',move:'Mudança de mês',km:'Distâncias em 2026'};
  const categories=key=>({
    size:labelSize,month:source.months.map((m,i)=>[String(i+1),m]),
    move:[['same','Mesmo mês'],['moved','Mudou de mês']],
    km:[...distances.map(k=>[String(k),k+' km']),['other','Outra distância'],['none','Sem as quatro principais']]
  })[key];
  const inCategory=(row,key,val)=>{
    if (key==='size') return row.size===Number(val);
    if (key==='month') return row.b.month+1===Number(val);
    if (key==='move') return row.moved===(val==='moved');
    if (val==='other') return [...row.km].some(k=>!distances.includes(k));
    if (val==='none') return !distances.some(k=>row.km.has(k));
    return row.km.has(Number(val));
  };
  const categoryLabel=k=>categories(k).find(([v])=>v===options[k])?.[1]||'Todos';
  const fmt=v=>ui.fmt(v), signed=v=>ui.signed(v);
  const percent=new Intl.NumberFormat('pt-BR',{minimumFractionDigits:2,maximumFractionDigits:2});
  const pct=v=>v==null?'—':percent.format(v)+'%';
  const change=v=>v==null?'—':(v<0?'−':v>0?'+':'')+pct(Math.abs(v));
  const date=str=>str.split('-').reverse().join('/');
  const place=e=>e.cidade+' · '+e.uf;
  const flags=s=>!s.n?'Sem pares':s.n<5?'Menos de 5':s.n<20?'Amostra pequena':'';
  const display=(s,k)=>s.n>=5?change(s[k]):'—';
  const groupOptions=labels.map((g,i)=>[String(i),g]);
  const caveat='A coincidência indica proximidade no calendário. Horários, trajetos, divulgação e público podem ser diferentes. A variação observada não mede o efeito causal de outra prova.';
  const small='Com menos de cinco pares, omitimos taxas e quartis. O asterisco indica grupos de cinco a 19, sensíveis a poucas provas.';
  const person='O perfil próximo exige chegadas e até 10 pontos percentuais de diferença na participação feminina entre as duas provas do mesmo ano. É um indício de composição semelhante. A base não identifica quantas pessoas correriam as duas.';
  const select=(key,label,items,all='')=>`<label>${label}<select data-id-filter="${key}">${all?ui.option('',all,options[key]):''}${items.map(([v,t])=>ui.option(v,t,options[key])).join('')}</select></label>`;
  const save=(name,label)=>`<button type="button" data-id-save="${name}">${label} ↓</button>`;
  const link=(n,label)=>`<a href="#impacto${n===1?'':'-'+n}">${label} →</a>`;
  const note=text=>ui.note(text);
  const actions=content=>`<div class="tt-actions">${content}</div>`;
  const cap=(name,n)=>name+(n>=5&&n<20?' *':'');
  const nav=()=>actions(link(1,'Cenário')+link(2,'Datas e raios')+link(3,'Perfil das provas')+link(4,'Consultar uma prova'));

  function scenario() {
    const f=options;
    const parts=[f.uf||'Brasil',area(f.radius),periodName[f.window],baseName[f.base]];
    if (Number(f.window)) parts.push(f.full?'Só janelas completas':'Até o corte');
    for(const k of Object.keys(axes)) if(f[k]) parts.push(axes[k]+' · '+categoryLabel(k));
    return `<p class="id-context">${parts.join(' / ')}</p>`;
  }
  function controls() {
    const f=options;
    return `<div class="tt-query id-controls">
      ${select('radius','Local das outras provas',radii.map(v=>[v,area(v)]))}
      ${select('window','Encerramento',windows.map(w=>[w,periodName[w]]))}
      ${select('base','Outras provas',Object.entries(baseName))}
      ${select('uf','UF dos pares',optionsFor(source.ufs),'Brasil')}
    </div>${Number(f.window)?`<div class="tt-toolbar">${select('full','Limites do período',[[false,'Usar os dias disponíveis'],[true,'Só janelas completas']])}</div>`:''}`;
  }
  function calculate() {
    const f=options;
    const subset={rows:model.rows.filter(r=>(!f.uf||r.b.uf===f.uf)&&Object.keys(axes).every(k=>!f[k]||inCategory(r,k,f[k])))};
    const rows=measure(subset,f);
    const groups=split(rows);
    const byBase=bases.map(base=>base===f.base?rows:measure(subset,{...f,base}));
    const segments=Object.fromEntries(Object.keys(axes).map(key=>[key,categories(key).map(([id,label])=>{
      const sub=rows.filter(r=>inCategory(r,key,id));
      return {label,groups:split(sub),all:stats(sub)};
    })]));
    view={subset,rows,groups,byBase,segments,all:stats(rows),scenarios:new Map()};
  }
  const statsHead=['Pares','Saldo','Mediana','1º quartil','3º quartil','Quedas','% em queda','Chegadas 2025','Chegadas 2026','Variação conjunta'];
  const values=s=>[fmt(s.n),s.n?signed(s.delta):'—',display(s,'median'),display(s,'q1'),display(s,'q3'),
    s.n?fmt(s.down):'—',s.n>=5?pct(100*s.down/s.n):'—',s.n?fmt(s.x):'—',s.n?fmt(s.y):'—',display(s,'growth')];
  const groupTable=()=>ui.table('Variação das chegadas por grupo',['Coincidência',...statsHead],
    [...view.groups,view.all].map((s,i)=>[cap(labels[i]||'Todos os pares',s.n),...values(s)]));

  function overview() {
    const {groups,all,subset}=view;
    const s=groups[1],none=groups[0],f=options;
    const scale=Math.max(1,...groups.map(x=>x.n>=5?Math.abs(x.median):0));
    const n=subset.rows.length;
    const trend=[
      [s.down,'teve queda','tiveram queda'],[s.up,'cresceu','cresceram'],[s.equal,'manteve o volume','mantiveram o volume']
    ].filter(([n])=>n).map(([n,one,many])=>fmt(n)+' '+(n===1?one:many));
    const outcomes=trend.length>1?trend.slice(0,-1).join(', ')+' e '+trend.at(-1):trend[0];
    const headline=all.n?`Em ${fmt(all.n)} ${all.n===1?"par analisado":"pares analisados"}, ${s.n?`<b>${fmt(s.n)}</b> ${s.n===1?"passou":"passaram"}`:"nenhum passou"} a coincidir com outra prova em 2026. ${s.n>=5?
      `Nesse grupo, ${outcomes}.${none.n>=5?` A mediana foi de <b>${change(s.median)}</b>, frente a <b>${change(none.median)}</b> no grupo sem coincidência.`:''}`:''}`:
      'Nenhum par atende ao recorte. Amplie os filtros ou volte ao cenário inicial.';
    const chart=`<figure class="id-chart"><figcaption>Crescimento mediano por prova <span>Variação de 2025 para 2026</span></figcaption>
      ${groups.map((s,i)=>`<div class="tt-delta"><span>${cap(labels[i],s.n)}<small>${fmt(s.n)} ${s.n===1?'par':'pares'}</small></span>
      <i aria-hidden="true"><u class="${s.median<0?'left':''}" style="width:${s.n>=5?50*Math.abs(s.median)/scale:0}%"></u></i>
      <strong>${display(s,'median')}</strong></div>`).join('')}</figure>`;
    return `${scenario()}
      <p class="tt-lead" aria-live="polite">${headline}</p>
      ${controls()}
      <div class="tt-actions id-reset"><button type="button" data-id-reset>Restaurar cenário inicial</button>${link(3,'Filtrar porte, mês e distâncias')}</div>
      ${all.n?chart+groupTable():''}
      ${all.n&&groups.some(s=>s.n>0&&s.n<20)?note(small):''}
      ${note(`${ui.period()}. Cada par entra uma vez, mesmo com várias provas por perto. ${n?'Pares elegíveis entre os que têm sede identificada no recorte · '+fmt(all.n)+' de '+fmt(n)+'. ':''}${f.window==='weekend'?'Ambas as edições precisam encerrar no sábado ou domingo de um fim de semana completo. ':''}${Number(f.window)?`As janelas incluem o próprio dia e até ${f.window} dias antes e depois. ${f.full?'Excluímos as janelas incompletas.':fmt(all.partial)+' pares têm janelas incompletas.'} `:''}${f.base==='similar'?person+' ':''}${caveat}`)}
      <details><summary>Como interpretar os grupos e quartis?</summary>
      <p>“Só em 2026” reúne os pares que passaram a coincidir. “Só em 2025” reúne os que deixaram de coincidir. Cada edição usa a própria sede e data final cadastrada. Em cada ano, excluímos o próprio ID. A mesma vizinha pode aparecer em comparações de pares distintos.</p>
      <p>O saldo soma a diferença de chegadas. A mediana dá o mesmo peso a cada prova. O intervalo entre os quartis contém a metade central das variações. Interpolamos os valores ordenados em (n − 1) × p. A variação conjunta usa os totais anuais. ${small}</p></details>
      ${actions(save('grupos','Grupos em CSV')+link(2,'Comparar os cenários')+link(4,'Conferir uma prova'))}`;
  }

  // Guardar os resumos e descartar as listas de vizinhas dos demais cenários.
  function snapshot(radius,window,base) {
    const key=[radius,window,base].join('/');
    if (!view.scenarios.has(key)) {
      const rows=measure(view.subset,{...options,radius,window,base});
      view.scenarios.set(key,split(rows));
    }
    return view.scenarios.get(key);
  }
  function matrix() {
    const f=options,g=Number(f.matrix);
    const byBase=view.byBase.map(split);
    const [withResults,all]=view.byBase;
    const kept=withResults.filter((r,i)=>r.group===2&&all[i].group===2).length;
    const was=byBase[0][2],now=byBase[1][2];
    const day=snapshot(f.radius,'day',f.base)[g],week=snapshot(f.radius,'7',f.base)[g];
    const rows=radii.map(radius=>`<tr><th scope="row">${area(radius)}</th>${windows.map(w=>{
      const s=snapshot(radius,w,f.base)[g],id=radius+'-'+w;
      return `<td><button data-id-scene="${id}" aria-pressed="${radius===f.radius&&f.window===w}" aria-label="${area(radius)}, ${periodName[w]}, ${display(s,'median')}, ${s.n} pares">
        ${display(s,'median')}<small>${cap(fmt(s.n)+(s.n===1?' par':' pares'),s.n)}</small></button></td>`;
    }).join('')}</tr>`);
    return `<p class="tt-lead">${day.n>=5&&week.n>=5?
      `No grupo “${labels[g]}”, a mediana é <b>${display(day,'median')}</b> no mesmo dia (${fmt(day.n)} pares) e <b>${display(week,'median')}</b> com até sete dias de diferença (${fmt(week.n)} pares).`:
      'Compare a mediana e o número de pares em cada combinação.'} Mudar a janela muda quem entra no grupo.</p>
      ${scenario()}
      <div class="tt-toolbar">${select('matrix','Grupo na matriz',groupOptions)}
        ${select('base','Outras provas',Object.entries(baseName))}
        ${select('full','Limites de ±7 e ±14 dias',[[false,'Usar os dias disponíveis'],[true,'Só janelas completas']])}</div>
      <div class="tt-scroll" role="region" tabindex="0" aria-label="Matriz de datas e raios"><table class="id-matrix">
        <caption>Mediana e pares · ${labels[g]}</caption><thead><tr><th scope="col">Local</th>${windows.map(w=>`<th scope="col">${periodName[w]}</th>`).join('')}</tr></thead>
        <tbody>${rows.join('')}</tbody></table></div>
      ${note('Selecione uma célula para aplicar a data e o raio aos quatro quadros. O raio inclui o município da prova e sedes de outras UFs, em linha reta. O fim de semana exige sábado e domingo dentro do período e encerramento em um desses dias nos dois anos. ±7 e ±14 incluem o próprio dia e os dois limites, até o corte de cada ano. '+small)}
      ${ui.table('Como muda a referência · '+area(f.radius)+' · '+periodName[f.window],['Outras provas',...labels],
        byBase.map((groups,i)=>[baseName[bases[i]],...groups.map(s=>cap(fmt(s.n)+' · '+display(s,'median'),s.n))]))}
      ${was.n&&now.n?`<p class="tt-read">Dos ${fmt(was.n)} pares com coincidência só em 2025 pela base com chegadas, ${fmt(kept)} permanecem nesse grupo quando incluímos todos os cadastros. Saem ${fmt(was.n-kept)} e entram ${fmt(now.n-kept)}. ${was.n>=5&&now.n>=5?`A mediana passa de <b>${display(was,'median')}</b> para <b>${display(now,'median')}</b>.`:''}</p>`:''}
      ${note(person)}
      <details><summary>Cobertura do calendário nacional e limites da comparação</summary>
      ${ui.table('Base de busca em cada ano',['Ano','Cadastros','Com chegadas','Cobertura','Cadastros com sede','Com chegadas e sede','Cadastros com coordenadas','Com chegadas e coordenadas'],
        model.coverage.map(c=>[String(c.year),fmt(c.all),fmt(c.results),ui.pct(c.results,c.all),fmt(c.places),fmt(c.located),fmt(c.points),fmt(c.locatedPoints)]))}
      <p>${fmt(model.rows.length)} de ${fmt(model.count)} pares têm sede identificada nos dois anos. Os raios exigem coordenadas. Todos os cadastros podem incluir provas sem chegadas observadas. A cobertura da coleta varia entre os anos. Os filtros das provas analisadas preservam a busca nacional de vizinhas.</p>
      <p>Os grupos se sobrepõem entre cenários. ${caveat}</p></details>
      ${actions(save('cenarios','48 cenários em CSV')+link(1,'Ver o cenário escolhido')+link(3,'Comparar perfis'))}`;
  }
  function breakdown() {
    const f=options;
    const big=view.segments.size.at(-1).groups[1],s=view.groups[1];
    const intro=big.n>=5&&s.n>big.n?
      `Entre os ${fmt(s.n)} pares que passaram a coincidir, os ${fmt(big.n)} que partiram de 5 mil chegadas ou mais tiveram saldo de <b>${signed(big.delta)}</b>. O saldo de todo o grupo foi <b>${signed(s.delta)}</b>.`:
      'Compare provas que partiram de portes semelhantes e separe as que mudaram de mês.';
    const groupValues=s=>s.n?cap(fmt(s.n)+' · '+display(s,'median'),s.n):'—';
    const body=view.segments[f.axis].filter(row=>row.all.n);
    return `<p class="tt-lead">${intro}</p>
      ${scenario()}
      <div class="tt-query">${Object.keys(axes).map(k=>select(k,axes[k],categories(k),'Todos')).join('')}</div>
      <div class="tt-actions id-reset"><button type="button" data-id-clear>Limpar filtros de perfil</button>${link(1,'Escolher cenário e UF')}</div>
      ${note('Estes filtros valem para os pares nos quatro quadros. A busca pelas outras provas continua em todas as modalidades e portes. O porte inicial considera todas as chegadas de 2025. Mês e distâncias usam a edição de 2026.')}
      <div class="tt-tabs">${Object.entries(axes).map(([key,v])=>`<button type="button" data-id-axis="${key}" aria-pressed="${f.axis===key}">${v}</button>`).join('')}</div>
      ${body.length?ui.table('Pares e mediana de crescimento · '+axes[f.axis],[axes[f.axis],'Pares',...labels],
        body.map(row=>[row.label,fmt(row.all.n),...row.groups.map(groupValues)]))+
        `<details><summary>Ver saldos, quedas e quartis por grupo</summary>${ui.table('Distribuição por perfil',[axes[f.axis],'Coincidência',...statsHead],
          body.flatMap(row=>row.groups.map((s,i)=>[row.label,cap(labels[i],s.n),...values(s)])))}</details>`:
        '<p class="tt-read">Nenhum par combina esses filtros. Limpe o perfil ou amplie o cenário.</p>'}
      ${note(f.axis==='km'?'As distâncias podem se sobrepor. Para 5 km, por exemplo, basta uma chegada de 5 até menos de 6 km. “Outra distância” inclui qualquer percurso fora das quatro faixas, mesmo que a prova também tenha 5, 10, 21 ou 42 km. “Sem as quatro principais” exclui essas quatro faixas. As variações usam todas as chegadas da prova.':f.axis==='move'?'A mudança usa o mês de encerramento em cada ano. Até um deslocamento de poucos dias pode atravessar o mês.':'As linhas consideram os pares elegíveis com os filtros acima. O perfil de quem correu, a oferta de distâncias e a cobertura também podem mudar.')}
      ${note(small)}
      ${actions(save('perfis','Quatro recortes em CSV')+link(4,'Consultar as provas'))}`;
  }

  function review(e,h) {
    return h.local&&h.days===0&&e.n>0&&h.other.n===e.n&&h.other.f===e.f;
  }
  const toReview=r=>r.before.some(h=>review(r.a,h))||r.after.some(h=>review(r.b,h));
  const nearby=h=>h.local?'Mesma sede':percent.format(h.km)+' km';
  const kmLabel=r=>[...r.km].sort((a,b)=>a-b).map(k=>k||'<1').join(' / ');
  const title=e=>e.nome+' · '+place(e)+' · '+e.id;
  function selection() {
    const f=options,query=f.search.trim().split(/\s+/).map(clean);
    const list=view.rows.filter(r=>(!f.group||(f.group==='check'?toReview(r):r.group===Number(f.group)))&&query.every(word=>r.search.includes(word)));
    const active=list.find(r=>r.b.id===f.race)||list.find(r=>r.group===1&&!toReview(r))||list[0];
    return {list,active};
  }
  function detail(r) {
    const rows=[[r.a,r.before],[r.b,r.after]];
    const count=r.before.length+r.after.length;
    const other=rows.flatMap(([e,hits])=>hits.map(h=>[h.other.nome,date(h.other.data),place(h.other),nearby(h),signed(h.days),
      h.other.n?fmt(h.other.n):'Sem chegadas',ui.pct(h.other.f,h.other.n),String(h.other.id),review(e,h)?'Revisar':'']));
    return `<div class="id-case">
      <span>${labels[r.group]} · ${r.moved?'mudou de mês':'mesmo mês'}${r.partial?' · janela parcial':''}</span>
      <h3>${esc(r.b.nome)}</h3>
      <p class="tt-read">De ${fmt(r.a.n)} para ${fmt(r.b.n)} chegadas · <b>${change(r.variation)}</b> · saldo de ${signed(r.b.n)}</p></div>
      ${ui.table('As duas edições',['Prova','Encerramento','Município','Chegadas','Feminino','Outras provas','ID'],
        rows.map(([e,hits])=>[e.nome,date(e.data),place(e),fmt(e.n),ui.pct(e.f,e.n),fmt(hits.length),String(e.id)]))}
      ${toReview(r)?'<p class="tt-read"><b>Conferir cadastro.</b> Há outro ID na mesma sede e data com os mesmos totais de chegadas e de mulheres. Verifique se são realizações distintas. Mantivemos os dois registros.</p>':''}
      ${count?ui.table('Outras provas · '+fmt(count)+(count===1?' registro':' registros')+' nos dois anos',['Nome','Encerramento','Município','Distância','Dias de diferença','Chegadas','Feminino','ID','Cadastro'],other.slice(0,12))+
        note((count>12?'Exibimos os primeiros 12 registros. O CSV inclui todos. ':'')+'Os dias indicam quanto a outra prova antecedeu (−) ou sucedeu (+) a edição do mesmo ano. A distância é entre sedes municipais.'):
        note('Não há outras provas identificadas neste cenário. Confira também os cadastros sem chegadas e o limite da janela.')}`;
  }
  function choices() {
    const {list,active}=selection();
    return `<p class="tt-note" role="status">${fmt(list.length)} de ${fmt(view.rows.length)} pares na seleção.</p>
      ${active?`<label>Escolher um par<select data-id-filter="race">${list.map(r=>ui.option(r.b.id,title(r.b),active.b.id)).join('')}</select></label>
        ${detail(active)}${actions(save('pares','Pares da seleção em CSV')+save('vizinhas','Outras provas desta ficha em CSV'))}`:
        '<p class="tt-read">Nenhuma prova encontrada. Tente outro nome, ID ou grupo, ou amplie os filtros.</p>'}`;
  }
  function lookup() {
    const n=view.rows.filter(toReview).length;
    return `<p class="tt-lead">Veja quais provas coincidiram com cada edição e confira se há motivos para investigar uma disputa pelo mesmo público.</p>
      ${scenario()}
      <div class="tt-toolbar">
        ${select('group','Coincidência',[...groupOptions,['check','Conferir cadastros ('+fmt(n)+')']],'Todos os grupos')}
        <label>Nome, município ou ID<input type="search" data-id-search autocomplete="off" value="${esc(options.search)}"></label>
        <button type="button" data-id-reset>Restaurar cenário inicial</button>
      </div>
      <div data-id-choice>${choices()}</div>
      <details open><summary>O que conferir antes de escolher a data?</summary>
        <p>Compare a data exata e o fim de semana, depois amplie o raio. Confira horários, deslocamento real, distâncias e perfil. Se uma prova só aparece entre os cadastros, confirme a realização com o organizador. Dois IDs podem pertencer à mesma realização.</p>
        <p>Uma queda pode acompanhar mudanças de percurso, preço, capacidade ou cobertura de resultados. Consulte os pares de porte semelhante e a dispersão antes de decidir. Uma coincidência isolada não justifica trocar a data.</p>
        ${actions('<a href="#calendario-7">Agenda por município →</a><a href="#calendario-8">Mudança de mês →</a><a href="#comparador">Provas semelhantes →</a>')}
      </details>${nav()}`;
  }

  function download(key) {
    const f=options;
    const header=['Edição','Corte','UF dos pares','Porte 2025','Mês 2026','Mudança de mês','Faixa de km em 2026','Área','Encerramento','Outras provas','Janela','Leitura'];
    const context=(o=f)=>[model.edition,model.corte,f.uf||'Brasil',...Object.keys(axes).map(categoryLabel),
      area(o.radius),periodName[o.window],baseName[o.base],Number(o.window)&&!o.full?'Até o corte':'Completa',
      'Associação sem inferência causal.'+(o.base==='similar'?' Diferença de até 10 p.p. na participação feminina.':'')];
    const records=[];
    const distribution=(o,axis,segment,groups)=>groups.forEach((s,i)=>records.push([
      ...context(o),axis,segment,labels[i],s.n,s.partial,s.x,s.y,s.delta,s.up,s.equal,s.down,
      ...['growth','q1','median','q3'].map(k=>s.n>=5?s[k]:null),flags(s)]));
    if (key==='pares') {
      header.push('Grupo','Janela incompleta','ID 2025','Nome 2025','Data 2025','Sede 2025','ID 2026','Nome 2026','Data 2026','Sede 2026',
        'Chegadas 2025','Chegadas 2026','Saldo','Variação (%)','Outras 2025','Outras 2026','Km inteiros em 2026','Conferir cadastro');
      for (const r of selection().list) records.push([...context(),labels[r.group],r.partial?'Sim':'Não',...[r.a,r.b].flatMap(e=>[e.id,e.nome,e.data,place(e)]),
        r.a.n,r.b.n,r.b.n-r.a.n,r.variation,r.before.length,r.after.length,kmLabel(r),toReview(r)?'Sim':'']);
    } else if (key==='vizinhas') {
      header.push('Grupo','Janela incompleta','ID da prova','Nome','Data','Sede','Chegadas','Feminino (%)','Outro ID','Outra prova','Outra data','Outra sede',
        'Distância entre sedes (km)','Diferença (dias)','Outras chegadas','Outro feminino (%)','Conferir cadastro');
      const r=selection().active;
      if (!r) return;
      for (const [e,hits] of [[r.a,r.before],[r.b,r.after]]) {
        const fields=[...context(),labels[r.group],r.partial?'Sim':'Não',e.id,e.nome,e.data,place(e),e.n,100*e.f/e.n];
        if (!hits.length) records.push([...fields,null,'Nenhuma identificada',null,null,null,null,null,null,null]);
        for (const h of hits) {
          const o=h.other;
          records.push([...fields,o.id,o.nome,o.data,place(o),h.km,h.days,o.n,o.n?100*o.f/o.n:null,review(e,h)?'Sim':'']);
        }
      }
    } else {
      header.push('Recorte','Categoria','Grupo','Pares','Janelas incompletas (pares)','Chegadas 2025','Chegadas 2026','Saldo','Altas','Estáveis','Quedas',
        'Variação conjunta (%)','Q1 (%)','Mediana (%)','Q3 (%)','Amostra');
      if (key==='grupos') distribution(f,'Seleção','Todos',view.groups);
      if (key==='cenarios') for (const base of bases) for (const radius of radii) for (const window of windows)
        distribution({...f,base,radius,window},'Cenário','Todos',snapshot(radius,window,base));
      if (key==='perfis') for (const [k,segments] of Object.entries(view.segments))
        for (const s of segments) distribution(f,axes[k],s.label,s.groups);
    }
    source.csv('impacto-'+key+'-'+model.edition,[header,...records]);
  }


  const pages=[
    ['O que muda quando as datas coincidem?','Concorrência e impacto das datas',overview],
    ['O resultado muda com o raio e a data?','Datas, raios e cobertura',matrix],
    ['Quais provas perderam chegadas?','Porte, mês e distâncias',breakdown],
    ['Quais provas dividiram a data?','Outras provas e planejamento',lookup]
  ];
  function update(el,selector,partial=false) {
    const panel=el.closest('[data-id-panel]');
    const y=el.getBoundingClientRect().top;
    const offset=el.closest('.tt-scroll')?.scrollLeft;
    if (partial) panel.querySelector('[data-id-choice]').innerHTML=choices();
    else main.querySelectorAll('[data-id-panel]').forEach(node=>{
      const details=[...node.querySelectorAll('details')].map(d=>d.open);
      node.innerHTML=pages[Number(node.dataset.idPanel)][2]();
      node.querySelectorAll('details').forEach((d,i)=>{if(i<details.length)d.open=details[i];});
    });
    const control=panel.querySelector(selector);
    if (control) {
      if (offset) control.closest('.tt-scroll').scrollLeft=offset;
      control.focus({preventScroll:true});
      window.scrollBy({top:control.getBoundingClientRect().top-y,behavior:'instant'});
    }
  }
  main.addEventListener('input',event=>{
    const el=event.target;
    if (!el.matches('[data-id-search]')) return;
    options.search=el.value;
    options.race=null;
    el.closest('[data-id-panel]').querySelector('[data-id-choice]').innerHTML=choices();
  });
  main.addEventListener('change',event=>{
    const el=event.target,key=el.dataset.idFilter;
    if (!key) return;
    const value=el.value;
    options[key]=['radius','race'].includes(key)?Number(value):key==='full'?value==='true':value;
    const local=key==='group'||key==='race';
    if (!local&&key!=='matrix') calculate();
    update(el,'[data-id-filter="'+key+'"]',local);
  });
  main.addEventListener('click',event=>{
    const el=event.target.closest('[data-id-panel] button');
    if (!el) return;
    const {idSave,idScene,idAxis}=el.dataset;
    if (idSave) return download(idSave);
    let query;
    if (idScene) {
      const [radius,w]=idScene.split('-');
      options.radius=Number(radius);
      options.window=w;
      query='[data-id-scene="'+idScene+'"]';
    } else if (idAxis) {
      options.axis=idAxis;
      query='[data-id-axis="'+idAxis+'"]';
    } else if (el.hasAttribute('data-id-clear')) {
      for(const key of Object.keys(axes)) options[key]='';
      query='[data-id-clear]';
    } else if (el.hasAttribute('data-id-reset')) {
      options=initial();
      query='[data-id-reset]';
    } else return;
    if (!idAxis) calculate();
    update(el,query);
  });

  window.ImpactoAnual=function (context) {
    const {root,section,data,corte,pares}=context;
    const target=root.getElementById('calendario-8');
    const edition=data.anual_publicacao?.edicao,g=data.panorama_crescimento;
    if (!target||!edition||edition!==g?.edicao||edition!==data.territorio?.edicao||
      corte!==data.meta.corte||g.pareamento!==data.meta.anual_r2.pares_execucao||
      pares.length!==g.pares.length||pares.some(([a,b],i)=>g.pares[i].ids[0]!==a.id||g.pares[i].ids[1]!==b.id||!Array.isArray(g.pares[i].km))) return;
    const previous=source?.data;
    source=context;
    ({ui,esc}=context);
    if (previous!==data||model.edition!==edition||model.corte!==corte) {
      model=prepare(context);
      model.edition=edition;
      options=initial();
      calculate();
    }
    const template=document.createElement('template');
    template.innerHTML=pages.map(([title,,draw],i)=>section(i?'impacto-'+(i+1):'impacto','05',title,'',
      `<div data-id-panel="${i}">${draw()}</div>`)).join('');
    Array.from(template.content.children).forEach((el,i)=>{
      el.classList.add('tt-geo','id-study');
      el.dataset.label=pages[i][1];
    });
    target.after(template.content);
  };
})();
