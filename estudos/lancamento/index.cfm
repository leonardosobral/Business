<cfprocessingdirective pageencoding="utf-8"/>
<cfinclude template="_admin.cfm"/>
<cfset launchChecklist=studyService.adminLaunchChecklist(studyActor)/>
<cftry>
  <cfset launchMaintenance=new estudo.includes.StudyMaintenance().summary()/>
  <cfcatch type="any"><cfset launchMaintenance={complete=false,ready=false,blocked=0,final_cut=false}/></cfcatch>
</cftry>
<!doctype html>
<cfinclude template="/includes/estrutura/business_html.cfm"/>
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<meta name="robots" content="noindex,nofollow">
<title>Central de lançamento · Brasil que Corre Provas 2026</title>
<link rel="stylesheet" href="/assets/css/business-ui.css?v=20261229-1">
<link rel="stylesheet" href="lancamento.css?v=anual-20261216">
<script src="checklist.js?v=anual-20261216" defer></script>
    <cfinclude template="/includes/estrutura/theme_head.cfm"/>
</head>
<body>
<div class="business-theme-standalone"><cfinclude template="/includes/estrutura/theme_switch.cfm"/></div>
<header><div class="wrap top">
<a href="/estudos/" class="brand">ROAD RUNNERS <small>BUSINESS</small></a>
<a href="/estudo/central/?aba=lancamentos">← Central de estudos</a><a href="/estudos/?interesse=anual#gestao">Gestão de convites</a>
</div></header>
<main class="wrap">
<div class="launch-intro">
  <div><p class="eyebrow">CENTRAL DE LANÇAMENTO · BRASIL QUE CORRE PROVAS</p>
    <h1>Edição anual 2026</h1>
    <p>Meta de lançamento em <strong>11 de janeiro de 2027</strong>, sujeita ao fechamento dos dados e à aprovação da oferta.</p>
  </div>
  <a class="button" href="/estudo/anual/carga.cfm">Conferir a carga anual →</a>
</div>
<nav class="jump" aria-label="Nesta central">
  <a href="#cronograma">Cronograma</a>
  <a href="/estudo/?caderno=6&amp;secao=70">Manutenção da base ↗</a>
  <a href="/estudo/central/?aba=qualidade">Controle de qualidade ↗</a>
  <a href="#materiais">Estudo e divulgação</a>
  <a href="#abraceo">ABRACEO</a>
</nav>
<input type="hidden" id="launch-csrf" value="<cfoutput>#encodeForHTMLAttribute(SESSION.businessStudyCsrf)#</cfoutput>">
<input type="hidden" id="launch-release" value="<cfoutput>#encodeForHTMLAttribute(launchChecklist.release)#</cfoutput>">
<p id="launch-feedback" class="checklist-feedback" role="status" aria-live="polite"></p>
<noscript><p>Ative o JavaScript para editar as observações e validar as etapas.</p></noscript>
<cfloop list="anual,abraceo" index="launchTrack">
<cfif launchTrack EQ "anual">
<section id="cronograma" class="launch-panel" aria-labelledby="cronograma-title">
  <p class="note"><a href="/estudo/?caderno=6&amp;secao=70"><strong>Manutenção da base</strong></a> ·
    <cfif NOT launchMaintenance.complete>Conferência pendente. Rode a verificação para o corte atual.
    <cfelseif NOT launchMaintenance.ready><cfoutput>#val(launchMaintenance.blocked)#</cfoutput> regras com bloqueios. Corrija a origem e rode a verificação novamente.
    <cfelseif NOT launchMaintenance.final_cut>Corte parcial sem bloqueios. Repetir após fechar dezembro.
    <cfelse>Sem bloqueios técnicos. Revise as ressalvas antes da aprovação.</cfif>
    A aprovação, a antecipação e a abertura anual exigem a conferência completa com os bloqueios zerados.</p>
  <div class="launch-progress">
    <div><h2 id="cronograma-title">Cronograma do anual</h2>
      <p>Dezembro de 2026 a janeiro de 2027 · Horário de Brasília</p>
    </div>
    <div class="progress-status">
      <strong id="launch-progress-label"><cfoutput>#launchChecklist.completed# de #launchChecklist.total# etapas validadas</cfoutput></strong>
      <progress id="launch-progress" value="<cfoutput>#launchChecklist.completed#</cfoutput>" max="<cfoutput>#launchChecklist.total#</cfoutput>" aria-labelledby="launch-progress-label"></progress>
    </div>
  </div>
<cfelse>
<section id="abraceo" class="launch-panel" aria-labelledby="abraceo-title">
  <div class="launch-progress">
    <div><h2 id="abraceo-title">Parceria com a ABRACEO</h2>
      <p>A parceria segue em paralelo. O lançamento anual independe do contrato.</p>
    </div>
    <div class="progress-status">
      <strong id="partner-progress-label"><cfoutput>#launchChecklist.partner_completed# de #launchChecklist.partner_total# etapas validadas</cfoutput></strong>
      <progress id="partner-progress" value="<cfoutput>#launchChecklist.partner_completed#</cfoutput>" max="<cfoutput>#launchChecklist.partner_total#</cfoutput>" aria-labelledby="partner-progress-label"></progress>
    </div>
  </div>
  <aside class="partner-offer">
    <h3>Proposta para os associados</h3>
    <p>Receber <strong>a prévia pública do anual antes de todos os outros públicos</strong> e ter <strong>50% de desconto na compra do estudo anual completo</strong>. A equipe deverá combinar o período exclusivo com a associação após a aprovação do contrato.</p>
    <div class="utility"><a href="/estudos/primeiro-acesso/">Página de primeiro acesso ↗</a><a href="/estudos/primeiro-acesso/#gestao">Vouchers e representantes ↗</a></div>
  </aside>
</cfif>
<div class="launch-checklist">
<cfoutput><cfloop array="#launchChecklist.steps#" index="launchStep">
<cfif launchStep.track EQ launchTrack>
<cfset stepKey=encodeForHTMLAttribute(launchStep.key)/>
<article id="etapa-#stepKey#" class="launch-step<cfif launchStep.key EQ 'abertura-anual'> launch</cfif><cfif launchStep.completed> is-complete</cfif>">
  <div class="step-row-header">
    <div class="step-date">
      <strong class="step-date-day<cfif len(launchStep.day) GT 2> is-range</cfif>">#encodeForHTML(launchStep.day)#</strong>
      <span class="step-date-caption">#encodeForHTML(launchStep.period)#</span>
    </div>
    <div class="step-title-wrap">
      <h3>#encodeForHTML(launchStep.title)#</h3>
      <span class="draft-badge" data-draft-badge hidden>Alterações não salvas</span>
    </div>
    <div class="step-assignee"><span>Responsável</span>
      <strong data-responsible-summary><cfif len(trim(launchStep.responsible))>#encodeForHTML(launchStep.responsible)#<cfelse>A definir</cfif></strong>
    </div>
    <div class="step-completion">
      <label class="step-validation"><input type="checkbox" data-launch-step="#stepKey#" data-version="#encodeForHTMLAttribute(launchStep.version)#" aria-label="Validar #encodeForHTMLAttribute(launchStep.title)#"<cfif launchStep.completed> checked</cfif> disabled>
        <span data-step-label><cfif launchStep.completed>Etapa validada<cfelse>Validar etapa</cfif></span>
      </label>
      <p class="step-history" data-step-history><cfif len(launchStep.author)><cfif launchStep.completed>Validado<cfelse>Reaberto</cfif> por #encodeForHTML(launchStep.author)# · #encodeForHTML(launchStep.changed_at)#<cfelse>Aguardando validação.</cfif></p>
    </div>
    <button class="step-toggle" type="button" data-toggle-step aria-expanded="false" aria-controls="painel-#stepKey#" aria-label="Expandir etapa #encodeForHTMLAttribute(launchStep.title)#" disabled>
      <span data-toggle-label>Expandir</span>
      <svg viewBox="0 0 20 20" width="18" height="18" aria-hidden="true" focusable="false"><path d="m5 7.5 5 5 5-5" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/></svg>
    </button>
  </div>
  <details class="step-editor" id="painel-#stepKey#">
    <summary>Detalhes da etapa</summary>
    <div class="step-editor-body">
      <p class="step-description">#encodeForHTML(launchStep.description)#</p>
      <form class="step-details" data-step-details="#stepKey#" data-version="#encodeForHTMLAttribute(launchStep.details_version)#">
        <div class="step-owner-field">
          <label for="responsavel-#stepKey#">Responsável</label>
          <input id="responsavel-#stepKey#" name="responsible" type="text" value="#encodeForHTMLAttribute(launchStep.responsible)#" maxlength="120" placeholder="Nome ou equipe" autocomplete="off" disabled>
        </div>
        <div class="step-notes-field">
          <label for="observacoes-#stepKey#">Observações e próximos passos</label>
          <textarea id="observacoes-#stepKey#" name="notes" rows="8" maxlength="2000" placeholder="Registre decisões e o que ainda falta" disabled>#encodeForHTML(launchStep.notes)#</textarea>
        </div>
        <div class="step-detail-actions">
          <button type="submit" data-save-details disabled>Salvar informações</button>
          <p class="details-history" data-details-history><cfif len(launchStep.details_author)>Atualizado por #encodeForHTML(launchStep.details_author)# · #encodeForHTML(launchStep.details_changed_at)#<cfelse>Plano inicial de 16/12 · Edite para atualizar a equipe.</cfif></p>
          <p class="details-feedback" data-details-feedback role="status" aria-live="polite"></p>
        </div>
        <aside class="details-conflict" data-details-conflict hidden>
          <b>Versão salva pela equipe</b><p data-saved-author></p>
          <span>Responsável</span><p data-saved-responsible></p><span>Observações</span><p data-saved-notes></p>
          <div><button type="button" data-use-saved>Usar versão salva</button><button type="button" data-reapply-draft>Salvar meu rascunho</button></div>
        </aside>
      </form>
    </div>
  </details>
</article>
</cfif>
</cfloop></cfoutput>
</div>
<cfif launchTrack EQ "anual">
<p class="note">Expanda uma etapa para editar o responsável e as observações. A validação registra a conferência da equipe. Publicação, envio de convites e abertura das vendas exigem ações separadas.</p>
<cfelse>
<p class="note">Os 95 vouchers do lote anterior venceram sem resgate. Emitir novos convites somente após aprovação do contrato. A validação aqui registra o acompanhamento interno e mantém a campanha inalterada.</p>
</cfif>
</section>
</cfloop>
<section class="launch-panel" id="materiais" aria-labelledby="materiais-title">
  <h2 id="materiais-title">Estudo e divulgação</h2>
  <p class="note">Materiais em preparação. A equipe precisa conferir as saídas do notebook até 31/12 antes de aprovar as chamadas e o conteúdo final.</p>
  <div class="cards">
    <a class="card" href="/estudo/anual/carga.cfm"><span>01 · DADOS</span><h3>Carga anual</h3><p>Conferir o corte da carga provisória, os meses disponíveis e as pendências de coleta.</p><strong>Ver conferência →</strong></a>
    <a class="card" href="/estudo/?caderno=6&amp;secao=69"><span>02 · FONTES</span><h3>Notebook</h3><p>Revisar consultas e resultados congelados do estudo. Comparar as mesmas datas em 2025 e 2026.</p><strong>Abrir notebook →</strong></a>
    <a class="card" href="/estudo/anual/?ano=2026"><span>03 · INTERNO</span><h3>Estudo completo</h3><p>Validar a leitura, os períodos e o conteúdo de cada capítulo. O rascunho pode ter dados parciais.</p><strong>Revisar rascunho →</strong></a>
    <a class="card" href="https://roadrunners.run/brasilquecorreprovas/2026/"><span>04 · PÚBLICO</span><h3>Hotsite</h3><p>Preparar a prévia pública simplificada do anual, com percentuais, comparações e acesso à oferta.</p><strong>Conferir página ↗</strong></a>
    <a class="card" href="https://roadrunners.run/brasilquecorreprovas/imprensa/"><span>05 · EDITORIAL</span><h3>Imprensa e criadores</h3><p>Conferir a área de consulta antes do envio. Preparar convites, release, legendas, artes e fontes do anual.</p><strong>Conferir área de imprensa ↗</strong></a>
    <a class="card" href="/estudos/"><span>06 · COMERCIAL</span><h3>Biblioteca</h3><p>Conferir o interesse pelo anual e testar a compra, o benefício de 50% e a liberação do estudo após o pagamento.</p><strong>Revisar biblioteca →</strong></a>
  </div>
  <details class="archive" id="historico"><summary>Histórico interno</summary>
    <p>A edição dos três primeiros trimestres foi encerrada. O histórico de validações e os congelamentos permanecem preservados. Somente o plano anual orienta os novos envios.</p>
    <a href="arquivo.cfm?doc=execucao-v7">Consultar plano anterior em PDF · arquivo administrativo</a>
  </details>
</section>
<footer>ROAD RUNNERS · CENTRAL INTERNA DO LANÇAMENTO</footer>
</main>
</body></html>
