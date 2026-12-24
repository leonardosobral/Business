(function () {
  'use strict';
  const {escape:esc,format} = window.EstudoData;
  const root = document.getElementById('content');
  const num = n=>format(n,'participacoes');
  const sign = n=>n>0?'+':n<0?'−':'';
  const delta = n=>sign(n)+num(Math.abs(n));
  const pct = (n,d=2)=>Number.isFinite(n)?format(n,'percentual',d):'—';
  const rate = (n,d=2)=>Number.isFinite(n)?sign(n)+pct(Math.abs(n),d):'—';
  const percent = (n,base)=>base?100*n/base:null;
  const share = (n,base,d=1)=>pct(percent(n,base),d);
  const changeText = n=>n?`${num(Math.abs(n))} ${Math.abs(n)===1?'chegada':'chegadas'} a ${n>0?'mais':'menos'}`:'saldo zero';
  const events = n=>`${num(n)} ${n===1?'prova':'provas'}`;
  const compared = n=>n===1?'a única prova':`as ${events(n)}`;
  const ratio = (n,d)=>d?num(Math.round(n/d)):'—';
  const labelType = tipo=>tipo==='rua'?'Rua':['trail','trilha'].includes(tipo)?'Trilha':tipo;
  const total = (rows,key)=>rows.reduce((sum,r)=>sum+r[key],0);
  const fold = text=>text.normalize('NFD').replace(/[\u0300-\u036f]/g,'').toLowerCase();
  const valid = n=>Number.isSafeInteger(n)&&n>=0;
  const summary = rows=>{
    const a=total(rows,'a'), b=total(rows,'b');
    const diffs=rows.map(r=>r.change).sort((x,y)=>x-y);
    const quantile = q=>{
      if (!rows.length) return null;
      const pos = (rows.length-1)*q, low=Math.floor(pos);
      return diffs[low]+(diffs[Math.ceil(pos)]-diffs[low])*(pos-low);
    };
    const up=rows.filter(r=>r.diff>0), down=rows.filter(r=>r.diff<0);
    return {n:rows.length,a,b,diff:b-a,change:percent(b-a,a),up:up.length,down:down.length,
      equal:rows.length-up.length-down.length,gain:total(up,'diff'),loss:total(down,'diff'),
      q1:quantile(.25),median:quantile(.5),q3:quantile(.75)};
  };

  // A montagem não toca nos quadros originais se os totais, pares ou distâncias divergirem.
  function model(data) {
    const source = data.panorama_crescimento;
    const annual = data.meta?.anual_r2;
    const saved = annual?.pares;
    const cut=saved?.corte;
    if (!valid(source?.edicao) || !valid(source.pareamento) || !saved?.coorte_pareada ||
        typeof cut!=='string' || !/^2026-\d\d-\d\d$/.test(cut) || !Array.isArray(source.pares) || !source.grupos ||
        (source.corte!=null && source.corte!==cut) || (annual.corte!=null && annual.corte!==cut) ||
        (annual.pares_execucao!=null && source.pareamento!==Number(annual.pares_execucao))) return;
    const date=new Date(cut+'T00:00:00Z');
    if (!Number.isFinite(date.getTime()) || date.toISOString().slice(0,10)!==cut) return;
    const end=date.toLocaleDateString('pt-BR',{day:'numeric',month:'long',timeZone:'UTC'});
    const short=cut.slice(8)+'/'+cut.slice(5,7);
    const method=`Business · Edição ${source.edicao} · Comparação ${source.pareamento} · De 01/01 a ${short} em cada ano${short==='31/12'?'':' · Dados parciais'}`;
    const rows=[];
    const ids=new Set();
    for (const r of source.pares) {
      if (!Array.isArray(r?.ids) || r.ids.length!==2 || !r.ids.every(id=>valid(id) && id>0) ||
          !Array.isArray(r.km) || !r.km.length || !r.km.every(k=>Array.isArray(k) && k.length===3 &&
            ['string','number'].includes(typeof k[0]) && Number.isFinite(Number(k[0])) && Number(k[0])>0 &&
            valid(k[1]) && valid(k[2]) && k[1]+k[2]>0) || new Set(r.km.map(k=>Number(k[0]))).size!==r.km.length ||
          !Array.isArray(r.nomes) || r.nomes.length!==2 || !r.nomes.every(name=>typeof name==='string') ||
          ![r.cidade,r.uf,r.tipo].every(v=>typeof v==='string') ||
          typeof r.vinculo!=='boolean' || typeof r.completas!=='boolean') return;
      r.ids.forEach(id=>ids.add(id));
      const a=total(r.km,1), b=total(r.km,2);
      if (!a || !b) return;
      const common = r.km.filter(k=>k[1] && k[2]);
      rows.push({...r,a,b,start:sizeOf(a),end:sizeOf(b),diff:b-a,change:100*(b-a)/a,commonA:total(common,1),commonB:total(common,2),
        same:common.length===r.km.length,search:fold([...r.nomes,r.cidade,r.uf,...r.ids].join(' '))});
    }
    if (ids.size!==rows.length*2) return;
    const same=rows.filter(r=>r.same), different=rows.filter(r=>!r.same);
    const ordered=rows.slice().sort((r,s)=>s.a-r.a);
    const samples=[
      ['Todas as provas',rows,saved.coorte_pareada],
      ['Mesmas distâncias',same,saved.coorte_mesmos_percursos],
      ['Distâncias diferentes',different],
      ['Vínculo cadastrado',rows.filter(r=>r.vinculo),saved.somente_vinculo_cadastrado],
      ['Nome normalizado',rows.filter(r=>!r.vinculo),saved.somente_nome_normalizado],
      ['Duas listas marcadas como completas',rows.filter(r=>r.completas)],
      ['Sem as dez maiores de 2025',ordered.slice(10)]
    ];
    for (const sample of samples) {
      const [,list,ref]=sample;
      const v=summary(list);
      if (ref && (ref.pares!==v.n || ref.concluintes_2025!==v.a || ref.concluintes_2026!==v.b ||
        ref.cresceram!==v.up || ref.cairam!==v.down || ref.iguais!==v.equal)) return;
      sample.push(v);
    }
    const groups=['ambos','unico','fora','sem'].map(k=>source.grupos[k]);
    if (!groups.every(g=>Array.isArray(g) && g.length===2 && g.every(y=>valid(y?.provas) && valid(y.chegadas) && y.chegadas>=y.provas &&
      valid(y.outra_com_coleta??0) && (y.outra_com_coleta??0)<=y.provas))) return;
    const years=[2025,2026].map((year,i)=>({year,n:total(groups.map(g=>g[i]),'provas'),all:total(groups.map(g=>g[i]),'chegadas')}));
    if (years.some((y,i)=>y.all!==saved.totais?.[y.year] || y.n!==saved.calendario?.[y.year]?.com_concluintes ||
        groups[0][i].chegadas!==total(rows,i?'b':'a') || groups[0][i].provas!==rows.length)) return;
    return {cut,end,method,years,groups,rows,samples,all:samples[0].at(-1),same:samples[1].at(-1),different:samples[2].at(-1)};
  }

  const files=new Map();
  function exportButton(name,title='Baixar CSV ↓') {
    return `<button type="button" class="pc-save" data-pc-save="${name}">${title}</button>`;
  }
  function save(name) {
    const rows=files.get(name);
    if (!rows?.length) return;
    // Mesma proteção de células do leitor, com colunas próprias para os dois anos.
    const sep=';', safe=v=>{
      let text=typeof v==='number'?String(v).replace('.',','):String(v??'');
      if (typeof v!=='number' && /^[\s]*[=+@-]/.test(text)) text="'"+text;
      return '"'+text.replace(/"/g,'""')+'"';
    };
    const text='\uFEFF'+rows.map(row=>row.map(safe).join(sep)).join('\r\n');
    const url=URL.createObjectURL(new Blob([text],{type:'text/csv;charset=utf-8'}));
    const a=document.createElement('a');
    a.href=url;
    a.download=`panorama-${current.cut}-${name}.csv`;
    document.body.append(a);
    a.click();
    a.remove();
    setTimeout(()=>URL.revokeObjectURL(url),1000);
  }

  function table(title,columns,rows) {
    return `<div class="pc-scroll" role="region" aria-label="${esc(title)}" tabindex="0"><table>
      <caption>${esc(title)}</caption><thead><tr>${columns.map(c=>`<th scope="col">${esc(c)}</th>`).join('')}</tr></thead>
      <tbody>${rows.map(([label,...cells])=>`<tr><th scope="row">${esc(label)}</th>${cells.map(c=>
        `<td>${esc(typeof c==='number'?num(c):c)}</td>`).join('')}</tr>`).join('')}</tbody></table></div>`;
  }
  function details(key,title,text,columns,raw,shown=raw) {
    files.set(key,[columns,...raw]);
    const open=document.getElementById(key)?.open;
    return `<details class="pc-details" id="${key}" ${open?'open':''}>
      <summary>${title} · Tabela, método e CSV</summary>
      <p>${text}</p>${exportButton(key)}
      ${table(title,columns,shown)}
      <small>${current.method}</small>
    </details>`;
  }
  function track(label,value,base,tone='') {
    return `<div class="pc-track ${tone}"><span>${label}</span><i aria-hidden="true">
      <b style="width:${100*Math.abs(value/base)}%"></b></i><strong>${delta(value)}</strong></div>`;
  }

  function singleYear(group,year,other) {
    const n=group.provas, collected=group.outra_com_coleta??0;
    if (!n) return `Nenhum par teve chegadas só em ${year}.`;
    const start=`${n===1?'No único par':'Nos '+num(n)+(year===2026?' pares':'')} com chegadas só em ${year}, `;
    if (!collected) return start+`faltou coleta em ${other}.`;
    const missing=n-collected;
    if (!missing) return start+`houve coleta sem chegadas elegíveis em ${other}.`;
    return start+`faltou coleta em ${num(missing)} ${missing===1?'edição':'edições'} de ${other} e `+
      `${collected===2?'duas':num(collected)} ${collected===1?'teve':'tiveram'} coleta sem chegadas elegíveis.`;
  }
  function national({years,groups,all,end}) {
    const [a,b]=years;
    const net=b.all-a.all;
    const labels=['Chegadas nos dois anos','Chegadas em um único ano','Outra edição fora do período','Sem par seguro'];
    const rows=groups.map(([x,y],i)=>[labels[i],x.provas,y.provas,x.chegadas,y.chegadas,y.chegadas-x.chegadas]);
    const unmatched=rows[3][5];
    const isShare=net && unmatched/net>=0 && unmatched/net<=1;
    const tableRows=[...rows,['Total',a.n,b.n,a.all,b.all,net]];
    return {
      label:net>0?'De onde vêm as chegadas a mais?':'De onde vem o saldo nacional?',
      title:net>0?`De onde ${net===1?'vem a':'vêm as'} <em>${changeText(net)}?</em>`:
        net<0?`O que explica ${net===-1?'a':'as'} <em>${changeText(net)}?</em>`:'Por que o <em>saldo nacional foi zero?</em>',
      body:`<div class="pc-grid"><div class="pc-copy">
        <strong class="pc-big">${isShare?share(unmatched,net):delta(unmatched)}</strong>
        <p>${isShare?(net>0?'do aumento registrado':'da queda registrada')+' está no grupo':'é o saldo'} de provas sem correspondência segura entre os anos.</p>
        <p>Esse grupo passou de <b>${num(rows[3][1])} para ${num(rows[3][2])} provas</b> com chegadas. Ele mistura diferenças de cobertura, mudanças de cadastro e possíveis estreias ou saídas do calendário.</p>
      </div><figure class="pc-ledger">
        <figcaption>O saldo de cada grupo <span>2026 menos 2025</span></figcaption>
        ${rows.map(([label,x,y,,,d],i)=>`<div><div>${label}<small>${num(x)} provas em 2025 · ${num(y)} em 2026</small></div>
          <b class="${d<0?'pc-neg':i===3?'pc-gold':''}">${delta(d)}</b></div>`).join('')}
        <div class="pc-total"><span>Saldo nacional</span><b>${delta(net)}</b></div>
      </figure></div>
      <p class="pc-note">${all.n===1?'A única prova comparável representa':'As '+events(all.n)+' comparáveis representam'} ${share(all.n,b.n)} dos eventos com chegadas e ${share(all.b,b.all)} das chegadas de 2026. São, em média, ${ratio(all.b,all.n)} chegadas por prova nesse grupo, ante ${ratio(b.all,b.n)} no conjunto nacional.</p>
      ${details('saldo-nacional','Composição do saldo',
        `Cada linha conta apenas edições com chegadas elegíveis. ${singleYear(groups[1][1],2026,2025)} ${singleYear(groups[1][0],2025,2026)} Outra edição fora do período significa que ao menos uma das datas ficou após ${end}. Sem par seguro significa que o método não encontrou uma correspondência única. Ausência de resultado não confirma cancelamento ou estreia.`,
        ['Grupo','Provas 2025','Provas 2026','Chegadas 2025','Chegadas 2026','Saldo'],tableRows)}`
    };
  }

  function balance({samples,all:v}) {
    const rest=samples[6].at(-1), linked=samples[3].at(-1), complete=samples[5].at(-1);
    const trend=v.change>0 && linked.change>0 && complete.change>0?'A alta também aparece':
      v.change<0 && linked.change<0 && complete.change<0?'A queda também aparece':'Compare a variação';
    const pairCount=n=>n===1?'no único par':'nos '+num(n);
    const restNote=!rest.n?'Há até dez provas na comparação. Não há grupo restante após a exclusão das dez maiores.':
      rest.n===1?`Sem as dez maiores de 2025, a prova restante variou <b>${rate(rest.change)}</b>.`:
      `Sem as dez maiores de 2025, as demais ${events(rest.n)} ${rest.diff>0?'cresceram':rest.diff<0?'recuaram':'variaram'} <b>${pct(Math.abs(rest.change))}</b> em conjunto.`;
    const rows=samples.map(s=>{
      const x=s.at(-1);
      return [s[0],x.n,x.a,x.b,x.diff,x.up,x.down,x.equal,rate(x.change)];
    });
    return {
      label:'Ganhos e perdas nas mesmas provas',
      title:`Nas mesmas provas, <em>${changeText(v.diff)}</em>`,
      body:`<div class="pc-grid"><div class="pc-copy">
        <strong class="pc-big">${rate(v.change)}</strong>
        <p>no total d${compared(v.n)}. Houve alta em ${share(v.up,v.n)} das provas e queda em ${share(v.down,v.n)}. ${v.equal===1?'Uma prova repetiu':!v.equal?'Nenhuma prova repetiu':'Outras '+num(v.equal)+' repetiram'} o total de 2025.</p>
        <p>${restNote}</p>
      </div><figure class="pc-balance">
        <figcaption>Quanto cada grupo somou ou perdeu <span>Chegadas</span></figcaption>
        ${window.VisuaisAnual.balance([[events(v.up)+' em alta',v.gain],[events(v.down)+' em queda',v.loss]],
          v.diff,delta,'Saldo d'+compared(v.n))}
      </figure></div>
      <p class="pc-note">${trend} ${pairCount(linked.n)}${linked.n===1?'':' pares'} com vínculo cadastrado (${rate(linked.change)}) e ${pairCount(complete.n)} com as duas listas marcadas como completas (${rate(complete.change)}).</p>
      ${details('saldo-pares','Comparações entre grupos',
        'O pareamento considera município, UF e tipo da prova. Priorizamos vínculos cadastrados, exceto circuitos. Para os demais, usamos o nome normalizado. Exigimos correspondência única no calendário anual, datas com até 90 dias de diferença sazonal e edições consecutivas quando os dois nomes indicam a edição. As linhas são comparações que podem se sobrepor. A marca de lista completa é cadastral e pode conter erros.',
        ['Grupo','Pares','Chegadas 2025','Chegadas 2026','Saldo','Alta','Queda','Iguais','Variação'],rows)}`
    };
  }

  function distribution({rows,all:v}) {
    const bins=['Menos de 10%','10% a menos de 20%','20% a menos de 50%','50% ou mais'];
    const counts=bins.map((label,i)=>{
      const band=rows.filter(r=>r.diff && [10,20,50].filter(k=>100*Math.abs(r.diff)>=k*r.a).length===i);
      return [label,band.filter(r=>r.diff<0).length,band.filter(r=>r.diff>0).length];
    });
    const max=Math.max(1,...counts.flatMap(row=>row.slice(1)));
    return {
      label:'Quanto variou uma prova típica?',
      title:`A mediana por prova foi de <em>${rate(v.median)}</em>`,
      body:`<div class="pc-grid">
        <div class="pc-copy">
          <p>Na mediana, cada prova tem o mesmo peso. Metade das variações ficou entre <b>${rate(v.q1)}</b> e <b>${rate(v.q3)}</b>.</p>
          <p>Em ${events(counts[3][2])}, as chegadas aumentaram pelo menos 50%. Em ${num(counts[3][1])}, caíram pela metade ou mais.</p>
          <p class="pc-note">Uma prova pequena pode dobrar com poucas chegadas a mais. A variação do total, de ${rate(v.change)}, dá mais peso aos grandes eventos.</p>
        </div>
        <figure class="pc-ladder">
          <figcaption>Quantas provas variaram em cada faixa?</figcaption>
          <div class="pc-band pc-key"><b>Queda</b><span>Variação</span><b>Alta</b></div>
          ${counts.map(([label,down,up])=>`<div class="pc-band">
            <div><b>${down}</b><i aria-hidden="true"><u style="width:${100*down/max}%"></u></i></div>
            <span>${label}</span>
            <div><i aria-hidden="true"><u style="width:${100*up/max}%"></u></i><b>${up}</b></div></div>`).join('')}
          <p>${events(v.equal)} sem variação ${v.equal===1?'fica':'ficam'} fora das barras.</p>
        </figure></div>
      ${details('variacao-por-prova','Distribuição das variações',
        'Calculamos a variação percentual sobre o total de 2025 de cada prova. A mediana divide as provas ao meio. Os limites da metade central são os percentis 25 e 75 por interpolação linear inclusiva. Os intervalos de queda e alta usam o tamanho da variação antes do arredondamento.',
        ['Magnitude da variação','Queda','Alta','Sem mudança'],[...counts.map(row=>[...row,0]),['Sem mudança',0,0,v.equal]])}`
    };
  }

  function distances({all:v,same,different,rows}) {
    const commonA=total(rows,'commonA'),commonB=total(rows,'commonB');
    const aloneA=v.a-commonA,aloneB=v.b-commonB;
    const shared=rows.filter(r=>r.commonA).length;
    const commonDiff=commonB-commonA, exclusiveDiff=aloneB-aloneA;
    const partition=(a,b)=>a+b!==0 && a*b>=0;
    const compatible=partition(same.diff,different.diff) && partition(commonDiff,exclusiveDiff);
    const compare=(a,b,la,lb)=>{
      if (!partition(a,b)) {
        // Contribuições de sinais opostos não formam um gráfico de partes do todo.
        const peak=Math.max(Math.abs(a),Math.abs(b),1);
        return track(la,a,peak,a<0?'pc-minus':'')+track(lb,b,peak,b<0?'pc-minus':'');
      }
      return `<div class="pc-stack">
        <div><b>${share(a,a+b)}</b><b>${share(b,a+b)}</b></div>
        <i aria-hidden="true" style="--divide:${100*a/(a+b)}%"></i>
        <div><span>${la} · ${delta(a)}</span><span>${lb} · ${delta(b)}</span></div>
      </div>`;
    };
    const variation=g=>g.change>0?'cresceram '+pct(g.change):g.change<0?'recuaram '+pct(-g.change):'mantiveram o volume';
    const first=same.n>1 && different.n>1?
      `Em <b>${events(same.n)}</b>, as distâncias com chegadas foram as mesmas. Juntas, elas ${variation(same)}. As outras <b>${num(different.n)}</b> ${variation(different)}${partition(same.diff,different.diff)?' e responderam por '+share(different.diff,v.diff)+' do saldo':', com saldo de '+delta(different.diff)+' chegadas'}.`:
      `Provas com as mesmas distâncias observadas, <b>${num(same.n)}</b>. Com distâncias diferentes, <b>${num(different.n)}</b>.`;
    const second=same.n>1 && different.n>1 && shared-same.n>1 && commonDiff>0 && commonDiff<=v.diff && commonDiff>same.diff?
      `Das ${num(different.n)}, <b>${events(shared-same.n)}</b> tiveram ao menos uma distância em comum. Nessas distâncias, houve <b>${changeText(commonDiff-same.diff)}</b>. Somando as ${events(same.n)} restantes, as distâncias em comum explicam ${num(commonDiff)} das ${num(v.diff)} chegadas adicionais.`:
      `Nos pares com conjuntos diferentes, <b>${events(shared-same.n)}</b> ${shared-same.n===1?'teve':'tiveram'} alguma quilometragem em comum, com saldo de <b>${delta(commonDiff-same.diff)}</b> nessas distâncias. Considerando todos os pares, o saldo em distâncias comuns foi de ${delta(commonDiff)}.`;
    return {
      label:'O papel das distâncias',
      title:`O que mudou nas <em>distâncias de cada prova?</em>`,
      body:`<div class="pc-grid pc-dist">
        <div class="pc-copy"><p>${first}</p><p>${second}</p>
        </div>
        <figure>
          <figcaption>${compatible && Math.abs(v.diff)>1?'Como se dividem as '+changeText(v.diff):'Duas leituras do saldo de chegadas'}</figcaption>
          <h3>Por conjunto de distâncias da prova</h3>
          ${compare(same.diff,different.diff,'Mesmo conjunto','Conjunto diferente')}
          <h3>Por distância dentro de cada prova</h3>
          ${compare(commonDiff,exclusiveDiff,'Nos dois anos','Em um ano só')}
        </figure></div>
        <p class="pc-note">${compatible?'Cada barra distribui o mesmo saldo.':'As duas leituras têm o mesmo saldo. As barras separadas mostram as contribuições sem dividir pelo saldo líquido.'} A primeira classifica provas inteiras. A segunda compara quilometragens exatas em cada par. Um registro de 21 km em 2025 e 21,1 km em 2026 já conta como diferença, mesmo que o trajeto tenha sido mantido.</p>
        ${details('distancias-pares','Chegadas por conjunto e distância',
          `Há ${num(shared)} ${shared===1?'par':'pares'} com pelo menos uma quilometragem em comum e ${num(v.n-shared)} sem nenhuma. Consideramos distâncias positivas com chegadas. A presença em um só ano pode refletir mudanças no registro, na oferta ou na coleta. Não identifica por si só um novo percurso. A base distingue rua e trilha por evento, sem separar modalidades individuais dentro da mesma quilometragem.`,
          ['Grupo','Comuns 2025','Comuns 2026','Saldo comum','Só em 2025','Só em 2026','Saldo exclusivo','Saldo total'],
          [[same.n+' com o mesmo conjunto',same.a,same.b,same.diff,0,0,0,same.diff],
           [different.n+' com conjunto diferente',commonA-same.a,commonB-same.b,commonB-commonA-same.diff,aloneA,aloneB,aloneB-aloneA,different.diff],
           ['Total',commonA,commonB,commonB-commonA,aloneA,aloneB,aloneB-aloneA,v.diff]])}`
    };
  }

  // O porte da comparação acompanha a prova de 2025. O retrato nacional é
  // independente em cada ano. As duas leituras usam os limites do Calendário.
  const sizes=['1–99','100–499','500–999','1.000–4.999','5.000+'];
  const limits=[1,100,500,1000,5000];
  const sizeOf=n=>limits.filter(start=>n>=start).length-1;
  const numericRate=n=>Number.isFinite(n)?Number(n.toFixed(6)):null;
  const sizeName=i=>i===4?'5 mil ou mais':sizes[i].replace('–',' a ');
  function leader(values) {
    const best=Math.max(...values);
    return {index:values.indexOf(best),best,tied:values.filter(n=>n===best).length>1};
  }
  function sizeModel(source,{rows,years}) {
    if (!Array.isArray(source) || source.length!==sizes.length ||
        !source.every((s,i)=>s?.minimo===limits[i] && Array.isArray(s.anos) && s.anos.length===2 &&
          s.anos.every(y=>valid(y?.provas) && valid(y.chegadas) &&
            (!y.provas ? y.chegadas===0 : y.chegadas>=y.provas*s.minimo &&
              y.chegadas<=y.provas*((limits[i+1]||Infinity)-1))))) return;
    if (years.some((year,i)=>total(source.map(s=>s.anos[i]),'provas')!==year.n ||
          total(source.map(s=>s.anos[i]),'chegadas')!==year.all)) return;
    const list=sizes.map((label,i)=>{
      const group=rows.filter(r=>r.start===i);
      const identical=group.filter(r=>r.same);
      const average=rows.filter(r=>sizeOf((r.a+r.b)/2)===i);
      const [a,b]=source[i].anos;
      const diff=b.chegadas-a.chegadas;
      const cells=sizes.map((_,j)=>group.filter(r=>r.end===j).length);
      return {label,a,b,diff,change:percent(diff,a.chegadas),base:summary(group),cells,
        same:summary(identical),average:summary(average)};
    });
    if (list.some((s,i)=>{
      const end=rows.filter(r=>r.end===i);
      return s.base.n>s.a.provas || s.base.a>s.a.chegadas || end.length>s.b.provas || total(end,'b')>s.b.chegadas;
    })) return;
    return list;
  }

  function sizeChart(groups,paired) {
    const values=groups.map(g=>paired?g.base:g);
    const peak=Math.max(1,...values.map(v=>Math.abs(v.diff)));
    const axis=paired || values.some(v=>v.diff<0);
    const left=paired?'Porte em 2025':'Porte em cada ano';
    return `<figure class="pc-sizes">
      <figcaption>Saldo de chegadas <span>${paired?events(total(values,'n'))+' comparáveis':'Base nacional'} · 2026 menos 2025</span></figcaption>
      <div class="pc-sz-key"><span>${left}</span><span>Saldo</span><span>Variação</span></div>
      ${groups.map(({label,a,b},i)=>{
        const v=values[i];
        const name=paired && v.n?`<a href="#panorama-7" data-pc-start="${i}" aria-label="Ver as ${v.n} provas com ${label} chegadas em 2025">${label} ↗</a>`:label;
        return `<div class="pc-sz-row ${v.diff<0?'pc-sz-drop':''}">
          <div>${name}<small>${paired?num(v.n):num(a.provas)+' → '+num(b.provas)} provas</small></div>
          <i aria-hidden="true" class="${axis?'pc-sz-axis':''}"><b style="width:${(axis?50:100)*Math.abs(v.diff)/peak}%"></b></i>
          <strong>${delta(v.diff)}</strong><span>${rate(v.change)}</span>
        </div>`;
      }).join('')}
    </figure>`;
  }

  function nationalSizes({sizes:g,years:[x,y]}) {
    const net=y.all-x.all;
    const direction=net<0?-1:1;
    const biggest=leader(g.map(s=>direction*s.diff));
    const more=leader(g.map(s=>s.b.provas-s.a.provas));
    const main=g[biggest.index],small=g[more.index];
    const isShare=net && main.diff/net<=1;
    const volumeNote=isShare?
      `das chegadas ${net>0?'adicionais':'a menos'} vieram de provas com <b>${sizeName(biggest.index)} chegadas</b>. Essa faixa somou ${changeText(main.diff)}.`:
      `é o saldo das provas com <b>${sizeName(biggest.index)} chegadas</b>. O saldo nacional foi de ${delta(net)}.`;
    const byEvents=more.best>0?'teve o maior aumento':more.best===0?'manteve o volume':'teve a menor queda';
    const columns=['Porte no ano','Provas 2025','Provas 2026','Saldo de provas','Chegadas 2025','Chegadas 2026','Saldo de chegadas','Variação (%)','Parcela do saldo (%)'];
    const data=g.map(({label,a,b,diff,change})=>[label,a.provas,b.provas,b.provas-a.provas,a.chegadas,b.chegadas,diff,numericRate(change),numericRate(percent(diff,net))]);
    data.push(['Total',x.n,y.n,y.n-x.n,x.all,y.all,net,numericRate(percent(net,x.all)),net?100:null]);
    return {
      label:'Crescimento por porte no Brasil',
      title:net===0?'Como o saldo se distribui <em>entre os portes?</em>':
        `Qual porte mais contribuiu <em>para a ${net>0?'alta':'queda'} nacional?</em>`,
      body:`<div class="pc-grid"><div class="pc-copy">
        <strong class="pc-big">${isShare?share(main.diff,net):delta(main.diff)}</strong>
        <p>${volumeNote}${biggest.tied?' Há empate entre as faixas.':''}</p>
        <p>Em número de provas, a faixa de <b>${sizeName(more.index)}</b> ${byEvents}${more.tied?', em empate com outra faixa':''}. Passou de ${num(small.a.provas)} para ${num(small.b.provas)}, uma diferença de ${events(Math.abs(more.best))}.</p>
      </div>${sizeChart(g,false)}</div>
      <p class="pc-note">Cada prova entra na faixa de chegadas do próprio ano. Os totais refletem também mudanças de faixa e de cobertura. O Panorama inclui todas as modalidades da base nacional. O <a href="#porte">Calendário</a> considera apenas provas de rua elegíveis ao ranking.</p>
      ${details('porte-nacional','Provas e chegadas por porte no Brasil',
        'Somamos as chegadas de todas as distâncias de cada edição. As faixas incluem os dois limites e 5.000+ começa em 5.000. A variação usa as chegadas de 2025 como base. A parcela indica quanto cada faixa representa '+(net>0?'das '+num(net)+' chegadas adicionais':net<0?'das '+num(-net)+' chegadas a menos':'do saldo nacional. Com saldo zero, a parcela fica sem valor')+'. Mudanças no número de provas observadas podem refletir diferenças de coleta.',
        columns,data,data.map(r=>[...r.slice(0,7),rate(r[7]),pct(r[8],1)]))}`
    };
  }

  function pairedSizes({sizes:g,all,same,rows}) {
    const [,small,,,top]=g.map(s=>s.base);
    const biggest=leader(g.map(s=>s.base.n?s.base.diff:-Infinity));
    const highest=leader(g.map(s=>s.base.change??-Infinity));
    const mid=all.n && g[biggest.index].base, fast=all.n && g[highest.index].base;
    const direction=biggest.best>0?'em ganho absoluto':'com o maior saldo';
    const pace=highest.best>0?'A maior alta percentual':highest.best===0?'A maior variação percentual':'A menor queda percentual';
    const countRoad=rows.filter(r=>r.tipo==='rua').length;
    const countTrail=rows.filter(r=>['trail','trilha'].includes(r.tipo)).length;
    const others=all.n-countRoad-countTrail;
    const head=mid?`As ${events(mid.n)} com <b>${sizeName(biggest.index)} chegadas em 2025</b> lideraram ${direction} (${delta(mid.diff)})${biggest.tied?', em empate com outra faixa':''}. ${mid.diff>0 && mid.down?'Mesmo assim, ':''}${mid.down} encolheram e a mediana foi de ${rate(mid.median)}.`:'Não há pares neste período.';
    const relative=fast?`${pace} veio de ${fast.n<20?'apenas ':''}${events(fast.n)} com ${highest.index===0?'menos de 100':sizeName(highest.index)} chegadas${highest.tied?', em empate com outra faixa':''}.`:'';
    const largest=top.diff?`Juntas, as ${num(top.n)} ${top.diff<0?'perderam':'ganharam'} ${num(Math.abs(top.diff))} chegadas.`:'O saldo foi zero.';
    const checksNote=`Um ano inicial atípico pode acentuar a alta das menores e a queda das maiores. Se classificarmos as ${num(all.n)} pela média de chegadas dos dois anos, a faixa de 5 mil ou mais passa a ter ${events(g[4].average.n)}${g[4].average.n?' e varia '+rate(g[4].average.change):''}. Outra verificação mantém o porte de 2025 e considera só as ${events(same.n)} com as mesmas distâncias observadas. ${g[4].same.n?'Nela, as '+num(g[4].same.n)+' maiores variam '+rate(g[4].same.change)+'.':'Nela, não há provas com 5 mil chegadas ou mais.'} São dois recortes alternativos${same.n?' e há provas em comum':''}.`;
    const data=[...g.map(s=>[s.label,s.base]),['Total',all]].map(([label,v],i)=>[
      label,v.n,v.a,v.b,v.diff,numericRate(v.change),numericRate(v.median),v.up,v.down,v.equal,
      numericRate(percent(v.up,v.n)),numericRate(percent(v.n,g[i]?.a.provas??total(g.map(s=>s.a),'provas')))]);
    const checks=g.flatMap(s=>[['Mesmas distâncias',s.same],['Porte médio',s.average]].map(([label,v])=>
      [label,s.label,v.n,v.a,v.b,v.diff,numericRate(v.change),numericRate(v.median)]));
    return {
      label:`Crescimento por porte nas ${events(all.n)}`,
      title:biggest.best>0?'Entre as mesmas provas, <em>quem mais cresceu?</em>':'Entre as mesmas provas, <em>como variou cada porte?</em>',
      body:`<div class="pc-grid"><div class="pc-copy">
        <p>${head}</p>
        <p>Na faixa de <b>100 a 499</b>, ${small.n?`${small.up} das ${events(small.n)} cresceram (${share(small.up,small.n)}). A mediana foi de ${rate(small.median)}.`:'não há provas comparáveis.'}</p>
        <p>${top.n?`Das ${num(top.n)} com <b>5 mil ou mais</b>, ${num(top.down)} recuaram. ${largest}`:'Nenhum par tinha 5 mil chegadas ou mais em 2025.'}</p>
      </div>${sizeChart(g,true)}</div>
      <p class="pc-note">Fixamos o porte de 2025 e acompanhamos cada grupo em 2026. ${relative} Selecione uma faixa para consultar as provas, substituindo os filtros da consulta.</p>
      ${details('porte-pares','Resultados por porte de 2025',
        `As ${events(all.n)} incluem ${num(countRoad)} de rua e ${num(countTrail)} de trilha${others?', além de '+num(others)+' de outros tipos':''}. A variação compara os totais. A mediana dá o mesmo peso a cada prova. A cobertura mostra a proporção das provas nacionais de 2025 daquela faixa que conseguimos comparar. Isso ajuda a avaliar a representatividade de cada grupo.`,
        ['Porte inicial','Pares','Chegadas 2025','Chegadas 2026','Saldo','Variação (%)','Mediana (%)','Alta','Queda','Iguais','Em alta (%)','Cobertura 2025 (%)'],data,
        data.map(r=>[...r.slice(0,5),rate(r[5]),rate(r[6]),...r.slice(7,10),pct(r[10],1),pct(r[11],1)]))}
      ${details('porte-controles','Quanto o critério de porte muda a leitura?',
        checksNote,
        ['Critério','Faixa','Pares','Chegadas 2025','Chegadas 2026','Saldo','Variação (%)','Mediana (%)'],checks,
        checks.map(r=>[...r.slice(0,6),rate(r[6]),rate(r[7])]))}`
    };
  }
  function movement({sizes:g,rows,all}) {
    const up=rows.filter(r=>r.end>r.start).length;
    const staying=summary(rows.filter(r=>r.end===r.start));
    const down=all.n-up-staying.n;
    const last=g.length-1;
    const leaving=summary(rows.filter(r=>r.start===last && r.end<last));
    const kept=summary(rows.filter(r=>r.start===last && r.end===last));
    const entries=rows.filter(r=>r.start<last && r.end===last).length;
    const keptNote=!kept.n?'':` As ${num(kept.n)} que ficaram ${kept.diff?(kept.diff>0?'ganharam':'perderam')+' '+num(Math.abs(kept.diff))+' chegadas':'mantiveram o volume em conjunto'}.`;
    const explanation=kept.diff>=0 && g[last].base.diff<0?', o que explica o saldo negativo do grupo inicial':'';
    const leftNote=!leaving.n?'':` As ${num(leaving.n)} que desceram perderam ${num(-leaving.diff)}${explanation}.`;
    const data=g.map(s=>[s.label,...s.cells,s.base.n]);
    data.push(['Total',...sizes.map((_,j)=>g.reduce((n,s)=>n+s.cells[j],0)),all.n]);
    const cell=(n,i,j)=>{
      if (!n) return '<td>0</td>';
      const desc=`Ver ${n} provas com ${sizes[i]} chegadas em 2025 e ${sizes[j]} em 2026`;
      return `<td><a href="#panorama-7" data-pc-start="${i}" data-pc-end="${j}" class="pc-to-${i===j?'same':i<j?'up':'down'}" aria-label="${desc}" title="${desc}">${n}</a></td>`;
    };
    return {
      label:'Mudanças de porte de 2025 para 2026',
      title:`<em>${events(up+down)}</em> ${up+down===1?'mudou':'mudaram'} de faixa`,
      body:`<div class="pc-grid"><div class="pc-copy">
        <p><b>${events(up)} ${up===1?'subiu':'subiram'}</b> de faixa e <b class="pc-neg">${num(down)} ${down===1?'desceu':'desceram'}</b>. ${staying.n?`Das ${num(staying.n)} que mantiveram o porte, ${num(staying.up)} cresceram, ${num(staying.down)} recuaram e ${staying.equal && staying.equal<staying.n/10?'só ':''}${num(staying.equal)} repetiram o total.`:'Nenhuma prova manteve o porte.'}</p>
        <p>Entre as ${num(all.n)}, o grupo com <b>5 mil ou mais</b> passou de ${num(g[last].base.n)} para ${events(kept.n+entries)}. Foram ${num(leaving.n)} saídas e ${num(entries)} entradas.${keptNote}${leftNote}</p>
      </div><figure class="pc-matrix">
        <figcaption>Para qual faixa foram? <span>Número de provas</span></figcaption>
        <table aria-label="Mudanças de porte por número de chegadas. Linhas de 2025 e colunas de 2026.">
          <thead><tr><th scope="col">2025 ↓</th><th colspan="5" scope="colgroup">Chegadas em 2026 →</th></tr>
          <tr><td></td>${sizes.map(s=>`<th scope="col">${s.replace('–','–<wbr>')}</th>`).join('')}</tr></thead>
          <tbody>${g.map(({label,cells},i)=>`<tr><th scope="row">${label.replace('–','–<wbr>')}</th>${cells.map((n,j)=>cell(n,i,j)).join('')}</tr>`).join('')}</tbody>
        </table>
        <div class="pc-matrix-key"><span class="pc-to-up">Subiram</span><span class="pc-to-same">Mantiveram</span><span class="pc-to-down">Desceram</span></div>
      </figure></div>
      <p class="pc-note">Leia cada linha da esquerda para a direita. ${g[1].base.n?`Das ${events(g[1].base.n)} com 100 a 499 chegadas em 2025, ${num(g[1].cells[2])} passaram a ter entre 500 e 999 em 2026.`:'As células fora da diagonal indicam mudanças de porte.'} Selecione um número para ver as provas desse grupo e substituir os filtros da consulta.</p>
      ${details('porte-transicoes',`Mudanças de faixa nas ${events(all.n)}`,
        'As linhas mostram o porte de 2025 e as colunas, o de 2026. Cada prova aparece uma vez. A diagonal reúne quem permaneceu na faixa. Na base nacional, o número de provas com 5 mil chegadas ou mais passou de '+num(g[last].a.provas)+' para '+num(g[last].b.provas)+'. Aqui acompanhamos apenas as '+events(all.n)+' comparáveis. Uma única chegada a mais ou a menos já pode mudar a classificação de uma prova próxima ao limite.',
        ['2025 / 2026',...sizes,'Total'],data)}`
    };
  }


  const pageSize=8;
  const view={search:'',uf:'',start:'',end:'',sample:'0',trend:'',order:'size',page:0};
  const sorts={size:(r,s)=>s.b-r.b,gain:(r,s)=>s.diff-r.diff,loss:(r,s)=>r.diff-s.diff,
    high:(r,s)=>s.change-r.change,low:(r,s)=>r.change-s.change,name:(r,s)=>r.nomes[1].localeCompare(s.nomes[1],'pt-BR')};
  const chosen=(value,current)=>String(value)===current?' selected':'';
  function select(key,label,choices) {
    return `<label>${label}<select data-pc="${key}">${choices.map(([k,v])=>
      `<option value="${esc(k)}"${chosen(k,view[key])}>${esc(v)}</option>`).join('')}</select></label>`;
  }
  let current,filtered;
  const kmName = key=>String(key).replace('.',',')+' km';
  function results() {
    const tokens=fold(view.search).trim().split(/\s+/);
    filtered=current.samples[Number(view.sample)][1].filter(r=>
      (!view.uf || r.uf===view.uf) && (!view.trend || String(Math.sign(r.diff))===view.trend) &&
      (!view.start || String(r.start)===view.start) && (!view.end || String(r.end)===view.end) &&
      tokens.every(token=>r.search.includes(token))).sort(sorts[view.order]);
    const pages=Math.ceil(filtered.length/pageSize);
    view.page=Math.max(0,Math.min(view.page,pages-1));
    const first=view.page*pageSize;
    if (!filtered.length) return '<p class="pc-zero" role="status">Nenhuma prova corresponde aos filtros. Tente outra busca ou limpe os filtros.</p>';
    const g=summary(filtered);
    const entries=filtered.slice(first,first+pageSize);
    return `<div class="pc-summary" role="status">
      <b>${g.n} ${g.n===1?'prova':'provas'}</b>
      <span>${num(g.a)} → ${num(g.b)} chegadas</span>
      <span>Total <b>${rate(g.change)}</b></span>
      <span>Mediana <b>${rate(g.median)}</b></span>
    </div><div class="pc-row pc-head" aria-hidden="true"><span>Prova e sede</span><span>2025</span><span>2026</span><span>Saldo</span><span>Variação</span></div>
    ${entries.map(r=>`<details class="pc-event">
      <summary class="pc-row">
        <span class="pc-name">${esc(r.nomes[1])}<small>${esc(r.cidade)} · ${esc(r.uf)} · ${esc(labelType(r.tipo))}</small></span>
        <span><small>2025</small>${num(r.a)}</span>
        <span><small>2026</small>${num(r.b)}</span>
        <span><small>Saldo</small>${delta(r.diff)}</span>
        <span class="${r.diff<0?'pc-neg':r.diff>0?'pc-gold':''}"><small>Variação</small>${rate(r.change)}</span>
      </summary><div class="pc-event-info">
        <p><b>Em 2025</b> · ${esc(r.nomes[0])}</p>
        <p>${r.vinculo?'Vínculo cadastrado':'Correspondência pelo nome normalizado'} · ${r.same?'Mesmas distâncias observadas':'Conjunto de distâncias diferente'}${r.completas?'':' · Há uma lista marcada como incompleta'}</p>
        ${table('Chegadas por distância',['Distância','2025','2026','Saldo'],r.km.map(([km,x,y])=>[kmName(km),x||'—',y||'—',delta(y-x)]))}
        <small>O traço indica que não há chegada registrada naquela distância e ano.</small>
      </div></details>`).join('')}
    <div class="pc-turn">
      <button type="button" data-pc-move="-1" ${view.page?'':'disabled'}>← Anterior</button>
      <span>Página ${view.page+1} de ${pages}</span>
      <button type="button" data-pc-move="1" ${view.page+1<pages?'':'disabled'}>Próxima →</button></div>`;
  }

  function explore(m) {
    const ufs=[...new Set(m.rows.map(r=>r.uf))].sort();
    const bands=[['','Todos'],...sizes.map((s,i)=>[i,s])];
    const list=results();
    return {
      label:`Consultar as ${events(m.all.n)}`,
      title:'Compare <em>prova a prova</em>',
      body:`<p class="pc-intro">Consulte as ${events(m.all.n)} com chegadas nos dois anos. Abra uma prova para comparar as distâncias. Os totais, a mediana e os arquivos CSV acompanham os filtros.</p>
      <div class="pc-filters${m.sizes?' pc-filters-size':''}">
        <label>Prova ou cidade<input type="search" autocomplete="off" data-pc="search" placeholder="Buscar por nome" value="${esc(view.search)}"></label>
        ${select('uf','UF',[['','Todas'],...ufs.map(uf=>[uf,uf])])}
        ${select('sample','Grupo',m.samples.map(([label,rows],i)=>[i,label+' ('+rows.length+')']))}
        ${select('trend','Resultado',[['','Todos'],['1','Alta'],['-1','Queda'],['0','Sem mudança']])}
        ${m.sizes?select('start','Porte em 2025',bands)+select('end','Porte em 2026',bands):''}
        ${select('order','Ordenar por',[['size','Mais chegadas em 2026'],['gain','Maior ganho em chegadas'],['loss','Maior perda em chegadas'],['high','Maior alta em %'],['low','Maior queda em %'],['name','Nome da prova']])}
      </div>
      <div class="pc-actions"><button type="button" data-pc-reset>Limpar filtros</button>
        ${exportButton('provas','CSV por prova ↓')+exportButton('percursos','CSV por distância ↓')}</div>
      <div class="pc-results" tabindex="-1" role="region" aria-label="Provas encontradas">${list}</div>
      <p class="pc-note">De 1º de janeiro a ${m.end} de cada ano, pela data de encerramento. São chegadas, e uma pessoa pode aparecer em mais de uma prova. As listas podem ter cobertura diferente entre as edições.</p>`
    };
  }

  function downloadPairs(key) {
    const cols=['ID 2025','ID 2026','Prova 2025','Prova 2026','Município','UF','Tipo','Método','Mesmas distâncias','Listas completas'];
    const rows=[cols.concat(key==='provas'?['Chegadas 2025','Chegadas 2026','Saldo','Variação (%)']:['Km','Chegadas 2025','Chegadas 2026','Saldo','Presença'])];
    for (const r of filtered) {
      const info=[...r.ids,...r.nomes,r.cidade,r.uf,r.tipo,r.vinculo?'Vínculo':'Nome normalizado',r.same?'Sim':'Não',r.completas?'Sim':'Não'];
      if (key==='provas') rows.push([...info,r.a,r.b,r.diff,Number(r.change.toFixed(6))]);
      else for (const [km,x,y] of r.km) rows.push([...info,Number(km),x,y,y-x,x&&y?'Ambos':x?'Só em 2025':'Só em 2026']);
    }
    files.set(key,rows);
    save(key);
    files.delete(key);
  }

  function refresh(move) {
    const list=root.querySelector('.pc-results');
    list.innerHTML=results();
    for (const b of root.querySelectorAll('.pc-actions .pc-save')) b.disabled=!filtered.length;
    if (move) {
      list.focus({preventScroll:true});
      list.scrollIntoView({block:'start',behavior:'instant'});
    }
  }
  function resetFilters(start='',end='') {
    for (const input of root.querySelectorAll('[data-pc]')) {
      const key=input.dataset.pc;
      if (key==='start') input.value=start;
      else if (key==='end') input.value=end;
      else if (input.tagName==='SELECT') input.selectedIndex=0;
      else input.value='';
      view[key]=input.value;
    }
    view.page=0;
    refresh(false);
  }
  root.addEventListener('input',event=>{
    const key=event.target.dataset.pc;
    if (!key) return;
    view[key]=event.target.value;
    view.page=0;
    refresh(false);
  });
  root.addEventListener('click',event=>{
    const link=event.target.closest('a[data-pc-start]');
    if (link && !event.ctrlKey && !event.metaKey && !event.altKey && !event.shiftKey) {
      resetFilters(link.dataset.pcStart,link.dataset.pcEnd);
      return;
    }
    const button=event.target.closest('.pc991 button');
    if (!button) return;
    const file=button.dataset.pcSave;
    if (file) {
      if (file==='provas' || file==='percursos') downloadPairs(file);
      else save(file);
    } else if (button.hasAttribute('data-pc-reset')) {
      resetFilters();
    } else if (button.dataset.pcMove) {
      view.page+=Number(button.dataset.pcMove);
      refresh(true);
    }
  });

  window.CrescimentoAnual = {
    render(fragment,helpers) {
      const after=fragment.getElementById('panorama-2');
      const m=model(helpers.data);
      if (!after || !m) return;
      current=m;
      files.clear();
      const template=document.createElement('template');
      m.sizes=sizeModel(helpers.data.panorama_crescimento.portes,m);
      // Preservar os links publicados, em especial o da consulta individual.
      const pages=[[3,national(m)],[4,balance(m)],[5,distribution(m)],[6,distances(m)]];
      if (m.sizes) pages.push([8,nationalSizes(m)],[9,pairedSizes(m)],[10,movement(m)]);
      else view.start=view.end='';
      pages.push([7,explore(m)]);
      template.innerHTML=pages.map(([id,p])=>helpers.section('panorama-'+id,'01',p.title,'',p.body)).join('');
      Array.from(template.content.children).forEach((s,i)=>{
        s.classList.add('pc991');
        s.dataset.label=pages[i][1].label;
      });
      for (const b of template.content.querySelectorAll('.pc-actions .pc-save')) b.disabled=!filtered.length;
      after.before(template.content);
    }
  };
})();
