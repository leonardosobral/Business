(function () {
  'use strict';
  const main=document.getElementById('content');
  const {escape:esc}=window.EstudoData;
  const years=[2025,2026];
  const types={same:'Mesmas distâncias',gain:'Só entradas',loss:'Só ausências',both:'Entradas e ausências'};
  const methods={link:'Vínculo cadastrado',name:'Nome normalizado'};
  const thresholds=[100,500,1000,5000];
  const sizes=['Até 99','100 a 499','500 a 999','1.000 a 4.999','5.000 ou mais'];
  const sum=(rows,fn)=>rows.reduce((total,row)=>total+fn(row),0);
  const qty=n=>n==null?'—':n.toLocaleString('pt-BR');
  const decimal=n=>n.toLocaleString('pt-BR',{minimumFractionDigits:2,maximumFractionDigits:2});
  const sign=n=>n>0?'+':n<0?'−':'';
  const signed=n=>sign(n)+qty(Math.abs(n));
  const fraction=(n,d)=>d?100*n/d:null;
  const pct=(n,d)=>d?decimal(100*n/d)+'%':'—';
  const rate=(a,b)=>a?sign(b-a)+pct(Math.abs(b-a),a):'—';
  const pp=n=>sign(n)+decimal(Math.abs(n))+' p.p.';
  const change=s=>rate(s.a,s.b);
  const count=n=>qty(n)+(n===1?' par':' pares');
  const datestr=s=>s.split('-').reverse().join('/');
  const fmtKm=d=>String(d).replace('.',',');
  const text=s=>esc(String(s));
  const normalize=s=>String(s).toLowerCase().normalize('NFD').replace(/[^a-z0-9]/g,'');
  const whole=n=>Number.isSafeInteger(n)&&n>=0;
  const files=new Map();
  const initial=()=>({q:'',uf:'',method:'',lists:'',type:'',view:'decimal',order:'volume',page:0});
  let model,scope='all',year=2026,filters=initial();

  // O mapa fornece uma linha por valor decimal distinto. Uma equivalência só altera
  // a chave da comparação complementar, sem arredondar ou sobrescrever o original.
  function split(km,units=[]) {
    const bins=new Map();
    for (const [d,a,b] of km) {
      const family=Math.floor(Number(d));
      const key=units.includes(family)?family:Number(d);
      if (!bins.has(key)) bins.set(key,[0,0]);
      const row=bins.get(key);
      row[0]+=a;
      row[1]+=b;
    }
    let kept=0,added=0,lost=0,a=0,b=0;
    for (const [x,y] of bins.values()) {
      a+=x;
      b+=y;
      if (x&&y) kept+=y-x;
      else if (y) added+=y;
      else lost-=x;
    }
    const type=added?(lost?'both':'gain'):(lost?'loss':'same');
    return {type,kept,added,lost,a,b,delta:b-a};
  }
  const labels={21:[21,21.097,21.0975,21.1],42:[42,42.19,42.195,42.2]};
  function legs(km,k) {
    const group=km.filter(([d])=>Math.floor(Number(d))===k);
    return [1,2].map(i=>group.filter(v=>v[i]>0));
  }
  function between(pair,refs) {
    if (pair.tipo!=='rua'||!pair.vinculo||!pair.completas) return [];
    const [a,b]=pair.ids;
    return [21,42].filter(k=>{
      const [left,right]=legs(pair.km,k);
      if (left.length!==1||right.length!==1) return false;
      const x=Number(left[0][0]),y=Number(right[0][0]);
      if (x===y||!labels[k].includes(x)||!labels[k].includes(y)) return false;
      if (k===42) return refs.matches.get(a)===b&&pair.ids.every((id,i)=>{
        const audit=refs.audit.get(id);
        return audit?.ano===years[i]&&audit.cadastrado&&audit.elegiveis>0;
      });
      return pair.ids.every((id,i)=>{
        const h=refs.halves.get(id);
        return h&&h[6]===1&&h[8]===1&&h[9]===1&&h[3]===h[5]&&h[3]===(i?right[0][2]:left[0][1]);
      });
    });
  }

  function aggregate(rows) {
    const result={n:rows.length};
    for (const key of ['a','b','kept','added','lost','delta']) result[key]=sum(rows,r=>r[key]);
    return result;
  }
  function stats(events) {
    const values=events.map(e=>e.n).filter(n=>n>0).sort((a,b)=>a-b);
    const active=values.length,mid=Math.floor(active/2),total=sum(values,n=>n);
    return {count:events.length,collected:sum(events,e=>Number(e.collected)),active,total,
      avg:active?total/active:null,median:active?(values[mid]+values[Math.floor((active-1)/2)])/2:null};
  }
  function tests(rows) {
    return [
      ['Todos os pares',rows],
      ['Só vínculo cadastrado',rows.filter(r=>r.linked)],
      ['Só listas completas',rows.filter(r=>r.complete)],
      ['Mesmas distâncias',rows.filter(r=>r.type==='same')],
      ['Distâncias diferentes',rows.filter(r=>r.type!=='same')],
      ['Vínculo, listas completas e mesmas distâncias',rows.filter(r=>r.linked&&r.complete&&r.type==='same')]
    ].map(([name,list])=>[name,aggregate(list)]);
  }
  function prepare(data) {
    if (model?.data===data) return model;
    const {meta,panorama_crescimento:g,territorio:t,panorama_perfil:p,maratonas_panorama:m}=data;
    const info=meta?.anual_r2,ref=info?.pares;
    if (!g?.escopo||!t||!p?.meias||!m||!ref||!meta.maratonas_cadastro||
        ![t.edicao,p.edicao,m.edicao,data.anual_publicacao?.edicao].every(id=>id===g.edicao)||
        ![t.corte,p.corte,ref.corte,meta.porte?.fim,meta.maratonas_cadastro.corte].every(c=>c===meta.corte)||
        g.pareamento!==Number(info.pares_execucao)) return;
    const refs={halves:new Map(p.meias.provas.map(h=>[h[0],h])),matches:new Map(m.pares),
      audit:new Map(meta.maratonas_cadastro.auditoria.map(x=>[x.id_evento,x]))};
    const groups=new Map();
    for (const [kind,eligible,complete,ids] of g.escopo) {
      if (typeof eligible!=='boolean'||typeof complete!=='boolean') return;
      for (const id of ids) {
        if (groups.has(id)) return;
        groups.set(id,{kind,eligible,complete});
      }
    }
    const events=new Map();
    for (const [id,date,name,,collected,n] of t.eventos) {
      const group=groups.get(id),year=Number(date.slice(0,4));
      if (!group||events.has(id)||!years.includes(year)||!whole(n)||(!collected&&n)) return;
      events.set(id,{...group,id,date,name,year,collected:!!collected,n});
    }
    if (groups.size!==events.size) return;
    const rows=[],used=new Set();
    for (const pair of g.pares) {
      const [a,b]=pair.ids.map(id=>events.get(id));
      if (![a,b].every((e,i)=>e&&e.year===years[i]&&e.n>0&&!used.has(e.id)&&e.kind===pair.tipo)||
          pair.completas!==(a.complete&&b.complete)||pair.km.some(([k,x,y])=>!(Number(k)>0)||!whole(x)||!whole(y)||!(x+y))) return;
      used.add(a.id);
      used.add(b.id);
      const raw=split(pair.km),units=between(pair,refs),adjusted=units.length?split(pair.km,units):raw;
      if (raw.a!==a.n||raw.b!==b.n||[raw,adjusted].some(s=>s.kept+s.added+s.lost!==s.delta||s.delta!==b.n-a.n)) return;
      rows.push({...raw,adjusted,units,left:a,right:b,km:pair.km,city:pair.cidade,uf:pair.uf,
        linked:pair.vinculo,complete:pair.completas,search:normalize([a.name,b.name,a.id,b.id,pair.cidade,pair.uf].join(' '))});
    }
    const all=aggregate(rows);
    const same=aggregate(rows.filter(r=>r.type==='same'));
    if (all.n!==ref.coorte_pareada.pares||all.delta!==ref.coorte_pareada.delta||
        same.n!==ref.coorte_mesmos_percursos.pares||same.delta!==ref.coorte_mesmos_percursos.delta) return;
    const annual=years.map(y=>[...events.values()].filter(e=>e.year===y));
    const totals=annual.map(stats),sample=annual.map(list=>list.filter(e=>used.has(e.id)));
    for (const [i,y] of years.entries()) {
      const cal=ref.calendario[y],s=totals[i];
      if (s.count!==cal.cadastradas||s.collected!==cal.com_coleta||s.active!==cal.com_concluintes||
          s.total!==ref.totais[y]||[all.a,all.b][i]!==ref.coorte_pareada['concluintes_'+y]) return;
    }
    const road=e=>e.kind==='rua',ranking=e=>road(e)&&e.eligible;
    const eligible=stats(annual[1].filter(ranking));
    if (eligible.count!==meta.porte.calendario||eligible.active!==meta.porte.provas||eligible.total!==meta.porte.participacoes) return;
    const scopes=[
      ['all','Todas as modalidades',()=>true],['both','Rua e trail',e=>road(e)||e.kind==='trail'],
      ['road','Rua',road],['ranking','Rua elegível ao ranking',ranking],['out','Rua fora do ranking',e=>road(e)&&!e.eligible]
    ];
    const kinds=[...new Set([...groups.values()].map(e=>e.kind))].filter(k=>k!=='rua').sort();
    kinds.forEach((k,i)=>scopes.push(['kind'+i,({trail:'Trail',treino:'Treino',triatlo:'Triatlo'})[k]||('Cadastro “'+(k||'sem modalidade')+'”'),e=>e.kind===k]));
    const coverage=scopes.map(([key,title,test])=>({key,title,years:annual.map(list=>stats(list.filter(test)))}));
    return {data,rows,all,annual,sample,totals,coverage,id:g.edicao,cut:meta.corte};
  }

  const note=s=>`<p class="pc-note">${s}</p>`;
  const call=s=>`<p class="rp-call">${s}</p>`;
  const box=(title,body)=>`<details class="pc-details"><summary>${title}</summary>${body}</details>`;
  const actions=(...items)=>`<div class="pc-actions">${items.join('')}</div>`;
  const option=(key,title,options,value,empty='')=>`<label>${title}<select data-rp="${key}">${empty?`<option value="">${empty}</option>`:''}
    ${Object.entries(options).map(([v,t])=>`<option value="${text(v)}"${String(value)===v?' selected':''}>${text(t)}</option>`).join('')}</select></label>`;
  function table(title,columns,rows) {
    return `<div class="pc-scroll rp-table" role="region" aria-label="${text(title)}" tabindex="0"><table>
      <caption>${text(title)}</caption><thead><tr>${columns.map(c=>`<th scope="col">${text(c)}</th>`).join('')}</tr></thead>
      <tbody>${rows.map(([label,...rest])=>`<tr><th scope="row">${text(label)}</th>${rest.map((v,i)=>`<td data-label="${text(columns[i+1])}">${text(v)}</td>`).join('')}</tr>`).join('')}</tbody></table></div>`;
  }
  function csv(key,title,columns,rows) {
    files.set(key,{columns,rows});
    return `<button type="button" class="pc-save" data-rp-file="${key}"${rows.length?'':' disabled'}>${title} em CSV</button>`;
  }
  function save(key) {
    const file=files.get(key);
    if (!file?.rows.length) return;
    const quote=v=>{
      const raw=Number.isFinite(v)?String(+v.toFixed(6)).replace('.',','):String(v??'').replace(/^(?=\s*[=+@-])/,"'");
      return '"'+raw.replaceAll('"','""')+'"';
    };
    const body=[['Edição','Corte',...file.columns],...file.rows.map(row=>[model.id,model.cut,...row])]
      .map(row=>row.map(quote).join(';')).join('\r\n');
    const a=document.createElement('a');
    a.href=URL.createObjectURL(new Blob(['\uFEFF',body],{type:'text/csv;charset=utf-8'}));
    a.download=`representatividade-${key}-${model.id}-${model.cut}.csv`;
    a.click();
    setTimeout(()=>URL.revokeObjectURL(a.href),2000);
  }
  const jump=(attrs,label)=>`<button type="button" data-rp-jump ${attrs}>${label} →</button>`;
  function coveragePage() {
    const {coverage,annual}=model;
    const choices=Object.fromEntries(coverage.map(c=>[c.key,c.title]));
    const selected=coverage.find(c=>c.key===scope)||coverage[0];
    const [a,b]=selected.years;
    const out=annual.map(list=>list.filter(e=>e.kind==='rua'&&!e.eligible));
    const [x,y]=out.map(stats);
    const road=coverage.find(c=>c.key==='road').years;
    const ranked=coverage.find(c=>c.key==='ranking').years;
    const metric=(name,fn)=>[name,fn(a),fn(b)];
    const cols=['Cadastros','Com coleta','Com chegadas','Chegadas'];
    const rows=coverage.flatMap(c=>c.years.map((s,i)=>[c.title,years[i],s.count,s.collected,s.active,s.total,
      fraction(s.collected,s.count),fraction(s.active,s.count),s.avg,s.median]));
    const names=out[1].length===1?` Em 2026, a diferença corresponde a ${text(out[1][0].name)} (ID ${out[1][0].id}).`:'';
    const trend=a.total&&b.total?`de variação nas chegadas. O número de provas com chegadas variou <b>${rate(a.active,b.active)}</b>.
      A mediana por prova passou de <b>${qty(a.median)} para ${qty(b.median)}</b>.`:
      !a.total?'Sem chegadas em 2025 para calcular uma taxa de variação. Confira os volumes de cada ano na tabela.':'de variação nas chegadas. Sem chegadas em 2026 para calcular uma mediana.';
    return `<div class="pc-grid"><div class="pc-copy">
      <div class="pc-filters rp-axis">${option('scope','Universo da comparação',choices,selected.key)}</div>
      <strong class="pc-big">${rate(a.total,b.total)}</strong>
      <p>${trend}</p>
      ${note(`Uma linha de resultado já conta como coleta. Em ${qty(a.collected-a.active)} provas de 2025 e ${qty(b.collected-b.active)} de 2026 houve coleta sem chegada elegível. A média e a mediana consideram apenas provas com chegadas.`)}</div>
      ${table(selected.title,['Indicador','2025','2026'],[
        metric('Cadastradas',s=>qty(s.count)),metric('Com coleta',s=>qty(s.collected)),metric('Coleta / cadastros',s=>pct(s.collected,s.count)),
        metric('Com chegadas',s=>qty(s.active)),metric('Com chegadas / cadastros',s=>pct(s.active,s.count)),metric('Chegadas',s=>qty(s.total)),
        metric('Média por prova',s=>s.avg==null?'—':decimal(s.avg)),metric('Mediana por prova',s=>qty(s.median))])}</div>
      ${call(`<b>Por que o recorte de rua muda?</b> Em todas as provas classificadas como rua, a variação foi de <b>${rate(road[0].total,road[1].total)}</b>.
        No grupo elegível ao ranking, foi de <b>${rate(ranked[0].total,ranked[1].total)}</b>. O filtro de <a href="#porte">Porte</a> exclui
        ${qty(x.active)} provas com ${qty(x.total)} chegadas em 2025 e ${qty(y.active)} com ${qty(y.total)} em 2026.${names}`)}
      ${box('Conferir as modalidades e o filtro de ranking',`<p>Os códigos de cadastro são literais. “Rua” usa o código rua. A grafia “Corrida de Rua” fica em linha própria. Os recortes se sobrepõem. Para recompor o Brasil, some a linha Rua às demais modalidades individuais. Rua elegível exige cadastro ativo sem exclusão explícita do ranking. A diferença de cobertura limita a comparação. Veja também <a href="#distancias">Distâncias</a>.</p>`+
        table('Do total nacional ao recorte de porte',['Grupo','Ano',...cols],rows.map(([name,y,...v])=>[name,y,...v.slice(0,4).map(qty)])))}
      ${actions(csv('cobertura','Todos os recortes',['Grupo','Ano',...cols,'Coleta (%)','Com chegadas (%)','Média','Mediana'],rows),
        csv('ranking','Exclusões de rua',['Ano','ID','Prova','Coleta','Chegadas'],out.flat().map(e=>[e.year,e.id,e.name,e.collected?'Sim':'Não',e.n])),
        '<a href="#coleta">Conferir a coleta →</a>')}`;
  }
  function distribution(events) {
    const bins=sizes.map(()=>[0,0]);
    for (const e of events) if (e.n) {
      const row=bins[thresholds.filter(n=>e.n>=n).length];
      row[0]++;
      row[1]+=e.n;
    }
    return bins;
  }
  function samplePage() {
    const {totals,annual,sample}=model;
    const index=years.indexOf(year);
    const all=totals[index],part=stats(sample[index]);
    const sizeStats=[],summary=[];
    for (const [i,y] of years.entries()) {
      const s=stats(sample[i]),t=totals[i];
      const national=distribution(annual[i]),paired=distribution(sample[i]);
      for (const [label,value] of [['Brasil',t],['Pares',s]]) summary.push([y,label,value.active,value.total,
        fraction(value.active,t.active),fraction(value.total,t.total),value.avg,value.median]);
      sizes.forEach((label,j)=>{
        const [na,va]=national[j],[np,vp]=paired[j];
        sizeStats.push([y,label,na,np,fraction(na,t.active),fraction(np,s.active),va,vp,fraction(np,na),fraction(vp,va)]);
      });
    }
    const data=sizeStats.filter(v=>v[0]===year);
    const bar=(title,a,b)=>`<div class="pc-track"><span>${title}</span><strong>${pct(a,b)}</strong>
       <i aria-hidden="true"><b style="width:${fraction(a,b)||0}%"></b></i></div>`;
    const value=n=>n===null?'—':decimal(n)+'%';
    const big=data.slice(3);
    const share=(j,n)=>pct(sum(big,r=>r[j]),n);
    return `<div class="pc-filters rp-axis">${option('year','Ano de referência',{2025:'2025',2026:'2026'},year)}</div>
      <div class="pc-grid"><figure><figcaption>Peso dos pares no Brasil <span>${year}</span></figcaption>
        ${bar('Provas com chegadas',part.active,all.active)}${bar('Chegadas',part.total,all.total)}</figure>
      ${table('Provas com pelo menos uma chegada',['Indicador','Brasil','Pares'],[
        ['Provas',qty(all.active),qty(part.active)],['Chegadas',qty(all.total),qty(part.total)],
        ['Média por prova',decimal(all.avg),decimal(part.avg)],['Mediana por prova',qty(all.median),qty(part.median)]])}</div>
      ${call(`Provas com mil chegadas ou mais são <b>${share(3,part.active)}</b> da amostra e <b>${share(2,all.active)}</b> do total nacional. A diferença é de <b>${pp(fraction(sum(big,r=>r[3]),part.active)-fraction(sum(big,r=>r[2]),all.active))}</b>. Aplicar sua taxa a todas as provas ignoraria essa diferença de composição.`)}
      ${table('Distribuição por porte em '+year,['Chegadas por prova','Brasil','Pares','% do Brasil','% da amostra','Provas cobertas','Chegadas cobertas'],
        data.map(([,name,na,np,ca,cp,,,pn,pv])=>[name,qty(na),qty(np),value(ca),value(cp),value(pn),value(pv)]))}
      ${note('As duas primeiras porcentagens mostram a composição de cada universo. As últimas mostram quanto os pares representam dentro de cada porte, em provas e em chegadas. Aqui o porte é o do ano selecionado.')}
      ${actions(csv('amostra','Amostra nos dois anos',['Ano','Grupo','Provas','Chegadas','Provas cobertas (%)','Chegadas cobertas (%)','Média','Mediana'],summary),
        csv('portes','Portes nos dois anos',['Ano','Faixa','Provas Brasil','Provas pareadas','Composição Brasil (%)','Composição pares (%)','Chegadas Brasil','Chegadas pares','Provas cobertas (%)','Chegadas cobertas (%)'],sizeStats))}`;
  }

  // Notas editoriais da conciliação de 19/12, ligadas aos dois IDs. As notas
  // não participam das contas nem confirmam equivalências em outras edições.
  const notes=new Map([
    ['25725/32468','A ficha alternativa de 2025, ID 29815, não tinha chegadas. A comparação usa a edição com resultados.'],
    ['28112/41602','As edições são consecutivas. O controle de 2026 reuniu os 10 km da ficha 41601 com os demais percursos da 41602. Conferir a cobertura da lista.'],
    ['28383/40749','Mesma etapa de inverno e mesma cidade. A ficha reserva 26979 repetia as chegadas de 2025 e foi descontada na conciliação.'],
    ['32194/45619','Duas versões de 2025 diferiam por uma chegada. A listagem feminina apoiou a versão adotada. Falta o número da edição no nome de 2026.'],
    ['33072/39839','O cadastro de 2026 reúne várias cidades. Recife identifica a etapa. Conferir a antecipação da data e os 4 km.'],
    ['33093/39840','O cadastro de 2026 reúne várias cidades. Salvador identifica a etapa. Conferir a antecipação da data e os 4 km.']
  ]);
  const memo=r=>notes.get(r.left.id+'/'+r.right.id)||'Sem revisão documental individual registrada. Conferir as datas, a sede e os percursos das duas edições.';
  const method=r=>r.linked?methods.link:methods.name;
  const list=e=>e.complete?'Completa':'Sem confirmação';
  const byMethod=rows=>rows.filter(r=>!r.linked).sort((a,b)=>Math.abs(b.delta)-Math.abs(a.delta));
  const precise=(a,b)=>a?sign(b-a)+Math.abs(100*(b-a)/a).toLocaleString('pt-BR',{minimumFractionDigits:4,maximumFractionDigits:4})+'%':'—';
  function cross(rows) {
    const result=[];
    for (const same of [true,false]) for (const linked of [true,false]) for (const complete of [true,false]) {
      const s=aggregate(rows.filter(r=>(r.type==='same')===same&&r.linked===linked&&r.complete===complete));
      result.push([same?'Iguais':'Diferentes',linked?'Vínculo':'Nome',complete?'Sim':'Sem confirmação',s]);
    }
    return result;
  }
  function robustness() {
    const {all,rows}=model;
    const names=byMethod(rows),total=aggregate(names),cases=tests(rows),matrix=cross(rows);
    const links=cases[1][1],strict=cases.at(-1)[1];
    const columns=['Critério','Pares','2025','2026','Saldo','Variação'];
    const values=s=>[s.n,s.a,s.b,s.delta,fraction(s.delta,s.a)];
    const display=s=>[qty(s.n),qty(s.a),qty(s.b),signed(s.delta),change(s)];
    const heads=['Distâncias','Método','Listas completas','Pares','Saldo','Sem o grupo'];
    const rawNames=names.map(r=>[r.left.id,r.right.id,r.left.name,r.right.name,r.city,r.uf,r.left.date,r.right.date,
      list(r.left),list(r.right),types[r.type],r.a,r.b,r.delta,fraction(all.delta-r.delta,all.a-r.a),memo(r)]);
    return `<p class="pc-intro">A variação é de <b class="pc-gold">${change(all)}</b> em toda a amostra,
      <b class="pc-gold">${change(links)}</b> só com vínculo cadastrado e <b class="pc-gold">${change(strict)}</b>
      ao exigir também listas completas e as mesmas distâncias com chegadas observadas.</p>
      ${table('Crescimento das chegadas por critério',columns,cases.map(([k,s])=>[k,...display(s)]))}
      ${note('Cada linha recalcula a taxa sobre as chegadas de 2025 no respectivo grupo. Os recortes se sobrepõem. A marca de lista completa vem do cadastro e precisa estar presente nas duas edições.')}
      ${box('Cruzar distância, método e completude das listas',
        table('Oito grupos sem sobreposição',heads,matrix.map(([d,m,c,s])=>[d,m,c,qty(s.n),signed(s.delta),s.n?precise(all.a-s.a,all.b-s.b):'—']))+
        note('A última coluna recalcula a variação de toda a amostra retirando somente a linha indicada. As distâncias são comparadas pelo valor decimal.'))}
      ${call(`Os <b>${count(names.length)}</b> identificados pelo nome somam <b>${signed(total.delta)}</b> chegadas de saldo.
        A comparação por nome exige nome normalizado único no município, UF e modalidade em cada ano. A data pode variar até 90 dias no calendário. Quando ambos os nomes trazem o número da edição, os números devem ser consecutivos.`)}
      ${box('Conferir os pares por nome, um a um',table('Efeito de retirar cada par',['Prova de 2026','Cidade','Saldo','Taxa sem o par'],
        names.map(r=>[r.right.name,r.city+' / '+r.uf,signed(r.delta),precise(all.a-r.a,all.b-r.b)]))+
        names.map(r=>`<div class="rp-review"><b>${text(r.city)} · ${text(r.uf)} · ${signed(r.delta)} chegadas</b>${identity(r)}
          <p>${text(memo(r))}</p></div>`).join('')+note('As notas de revisão de 19/12/2026 são específicas dos dois IDs. A taxa é recalculada com a edição atual.'))}
      ${actions(jump('data-rp-name','Consultar pares por nome'),
        csv('criterios','Critérios',[...columns.slice(0,-1),'Variação (%)'],cases.map(([k,s])=>[k,...values(s)])),
        csv('cruzamentos','Cruzamentos',[...heads.slice(0,3),'Pares','2025','2026','Saldo','Variação (%)','Sem o grupo (%)'],
          matrix.map(([d,m,c,s])=>[d,m,c,...values(s),s.n?fraction(all.delta-s.delta,all.a-s.a):null])),
        csv('nomes','Revisão por nome',['ID 2025','ID 2026','Nome 2025','Nome 2026','Cidade','UF','Data 2025','Data 2026','Lista 2025','Lista 2026','Distâncias','Chegadas 2025','Chegadas 2026','Saldo','Taxa sem o par (%)','Nota de revisão'],rawNames))}`;
  }
  const grouped=rows=>Object.entries(types).map(([k,t])=>[t,aggregate(rows.filter(r=>r.type===k))]).concat([['Todos os pares',aggregate(rows)]]);
  const summaryCols=['Distâncias observadas','Pares','2025','2026','Mantidas','Entradas','Ausências','Saldo'];
  const summaryRows=groups=>groups.map(([name,s])=>[name,s.n,s.a,s.b,s.kept,s.added,s.lost,s.delta]);
  const summaryTable=(title,groups)=>table(title,summaryCols,groups.map(([name,s])=>[name,qty(s.n),qty(s.a),qty(s.b),
    signed(s.kept),signed(s.added),signed(s.lost),signed(s.delta)]));
  function decomposition() {
    const {rows,all}=model;
    const groups=grouped(rows),gain=groups[1][1];
    return `<div class="pc-grid"><div class="pc-copy"><strong class="pc-big">${signed(all.delta)}</strong>
      <p>chegadas de saldo nos ${count(all.n)}. As distâncias com chegadas nos dois anos respondem por <b>${signed(all.kept)}</b>.
      O saldo entre entradas e ausências é de <b>${signed(all.added+all.lost)}</b>.</p></div>
      <figure><figcaption>De onde vem o saldo? <span>2026 menos 2025</span></figcaption>
        ${window.VisuaisAnual.balance([['Variação nas mantidas',all.kept],['Observadas só em 2026',all.added],
          ['Observadas só em 2025',all.lost]],all.delta,signed)}</figure></div>
      ${summaryTable('Chegadas por mudança de distâncias',groups)}
      ${gain.n?call(`Nos <b>${count(gain.n)}</b> que só ganharam distâncias, as entradas somaram <b>${signed(gain.added)}</b> chegadas.
        Nas distâncias que continuaram, o saldo foi de <b>${signed(gain.kept)}</b>. Juntas, as duas parcelas resultam em <b>${signed(gain.delta)}</b>.`):''}
      ${note('Comparamos por prova o valor decimal das distâncias com chegadas observadas. Uma ausência em 2026 entra com sinal negativo pelo volume de 2025. Diferenças de coleta ou de registro podem criar uma entrada ou ausência sem alteração da oferta da prova.')}
      ${actions(jump('data-rp-changed','Ver as provas com mudanças'),csv('saldo','Decomposição',summaryCols,summaryRows(groups)),
        '<a href="#representatividade-5">Testar equivalências →</a>')}`;
  }
  function equivalences() {
    const {all,rows}=model;
    const selected=rows.filter(r=>r.units.length);
    const adjusted=rows.map(r=>r.adjusted);
    const before=grouped(rows),after=grouped(adjusted),result=after.at(-1)[1];
    const details=selected.flatMap(r=>r.units.map(k=>{
      const [[x],[y]]=legs(r.km,k);
      return [r.city+' / '+r.uf,r.left.id,r.right.id,r.right.name,x[0],y[0],x[1],y[2],y[2]-x[1],r.delta,types[r.type],types[r.adjusted.type],k===42?'Cadastro e auditoria de maratonas':'Cadastro de meia e faixa única'];
    }));
    const shifts=selected.filter(r=>r.type!==r.adjusted.type);
    return `<p class="pc-intro">Há <b class="pc-gold">${qty(details.length)} equivalências</b> em ${count(selected.length)}. Com o ajuste,
      as provas com as mesmas distâncias passam de <b>${qty(before[0][1].n)} para ${qty(after[0][1].n)}</b>.
      O saldo de todas as chegadas continua em <b>${signed(all.delta)}</b>.</p>
      ${details.length?table('Uma linha por distância equivalente',['Sede','2025 → 2026','Chegadas','Saldo da distância','Saldo da prova','Grupo ajustado'],
        details.map(([city,,,,a,b,x,y,d,delta,,group])=>[city,fmtKm(a)+' → '+fmtKm(b)+' km',qty(x)+' → '+qty(y),signed(d),signed(delta),group])):''}
      ${call(`<b>${count(shifts.length)}</b> mudam de grupo. O saldo das provas com distâncias iguais passa de <b>${signed(before[0][1].delta)}</b> a <b>${signed(after[0][1].delta)}</b>.
        Já o saldo das distâncias mantidas em todas as provas passa de <b>${signed(all.kept)}</b> a <b>${signed(result.kept)}</b>. Uma prova pode ter duas equivalências e seu saldo só entra uma vez.`)}
      ${note('Esta leitura complementar preserva os valores decimais do Panorama. A equivalência diz respeito à modalidade registrada. Não certifica o traçado nem a medição dos percursos.')}
      ${box('Como validamos cada equivalência?',`<p>Exigimos rua, vínculo cadastrado, listas completas e uma única distância observada em cada ano na faixa de 21 a menos de 22 km ou de 42 a menos de 43 km. Dois valores diferentes precisam constar na lista da mesma modalidade.</p>
        <p><b>Meias</b> · 21, 21,097, 21,0975 ou 21,1 km. O cadastro da meia precisa ser elegível nos dois anos e incluir a faixa de todas as chegadas observadas de 21 km.</p>
        <p><b>Maratonas</b> · 42, 42,19, 42,195 ou 42,2 km. Exigimos par no capítulo de maratonas, percurso cadastrado e chegadas elegíveis na auditoria das duas edições. A decomposição usa as chegadas do Panorama. Valores fora da lista ou dados insuficientes mantêm a comparação decimal.</p>
        <p>Em Curitiba, o <a href="https://storagefileta.blob.core.windows.net/ticketagora/arquivos/evento/86884/96bd2ae84b2848af9665c2c15721e39f639270721352025193.pdf" target="_blank" rel="noopener noreferrer">regulamento de 2026</a> identifica a maratona pelas duas grafias na primeira página.</p>`)}
      ${box('Comparar os saldos antes e depois',summaryTable('Valor decimal',before)+summaryTable('Com equivalências',after))}
      ${actions(jump('data-rp-adjusted','Consultar as equivalências'),
        csv('equivalencias','Distâncias equivalentes',['Sede','ID 2025','ID 2026','Prova 2026','Km 2025','Km 2026','Chegadas 2025','Chegadas 2026','Saldo da distância','Saldo da prova','Grupo decimal','Grupo ajustado','Critério'],
          details.map(row=>row.map((s,i)=>i===4||i===5?Number(s):s))),
        csv('cenarios','Antes e depois',['Leitura',...summaryCols],[...summaryRows(before).map(r=>['Decimal',...r]),...summaryRows(after).map(r=>['Equivalências',...r])]))}`;
  }

  function identity(r) {
    return [r.left,r.right].map(e=>`<p>${datestr(e.date)} · ${text(e.name)} · ID ${e.id} · ${qty(e.n)} chegadas · Lista <b>${list(e).toLowerCase()}</b></p>`).join('');
  }
  function controls() {
    const ufs=[...new Set(model.rows.map(r=>r.uf))].sort();
    return `<div class="pc-filters rp-search">
      <label>Prova, sede ou ID<input type="search" data-rp="q" value="${text(filters.q)}" placeholder="Buscar prova"></label>
      ${option('uf','UF',Object.fromEntries(ufs.map(v=>[v,v])),filters.uf,'Todas')}
      ${option('method','Pareamento',methods,filters.method,'Todos')}
      ${option('lists','Listas completas',{yes:'Nos dois anos',no:'Sem confirmação'},filters.lists,'Todas')}
      ${option('view','Leitura',{decimal:'Valor decimal',equivalent:'Com equivalências'},filters.view)}
      ${option('type','Distâncias',{...types,changed:'Qualquer mudança',review:'Com equivalência validada'},filters.type,'Todas')}
      ${option('order','Ordenação',{volume:'Mais chegadas em 2026',gain:'Maior saldo',loss:'Menor saldo',name:'Nome da prova'},filters.order)}
      <button type="button" data-rp-reset>Limpar filtros</button></div>`;
  }
  const value=r=>filters.view==='decimal'?r:r.adjusted;
  function selection() {
    const needle=normalize(filters.q);
    const order={volume:(a,b)=>b.b-a.b,gain:(a,b)=>b.delta-a.delta,loss:(a,b)=>a.delta-b.delta,
      name:(a,b)=>a.right.name.localeCompare(b.right.name,'pt-BR')};
    return model.rows.filter(r=>r.search.includes(needle)&&(!filters.uf||r.uf===filters.uf)&&
      (!filters.method||r.linked===(filters.method==='link'))&&(!filters.lists||r.complete===(filters.lists==='yes'))&&
      (!filters.type||filters.type===value(r).type||(filters.type==='changed'&&value(r).type!=='same')||
        (filters.type==='review'&&r.units.length))).sort((a,b)=>order[filters.order](a,b)||a.left.id-b.left.id);
  }
  function race(r) {
    const s=value(r);
    const legsShown=r.km.map(([km,x,y])=>[fmtKm(km)+' km',qty(x),qty(y),signed(y-x),
      r.units.includes(Math.floor(Number(km)))?'Equivalência de '+Math.floor(Number(km))+' km':x&&y?'Mantida':x?'Ausente em 2026':'Entrada em 2026']);
    return `<details class="rp-race"><summary><span>${text(r.right.name)}<small>${text(r.city)} · ${text(r.uf)} · ${method(r)}</small></span>
      <span>${qty(s.a)} → ${qty(s.b)}<small>${types[s.type]}</small></span>
      <span>${signed(s.delta)}<small>${change(s)}</small></span></summary>
      <div class="rp-review">${identity(r)}${r.linked?'':`<p>${text(memo(r))}</p>`}
      <p>Saldo nas mantidas <b>${signed(s.kept)}</b> · Entradas <b>${signed(s.added)}</b> · Ausências <b>${signed(s.lost)}</b></p>
      ${r.units.length?`<p>Valor decimal · ${types[r.type]}. Com equivalências · ${types[r.adjusted.type]}. A tabela conserva os registros originais de cada ano.</p>`:''}</div>
      ${table('Distâncias com chegadas observadas',['Registro original','2025','2026','Saldo','Comparação'],legsShown)}</details>`;
  }
  function results() {
    const rows=selection(),s=aggregate(rows.map(value)),pages=Math.ceil(rows.length/10),start=filters.page*10;
    const cols=['ID 2025','ID 2026','Prova 2025','Prova 2026','Cidade','UF','Data 2025','Data 2026','Método','Lista 2025','Lista 2026'];
    const keys=r=>[r.left.id,r.right.id,r.left.name,r.right.name,r.city,r.uf,r.left.date,r.right.date,method(r),list(r.left),list(r.right)];
    const file=csv('pares','Provas',[...cols,'Grupo decimal','Grupo ajustado','Leitura selecionada','2025','2026','Mantidas','Entradas','Ausências','Saldo','Variação (%)'],
      rows.map(r=>{
        const v=value(r);
        return [...keys(r),types[r.type],types[r.adjusted.type],filters.view==='decimal'?'Decimal':'Com equivalências',r.a,r.b,v.kept,v.added,v.lost,r.delta,fraction(r.delta,r.a)];
      }));
    const distances=csv('percursos','Percursos',[...cols,'Km original','Chegadas 2025','Chegadas 2026','Saldo','Equivalência em km'],
      rows.flatMap(r=>r.km.map(([k,a,b])=>[...keys(r),Number(k),a,b,b-a,r.units.find(n=>n===Math.floor(Number(k)))])));
    return `<div class="pc-summary"><span role="status"><b>${count(s.n)}</b> de ${qty(model.all.n)} · ${qty(s.a)} → ${qty(s.b)} chegadas · Saldo <b>${signed(s.delta)} (${change(s)})</b></span>
        <span>${file} ${distances}</span></div>
      ${s.n?`<div class="rp-pages"><button type="button" data-rp-step="-1"${start?'':' disabled'}>Anterior</button>
        <span>Página ${filters.page+1} de ${pages}</span><button type="button" data-rp-step="1"${filters.page+1>=pages?' disabled':''}>Próxima</button></div>
        ${rows.slice(start,start+10).map(race).join('')}`:'<p class="pc-zero">Nenhum par neste recorte. Ajuste a busca ou limpe os filtros.</p>'}`;
  }
  function finder() {
    return `<p class="pc-intro">Abra uma prova para conferir as listas, os dois registros e o saldo por distância. Os dois CSVs incluem todas as páginas da seleção.</p>
      <div data-rp-controls>${controls()}</div><div data-rp-results>${results()}</div>`;
  }
  function update(reset=false) {
    if (reset) main.querySelector('[data-rp-controls]').innerHTML=controls();
    main.querySelector('[data-rp-results]').innerHTML=results();
  }
  main?.addEventListener('input',event=>{
    if (event.target.dataset.rp!=='q') return;
    filters.q=event.target.value;
    filters.page=0;
    update();
  });
  main?.addEventListener('change',event=>{
    const k=event.target.dataset.rp;
    if (k==='scope'||k==='year') {
      if (k==='scope') scope=event.target.value;
      else year=Number(event.target.value);
      const panel=main.querySelector(`[data-rp-panel="${k}"]`);
      panel.innerHTML=k==='scope'?coveragePage():samplePage();
      panel.querySelector('select').focus({preventScroll:true});
    } else if (Object.hasOwn(filters,k)&&k!=='q') {
      filters[k]=event.target.value;
      filters.page=0;
      update();
    }
  });
  main?.addEventListener('click',event=>{
    const button=event.target.closest('[data-rp-file],[data-rp-step],[data-rp-reset],[data-rp-jump]');
    if (!button||!model) return;
    const d=button.dataset;
    if (d.rpFile) return save(d.rpFile);
    if (d.rpStep) {
      filters.page+=Number(d.rpStep);
      update();
      (main.querySelector(`[data-rp-step="${d.rpStep}"]:enabled`)||main.querySelector('[data-rp-step]:enabled'))?.focus({preventScroll:true});
      return;
    }
    filters=initial();
    if ('rpName' in d) filters.method='name';
    if ('rpChanged' in d) filters.type='changed';
    if ('rpAdjusted' in d) {filters.type='review';filters.view='equivalent';}
    update(true);
    if ('rpJump' in d) location.hash='representatividade-6';
    main.querySelector('[data-rp="q"]').focus({preventScroll:true});
  });
  window.RepresentatividadeAnual={render(root,{data,section}) {
    const target=root.getElementById('panorama-15')||root.getElementById('panorama-7');
    const next=prepare(data);
    if (!target||!next||!next.rows.length) return;
    if (model?.id!==next.id) {filters=initial();scope='all';year=2026;}
    model=next;
    files.clear();
    const pages=[
      ['O que o crescimento permite concluir?','Cobertura e critérios de ranking',`<div data-rp-panel="scope">${coveragePage()}</div>`],
      ['Quanto do Brasil os pares representam?','Representatividade das provas',`<div data-rp-panel="year">${samplePage()}</div>`],
      ['O resultado depende do pareamento?','Vínculos, nomes e listas completas',robustness()],
      ['O que mudou nos percursos?','Saldo por mudança de distâncias',decomposition()],
      ['Quando 42 e 42,195 km são comparáveis?','Equivalências de distância',equivalences()],
      ['As distâncias de cada prova','Consultar provas e percursos',finder()]
    ];
    const template=document.createElement('template');
    template.innerHTML=pages.map(([title,,body],i)=>section(i?'representatividade-'+(i+1):'representatividade','01',title,'',body)).join('');
    Array.from(template.content.children).forEach((node,i)=>{
      node.classList.add('pc991','rp');
      node.dataset.label=pages[i][1];
    });
    target.after(template.content);
  }};
})();
