'use strict';
// A campanha permanece única, inclusive quando o administrador fixa uma edição antiga.
window.StudyLaunch = function ({panel,esc,date,title,badge,item,actions,button,go,reader,notebook,library,archive,road,showroom,request}) {
  const l=panel.launch, audit=panel.audit;
  const tabs=[['cronograma','Cronograma anual'],['abraceo','ABRACEO'],['materiais','Estudo e divulgação']];
  const steps=track=>l.steps.filter(s=>s.track===track).map(s=>{
    const k=esc(s.key);
    return `<article id="etapa-${k}" class="sh-step">
      <details id="painel-${k}">
        <summary><span class="sh-period">${esc(s.day)} · ${esc(s.period)}</span> ${esc(s.title)}
          <span data-step-state></span> <span data-draft class="sh-tag warn" hidden>Não salvo</span>
          <small data-step-owner></small>
        </summary>
        <div class="sh-pad">
          <p>${esc(s.description)}</p>
          <form data-step="${k}" autocomplete="off">
            <div class="sh-owners"><label>Responsável<input id="responsavel-${k}" name="responsible" maxlength="120"></label>
              <label>Prazo da equipe<input type="date" name="due" min="2000-01-01" max="2099-12-31"></label></div>
            <label>Observações e próximos passos<textarea id="observacoes-${k}" name="notes" rows="6" maxlength="2000"></textarea></label>
            <div class="sh-actions"><button class="sh-main" type="submit">Salvar informações</button><small data-updated></small></div>
            <aside class="sh-box" data-conflict hidden><strong>Versão salva pela equipe</strong><p></p>
              <div class="sh-actions"><button type="button" data-load>Usar versão salva</button><button type="button" data-reapply>Salvar meu rascunho</button></div>
            </aside>
            <div class="sh-between sh-validation"><small data-history></small><button type="button" data-validate></button></div>
            <p role="status"></p>
          </form>
        </div>
      </details>
    </article>`;
  }).join('');
  const progress=(track,name)=>`<div class="sh-between sh-progress"><h2>${name}</h2><label><span id="${track}-count"></span>
    <progress id="${track}-progress" aria-labelledby="${track}-count"></progress></label></div>`;
  const maintenance=audit.missing||!audit.complete?'Conferência pendente. Rode a manutenção da base.':
    !audit.ready?(Number(audit.blocked)===1?'Uma regra com bloqueio.':audit.blocked+' regras com bloqueios.')+' Corrija a origem e repita a verificação.':
    !audit.final?'Corte parcial sem bloqueios. Repetir após fechar dezembro.':'Sem bloqueios técnicos. Confira as ressalvas.';
  function view(){
    return title('Lançamento do anual de 2026','Meta de 11 de janeiro de 2027, horário de Brasília, sujeita ao fechamento e à aprovação. O cronograma vale para a campanha atual, mesmo ao consultar outra edição.')+
      `<nav class="sh-actions sh-subnav" aria-label="Lançamentos">${tabs.map(([key,name])=>`<a class="sh-button" href="#${key}">${name}</a>`).join('')}</nav>`+
      `<p>Validar uma etapa registra a conferência da equipe. Publicação, convites e vendas exigem ações separadas. As vendas permanecem fechadas.</p>
      <section id="cronograma" data-track><p>Dezembro de 2026 a janeiro de 2027 · Horário de Brasília</p>${progress('anual','Cronograma anual')}
      ${item('Manutenção da base',maintenance+' Aprovação, antecipação e abertura exigem fechamento e conferência sem bloqueios.',button('Manutenção',notebook(70))+go('Qualidade','qualidade')+go('Comparar arquivos','publicacoes'))}
      ${steps('anual')}</section>
      <section id="abraceo" data-track hidden>${progress('abraceo','Parceria com a ABRACEO')}
      ${item('Proposta para os associados','Prévia antes da divulgação geral e benefício de 50% na futura compra do anual. Combinar o período exclusivo após a aprovação do contrato. A parceria segue em paralelo ao anual.',button('Primeiro acesso',library+'primeiro-acesso/')+button('Vouchers e representantes',library+'primeiro-acesso/#gestao'),badge(panel.partnerready?'Habilitada':'Em preparação'))}
      ${steps('abraceo')}<p>Os 95 vouchers anteriores venceram sem resgate. Acompanhar o contrato aqui mantém a campanha inalterada. Novos convites dependem de aprovação.</p></section>
      <section id="materiais" data-track hidden>${title('Estudo e divulgação','Confira o período até 31/12 e as revisões antes de aprovar cada peça.')}
      ${item('Carga anual e fontes','Conferir os meses disponíveis e as pendências de coleta. Comparar as mesmas datas de 2025 e 2026 nas consultas e nos resultados congelados.',button('Conferir carga','/estudo/anual/carga.cfm')+button('Notebook',notebook(69)))}
      ${item('Estudo completo','Validar capítulos, períodos e entregas da referência selecionada.',button('Ler',reader())+go('Publicações','publicacoes'))}
      ${item('Prévia pública','Conferir a apresentação, o método e as comparações antes de divulgar os resultados.',button('Vitrine',showroom+'?produto=brasil-2026')+button('Hotsite histórico',road+'2026/'))}
      ${item('Imprensa e criadores','Preparar release, convites, legendas, artes e fontes.',button('Sala de imprensa',road+'imprensa/')+go('Pautas','imprensa'))}
      ${item('Biblioteca e convites','Conferir leituras, solicitações e benefícios.',button('Biblioteca',library+'?interesse=anual#biblioteca')+button('Gestão de convites',library+'?interesse=anual#gestao'))}
      <div id="maratonas">${item('Maratonas do Brasil','Arquivo, encarte e estudo específico.',button('Estudo atual',library+'lancamento/maratonas-anual.cfm?ano=2026&edicao=atual')+button('Arquivo de 2026',library+'lancamento/maratonas.cfm?ano=2026'))}</div>
      <details id="historico"><summary>Histórico interno</summary><div class="sh-pad"><p>A edição dos três primeiros trimestres foi encerrada. Os congelamentos e as validações permanecem no arquivo. Apenas o plano anual orienta novos envios.</p>${actions(button('Plano anterior em PDF',archive+'execucao-v7'),go('Acervo','documentacao'))}</div></details></section>`;
  }
  function mount(root) {
    const forms=[...root.querySelectorAll('form[data-step]')];
    const drafts=new Set();
    let busy=false;
    function fill(f,s){
      for(const key of ['responsible','notes','due']) f.elements[key].value=s[key]||'';
      f.dataset.version=String(s.details_version);
      drafts.delete(f);
      f.closest('article').querySelector('[data-draft]').hidden=true;
      f.querySelector('[data-conflict]').hidden=true;
    }
    function refresh(data,saved){
      if(data.release!==l.release) throw Error('O cronograma mudou. Recarregue a página.');
      panel.launch=data;
      for(const [key,n,total] of [['anual',data.completed,data.total],['abraceo',data.partner_completed,data.partner_total]]){
        const progress=root.querySelector('#'+key+'-progress');
        progress.max=total; progress.value=n;
        root.querySelector('#'+key+'-count').textContent=n+' de '+total+' etapas validadas';
      }
      for(const f of forms){
        const s=data.steps.find(x=>x.key===f.dataset.step), row=f.closest('article');
        const status=s.completed?'Validada':s.outdated?'Revisar aprovação':'Pendente';
        row.querySelector('[data-step-state]').innerHTML=badge(status,s.completed?'ok':'warn');
        row.querySelector('[data-step-owner]').textContent=(s.responsible||'Responsável a definir')+(s.due?' · '+date(s.due)+(!s.completed&&s.due<panel.today?' · Prazo vencido':''):'');
        f.querySelector('[data-validate]').textContent=s.completed?'Reabrir etapa':'Validar etapa';
        f.querySelector('[data-history]').textContent=s.author?(s.outdated?'Validação anterior':s.completed?'Validada':'Reaberta')+' por '+s.author+' · '+s.changed_at:'Aguardando validação.';
        f.querySelector('[data-updated]').textContent=s.details_author?'Atualizado por '+s.details_author+' · '+s.details_changed_at:'Plano inicial de 16/12';
        if(saved===f||!drafts.has(f)) fill(f,s);
      }
    }
    async function submit(f,validate){
      if(busy) return;
      const s=panel.launch.steps.find(x=>x.key===f.dataset.step),feedback=f.querySelector('[role=status]');
      if(validate&&drafts.has(f)){feedback.textContent='Salve as alterações antes de validar ou reabrir.';return;}
      const fields=validate?{completed:String(!s.completed),expectedVersion:s.version}:
        {...Object.fromEntries(new FormData(f)),expectedVersion:f.dataset.version};
      busy=true;
      feedback.textContent='Salvando…';
      const controls=[...root.querySelectorAll('form[data-step] button'), ...f.querySelectorAll('input,textarea')];
      controls.forEach(c=>c.disabled=true);
      try{
        const next=await request(validate?'launchValidate':'launchDetails',{release:l.release,step:s.key,...fields});
        refresh(next,validate?null:f);
        feedback.textContent=validate?(s.completed?'Etapa reaberta.':'Validação registrada.'):'Informações salvas para a equipe.';
      }catch(error){
        if(error.data){
          refresh(error.data);
          if(!validate){
            const current=panel.launch.steps.find(x=>x.key===s.key);
            const box=f.querySelector('[data-conflict]');
            box.querySelector('p').textContent=[current.details_author,current.details_changed_at,current.responsible||'A definir',date(current.due),current.notes].filter(Boolean).join('\n');
            box.hidden=false;
          }
        }
        feedback.textContent=error.message;
      }finally{controls.forEach(c=>c.disabled=false);busy=false;}
    }
    for(const f of forms){
      f.addEventListener('input',()=>{
        drafts.add(f);
        f.closest('article').querySelector('[data-draft]').hidden=false;
        f.querySelector('[role=status]').textContent='Alterações não salvas.';
      });
      f.addEventListener('submit',event=>{event.preventDefault();submit(f,false);});
      f.querySelector('[data-validate]').onclick=()=>submit(f,true);
      f.querySelector('[data-load]').onclick=()=>{
        fill(f,panel.launch.steps.find(x=>x.key===f.dataset.step));
        f.querySelector('[role=status]').textContent='Versão da equipe carregada.';
      };
      f.querySelector('[data-reapply]').onclick=()=>{
        f.dataset.version=String(panel.launch.steps.find(x=>x.key===f.dataset.step).details_version);
        f.requestSubmit();
      };
    }
    function show(){
      const anchor=location.hash.slice(1);
      const target=document.getElementById(anchor);
      const active=target?.closest('[data-track]')||root.querySelector('#cronograma');
      root.querySelectorAll('[data-track]').forEach(p=>p.hidden=p!==active);
      root.querySelectorAll('.sh-subnav a').forEach(a=>a.classList.toggle('sh-main',a.hash==='#'+active.id));
      if(target&&active.contains(target)){
        const detail=target.closest('details')||target.querySelector('details');
        if(detail&&target!==active) detail.open=true;
        if(target!==active) target.scrollIntoView({block:'start'});
      }
    }
    refresh(l);
    show();
    window.addEventListener('hashchange',show);
    window.addEventListener('beforeunload',event=>{if(drafts.size||busy){event.preventDefault();event.returnValue=true;}});
  }
  return {view,mount};
};
