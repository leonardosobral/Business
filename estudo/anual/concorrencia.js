(function () {
  'use strict';
  // A unidade é a prova. O dia é sempre o encerramento cadastrado.
  const main = document.getElementById('content');
  const months = ['Janeiro','Fevereiro','Março','Abril','Maio','Junho','Julho','Agosto','Setembro','Outubro','Novembro','Dezembro'];
  const weekdays = ['Domingo','Segunda','Terça','Quarta','Quinta','Sexta','Sábado'];
  const years = [['2026','2026'],['2025','2025']];
  const allMonths = months.map((name,i)=>[String(i+1),name]);
  const date = iso=>iso.slice(-2)+'/'+iso.slice(5,7);
  const month = iso=>Number(iso.slice(5,7));
  const day = 86400000;
  const number = new Intl.NumberFormat('pt-BR');
  const num = n=>number.format(n);
  const signed = n=>(n>0?'+':n<0?'−':'')+num(Math.abs(n));
  const pct = (n,total)=>total?window.EstudoData.format(100*n/total,'percentual',1):'—';
  const races = n=>num(n)+(n===1?' prova':' provas');
  const states = {
    6:{ano:'2026',uf:'',ordem:'total'},
    7:{ano:'2026',uf:'',cidade:'',mes:'',raio:'50',base:'todas',tipo:'local',pagina:0},
    8:{uf:'',mes:''}
  };
  const files = new Map();
  let eventos,pares,ufs,corte,esc,csv,period,places;

  function select(state,key,label,items,disabled=false) {
    return `<label>${label}<select data-cc="${key}" ${disabled?'disabled':''}>${items.map(([id,name])=>
      `<option value="${esc(id)}" ${state[key]===id?'selected':''}>${esc(name)}</option>`).join('')}</select></label>`;
  }
  function location(state) {
    return (state.ano?select(state,'ano','Ano',years):'') + select(state,'uf','UF',[['','Brasil'],...ufs.map(uf=>[uf,uf])]);
  }
  function download(key,label,getRows) {
    files.set(key,getRows);
    return `<button type="button" class="pc-save" data-cc-save="${key}">${label} ↓</button>`;
  }
  function table(caption,head,rows) {
    return `<div tabindex="0" role="region" aria-label="${esc(caption)}" class="pc-scroll"><table>
      <caption>${esc(caption)}</caption><thead><tr>${head.map(v=>`<th scope="col">${esc(v)}</th>`).join('')}</tr></thead>
      <tbody>${rows.map(r=>`<tr><th scope="row">${esc(r[0])}</th>${r.slice(1).map(v=>`<td>${esc(typeof v==='number'?num(v):v)}</td>`).join('')}</tr>`).join('')}</tbody>
      </table></div>`;
  }
  function more(id,label,body) {
    return `<details class="pc-details" id="cc-${id}" ${document.getElementById('cc-'+id)?.open?'open':''}>
      <summary>${label}</summary>${body}</details>`;
  }
  function blanks() {
    return {total:0,com:0,n:0};
  }
  function tally(entry,e) {
    entry.total++;
    entry.com+=Number(e.n>0);
    entry.n+=e.n;
  }
  function holidays(ano) {
    // Datas dos calendários federais do MGI. Pontos facultativos ficam de fora.
    return ['01-01',ano==='2025'?'04-18':'04-03','04-21','05-01','09-07','10-12','11-02','11-15','11-20','12-25']
      .map(key=>ano+'-'+key).filter(iso=>iso.slice(5)<=corte.slice(5));
  }

  function weekends(state) {
    const {ano,uf,ordem} = state;
    const events = eventos.filter(e=>e.ano===Number(ano) && (!uf || uf===e.uf));
    const dates = new Map(),days = weekdays.map(blanks),monthly = months.map(blanks);
    const start = Date.parse(ano+'-01-01'),end = Date.parse(ano+corte.slice(4));
    const calendar = [];
    for (let t=start;t<=end;t+=day) {
      const when = new Date(t),dow = when.getUTCDay(),iso = when.toISOString().slice(0,10);
      const entry = {...blanks(),iso,dow};
      dates.set(iso,entry);
      if (dow===6 || dow===0) {
        if (dow===6 || !calendar.length) calendar.push([]);
        calendar.at(-1).push(entry);
      }
    }
    for (const e of events) {
      const entry = dates.get(e.data);
      tally(entry,e);
      tally(days[entry.dow],e);
      tally(monthly[month(e.data)-1],e);
    }
    const feriados = holidays(ano).map(key=>dates.get(key));
    const weeks = calendar.map(parts=>({
      parts,label:parts.map(p=>date(p.iso)).join(' e ')+(parts.length===1?'*':''),
      total:parts.reduce((a,p)=>a+p.total,0),com:parts.reduce((a,p)=>a+p.com,0),n:parts.reduce((a,p)=>a+p.n,0)
    }));
    const ranked = weeks.filter(w=>w.parts.length===2 && w[ordem]>0).sort((a,b)=>b[ordem]-a[ordem]);
    const top = ranked[0],other = ordem==='total'?'com':'total';
    const tied = top && ranked[1]?.[ordem]===top[ordem];
    const h = feriados.reduce((n,f)=>n+f.total,0);
    const label = ordem==='total'?'cadastradas':'com chegadas';
    const quantity = ordem==='total'?'Cadastradas':'Com chegadas';
    const peak = top?`<strong>${num(top[ordem])}</strong><p>${top[ordem]===1?'prova':'provas'} ${label} em <b>${top.label}</b>. ${tied?'Houve empate no primeiro lugar.':''}</p>
      <p class="cal-sub">${ordem==='total'?`Há chegadas registradas em ${races(top.com)} desse grupo.`:`São ${races(top.total)} no cadastro desse fim de semana.`}
      ${events.length?`Sábados e domingos concentram ${pct(days[6].total+days[0].total,events.length)} dos cadastros do período.`:''}</p>`:
      `<p>Nenhuma prova ${ordem==='total'?'cadastrada':'com chegadas'} nos fins de semana completos.</p>`;
    const chart = ranked.length?`<figure class="cc-ranked"><figcaption>Fins de semana de maior movimento<span>${uf||'Brasil'} · ${ano}</span></figcaption>
      <div class="cc-grid"><span>Sáb. e dom.</span><span>${quantity}</span><span>${ordem==='total'?'Com chegadas':'Cadastradas'}</span></div>
      ${ranked.slice(0,5).map(w=>`<div class="cc-grid"><span>${w.label}</span><span><i style="width:${100*w[ordem]/top[ordem]}%"></i><b>${num(w[ordem])}</b></span><span>${num(w[other])}</span></div>`).join('')}
      </figure>`:'';
    const headers = ['Cadastradas','Com chegadas','Chegadas'];
    const counts = v=>[v.total,v.com,v.n];
    const names = [...weekdays.slice(1),weekdays[0]];
    const weekdayRows = names.map((name,i)=>[name,...counts(days[(i+1)%7])]);
    const holidayRows = feriados.map(f=>[date(f.iso),weekdays[f.dow],...counts(f)]);
    const monthlyRows = monthly.map((m,i)=>[months[i]+(i===11 && corte.slice(-2)!=='31'?'*':''),...counts(m)]);
    const context = [Number(ano),uf||'Brasil'];
    const buttons = download('fins-de-semana','CSV dos fins de semana',()=>
      [['Ano','UF','Sábado','Domingo',...headers,'Cadastros no sábado','Cadastros no domingo','Com chegadas no sábado','Com chegadas no domingo'],
       ...weeks.map(w=>[...context,w.parts.find(p=>p.dow===6)?.iso,w.parts.find(p=>!p.dow)?.iso,...counts(w),
           ...['total','com'].flatMap(k=>[w.parts.find(p=>p.dow===6)?.[k],w.parts.find(p=>!p.dow)?.[k]])])])+
      download('agenda-diaria','CSV diário',()=>[['Ano','UF','Data','Dia da semana','Feriado nacional',...headers],
        ...Array.from(dates.values(),p=>[...context,p.iso,weekdays[p.dow],feriados.includes(p)?'Sim':'Não',...counts(p)])]);
    return `<div class="cc-filters">${location(state)}${select(state,'ordem','Ordenar por',[['total','Cadastradas'],['com','Com chegadas']])}</div>
      <div class="cal-split"><div class="cal-insight" role="status">${peak}</div>${chart}</div>
      <p class="cal-note">${period} em ${ano}. Contamos cada prova na data de encerramento. O cadastro não garante realização. Os destaques incluem apenas fins de semana completos, com desempate pela primeira data.</p>
      <div class="cc-actions">${buttons}</div>
      ${more('dias',`Dias da semana, feriados e meses · ${num(h)} ${h===1?'cadastro':'cadastros'} em feriados nacionais`,
        `<div class="cc-tables">${table('Encerramento das provas',['Dia',...headers],weekdayRows)}
        ${table('Feriados nacionais',['Data','Dia',...headers],holidayRows)}</div>
        <p>Os feriados já entram na contagem por dia da semana. Consideramos as datas nacionais dos calendários do MGI de
        <a target="_blank" rel="noopener" href="https://www.gov.br/previc/pt-br/acesso-a-informacao-1/institucional/normas/portarias-1/2025/portaria-mgi-no-9-783-de-27-de-dezembro-de-2024.pdf#page=1">2025</a> e
        <a target="_blank" rel="noopener" href="https://www.gov.br/gestao/pt-br/assuntos/noticias/2025/dezembro/confira-o-calendario-oficial-de-feriados-nacionais-e-pontos-facultativos-em-2026/">2026</a>, sem pontos facultativos.</p>
        ${table('Provas por mês · '+(uf||'Brasil')+' · '+ano,['Mês',...headers],monthlyRows)}
        ${corte.endsWith('-31')?'':'<p>* Dezembro até '+date(corte)+'.</p>'}`)}
      ${more('semanas','Consultar o calendário de todos os fins de semana',
        table('Provas por fim de semana',['Sáb. e dom.',...headers],weeks.map(w=>[w.label,...counts(w)]))+
        (weeks.some(w=>w.parts.length===1)?'<p>* Apenas um dos dias está no período.</p>':''))}`;
  }

  // Cada município tem uma única coordenada de referência para todas as provas.
  // A busca nacional evita perder vizinhos de outra UF quando há filtro local.
  const hasPoint = e=>Number.isFinite(e.lat) && Number.isFinite(e.lon);
  function distance(a,b) {
    const rad = Math.PI/180;
    const h = Math.sin((a.lat-b.lat)*rad/2)**2 +
      Math.cos(a.lat*rad)*Math.cos(b.lat*rad)*Math.sin((a.lon-b.lon)*rad/2)**2;
    return 12742*Math.asin(Math.min(1,Math.sqrt(h)));
  }
  function indexPlaces(ano,base) {
    if (places?.ano===ano && places.base===base) return places;
    const dates = new Map(),groups = [],cities = new Map(),unknown = [];
    for (const e of eventos) {
      if (e.ano!==Number(ano) || (base==='com' && !e.n)) continue;
      if (!e.chave) {unknown.push(e); continue;}
      const key=String(e.chave);
      cities.set(key,e);
      if (!dates.has(e.data)) dates.set(e.data,new Map());
      const today=dates.get(e.data);
      if (!today.has(key)) {
        const place={e,key,local:[],neighbors:[]};
        today.set(key,place);
        groups.push(place);
      }
      today.get(key).local.push(e);
    }
    for (const today of dates.values()) {
      const list = Array.from(today.values()).filter(p=>hasPoint(p.e)).sort((a,b)=>a.e.lat-b.e.lat);
      for (let i=0;i<list.length;i++) {
        const a=list[i];
        for (let j=i+1;j<list.length;j++) {
          const b=list[j];
          if (b.e.lat-a.e.lat>1) break; // Um grau de latitude já excede o raio máximo de 100 km.
          const km=distance(a.e,b.e);
          if (km>100) continue;
          a.neighbors.push({km,place:b});
          b.neighbors.push({km,place:a});
        }
      }
    }
    places={ano,base,groups,cities,unknown};
    return places;
  }

  const baseLabels = [['todas','Cadastradas'],['com','Com chegadas']];
  const modes = [['local','Mesmo município'],['perto','Município próximo'],['todos','Toda a agenda']];
  const locationLabel = e=>e.cidade+' · '+e.uf;
  const kmLabel = km=>km.toFixed(1).replace('.',',')+' km';
  function matches(state) {
    const {ano,base,uf,mes,raio,tipo} = state;
    const {groups,cities,unknown} = indexPlaces(ano,base);
    const names=uf?Array.from(cities.entries()).filter(([,e])=>e.uf===uf)
      .map(([key,e])=>[key,e.cidade]).sort((a,b)=>a[1].localeCompare(b[1],'pt-BR')):[];
    if (!names.some(([id])=>id===state.cidade)) state.cidade='';
    const controls = location(state)+select(state,'cidade','Município',[['',uf?'Todos':'Escolha a UF'],...names],!uf)+
      select(state,'mes','Mês',[['','Todos'],...allMonths])+select(state,'base','Provas',baseLabels)+
      select(state,'raio','Raio',[[25,'25 km'],[50,'50 km'],[100,'100 km']].map(([v,name])=>[String(v),name]));
    const filter = e=>(!uf || e.uf===uf) && (!mes || month(e.data)===Number(mes));
    const omitted=state.cidade?0:unknown.filter(filter).length;
    const results=[];
    let valid=0,coords=0,local=0,close=0;
    for (const g of groups) {
      if (!filter(g.e) || (state.cidade && g.key!==state.cidade)) continue;
      const size=g.local.length,point=hasPoint(g.e);
      valid+=size;
      if (point) coords+=size;
      if (size>1) local+=size;
      const nearby=g.neighbors.filter(n=>n.km<=Number(raio)).sort((a,b)=>a.km-b.km);
      const others=nearby.reduce((n,r)=>n+r.place.local.length,0);
      if (others) close+=size;
      if ((tipo==='local' && size===1) || (tipo==='perto' && !others)) continue;
      results.push({...g,nearby,others:point?others:null});
    }
    const score=g=>tipo==='perto'?g.others:g.local.length;
    results.sort((a,b)=>score(b)-score(a) || a.e.data.localeCompare(b.e.data) || a.e.cidade.localeCompare(b.e.cidade,'pt-BR'));
    const total=results.length,limit=5;
    state.pagina=Math.min(state.pagina,Math.max(0,Math.ceil(total/limit)-1));
    const first=limit*state.pagina,last=Math.min(total,first+limit);
    const subtitle=state.cidade?esc(locationLabel(cities.get(state.cidade))):esc(uf||'Brasil');
    const row = g=>`<details class="cc-match"><summary>
        <span>${date(g.e.data)}</span><b>${esc(locationLabel(g.e))}</b>
        <span>${num(g.local.length)}</span><span>${g.others===null?'—':num(g.others)}</span></summary>
        <p><b>No município</b> · ${g.local.map(e=>esc(e.nome)).join(' • ')}</p>
        ${g.nearby.map(({place,km})=>`<p><b>${esc(locationLabel(place.e))} (${kmLabel(km)})</b> · ${place.local.map(e=>esc(e.nome)).join(' • ')}</p>`).join('')}
      </details>`;
    const list = total?`<div class="cc-head"><span>Data</span><span>Município</span><span>No local</span><span>Em outros</span></div>
      ${results.slice(first,last).map(row).join('')}`:`<p class="cal-note" role="status">Nenhuma data nesse recorte. Tente outra seleção.</p>`;
    const pager = total>limit?`<div class="cc-turn">
      <button type="button" data-cc-step="-1" ${first?'':'disabled'}>← Anterior</button>
      <span role="status">${num(first+1)}–${num(last)} de ${num(total)}</span>
      <button type="button" data-cc-step="1" ${last===total?'disabled':''}>Próxima →</button></div>`:'';
    const save=total?download('provas-no-mesmo-dia','Baixar seleção em CSV',()=>
      [['Base','Seleção','Data','UF','Município','Provas locais','Raio em km','Provas em outros municípios','Provas locais por nome','Municípios vizinhos com provas','Provas vizinhas por nome'],
       ...results.map(g=>[baseLabels.find(o=>o[0]===base)[1],modes.find(o=>o[0]===tipo)[1],g.e.data,g.e.uf,g.e.cidade,
         g.local.length,Number(raio),g.others,g.local.map(e=>e.nome).join(' | '),
         g.nearby.map(n=>locationLabel(n.place.e)+' ('+kmLabel(n.km)+')').join(' | '),
         g.nearby.flatMap(n=>n.place.local.map(e=>e.nome)).join(' | ')])]):'';
    const coverage=valid+omitted?
      `Identificamos o município de ${num(valid)} de ${races(valid+omitted)} na seleção. ${coords===valid?'':'O cálculo de proximidade usa as '+races(coords)+' com coordenadas.'}`:
      'Nenhuma prova na seleção.';
    const kpi=(n,d,title)=>`<div><strong>${pct(n,d)}</strong><p>${title}<small>${num(n)} de ${races(d)}</small></p></div>`;
    return `<div class="cc-filters cc-locations">${controls}</div>
      <div class="cc-numbers" role="status">
        ${kpi(local,valid,'Com outra prova no município')}
        ${kpi(close,coords,`Com prova em outra cidade a até ${raio} km`)}
      </div>
      <p class="cal-note">Cada prova pode entrar nos dois grupos. ${coverage}</p>
      <div class="cc-pick"><div class="cc-filters">${select(state,'tipo','Coincidências por data',modes)}</div>
        <p>${subtitle} · ${ano}<small>Abra uma linha para consultar os nomes das provas.</small></p>${save}</div>
      ${list}${pager}
      <p class="cal-note">${period} em ${ano}. Cada linha reúne as provas de um município na mesma data de encerramento. “Em outros” conta as de municípios no raio escolhido, inclusive em outra UF. Os vizinhos podem se repetir entre linhas.</p>
      ${more('metodo','Como interpretar as coincidências',
        '<p>O raio usa a distância em linha reta entre sedes municipais das <a target="_blank" rel="noopener" href="https://www.ibge.gov.br/geociencias/organizacao-do-territorio/estrutura-territorial/27385-localidades">Localidades do Brasil do IBGE, Censo 2022</a>. O trajeto entre largadas pode ser diferente. Coincidências no calendário não confirmam disputa pelo mesmo público nem horários iguais.</p><p>“Cadastradas” inclui provas sem resultados. “Com chegadas” exige pelo menos uma chegada elegível em cada prova. Lacunas de cadastro e de coleta podem ocultar outras coincidências. Uma data vazia exige verificação local.</p>')}`;
  }

  function shifts(state) {
    const sample=pares.filter(([a,b])=>!state.uf || b.uf===state.uf);
    const totals=months.map((name,i)=>({name,key:String(i+1),stay:0,into:0,out:0,a:0,b:0,plus:0,minus:0}));
    let moved=0;
    for (const [a,b] of sample) {
      const old=totals[month(a.data)-1],next=totals[month(b.data)-1];
      if (old===next) {
        old.stay++;
        old.a+=a.n;
        old.b+=b.n;
      } else {
        moved++;
        old.out++;
        old.minus+=a.n;
        next.into++;
        next.plus+=b.n;
      }
    }
    for (const m of totals) {
      m.stable=m.b-m.a;
      m.net=m.stable+m.plus-m.minus;
      m.reversal=m.stable*m.net<0;
    }
    // Se houver inversão de sinal, mostrar primeiro a de maior saldo absoluto entre as provas que ficaram.
    const score=r=>Math.abs(r.reversal?r.stable:r.plus-r.minus);
    const initial=totals.slice().sort((a,b)=>b.reversal-a.reversal || score(b)-score(a) || b.stay-a.stay)[0];
    if (!state.mes) state.mes=initial.key;
    const m=totals[Number(state.mes)-1],scope=state.uf||'Brasil';
    const controls = `<div class="cc-filters">${location(state)}${select(state,'mes','Mês em detalhe',allMonths)}</div>`;
    if (!sample.length) return controls+'<p role="status">Nenhuma prova comparável nesta UF.</p>';
    const line=(label,n,value)=>`<div><span>${label}<small>${races(n)}</small></span><b>${signed(value)}</b></div>`;
    const item=m.name.toLowerCase();
    const story=m.reversal?`Considerando só as provas que ficaram em ${item}, o saldo é de <b>${signed(m.stable)}</b> ${Math.abs(m.stable)===1?"chegada":"chegadas"}. As entradas e saídas invertem o resultado para <b>${signed(m.net)}</b>.`:
      m.stay+m.into+m.out?`Em ${item}, as provas que entraram e as que saíram do mês contribuem com <b>${signed(m.plus-m.minus)}</b> para o saldo de chegadas.`:
      `Não há provas comparáveis em ${item} em nenhum dos dois anos.`;
    const filesMonthly=download('mudancas-mensais','CSV dos meses',()=>
      [['UF','Mês','Provas que ficaram','Provas que entraram','Provas que saíram','Chegadas 2025','Chegadas 2026','Saldo das que ficaram','Chegadas das que entraram','Chegadas das que saíram em 2025','Saldo mensal'],
       ...totals.map(r=>[scope,r.name,r.stay,r.into,r.out,r.a+r.minus,r.b+r.plus,r.stable,r.plus,r.minus,r.net])]);
    const variation=(a,b)=>(Date.parse('2026'+b.data.slice(4))-Date.parse('2026'+a.data.slice(4)))/day;
    const ordered=sample.slice().sort(([a,b],[x,y])=>Math.abs(variation(x,y))-Math.abs(variation(a,b)));
    const filePairs=download('datas-comparaveis','CSV de todos os pares',()=>
      [['UF','Cidade','ID 2025','Prova 2025','Data 2025','Chegadas 2025','ID 2026','Prova 2026','Data 2026','Chegadas 2026','Deslocamento em dias','Mudou de mês'],
       ...ordered.map(([a,b])=>[b.uf,b.cidade,a.id,a.nome,a.data,a.n,b.id,b.nome,b.data,b.n,variation(a,b),month(a.data)===month(b.data)?'Não':'Sim'])]);
    const pairsMonth=ordered.filter(([a,b])=>month(a.data)===Number(m.key) || month(b.data)===Number(m.key));
    return `${controls}
      <div class="cal-split">
        <div class="cal-insight" role="status"><strong>${pct(moved,sample.length)}</strong>
          <p>das provas comparáveis mudaram de mês entre 2025 e 2026. São <b>${num(moved)} de ${races(sample.length)}</b> em ${scope==='Brasil'?'todo o Brasil':esc(scope)}.</p>
          <p class="cal-sub">${story}</p>
        </div>
        <figure class="pc-ledger cc-ledger">
          <figcaption>${m.name} · 2026 menos 2025 <span>Saldo de chegadas</span></figcaption>
          ${line('Ficaram no mês',m.stay,m.stable)}
          ${line('Entraram no mês',m.into,m.plus)}
          ${line('Saíram do mês',m.out,-m.minus)}
          <div class="pc-total"><span>Saldo do mês<small>${num(m.a+m.minus)} → ${num(m.b+m.plus)} chegadas</small></span><b>${signed(m.net)}</b></div>
        </figure>
      </div>
      <p class="cal-note">${period} nos dois anos. Quando uma prova muda de mês, subtraímos as chegadas de 2025 no mês de origem e somamos as de 2026 no mês de destino. Só entram provas com chegadas nos dois anos.</p>
      <div class="cc-actions">${filesMonthly}${filePairs}</div>
      ${more('pares','Consultar as provas de '+item+' e a mudança de data',
        pairsMonth.length?`<p>Provas que terminaram em ${item} em um ou nos dois anos, em ordem de deslocamento. Comparamos dia e mês no mesmo calendário. O sinal positivo indica uma data mais tarde em 2026.</p>
          ${table('Datas de encerramento · '+scope,['Prova de 2026','Cidade','2025','2026','Dias','Movimento'],
            pairsMonth.map(([a,b])=>[b.nome,locationLabel(b),date(a.data),date(b.data),signed(variation(a,b)),
              month(a.data)===month(b.data)?'Ficou':month(a.data)===Number(m.key)?'Saiu':'Entrou']))}`:'<p>Sem provas para exibir.</p>')}
      ${more('movimento','Entradas e saídas nos 12 meses',
        table('Número de provas e saldo de chegadas · '+scope,['Mês','Ficaram','Entraram','Saíram','Saldo das que ficaram','Saldo do mês'],
          totals.map(r=>[r.name,r.stay,r.into,r.out,signed(r.stable),signed(r.net)])))}`;
  }

  const pages = [
    [6,'Fins de semana e feriados','Quais <em>fins de semana</em> concentram mais provas?',weekends],
    [7,'Provas no mesmo dia','Onde há provas <em>no mesmo dia?</em>',matches],
    [8,'Mudanças de mês','Quantas provas <em>mudaram de mês?</em>',shifts]
  ];
  function change(control) {
    const page=control.closest('.cc-calendar');
    const [id,,,render]=pages.find(([id])=>page.id==='calendario-'+id);
    const state=states[id],field=control.dataset.cc;
    if (field) {
      state[field]=control.value;
      if (field==='uf' && id===8) state.mes='';
      if (id===7) state.pagina=0;
    } else state.pagina=Math.max(0,state.pagina+Number(control.dataset.ccStep));
    const previous=control.getBoundingClientRect().top;
    page.querySelector('.page-content').innerHTML=render(state);
    const item=page.querySelector(field?`[data-cc="${field}"]`:`[data-cc-step="${control.dataset.ccStep}"]:enabled`) ||
      page.querySelector('[data-cc-step]:enabled');
    if (item) {
      item.focus({preventScroll:true});
      window.scrollBy({top:item.getBoundingClientRect().top-previous,behavior:'instant'});
    }
  }
  main.addEventListener('change',event=>{
    if (event.target.matches('.cc-calendar select[data-cc]')) change(event.target);
  });
  main.addEventListener('click',event=>{
    const button=event.target.closest('.cc-calendar button[data-cc-step],.cc-calendar button[data-cc-save]');
    if (!button) return;
    const key=button.dataset.ccSave;
    if (key) csv(key,files.get(key)());
    else change(button);
  });

  window.ConcorrenciaAnual = function (source) {
    const {root,section}=source;
    const target=root.getElementById('calendario-5');
    if (!target) return {};
    ({eventos,pares,ufs,corte,esc,csv}=source);
    period='De 01/01 a '+date(corte);
    places=null;
    files.clear();
    const titles={},template=document.createElement('template');
    template.innerHTML=pages.map(([id,label,title,render])=>{
      const key='calendario-'+id;
      titles[key]=label;
      return section(key,'05',title,'',render(states[id]));
    }).join('');
    for (const page of template.content.children) {
      page.classList.add('cal','cc-calendar');
      page.dataset.label=titles[page.id];
    }
    target.after(template.content);
    window.ImpactoAnual?.({...source,distance,months});
    // Usar as mesmas datas, chaves municipais e pares que alimentam os quadros.
    window.EditorialAnual?.agenda(root,{eventos,pares,feriados:holidays('2026'),corte});
    return titles;
  };
})();
