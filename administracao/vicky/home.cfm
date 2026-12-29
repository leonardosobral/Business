<style>.vp-card{background:var(--business-light-panel, #212121);border:1px solid var(--business-light-line, rgba(255,255,255,.08));border-radius:14px;padding:1.2rem;height:100%}.vp-metric{font-size:1.75rem;font-weight:700}.vp-muted{color:var(--business-light-muted, #9f9f9f)}.vp-dot{width:10px;height:10px;border-radius:50%;display:inline-block}.vp-on{background:#28a745}.vp-off{background:#dc3545}.vp-rule-card{overflow:hidden;height:100%;background:var(--business-light-panel, #212121);border:1px solid var(--business-light-line, rgba(255,255,255,.1));border-radius:16px;transition:border-color .2s,box-shadow .2s}.vp-rule-card.is-enabled{border-color:rgba(244,177,32,.36);box-shadow:0 8px 28px rgba(0,0,0,.16)}.vp-rule-head{display:flex;align-items:flex-start;gap:1rem;padding:1.15rem 1.2rem}.vp-rule-icon{display:grid;flex:0 0 42px;width:42px;height:42px;place-items:center;border-radius:12px;background:rgba(244,177,32,.12);color:var(--business-light-link, #fab120)}.vp-rule-head .form-switch{padding-top:.35rem}.vp-rule-stats{display:flex;gap:1.25rem;padding:.7rem 1.2rem;border-block:1px solid var(--business-light-line, rgba(255,255,255,.07));background:var(--business-light-tint-strong, rgba(0,0,0,.12));color:var(--business-light-muted, #9f9f9f);font-size:.76rem}.vp-rule-stats strong{color:var(--business-light-text, #fff);font-size:.9rem}.vp-rule-body{padding:1.15rem 1.2rem}.vp-rule-body .form-label{font-size:.75rem;font-weight:700;color:var(--business-light-muted, #bbbbbb)}.vp-info-box{display:flex;align-items:flex-start;gap:.55rem;height:100%;padding:.65rem .75rem;border-radius:9px;background:rgba(13,202,240,.08);color:var(--business-light-text, #d2d2d2);font-size:.72rem}.vp-rule-messages{border-top:1px solid var(--business-light-line, rgba(255,255,255,.08));padding-top:.9rem}.vp-rule-messages summary{cursor:pointer;color:var(--business-light-link, #fab120);font-size:.82rem;font-weight:700}.vp-rule-footer{display:flex;align-items:center;justify-content:space-between;gap:1rem;padding:.85rem 1.2rem;border-top:1px solid var(--business-light-line, rgba(255,255,255,.07));background:var(--business-light-tint-strong, rgba(0,0,0,.12))}@media(max-width:575.98px){.vp-rule-head{gap:.7rem}.vp-rule-icon{display:none}.vp-rule-stats{gap:.75rem;justify-content:space-between}.vp-rule-footer{align-items:stretch;flex-direction:column}.vp-rule-footer .btn{width:100%}}</style>
<section class="py-4"><div class="d-flex flex-wrap justify-content-between align-items-center gap-3 mb-4"><div><h1 class="h3 mb-1">Vicky Pacer</h1><p class="vp-muted mb-0"><cfif VARIABLES.vickySection EQ "configuracao">Comportamento, limites e ferramentas do agente.<cfelseif VARIABLES.vickySection EQ "conhecimento">Documentos oficiais consultados pela Vicky.<cfelseif VARIABLES.vickySection EQ "canais">Integrações, vínculos e fila dos canais de atendimento.<cfelseif VARIABLES.vickySection EQ "interacoes">Avisos predefinidos, consentimento, programação e entregas.<cfelse>Métricas, execuções e interações auditáveis.</cfif></p></div> </div>
<nav class="vp-section-nav nav nav-pills flex-nowrap gap-2 mb-4 overflow-auto" aria-label="Seções do gerenciador da Vicky"><a class="nav-link<cfif VARIABLES.vickySection EQ 'configuracao'> active</cfif>" href="?secao=configuracao"><i class="fa-solid fa-sliders me-2"></i>Configuração</a><a class="nav-link<cfif VARIABLES.vickySection EQ 'conhecimento'> active</cfif>" href="?secao=conhecimento"><i class="fa-solid fa-book me-2"></i>Base de conhecimento</a><a class="nav-link<cfif VARIABLES.vickySection EQ 'canais'> active</cfif>" href="?secao=canais"><i class="fa-brands fa-whatsapp me-2"></i>Canais</a><a class="nav-link<cfif VARIABLES.vickySection EQ 'interacoes'> active</cfif>" href="?secao=interacoes"><i class="fa-solid fa-bell me-2"></i>Interações ativas</a><a class="nav-link<cfif VARIABLES.vickySection EQ 'auditoria'> active</cfif>" href="?secao=auditoria&periodo=<cfoutput>#VARIABLES.vickyPeriod#</cfoutput>"><i class="fa-solid fa-shield-halved me-2"></i>Auditoria</a></nav>
<cfif len(VARIABLES.vickyMessage)><div class="alert alert-<cfoutput>#VARIABLES.vickyMessageType#</cfoutput>"><cfoutput>#encodeForHtml(VARIABLES.vickyMessage)#</cfoutput></div></cfif>
<cfif VARIABLES.vickyReady>
<cfif VARIABLES.vickySection EQ "configuracao">
<div class="row g-4 mb-4"><div class="col-12 col-xl-5"><div class="vp-card"><h2 class="h5">Configuração e kill switch</h2><form method="post" class="d-grid gap-3"><input type="hidden" name="action" value="save_config"><div class="form-check form-switch"><input class="form-check-input" type="checkbox" name="enabled" id="enabled"<cfif qVickyConfig.enabled> checked</cfif>><label class="form-check-label" for="enabled"><span class="vp-dot <cfoutput>#qVickyConfig.enabled?'vp-on':'vp-off'#</cfoutput>"></span> Agente habilitado</label></div><label>Nome<input class="form-control" name="display_name" maxlength="80" value="<cfoutput>#encodeForHtmlAttribute(qVickyConfig.display_name)#</cfoutput>" required></label><label>Modelo<input class="form-control" name="model" maxlength="80" value="<cfoutput>#encodeForHtmlAttribute(qVickyConfig.model)#</cfoutput>" required></label><label>Saudação<textarea class="form-control" name="greeting" maxlength="500" rows="3" required><cfoutput>#encodeForHtml(qVickyConfig.greeting)#</cfoutput></textarea></label><label>Instruções adicionais<textarea class="form-control" name="system_instructions" maxlength="12000" rows="6"><cfoutput>#encodeForHtml(qVickyConfig.system_instructions)#</cfoutput></textarea><small class="vp-muted">As políticas de segurança fixas do RR não podem ser removidas por este campo.</small></label><div class="row g-2"><label class="col">Máx. tokens<input class="form-control" type="number" name="max_output_tokens" min="200" max="4000" value="<cfoutput>#qVickyConfig.max_output_tokens#</cfoutput>"></label><label class="col">Msgs/hora<input class="form-control" type="number" name="max_messages_per_hour" min="1" max="300" value="<cfoutput>#qVickyConfig.max_messages_per_hour#</cfoutput>"></label><label class="col">Retenção (dias)<input class="form-control" type="number" name="retention_days" min="1" max="730" value="<cfoutput>#qVickyConfig.retention_days#</cfoutput>"></label></div><button class="btn btn-warning" type="submit">Salvar configuração</button></form></div></div>
<div class="col-12 col-xl-7"><div class="vp-card"><h2 class="h5">Ferramentas read-only</h2><div class="table-responsive"><table class="table"><thead><tr><th>Ferramenta</th><th class="text-end">Chamadas</th><th class="text-end">Falhas</th><th class="text-end">p50</th></tr></thead><tbody><cfoutput query="qVickyTools"><tr><td>#encodeForHtml(tool_name)#</td><td class="text-end">#calls#</td><td class="text-end">#failures#</td><td class="text-end">#numberFormat(median_ms,'_,___')#ms</td></tr></cfoutput><cfif NOT qVickyTools.recordCount><tr><td colspan="4" class="text-center vp-muted">Sem chamadas no período.</td></tr></cfif></tbody></table></div><hr><h2 class="h5">Volume diário</h2><div class="table-responsive"><table class="table table-sm"><thead><tr><th>Dia</th><th class="text-end">Execuções</th><th class="text-end">Usuários</th><th class="text-end">Fallbacks</th></tr></thead><tbody><cfoutput query="qVickyTimeline"><tr><td>#dateFormat(day,'dd/mm/yyyy')#</td><td class="text-end">#runs#</td><td class="text-end">#users#</td><td class="text-end">#fallbacks#</td></tr></cfoutput></tbody></table></div></div></div></div>
 </cfif>
<cfif VARIABLES.vickySection EQ "conhecimento">
<div class="vp-card mb-4"><div class="d-flex flex-wrap justify-content-between align-items-start gap-3 mb-3"><div><h2 class="h5 mb-1">Base de conhecimento</h2><p class="vp-muted small mb-0">Envie até 50 PDFs de uma vez. O nome de cada arquivo será usado como título e PDFs repetidos serão reconhecidos pelo conteúdo.</p></div><div class="d-flex flex-wrap gap-2"><span class="badge bg-success"><cfoutput>#qVickyDocumentSummary.active#</cfoutput> ativos</span><span class="badge bg-secondary"><cfoutput>#qVickyDocumentSummary.processing#</cfoutput> processando</span><span class="badge bg-danger"><cfoutput>#qVickyDocumentSummary.failed#</cfoutput> com falha</span></div></div>
  <cfif VARIABLES.vickyKnowledgeIndexState NEQ "ready" OR qVickyDocumentSummary.failed GT 0>
    <div class="alert alert-warning d-flex flex-wrap justify-content-between align-items-center gap-3" role="status">
      <div>
        <cfif VARIABLES.vickyKnowledgeIndexState EQ "ready">
          <strong>Há documentos fora do índice.</strong>
        <cfelse>
          <strong><cfoutput>#encodeForHtml(VARIABLES.vickyKnowledgeIndexMessage)#</cfoutput></strong>
        </cfif>
        <cfif listFindNoCase("ready,missing,expired",VARIABLES.vickyKnowledgeIndexState)>
          <div class="small">O reparo verifica quais arquivos já enviados podem ser usados no índice.</div>
        </cfif>
      </div>
      <cfif listFindNoCase("ready,missing,expired",VARIABLES.vickyKnowledgeIndexState)>
        <form method="post" class="m-0" data-vicky-repair-form>
          <input type="hidden" name="action" value="rebuild_knowledge_index">
          <input type="hidden" name="csrf_token" value="<cfoutput>#encodeForHtmlAttribute(VARIABLES.vickyAdminCsrfToken)#</cfoutput>">
          <button class="btn btn-sm btn-warning" type="submit" data-vicky-repair-button><i class="fa-solid fa-screwdriver-wrench me-2"></i>Reparar índice</button>
        </form>
      </cfif>
    </div>
    <script>document.addEventListener('DOMContentLoaded',function(){var form=document.querySelector('[data-vicky-repair-form]');if(!form)return;form.addEventListener('submit',function(){var button=form.querySelector('[data-vicky-repair-button]');if(!button)return;button.disabled=true;button.innerHTML='<span class="spinner-border spinner-border-sm me-2" aria-hidden="true"></span>Reparando…';});});</script>
  </cfif>
  <form method="post" enctype="multipart/form-data" class="vp-document-form mb-4" data-vicky-batch-form><input type="hidden" name="action" value="upload_documents_batch"><input type="hidden" name="csrf_token" value="<cfoutput>#encodeForHtmlAttribute(VARIABLES.vickyAdminCsrfToken)#</cfoutput>">
    <fieldset class="vp-form-section"><legend><span>1</span>Escolha os PDFs</legend><label class="vp-document-drop" for="document_files" data-vicky-drop><i class="fa-solid fa-cloud-arrow-up"></i><strong>Arraste os PDFs para cá</strong><span>ou clique e selecione todos de uma vez</span><input class="visually-hidden" id="document_files" type="file" name="document_files" accept="application/pdf,.pdf" multiple required></label><div class="vp-selected-files" data-vicky-selected-files>Nenhum arquivo selecionado.</div><div class="form-text vp-help">Máximo de 50 arquivos por lote e 20 MB por PDF. Para a pasta CBAt, abra a pasta no seletor e use Cmd+A.</div></fieldset>
    <fieldset class="vp-form-section"><legend><span>2</span>Defina como identificar</legend><div class="row g-3"><div class="col-lg-7"><label class="form-label" for="document_title">Título personalizado <small class="vp-muted">opcional, apenas para um PDF</small></label><input class="form-control" id="document_title" name="document_title" maxlength="240" placeholder="Deixe vazio para usar o nome do arquivo" aria-describedby="document_title_help"><div class="form-text vp-help" id="document_title_help">Em lotes, cada título é obtido automaticamente removendo “.pdf” do nome do arquivo.</div></div><div class="col-lg-5"><label class="form-label" for="document_category">Tipo de conteúdo</label><select class="form-select" id="document_category" name="document_category" aria-describedby="document_category_help"><option value="auto" selected>Detectar pelo nome do arquivo</option><option value="normas">Norma técnica — regras oficiais</option><option value="regulamentos">Regulamento — evento ou competição</option><option value="politicas">Política — diretrizes institucionais</option><option value="manuais">Manual — instruções operacionais</option><option value="outros">Outro documento oficial</option></select><div class="form-text vp-help" id="document_category_help">“Norma” e “Regras” são classificadas como normas; “Regulamento”, como regulamento.</div></div></div></fieldset>
    <fieldset class="vp-form-section"><legend><span>3</span>Informe a origem e a validade <small>aplicado ao lote</small></legend><div class="row g-3"><div class="col-lg-5"><label class="form-label" for="document_issuer">Entidade responsável</label><input class="form-control" id="document_issuer" name="document_issuer" maxlength="160" value="CBAt" placeholder="Ex.: CBAt ou World Athletics" aria-describedby="document_issuer_help"><div class="form-text vp-help" id="document_issuer_help">Organização que publicou ou mantém os documentos.</div></div><div class="col-lg-3"><label class="form-label" for="document_version">Versão ou edição</label><input class="form-control" id="document_version" name="document_version" maxlength="80" placeholder="Ex.: 2026" aria-describedby="document_version_help"><div class="form-text vp-help" id="document_version_help">Preencha somente se for igual para todo o lote.</div></div><div class="col-lg-4"><label class="form-label" for="document_effective_date">Válido a partir de</label><input class="form-control" id="document_effective_date" type="date" name="document_effective_date" aria-describedby="document_effective_help"><div class="form-text vp-help" id="document_effective_help">Deixe vazio quando os arquivos tiverem vigências diferentes.</div></div></div></fieldset>
    <div class="vp-form-submit"><div><strong>Envio inteligente</strong><div class="vp-muted small">Registros <code>failed</code> com o mesmo SHA-256 serão atualizados; documentos já válidos serão ignorados.</div></div><button class="btn btn-warning" type="submit" data-vicky-submit><i class="fa-solid fa-file-arrow-up me-2"></i>Enviar lote para processamento</button></div>
  </form>
  <cfif arrayLen(VARIABLES.vickyBatchResults)><div class="vp-batch-report mb-4"><h3 class="h6 mb-3">Resultado do lote</h3><div class="table-responsive"><table class="table table-sm align-middle mb-0"><thead><tr><th>Arquivo</th><th>Status</th><th>Detalhe</th></tr></thead><tbody><cfoutput><cfloop array="#VARIABLES.vickyBatchResults#" index="batchItem"><tr><td>#encodeForHtml(batchItem.file)#</td><td><span class="badge #listFindNoCase('active,uploaded,reprocessed',batchItem.status)?'bg-success':(batchItem.status EQ 'failed'?'bg-danger':'bg-secondary')#">#encodeForHtml(batchItem.status)#</span></td><td class="small vp-muted">#encodeForHtml(batchItem.detail)#</td></tr></cfloop></cfoutput></tbody></table></div></div></cfif>
  <div class="d-flex flex-wrap justify-content-between align-items-center gap-3 mb-3"><div><h3 class="h6 mb-1">Documentos cadastrados</h3><div class="vp-muted small"><cfoutput>#qVickyDocumentSummary.total#</cfoutput> registros; os substituídos preservam o registro anterior.</div></div><cfif qVickyDocumentSummary.processing GT 0><form method="post"><input type="hidden" name="action" value="refresh_documents_batch"><input type="hidden" name="csrf_token" value="<cfoutput>#encodeForHtmlAttribute(VARIABLES.vickyAdminCsrfToken)#</cfoutput>"><button class="btn btn-sm btn-outline-warning" type="submit"><i class="fa-solid fa-rotate me-2"></i>Verificar e ativar todos os prontos</button></form></cfif></div>
  <div class="table-responsive"><table class="table table-sm align-middle"><thead><tr><th>Documento</th><th>Categoria</th><th>Versão/vigência</th><th>Status</th><th>Tamanho</th><th class="text-end">Ações</th></tr></thead><tbody><cfoutput query="qVickyDocuments"><tr><td><strong>#encodeForHtml(titulo)#</strong><div class="small vp-muted">#encodeForHtml(nome_arquivo)#<cfif len(entidade&'')> · #encodeForHtml(entidade)#</cfif></div></td><td>#encodeForHtml(categoria)#</td><td>#encodeForHtml(versao&'')#<cfif isDate(vigencia)><div class="small vp-muted">#dateFormat(vigencia,'dd/mm/yyyy')#</div></cfif></td><td><span class="badge #status EQ 'active'?'bg-success':(status EQ 'failed'?'bg-danger':'bg-secondary')#">#encodeForHtml(status)#</span></td><td>#numberFormat(tamanho_bytes/1048576,'0.0')# MB</td><td class="text-end"><cfif status EQ 'processing'><form method="post" class="d-inline"><input type="hidden" name="action" value="refresh_document"><input type="hidden" name="document_id" value="#id_vicky_documento#"><button class="btn btn-sm btn-outline-light">Verificar processamento</button></form><cfelseif listFindNoCase('active,inactive',status)><form method="post" class="d-inline"><input type="hidden" name="action" value="document_status"><input type="hidden" name="document_id" value="#id_vicky_documento#"><input type="hidden" name="document_status" value="#status EQ 'active'?'inactive':'active'#"><button class="btn btn-sm btn-outline-light">#status EQ 'active'?'Desativar':'Ativar'#</button></form></cfif></td></tr></cfoutput><cfif NOT qVickyDocuments.recordCount><tr><td colspan="6" class="text-center vp-muted py-4">Nenhum documento enviado.</td></tr></cfif></tbody></table></div>
  <script>document.addEventListener('DOMContentLoaded',function(){var form=document.querySelector('[data-vicky-batch-form]');if(!form)return;var input=form.querySelector('#document_files');var drop=form.querySelector('[data-vicky-drop]');var selected=form.querySelector('[data-vicky-selected-files]');var submit=form.querySelector('[data-vicky-submit]');function render(){var files=Array.prototype.slice.call(input.files||[]);if(!files.length){selected.textContent='Nenhum arquivo selecionado.';return;}var names=files.slice(0,10).map(function(file){return '• '+file.name;});if(files.length>10)names.push('… e mais '+(files.length-10)+' arquivo(s)');selected.textContent=files.length+' PDF(s) selecionado(s)\n'+names.join('\n');}input.addEventListener('change',render);['dragenter','dragover'].forEach(function(name){drop.addEventListener(name,function(event){event.preventDefault();drop.classList.add('is-dragging');});});['dragleave','drop'].forEach(function(name){drop.addEventListener(name,function(event){event.preventDefault();drop.classList.remove('is-dragging');});});drop.addEventListener('drop',function(event){if(event.dataTransfer&&event.dataTransfer.files.length){input.files=event.dataTransfer.files;render();}});form.addEventListener('submit',function(event){if(input.files.length>50){event.preventDefault();selected.textContent='Selecione no máximo 50 PDFs por lote.';return;}submit.disabled=true;submit.innerHTML='<span class="spinner-border spinner-border-sm me-2" aria-hidden="true"></span>Enviando '+input.files.length+' PDF(s)…';});});</script>
</div>
 </cfif>
<cfif VARIABLES.vickySection EQ "canais">
<cfset VARIABLES.vickyModeLabels={disabled="Desativado",pilot="Piloto",verified_team="Verificado ou Team",public="Público"}/>
<cfset VARIABLES.vickyModeStyles={disabled="text-bg-secondary",pilot="text-bg-warning",verified_team="text-bg-success",public="text-bg-success"}/>
<cfif NOT VARIABLES.vickyMetaSchemaReady OR NOT qVickyMetaConfig.recordCount>
  <div class="alert alert-warning">A configuração de disponibilidade do WhatsApp ainda não foi instalada.</div>
<cfelse>
  <cfset VARIABLES.metaMode=qVickyMetaConfig.channel_mode&""/>
  <div class="row g-4 mb-4">
    <div class="col-12 col-xl-5"><div class="vp-card">
      <div class="d-flex justify-content-between align-items-start gap-3 mb-3"><div><h2 class="h5 mb-1">WhatsApp Cloud API — Meta</h2><p class="vp-muted small mb-0">Canal direto oficial, sem ManyChat como intermediário.</p></div><span class="badge <cfoutput>#VARIABLES.vickyModeStyles[VARIABLES.metaMode]#</cfoutput>"><cfoutput>#VARIABLES.vickyModeLabels[VARIABLES.metaMode]#</cfoutput></span></div>
      <form method="post" class="d-grid gap-3"><input type="hidden" name="action" value="save_meta_whatsapp"><input type="hidden" name="csrf_token" value="<cfoutput>#encodeForHtmlAttribute(VARIABLES.vickyAdminCsrfToken)#</cfoutput>">
        <input type="hidden" name="previous_channel_mode" value="<cfoutput>#encodeForHtmlAttribute(VARIABLES.metaMode)#</cfoutput>">
        <label>Disponibilidade<select class="form-select" name="channel_mode" data-vicky-channel-mode id="meta_channel_mode"><option value="disabled"<cfif VARIABLES.metaMode EQ "disabled"> selected</cfif>>Desativado — rejeita novas mensagens</option><option value="pilot"<cfif VARIABLES.metaMode EQ "pilot"> selected</cfif>>Piloto — somente números autorizados no servidor</option><option value="verified_team"<cfif VARIABLES.metaMode EQ "verified_team"> selected</cfif>>Somente atletas com selo Verificado ou Team</option><option value="public"<cfif VARIABLES.metaMode EQ "public"> selected</cfif>>Público — qualquer usuário pode iniciar o vínculo</option></select></label>
        <div class="d-flex flex-wrap gap-2 small"><span class="badge <cfoutput>#qVickyConfig.enabled?'text-bg-success':'text-bg-danger'#</cfoutput>">Agente <cfoutput>#qVickyConfig.enabled?'ativo':'desativado'#</cfoutput></span><span class="badge <cfoutput>#qVickyConfig.beta_only?'text-bg-danger':'text-bg-success'#</cfoutput>">Produção <cfoutput>#qVickyConfig.beta_only?'bloqueada':'liberada'#</cfoutput></span><span class="badge <cfoutput>#qVickyConfig.authenticated_only?'text-bg-success':'text-bg-danger'#</cfoutput>">Somente autenticados</span></div>
        <div class="alert alert-danger py-2 px-3 mb-0 small" data-vicky-channel-confirmation><div class="form-check"><input class="form-check-input" type="checkbox" name="public_confirmed" id="public_confirmed"<cfif VARIABLES.metaMode EQ "public"> checked</cfif>><label class="form-check-label" for="public_confirmed">Confirmo que webhook, worker, vínculo, limites e piloto foram validados em produção.</label></div></div>
        <label>Nome do canal<input class="form-control" name="account_label" maxlength="120" value="<cfoutput>#encodeForHtmlAttribute(qVickyMetaConfig.account_label)#</cfoutput>" required></label>
        <div class="row g-2"><label class="col-12 col-md-4">Tentativas<input class="form-control" type="number" name="max_attempts" min="1" max="10" value="<cfoutput>#qVickyMetaConfig.max_attempts#</cfoutput>"></label><label class="col-12 col-md-4">Msgs/hora por contato<input class="form-control" type="number" name="max_messages_per_hour" min="1" max="300" value="<cfoutput>#qVickyMetaConfig.max_messages_per_hour#</cfoutput>"></label><label class="col-12 col-md-4">Retenção (dias)<input class="form-control" type="number" name="retention_days" min="1" max="730" value="<cfoutput>#qVickyMetaConfig.retention_days#</cfoutput>"></label></div>
        <small class="vp-muted">A retenção remove diariamente conteúdo antigo da fila, mensagens técnicas e conversas da Vicky. Segredos continuam somente no servidor do Road Runners.</small>
        <button class="btn btn-warning" type="submit">Salvar canal Meta</button>
      </form>
    </div></div>
    <div class="col-12 col-xl-7">
      <div class="row g-3 mb-3"><cfoutput><div class="col-4"><div class="vp-card"><div class="vp-muted">Vínculos</div><div class="vp-metric">#qVickyMetaSummary.total#</div></div></div><div class="col-4"><div class="vp-card"><div class="vp-muted">Ativos</div><div class="vp-metric">#qVickyMetaSummary.active#</div></div></div><div class="col-4"><div class="vp-card"><div class="vp-muted">Pendentes</div><div class="vp-metric">#qVickyMetaSummary.pending#</div></div></div></cfoutput></div>
      <div class="vp-card"><h2 class="h5">Fila recente da Meta</h2><div class="table-responsive"><table class="table table-sm"><thead><tr><th>Data</th><th>Contato</th><th>Status</th><th>Tentativas</th><th>Erro</th></tr></thead><tbody><cfoutput query="qVickyMetaQueue"><tr><td>#dateTimeFormat(created_at,'dd/mm/yyyy HH:nn')#</td><td>…#encodeForHtml(contact_suffix)#</td><td>#encodeForHtml(status)#</td><td>#attempts#</td><td>#encodeForHtml(error_code&'')#</td></tr></cfoutput><cfif NOT qVickyMetaQueue.recordCount><tr><td colspan="5" class="text-center vp-muted">Nenhuma mensagem recebida.</td></tr></cfif></tbody></table></div></div>
    </div>
  </div>
  <div class="vp-card mb-4"><h2 class="h5">Auditoria da configuração do canal</h2><div class="table-responsive"><table class="table table-sm"><thead><tr><th>Data</th><th>Alteração</th><th>Operador</th></tr></thead><tbody><cfoutput query="qVickyMetaAudit"><tr><td>#dateTimeFormat(created_at,'dd/mm/yyyy HH:nn')#</td><td>#encodeForHtml(structKeyExists(VARIABLES.vickyModeLabels,previous_mode)?VARIABLES.vickyModeLabels[previous_mode]:previous_mode)# → #encodeForHtml(structKeyExists(VARIABLES.vickyModeLabels,new_mode)?VARIABLES.vickyModeLabels[new_mode]:new_mode)#</td><td>#encodeForHtml(operator_name&'')#</td></tr></cfoutput><cfif NOT qVickyMetaAudit.recordCount><tr><td colspan="3" class="text-center vp-muted">Nenhuma alteração registrada após a migration.</td></tr></cfif></tbody></table></div></div>

</cfif>

<details class="vp-card"><summary class="fw-bold">Integração legada ManyChat</summary><div class="row g-4 pt-3"><div class="col-12 col-xl-5"><form method="post" class="d-grid gap-3"><input type="hidden" name="action" value="save_manychat"><input type="hidden" name="csrf_token" value="<cfoutput>#encodeForHtmlAttribute(VARIABLES.vickyAdminCsrfToken)#</cfoutput>"><div class="form-check form-switch"><input class="form-check-input" type="checkbox" name="manychat_enabled" id="manychat_enabled"<cfif qVickyManychatConfig.enabled> checked</cfif>><label class="form-check-label" for="manychat_enabled">Canal legado habilitado</label></div><cfif listFindNoCase(qVickyManychatConfig.columnList,"badge_only")>
        <label for="manychat_audience">Público do atendimento
          <select class="form-select" id="manychat_audience" name="manychat_audience">
            <option value="all"<cfif NOT qVickyManychatConfig.badge_only> selected</cfif>>Todas as contas vinculadas</option>
            <option value="verified_team"<cfif qVickyManychatConfig.badge_only> selected</cfif>>Somente atletas com selo Verificado ou Team</option>
          </select>
        </label>
      </cfif><label>Nome da conta<input class="form-control" name="account_label" maxlength="120" value="<cfoutput>#encodeForHtmlAttribute(qVickyManychatConfig.account_label)#</cfoutput>" required></label><label>Trigger<input class="form-control" name="trigger_name" maxlength="120" value="<cfoutput>#encodeForHtmlAttribute(qVickyManychatConfig.trigger_name)#</cfoutput>" required></label><label>Tentativas<input class="form-control" type="number" name="max_attempts" min="1" max="10" value="<cfoutput>#qVickyManychatConfig.max_attempts#</cfoutput>"></label><button class="btn btn-outline-light" type="submit">Salvar canal legado</button></form></div><div class="col-12 col-xl-7"><div class="small vp-muted mb-2"><cfoutput>#qVickyManychatSummary.active# vínculos ativos · #qVickyManychatQueue.recordCount# registros recentes</cfoutput></div><p class="small mb-0">Mantenha desativado depois que a migração direta para a Meta estiver concluída.</p></div></div></details>
<cfif VARIABLES.vickyInstagramSchemaReady>
  <cfset VARIABLES.instagramMode=qVickyInstagramConfig.channel_mode&""/>
  <div class="row g-4 mt-4 mb-4">
    <div class="col-12 col-xl-5"><div class="vp-card">
      <div class="d-flex justify-content-between align-items-start gap-3 mb-3"><div><h2 class="h5 mb-1">Instagram Direct — Meta</h2><p class="vp-muted small mb-0">Atendimento oficial pela Instagram Messaging API, usando a mesma Vicky, ferramentas e RAGs.</p></div><span class="badge <cfoutput>#VARIABLES.vickyModeStyles[VARIABLES.instagramMode]#</cfoutput>"><cfoutput>#VARIABLES.vickyModeLabels[VARIABLES.instagramMode]#</cfoutput></span></div>
      <form method="post" class="d-grid gap-3"><input type="hidden" name="action" value="save_meta_instagram"><input type="hidden" name="csrf_token" value="<cfoutput>#encodeForHtmlAttribute(VARIABLES.vickyAdminCsrfToken)#</cfoutput>">
        <input type="hidden" name="previous_channel_mode" value="<cfoutput>#encodeForHtmlAttribute(VARIABLES.instagramMode)#</cfoutput>">
        <label>Disponibilidade<select class="form-select" name="channel_mode" data-vicky-channel-mode id="instagram_channel_mode"><option value="disabled"<cfif VARIABLES.instagramMode EQ "disabled"> selected</cfif>>Desativado — rejeita novas mensagens</option><option value="pilot"<cfif VARIABLES.instagramMode EQ "pilot"> selected</cfif>>Piloto — somente IGSIDs autorizados no servidor</option><option value="verified_team"<cfif VARIABLES.instagramMode EQ "verified_team"> selected</cfif>>Somente atletas com selo Verificado ou Team</option><option value="public"<cfif VARIABLES.instagramMode EQ "public"> selected</cfif>>Público — qualquer usuário pode iniciar o vínculo</option></select></label>
        <div class="alert alert-danger py-2 px-3 mb-0 small" data-vicky-channel-confirmation><div class="form-check"><input class="form-check-input" type="checkbox" name="public_confirmed" id="instagram_public_confirmed"<cfif VARIABLES.instagramMode EQ "public"> checked</cfif>><label class="form-check-label" for="instagram_public_confirmed">Confirmo que webhook, worker, vínculo, limites e piloto foram validados em produção.</label></div></div>
        <label>Nome do canal<input class="form-control" name="account_label" maxlength="120" value="<cfoutput>#encodeForHtmlAttribute(qVickyInstagramConfig.account_label)#</cfoutput>" required></label>
        <div class="row g-2"><label class="col-12 col-md-4">Tentativas<input class="form-control" type="number" name="max_attempts" min="1" max="10" value="<cfoutput>#qVickyInstagramConfig.max_attempts#</cfoutput>"></label><label class="col-12 col-md-4">Msgs/hora<input class="form-control" type="number" name="max_messages_per_hour" min="1" max="300" value="<cfoutput>#qVickyInstagramConfig.max_messages_per_hour#</cfoutput>"></label><label class="col-12 col-md-4">Retenção<input class="form-control" type="number" name="retention_days" min="1" max="730" value="<cfoutput>#qVickyInstagramConfig.retention_days#</cfoutput>"></label></div>
        <small class="vp-muted">Credenciais e IGSIDs do piloto permanecem somente no servidor do Road Runners.</small><button class="btn btn-warning" type="submit">Salvar canal Instagram</button>
      </form>
    </div></div>
    <div class="col-12 col-xl-7">
      <div class="row g-3 mb-3"><cfoutput><div class="col-4"><div class="vp-card"><div class="vp-muted">Vínculos</div><div class="vp-metric">#qVickyInstagramSummary.total#</div></div></div><div class="col-4"><div class="vp-card"><div class="vp-muted">Ativos</div><div class="vp-metric">#qVickyInstagramSummary.active#</div></div></div><div class="col-4"><div class="vp-card"><div class="vp-muted">Pendentes</div><div class="vp-metric">#qVickyInstagramSummary.pending#</div></div></div></cfoutput></div>
      <div class="vp-card"><h2 class="h5">Fila recente do Instagram</h2><div class="table-responsive"><table class="table table-sm"><thead><tr><th>Data</th><th>Contato</th><th>Status</th><th>Tentativas</th><th>Erro</th></tr></thead><tbody><cfoutput query="qVickyInstagramQueue"><tr><td>#dateTimeFormat(created_at,'dd/mm/yyyy HH:nn')#</td><td>IG …#encodeForHtml(contact_suffix)#</td><td>#encodeForHtml(status)#</td><td>#attempts#</td><td>#encodeForHtml(error_code&'')#</td></tr></cfoutput><cfif NOT qVickyInstagramQueue.recordCount><tr><td colspan="5" class="text-center vp-muted">Nenhuma mensagem recebida.</td></tr></cfif></tbody></table></div></div>
    </div>
  </div>
  <div class="vp-card mb-4"><h2 class="h5">Auditoria da configuração do Instagram</h2><div class="table-responsive"><table class="table table-sm"><thead><tr><th>Data</th><th>Alteração</th><th>Operador</th></tr></thead><tbody><cfoutput query="qVickyInstagramAudit"><tr><td>#dateTimeFormat(created_at,'dd/mm/yyyy HH:nn')#</td><td>#encodeForHtml(structKeyExists(VARIABLES.vickyModeLabels,previous_mode)?VARIABLES.vickyModeLabels[previous_mode]:previous_mode)# → #encodeForHtml(structKeyExists(VARIABLES.vickyModeLabels,new_mode)?VARIABLES.vickyModeLabels[new_mode]:new_mode)#</td><td>#encodeForHtml(operator_name&'')#</td></tr></cfoutput><cfif NOT qVickyInstagramAudit.recordCount><tr><td colspan="3" class="text-center vp-muted">Nenhuma alteração registrada.</td></tr></cfif></tbody></table></div></div>

<cfelse>
  <div class="alert alert-secondary mt-4"><strong>Instagram Direct ainda não instalado.</strong> Aplique a migration <code>2026-08-24_vicky_meta_instagram.sql</code>.</div>
</cfif>
<script>
  document.querySelectorAll('[data-vicky-channel-mode]').forEach(function (select) {
    const box = select.form.querySelector('[data-vicky-channel-confirmation]');
    const checkbox = box.querySelector('[name="public_confirmed"]');
    function sync() {
      const needsConfirmation = ['public', 'verified_team'].includes(select.value);
      box.hidden = !needsConfirmation;
      checkbox.required = needsConfirmation;
    }
    select.addEventListener('change', function () {
      checkbox.checked = false;
      sync();
    });
    sync();
  });
</script>
</cfif>
<cfif VARIABLES.vickySection EQ "interacoes">
<div class="row g-3 mb-4"><cfoutput><div class="col-6 col-xl"><div class="vp-card"><div class="vp-muted">Programadas</div><div class="vp-metric">#qVickyProactiveSummary.total#</div></div></div><div class="col-6 col-xl"><div class="vp-card"><div class="vp-muted">Concluídas</div><div class="vp-metric">#qVickyProactiveSummary.completed#</div></div></div><div class="col-6 col-xl"><div class="vp-card"><div class="vp-muted">Na fila</div><div class="vp-metric">#qVickyProactiveSummary.queued#</div></div></div><div class="col-6 col-xl"><div class="vp-card"><div class="vp-muted">Falhas</div><div class="vp-metric">#qVickyProactiveSummary.failed#</div></div></div><div class="col-6 col-xl"><div class="vp-card"><div class="vp-muted">Usuários</div><div class="vp-metric">#qVickyProactiveSummary.users#</div></div></div></cfoutput></div>
<div class="d-flex flex-wrap justify-content-between align-items-end gap-3 mb-3"><div><h2 class="h4 mb-1">Regras automáticas</h2><p class="vp-muted mb-0">Configure o gatilho, público, canais e mensagem de cada interação. As mensagens são determinísticas e não consomem tokens de IA.</p></div><span class="badge rounded-pill text-bg-secondary"><cfoutput>#qVickyProactiveRules.recordCount# regras disponíveis</cfoutput></span></div>
<div class="row g-4 mb-4">
<cfoutput query="qVickyProactiveRules">
<cfset VARIABLES.ruleWeb=""/>
<cfset VARIABLES.ruleWhatsapp=""/>
<cfset VARIABLES.ruleProvider=""/>
<cfset VARIABLES.ruleIcon=trigger_type EQ "result_published"?"fa-medal":(trigger_type EQ "agenda_added"?"fa-calendar-plus":"fa-calendar-check")/>
<cfset VARIABLES.ruleDescription=trigger_type EQ "result_published"?"Avisa após resultados oficiais serem publicados para uma prova que já estava na agenda.":(trigger_type EQ "agenda_added"?"Confirma a inclusão de um evento futuro e explica os próximos avisos.":"Lembra o usuário antes de um evento salvo na agenda.")/>
<cfset VARIABLES.ruleInfo=trigger_type EQ "agenda_added"?"Dispara somente para eventos futuros adicionados depois da ativação desta regra.":"Exige evento passado, agenda anterior à prova e resultados oficiais processados após a criação da regra."/>
<cfset VARIABLES.ruleIsBrasilGigante=codigo EQ "brasil_gigante_d7"/>
<cfif VARIABLES.ruleIsBrasilGigante>
<cfset VARIABLES.ruleIcon="fa-flag-checkered"/>
<cfset VARIABLES.ruleDescription="Lembra todos os inscritos no Circuito Brasil Gigante sete dias antes de cada etapa oficial. Sem depender da agenda individual."/>
</cfif>
<cfloop query="qVickyProactiveTemplates">
<cfif codigo EQ qVickyProactiveRules.codigo>
<cfif channel EQ "web">
<cfset VARIABLES.ruleWeb=content&""/>
<cfelseif channel EQ "whatsapp">
<cfset VARIABLES.ruleWhatsapp=content&""/>
<cfset VARIABLES.ruleProvider=provider_template_name&""/>
</cfif>
</cfif>
</cfloop>
<div class="col-12 col-xxl-6">
<article class="vp-rule-card #enabled?'is-enabled':'is-disabled'#">
<form method="post">
<input type="hidden" name="action" value="save_proactive_rule">
<input type="hidden" name="rule_code" value="#encodeForHtmlAttribute(codigo)#">
<input type="hidden" name="csrf_token" value="#encodeForHtmlAttribute(VARIABLES.vickyAdminCsrfToken)#">
<header class="vp-rule-head">
<div class="vp-rule-icon">
<i class="fa-solid #VARIABLES.ruleIcon#">
</i>
</div>
<div class="flex-grow-1">
<div class="d-flex flex-wrap align-items-center gap-2">
<h3 class="h5 mb-0">#encodeForHtml(nome)#</h3>
<span class="badge #enabled?'text-bg-success':'text-bg-secondary'#">#enabled?'Ativa':'Inativa'#</span>
</div>
<p class="vp-muted small mb-0 mt-1">#VARIABLES.ruleDescription#</p>
</div>
<div class="form-check form-switch">
<input class="form-check-input" type="checkbox" role="switch" id="enabled_#codigo#" name="rule_enabled"<cfif enabled> checked</cfif>>
<label class="visually-hidden" for="enabled_#codigo#">Ativar regra</label>
</div>
</header>
<div class="vp-rule-stats">
<span>
<strong>#total#</strong> geradas</span>
<span>
<strong>#completed#</strong> entregues</span>
<span>
<strong>#failed#</strong> falhas</span>
</div>
<div class="vp-rule-body">
<div class="row g-3">
<div class="col-md-6">
<label class="form-label">Público</label>
<cfif VARIABLES.ruleIsBrasilGigante><p class="small mb-2">Inscritos no Brasil Gigante · respeita preferências e consentimento do WhatsApp.</p></cfif>
<div class="form-check">
<input class="form-check-input" type="checkbox" id="admin_#codigo#" name="admin_only"<cfif admin_only> checked</cfif>>
<label class="form-check-label" for="admin_#codigo#">Somente administradores</label>
</div>
</div>
<div class="col-md-6">
<label class="form-label">Canais</label>
<div class="d-flex flex-wrap gap-3">
<div class="form-check">
<input class="form-check-input" type="checkbox" id="web_#codigo#" name="web_enabled"<cfif web_enabled> checked</cfif>>
<label class="form-check-label" for="web_#codigo#">Chat web</label>
</div>
<div class="form-check">
<input class="form-check-input" type="checkbox" id="wa_#codigo#" name="whatsapp_enabled"<cfif whatsapp_enabled> checked</cfif>>
<label class="form-check-label" for="wa_#codigo#">WhatsApp</label>
</div>
</div>
</div>
<cfif trigger_type EQ "agenda_d7" OR VARIABLES.ruleIsBrasilGigante>
<div class="col-6 col-md-3">
<label class="form-label">Dias antes</label>
<input class="form-control" type="number" name="days_before" min="0" max="365" value="#days_before#"<cfif VARIABLES.ruleIsBrasilGigante> readonly</cfif>>
</div>
<cfelse>
<input type="hidden" name="days_before" value="0">
<div class="col-12 col-md-6">
<div class="vp-info-box">
<i class="fa-solid fa-circle-info">
</i>
<span>#encodeForHtml(VARIABLES.ruleInfo)#</span>
</div>
</div>
</cfif>
<div class="col-6 col-md-3">
<label class="form-label"><cfif VARIABLES.ruleIsBrasilGigante>Por atleta/etapa/canal<cfelse>Máximo por dia</cfif></label>
<input class="form-control" type="number" name="max_per_day" min="1" max="20" value="#max_per_day#"<cfif VARIABLES.ruleIsBrasilGigante> readonly</cfif>>
</div>
<div class="col-6 col-md-3">
<label class="form-label">Silêncio inicia</label>
<input class="form-control" type="time" name="quiet_start" value="#timeFormat(quiet_start,'HH:mm')#">
</div>
<div class="col-6 col-md-3">
<label class="form-label">Silêncio termina</label>
<input class="form-control" type="time" name="quiet_end" value="#timeFormat(quiet_end,'HH:mm')#">
</div>
</div>
<details class="vp-rule-messages mt-3">
<summary>Personalizar mensagens e template</summary>
<div class="d-grid gap-3 pt-3">
<label>Mensagem no chat web<textarea class="form-control" name="web_content" rows="3" maxlength="2000" required>#encodeForHtml(VARIABLES.ruleWeb)#</textarea>
</label>
<label>Mensagem no WhatsApp<textarea class="form-control" name="whatsapp_content" rows="3" maxlength="2000" required<cfif VARIABLES.ruleIsBrasilGigante> readonly</cfif>>#encodeForHtml(VARIABLES.ruleWhatsapp)#</textarea>
</label>
<label>Template aprovado na Meta<input class="form-control" name="provider_template_name" maxlength="160" value="#encodeForHtmlAttribute(VARIABLES.ruleProvider)#"<cfif VARIABLES.ruleIsBrasilGigante> readonly</cfif>>
<small class="vp-muted"><cfif VARIABLES.ruleIsBrasilGigante>Modelo atualize_cbg aprovado, sem variáveis. O texto efetivo do WhatsApp é mantido no WhatsApp Manager. Cada atleta recebe no máximo um lembrete por etapa e canal; o horário de silêncio é respeitado.<cfelse>Nome exato do modelo aprovado no WhatsApp Manager. Variáveis disponíveis: <code>{{event_name}}</code>, <code>{{event_tag}}</code> e <code>{{event_date}}</code>.</cfif></small>
</label>
</div>
</details>
</div>
<footer class="vp-rule-footer">
<small class="vp-muted">Código: #encodeForHtml(codigo)#</small>
<button class="btn btn-warning" type="submit">
<i class="fa-solid fa-floppy-disk me-2">
</i>Salvar regra</button>
</footer>
</form>
</article>
</div>
</cfoutput>
</div>
<div class="vp-card mb-4"><div class="row align-items-center g-4"><div class="col-lg-4"><h2 class="h5 mb-1">Seu usuário de validação</h2><p class="vp-muted small mb-0">Estas preferências afetam somente o administrador atualmente autenticado. O WhatsApp exige vínculo ativo e consentimento explícito.</p></div><div class="col-lg-8"><form method="post" class="d-flex flex-wrap align-items-center justify-content-lg-end gap-3"><input type="hidden" name="action" value="save_proactive_preference"><div class="form-check form-switch"><input class="form-check-input" type="checkbox" name="test_web" id="test_web"<cfif NOT qVickyProactivePreference.recordCount OR qVickyProactivePreference.web_enabled> checked</cfif>><label class="form-check-label" for="test_web">Chat web</label></div><div class="form-check form-switch"><input class="form-check-input" type="checkbox" name="test_whatsapp" id="test_whatsapp"<cfif qVickyProactivePreference.recordCount AND qVickyProactivePreference.whatsapp_enabled> checked</cfif>><label class="form-check-label" for="test_whatsapp">WhatsApp</label></div><div class="form-check form-switch"><input class="form-check-input" type="checkbox" name="test_agenda" id="test_agenda"<cfif NOT qVickyProactivePreference.recordCount OR qVickyProactivePreference.agenda_enabled> checked</cfif>><label class="form-check-label" for="test_agenda">Lembretes</label></div><div class="form-check form-switch"><input class="form-check-input" type="checkbox" name="test_results" id="test_results"<cfif NOT qVickyProactivePreference.recordCount OR qVickyProactivePreference.results_enabled> checked</cfif>><label class="form-check-label" for="test_results">Resultados</label></div><button class="btn btn-outline-warning" type="submit">Salvar preferências</button></form></div></div></div>
<div class="vp-card"><div class="d-flex flex-wrap justify-content-between gap-2 align-items-center mb-3"><div><h2 class="h5 mb-1">Fila e auditoria de entregas</h2><p class="vp-muted small mb-0">Últimas 100 interações, incluindo tentativas e motivo de falha ou supressão.</p></div></div><div class="table-responsive"><table class="table table-sm align-middle"><thead><tr><th>Data</th><th>Regra</th><th>Usuário</th><th>Canal</th><th>Status</th><th>Tentativas</th><th>Erro</th></tr></thead><tbody><cfoutput query="qVickyProactiveQueue"><tr><td>#dateTimeFormat(created_at,'dd/mm/yyyy HH:nn')#</td><td>#encodeForHtml(nome)#</td><td>###id_usuario# · #encodeForHtml(usuario_nome)#</td><td><span class="badge text-bg-dark">#encodeForHtml(channel)#</span></td><td><span class="badge #status EQ 'completed'?'text-bg-success':(listFindNoCase('failed,dead_letter',status)?'text-bg-danger':'text-bg-secondary')#">#encodeForHtml(status)#</span></td><td>#attempts#</td><td>#encodeForHtml(error_code&'')#</td></tr></cfoutput><cfif NOT qVickyProactiveQueue.recordCount><tr><td colspan="7" class="text-center vp-muted py-4">Nenhuma interação programada.</td></tr></cfif></tbody></table></div></div>
</cfif>
<cfif VARIABLES.vickySection EQ "auditoria">
<cfinclude template="includes/audit_view.cfm"/>
 </cfif>
</cfif></section>
