(function () {
  'use strict';
  const main=document.getElementById('content');
  const {escape:esc}=window.EstudoData;
  const numeric=new Intl.NumberFormat('pt-BR',{maximumFractionDigits:2});
  const reais=new Intl.NumberFormat('pt-BR',{style:'currency',currency:'BRL'});
  const num=n=>numeric.format(n);
  const money=c=>c==null?'—':reais.format(c/100);
  const share=(n,d)=>d?num(100*n/d)+'%':'—';
  const date=iso=>iso.split('-').reverse().join('/');
  const races=n=>num(n)+(n===1?' prova':' provas');
  const unique=items=>[...new Set(items)].sort((a,b)=>a.localeCompare(b,'pt-BR'));
  const key=(uf,city)=>uf+':'+city.toLowerCase().normalize('NFD').replace(/[^a-z0-9]/g,'');
  const labels={region:'Região',uf:'UF',market:'Capital e interior',size:'Porte por chegadas',
    km:'Distância',kit:'Kit',lot:'Lote',general:'Menor preço geral',entry:'Preço de entrada'};
  const sizes=['1–99','100–499','500–999','1.000–4.999','5.000+','Sem chegadas observadas'];
  const valid=k=>k>=1 && k<=100;
  const distance=k=>[3,5,10,15,21,42].includes(k)?k+' km':valid(k)?'Outras distâncias':'Sem distância válida';
  const marketState={group:'region',price:'general',uf:''};
  const offerState={group:'km',km:'',kit:'',lot:''};
  const files=new Map();
  let model;

  function quantile(sorted,q) {
    if (!sorted.length) return null;
    const pos=q*(sorted.length-1),i=Math.floor(pos);
    return sorted[i]+(pos-i)*(sorted[Math.ceil(pos)]-sorted[i]);
  }
  const median=items=>quantile([...items].sort((a,b)=>a-b),.5);
  function minima(items) {
    const prices=new Map();
    for (const {id,price} of items) prices.set(id,Math.min(price,prices.get(id)??Infinity));
    return prices;
  }

  function prepare(data) {
    const p=data.precos_anual,t=data.territorio,g=data.panorama_crescimento,m=data.meta;
    if (!p?.disponivel || p.edicao!==t?.edicao || p.edicao!==g?.edicao || p.corte!==m.corte ||
        p.corte!==t.corte || p.entrada!==m.inscricoes.execucao || p.geral!==m.inscricoes_geral.execucao) return null;
    if (model?.p===p) return model;
    const agenda=new Set(p.agenda),entry=new Map(p.valores);
    const offers=p.ofertas.map(([id,price,k,kit,lot])=>({id,price,k,km:distance(k),kit,lot}));
    const general=minima(offers);
    if (agenda.size!==m.inscricoes.calendario || entry.size!==m.inscricoes.analisadas ||
        general.size!==m.inscricoes_geral.analisadas || [...entry.keys(),...general.keys()].some(id=>!agenda.has(id))) return null;
    const capitals=new Map(window.MunicipiosAnual.map(([,uf,city,,capital])=>[key(uf,city),capital?'Capitais':'Interior']));
    const regions=new Map(window.MalhaBrasil.states.map(s=>[s.uf,s.region]));
    const events=[];
    for (const [id,,,idx,,n] of t.eventos) {
      if (!agenda.has(id)) continue;
      const [uf,city]=t.locais[idx];
      events.push({id,uf:uf||'Sem UF',region:regions.get(uf)||'Sem região',
        market:capitals.get(key(uf,city))||'Sem município identificado',
        size:sizes[n?[100,500,1000,5000].filter(limit=>n>=limit).length:5]});
    }
    if (events.length!==agenda.size) return null;
    const sets={km:[3,5,10,15,21,42,1,0].map(distance),kit:unique(offers.map(o=>o.kit)),lot:unique(offers.map(o=>o.lot))};
    const pairs=g.pares.filter(pair=>pair.tipo==='rua' && agenda.has(pair.ids[1]));
    return {p,events,offers,sets,entry,general,pairs};
  }

  function select(state,name,label,values,prompt='') {
    const options=prompt?['',...values]:values;
    if (!options.includes(state[name])) state[name]=options[0];
    return `<label>${label}<select data-pr-filter="${name}">${options.map(value=>
      `<option value="${esc(value)}"${value===state[name]?' selected':''}>${esc(value?(labels[value]||value):prompt)}</option>`).join('')}</select></label>`;
  }
  function download(name,rows,label='Baixar CSV') {
    files.set(name,rows);
    return `<button type="button" data-pr-save="${name}">${label} ↓</button>`;
  }
  function exportCSV(name) {
    const cell=v=>{
      let value=typeof v==='number'?String(Math.round(v*10000)/10000).replace('.',','):String(v??'');
      if (typeof v!=='number' && /^\s*[=+@-]/.test(value)) value="'"+value;
      return '"'+value.replace(/"/g,'""')+'"';
    };
    const text=files.get(name).map(row=>row.map(cell).join(';')).join('\r\n');
    const url=URL.createObjectURL(new Blob(['\uFEFF',text],{type:'text/csv;charset=utf-8'}));
    const link=document.createElement('a');
    link.download='anual-'+model.p.corte+'-'+name+'.csv';
    link.href=url;
    link.click();
    setTimeout(()=>URL.revokeObjectURL(url),2000);
  }

  function summary(label,prices,total) {
    const sorted=[...prices.values()].sort((a,b)=>a-b);
    return {label,total,n:sorted.length,lo:quantile(sorted,.25),mid:quantile(sorted,.5),hi:quantile(sorted,.75)};
  }

  // Cada linha tem uma observação por evento. Nos recortes de ofertas, as linhas
  // podem compartilhar eventos. A última linha recalcula o mínimo sem somá-las.
  function ledger(name,caption,group,rows,filters,coverage=false) {
    const head=[labels[group],'Mediana','Provas com preço',...(coverage?['Calendário','Cobertura']:[]),'25º percentil','75º percentil'];
    const peak=Math.max(...rows.map(r=>r.hi??0),0);
    const position=c=>peak?100*c/peak+'%':'0%';
    const ruler=r=>r.mid==null?'':`<span aria-hidden="true" class="pr-ruler" style="--lo:${position(r.lo)};--mid:${position(r.mid)};--hi:${position(r.hi)}"></span>`;
    const legend=rows.some(r=>r.mid!=null)?
      `<div class="pr-key"><span>Mediana</span><span>Metade central dos preços</span>${peak?`<span>Escala de ${money(0)} a ${money(peak)}</span>`:''}</div>`:
      '<p class="cal-note">Nenhuma prova com preço neste recorte.</p>';
    const csv=[['Corte',...Object.keys(filters),...head],...rows.map(r=>[model.p.corte,...Object.values(filters),
      r.label,r.mid==null?null:r.mid/100,r.n,...(coverage?[r.total,share(r.n,r.total)]:[]),...[r.lo,r.hi].map(c=>c==null?null:c/100)])];
    return `<div class="pr-actions"><strong>${esc(caption)}</strong>${download(name,csv)}</div>
      ${legend}
      <div class="pc-scroll" tabindex="0" role="region" aria-label="${esc(caption)}">
      <table aria-label="${esc(caption)}"><thead><tr>${head.map(h=>`<th scope="col">${h}</th>`).join('')}</tr></thead>
      <tbody>${rows.map(r=>`<tr><th scope="row">${esc(r.label)}</th>
        <td class="pr-median"><div>${ruler(r)}<b>${money(r.mid)}</b></div></td>
        <td>${num(r.n)}</td>${coverage?`<td>${num(r.total)}</td><td>${share(r.n,r.total)}</td>`:''}
        <td>${money(r.lo)}</td><td>${money(r.hi)}</td></tr>`).join('')}</tbody></table></div>
      <p class="cal-note">A faixa entre os percentis 25 e 75 delimita a metade central dos valores, com interpolação linear. Grupos pequenos ou com baixa cobertura podem refletir poucas ofertas atípicas. O traço indica ausência de preço analisável.</p>`;
  }

  function markets() {
    const state=marketState;
    const controls=select(state,'price','Referência',['general','entry'])+
      select(state,'group','Comparar por',['region','uf','market','size'])+
      select(state,'uf','Local',unique(model.events.map(e=>e.uf)),'Brasil');
    const {group,uf,price}=state,rows=model.events.filter(e=>!uf||e.uf===uf),prices=model[price];
    const measure=(label,events)=>summary(label,events.filter(e=>prices.has(e.id)).map(e=>prices.get(e.id)),events.length);
    const values=group==='size'?sizes:unique(rows.map(e=>e[group]));
    const segments=values.map(value=>measure(value,rows.filter(e=>e[group]===value)));
    const all=measure('Conjunto',rows);
    const method=price==='general'?'Usamos o menor preço anunciado para a categoria geral ou adulta.':
      'O preço resumido no cadastro pode incluir descontos ou categorias especiais. Excluímos valores de até R$ 0,01.';
    const scope=group==='size'?'O porte considera as chegadas registradas em todas as distâncias da prova. Uma coleta incompleta pode reduzir o porte observado.':
      group==='market'?'O interior inclui todos os municípios fora das capitais, inclusive os das regiões metropolitanas.':'';
    return `<div class="pr-filters">${controls}</div>
      <div aria-live="polite" class="pr-summary"><b>${money(all.mid)}</b>
        <p>Mediana em ${esc(uf||'todo o Brasil')}. Encontramos preços em <strong>${num(all.n)} de ${races(all.total)}</strong> de rua (${share(all.n,all.total)}).</p></div>
      ${ledger('precos-mercados',labels[price]+' por prova · '+(uf||'Brasil'),group,[...segments,all],{'Referência':labels[price],'Local':uf||'Brasil'},true)}
      <p class="cal-note">${method} ${scope} Cada prova elegível ao ranking recebe o mesmo peso. O calendário inclui também as provas sem preço e sem resultados. Os valores anunciados podem variar com o perfil das provas, os kits e os lotes capturados.</p>`;
  }


  function compare(base,other) {
    const ids=[...base.keys()].filter(id=>other.has(id));
    const delta=ids.map(id=>other.get(id)-base.get(id));
    return {n:ids.length,a:median(ids.map(id=>base.get(id))),b:median(ids.map(id=>other.get(id))),
      delta:median(delta),up:delta.filter(x=>x>0).length,down:delta.filter(x=>x<0).length,same:delta.filter(x=>x===0).length};
  }

  function options() {
    const {p,offers,sets}=model,state=offerState;
    const keys=['km','kit','lot'],group=state.group;
    const fields=keys.filter(k=>k!==group);
    const controls=select(state,'group','Comparar por',keys)+fields.map(k=>
      select(state,k,labels[k],sets[k],k==='km'?'Todas as distâncias':k==='kit'?'Todos os kits':'Todos os lotes')).join('');
    const selected=offers.filter(row=>fields.every(k=>!state[k]||row[k]===state[k]));
    const segments=sets[group].map(value=>summary(value,minima(selected.filter(o=>o[group]===value))));
    const all=summary('Provas distintas',minima(selected));
    const filters=Object.fromEntries(fields.map(k=>[labels[k],state[k]||'Todos']));
    const both=compare(minima(offers.filter(o=>o.k===5)),minima(offers.filter(o=>o.k===10)));
    const complete=offers.filter(o=>valid(o.k)&&!['Composição ambígua','Kit não identificado'].includes(o.kit)
      && !['Lote ambíguo','Lote não informado'].includes(o.lot));
    const lotKey=o=>[o.id,o.k,o.kit].join('|');
    const first=new Set(complete.filter(o=>o.lot==='1º lote').map(lotKey));
    const matches=lot=>minima(complete.filter(o=>o.lot===lot && first.has(lotKey(o)))).size;
    const second=matches('2º lote'),third=matches('3º lote'),identified=minima(complete).size;
    const audit=[['Corte','Recorte nacional','Indicador','Valor','Unidade'],
      ...[['5 e 10 km',both.n],['Mesmo preço',both.same],['10 km mais caro',both.up],['10 km mais barato',both.down]]
        .map(([label,count])=>[p.corte,'Mínimos por distância na mesma prova',label,count,'Provas']),
      ...[['5 km',both.a],['10 km',both.b]].map(([label,value])=>
        [p.corte,'Mediana nas provas com ambos os percursos',label,value==null?null:value/100,'R$']),
      ...[['Distância, kit e lote',identified],['1º e 2º lotes',second],['1º e 3º lotes',third]]
        .map(([label,count])=>[p.corte,'Mesma prova, distância exata e rótulo de kit identificado',label,count,'Provas'])];
    const lesson=both.n?
      `<strong>${share(both.same,both.n)}</strong><p>das ${races(both.n)} que anunciam 5 km e 10 km têm o <b>mesmo mínimo geral</b> nos dois percursos.</p>
      <p class="cal-sub">Em ${num(both.up)}, os 10 km custam mais. Em ${num(both.down)}, custam menos. Nas mesmas provas, as medianas são ${money(both.a)} nos 5 km e ${money(both.b)} nos 10 km. Os dois percursos podem incluir kits ou lotes diferentes.</p>`:
      '<p>Não há provas com preço geral para 5 km e 10 km ao mesmo tempo neste corte.</p>';
    return `<div class="cal-split pr-duo">
        <div class="cal-insight">${lesson}</div>
        <div class="cal-insight"><p>Entre ${races(model.general.size)} com preço geral, <b>${num(identified)}</b> têm distância, kit e lote identificados na mesma oferta.</p>
        <p class="cal-sub">A comparação nacional reúne ${num(p.opcoes)} opções. Os filtros abaixo alteram apenas a tabela. Compare uma distância por vez para reduzir o efeito da mistura de percursos.</p></div>
      </div>
      <div class="pr-filters">${controls}</div>
      ${ledger('precos-ofertas','Menor preço geral por prova e grupo',group,[...segments,all],filters)}
      <p class="cal-note">Uma prova pode entrar em vários grupos. A última linha usa um único mínimo por prova após os filtros. Os rótulos não garantem a mesma composição de kit ou a mesma data de venda. Não acrescentamos taxas aos valores anunciados.</p>
      <details class="cal-details"><summary>Como lemos distância, kit e lote</summary>
        <p class="cal-note">Para a mesma distância exata e o mesmo rótulo de kit identificado, encontramos ${races(second)} com 1º e 2º lotes e ${races(third)} com 1º e 3º lotes. Uma prova pode estar nos dois grupos. Os registros não confirmam o último lote nem permitem generalizar um aumento de preço.</p>
        <p class="cal-note">Usamos a distância declarada na própria oferta. Destacamos seis distâncias exatas. As demais distâncias únicas em km de 1 a 100 ficam juntas. Campos ausentes, fora desse intervalo ou com mais de um percurso ficam sem distância válida. O recorte completo aceita os rótulos “outro kit” e “outro lote” e exclui descrições ausentes ou ambíguas.</p>
        <p class="cal-note">A regra da categoria geral filtra a palavra “meia” como possível desconto. Em ${races(p.meia)}, há opções descartadas como restritas que citam “meia maratona”. Parte pode ter outras restrições. Mantivemos a regra original, que pode reduzir a cobertura dos 21 km.</p>
        <div class="pr-actions">${download('precos-distancias-lotes',audit,'Baixar comparações nacionais em CSV')}</div>
      </details>`;
  }

  function intersection() {
    const {entry,general,pairs,p}=model;
    const result=compare(entry,general);
    const {n,same,up,down,a,b,delta}=result;
    const directions=[['Maior que a entrada',up],['Igual à entrada',same],['Menor que a entrada',down]];
    const charts=n?`<div class="pr-composition">
        <div class="pr-ring" style="--up:${100*up/n}%;--equal:${100*(up+same)/n}%">
          <div><b>${num(n)}</b>${n===1?'prova':'provas'}</div>
        </div>
        <dl>${directions.map(([label,count])=>`<div>
          <dt>${label}<small>${races(count)}</small></dt><dd>${share(count,n)}</dd>
        </div>`).join('')}</dl>
      </div>`:'';
    const prev=new Set(p.historico.valores),lists=new Set(p.historico.opcoes);
    const old=pairs.filter(pair=>prev.has(pair.ids[0])).length;
    const oldList=pairs.filter(pair=>lists.has(pair.ids[0])).length;
    const present=pairs.filter(pair=>entry.has(pair.ids[1])).length;
    const regular=pairs.filter(pair=>general.has(pair.ids[1])).length;
    const matched=pairs.filter(pair=>prev.has(pair.ids[0])&&entry.has(pair.ids[1])).length;
    const history=old||oldList?
      `Para as edições de 2025, localizamos ${races(old)} com entrada acima de R$ 0,01 e ${num(oldList)} com alguma lista de preços. Há preço de entrada nos dois anos em ${races(matched)}. O cadastro anterior não assegura equivalência de categorias, kits e lotes.`:
      'Em 2025, nenhuma dessas provas tem preço de entrada acima de R$ 0,01 ou lista de preços cadastrada.';
    const csv=[['Corte','Amostra','Indicador','Valor','Unidade'],
      ...[['Interseção',n],...directions].map(([label,count])=>[p.corte,'2026',label,count,'Provas']),
      ...[['Mediana da entrada',a],['Mediana do menor preço geral',b],['Mediana das diferenças',delta]]
        .map(([label,value])=>[p.corte,'Interseção em 2026',label,value==null?null:value/100,'R$']),
      ...[['Pares de rua',pairs.length],['Entrada em 2025',old],['Com lista de opções em 2025',oldList],
        ['Entrada em 2026',present],['Geral em 2026',regular],['Entrada nos dois anos',matched]]
        .map(([label,count])=>[p.corte,'Pares 2025 e 2026',label,count,'Provas'])];
    const lesson=n?`<strong>${money(delta)}</strong>
          <p>é a mediana das diferenças entre o <b>menor preço geral</b> e a <b>entrada do cadastro</b> nas ${races(n)} com os dois valores.</p>
          <p class="cal-sub">Nessas mesmas provas, a entrada mediana é ${money(a)} e a geral é ${money(b)}. Calculamos a diferença em cada prova antes de tomar a mediana.</p>`:
          '<p>Nenhuma prova reúne as duas referências neste corte.</p>';
    return `<div class="cal-split pr-duo">
        <div class="cal-insight">${lesson}</div>
        ${n?`<figure class="pr-comparison"><figcaption>Menor preço geral <span>Comparado à entrada em 2026</span></figcaption>${charts}</figure>`:''}
      </div>
      <p class="cal-note">Entre as ${races(p.agenda.length)} de rua, ${num(entry.size)} têm <a href="#inscricoes">entrada</a> utilizável e ${num(general.size)} têm <a href="#inscricoes-geral">preço geral</a>. A entrada pode considerar públicos especiais. A diferença por prova não mede um desconto garantido. Usamos valores anunciados, sem acrescentar taxas. Não temos o valor pago pelo atleta.</p>
      <div class="pr-actions"><strong>Dá para medir o reajuste anual?</strong>${download('precos-mesmas-provas',csv)}</div>
      <p class="pr-history">Nos ${num(pairs.length)} pares de rua elegíveis em 2026, encontramos ${races(present)} com entrada e ${num(regular)} com preço geral neste ano. ${history} <b>Não estimamos reajuste anual.</b></p>
      <p class="cal-note">Atualização de ${date(p.consulta)} para provas encerradas até ${date(p.corte)}. Reaplicamos as regras das coletas ${num(p.entrada)} e ${num(p.geral)} e conferimos os totais, as faixas e os cortes de kits e lotes. Anúncios individuais podem ter mudado desde a coleta. A consulta a 2025 verifica apenas a presença dos campos no cadastro.</p>`;
  }

  const pages=[
    ['Preços por mercado','Como variam os preços <em>por mercado?</em>',markets,marketState],
    ['Distância, kit e lote','O preço muda com <em>a distância?</em>',options,offerState],
    ['Dois preços na mesma prova','Dois preços <em>na mesma prova</em>',intersection]
  ];

  main.addEventListener('change',event=>{
    const control=event.target;
    if (!control.matches('.pr-price select[data-pr-filter]')) return;
    const page=control.closest('section'),field=control.dataset.prFilter;
    const [,,render,state]=pages[Number(page.id.split('-').pop())-2];
    state[field]=control.value;
    const previous=control.getBoundingClientRect().top;
    const open=page.querySelector('.cal-details')?.open;
    page.querySelector('.page-content').innerHTML=render();
    if (open) page.querySelector('.cal-details').open=true;
    const next=page.querySelector(`[data-pr-filter="${field}"]`);
    next.focus({preventScroll:true});
    window.scrollBy({top:next.getBoundingClientRect().top-previous,behavior:'instant'});
  });
  main.addEventListener('click',event=>{
    const button=event.target.closest('.pr-price button[data-pr-save]');
    if (button) exportCSV(button.dataset.prSave);
  });

  window.PrecosAnual={render(root,{data,section}) {
    const target=root.getElementById('inscricoes');
    if (!target || !data.precos_anual) return;
    files.clear();
    model=prepare(data);
    if (!model) {
      target.querySelector('.page-content').insertAdjacentHTML('beforeend',
        '<p class="cal-note">Os preços por mercado, por distância e nas mesmas provas aguardam conferência com a edição consolidada. Os quadros de entrada e de categoria geral mantêm as referências originais desta edição.</p>');
      return;
    }
    const template=document.createElement('template');
    template.innerHTML=pages.map(([,title,render],i)=>section('inscricoes-'+(i+2),'05',title,'',render())).join('');
    Array.from(template.content.children).forEach((page,i)=>{
      page.classList.add('cal','pr-price');
      page.dataset.label=pages[i][0];
    });
    target.after(template.content);
  }};
})();
