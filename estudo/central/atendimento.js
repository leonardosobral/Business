'use strict';
// Atendimento administrativo. A resposta ao leitor, o convite e a revisão interna têm permissões e históricos próprios.
window.StudyClients = function({panel,request,esc,date,title,badge,stats,item,group,options,decision,link,search,filter,fmt}) {
  const status={PENDING:'Recebida',IN_REVIEW:'Em análise',ANSWERED:'Respondida',DECLINED:'Encerrada',INVITED:'Convite emitido',
    ACTIVE:'Ativa',SCHEDULED:'Agendada',REVOKED:'Revogada',SUSPENDED:'Suspensa',EXPIRED:'Expirada'};
  const kinds={PRESS:'Imprensa',COMPANY:'Empresa',PERSONAL:'Individual'};
  const names={LICENSE_GRANT:'Convite concedido',LICENSE_REVOKE:'Licença revogada',SEAT_ASSIGN:'Leitor incluído',SEAT_REVOKE:'Leitor removido'};
  const $=id=>document.getElementById(id);
  function entry(press){
    return `<section id="atendimento">${title(press?'Atendimento à imprensa':'Atendimento e licenças','Campanha atual do anual de 2026. A resposta fica na biblioteca. Responder não envia e-mail nem libera leitura.')}
      <form class="sh-actions" id="sh-clients">
        <label>Pesquisar<input type="search" maxlength="100" name="term" placeholder="Pedido, nome, e-mail ou empresa"></label>
        <label>Canal<select name="kind">${options([['all','Todos'],['PROFISSIONAL','Licenças'],['EDITORIAL','Imprensa']])}</select></label>
        <label>Andamento<select name="bucket">${options([['open','Em aberto'],['closed','Finalizados'],['all','Todos']])}</select></label>
        <button class="sh-main" type="submit">Buscar</button>
      </form>
      <p id="sh-message" role="status"></p><div id="sh-inbox"></div><div id="sh-licenses"></div></section>`;
  }
  function grant(q,a){
    const press=q.kind==='EDITORIAL', company=['EMPRESA','INSTITUICAO'].includes(q.profile);
    if(!['PENDING','INVITED'].includes(q.status))return '';
    if(!a?.ready||!a.releases.length||!panel.readiness?.ready) return '<p>Convites aguardam a aprovação da publicação e a conferência dos acessos.</p>';
    return group(press?'Convidar para o resumo de imprensa':'Conceder licença por convite',`<form class="sh-pad sh-stack" data-op="grantLicense">
      <input type="hidden" name="requestId" value="${esc(q.id)}"><input type="hidden" name="expectedVersion" value="${esc(q.revision_id)}">
      <label>Publicação aprovada<select name="releaseId" required><option value="">Selecione a edição</option>${options(a.releases.filter(x=>x.scope===panel.readiness.scope).map(x=>[x.id,x.scope+' · aprovação '+x.id]))}</select></label>
      ${company?'<div class="sh-owners"><label>ID da conta empresarial<input required name="companyId" inputmode="numeric" pattern="[1-9][0-9]{0,17}"></label><label>Leitores autorizados<input required type="number" name="seats" min="1" max="999999"></label></div><p>O solicitante precisa ser titular ativo da conta empresarial.</p>':'<input name="seats" type="hidden" value="1">'}
      <div class="sh-owners"><label>Primeiro dia<input name="startsOn" type="date" required></label><label>Último dia<input name="expiresOn" type="date" required></label></div>
      ${press?'<label>Embargo até a data de abertura, em Brasília (opcional)<input name="embargoOn" type="date"></label>':''}
      <label class="sh-check"><input type="checkbox" name="allowPdf" value="true">Permitir PDF ${press?'do resumo':'do anual'}</label>
      ${press?'':'<label class="sh-check"><input type="checkbox" name="allowExport" value="true">Permitir exportação de indicadores</label>'}
      <label>Justificativa interna<textarea maxlength="1000" name="note" required></textarea></label>
      <label class="sh-check"><input type="checkbox" required>Conferi a conta, o conteúdo e as datas para este acesso sem cobrança.</label>
      <button type="submit">Conceder acesso por convite</button><p role="status"></p></form>`);
  }
  function inquiry(q,a){
    const key='pedido-'+q.id, label='Pedido '+q.id+' · '+(q.name||q.email);
    const review=q.status==='PENDING'?group('Responder na biblioteca',`<form class="sh-pad sh-stack" data-op="reviewInquiry">
      <input type="hidden" name="requestId" value="${esc(q.id)}"><input type="hidden" name="expectedVersion" value="${esc(q.revision_id)}">
      <label>Andamento<select name="status">${options([['IN_REVIEW','Em análise'],['ANSWERED','Respondida'],['DECLINED','Encerrar sem liberação']])}</select></label>
      <label>Resposta visível ao solicitante<textarea name="note" rows="3" maxlength="1000">${esc(q.reply)}</textarea></label>
      <button type="submit">Atualizar atendimento</button><p role="status"></p></form>`):'';
    return `<article class="sh-box" id="${key}">${item(label,[q.updated,q.email,q.perfil,q.empresa,q.readers&&q.readers+' leitor(es)'].filter(Boolean).join(' · '),decision(key,'Pedido '+q.id),badge(status[q.stage]||status[q.status]))}
      <p>${esc(q.mensagem)}</p>${q.reply?'<p>Última resposta · '+esc(q.reply)+'</p>':''}${review}${grant(q,a)}</article>`;
  }
  function licenses(data,press){
    if(!data.ready)return '<p>A gestão de licenças está em preparação. As leituras anteriores seguem disponíveis.</p>';
    const list=data.licenses.filter(l=>!press||l.kind==='PRESS');
    const history=data.history.filter(r=>!press||list.some(l=>String(l.id)===String(r.accessid)));
    return title('Acessos por convite',list.length+' licenças · '+data.releases.length+' publicações aprovadas. As vendas permanecem fechadas.')+
      (list.length?search('Buscar pessoa, licença ou empresa',list.map(l=>{
        const label='Licença '+l.id+' · '+(l.company||l.name);
        const revoke=l.status==='REVOKED'?'':group('Revogar licença',`<form class="sh-pad sh-stack" data-op="revokeLicense">
          <input type="hidden" name="accessId" value="${esc(l.id)}"><input type="hidden" name="expectedVersion" value="${esc(l.version)}">
          <label>Motivo interno<textarea name="note" maxlength="1000" required></textarea></label>
          <label class="sh-check"><input type="checkbox" required>Confirmo a revogação da licença e dos leitores vinculados.</label>
          <button type="submit">Revogar acesso</button><p role="status"></p></form>`);
        return `<div data-group="" class="sh-box">${item(label,[kinds[l.kind],l.scope,l.name,date(l.startson)+' a '+date(l.expireson),l.embargoon&&'Embargo até '+date(l.embargoon),l.used+'/'+l.seats+' leitores',l.canpdf&&'PDF',l.canexport&&'Exportação'].filter(Boolean).join(' · '),'',badge(status[l.status]||l.status))}${revoke}</div>`;
      }).join('')):'')+group('Histórico recente de acessos',history.map(h=>item((names[h.action]||h.action)+' · '+h.accessid,[h.author,h.changed,h.note].filter(Boolean).join(' · '))).join('')||'<p class="sh-pad">Sem alterações registradas.</p>');
  }
  function indicators(){
    return title('Percurso do leitor','Últimos 30 dias. Cliques e aberturas contam eventos, inclusive repetições. Solicitações são registros no Business. Os dois totais não identificam uma mesma pessoa.')+'<div id="sh-events" role="status">Consultando os indicadores…</div>';
  }
  function metrics(data) {
    const labels={estudo_visita:'Visitas',estudo_leitura:'Leituras',estudo_amostra:'Cliques em PDF',estudo_licenca:'Licenças',estudo_imprensa:'Imprensa',estudo_aviso:'Avisos',estudo_biblioteca:'Biblioteca'};
    const pages=[...new Set(data.portal.map(row=>row.page))];
    const counts=stats(['Pedidos recebidos',fmt(data.submitted),'Anual de 2026'],['Imprensa',fmt(data.press),'Dos pedidos recebidos'],['Com resposta',fmt(data.answered),'Primeira resposta publicada'],['Tempo médio',data.hours==null?'—':fmt(data.hours)+' h','Até a primeira resposta']);
    const portal=pages.length?pages.map(page=>item(page,data.portal.filter(e=>e.page===page).map(e=>(labels[e.action]||e.action)+' · '+fmt(e.total)).join('   |   '))).join(''):
      item('Vitrine do Road Runners',data.portalready?'Ainda não há eventos de produção neste período.':'Coleta indisponível. Confira a integração antes de interpretar os totais.');
    const rights=data.rightsready?title('Licenças vigentes e histórico',fmt(data.readers)+' pessoas distintas com leitura autorizada agora.')+
      data.rights.map(r=>item(kinds[r.kind]+' · '+status[r.status],fmt(r.count)+' licenças · '+fmt(r.seats)+' lugares contratados ou concedidos')).join('')+
      stats(['Leituras e arquivos',fmt(data.deliveries),'Requisições autorizadas em 30 dias'],['Contas leitoras',fmt(data.users),'Pessoas distintas em 30 dias'],['Pedidos pagos',fmt(data.paid),'Criados em 30 dias, sem estorno'],['Estornos',fmt(data.refunds),'De pedidos criados em 30 dias']):'';
    return counts+portal+rights;
  }
  async function mount(tab){
    if(tab==='indicadores'){
      try{$('sh-events').innerHTML=metrics(await request('indicators'));}catch(e){$('sh-events').textContent=e.message;}
      return;
    }
    const form=$('sh-clients'), msg=$('sh-message'), container=$('atendimento');
    const press=tab==='imprensa';
    let page=1,busy=false;
    if(press)form.elements.kind.value='EDITORIAL';
    const focus=location.hash.match(/^#pedido-(\d+)$/);
    if(focus){form.elements.term.value=focus[1];form.elements.bucket.value='all';}
    async function load(){
      const params={...Object.fromEntries(new FormData(form)),page};
      const [result,a]=await Promise.all([request('inquiries',params),request('licenses').catch(()=>null)]);
      const list=result.requests.map(q=>inquiry(q,a)).join('');
      $('sh-inbox').innerHTML=(list||'<p>Nenhuma solicitação para este filtro.</p>')+
        `<div class="sh-actions"><button data-page="-1" ${page===1?'disabled':''}>Anterior</button><span>Página ${page} · ${fmt(result.matches)} solicitações</span><button data-page="1" ${page*25>=result.matches?'disabled':''}>Próxima</button></div>`;
      $('sh-licenses').innerHTML=a?licenses(a,press):'<p>Não foi possível consultar as licenças. Recarregue para tentar novamente.</p>';
      $('sh-licenses').querySelectorAll('[data-search]').forEach(filter);
      if(focus)$('pedido-'+focus[1])?.scrollIntoView({block:'center'});
    }
    async function update(editor){
      if(busy)return;
      busy=true;msg.textContent='Consultando…';
      const submit=editor?.querySelector('button[type=submit]');
      let saved=false;
      try{
        if(editor){
          submit.disabled=true;
          const fields=Object.fromEntries(new FormData(editor));
          await request(editor.dataset.op,fields);
          saved=true;
        }
        await load();
        msg.textContent=saved?'Alteração registrada. Nenhuma mensagem externa foi enviada.':'';
      }catch(e){
        const text=saved?'Registro salvo. Recarregue para atualizar a lista.':e.message;
        msg.textContent=text;
        if(editor)editor.querySelector('[role=status]').textContent=text;
      }finally{if(submit)submit.disabled=false;busy=false;}
    }
    container.addEventListener('submit',e=>{e.preventDefault();if(e.target===form)page=1;update(e.target===form?null:e.target);});
    container.addEventListener('click',e=>{const b=e.target.closest('[data-page]');if(!busy&&b){page+=Number(b.dataset.page);update();}});
    await update();
  }
  return {entry,mount,indicators};
};
