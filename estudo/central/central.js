(() => {
  'use strict';
  const root = document.getElementById('study-hub');
  const $ = id => document.getElementById('sh-' + id);
  const {menu, frames, files, plan, prices, guide} = JSON.parse($('catalog').textContent);
  const annual = 'anual-2026';
  const products = {
    [annual]:'O Brasil que Corre Provas · 2026', 'brasil-2025':'O Brasil que Corre Provas · 2025',
    maratonas:'Maratonas do Brasil', meias:'Meias maratonas', elas:'Participação feminina',
    precos:'Preços e inscrições', calendario:'Calendário e concorrência', interior:'Corridas no interior',
    organizadores:'Organizadores e circuitos', longevidade:'Corredores 50+', tendencias:'Tendências 2027'
  };
  const vertical = {maratonas:'V01',meias:'V02',elas:'V03',precos:'V04',calendario:'V05',interior:'V06',organizadores:'V07',longevidade:'V08'};
  const states = {planejado:'Planejado',revisao:'Em revisão',aguardando:'Aguardando dados',ressalva:'Com ressalva',conferido:'Conferido',aguarda:'Aguardando período'};
  const labels = {editorial:'Edição ilustrada',resumo:'Resumo gratuito','tendencias-2027':'Tendências 2027'};
  const road = 'https://roadrunners.run/brasilquecorreprovas/';
  const library = '/estudos/', launch = '/estudos/lancamento/', archive = launch+'arquivo.cfm?doc=';
  const marathon = launch+'maratonas-anual.cfm?ano=2026';
  const showroom = 'https://roadrunners.run/estudos/';
  const report = '/estudo/central/parecer.cfm', loadURL = '/estudo/anual/carga.cfm';
  const notebook = n => '/estudo/?caderno=6&secao='+encodeURIComponent(n);
  const esc = v => String(v ?? '').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
  const plain = v => String(v).normalize('NFD').replace(/\p{M}/gu,'').toLowerCase();
  const fmt = v => v == null ? '—' : Number(v).toLocaleString('pt-BR');
  const date = v => v ? String(v).split('-').reverse().join('/') : '—';
  const ref = e => e?.edicao ? e.edicao+'/'+e.pacote : 'Sem referência';
  const own = (obj,key) => Object.hasOwn(obj,key);
  const normalized = v => Array.isArray(v) ? v.map(normalized) : v && typeof v==='object'
    ? Object.fromEntries(Object.entries(v).map(([k,x])=>[k.toLowerCase(),normalized(x)])) : v;
  const button = (text,url) => `<a class="sh-button" href="${esc(url)}" target="_blank" rel="noopener">${esc(text)} ↗</a>`;
  const badge = (text,level='') => `<span class="sh-tag ${level}">${esc(text)}</span>`;
  const actions = (...a) => `<div class="sh-actions">${a.join('')}</div>`;
  const title = (t,d='') => `<div class="sh-title"><h2>${esc(t)}</h2>${d?`<p>${esc(d)}</p>`:''}</div>`;
  const item = (t,d='',a='',status='') => `<article class="sh-row"><div><h3>${esc(t)} ${status}</h3>${d?`<p>${esc(d)}</p>`:''}</div>${a?actions(a):''}</article>`;
  const stats = (...pairs) => `<div class="sh-stats">${pairs.map(([t,v,d])=>`<div><span>${esc(t)}</span><strong>${esc(v)}</strong><small>${esc(d)}</small></div>`).join('')}</div>`;
  const group = (label,body,open=false) => `<details ${open?'open':''}><summary>${esc(label)}</summary>${body}</details>`;
  const options = list => list.map(([key,value])=>`<option value="${esc(key)}">${esc(value)}</option>`).join('');
  const search = (label,body,filters=[]) => `<section data-search><div class="sh-search"><input type="search" placeholder="${esc(label)}" aria-label="${esc(label)}">${filters.length?`<select aria-label="Filtrar lista">${options(filters)}</select>`:''}<output></output></div>${body}</section>`;
  const filterRow = (key,content) => `<div data-group="${esc(key)}">${content}</div>`;
  let tab, product, edition, packageId, panel, chosen, snapshot, reviewError, pendingFrame, currentItem, loading=false;
  const auto = () => product===annual && !edition;
  function link(aba, p=product, e=p===product?edition:'', pack=p===product?packageId:'') {
    const params = new URLSearchParams({aba,produto:p});
    if (e) params.set('edicao',e);
    if (pack) params.set('pacote',pack);
    return '/estudo/central/?'+params;
  }
  const go = (text,...args) => `<a class="sh-button" href="${esc(link(...args))}">${esc(text)} →</a>`;
  function reader(anchor='',review=false,e=chosen) {
    return '/estudo/anual/?ano=2026'+(review?'&revisao=1':'')+(e?.edicao?'&edicao='+e.edicao+'&pacote='+e.pacote:'')+(anchor?'#'+anchor:'');
  }
  async function request(operation,fields={}) {
    const response = await fetch('/estudo/central/dados.cfm',{
      method:'POST',credentials:'same-origin',cache:'no-store',
      body:new URLSearchParams({csrf:root.dataset.token,operation,product,edition,packageId,...fields})
    });
    const result = normalized(await response.json().catch(()=>({})));
    if (!response.ok || !result.ok) {
      const error=new Error(result.message || 'Não foi possível consultar a central. Confira o login e recarregue a página.');
      if (response.status===409) error.data=result.data;
      throw error;
    }
    return result.data;
  }
  let launchView,desk,service;
  function connect() {
    const context={panel,esc,date,fmt,title,badge,item,actions,button,go,reader,notebook,library,archive,road,showroom,request,
      group,search,filterRow,decision,last,link,ref,states,labels,chosen,guide,options,stats,filter};
    desk=window.StudyDesk(context);
    launchView=window.StudyLaunch(context);
    service=window.StudyClients(context);
  }
  const last = id => panel.history.find(row=>row.item===id);
  function decision(id,name) {
    const r = last(id);
    const overdue = r?.due && r.due < panel.today && !['conferido','ressalva'].includes(r.state);
    const info = r ? [states[r.state],r.owner,r.due && (overdue?'Atrasado · ':'')+date(r.due)].filter(Boolean).join(' · ') : 'Revisar';
    return `<button type="button" data-item="${esc(id)}" data-name="${esc(name)}" class="${overdue?'sh-late':''}">${esc(info)}</button>`;
  }
  function log(records) {
    return records.map(r=>item(r.item.toUpperCase()+' · '+states[r.state],r.evidence,'',
      badge([r.author,r.changed,r.owner,r.due&&date(r.due)].filter(Boolean).join(' · ')))).join('');
  }
  function showForm(id,name) {
    const f=$('form'), rows=panel.history.filter(r=>r.item===id);
    currentItem=id;
    $('form-title').textContent=name;
    $('form-source').textContent=(product===annual?'Anual · '+ref(chosen):products[product])+' · '+id.toUpperCase();
    for (const key of ['state','owner','due','evidence']) f.elements[key].value=rows[0]?.[key] || (key==='state'?'revisao':'');
    $('feedback').textContent='';
    $('log').innerHTML=rows.length?title('Histórico')+log(rows):'';
    $('dialog').showModal();
  }
  $('form').addEventListener('submit',async event=>{
    event.preventDefault();
    if (loading) return;
    const form=event.currentTarget, submit=form.querySelector('[type="submit"]');
    loading=submit.disabled=true;
    try {
      panel.history=await request('save',{...Object.fromEntries(new FormData(form)),scope:panel.scope,item:currentItem,signature:panel.readiness?.signatures[currentItem]||'',expected:last(currentItem)?.version||'v0'});
      const old=root.querySelector('[data-item="'+currentItem+'"]');
      if (old) old.outerHTML=decision(currentItem,old.dataset.name);
      $('dialog').close();
      $('notice').textContent='Revisão registrada · '+currentItem.toUpperCase()+' · '+panel.scope;
      if (tab==='inicio'||tab==='publicacoes') {
        try {
          const fresh=await request('panel');
          if(fresh.scope!==panel.scope){location.reload();return;}
          panel=fresh;
          chosen=fresh.selected;
          connect();
          render();
        } catch { $('notice').textContent='Revisão salva. Recarregue para atualizar os indicadores.'; }
      }
      root.querySelectorAll('[data-item="'+currentItem+'"]').forEach(b=>b.outerHTML=decision(currentItem,b.dataset.name));
      root.querySelector('[data-item="'+currentItem+'"]')?.focus({preventScroll:true});
    } catch (error) { $('feedback').textContent=error.message; }
    finally {loading=submit.disabled=false;}
  });
  $('dialog').addEventListener('cancel',event=>{if (loading) event.preventDefault();});
  root.addEventListener('click',event=>{
    const b=event.target.closest('button');
    if (b?.dataset.item) showForm(b.dataset.item,b.dataset.name);
    if (b?.hasAttribute('data-close')&&!loading) $('dialog').close();
    if (b?.hasAttribute('data-retry')) location.reload();
  });
  function filter(section) {
    const term=plain(section.querySelector('input').value.trim()), type=section.querySelector('select')?.value;
    const rows=[...section.querySelectorAll('[data-group]')];
    let found=0;
    for(const row of rows) {
      row.hidden=Boolean((type && !row.dataset.group.split('|').includes(type)) || !plain(row.textContent).includes(term));
      if (!row.hidden) found++;
    }
    section.querySelector('output').textContent=found+' de '+rows.length;
  }
  root.addEventListener('input',event=>{
    const section=event.target.closest('[data-search]');
    if (section) filter(section);
  });
  function keyFigures() {
    const b=chosen.base;
    return stats(['Chegadas',fmt(b.participacoes),'Última prova em '+date(b.ultima_prova)],
      ['Provas cadastradas',fmt(b.cadastradas),fmt(b.com_concluintes)+' com chegadas'],
      ['Provas comparáveis',fmt(chosen.pares),'Mapa '+(chosen.mapa||'—')],
      ['Corte dos dados',date(chosen.corte),'Consolidado em '+date(chosen.data)]);
  }
  function overview() {
    const a=panel.audit,l=panel.launch,bad=panel.assets.filter(d=>ref(d)!==ref(chosen)||!d.web||!d.pdf);
    const recent=panel.history.filter(h=>last(h.item)===h);
    const due=recent.filter(r=>r.due&&r.due<panel.today&&!['conferido','ressalva'].includes(r.state));
    return keyFigures()+'<div id="sh-queue">'+desk.queue(snapshot)+'</div>'+desk.readiness()+title('O que precisa de atenção','A edição web acompanha as consolidações. Os arquivos diagramados e os aceites têm versões próprias.')+
      item('Fechamento do ano',chosen.nota,go('Ver dados','dados'),badge(chosen.corte==='2026-12-31'?'Conferir fechamento':'Ano parcial','warn'))+
      item('Manutenção da base',a.missing?'Consulta indisponível.':(a.complete?'Consultas obrigatórias conferidas.':'Faltam consultas válidas para o corte atual.')+' '+a.rules.length+' regras retornadas na última manutenção.',go('Ver regras','qualidade')+button('Notebook',notebook(70)),badge(a.missing?'Indisponível':a.blocked+' com bloqueios',a.ready?'ok':'warn'))+
      '<div id="sh-checks">'+checks()+'</div>'+
      item('Materiais de publicação',bad.length?bad.map(x=>labels[x.slug]).join(' · ')+' exigem conferência para esta edição.':'As três peças correspondem à edição selecionada.',go('Comparar versões','publicacoes'),badge(bad.length+' divergentes',bad.length?'warn':'ok'))+
      item('Lançamento anual','Acompanhe o cronograma da equipe e a preparação para parceiros.',go('Ver etapas','lancamentos'),badge(l.completed+' de '+l.total))+
      title('Revisões da equipe',recent.length+' itens registrados nesta referência · '+due.length+' prazos vencidos')+
      (recent.length?log([...due,...recent.filter(r=>!due.includes(r))].slice(0,8)):item('Comece pelos controles de qualidade','Cada decisão guarda data, responsável e evidência.',go('Abrir controles','qualidade')))+
      actions(go('Ver histórico','documentacao'));
  }
  function catalog() {
    return title('Acervo e frentes de trabalho','Cada estudo tem registro próprio. A amostra pública de um tema não significa que o produto está à venda.')+
      Object.entries(products).map(([id,name])=>item(name,plan.find(x=>x.id===vertical[id])?.note||'',
        go('Abrir ficha','inicio',id,'',''),badge(id===annual?'Em produção':id==='brasil-2025'?'Aberto':id==='maratonas'?'Estudo específico':id==='tendencias'?'Anexo':'Em estudo'))).join('')+
      title('Histórico do anual de 2026','Abra uma referência fixa para consultar seus números e decisões sem alterar a edição automática.')+
      actions(go('Acompanhar edição automática','inicio',annual,'',''))+
      panel.index.edicoes.map(e=>item(ref(e)+' · corte em '+date(e.corte),fmt(e.base.participacoes)+' chegadas · '+fmt(e.pares)+' pares · consolidado em '+date(e.data),
        go('Fixar na central','inicio',annual,e.edicao,e.pacote)+button('Ler',reader('',false,e)),e.edicao==panel.index.edicao?badge('Atual','ok'):'')).join('');
  }
  function dataPage() {
    return keyFigures()+title('Dados e consolidação','O painel da carga registra a operação mais recente. O leitor fixado guarda o recorte da edição selecionada.')+
      item('Fontes da edição '+ref(chosen),chosen.nota,button('Ver fontes',reader('fontes'))+button('Conferir pares',reader('mapeamento',true)))+
      item('Operação da base','Acompanhe resultados, vínculos entre provas e pendências da última carga.',button('Carga',loadURL)+button('Pares',loadURL+'#pares')+button('Pendências',loadURL+'#pendencias')+button('Bases e espaço','/estudo/bases/'))+
      item('Vínculos e resultados','Confira a origem antes de consolidar uma nova edição.',button('Auditoria','/administracao/agrega-revisao/?aba=auditoria&recorte=2025-2026')+button('Importações','/administracao/importacoes-resultados/'))+
      group('Sistemas de origem',item('Cadastro e pareamento','Consulte os registros que alimentam o recorte congelado.',button('Eventos','/eventos/')+button('Percursos','/percursos/')+button('Agregadores','/administracao/agregadores/'))+
        item('Dados analíticos e inscrições','Consulte o histórico das fontes e o recorte de eventos integrados.',button('BI','/bi/')+button('Fontes BI',notebook(63))+button('Inscrições','/inscricoes/')))+
      title('Notebook · O Brasil que Corre Provas','Seções ativas do caderno 6. As consultas e as exportações continuam disponíveis no notebook.')+
      actions(button('Manutenção',notebook(70)),button('Fechamento',notebook(69)),button('Saída',notebook(65)),button('Maratonas',notebook(66)))+
      search('Buscar seção ou ano',panel.sections.map(n=>filterRow('',item(n.title,'Seção '+n.id,button('Abrir seção',notebook(n.id))))).join(''));
  }
  function checks() {
    if (reviewError) return item('Conferência automática indisponível',reviewError,
      '<button type="button" data-retry>Recarregar</button>'+button('Abrir revisão',reader('plano-anual',true)),badge('Verificar','warn'));
    if (!snapshot) return item('Controles Q01 a Q10','Consultando os quadros da edição '+ref(chosen)+'…',button('Ver revisão técnica',reader('plano-anual',true)));
    const list=snapshot.controles;
    const count=state=>list.filter(q=>q.status===state).length;
    if (tab==='inicio') return item('Controles da edição',count('conferido')+(count('conferido')===1?' conferido · ':' conferidos · ')+count('ressalva')+' com ressalva · '+count('revisao')+' em revisão · '+count('aguarda')+' aguardando período',
      go('Revisar controles','qualidade'),badge(list.filter(q=>last(q.id.toLowerCase())).length+' de 10 com registro'));
    return title('Conferência da edição','Resultados calculados no leitor da referência '+ref(chosen)+'. Registre a decisão da equipe após conferir cada evidência.')+
      search('Buscar controle ou evidência',list.map(q=>filterRow(q.status,item(q.id+' · '+q.title,q.summary,
        button('Evidência',reader(q.target,true))+decision(q.id.toLowerCase(),q.title),badge(states[q.status],q.status==='conferido'?'ok':'warn')))).join(''),
        [['','Todas as situações'],...['revisao','aguarda','ressalva','conferido'].map(id=>[id,states[id]])])+
      title('Pendências temáticas','Itens da edição de trabalho, com critérios de aceite e fontes.')+
      snapshot.temas.map(t=>group(t.titulo+' · '+t.status,item('Ponto de atenção',t.pendencia)+
        item('Critério de aceite',t.aceite,button('Seção '+t.secao+' · células '+(t.celulas||[]).join(', '),notebook(t.secao))+
          decision('tema-'+t.id,t.titulo)))).join('');
  }
  // Reaproveitar o cálculo do leitor na edição fixada. Nenhum registro é salvo
  // ao abrir ou atualizar uma página da Central.
  function collectChecks() {
    if (snapshot || pendingFrame || reviewError) return;
    const frame=document.createElement('iframe');
    frame.style.cssText='position:fixed;left:-4000px;top:0;width:1200px;height:800px;pointer-events:none;border:0';
    frame.title='Apuração interna da edição '+ref(chosen);
    frame.tabIndex=-1;
    frame.inert=true;
    frame.setAttribute('aria-hidden','true');
    frame.src=reader('plano-anual',true);
    const until=Date.now()+65000;
    function stop() {
      clearInterval(timer);
      frame.remove();
      pendingFrame=null;
    }
    const timer=setInterval(()=>{
      try {
        const value=frame.contentWindow?.QualidadeAnual?.snapshot?.();
        if (!value && Date.now()<until) return;
        if (!value || ref(value)!==ref(chosen) || value.corte!==chosen.corte || value.controles?.length!==10)
          throw new Error('referência não confirmada');
        snapshot=structuredClone(value);
      } catch {
        reviewError='Não foi possível confirmar os dez controles da referência selecionada. Confira a edição na revisão técnica.';
      }
      stop();
      const target=$('checks');
      if (target) {
        target.innerHTML=checks();
        if ($('queue')) {
          const wasOpen=$('queue').querySelector('details')?.open;
          const term=$('queue').querySelector('input')?.value||'', kind=$('queue').querySelector('select')?.value||'';
          $('queue').innerHTML=desk.queue(snapshot);
          $('queue').querySelector('details').open=wasOpen;
          $('queue').querySelector('input').value=term;
          $('queue').querySelector('select').value=kind;
          filter($('queue').querySelector('[data-search]'));
        }
        if (tab==='qualidade') desk.jump();
        target.querySelectorAll('[data-search]').forEach(filter);
      }
    },400);
    pendingFrame=stop;
    document.body.append(frame);
  }
  window.addEventListener('pagehide',()=>pendingFrame?.());
  window.addEventListener('pageshow',e=>{if(e.persisted) location.reload();});
  function quality() {
    const a=panel.audit;
    const type=r=>!r.current?'antiga':r.nivel==='BLOQUEIO' && +r.total>0 && r.required?'ativa':r.nivel;
    const rules=[...a.rules].sort((x,y)=>Number(type(y)==='ativa')-Number(type(x)==='ativa'));
    return actions(button('Revisão técnica e CSV',reader('plano-anual',true)),button('Auditar maratonas',reader('maratonas-revisao',true)),button('Manutenção',notebook(70)))+
      '<div id="sh-checks" aria-live="polite">'+checks()+'</div>'+
      title('Manutenção da base atual','Últimas execuções do notebook, mesmo ao consultar uma edição antiga. A decisão registrada aqui vale para a referência selecionada e não libera uma regra com bloqueio.')+
      (a.missing?item('Consulta indisponível','Confira a manutenção pelo notebook.',button('Ver origem',notebook(70))):
      stats(['Regras',rules.length,a.complete?'Consultas completas':'Conferir execuções'],
        ['Com bloqueios',a.blocked,'Regras obrigatórias'],['Fechamento',a.final?'Ano encerrado':'Em andamento','Exige corte em 31/12'])+
      search('Buscar código, regra ou ação',rules.map(r=>{
        const key=type(r), id=r.codigo.toLowerCase();
        const subtitle=[fmt(r.total)+' '+r.unidade,'corte '+date(r.corte),'célula '+r.cell,'execução '+r.run,r.required?'':'diagnóstico complementar'].filter(Boolean).join(' · ');
        return filterRow(key,item(id.toUpperCase()+' · '+r.regra,subtitle+'\n'+[r.impacto,r.acao].filter(Boolean).join(' '),
          button('Fonte',notebook(70))+decision('base-'+id,r.regra),
          badge(key==='ativa'?'Bloqueio ativo':key==='antiga'?'Revalidar':r.nivel==='BLOQUEIO'?'Sem bloqueio':r.nivel,['ativa','antiga'].includes(key)?'warn':'')));
      }).join(''),[['','Todas as regras'],['ativa','Bloqueios ativos'],['REVISÃO','Revisão'],['COBERTURA','Cobertura'],['BLOQUEIO','Sem bloqueio'],['antiga','Revalidar']]));
  }
  function editorial() {
    const track=detail=>plan.filter(s=>s.id.startsWith('V')===detail).map(s=>{
      const name=s.id+' · '+s.title, id=detail?s.id.toLowerCase():'etapa-'+s.id;
      const other=Object.keys(vertical).find(k=>vertical[k]===s.id);
      const dest=s.anchor?button('Consultar',reader(s.anchor)):other?go('Ver ficha','inicio',other):'';
      return item(name,s.note,dest+decision(id,name),badge(s.state));
    }).join('');
    const classes=['Base','Apoio','Web','Equipe'];
    return actions(button('Parecer editorial v20',report),button('Ver no leitor',reader()),go('Ver publicações','publicacoes'))+
      group('Plano de evolução · 17 etapas',track(false))+
      desk.subitems()+
      group('Estudos complementares · 17 propostas',track(true))+
      title('Mapa editorial','A numeração de páginas corresponde ao projeto da edição 800/11. Os links dos quadros abrem a referência selecionada. As duas seções da equipe aparecem somente na revisão.')+
      stats(...classes.map(k=>[k,frames.filter(f=>f.kind===k).length,({Base:'Narrativa principal',Apoio:'Quadros de suporte',Web:'Consulta digital',Equipe:'Revisão interna'})[k]]))+
      search('Buscar quadro, capítulo ou orientação',frames.map(f=>{
        const name=f.id+' · '+f.title;
        return filterRow(f.kind,item(name,f.chapter+' · página '+f.pages+' · '+f.tables+' tabelas · '+f.charts+' gráficos\n'+f.note,
          button('Ver quadro',reader(f.anchor,f.kind==='Equipe'))+decision('quadro-'+f.id,name),badge(f.kind)));
      }).join(''),[['','Todos os destinos'],...classes.map(k=>[k,k])]);
  }
  function piece(asset,review=true) {
    const id=asset.slug, name=labels[id], folder='/estudo/anual/'+id+'/', query=id==='tendencias-2027'?'':'?ano=2026';
    const match=ref(asset)===ref(chosen), ready=asset.web&&asset.pdf;
    const pages=ref(asset)==='800/11'?({editorial:101,resumo:9,'tendencias-2027':15})[id]+' páginas · ':'';
    const source=panel.index.edicoes.find(e=>ref(e)===ref(asset));
    return item(name,pages+ref(asset)+(source?' · corte em '+date(source.corte):'')+' · uso interno',
      (asset.web?button('Abrir',folder+query):'')+(asset.pdf?button('PDF',folder+'pdf.cfm'+query):'')+
      (review?decision(id,name):''),
      badge(!ready?'Arquivo pendente':!review?'Anexo':match?'Mesma referência':'Outra referência',!ready||(review&&!match)?'warn':'ok'));
  }
  function publishing() {
    return desk.readiness(true)+title('Web e arquivos diagramados','Revisar um arquivo não o publica. Para aprovar o anual, confira a versão web, a edição ilustrada e o resumo na mesma referência.')+
      item('Leitura interativa',ref(chosen)+' · corte em '+date(chosen.corte),button('Ler',reader())+decision('web','Leitura interativa'),badge(auto()?'Automática':'Fixada'))+
      panel.assets.map(a=>piece(a)).join('')+
      title('Edições anteriores e complementos')+
      item('Maratonas do Brasil','O detalhamento de desempenho fica preservado no estudo específico.',button('Edição atual',marathon+'&edicao=atual')+button('Histórico',marathon))+
      group('Arquivo do terceiro trimestre',item('Janeiro a setembro de 2026','Prévia profissional disponível apenas para contas autorizadas.',button('Prévia',library+'leitor/?ano=2026')+button('Notebook',notebook(64)))+
        item('Especial de maratonas','Comparativo e encarte Brasil Gigante.',button('2025',launch+'maratonas.cfm?ano=2025')+button('2026',launch+'maratonas.cfm?ano=2026')+button('Encarte',launch+'maratonas.cfm?ano=2026#brasil-gigante')+button('Fontes',notebook(67))))+
      item('Estudo aberto','A edição de 2025 está disponível no portal. Em 2026, a página pública acompanha a preparação do lançamento.',button('Ler 2025',road+'web/')+button('Página de 2026',showroom+'?produto=brasil-2026')+button('Vitrine pública',showroom))+
      actions(go('Ver cronograma','lancamentos'),go('Documentos e arquivos','documentacao'));
  }
  function timeline() {
    return launchView.view()+desk.readiness();
  }
  function figures() {
    const m=panel.market;
    return stats(['Avisos do anual',fmt(m.anual),'Interesses ativos'],['Avisos de especiais',fmt(m.editorial),'Interesses ativos'],
      ['Propostas',fmt(m.produtos.reduce((n,p)=>n+p.licencas,0)),'Solicitações abertas'],
      ['Imprensa',fmt(m.produtos.reduce((n,p)=>n+p.imprensa,0)),'Solicitações abertas']);
  }
  const money = cents => (cents/100).toLocaleString('pt-BR',{style:'currency',currency:'BRL'});
  function quote() {
    const count=Number($('quantity').value);
    const annualPrice=$('with-annual').checked?prices.anual:0;
    const separate=Math.floor(count/3)*Math.min(3*prices.especial,prices.trio)+(count%3)*prices.especial+annualPrice;
    const pass=annualPrice?prices.combo:prices.passe;
    $('quote').textContent='Títulos e trios '+money(separate)+' · '+(annualPrice?'Combo':'Passe')+' '+money(pass)+
      (separate===pass?' · Mesmo custo':' · Diferença de '+money(Math.abs(separate-pass))+' a favor '+(separate<pass?'dos títulos e trios':annualPrice?'do combo':'do passe'));
  }
  function simulator() {
    return group('Simulador da coleção 2027 · valores em avaliação',
      item('Proposta interna de 20/12','Valores de referência por conta. Sem venda, reserva ou cobrança. O passe abrange os especiais publicados durante 2027. O estudo anual da temporada de 2027 fica fora destas opções.')+
      stats(...[['Anual 2026','anual'],['Um especial','especial'],['Trio','trio'],['Passe','passe'],['Anual + passe','combo']].map(([name,id])=>[name,money(prices[id]),'Em avaliação']))+
      '<div class="sh-pricing"><label>Especiais de interesse<select id="sh-quantity">'+options(Array.from({length:8},(_,i)=>[i+1,i+1]))+
      '</select></label><label><input type="checkbox" id="sh-with-annual" checked> Incluir o anual de 2026</label><output id="sh-quote" aria-live="polite"></output></div>'+
      item('Cenários complementares','Migração do anual avulso ao combo por '+money(prices.migracao)+'. Na hipótese de elegibilidade ABRACEO, o anual avulso custaria '+money(prices.parceiro)+' e o passe em separado somaria '+money(prices.passe+prices.parceiro)+' com o anual. O benefício não incide no combo.'));
  }
  function commerce() {
    return title('Atendimento comercial','O portal apresenta os estudos. A empresa usa a conta Business para pedir condições e acompanhar a resposta.')+
      figures()+
      item('Propostas de licença','Individual, empresarial ou institucional. O pedido informa o perfil do interessado e o tamanho da equipe.',go('Atender pedidos','clientes')+button('Gestão de convites',library+'?interesse=anual#gestao')+button('Ver formulário',library+'?interesse=anual#licencas'))+
      item('Condições de venda','Preços, número de leitores, prazo de acesso e cobrança ficam pendentes de aprovação. Registrar uma proposta não gera pagamento ou licença.',go('Conferir lançamento','lancamentos'),badge('Venda fechada','warn'))+
      simulator()+
      item('Vitrine do Road Runners','A vitrine pública recebe consultas de empresas. Os preços e a compra continuam indisponíveis.',button('Área de empresas',showroom+'#empresas'));
  }
  function people() {
    return service.entry(false)+title('Clientes e acessos','A biblioteca mostra os direitos da conta. Um convite para a prévia não dá acesso à edição integral.')+
      panel.market.produtos.map(p=>item(p.titulo,p.codigo+' · '+fmt(p.licencas)+' propostas abertas · '+fmt(p.imprensa)+' pedidos de imprensa abertos',button('Gerir acessos',library+'?interesse=anual#gestao'),badge(fmt(p.leitores)+' contas com acesso'))).join('')+
      item('Biblioteca do cliente','Leituras, solicitações, benefícios e outros serviços do Business.',button('Meus estudos',library+'?interesse=anual#biblioteca'))+
      item('Primeiro acesso','Acompanhe convites nominais e representantes dos parceiros.',button('Vouchers',library+'primeiro-acesso/#gestao'));
  }
  function press() {
    return service.entry(true)+title('Imprensa e parceiros','Separe a pauta de um jornalista, a divulgação aberta e os acessos de uma entidade parceira.')+
      item('Materiais públicos','O acervo de 2025 continua no Road Runners. A divulgação de resultados de 2026 aguarda o fechamento e o aceite editorial.',button('Sala de imprensa',road+'imprensa/')+button('Imprensa na vitrine',showroom+'#imprensa'))+
      item('Consulta de imprensa de 2025','Dados recalculados e especial dos 42 km.',button('Principal',road+'imprensa/principal/?ano=2025&fonte=atual')+button('Maratonas',road+'imprensa/maratonas/?ano=2025'))+
      item('Pautas e convites','Acompanhe o pedido e a autorização individual de leitura.',button('Pedidos de imprensa',library+'?interesse=anual#gestao')+button('Ver formulário',library+'?interesse=anual#imprensa'))+
      item('ABRACEO','O primeiro acesso, a prévia e as condições de compra são acompanhados separadamente.',button('Parceria',link('lancamentos')+'#abraceo')+button('Vouchers',library+'primeiro-acesso/#gestao')+button('Prévia restrita',library+'previa-anual/'),badge(panel.partnerready?'Parceria habilitada':'Em preparação'));
  }
  function indicators() {
    return service.indicators()+title('Interesse e acesso','Dados atuais da operação. A mesma conta pode receber os dois avisos ou acessar mais de um produto. Acesso concedido não é venda.')+
      figures()+panel.market.produtos.map(p=>item(p.titulo,fmt(p.leitores)+' contas com acesso ativo · '+fmt(p.licencas)+' propostas abertas · '+fmt(p.imprensa)+' solicitações editoriais abertas','',badge(p.status))).join('')+
      item('Aquisição e conversão','Acompanhe a origem dos acessos no funil do portal. Receita e conversão paga dependem da abertura da venda.',button('Ver funil','/portal/funil/?produto=estudo'))+
      title('Dimensão da edição selecionada')+keyFigures();
  }
  function historySection() {
    return title('Histórico de decisões',panel.scope+' · '+panel.history.length+' registros')+
      (panel.history.length?search('Buscar pessoa, evidência ou item',panel.history.map(r=>filterRow('',log([r]))).join('')):item('Nenhuma revisão registrada nesta referência'));
  }
  function docs() {
    return desk.docs()+title('Documentação do anual','O plano e o mapa ficam em Produção editorial. O parecer preserva o diagnóstico original. Consulte o painel para os números atuais.')+
      item('Parecer editorial · versão 20','172 páginas · uso interno · referência histórica de 19/12/2026',button('Abrir PDF',report)+go('Mapa e plano','editorial'))+
      item('Critérios e fontes','Confira as unidades, o período observado e as limitações da edição.',button('Metodologia',reader('metodologia'))+button('Fontes',reader('fontes'))+button('Notebook',notebook(69)))+
      group('Acervo de lançamento e maratonas · '+Object.keys(files).length+' arquivos',Object.entries(files).map(([id,file])=>
        item(id.replaceAll('-',' '),file,button('Abrir '+file.split('.').pop().toUpperCase(),archive+id))).join(''))+
      historySection();
  }
  function project() {
    const v=plan.find(s=>s.id===vertical[product]);
    const d=product==='brasil-2025'?button('Ler 2025',road+'web/')+button('Recálculo',road+'web/?ano=2025&fonte=atual')+button('Página do PDF',road)+button('Notebook',notebook(54)):
      product==='maratonas'?button('Estudo específico',marathon+'&edicao=atual')+button('Células',notebook(66))+button('Arquivo',archive+'maratonas-completo'):
      '';
    return title(products[product],v?.note||'Registro de acompanhamento deste estudo.')+
      item('Ficha do projeto',v?.state|| (product==='brasil-2025'?'Edição pública':'Anexo do anual de 2026'),d+(v?button('Amostra pública',showroom+'?produto='+product):'')+decision('projeto',products[product]))+
      (product==='tendencias'?piece(panel.assets.find(a=>a.slug==='tendencias-2027'),false):'')+
      (tab!=='inicio'?item(menu[tab],'Esta seção detalhada pertence ao anual de 2026.',go('Ir para o anual',tab,annual)):'')+historySection();
  }
  function render() {
    const renderers={inicio:overview,edicoes:catalog,dados:dataPage,qualidade:quality,editorial,publicacoes:publishing,lancamentos:timeline,
      comercial:commerce,clientes:people,imprensa:press,indicadores:indicators,documentacao:docs};
    $('menu').innerHTML=Object.entries(menu).map(([id,name])=>`<a href="${esc(link(id))}" ${tab===id?'aria-current="page"':''}>${esc(name)}</a>`).join('');
    $('page').innerHTML=product!==annual&&tab!=='edicoes'?project():renderers[tab]();
    $('page').querySelectorAll('[data-search]').forEach(filter);
    if (product===annual) {
      if (tab==='lancamentos') launchView.mount($('page'));
      else if (['clientes','imprensa','indicadores'].includes(tab)) service.mount(tab);
      else desk.jump();
    }
    if ($('checks')) collectChecks();
    if ($('quote')) {
      for (const id of ['quantity','with-annual']) $(id).addEventListener('change',quote);
      quote();
    }
  }
  function setup() {
    const {index}=panel;
    chosen=panel.selected;
    connect();
    $('product').innerHTML=options(Object.entries(products));
    $('product').value=product;
    $('product').disabled=false;
    $('version').innerHTML=product===annual?options([['','Automática · '+ref(index.edicoes.find(e=>e.edicao==index.edicao))],
      ...index.edicoes.flatMap(e=>(e.pacotes||[e.pacote]).map(p=>[e.edicao+'/'+p,e.edicao+'/'+p+' · '+date(e.corte)]))]):options([['','Ficha do estudo']]);
    $('version').disabled=product!==annual;
    if(edition) $('version').value=ref(chosen);
    const dest=product===annual?reader('',false,auto()?null:chosen):
      product==='brasil-2025'?road+'web/':product==='maratonas'?marathon+'&edicao=atual':
      product==='tendencias'?'/estudo/anual/tendencias-2027/':'';
    if(dest) {
      $('read').href=dest;
      $('read').hidden=false;
    }
    const inProgress=index.recente!=index.edicao;
    $('notice').textContent=product===annual?
      (auto()?'Edição automática':'Referência fixa')+' · '+ref(chosen)+' · '+date(chosen.corte)+
      (inProgress?' · Consolidação '+index.recente+' em preparação. A leitura mantém a última edição pronta.':'')+
      (!auto()?' · Manutenção, acessos e lançamento mostram a operação atual.':''):
      'Ficha independente do anual · '+products[product];
    document.title=menu[tab]+' · Central de estudos · Business';
    render();
  }
  $('version').addEventListener('change',e=>{
    const [n='',v='']=e.target.value.split('/');
    location.assign(link(tab,product,n,v));
  });
  $('product').addEventListener('change',e=>location.assign(link('inicio',e.target.value,'','')));
  window.addEventListener('hashchange',()=>{if(desk && tab!=='lancamentos') desk.jump();});
  const url=new URL(location.href);
  tab=url.searchParams.get('aba')||'inicio';
  product=url.searchParams.get('produto')||annual;
  edition=url.searchParams.get('edicao')||'';
  packageId=url.searchParams.get('pacote')||'';
  request('panel').then(data=>{panel=data;setup();}).catch(error=>{
    $('notice').textContent=error.message;
    $('page').innerHTML=actions(go('Abrir edição automática','inicio',annual,'',''),'<button type="button" data-retry>Tentar novamente</button>');
  });
})();
