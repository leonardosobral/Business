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

  function selectTab() {
    const active=tabs.find(link=>!link.hidden && link.hash===location.hash) || (document.body.dataset.tab==='especiais' ? $('#special-link') : $('#annual-link'));
    for(const link of tabs) {
      const selected=link===active;
      $(link.hash).hidden=!selected;
      link.setAttribute('aria-selected',String(selected));
      link.tabIndex=selected?0:-1;
    }
    $('#partner').hidden=active.id!=='annual-link';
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
    $('#archive-link').hidden=!canRead(archive);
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

    $('#admin-link').hidden=!admin;
    selectTab();
    if(admin)await renderAdmin(products);
  }

  async function renderAdmin(products) {
    const data=await api('adminOverview');
    const campaigns=data.campaigns||[],requests=data.requests||[],vouchers=data.vouchers||[],accesses=data.accesses||[];
    const metrics=[['Interesse no anual',data.metrics.annual_interests],['Leitores com acesso',data.metrics.active_readers],
      ['Pedidos em análise',data.metrics.pending_requests],['Vouchers dentro do prazo',data.metrics.ready_vouchers]];
    $('#metrics').replaceChildren(...metrics.map(([title,value])=>{
      const block=el('div',undefined,'metric');
      block.append(el('b',value),el('span',title));
      return block;
    }));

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

    $('#admin-requests').replaceChildren(...requests.map(q=>{
      const r=row('#'+q.id+' · '+(q.name||q.nome||q.email||''),(labels[q.status]||q.status)+' · '+(labels[q.kind]||q.kind)+' · '+q.empresa+' · '+q.perfil);
      r.append(el('p',q.email||''),el('p',q.mensagem||''));
      if(q.status==='PENDING')r.append(actionButton('Encerrar sem convite','adminDeclineRequest',{requestId:q.id,note:'Pedido encerrado pela revisão administrativa.'}));
      return r;
    }));
    if(!requests.length)$('#admin-requests').append(el('p','Nenhum pedido recebido.','muted'));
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
  refresh().catch(err=>notice(err.message,true));
})();
