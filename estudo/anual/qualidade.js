// Conferência editorial. Usar o calendário em leitura e os agregados congelados da mesma edição.
(() => {
  'use strict';
  const years=[2025,2026];
  const classes=['Com resultado coletado','Sem coleta, com link','Sem coleta/link, situação conhecida',
    'Sem resultado, link ou situação conhecida','Provas mapeadas'];
  const number=new Intl.NumberFormat('pt-BR').format;
  const percent=new Intl.NumberFormat('pt-BR',{style:'percent',minimumFractionDigits:2,maximumFractionDigits:2});
  const pct=(a,b)=>b>0?percent.format(a/b):'—';
  const valid=n=>Number.isSafeInteger(n)&&n>=0;
  const date=d=>d?.split('-').reverse().join('/')||'—';
  const end=d=>date(d).slice(0,5);
  const total=()=>({reg:0,col:0,eligible:0,n:0,last:''});
  const add=(row,e)=>{
    row.reg++;
    if(e.coleta) row.col++;
    if(e.n>0) {
      row.eligible++;
      row.n+=e.n;
      if(e.data>row.last) row.last=e.data;
    }
  };
  const sameRate=(v,a,b)=>b>0&&v!==null&&v!==''&&Math.abs(Number(v)-100*a/b)<1e-7;
  function coverage(data,eventos,ufs) {
    const {meta,anual_publicacao:pub,territorio,comparativo:comp}=data;
    const cut=meta.corte, ref=meta.anual_r2?.pares, months=comp?.provas?.mensais;
    if(!pub?.edicao||!/^2026-12-(0[1-9]|[12]\d|3[01])$/.test(cut)||ref?.corte!==cut||ref.referencia!=='2025'+cut.slice(4)||
        meta.anual_r2.corte!==cut||territorio?.edicao!==pub?.edicao||territorio?.corte!==cut||
        !Array.isArray(eventos)||!Array.isArray(data.comparacoes)||months?.length!==12||comp?.mensais?.length!==12) return;
    const ids=new Set(), rows={};
    for(const y of years) rows[y]={all:total(),byUF:new Map([...ufs,''].map(u=>[u,total()])),monthly:Array.from({length:12},total)};
    for(const e of eventos) {
      const row=rows[e.ano];
      if(!row||!valid(e.id)||!e.id||ids.has(e.id)||!valid(e.n)||typeof e.coleta!=='boolean'||(e.n&&!e.coleta)||
         typeof e.uf!=='string'||!/^202[56]-(0[1-9]|1[0-2])-(0[1-9]|[12]\d|3[01])$/.test(e.data)||
         Number(e.data.slice(0,4))!==e.ano||e.data.slice(4)>cut.slice(4)) return;
      ids.add(e.id);
      add(row.all,e);
      add(row.byUF.get(e.uf)||row.byUF.get(''),e);
      add(row.monthly[Number(e.data.slice(5,7))-1],e);
    }
    const match=(id,label)=>data.comparacoes.filter(c=>c.serie===id&&c.categoria===label);
    for(const y of years) {
      const r=rows[y].all,b=ref.calendario?.[y],t=comp.provas.meses_completos;
      const agrees=(v,c,m)=>v.reg===c?.['cadastradas_'+y]&&v.col===c['coletadas_'+y]&&
        v.eligible===c['elegiveis_'+y]&&v.n===m?.['resultados_'+y];
      if(!r.reg||r.reg!==b?.cadastradas||r.col!==b.com_coleta||r.eligible!==b.com_concluintes||
          r.n!==b.participacoes||r.n!==ref.totais?.[y]||r.last!==(b.ultima_prova||'')||
          !agrees(r,t,comp.meses_completos)||!rows[y].monthly.every((v,i)=>
            months[i]?.mes===i+1&&comp.mensais[i]?.mes===i+1&&agrees(v,months[i],comp.mensais[i]))) return;
      const label=y+' · até '+end(cut)+' · Todas as modalidades';
      for(const [id,n] of [['eventos_cadastrados',r.reg],['eventos_coletados',r.col],['eventos_concluintes',r.eligible],['cobertura_cadastral',r.col]]) {
        const lines=match('coleta_'+id,label),v=lines[0]?.atual;
        if(lines.length!==1||v?.contagem!==n||v.denominador!==r.reg||
          (id==='cobertura_cadastral'?!sameRate(v.valor,n,r.reg):v.valor==null||v.valor===''||Number(v.valor)!==n)) return;
      }
    }
    if(rows[2026].all.n!==data.totais_atuais?.resultados||rows[2026].all.reg!==data.totais_atuais.eventos) return;

    // UF em territorio é normalizada. No mapa, a fonte pode exigir a sigla exata.
    // Jamais ratear informações de links ou situações entre as UFs.
    const map=pub.cobertura;
    if(!map||!valid(map.execucao)||!map.execucao||map.execucao!==meta.mapeamento?.execucao||
       map.corte!==cut||meta.mapeamento.corte!==cut||!Array.isArray(map.linhas)||map.linhas.length!==10) return rows;
    for(const y of years) {
      const selected=map.linhas.filter(r=>r?.ano===y);
      const parts=classes.map(key=>selected.find(x=>x.categoria===key));
      const base=parts[0]?.denominador,{all:r,byUF}=rows[y],missing=byUF.get('');
      if(selected.length!==5||!valid(base)||!base||base>r.reg-missing.reg||
         !parts.every(l=>valid(l?.contagem)&&l.denominador===base)) continue;
      const [col,link,known,pending,mapped]=parts.map(l=>l.contagem);
      // Uma coleta sem UF pode existir em outra edição. Contar essa parcela separadamente.
      const outside=r.reg-base, otherCol=r.col-col;
      if(col+link+known!==mapped||mapped+pending!==base||otherCol<missing.col||
         otherCol-missing.col>outside-missing.reg) continue;
      if(y===2026&&!parts.every(l=>{
        const lines=match('mapeamento_real',l.categoria),v=lines[0]?.atual;
        return lines.length===1&&v?.contagem===l.contagem&&v.denominador===base&&sameRate(v.valor,v.contagem,base);
      })) continue;
      rows[y].map={base,col,link,known,pending,mapped,outside,otherCol,extra:outside-missing.reg};
    }
    return rows;
  }

  const levels={conferido:'Conferido',ressalva:'Com ressalva',revisao:'Em revisão',aguarda:'Aguardando período'};
  function closing(data,rows) {
    const m=data.meta, cut=m.corte, pub=data.anual_publicacao,w=m.edicao_trabalho;
    const archive=pub?.edicoes?.find(v=>v.edicao===pub.edicao);
    const whole=cut==='2026-12-31';
    const ok=rows&&w?.periodo_alvo_inicio==='2026-01-01'&&w.periodo_alvo_fim==='2026-12-31'&&
      m.periodo_inicio===w.periodo_alvo_inicio&&m.periodo_fim_exclusivo===new Date(Date.parse(cut)+86400000).toISOString().slice(0,10)&&
      m.parcial===!whole&&[m.idades_anual,m.maratonas,m.maratonas_cadastro,m.mapeamento].every(v=>v?.corte===cut)&&
      [m.inscricoes,m.inscricoes_geral].every(v=>v?.inicio===m.periodo_inicio&&v.fim===cut)&&
      [data.comparativo.mensais,data.comparativo.provas.mensais].every(ls=>ls.every(r=>r.parcial===(r.mes===12&&!whole)))&&
      archive?.corte===cut&&archive.mapa===m.anual_r2.pares_execucao&&archive.base?.participacoes===rows[2026].all.n&&
      archive.base.cadastradas===rows[2026].all.reg&&archive.base.com_coleta===rows[2026].all.col&&
      archive.base.com_concluintes===rows[2026].all.eligible&&archive.base.ultima_prova===rows[2026].all.last;
    if(!ok) return {status:'revisao',summary:'Conferir os períodos, os totais mensais, as fontes e a referência da edição.'};
    if(!whole) return {status:'aguarda',summary:'Cortes equivalentes até '+end(cut)+'. Falta consolidar de '+end(m.periodo_fim_exclusivo)+' a 31/12 nos dois anos.'};
    return {status:'revisao',summary:'As janelas chegam a 31/12. Conferir as pendências e registrar a aprovação editorial da edição e do pacote.'};
  }
  const policy={
    panorama:['Consolidado','Q01','Calendário e chegadas elegíveis'],
    'panorama-4':['Comparável','Q01','Pares de provas nos dois anos'],
    'historico-3':['Comparável','Q01','Painel fixo de quatro anos'],
    'panorama-2':['Consolidado','Q01','Distribuição por gênero'],
    distancias:['Consolidado','Q02','Percursos de rua com distância válida'],
    'porte-2':['Consolidado','Q02','Rua elegível ao ranking'],
    'geografia-9':['Consolidado','Q01','Município da prova com chegada'],
    'idades-2':['Consolidado','Q05','Cobertura da idade'],
    'inscricoes-geral':['Amostral','Q06','Ofertas observadas'],
    'comportamento-2':['Exploratório','Q07','Contas vinculadas'],
    mapeamento:['Consolidado','Q01','Provas com UF no mapa']
  };
  function confidence(lines) {
    const seen=new Set();
    return lines.map(c=>{
      const [expected,id,why]=policy[c.alvo]||[];
      const ok=expected===c.confianca&&!!id&&!seen.has(c.alvo)&&
        ['titulo','valor','base','periodo','limite'].every(k=>typeof c[k]==='string'&&!!c[k].trim());
      seen.add(c.alvo);
      return {...c,id,why,ok};
    });
  }
  if(typeof module!=='undefined'&&module.exports) {
    module.exports={coverage,closing,confidence};
    return;
  }

  const {escape:esc}=window.EstudoData;
  const main=document.getElementById('content');
  const revisao=window.LeituraAnual?.revisao===true;
  const button=(key,name)=>`<button type="button" class="cq-export" data-cq-csv="${key}">${name} ↓</button>`;
  const tag=(key,text)=>`<span class="cq-kicker">${revisao?key+' · ':''}${text}</span>`;
  const refs='<a href="#mapeamento">Mapeamento →</a> <a href="#coleta">Coleta →</a>';
  const files=new Map();
  let session,selection='';
  function addPanel(root,id,html) {
    const body=root.getElementById(id)?.querySelector('.page-content');
    if(!body) return;
    const near=body.querySelector(':scope > .fr-details');
    const panel=`<div class="cq-extra cq-panel">${html}</div>`;
    if(near) near.insertAdjacentHTML('beforebegin',panel);
    else body.insertAdjacentHTML('beforeend',panel);
  }
  const units=(n,text)=>`<li><b>${number(n)}</b> ${text}</li>`;
  function mapping({root,rows,ui,data,corte}) {
    const {map:m,all:r}=rows[2026];
    const before=rows[2025].map;
    const year=y=>{
      const {map:v,all:a,byUF}=rows[y];
      return [y, a.reg,byUF.get('').reg,v.extra,v.base,v.col,v.link,v.known,v.pending,v.mapped,pct(v.mapped,v.base),
        v.outside,v.otherCol,a.reg-a.col,a.col,a.col-a.eligible,a.eligible,a.n];
    };
    const headers=['Ano','Cadastros','Sem UF territorial','Com UF territorial fora do mapa','Base com UF do mapa',
      'Com coleta na base do mapa','Link sem coleta','Situação sem link ou coleta','Sem informação suficiente','Mapeadas','% da base do mapa',
      'Fora da base do mapa','Com coleta fora da base do mapa','Sem coleta no calendário','Com coleta no calendário',
      'Com coleta sem chegada','Com chegada','Chegadas'];
    files.set('q01-mapeamento',()=>[['Edição','Pacote','Fim do período','Fonte de mapeamento',...headers],
      ...years.map(y=>[data.anual_publicacao.edicao,data.anual_publicacao.pacote,y+corte.slice(4),data.meta.mapeamento.execucao,...year(y)])]);
    const unknown=rows[2025].byUF.get('').reg;
    const lines=years.map(y=>{
      const v=rows[y].map;
      return [String(y),...[v.base,v.col,v.link,v.known,v.pending,v.mapped].map(number),pct(v.mapped,v.base)];
    });
    addPanel(root,'mapeamento',`${tag('Q01','Brasil · 01/01 a '+end(corte)+' de 2026')}
      <h3>O que sabemos sobre as ${number(r.reg-r.col)} provas sem coleta?</h3>
      <div class="cq-fork"><div><h4>Dentro da base com UF</h4>
        <ul>${units(m.link,'com link de resultado')}${units(m.known,'com situação conhecida, sem link')}${units(m.pending,'sem informação suficiente')}</ul>
        </div><div><h4>Fora da base com UF</h4>
        <ul>${units(m.outside-m.otherCol,'sem coleta')}</ul>
        <p>A base do mapa inclui ${number(m.base)} dos ${number(r.reg)} cadastros. ${m.outside?'Com coleta fora dessa base · '+number(m.otherCol)+' de '+number(m.outside)+'.':'Todas as provas têm UF reconhecida.'}</p></div></div>
      <p class="cq-note">O mapeamento reúne ${number(m.col)} provas com coleta na base com UF e ${number(m.link+m.known)} com link ou situação conhecida. Estas últimas representam ${pct(m.link+m.known,m.mapped)} das mapeadas. A coleta nacional inclui qualquer UF. <a href="#coleta">Acompanhar até as chegadas →</a></p>
      <details><summary>Conferir as quatro categorias nos dois anos</summary>
        ${ui.table('Calendário com UF reconhecida · 01/01 a '+end(corte),['Ano','Base com UF','Coleta','Link¹','Situação','Pendentes','Mapeadas','% mapeado'],lines)}
        <p class="cq-note">¹ Cada prova entra uma vez. A coleta tem prioridade, seguida do link, mesmo quando também há uma anotação. Depois vêm as situações reconhecidas. Uma busca sem sucesso permanece pendente.</p>
        <p class="cq-note">Em 2025, ${number(unknown)} cadastros estavam sem UF territorial e ${number(before.extra)} tinham UF no quadro territorial, mas ficaram fora da base do mapa. Em 2026, os totais foram ${number(rows[2026].byUF.get('').reg)} e ${number(m.extra)}. O território padroniza as siglas. O mapeamento exige correspondência com o cadastro de UFs na fonte.</p>
      </details>${button('q01-mapeamento','Bases e categorias em CSV')}`);
  }
  function locality(local) {
    const {rows,ui,corte}=session;
    const series=years.map(y=>local?rows[y].byUF.get(local==='sem'?'':local):rows[y].all);
    const [a,b]=series;
    const name=local==='sem'?'Sem UF territorial':local||'Brasil';
    const metrics=[['Provas cadastradas',r=>number(r.reg)],['Sem coleta',r=>number(r.reg-r.col)],
      ['Com coleta',r=>number(r.col)],['Com coleta ÷ cadastradas',r=>pct(r.col,r.reg)],
      ['Com coleta, sem chegada',r=>number(r.col-r.eligible)],['Com chegada elegível',r=>number(r.eligible)],
      ['Com chegada ÷ coletadas',r=>pct(r.eligible,r.col)],['Com chegada ÷ cadastradas',r=>pct(r.eligible,r.reg)],
      ['Chegadas elegíveis',r=>number(r.n)]];
    return `<div class="cq-side"><div>
      <strong>${pct(b.eligible,b.reg)}</strong>
      <p>${b.reg?number(b.eligible)+' de '+number(b.reg)+' provas cadastradas com pelo menos uma chegada elegível em 2026.':'Sem cadastro em 2026 neste recorte.'}</p>
      <p class="cq-note">${a.reg?'Em 2025, eram '+number(a.eligible)+' de '+number(a.reg)+' ('+pct(a.eligible,a.reg)+').':'Sem cadastro em 2025 neste recorte.'} Uma linha já indica coleta. Para contar como chegada, o resultado deve estar homologado, com status final zero e indicação de conclusão.</p>
      <p class="cq-note">Uma pessoa pode somar várias chegadas. A cobertura mede o calendário conhecido. O arquivo inclui as 27 UFs, os registros sem UF e a linha nacional separada.</p></div>
      ${ui.table(name+' · 01/01 a '+end(corte),['Indicador','2025','2026'],metrics.map(([k,f])=>[k,...series.map(f)]))}</div>`;
  }
  function collection({root,rows,ui,data,corte}) {
    const pub=data.anual_publicacao;
    files.set('q01-coleta',()=>[['Edição','Pacote','Fim do período','Recorte territorial','Cadastradas','Sem coleta','Com coleta','% coleta sobre cadastradas','Com coleta sem chegada','Com chegada','% com chegada sobre coletadas','% com chegada sobre cadastradas','Chegadas elegíveis','Última prova com chegada'],
      ...years.flatMap(y=>[['Brasil',rows[y].all],...rows[y].byUF].map(([k,r])=>[pub.edicao,pub.pacote,y+corte.slice(4),
        k||'Sem UF territorial',r.reg,r.reg-r.col,r.col,pct(r.col,r.reg),r.col-r.eligible,r.eligible,pct(r.eligible,r.col),pct(r.eligible,r.reg),r.n,r.last]))]);
    addPanel(root,'coleta',`${tag('Q01','Todas as modalidades · comparação territorial')}
      <div class="cq-between"><h3>Do cadastro à chegada por UF</h3>
      <label>Local <select data-cq="uf">${[['','Brasil'],...ui.ufs.map(x=>[x,x]),['sem','Sem UF territorial']].map(v=>ui.option(...v,selection)).join('')}</select></label></div>
      <div data-cq-local aria-live="polite">${locality(selection)}</div>
      <p class="cq-note">Este recorte usa a UF da prova em todas as modalidades. A fonte de links e situações só oferece totais nacionais.</p>
      ${button('q01-coleta','Brasil e UFs em CSV')}`);
  }
  function prepare(ctx) {
    files.clear();
    if(session?.data!==ctx.data) selection='';
    const rows=coverage(ctx.data,ctx.eventos,ctx.ui.ufs);
    const maps=rows&&years.every(y=>rows[y].map);
    const controls=[];
    session={...ctx,rows,controls};
    if(rows) collection(session);
    if(maps) mapping(session);
    else addPanel(ctx.root,'mapeamento',tag('Q01','Revisão')+'<p class="cq-note">Não foi possível conciliar o mapa e o calendário nos dois anos. Confira a fonte de cada quadro separadamente.</p>');
    // O funil territorial e a metodologia são do leitor. A verificação
    // operacional dos indicadores pertence somente à revisão.
    if (!revisao) return;
    controls.push({id:'Q01',title:'Cobertura',target:'mapeamento',status:maps?'conferido':'revisao',
      summary:maps?number(rows[2026].map.mapped)+' mapeadas entre '+number(rows[2026].map.base)+' com UF. Há coleta em '+number(rows[2026].all.col)+' de '+number(rows[2026].all.reg)+' cadastros.':'Rever os totais, as fontes e os períodos de coleta e mapeamento.'});
    for(const group of [window.QualidadeProvas,window.QualidadePublicos]) {
      if(group) controls.push(...group(ctx));
    }
  }
  main.addEventListener('change',e=>{
    if(!e.target.matches('[data-cq="uf"]')||!session?.rows) return;
    selection=e.target.value;
    main.querySelector('[data-cq-local]').innerHTML=locality(selection);
  });
  main.addEventListener('click',e=>{
    const action=e.target.closest('[data-cq-csv]')?.dataset.cqCsv;
    if(files.has(action)) session.ui.csv(action,files.get(action)());
  });

  function historical({root,data,corte,rows,ui}) {
    const r=rows?.[2025],m=r?.map;
    const title='Referência de 2025',target='controle-q08';
    const audit={id:'Q08',title,target,status:m?'ressalva':'revisao',
      summary:m?number(r.all.n)+' chegadas até '+end(corte)+' de 2025. O denominador dos 84,1% originais segue desconhecido.':'Falta conciliar a janela de 2025 com o mapa da edição.'};
    if(!r) return audit;
    const period='01/01 a '+end(corte)+' de 2025',whole=corte==='2026-12-31';
    const content=[
      ['Chegadas','5,3 milhões de concluintes',number(r.all.n)],
      ['Calendário','9,2 mil eventos',number(r.all.reg)+' cadastros'],
      ['Resultados mapeados','84,1%',m?number(m.mapped)+' de '+number(m.base)+' com UF ('+pct(m.mapped,m.base)+')':'Em revisão']
    ];
    const note=whole?'Os períodos cobrem os doze meses.':'Os dias após '+end(corte)+' ficam fora da janela usada na comparação.';
    const why='A publicação anterior trouxe volumes arredondados e não informou a base exata dos 84,1%. Novas coletas podem ampliar a série, enquanto a remoção de duplicidades reduz o total. Correções também podem mudar o resultado de uma prova. Os três destaques antigos não permitem atribuir uma diferença a cada causa.';
    const html=`<div ${revisao?'id="controle-q08"':''} class="cq-extra cq-panel">${tag('Q08','Edição de 2025 · PDF v3.10.3, p. 3')}
      <h3>O que é possível comparar com o ano publicado?</h3>
      ${ui.table('Brasil · referências de 2025',['Indicador','Publicação · ano completo','Série revisada · '+period],content)}
      <p class="cq-note">${note} ${why} O índice revisto conta cada prova uma vez. Os totais de chegadas contam participações, e a mesma pessoa pode aparecer em provas diferentes. ${refs}</p>
      ${button('q08-referencia','Referências de 2025 em CSV')}</div>`;
    root.querySelector('#metodologia .ae-metodos')?.insertAdjacentHTML('afterend',html);
    files.set('q08-referencia',()=>[['Edição','Pacote','Referência anterior','Período revisado','Indicador','Destaque de 2025','Série revisada','Limite'],
      ...content.map(line=>[data.anual_publicacao.edicao,data.anual_publicacao.pacote,'2025 completo · v3.10.3 p. 3',period,...line,note+' '+why])]);
    return audit;
  }
  function trust(root,lines,controls,pub,cut) {
    const claims=confidence(lines);
    const ok=claims.filter(r=>r.ok&&controls.some(x=>x.id===r.id&&root.getElementById(x.target))).length;
    const flag={id:'Q10',title:'Confiança e alcance',target:'controle-q10',status:ok===claims.length&&ok>=8?'ressalva':'revisao',
      summary:number(ok)+' de '+number(claims.length)+' conclusões com base, período, limite e classificação verificados. A legenda requer validação editorial.'};
    const tiles=[...root.querySelectorAll('#resumo .ae-achados li')];
    const related=c=>controls.find(v=>v.id===c.id);
    const records=claims.map(c=>{
      const r=related(c);
      return [c.titulo,c.valor,c.periodo,c.base,c.confianca,c.limite,c.id||'',c.why||'Rever referência',c.ok&&r?levels[r.status]:levels.revisao,'#'+c.alvo];
    });
    const statuses=Object.create(null);
    claims.forEach((c,i)=>{
      const info=related(c),label=c.ok?c.confianca:'Rever classificação';
      statuses[label]=(statuses[label]||0)+1;
      if(!info||!tiles[i]||!root.getElementById(info.target)) return;
      tiles[i].insertAdjacentHTML('beforeend',`<a class="cq-extra cq-origin" href="#${esc(info.target)}">${esc(c.id)} · ${esc(c.why)} ↗</a>`);
    });
    const group=root.querySelector('#metodologia .ae-confianca');
    if(group&&records.length) {
      group.insertAdjacentHTML('afterend',`<div ${revisao?'id="controle-q10"':''} class="cq-extra cq-panel">${tag('Q10','Alcance das conclusões')}
        <h3>Onde cada conclusão se sustenta</h3>
        <p class="cq-note">${Object.entries(statuses).map(([k,n])=>esc(k)+' · '+n).join(' &nbsp; / &nbsp; ')}. A classificação descreve a evidência.${revisao?' O estado do controle indica o que a equipe ainda precisa revisar.':''}</p>
        <details><summary>Rastrear ${claims.length} conclusões até os dados</summary>
          <ol class="cq-list">${claims.map(c=>`<li><b>${esc(c.titulo)}</b>
          <span>${esc(c.confianca)} · ${esc(c.periodo)}</span>
          <p>${esc(c.base)} ${esc(c.limite)}</p><a href="#${esc(c.alvo)}">Ver análise →</a>
          ${related(c)?`<a href="#${esc(related(c).target)}">${esc(c.id+' · '+c.why)} →</a>`:''}</li>`).join('')}</ol></details>
          ${button('q10-confianca','Evidências e limites em CSV')}</div>`);
      const header=['Edição','Pacote','Corte','Conclusão','Valor','Período','Base',revisao?'Confiança proposta':'Confiança','Limite'];
      files.set('q10-confianca',()=>revisao?
        [[...header,'Controle','Critério','Estado do controle','Quadro'],...records.map(r=>[pub.edicao,pub.pacote,cut,...r])]:
        [[...header,'Quadro'],...records.map(r=>[pub.edicao,pub.pacote,cut,...r.slice(0,6),r.at(-1)])]);
    }
    return flag;
  }
  const names=['Cobertura','Rua e porte','Maratonas','Tempos e faixas','Idades','Preços','Vínculos','Referência de 2025','Fechamento','Confiança'];
  function finish(root,{data}) {
    const pub=data.anual_publicacao,cut=data.meta.corte;
    const state=session?.data===data?session:null;
    if(!state||!valid(pub?.pacote)||!valid(pub.edicao)) {
      session=undefined;
      files.clear();
      return;
    }
    const {controls,rows}=state;
    const lines=window.AberturaAnual.conclusoes(data).filter(c=>root.getElementById(c.alvo));
    if (!revisao) {
      historical(state);
      trust(root,lines,[],pub,cut);
      return;
    }
    for(const c of controls) {
      const region=root.getElementById(c.target)?.querySelector('.cq-panel');
      if(!region) continue;
      region.id='controle-'+c.id.toLowerCase();
      c.target=region.id;
      if(region.matches('details')&&(location.hash==='#'+region.id||document.getElementById(region.id)?.open)) region.open=true;
    }
    controls.push(historical(state),{id:'Q09',title:'Fechamento',target:'edicoes',...closing(data,rows)});
    controls.push(trust(root,lines,controls,pub,cut));
    const check=controls.find(item=>item.id==='Q09');
    const anchor=root.querySelector('#edicoes .page-content');
    if(anchor) {
      check.target='controle-q09';
      const evidence=rows?state.ui.table('Conferência por data final',['Ano','Início','Até','Última com chegada','Provas com chegada','Chegadas'],
        years.map(y=>[y,'01/01',end(cut),date(rows[y].all.last),number(rows[y].all.eligible),number(rows[y].all.n)])):'';
      anchor.insertAdjacentHTML('afterbegin',`<div class="cq-extra cq-panel" id="controle-q09">
        ${tag('Q09',esc(levels[check.status]))}<h3>O período já permite fechar o ano?</h3>
        <p>${esc(check.summary)}</p>${evidence}
        <p class="cq-note">A última prova com chegada pode ser anterior ao corte. Para fechar o ano, precisamos das duas janelas de 01/01 a 31/12, das fontes conciliadas, da revisão de exceções e da aprovação da edição com seu pacote. Um novo resultado isolado não encerra a revisão.</p>
        <nav class="cq-links" aria-label="Fechamento da edição"><a href="#plano-anual">Rever os dez controles →</a>
        <a href="/estudo/anual/carga.cfm">Conferir a carga →</a><a href="/estudo/central/?aba=lancamentos">Conferir aprovação e lançamento →</a></nav></div>`);
    }
    const items=names.map((title,i)=>{
      const id='Q'+String(i+1).padStart(2,'0');
      const entry=controls.find(c=>c.id===id);
      return entry&&Object.hasOwn(levels,entry.status)&&root.getElementById(entry.target)?entry:
        {id,title,status:'revisao',target:'fontes',summary:'Falta uma fonte ou um quadro nesta referência. Consultar a edição completa.'};
    });
    const pending=items.filter(i=>i.status==='revisao').length;
    const summary=items[8].summary;
    const last=rows?'Últimas provas com chegada em '+date(rows[2025].all.last)+' e '+date(rows[2026].all.last)+'.':'Conferir as datas das últimas provas com chegada.';
    const subtitle=`Edição ${pub.edicao} · pacote ${pub.pacote} · corte em ${date(cut)}`;
    const warning='A consolidação atualiza os controles. A aprovação para venda exige decisão da equipe, registrada para a edição e o pacote conferidos.';
    root.querySelector('#metodologia .ae-lead')?.insertAdjacentHTML('afterend',`<nav aria-label="Conferência da edição" class="cq-extra cq-links">${refs}<a href="#plano-anual">Ver os dez controles →</a></nav>`);
    const panel=root.querySelector('#plano-anual .page-content');
    if(!panel) return;
    const fixed='?ano=2026&amp;revisao=1&amp;edicao='+encodeURIComponent(pub.edicao)+'&amp;pacote='+encodeURIComponent(pub.pacote);
    panel.insertAdjacentHTML('afterbegin',`<div class="cq-extra cq-panel cq-board">
      ${tag('Equipe',esc(subtitle))}<h3>Controle de qualidade da edição</h3>
      <p>${esc(summary)} ${esc(last)}</p>
      <p class="cq-note">${pending===1?'Um controle em revisão':pending+' controles em revisão'}. As ressalvas indicam limites de uso. ${warning}</p>
      <ul class="cq-items">${items.map(i=>`<li><a href="#${esc(i.target)}"><b>${esc(i.id)} · ${esc(i.title)} ↗</b><span class="cq-${i.status}">${levels[i.status]}</span></a><p>${esc(i.summary)}</p></li>`).join('')}</ul>
      <div class="cq-links">${button('q01-q10','Dez controles em CSV')}<a href="${fixed}#plano-anual">Fixar esta referência →</a></div></div>`);
    files.set('q01-q10',()=>[['Edição','Pacote','Corte','Controle','Tema','Situação','Evidência','Quadro','Últimas chegadas','Aprovação'],
      ...items.map(v=>[pub.edicao,pub.pacote,cut,v.id,v.title,levels[v.status],v.summary,'#'+v.target,last,warning])]);
    // A Central usa esta mesma apuração, inclusive em uma referência fixada.
    // O dado só fica disponível após a montagem do quadro no leitor.
    queueMicrotask(()=>{
      if (state!==session || !document.querySelector('#plano-anual .cq-board')) return;
      state.snapshot={
        edicao:pub.edicao,pacote:pub.pacote,corte:cut,controles:items,
        temas:data.meta.edicao_trabalho?.temas||[],publicacao:pub
      };
      window.dispatchEvent(new CustomEvent('qualidade-anual-pronta'));
    });
  }
  window.QualidadeAnual={prepare,finish};
  if (revisao) window.QualidadeAnual.snapshot=()=>session?.snapshot?structuredClone(session.snapshot):null;
})();

