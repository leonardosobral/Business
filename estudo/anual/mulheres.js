(function () {
  'use strict';
  const main=document.getElementById('content');
  const {escape:esc}=window.EstudoData;
  const normal=s=>String(s).toLowerCase().normalize('NFD').replace(/[^a-z0-9]/g,'');
  const cities=new Map(window.MunicipiosAnual.map(([,uf,city,,capital])=>[uf+normal(city),capital?'Capitais':'Interior']));
  const regions=new Map(window.MalhaBrasil.states.map(s=>[s.uf,s.region]));
  const transitions={manteve:'Maioria nos dois anos',entrou:'Passou a ter maioria',saiu:'Deixou de ter maioria',sem:'Sem maioria nos dois anos'};
  const status={exclusiva:'Exclusiva em ao menos um ano',aberta:'Aberta nos dois anos',parcial:'Aberta em um ano e outro sem confirmação',incerta:'Sem confirmação nos dois anos'};
  const sizes=['Até 99','100 a 499','500 a 999','1.000 a 4.999','5.000 ou mais'];
  const axes={site:'Capitais e interior',region:'Região',uf:'UF',size:'Porte em 2025',distance:'Distância de rua'};
  const moves=['Alta','Estável','Queda'];
  const files=new Map();
  const qty=n=>n.toLocaleString('pt-BR');
  const decimal=n=>n.toLocaleString('pt-BR',{minimumFractionDigits:2,maximumFractionDigits:2});
  const pct=(n,d)=>d?decimal(100*n/d)+'%':'—';
  const sign=n=>n<0?'−':n>0?'+':'';
  const signed=n=>sign(n)+qty(Math.abs(n));
  const points=n=>sign(n)+(n && Math.abs(n)<.005?'<0,01':decimal(Math.abs(n)))+' p.p.';
  const sum=(rows,pick)=>rows.reduce((total,r)=>total+Number(pick(r)),0);
  const label=n=>qty(n)+(n===1?' prova':' provas');
  const alpha=(a,b)=>a.localeCompare(b,'pt-BR');
  const majority=e=>2*e.f>e.n;
  const integer=n=>Number.isSafeInteger(n)&&n>=0;
  const band=n=>sizes[[100,500,1000,5000].filter(v=>n>=v).length];
  const defaultFilters=()=>({q:'',transition:'',uf:'',rule:'',share:'',volume:'',size:'',site:'',order:'total',page:0});
  let model,axis='site',filters=defaultFilters();

  // A classificação é exata, inclusive para variações menores que 0,01 ponto percentual.
  function compare(a,b) {
    const cross=b.f*a.n-a.f*b.n;
    const transition=majority(a)?(majority(b)?'manteve':'saiu'):(majority(b)?'entrou':'sem');
    return {a,b,transition,share:Math.sign(cross),volume:Math.sign(b.f-a.f),pp:100*cross/(a.n*b.n)};
  }
  function stats(rows) {
    const matrix=Array.from({length:3},()=>[0,0,0]);
    const counts={manteve:0,entrou:0,saiu:0,sem:0};
    for (const r of rows) {
      counts[r.transition]++;
      matrix[1-r.share][1-r.volume]++;
    }
    return {...counts,matrix,n:rows.length,ma:counts.manteve+counts.saiu,mb:counts.manteve+counts.entrou,
      ta:sum(rows,r=>2*r.a.f===r.a.n),tb:sum(rows,r=>2*r.b.f===r.b.n),
      fa:sum(rows,r=>r.a.f),fb:sum(rows,r=>r.b.f),na:sum(rows,r=>r.a.n),nb:sum(rows,r=>r.b.n)};
  }

  function prepare(data) {
    const {panorama_crescimento:g,panorama_perfil:p,territorio:t,meta}=data;
    const w=p?.mulheres, ref=meta?.anual_r2?.pares;
    if (!w||!ref||p.edicao!==g?.edicao||t?.edicao!==g.edicao||p.corte!==meta.corte||t.corte!==meta.corte||
        g.pareamento!==meta.anual_r2.pares_execucao||g.pares.length!==ref.coorte_pareada.pares) return;
    const events=new Map();
    for (const [id,date,name,,,total,female] of t.eventos) {
      if (total) events.set(id,{id,date,name,total,female,n:0,f:0,x:0,legs:new Map(),km:new Map()});
    }
    const selected=new Set(g.pares.flatMap(pair=>pair.ids));
    if (selected.size!==g.pares.length*2) return;
    for (const [id,d,n,f,x] of w.linhas) {
      const e=events.get(id);
      if (!e||!selected.has(id)||!Number.isFinite(d)||d<=0||e.legs.has(d)||![n,f,x].every(integer)||!n||f+x>n) return;
      e.legs.set(d,n);
      const key=Math.floor(d);
      if (!e.km.has(key)) e.km.set(key,{n:0,f:0,x:0});
      for (const dest of [e,e.km.get(key)]) {dest.n+=n;dest.f+=f;dest.x+=x;}
    }
    for (const [id,kind,origin,text] of w.regras) {
      const e=events.get(id);
      if (!e||!selected.has(id)||e.rule||!['exclusiva','aberta'].includes(kind)||!text) return;
      e.rule={kind,origin,text};
    }
    const rows=[];
    for (const pair of g.pares) {
      const {uf,cidade:city,tipo:type,vinculo:linked}=pair;
      const [a,b]=pair.ids.map(id=>events.get(id));
      if (![a,b].every((e,i)=>e&&e.n>0&&e.n===e.total&&e.f===e.female&&e.date.startsWith(String(2025+i))&&
          pair.km.every(v=>(e.legs.get(+v[0])||0)===v[i+1]))) return;
      const tags=[a.rule?.kind,b.rule?.kind];
      const rule=tags.includes('exclusiva')?'exclusiva':tags.every(Boolean)?'aberta':tags.some(Boolean)?'parcial':'incerta';
      rows.push({...compare(a,b),city,uf,type,linked,rule,size:band(a.n),region:regions.get(uf)||'Região sem identificação',
        site:cities.get(uf+normal(city))||'Sede sem classificação',search:normal([a.name,b.name,city,uf,a.id,b.id].join(' '))});
    }
    const all=stats(rows);
    if (all.na!==ref.coorte_pareada.concluintes_2025||all.nb!==ref.coorte_pareada.concluintes_2026) return;
    return {rows,all,id:g.edicao,cut:meta.corte,ref};
  }

  function market(rows,key) {
    if (key==='distance') {
      return [5,10,21,42].map(km=>[km+' km',stats(rows.filter(r=>r.type==='rua'&&r.a.km.has(km)&&r.b.km.has(km))
        .map(r=>compare(r.a.km.get(km),r.b.km.get(km))))]);
    }
    const names=key==='size'?sizes:[...new Set(rows.map(r=>r[key]))].sort(alpha);
    return names.map(name=>[name,stats(rows.filter(r=>r[key]===name))]);
  }
  const cell=v=>esc(String(v));
  const note=text=>`<p class="pc-note">${text}</p>`;
  const call=text=>`<p class="wm-call">${text}</p>`;
  const box=(title,body)=>`<details class="pc-details"><summary>${title}</summary>${body}</details>`;
  function table(caption,heads,rows) {
    return `<div class="pc-scroll wm-stack" tabindex="0" role="region" aria-label="${cell(caption)}"><table>
      <caption>${cell(caption)}</caption><thead><tr>${heads.map(h=>`<th scope="col">${cell(h)}</th>`).join('')}</tr></thead>
      <tbody>${rows.map(([h,...rest])=>`<tr><th scope="row">${cell(h)}</th>${rest.map((v,i)=>`<td data-label="${cell(heads[i+1])}">${cell(v)}</td>`).join('')}</tr>`).join('')}</tbody></table></div>`;
  }
  function action(key,text,columns,rows) {
    files.set(key,{columns,rows});
    return `<button type="button" class="pc-save" data-wm-save="${key}"${rows.length?'':' disabled'}>${text} em CSV</button>`;
  }
  function download(key) {
    const file=files.get(key);
    if (!file?.rows.length) return;
    const quote=v=>{
      const raw=Number.isFinite(v)?String(+v.toFixed(6)).replace('.',','):String(v??'').replace(/^(?=\s*[=+@-])/,"'");
      return '"'+raw.replaceAll('"','""')+'"';
    };
    const csv=[['Edição','Corte',...file.columns],...file.rows.map(r=>[model.id,model.cut,...r])]
      .map(row=>row.map(quote).join(';')).join('\r\n');
    const a=document.createElement('a');
    a.href=URL.createObjectURL(new Blob(['\uFEFF',csv],{type:'text/csv;charset=utf-8'}));
    a.download=`mulheres-${key}-${model.id}-${model.cut}.csv`;
    a.click();
    setTimeout(()=>URL.revokeObjectURL(a.href),2000);
  }

  // Os dois lados têm a mesma escala. A separação distingue as provas com
  // maioria feminina (acima) das demais, sem aumentar a largura dos fluxos.
  function majorityFlow(s) {
    if (!s.n) return '';
    const unit=150/s.n,gap=14,kept=s.manteve*unit;
    const left=s.ma*unit+gap,right=s.mb*unit+gap;
    function ribbon(key,a,b) {
      if (!s[key]) return '';
      const h=s[key]*unit;
      return `<g class="wm-${key}">
        <path d="M6 ${a} C190 ${a} 210 ${b} 394 ${b} v${h} C210 ${b+h} 190 ${a+h} 6 ${a+h} Z"/>
        <rect width="7" height="${h}" y="${a}"/><rect width="7" height="${h}" x="393" y="${b}"/>
      </g>`;
    }
    return `<div class="wm-ends"><span>2025 · <b>${qty(s.ma)}</b></span><span>Com maioria</span><span><b>${qty(s.mb)}</b> · 2026</span></div>
      <svg class="wm-flow" viewBox="0 0 400 164" preserveAspectRatio="none" aria-hidden="true" focusable="false">
        ${ribbon('manteve',0,0)}
        ${ribbon('sem',left+s.entrou*unit,right+s.saiu*unit)}
        ${ribbon('saiu',kept,right)}
        ${ribbon('entrou',left,kept)}
      </svg>
      <div class="wm-ends"><b>${qty(s.n-s.ma)}</b><span>Sem maioria</span><b>${qty(s.n-s.mb)}</b></div>`;
  }

  function overview() {
    const {all:s,ref}=model;
    const v=ref.vinculos;
    const full=v&&v.pares_calendario===s.n+ref.pares_fora_da_janela+ref.pares_so_2025_com_resultados+
      ref.pares_so_2026_com_resultados+v.sem_resultados;
    const base=full?`O calendário completo reuniu <b>${qty(v.pares_calendario)} pares</b>. Ficaram de fora
      ${qty(ref.pares_fora_da_janela)} com alguma edição fora da janela, ${qty(ref.pares_so_2025_com_resultados)} com chegadas apenas em 2025,
      ${qty(ref.pares_so_2026_com_resultados)} apenas em 2026 e ${qty(v.sem_resultados)} sem chegadas nos dois anos. `:'';
    const line=(key,name)=>`<div class="wm-${key}"><span>${name}<small>${pct(s[key],s.n)} das provas</small></span><b>${qty(s[key])}</b></div>`;
    return `<div class="pc-grid"><div class="pc-copy"><strong class="pc-big">${pct(s.mb,s.n)}</strong>
      <p>das ${label(s.n)} comparáveis tiveram maioria feminina em 2026. Em 2025, eram <b>${pct(s.ma,s.n)}</b>.</p>
      <p>O número de provas com mais da metade das chegadas femininas passou de <b>${qty(s.ma)} para ${qty(s.mb)}</b>.</p></div>
      <figure><figcaption>Como mudou a maioria <span>Provas em 2025 e 2026</span></figcaption>
      ${majorityFlow(s)}
      <div class="pc-ledger wm-key">${Object.entries(transitions).map(([key,v])=>line(key,v)).join('')}
        <div class="pc-total"><span>Entradas menos saídas</span><b class="pc-gold">${signed(s.mb-s.ma)}</b></div>
      </div></figure></div>
      ${note(`Cada prova tem o mesmo peso. A maioria exige mais de 50% de chegadas femininas. O total inclui as chegadas sem gênero classificado.
        Empates exatos ficam no grupo sem maioria feminina. Houve ${qty(s.ta)} em 2025 e ${qty(s.tb)} em 2026.`)}
      ${box('Como chegamos à amostra?',`<p>${base}Entram provas com chegadas de 1º de janeiro a ${cell(model.cut.slice(8))} de dezembro em ambos os anos.
        Das ${label(s.n)} pareadas, ${qty(ref.somente_vinculo_cadastrado.pares)} têm vínculo cadastrado e ${qty(ref.somente_nome_normalizado.pares)} foram identificadas por nome normalizado. A cobertura da coleta e os percursos podem variar. Cada chegada é uma participação e uma pessoa pode aparecer em várias provas.</p>`)}
      <div class="pc-actions"><a href="#mulheres-5">Consultar as provas →</a>
      ${action('maioria','Transições',['Situação','Provas','Pares'],Object.entries(transitions).map(([k,t])=>[t,s[k],s.n]))}</div>`;
  }

  function matrixPage() {
    const s=model.all, m=s.matrix;
    const peak=Math.max(1,...m.flat());
    const rowSum=i=>sum(m[i],v=>v);
    const colSum=i=>sum(m,r=>r[i]);
    const grid=`<div class="wm-matrix"><table><caption>Provas por variação de participação e de volume feminino</caption>
      <thead><tr><th rowspan="2" scope="col">Parcela feminina</th><th colspan="3" scope="colgroup">Chegadas femininas</th><th rowspan="2" scope="col">Total</th></tr>
      <tr>${moves.map(text=>`<th scope="col">${text}</th>`).join('')}</tr></thead><tbody>
      ${m.map((row,i)=>`<tr><th scope="row">${moves[i]}</th>${row.map((n,j)=>`<td><button type="button" data-wm-cell="${i}${j}" style="--weight:${n/peak};--text:${n/peak>=.55?'var(--ink)':'var(--paper)'}" aria-label="Parcela em ${moves[i]}, volume em ${moves[j]}, ${label(n)}"${n?'':' disabled'}>${qty(n)}</button></td>`).join('')}<td>${qty(rowSum(i))}</td></tr>`).join('')}
      </tbody><tfoot><tr><th scope="row">Total</th>${moves.map((_,i)=>`<td>${qty(colSum(i))}</td>`).join('')}<td>${qty(s.n)}</td></tr></tfoot></table></div>`;
    return `<div class="pc-grid"><div class="pc-copy"><strong class="pc-big">${qty(rowSum(0))}</strong>
      <p>provas tiveram uma parcela feminina maior. Dessas, <b>${qty(m[0][0])}</b> registraram mais chegadas femininas,
      <b>${qty(m[0][1])}</b> repetiram o volume e <b>${qty(m[0][2])}</b> registraram menos.</p></div>
      <div>${grid}${note('Quanto mais intenso o amarelo, mais provas. Selecione um número para consultar as provas daquela combinação.')}
      <div class="pc-actions">${action('matriz','Matriz',['Parcela feminina','Chegadas femininas','Provas'],m.flatMap((r,i)=>r.map((n,j)=>[moves[i],moves[j],n])))}</div></div></div>
      ${call(`Para dimensionar uma ação de marca, compare o volume de chegadas femininas (<b>${qty(s.fa)} → ${qty(s.fb)}</b>). Para avaliar a composição do público, compare a participação no total de chegadas (<b>${pct(s.fa,s.na)} → ${pct(s.fb,s.nb)}</b>). Essa fração pode subir mesmo com menos chegadas femininas se o total cair mais depressa.`)}
      ${note('A matriz usa a fração exata, antes de arredondar. Uma mesma pessoa pode registrar várias chegadas.')}`;
  }
  function comparisons(key,title,rows) {
    const rate=(n,d)=>d?100*n/d:null;
    const cols=['Grupo','Pares','Maioria 2025','Maioria 2026','Entradas','Saídas','Femininas 2025','Femininas 2026'];
    const values=rows.map(([name,s])=>[name,qty(s.n),...[s.ma,s.mb].map(n=>`${qty(n)} · ${pct(n,s.n)}`),qty(s.entrou),qty(s.saiu),pct(s.fa,s.na),pct(s.fb,s.nb)]);
    const csv=rows.map(([name,s])=>[name,s.n,s.ma,s.mb,s.entrou,s.saiu,s.fa,s.fb,s.na,s.nb,rate(s.ma,s.n),rate(s.mb,s.n),rate(s.fa,s.na),rate(s.fb,s.nb),s.manteve,s.sem,s.ta,s.tb]);
    return table(title,cols,values)+`<div class="pc-actions">${action(key,title,[...cols,'Chegadas 2025','Chegadas 2026',
      'Maioria 2025 (%)','Maioria 2026 (%)','Femininas 2025 (%)','Femininas 2026 (%)','Manteve','Sem maioria','Empates 2025','Empates 2026'],csv)}</div>
      ${box('Ver os denominadores das participações',table('Chegadas por grupo',['Grupo','Mulheres 2025','Total 2025','Mulheres 2026','Total 2026'],rows.map(([name,s])=>[name,...[s.fa,s.na,s.fb,s.nb].map(qty)])))}`;
  }
  const select=(key,title,list,value,base='')=>`<label>${title}<select data-wm="${key}">${base?`<option value="">${base}</option>`:''}
    ${Object.entries(list).map(([k,v])=>`<option value="${cell(k)}"${String(value)===k?' selected':''}>${cell(v)}</option>`).join('')}</select></label>`;
  function breakdown() {
    const rows=market(model.rows,axis);
    const detail=axis==='distance'?'Em cada linha entram as provas de rua com chegadas na distância nos dois anos. Somamos apenas as chegadas dessa distância, pelo quilômetro inteiro sem arredondar. Uma prova pode aparecer em mais de uma linha.':
      axis==='size'?'O porte é definido pelo total de chegadas da prova em 2025. A classificação permanece a mesma em 2026.':
      'A localização corresponde à sede da prova. Interior reúne municípios que não são capitais.';
    return `<div class="wm-axis pc-filters">${select('axis','Comparar por',axes,axis)}</div>
      ${comparisons('mercado',axes[axis],rows)}
      ${note(`${detail} As colunas de maioria mostram quantas provas ultrapassaram 50% e sua parcela dos pares. As duas últimas colunas dividem as chegadas femininas por todas as chegadas do grupo, dando mais peso às provas grandes.`)}`;
  }
  const ruleName=e=>e.rule?.kind==='exclusiva'?'Exclusiva':e.rule?'Aberta':'Sem confirmação';
  function rulesPage() {
    const {rows,all}=model, counts=Object.keys(status).map(k=>stats(rows.filter(r=>r.rule===k)));
    const rest=stats(rows.filter(r=>r.rule!=='exclusiva'));
    const groups=[['Todos os pares',all],['Sem exclusivas confirmadas',rest],['Só com exclusividade confirmada',counts[0]]];
    const evidence=rows.flatMap(r=>[r.a,r.b].filter(e=>e.rule).map(e=>[e.id,e.name,e.date,ruleName(e),e.rule.origin,e.rule.text]));
    return `<p class="pc-intro"><b class="pc-gold">${label(counts[0].n)}</b> com declaração de exclusividade feminina em pelo menos uma edição.
      Ao retirar esses pares do cálculo, a maioria feminina passa de <b>${pct(rest.ma,rest.n)}</b> das provas em 2025 para <b>${pct(rest.mb,rest.n)}</b> em 2026.</p>
      ${comparisons('controle','Efeito das provas exclusivas',groups)}
      ${call(`Em ${label(counts[1].n)} há declaração de abertura a homens e mulheres nos dois anos.
        Em ${qty(counts[2].n)} há confirmação de abertura em apenas um ano e, em ${qty(counts[3].n)}, faltam declarações nos dois anos. Esses casos permanecem na comparação sem exclusivas confirmadas.`)}
      ${note('Buscamos declarações expressas nas regras de participação e no cadastro original. O nome da prova e uma lista com 100% de chegadas femininas não comprovam exclusividade. A coleta pode ser parcial. A falta de documentação limita a comparação.')}
      <div class="pc-actions"><button type="button" data-wm-exclusive>Ver provas exclusivas</button>
      ${action('evidencias','Declarações',['ID','Prova','Data','Regra','Origem','Trecho'],evidence)}</div>`;
  }

  const asOptions=values=>Object.fromEntries(values.map(s=>[s,s]));
  const dirs=Object.fromEntries(moves.map((v,i)=>[1-i,v]));
  function controls() {
    const options=key=>asOptions([...new Set(model.rows.map(r=>r[key]))].sort(alpha));
    return `<div class="pc-filters wm-query">
      <label>Prova, cidade ou ID<input type="search" placeholder="Buscar prova" data-wm="q" value="${cell(filters.q)}"></label>
      ${select('uf','UF',options('uf'),filters.uf,'Todas')}
      ${select('transition','Maioria feminina',transitions,filters.transition,'Todas as transições')}
      ${select('share','Participação',dirs,filters.share,'Todas')}
      ${select('volume','Chegadas femininas',dirs,filters.volume,'Todas')}
      ${select('rule','Regra de participação',status,filters.rule,'Todas as regras')}
      ${select('site','Sede',options('site'),filters.site,'Todas')}
      ${select('size','Porte em 2025',asOptions(sizes),filters.size,'Todos')}
      ${select('order','Ordenar por',{total:'Mais chegadas em 2026',gain:'Maior ganho em p.p.',loss:'Maior queda em p.p.',volume:'Maior saldo feminino',name:'Nome da prova'},filters.order)}
      <button type="button" data-wm-reset>Limpar filtros</button></div>`;
  }
  function selection() {
    const q=normal(filters.q);
    const sort={total:(x,y)=>y.b.n-x.b.n,gain:(x,y)=>y.pp-x.pp,loss:(x,y)=>x.pp-y.pp,
      name:(x,y)=>alpha(x.b.name,y.b.name),volume:(x,y)=>(y.b.f-y.a.f)-(x.b.f-x.a.f)};
    return model.rows.filter(r=>r.search.includes(q)&&['uf','rule','size','site','volume','share','transition']
      .every(k=>!filters[k]||String(r[k])===filters[k])).sort((x,y)=>sort[filters.order](x,y)||x.b.id-y.b.id);
  }
  function race(r) {
    const {a,b}=r;
    const detail=e=>`<div><b>${cell(e.date.split('-').reverse().join('/'))} · ${cell(e.name)}</b>
      <p>ID ${e.id} · ${qty(e.f)} chegadas femininas em ${qty(e.n)} · ${pct(e.f,e.n)}${2*e.f===e.n?' · empate exato':''}</p>
      <p>${ruleName(e)}${e.rule?` · ${cell(e.rule.origin)} · “${cell(e.rule.text)}”`:''}</p></div>`;
    const km=[...new Set([...a.km.keys(),...b.km.keys()])].sort((x,y)=>x-y);
    const leg=e=>e?`${qty(e.f)} / ${qty(e.n)} · ${pct(e.f,e.n)}`:'—';
    return `<details class="wm-race"><summary><span>${cell(b.name)}<small>${cell(r.city)} · ${cell(r.uf)} · ${transitions[r.transition]}</small></span>
      <span>${pct(a.f,a.n)} → ${pct(b.f,b.n)}<small>${points(r.pp)}</small></span>
      <span>${qty(a.f)} → ${qty(b.f)}<small>${signed(b.f-a.f)} chegadas femininas</small></span></summary>
      <div class="wm-pair">${detail(a)}${detail(b)}</div>
      ${note(`${r.linked?'Vínculo cadastrado':'Nome normalizado'} · ${cell(r.type)} · ${status[r.rule]}. Os números abaixo mostram chegadas femininas sobre o total por quilômetro inteiro. O traço indica que não há chegadas observadas naquela distância.`)}
      ${table('Percursos da prova',['Distância','2025','2026'],km.map(k=>[k===0?'Menos de 1 km':k+' km',leg(a.km.get(k)),leg(b.km.get(k))]))}</details>`;
  }
  function results() {
    const rows=selection(), s=stats(rows), step=10, pages=Math.ceil(rows.length/step);
    const line=e=>[e.id,e.name,e.date,e.f,e.n,e.x,100*e.f/e.n,ruleName(e),e.rule?.origin,e.rule?.text];
    const cols=['ID','Nome','Data','Femininas','Total','Sem F/M','Femininas (%)','Regra','Fonte','Trecho'];
    const csv=action('provas','Seleção',['UF','Município','Sede','Tipo','Pareamento','Porte 2025','Transição',
      'Participação','Volume feminino','Variação (p.p.)','Saldo feminino',...[2025,2026].flatMap(y=>cols.map(c=>c+' '+y))],
      rows.map(r=>[r.uf,r.city,r.site,r.type,r.linked?'Vínculo':'Nome',r.size,transitions[r.transition],dirs[r.share],
        dirs[r.volume],r.pp,r.b.f-r.a.f,...line(r.a),...line(r.b)]));
    const start=filters.page*step;
    return `<div class="pc-summary"><span role="status"><b>${label(s.n)}</b> de ${qty(model.all.n)} · Maioria em ${qty(s.ma)} → ${qty(s.mb)}
      · Chegadas femininas em ${qty(s.fa)} → ${qty(s.fb)}</span>${csv}</div>
      ${s.n?`<div class="wm-pages"><button type="button" data-wm-turn="-1"${start?'':' disabled'}>Anterior</button>
      <span>Página ${filters.page+1} de ${pages}</span><button type="button" data-wm-turn="1"${filters.page+1>=pages?' disabled':''}>Próxima</button></div>
      ${rows.slice(start,start+step).map(race).join('')}`:'<p class="pc-zero">Nenhuma prova encontrada. Ajuste a busca ou limpe os filtros.</p>'}`;
  }
  function explorer() {
    return `<p class="pc-intro">Abra uma prova para conferir as duas edições, os percursos e a regra de participação. O CSV inclui todas as páginas da seleção.</p>
      <div data-wm-controls>${controls()}</div><div data-wm-results>${results()}</div>`;
  }
  function update(reset=false) {
    if (reset) main.querySelector('[data-wm-controls]').innerHTML=controls();
    main.querySelector('[data-wm-results]').innerHTML=results();
  }
  main?.addEventListener('input',event=>{
    if (event.target.dataset.wm!=='q') return;
    filters.q=event.target.value;
    filters.page=0;
    update();
  });
  main?.addEventListener('change',event=>{
    const k=event.target.dataset.wm;
    if (k==='axis') {
      axis=event.target.value;
      main.querySelector('[data-wm-groups]').innerHTML=breakdown();
      main.querySelector('[data-wm="axis"]').focus({preventScroll:true});
    } else if (Object.hasOwn(filters,k)&&k!=='q') {
      filters[k]=event.target.value;
      filters.page=0;
      update();
    }
  });
  main?.addEventListener('click',event=>{
    const button=event.target.closest('[data-wm-turn],[data-wm-save],[data-wm-reset],[data-wm-cell],[data-wm-exclusive]');
    if (!button||!model) return;
    const {wmSave,wmCell,wmTurn}=button.dataset;
    if (wmSave) return download(wmSave);
    if (wmTurn) {
      filters.page+=Number(wmTurn);
      update();
      const current=main.querySelector(`[data-wm-turn="${wmTurn}"]:enabled`)||main.querySelector('[data-wm-turn]:enabled');
      current?.focus({preventScroll:true});
      return;
    }
    filters=defaultFilters();
    if (wmCell) {
      filters.share=String(1-Number(wmCell[0]));
      filters.volume=String(1-Number(wmCell[1]));
    }
    if ('wmExclusive' in button.dataset) filters.rule='exclusiva';
    update(true);
    if (wmCell||filters.rule) location.hash='mulheres-5';
    main.querySelector('[data-wm="q"]').focus({preventScroll:true});
  });
  window.MulheresAnual={render(root,{data,section}) {
    const target=root.getElementById('comportamento-4')||root.getElementById('perfil');
    const next=prepare(data);
    if (!target||!next||!next.rows.length) return;
    if (model?.id!==next.id) filters=defaultFilters();
    model=next;
    files.clear();
    const pages=[
      ['Onde as mulheres são maioria?','Maioria feminina por prova',overview()],
      ['Mais chegadas femininas ou maior participação?','Participação e volume feminino',matrixPage()],
      ['Onde a participação mudou?','Maioria por sede, porte e distância',
        `<p class="pc-intro">Uma prova pequena e uma grande têm o mesmo peso na contagem de maiorias. A participação nas chegadas mostra quanto cada uma pesa no público total.</p><div data-wm-groups>${breakdown()}</div>`],
      ['O efeito das provas exclusivas','Provas exclusivas para mulheres',rulesPage()],
      ['A mudança prova por prova','Consultar a participação feminina',explorer()]
    ];
    const template=document.createElement('template');
    template.innerHTML=pages.map(([title,,body],i)=>section(i?'mulheres-'+(i+1):'mulheres','02',title,'',body)).join('');
    Array.from(template.content.children).forEach((page,i)=>{
      page.classList.add('pc991','wm');
      page.dataset.label=pages[i][1];
    });
    target.after(template.content);
  }};
})();
