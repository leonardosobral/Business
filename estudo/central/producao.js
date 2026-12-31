'use strict';
// A fila combina situações calculadas e trabalho humano sem alterar a base.
window.StudyDesk = function ({panel,guide,esc,fmt,date,title,badge,item,actions,button,go,reader,group,search,filterRow,decision,last,link,ref,states,labels,chosen}) {
  const latest=()=>panel.history.filter(h=>last(h.item)===h);
  const pending=h=>!['conferido','ressalva'].includes(h.state);
  const current=panel.readiness||{};
  const pinned=ref(chosen)!==ref(panel.index.edicoes.find(e=>e.edicao==panel.index.edicao));
  function queue(snapshot){
    const work=new Map();
    function add(key,name,detail,href,category,id='',step=null) {
      const note=id&&last(id),owner=step?.responsible||note?.owner, due=step?.due||note?.due;
      const late=Boolean(due && due<panel.today);
      work.set(key,{key,name,detail,href,category,id,owner,due,late,priority:category==='Bloqueio'?0:late?1:category==='Fechamento'?2:3});
    }
    if(!panel.audit.complete) add('audit','Conferir manutenção','Verifique as consultas obrigatórias para o corte atual.',link('qualidade'),'Bloqueio');
    for(const r of panel.audit.rules.filter(r=>r.required&&r.current&&r.nivel==='BLOQUEIO'&&+r.total>0)){
      const id='base-'+r.codigo.toLowerCase();
      add(id,r.codigo+' · '+r.regra,[fmt(r.total)+' '+r.unidade,r.acao].filter(Boolean).join(' · '),link('qualidade')+'#'+id,'Bloqueio',id);
    }
    if(!pinned) for(const b of current.blockers||[]){
      const id=b.id.toLowerCase();
      const asset=['resumo','editorial','web'].includes(id);
      const key=asset||/^q\d\d$/.test(id)?id:'';
      add(id,b.label,b.detail,link(asset?'publicacoes':'qualidade')+(key?'#'+key:''),'Fechamento',key);
    }
    for(const q of snapshot?.controles||[]){
      const k=q.id.toLowerCase(), note=last(k);
      if(note&&!pending(note)&&(k!=='q09'||note.state==='conferido')) continue;
      add(k,q.id+' · '+q.title,(states[q.status]||q.status)+' · '+q.summary,reader(q.target,true),'Fechamento',k);
    }
    for(const s of panel.assets){
      const k=s.slug;
      if(ref(s)!==ref(chosen)||!s.web||!s.pdf||last(k)?.stale)
        add(k,labels[k],ref(s)+' · Conferir os materiais da referência '+ref(chosen)+'.',link('publicacoes')+'#'+k,'Publicação',k);
    }
    for(const s of panel.launch.steps.filter(s=>!s.completed)){
      add(s.key,s.title,[s.day,s.period,s.description].join(' · '),link('lancamentos')+'#etapa-'+s.key,s.track==='anual'?'Lançamento':'ABRACEO','',s);
    }
    for(const p of panel.market.produtos.filter(p=>p.codigo==='anual-2026')){
      for(const [n,area,text] of [[p.licencas,'clientes','Consultas de licença'],[p.imprensa,'imprensa','Pedidos de imprensa']])
        if(+n>0) add(area,text,fmt(n)+' em aberto, incluindo respostas em acompanhamento.',link(area)+'#atendimento','Atendimento');
    }
    for(const h of latest().filter(pending)){
      const k=h.item;
      if(work.has(k)) continue;
      const area=/^pedido-/.test(k)?'clientes':/^(q\d|base-|tema-)/.test(k)?'qualidade':
        /^(web|editorial|resumo|tendencias-2027)$/.test(k)?'publicacoes':'editorial';
      add(k,k.toUpperCase()+' · '+states[h.state],h.evidence,link(area)+'#'+k,'Revisão',k);
    }
    const rows=[...work.values()].sort((a,b)=>a.priority-b.priority||(a.due||'9999').localeCompare(b.due||'9999'));
    const filters=[['','Toda a fila'],['late','Vencidas'],['unassigned','Sem responsável'],...[...new Set(rows.map(x=>x.category))].map(x=>[x,x])];
    return title('Fila de pendências',ref(chosen)+' · '+rows.length+' itens · '+rows.filter(r=>r.late).length+' vencidos. Base, cronograma e atendimento são atuais. As revisões pertencem à edição selecionada.')+
      group('Consultar e filtrar a fila ('+rows.length+')',search('Buscar por responsável, tarefa ou prazo',rows.map(r=>{
        const tags=[r.category,r.late?'late':'',!r.owner?'unassigned':''].join('|');
        return filterRow(tags,item(r.name,[r.owner||'Sem responsável',r.due&&date(r.due),r.late&&'Prazo vencido'].filter(Boolean).join(' · ')+'\n'+r.detail,
          button('Resolver',r.href)+(r.id?decision(r.id,r.name):''),badge(r.category,r.priority<2?'warn':'')));
      }).join(''),filters));
  }
  function readiness(full=false){
    if(!current.scope) return '';
    const problems=current.blockers||[];
    const log=(current.approvals||[]).map(a=>item(a.step+' · '+a.scope,[a.changed,a.author,a.signature&&'Versão '+a.signature.slice(0,12)].filter(Boolean).join(' · '),'',badge(a.completed?'Validada':'Reaberta'))).join('');
    return title('Condições de aprovação',current.scope+' · '+(current.ready?'Pré-requisitos conferidos. A divulgação exige decisão da equipe.':(problems.length===1?'Uma pendência':problems.length+' pendências')+' para aprovar a publicação.'))+
      (problems.length?group('O que falta conferir',problems.map(b=>item(b.label,b.detail,'',badge(b.id,'warn'))).join(''),full):'')+
      (full?group('Identificação dos materiais',panel.assets.map(s=>item(labels[s.slug]+' · '+ref(s),'HTML · '+(s.webhash||'indisponível')+'\nPDF · '+(s.pdfhash||'indisponível'))).join('')+item('Assinatura do conjunto',current.signature||'Aguardando arquivos'))+
        group('Histórico das aprovações',log||'<p class="sh-pad">Nenhuma aprovação nesta referência.</p>'):'');
  }
  function subitems(){
    return group('Subitens do plano · '+guide.detail.length,search('Buscar código, tema ou critério',guide.detail.map(d=>{
      const name='Item '+d.id, key='sub-'+d.id.replace('.','-');
      return filterRow('',item(name,d.text,(d.anchor?button('Abrir análise',reader(d.anchor)):'')+decision(key,name),badge(d.done?'Entregue no plano':'Pendente no plano')));
    }).join('')))+
      group('Organização e distribuição · etapas 18 a 27',guide.operations.map(([code,name,status,next])=>item(code.slice(2)+' · '+name,next,decision('operacao-'+code.slice(2),name),badge(status))).join(''));
  }
  function docs(){
    const sections=guide.sections.map(([name,lines])=>filterRow('',group(name,'<div class="sh-pad">'+lines.map(line=>'<p>'+esc(line)+'</p>').join('')+'</div>'))).join('');
    const notes=guide.notes.map(n=>filterRow('',group(n.title,item(n.file,n.intro.join('\n\n')+'\n'+n.topics.join(' · '))))).join('');
    const hist=[...guide.history].reverse().map(([day,what,detail,next])=>filterRow('',item(what,detail+'\n'+next,'',badge(day)))).join('');
    return title('Memória editorial','As referências históricas preservam o corte original. A fila e a qualidade mostram o andamento da edição escolhida.')+
      group('Plano, critérios e decisões editoriais',search('Buscar no plano',sections))+
      group('Notas técnicas e fontes · '+guide.notes.length,search('Buscar método ou arquivo',notes))+
      group('Histórico das entregas · '+guide.history.length,search('Buscar entrega ou decisão',hist));
  }
  function jump(){
    const key=location.hash.slice(1);
    if(!key||!/^[a-z0-9_-]+$/.test(key)) return;
    const target=document.getElementById(key)||document.querySelector('#sh-page [data-item="'+key+'"]');
    if(!target||!document.getElementById('sh-page').contains(target))return;
    for(let n=target;n;n=n.parentElement) if(n.tagName==='DETAILS') n.open=true;
    target.scrollIntoView({block:'center'});
  }
  return {queue,readiness,subitems,docs,jump};
};
