(() => {
  'use strict';
  const $=s=>document.querySelector(s), status=$('#status');
  const labels={DRAFT:'Rascunho',ACTIVE:'Ativo',PAUSED:'Pausado',CLOSED:'Encerrado',READY:'Pronto para resgate',REDEEMED:'Resgatado',REVOKED:'Revogado',PENDING:'Em análise',INVITED:'Convite emitido',DECLINED:'Não aprovado',ELIGIBLE:'Elegível',WITHDRAWN:'Retirado',PROFISSIONAL:'Profissional',EDITORIAL:'Editorial'};
  const el=(tag,text,cls)=>{const n=document.createElement(tag);if(text!==undefined)n.textContent=String(text);if(cls)n.className=cls;return n};
  function notice(message,error=false){status.textContent=message;status.className='status visible'+(error?' error':'');}
  async function api(action,fields={}){const response=await fetch('api.cfm',{method:'POST',credentials:'same-origin',cache:'no-store',headers:{'Content-Type':'application/x-www-form-urlencoded'},body:new URLSearchParams({action,csrf:$('#csrf').value,...fields})});let result;try{result=await response.json()}catch{throw Error('O serviço está indisponível. Recarregue a página e tente novamente.')};if(!response.ok||!result.ok)throw Error(result.message||'Não foi possível concluir.');return result.data;}
  const row=(title,detail)=>{const n=el('div',undefined,'row');n.append(el('strong',title),el('small',detail));return n};
  const actionButton=(text,action,fields)=>{const b=el('button',text,'secondary');b.type='button';b.addEventListener('click',async()=>{b.disabled=true;try{await api(action,fields);notice('Alteração registrada.');await refresh()}catch(err){notice(err.message,true);b.disabled=false}});return b};

  const archivedCode='previa-2026-q3', annualPreviewCode='previa-anual-2026';
  const tabs=[...document.querySelectorAll('.tabs a')];
  const truth=value=>value===true || value===1 || value==='1' || value==='true';
  const canRead=product=>product?.status==='ACTIVE' && truth(product.can_read ?? product.allowed);

  const annualCode='anual-2026';
  const reviewLabels={PENDING:'Recebida',IN_REVIEW:'Em análise',ANSWERED:'Respondida',DECLINED:'Encerrada sem liberação',INVITED:'Convite emitido'};
  const inquiry=$('#inquiry');
  const fields=inquiry.elements;
  let selectedInquiry=null;

  // The allowlisted login redirects deliberately drop fragments.
  try {
    const saved=JSON.parse(sessionStorage.getItem('rr-study-return'));
    sessionStorage.removeItem('rr-study-return');
    if(!location.hash && Array.isArray(saved) && Date.now()-saved[1]>=0 && Date.now()-saved[1]<300000 &&
       (saved[0]==='#imprensa' || tabs.some(t=>t.hash===saved[0])))history.replaceState(null,'',saved[0]);
  } catch(ignore){}

  function readerCountFields(){
    const personal=fields.profile.value==='INDIVIDUAL';
    const press=fields.profile.value==='IMPRENSA';
    $('#company-label span').textContent=press?'Veículo ou canal':'Empresa ou instituição';
    $('#company-label').hidden=fields.company.disabled=personal;
    $('#readers-label').hidden=fields.readers.disabled=personal;
  }
  fields.profile.addEventListener('change',readerCountFields);

  function showInquiryForm(entry) {
    const profile=location.hash==='#imprensa'?'IMPRENSA':entry?.profile;
    fields.profile.value=['EMPRESA','INSTITUICAO','INDIVIDUAL','IMPRENSA'].includes(profile)?profile:'EMPRESA';
    fields.company.value=entry?.empresa||'';
    fields.readers.value=entry?.readers||1;
    fields.purpose.value=entry?.mensagem||'';
    readerCountFields();
    $('#inquiry-cancel').hidden=!entry;
    inquiry.querySelector('button').textContent=entry?'Reenviar solicitação':'Enviar solicitação';
    inquiry.querySelector('.inline-notice').textContent='';
    inquiry.hidden=false;
  }
  function renderInquiry(entry) {
    selectedInquiry=entry||null;
    const current=$('#inquiry-current');
    current.replaceChildren();
    current.hidden=!entry;
    inquiry.hidden=!!entry;
    if(!entry){showInquiryForm(null);return}
    const title='Solicitação '+entry.id+' · '+(reviewLabels[entry.stage]||reviewLabels[entry.status]||entry.status);
    const detail=[entry.perfil,entry.empresa,entry.updated].filter(Boolean).join(' · ');
    current.append(el('b',title),el('p',detail,'muted'),el('p',entry.mensagem,'copy'));
    if(entry.reply)current.append(el('strong','Resposta da equipe'),el('p',entry.reply,'copy'));
    if(entry.status!=='INVITED'){
      current.append(el('p','Há uma solicitação por conta para esta edição. Para mudar de modalidade ou acrescentar outra necessidade, edite o texto e reenvie. A equipe vai reavaliar o pedido.','muted'));
      const edit=el('button',entry.status==='DECLINED'?'Reabrir solicitação':'Editar solicitação','secondary');
      edit.type='button';
      edit.addEventListener('click',()=>{showInquiryForm(entry);fields.profile.focus()});
      current.append(edit);
    }
  }
  $('#inquiry-cancel').addEventListener('click',()=>{inquiry.hidden=true;$('#inquiry-current button')?.focus()});
  inquiry.addEventListener('submit',async event=>{
    event.preventDefault();
    const msg=inquiry.querySelector('.inline-notice'),button=inquiry.querySelector('button');
    if(button.disabled)return;
    const personal=fields.profile.value==='INDIVIDUAL';
    const payload={profile:fields.profile.value,company:personal?'':fields.company.value.trim(),
      readers:personal?'1':fields.readers.value,purpose:fields.purpose.value.trim()};
    if(!payload.purpose||(!personal&&!payload.company)){msg.textContent='Preencha os campos obrigatórios.';return}
    button.disabled=$('#inquiry-cancel').disabled=true;
    msg.textContent='Registrando solicitação…';
    let saved=false;
    try{
      const result=await api('annualInquiry',{message:JSON.stringify(payload),requestId:selectedInquiry?.id||'0',expectedVersion:selectedInquiry?.revision_id||'0'});
      saved=true;
      await refresh();
      notice('Solicitação '+result.id+' registrada. Acompanhe a resposta em Licenças e imprensa.');
      $('#status').scrollIntoView({block:'nearest'});
    }catch(err){
      const text=saved?'Solicitação registrada. Recarregue a página para conferir.':err.message;
      msg.textContent=text;
      notice(text,true);
    }finally{
      button.disabled=$('#inquiry-cancel').disabled=false;
    }
  });

  const delivery=$('#my-deliveries'), deliveryList=$('#delivery-list');
  const deliveryFeedback=$('#delivery-feedback'), retryLicenses=$('#delivery-retry');
  let priorReadings=false, licensesLoaded=false, licensesBusy=false, privateReads=false;
  function accessSummary() {
    $('#my-access').textContent=priorReadings||privateReads
      ?'As leituras liberadas são pessoais. Abra a aba Licenças e imprensa para ver benefícios e solicitações.'
      :licensesLoaded?'Se recebeu um convite, confirme a vigência e o e-mail da sua conta.':'';
  }
  function reference(grant) {
    const match=/^anual-2026\/(\d+)\/(\d+)$/.exec(grant.scope);
    const date=String(grant.expiresOn).split('-').reverse().join('/');
    return (match?'Edição '+match[1]+' · pacote '+match[2]+' · ':'')+'Válido até '+date;
  }
  function readingCard(grant){
    const press=grant.kind==='PRESS';
    const card=row('O Brasil que Corre Provas 2026', (press?'Resumo de imprensa':'Estudo completo')+' · '+reference(grant));
    const links=el('div',undefined,'book-actions'), target='/estudos/entrega/?id='+grant.releaseId;
    const link=(text,format)=>{
      const a=el('a',text,format?'':'button');
      a.href=target+(format?'&formato='+format:'');
      if(format)a.download='';
      links.append(a);
    };
    link(press?'Ler resumo':'Ler estudo');
    if(truth(grant.canPdf))link('Baixar PDF','pdf');
    if(!press && truth(grant.canExport)){
      link('Indicadores em CSV','export');
      link('Indicadores em JSON','dados');
    }
    card.append(links);
    return card;
  }
  function teamCard(license) {
    const card=row(license.company, 'O Brasil que Corre Provas 2026 · '+reference(license));
    const target={accessId:license.id,expectedVersion:license.version};
    card.append(el('p','Lugares ocupados · '+license.used+' de '+license.seats));
    for(const person of license.members) {
      const entry=el('details');
      entry.append(el('summary',person.name+(person.email?' · '+person.email:'')));
      const revoke=el('button','Retirar acesso','secondary');
      revoke.type='submit';
      revoke.setAttribute('aria-label','Retirar acesso de '+person.name);
      const removeForm=el('form'), verify=el('label',undefined,'check'), check=el('input');
      check.type='checkbox';check.required=true;
      verify.append(check,' Confirmo a retirada deste acesso e a liberação da vaga.');
      removeForm.append(verify,revoke);
      removeForm.addEventListener('submit',event=>{
        event.preventDefault();
        check.checked=false;
        loadLicenses('revokeSeat',{...target,code:person.id});
      });
      entry.append(removeForm);
      card.append(entry);
    }
    if(license.used<license.seats) {
      const form=el('form'), label=el('label','E-mail do integrante da empresa');
      const email=el('input'), assign=el('button','Atribuir acesso');
      email.name='email'; email.type='email'; email.required=true; email.maxLength=256;
      email.autocomplete='off'; assign.type='submit';
      label.append(email);
      form.append(el('p','Use o e-mail de uma conta vinculada à empresa. Para ler, atribua um lugar também ao seu e-mail.','muted'),label,assign);
      form.addEventListener('submit',event=>{
        event.preventDefault();
        loadLicenses('assignSeat',{...target,email:email.value.trim()});
      });
      card.append(form);
    }
    return card;
  }
  async function loadLicenses(action='myLicenses',params={}) {
    if(licensesBusy)return;
    licensesBusy=true;
    const editing=action!=='myLicenses', manual=editing||!retryLicenses.hidden;
    delivery.setAttribute('aria-busy','true');
    delivery.querySelectorAll('input,button').forEach(n=>n.disabled=true);
    try {
      // Os nomes de chaves podem variar com a configuração de serialização do ColdFusion.
      const fields={releaseid:'releaseId',expireson:'expiresOn',canpdf:'canPdf',canexport:'canExport'};
      const normalize=value=>Array.isArray(value)?value.map(normalize):value&&typeof value==='object'
        ?Object.fromEntries(Object.entries(value).map(([k,v])=>[fields[k.toLowerCase()]||k.toLowerCase(),normalize(v)])):value;
      const result=normalize(await api(action,params));
      if(!truth(result?.ready)||!Array.isArray(result.readings)||!Array.isArray(result.managed))throw Error('Indisponível');
      const readings=result.readings.filter(g=>/^[1-9]\d{0,17}$/.test(g.releaseId)&&['PERSONAL','COMPANY','PRESS'].includes(g.kind));
      const cards=[...readings.map(readingCard),...result.managed.map(teamCard)];
      deliveryList.replaceChildren(...cards);
      privateReads=readings.length>0;
      licensesLoaded=true;
      delivery.hidden=!cards.length&&!manual;
      retryLicenses.hidden=true;
      deliveryFeedback.textContent=editing?(action==='assignSeat'?'Acesso atribuído.':'Lugar liberado.'):
        manual?(cards.length?'Licenças atualizadas.':'Não há licenças disponíveis nesta conta.'):'';
    } catch(err) {
      delivery.hidden=false;
      deliveryFeedback.textContent=editing && !(err instanceof TypeError) ? err.message :
        'Não foi possível confirmar as licenças. Atualize antes de continuar.';
      retryLicenses.hidden=false;
    } finally {
      licensesBusy=false;
      delivery.setAttribute('aria-busy','false');
      delivery.querySelectorAll('input,button').forEach(n=>n.disabled=false);
      accessSummary();
      if(manual && !$('#biblioteca').hidden)deliveryFeedback.focus();
    }
  }
  retryLicenses.addEventListener('click',()=>loadLicenses());

  function renderLibrary(current,archive,preview,granted,benefit) {
    const hasArchive=canRead(archive),hasPreview=canRead(preview);
    $('#archive-panel').hidden=!hasArchive;
    $('#my-preview').hidden=!granted&&!hasPreview;
    $('#my-preview-status').textContent=$('#preview-status').textContent;
    setReader('#my-preview-link',hasPreview,'/estudos/previa-anual/');
    priorReadings=hasArchive||hasPreview;
    accessSummary();
    const rights=$('#my-entitlements');
    rights.replaceChildren();
    for(const grant of current.accesses||[]) {
      const state=grant.status==='ACTIVE'
        ?(canRead(current.products.find(p=>p.codigo===grant.produto_codigo))?'Leitura disponível':'Aguardando publicação')
        :(labels[grant.status]||grant.status);
      rights.append(row(grant.titulo,state));
    }
    if(benefit)rights.append(row('Desconto de 50% na edição anual de 2026','Benefício registrado. O acesso à íntegra depende da compra.'));
    if(!rights.childElementCount)rights.append(el('p','Nenhum convite resgatado ou benefício registrado nesta conta.','muted'));
    const active=(current.requests||[]).find(q=>q.produto_codigo===annualCode);
    $('#inquiry-link').textContent=active?'Acompanhar solicitação →':'Solicitar proposta →';
    renderInquiry(active);
    showInterest();
  }
  function showInterest() {
    const enabled=$('#interest input').checked;
    $('#my-interest').textContent=enabled?'Você já escolheu receber o aviso de lançamento por e-mail. A venda ainda não começou.':'Acompanhe o lançamento ou solicite uma proposta para você ou sua equipe.';
    $('#notice-link').textContent=enabled?'Rever preferência':'Aviso de lançamento';
  }
  function adminInquiry(q) {
    const detail=[q.perfil,q.empresa,q.updated,reviewLabels[q.stage]||reviewLabels[q.status],q.reviewer?'Responsável · '+q.reviewer:''].filter(Boolean).join(' · ');
    const block=row('Solicitação '+q.id+' · '+(q.name||q.email),detail);
    block.append(el('p',q.email),el('p',q.mensagem,'copy'));
    if(q.reply)block.append(el('strong','Resposta publicada'),el('p',q.reply,'copy'));
    if(q.status!=='PENDING')return block;
    const editor=el('details'),form=el('form');
    editor.append(el('summary','Atualizar atendimento'));
    const progress=el('label','Andamento'),select=el('select');
    for(const key of ['IN_REVIEW','ANSWERED','DECLINED']){
      const option=el('option',reviewLabels[key]);
      option.value=key;
      select.append(option);
    }
    progress.append(select);
    const label=el('label','Resposta visível ao solicitante'),reply=el('textarea');
    reply.maxLength=1000;reply.rows=3;reply.value=q.reply||'';
    label.append(reply);
    const button=el('button','Registrar na biblioteca'),msg=el('p','','inline-notice');
    msg.setAttribute('role','status');
    form.append(progress,label,el('p','Use somente informações destinadas ao leitor. Você ficará como responsável por esta atualização.','muted'),button,msg);
    form.addEventListener('submit',async event=>{
      event.preventDefault();
      if(button.disabled)return;
      if(select.value!=='IN_REVIEW'&&!reply.value.trim()){msg.textContent='Escreva a resposta antes de registrar.';return}
      button.disabled=true;
      let saved=false;
      try{
        await api('reviewAnnualInquiry',{requestId:q.id,expectedVersion:q.revision_id,status:select.value,note:reply.value.trim()});
        saved=true;
        const latest=await api('adminOverview');
        const updated=(latest.requests||[]).find(r=>r.id===q.id);
        if(!updated)throw Error();
        const replacement=adminInquiry(updated);
        const updatedMsg=el('p','Atendimento atualizado. A resposta está disponível na biblioteca.','inline-notice');
        updatedMsg.tabIndex=-1;
        replacement.append(updatedMsg);
        block.replaceWith(replacement);
        updatedMsg.focus();
        renderMetrics(latest.metrics);
      }catch(err){
        msg.textContent=saved?'Atendimento atualizado. Recarregue para conferir.':err.message;
        button.disabled=saved;
      }
    });
    editor.append(form);
    block.append(editor);
    return block;
  }

  function selectTab() {
    const hash=location.hash==='#imprensa'?'#licencas':location.hash;
    if (location.hash==='#imprensa' && !selectedInquiry){fields.profile.value='IMPRENSA';readerCountFields()}
    const active=tabs.find(link=>!link.hidden && link.hash===hash) || (document.body.dataset.tab==='especiais' ? $('#special-link') : $('#annual-link'));
    for(const link of tabs) {
      const selected=link===active;
      $(link.hash).hidden=!selected;
      link.setAttribute('aria-selected',String(selected));
      link.tabIndex=selected?0:-1;
    }
    $('#partner').hidden=active.id!=='annual-link';
    // Uma falha nas licenças não bloqueia as prévias, o acervo nem as solicitações.
    if(active.id==='archive-link' && !licensesLoaded)loadLicenses();
    const nav=$('.tabs');
    if(active.offsetLeft<nav.scrollLeft || active.offsetLeft+active.offsetWidth>nav.scrollLeft+nav.clientWidth)nav.scrollLeft=active.offsetLeft-16;
  }

  $('.tabs').setAttribute('role','tablist');
  for(const link of tabs) {
    link.setAttribute('role','tab');
    link.setAttribute('aria-controls',link.hash.slice(1));
    $(link.hash).setAttribute('role','tabpanel');
    $(link.hash).setAttribute('aria-labelledby',link.id);
    link.addEventListener('click',event=>{
      event.preventDefault();
      if(link.hidden)return;
      history.replaceState(null,'',link.hash);
      selectTab();
    });
    link.addEventListener('keydown',event=>{
      if(!['ArrowLeft','ArrowRight','Home','End'].includes(event.key))return;
      event.preventDefault();
      const available=tabs.filter(a=>!a.hidden),i=available.indexOf(link);
      const next=event.key==='Home'?available[0]:event.key==='End'?available.at(-1):
        available[(i+(event.key==='ArrowRight'?1:available.length-1))%available.length];
      next.click();
      next.focus();
    });
  }
  window.addEventListener('hashchange',selectTab);

  function setReader(selector,allowed,target) {
    const link=$(selector);
    link.hidden=!allowed;
    if(allowed)link.href=target;
    else link.removeAttribute('href');
  }

  async function refresh() {
    const current=await api('dashboard');
    const admin=truth(current.user.is_admin);
    $('#identity').textContent='Conta pessoal · '+current.user.name+' · '+current.user.email;

    const products=current.products||[];
    const archive=products.find(p=>p.codigo===archivedCode);

    setReader('#read-link',canRead(archive),'/estudos/leitor/?ano=2026');

    const preview=products.find(p=>p.codigo===annualPreviewCode);
    const granted=(current.accesses||[]).some(a=>a.produto_codigo===annualPreviewCode && a.status==='ACTIVE');
    $('#preview-panel').hidden=!granted && !canRead(preview);
    $('#preview-status').textContent=canRead(preview)
      ?'A prévia está disponível para sua conta. O estudo completo é vendido separadamente.'
      :'Seu acesso está registrado. Você poderá abrir a prévia aqui assim que ela for publicada.';
    setReader('#preview-link',canRead(preview),'/estudos/previa-anual/');

    $('#interest input').checked=(current.interests||[]).some(i=>i.kind==='ANUAL' && i.status==='ACTIVE');
    const special=$('#editorial-interest');
    if(special){
      special.querySelector('input').checked=(current.interests||[]).some(i=>i.kind==='EDITORIAL' && i.status==='ACTIVE');
      special.querySelector('input').disabled=special.querySelector('button').disabled=false;
    }
    const benefit=(current.benefits||[]).find(b=>b.status==='ELIGIBLE' && b.produto_codigo==='anual-2026' && Number(b.percentual)===50);
    $('#benefits').replaceChildren();
    if(benefit) {
      const note=el('div',undefined,'benefit');
      note.append(el('b','Você tem 50% de desconto na compra do anual.'),
        el('p','Seu benefício está registrado para a edição anual de 2026. A leitura completa depende da compra. As datas e o prazo de uso serão divulgados quando confirmados.'));
      $('#benefits').append(note);
    }

    renderLibrary(current,archive,preview,granted,benefit);
    $('#admin-link').hidden=!admin;
    selectTab();
    if(admin)try{await renderAdmin(products)}catch(err){$('#admin-inquiries').textContent=err.message}
  }

  function renderMetrics(summary) {
    const metrics=[['Interesse no anual',summary.annual_interests],['Leitores com acesso',summary.active_readers],
      ['Pedidos em análise',summary.pending_requests],['Vouchers dentro do prazo',summary.ready_vouchers]];
    $('#metrics').replaceChildren(...metrics.map(([title,value])=>{
      const block=el('div',undefined,'metric');
      block.append(el('b',value),el('span',title));
      return block;
    }));
  }

  async function renderAdmin(products) {
    const data=await api('adminOverview');
    const campaigns=data.campaigns||[],requests=data.requests||[],vouchers=data.vouchers||[],accesses=data.accesses||[];
    renderMetrics(data.metrics);
    const annualRequests=requests.filter(q=>q.produto_codigo===annualCode);
    $('#admin-inquiries').replaceChildren(...annualRequests.map(adminInquiry));
    if(!annualRequests.length)$('#admin-inquiries').append(el('p','Nenhuma solicitação do anual na lista mais recente.','muted'));

    $('#campaigns').replaceChildren();
    $('#archived-campaigns').replaceChildren();
    for(const c of campaigns) {
      const archived=c.produto_codigo===archivedCode;
      const active=c.status==='ACTIVE';
      const benefit=Number(c.beneficio_percentual);
      const r=row(c.titulo,(labels[c.status]||c.status)+' · '+(benefit?benefit+'% na compra do anual':'Sem desconto automático'));
      // Admins have dashboard read permission only for published, active products.
      const published=canRead(products.find(p=>p.codigo===c.produto_codigo));
      if(archived) {
        r.append(el('p','Edição arquivada. Emissão de convites e novos resgates encerrados.','muted'));
      } else if(c.codigo==='abraceo-anual-2026') {
        r.append(el('p','Convites por empresa no primeiro acesso. A parceria segue uma agenda própria.','muted'));
      }
      if(!archived && !published)r.append(el('p','Aguardando publicação da leitura.','muted'));
      if(active || (!archived && published && c.status!=='CLOSED')) {
        r.append(actionButton(active?'Pausar campanha':'Ativar campanha','adminCampaign',{
          campaignId:c.id,status:active?'PAUSED':'ACTIVE',expectedVersion:c.version,note:'Alteração pela gestão de estudos.'
        }));
      }
      $(archived?'#archived-campaigns':'#campaigns').append(r);
    }
    if(!$('#campaigns').childElementCount)$('#campaigns').append(el('p','Nenhuma campanha anual cadastrada.','muted'));

    const archivedRequests=requests.filter(q=>q.produto_codigo!==annualCode);
    $('#admin-requests').replaceChildren(...archivedRequests.map(q=>{
      const r=row('#'+q.id+' · '+(q.name||q.nome||q.email||''),(labels[q.status]||q.status)+' · '+(labels[q.kind]||q.kind)+' · '+q.empresa+' · '+q.perfil);
      r.append(el('p',q.email||''),el('p',q.mensagem||''));
      if(q.status==='PENDING')r.append(actionButton('Encerrar sem convite','adminDeclineRequest',{requestId:q.id,note:'Pedido encerrado pela revisão administrativa.'}));
      return r;
    }));
    if(!archivedRequests.length)$('#admin-requests').append(el('p','Nenhum pedido recebido.','muted'));
    $('#admin-vouchers').replaceChildren(...vouchers.map(v=>{
      const state=v.status==='READY' && truth(v.expired)?'Vencido':labels[v.status]||v.status;
      const r=row('Voucher #'+v.id+' · '+v.email_destinatario,state+' · '+(v.campanha||v.campanha_titulo||'Campanha #'+v.campanha_id)+' · Prazo '+(v.expira_em||''));
      if(v.status!=='REVOKED')r.append(actionButton('Revogar convite e benefício','adminRevokeVoucher',{voucherId:v.id,note:'Revogado pela gestão de convites.'}));
      return r;
    }));
    if(!vouchers.length)$('#admin-vouchers').append(el('p','Nenhum voucher emitido.','muted'));
    $('#admin-accesses').replaceChildren(...accesses.map(a=>{
      const r=row('Acesso #'+a.id+' · '+(a.email||a.usuario_id),[a.titulo,labels[a.status]||a.status].filter(Boolean).join(' · '));
      if(a.status==='ACTIVE')r.append(actionButton('Revogar leitura e benefício','adminRevokeAccess',{accessId:a.id,note:'Revogado pela gestão de convites.'}));
      return r;
    }));
    if(!accesses.length)$('#admin-accesses').append(el('p','Nenhum acesso registrado.','muted'));
  }

  function bindInterest(id,kind,confirmation) {
    const form=$(id);
    if(!form)return;
    form.addEventListener('submit',async event=>{
      event.preventDefault();
      const input=form.querySelector('input'),button=form.querySelector('button');
      button.disabled=input.disabled=true;
      try {
        await api('interest',{kind,enabled:String(input.checked)});
        if(kind==='ANUAL')showInterest();
        notice(input.checked?confirmation:'Preferência atualizada. Você não receberá estes avisos.');
      } catch(err) {
        notice(err.message,true);
      } finally {
        button.disabled=input.disabled=false;
      }
    });
  }
  bindInterest('#interest','ANUAL','Interesse registrado. Você receberá o aviso do estudo anual.');
  bindInterest('#editorial-interest','EDITORIAL','Preferência registrada. Você receberá os avisos dos especiais.');
  document.querySelectorAll('.study-library main a[href^="#"]:not(.tabs a)').forEach(link=>{
    link.addEventListener('click',event=>{
      const tab=tabs.find(t=>t.hash===link.hash&&!t.hidden);
      if(!tab)return;
      event.preventDefault();
      tab.click();
      tab.focus();
    });
  });
  refresh().catch(err=>notice(err.message,true));
})();
