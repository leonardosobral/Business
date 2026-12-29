<cfscript>
function userManagerDisplayValue(any value = "", string fallback = "-") {
    return !isNull(arguments.value) && len(trim(arguments.value & "")) ? trim(arguments.value & "") : arguments.fallback;
}

function userManagerDateInput(any value = "") {
    return !isNull(arguments.value) && isDate(arguments.value) ? dateFormat(arguments.value, "yyyy-mm-dd") : "";
}
</cfscript>

<cfset VARIABLES.userManagerShowingDetail = qUserManagerUser.recordcount GT 0/>
<cfset VARIABLES.userManagerCanMutateDetail = VARIABLES.userManagerShowingDetail AND VARIABLES.userManagerActorCanManageAll/>

<style>
  .user-manager-shell {
    --um-accent: #fab120;
    --um-surface: var(--business-light-tint, rgba(255, 255, 255, .035));
    --um-border: var(--business-light-line, rgba(255, 255, 255, .09));
  }

  .user-manager-hero,
  .user-manager-panel,
  .user-manager-metric,
  .user-manager-page-card {
    border: 1px solid var(--um-border);
    background: var(--um-surface);
    border-radius: 1rem;
  }

  .user-manager-hero {
    position: relative;
    overflow: hidden;
  }

  .user-manager-hero::after {
    content: "";
    position: absolute;
    width: 240px;
    height: 240px;
    right: -95px;
    top: -120px;
    border-radius: 50%;
    background: radial-gradient(circle, rgba(244,177,32, .2), transparent 68%);
    pointer-events: none;
  }

  .user-manager-avatar {
    width: 64px;
    height: 64px;
    border-radius: 18px;
    object-fit: cover;
    background: rgba(255, 255, 255, .08);
    border: 1px solid rgba(255, 255, 255, .12);
  }

  .user-manager-avatar-sm {
    width: 42px;
    height: 42px;
    border-radius: 12px;
    object-fit: cover;
    background: rgba(255, 255, 255, .08);
  }

  .user-manager-metric {
    min-height: 104px;
    padding: 1rem;
  }

  .user-manager-metric-icon {
    width: 34px;
    height: 34px;
    display: inline-flex;
    align-items: center;
    justify-content: center;
    border-radius: 11px;
    color: var(--business-light-link, var(--um-accent));
    background: rgba(244,177,32, .12);
  }

  .user-manager-status-dot {
    width: .58rem;
    height: .58rem;
    display: inline-block;
    border-radius: 50%;
    background: #51cf66;
    box-shadow: 0 0 0 4px rgba(81, 207, 102, .1);
  }

  .user-manager-status-dot.is-inactive {
    background: #ff6b6b;
    box-shadow: 0 0 0 4px rgba(255, 107, 107, .1);
  }

  .user-manager-status-dot.is-deleted {
    background: #8d8d8d;
    box-shadow: 0 0 0 4px rgba(141,141,141, .1);
  }

  .user-manager-table th,
  .user-manager-table td {
    vertical-align: middle;
  }

  .user-manager-table .user-manager-id {
    white-space: nowrap;
    width: 1%;
  }

  .user-manager-actions {
    white-space: nowrap;
    width: 1%;
  }

  .user-manager-tabs {
    display: flex;
    gap: .45rem;
    overflow-x: auto;
    padding-bottom: .25rem;
    scrollbar-width: thin;
  }

  .user-manager-tabs .btn {
    flex: 0 0 auto;
    border-radius: 999px;
  }

  .user-manager-form-section {
    padding: 1.1rem;
    border: 1px solid var(--um-border);
    border-radius: .85rem;
    background: var(--business-light-tint-strong, rgba(0, 0, 0, .08));
  }

  .user-manager-form-section-title {
    font-size: .8rem;
    letter-spacing: .08em;
    text-transform: uppercase;
    color: var(--bs-secondary-color);
  }

  .user-manager-page-card > summary {
    cursor: pointer;
    list-style: none;
  }

  .user-manager-page-card > summary::-webkit-details-marker {
    display: none;
  }

  .user-manager-page-card[open] > summary {
    border-bottom: 1px solid var(--um-border);
  }

  .user-manager-danger-zone {
    border: 1px solid rgba(255, 107, 107, .25);
    background: rgba(255, 107, 107, .045);
  }

  .user-manager-merge-arrow {
    color: var(--business-light-link, var(--um-accent));
  }

  .user-manager-merge-arrow .fa-arrow-down {
    display: none;
  }

  .user-manager-empty {
    min-height: 180px;
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    text-align: center;
  }

  @media (max-width: 767.98px) {
    .user-manager-merge-arrow .fa-arrow-right {
      display: none;
    }

    .user-manager-merge-arrow .fa-arrow-down {
      display: inline-block;
    }

    .user-manager-table thead {
      display: none;
    }

    .user-manager-table,
    .user-manager-table tbody,
    .user-manager-table tr,
    .user-manager-table td {
      display: block;
      width: 100%;
    }

    .user-manager-table tr {
      padding: .8rem 0;
      border-bottom: 1px solid var(--um-border);
    }

    .user-manager-table td {
      border: 0;
      padding: .3rem .45rem;
    }

    .user-manager-table td[data-label]::before {
      content: attr(data-label);
      display: block;
      color: var(--bs-secondary-color);
      font-size: .7rem;
      text-transform: uppercase;
      letter-spacing: .06em;
      margin-bottom: .15rem;
    }

    .user-manager-actions {
      white-space: normal;
    }
  }
</style>

<section class="business-page user-manager-shell">
  <div class="card shadow-0 business-page-card">
    <div class="card-body business-page-body">
      <cfif len(VARIABLES.userManagerFeedback) AND len(VARIABLES.userManagerMessage)>
        <div class="alert <cfif VARIABLES.userManagerFeedback EQ 'sucesso'>alert-success<cfelseif VARIABLES.userManagerFeedback EQ 'aviso'>alert-warning<cfelse>alert-danger</cfif> mb-4" role="alert">
          <cfoutput>#encodeForHTML(VARIABLES.userManagerMessage)#</cfoutput>
        </div>
      </cfif>

      <cfif NOT VARIABLES.userManagerSchemaReady>
        <div class="alert alert-warning d-flex gap-3 align-items-start mb-4" role="alert">
          <i class="fa-solid fa-database mt-1"></i>
          <div>
            <strong>Estrutura administrativa pendente.</strong>
            <div class="small mt-1">A listagem permanece disponível, mas ativação, exclusão lógica e auditoria exigem a aplicação de <code>administracao/usuarios/user_management_schema.sql</code>.</div>
          </div>
        </div>
      </cfif>

      <cfif VARIABLES.userManagerMergeMode>
        <div class="user-manager-hero p-3 p-lg-4 mb-4">
          <div class="d-flex justify-content-between align-items-start gap-3 position-relative" style="z-index:1;">
            <div><h3 class="mb-1">Mesclar contas duplicadas</h3><p class="text-muted mb-0">Os dados da conta de origem serão migrados para a conta de destino. A origem será removida ao final.</p></div>
            <a class="btn btn-sm btn-outline-secondary" href="./"><i class="fa-solid fa-arrow-left me-2"></i>Voltar</a>
          </div>
        </div>

        <cfif !VARIABLES.userManagerHasMerge>
          <div class="alert alert-warning">Reaplique <code>user_management_schema.sql</code> antes de executar merges. A busca e a prévia continuam disponíveis.</div>
        </cfif>

        <div class="row g-3 mb-4">
          <cfloop list="migrar,manter" index="VARIABLES.mergeSide">
            <cfset VARIABLES.mergeIsKeep = VARIABLES.mergeSide EQ "manter"/>
            <cfset VARIABLES.mergeSearch = VARIABLES.mergeIsKeep ? VARIABLES.userManagerMergeKeepSearch : VARIABLES.userManagerMergeSourceSearch/>
            <cfset VARIABLES.mergeCandidates = VARIABLES.mergeIsKeep ? qUserManagerMergeKeepCandidates : qUserManagerMergeSourceCandidates/>
            <cfset VARIABLES.mergeOtherSearchName = VARIABLES.mergeIsKeep ? "busca_migrar" : "busca_manter"/>
            <cfset VARIABLES.mergeOtherSearchValue = VARIABLES.mergeIsKeep ? VARIABLES.userManagerMergeSourceSearch : VARIABLES.userManagerMergeKeepSearch/>
            <div class="col-12 col-lg-6">
              <div class="user-manager-panel p-3 h-100">
                <h5><span class="badge <cfif VARIABLES.mergeIsKeep>badge-success<cfelse>badge-danger</cfif> me-2"><cfif VARIABLES.mergeIsKeep>2<cfelse>1</cfif></span><cfif VARIABLES.mergeIsKeep>Destino — conta mantida<cfelse>Origem — conta removida</cfif></h5>
                <p class="small text-muted"><cfif VARIABLES.mergeIsKeep>Esta conta receberá os dados e continuará existindo.<cfelse>Os dados sairão desta conta; ela será excluída ao final.</cfif></p>
                <form method="get" action="./" class="input-group mb-3">
                  <input type="hidden" name="merge" value="1"/><input type="hidden" name="merge_manter" value="<cfoutput>#VARIABLES.userManagerMergeKeepId#</cfoutput>"/><input type="hidden" name="merge_migrar" value="<cfoutput>#VARIABLES.userManagerMergeSourceId#</cfoutput>"/>
                  <input type="hidden" name="<cfoutput>#VARIABLES.mergeOtherSearchName#</cfoutput>" value="<cfoutput>#encodeForHTMLAttribute(VARIABLES.mergeOtherSearchValue)#</cfoutput>"/>
                  <input class="form-control" name="busca_<cfoutput>#VARIABLES.mergeSide#</cfoutput>" value="<cfoutput>#encodeForHTMLAttribute(VARIABLES.mergeSearch)#</cfoutput>" placeholder="Nome, e-mail ou ID" required/>
                  <button class="btn btn-outline-warning" type="submit"><i class="fa-solid fa-search"></i></button>
                </form>
                <cfloop query="#VARIABLES.mergeCandidates#">
                  <cfset VARIABLES.mergeCandidateId = val(VARIABLES.mergeCandidates.id)/>
                  <cfset VARIABLES.mergeCandidateSelected = (VARIABLES.mergeIsKeep AND VARIABLES.mergeCandidateId EQ VARIABLES.userManagerMergeKeepId) OR (!VARIABLES.mergeIsKeep AND VARIABLES.mergeCandidateId EQ VARIABLES.userManagerMergeSourceId)/>
                  <cfset VARIABLES.mergeLinkKeepId = VARIABLES.mergeIsKeep ? VARIABLES.mergeCandidateId : VARIABLES.userManagerMergeKeepId/>
                  <cfset VARIABLES.mergeLinkSourceId = !VARIABLES.mergeIsKeep ? VARIABLES.mergeCandidateId : VARIABLES.userManagerMergeSourceId/>
                  <cfoutput><a class="d-block border rounded p-2 mb-2 text-reset <cfif VARIABLES.mergeCandidateSelected>border-warning bg-warning bg-opacity-10</cfif>" href="./?merge=1&amp;merge_manter=#VARIABLES.mergeLinkKeepId#&amp;merge_migrar=#VARIABLES.mergeLinkSourceId#&amp;busca_manter=#urlEncodedFormat(VARIABLES.userManagerMergeKeepSearch)#&amp;busca_migrar=#urlEncodedFormat(VARIABLES.userManagerMergeSourceSearch)#">
                    <div class="fw-semibold">#encodeForHTML(VARIABLES.mergeCandidates.name)# <span class="text-muted">###VARIABLES.mergeCandidateId#</span></div>
                    <div class="small text-muted">#encodeForHTML(VARIABLES.mergeCandidates.email)# · #VARIABLES.mergeCandidates.paginas# página(s) · #VARIABLES.mergeCandidates.resultados# resultado(s)</div>
                  </a></cfoutput>
                </cfloop>
              </div>
            </div>
          </cfloop>
        </div>

        <cfif qUserManagerMergePreview.recordcount>
          <div class="user-manager-panel p-3 p-lg-4 mb-4">
            <h5 class="mb-1">Confirmação da migração</h5>
            <p class="text-muted mb-3">Confira a direção: os dados saem da conta vermelha e entram na conta verde.</p>
            <div class="row g-3 mb-4">
              <div class="col-md-5"><div class="user-manager-form-section user-manager-danger-zone h-100"><div class="text-danger small text-uppercase fw-semibold"><i class="fa-solid fa-box-open me-1"></i>Origem — será removida</div><div class="h5 mt-2 mb-1"><cfoutput>#encodeForHTML(qUserManagerMergePreview.source_name)#</cfoutput></div><div class="text-muted small"><cfoutput>###qUserManagerMergePreview.source_id# · #encodeForHTML(qUserManagerMergePreview.source_email)#</cfoutput></div><div class="small text-danger mt-2">Os dados saem desta conta.</div></div></div>
              <div class="col-md-2 d-flex flex-column align-items-center justify-content-center user-manager-merge-arrow"><span class="small fw-semibold mb-2">MIGRAR DADOS</span><i class="fa-solid fa-arrow-right fa-2x"></i><i class="fa-solid fa-arrow-down fa-2x"></i></div>
              <div class="col-md-5"><div class="user-manager-form-section h-100 border border-success"><div class="text-success small text-uppercase fw-semibold"><i class="fa-solid fa-circle-check me-1"></i>Destino — será mantida</div><div class="h5 mt-2 mb-1"><cfoutput>#encodeForHTML(qUserManagerMergePreview.keep_name)#</cfoutput></div><div class="text-muted small"><cfoutput>###qUserManagerMergePreview.keep_id# · #encodeForHTML(qUserManagerMergePreview.keep_email)#</cfoutput></div><div class="small text-success mt-2">Esta conta recebe os dados e permanece ativa.</div></div></div>
            </div>
            <div class="text-muted small mb-2">Dados encontrados na conta de origem:</div>
            <div class="row g-2 mb-4 text-center">
              <cfoutput><div class="col"><div class="user-manager-metric"><div class="h4">#qUserManagerMergePreview.source_pages#</div><small>Páginas/perfis</small></div></div><div class="col"><div class="user-manager-metric"><div class="h4">#qUserManagerMergePreview.source_results_total#</div><small>Resultados únicos</small></div></div><div class="col"><div class="user-manager-metric"><div class="h4">#qUserManagerMergePreview.source_agendas#</div><small>Agendas</small></div></div><div class="col"><div class="user-manager-metric"><div class="h4">#qUserManagerMergePreview.source_social#</div><small>Relações sociais</small></div></div></cfoutput>
            </div>
            <cfoutput><div class="alert alert-warning small"><strong>O que acontecerá:</strong> páginas do mesmo tipo serão consolidadas; páginas sem equivalente serão transferidas. Inscrições e vínculos repetidos serão deduplicados, mantendo o registro que já pertence ao destino. Tudo ocorrerá em uma única transação. Somente após a migração, a conta de origem ###qUserManagerMergePreview.source_id# será excluída fisicamente.</div></cfoutput>
            <cfoutput><form method="post" action="./" data-confirm="Confirmar: migrar os dados da conta ###qUserManagerMergePreview.source_id# para a conta ###qUserManagerMergePreview.keep_id# e excluir a conta de origem?">
              <input type="hidden" name="user_manager_action" value="mesclar_usuarios"/><input type="hidden" name="user_manager_csrf" value="#encodeForHTMLAttribute(VARIABLES.userManagerCsrf)#"/><input type="hidden" name="keep_user_id" value="#qUserManagerMergePreview.keep_id#"/><input type="hidden" name="source_user_id" value="#qUserManagerMergePreview.source_id#"/>
              <label class="form-label">Para confirmar <strong>origem → destino</strong>, digite <code>MESCLAR #qUserManagerMergePreview.source_id# EM #qUserManagerMergePreview.keep_id#</code></label>
              <div class="input-group"><input class="form-control" name="merge_confirmation" required autocomplete="off" placeholder="MESCLAR #qUserManagerMergePreview.source_id# EM #qUserManagerMergePreview.keep_id#"/><button class="btn btn-danger" type="submit" <cfif !VARIABLES.userManagerHasMerge>disabled</cfif>><i class="fa-solid fa-code-merge me-2"></i>Migrar para ###qUserManagerMergePreview.keep_id# e excluir ###qUserManagerMergePreview.source_id#</button></div>
            </form></cfoutput>
          </div>
        <cfelseif VARIABLES.userManagerMergeKeepId GT 0 OR VARIABLES.userManagerMergeSourceId GT 0>
          <div class="alert alert-info">Selecione duas contas existentes e diferentes para gerar a prévia.</div>
        </cfif>
      <cfelse>
      <cfif VARIABLES.userManagerIsNew OR VARIABLES.userManagerShowingDetail>
        <cfset VARIABLES.userManagerFormUserId = VARIABLES.userManagerShowingDetail ? val(qUserManagerUser.id) : 0/>
        <cfset VARIABLES.userManagerFormIsDeleted = VARIABLES.userManagerShowingDetail AND userManagerBoolean(qUserManagerUser.gestao_excluido)/>
        <cfset VARIABLES.userManagerFormIsActive = !VARIABLES.userManagerShowingDetail OR userManagerBoolean(qUserManagerUser.gestao_ativo)/>
        <cfset VARIABLES.userManagerAvatar = VARIABLES.userManagerShowingDetail ? userManagerDisplayValue(qUserManagerUser.imagem_usuario, userManagerDisplayValue(qUserManagerUser.strava_profile, "/assets/user.png")) : "/assets/user.png"/>

        <div class="user-manager-hero p-3 p-lg-4 mb-4">
          <div class="d-flex flex-column flex-lg-row justify-content-between gap-3 position-relative" style="z-index:1;">
            <div class="d-flex align-items-center gap-3">
              <img class="user-manager-avatar" src="<cfoutput>#encodeForHTMLAttribute(VARIABLES.userManagerAvatar)#</cfoutput>" alt="" onerror="this.onerror=null;this.src='/assets/user.png';"/>
              <div>
                <div class="d-flex flex-wrap align-items-center gap-2 mb-1">
                  <h3 class="mb-0"><cfif VARIABLES.userManagerShowingDetail><cfoutput>#encodeForHTML(qUserManagerUser.name)#</cfoutput><cfelse>Novo usuário</cfif></h3>
                  <cfif VARIABLES.userManagerShowingDetail>
                    <span class="user-manager-status-dot <cfif VARIABLES.userManagerFormIsDeleted>is-deleted<cfelseif NOT VARIABLES.userManagerFormIsActive>is-inactive</cfif>" aria-hidden="true"></span>
                    <span class="small text-muted"><cfif VARIABLES.userManagerFormIsDeleted>Excluído<cfelseif VARIABLES.userManagerFormIsActive>Ativo<cfelse>Inativo</cfif></span>
                  </cfif>
                </div>
                <cfif VARIABLES.userManagerShowingDetail>
                  <div class="text-muted small"><cfoutput>## #qUserManagerUser.id# · #encodeForHTML(qUserManagerUser.email)#</cfoutput></div>
                  <div class="d-flex flex-wrap gap-1 mt-2">
                    <cfif userManagerBoolean(qUserManagerUser.is_admin)><span class="badge badge-warning">ADMIN</span></cfif>
                    <cfif userManagerBoolean(qUserManagerUser.is_dev)><span class="badge badge-info">DEV</span></cfif>
                    <cfif userManagerBoolean(qUserManagerUser.is_partner)><span class="badge badge-primary">PARTNER</span></cfif>
                    <cfif val(qUserManagerUser.strava_id) GT 0><span class="badge badge-danger"><i class="fa-brands fa-strava me-1"></i>STRAVA</span></cfif>
                  </div>
                <cfelse>
                  <div class="text-muted small">Crie a conta e, opcionalmente, seu primeiro perfil público em uma única operação.</div>
                </cfif>
              </div>
            </div>

            <div class="d-flex flex-wrap align-items-center gap-2">
              <a class="btn btn-sm btn-outline-secondary" href="./"><i class="fa-solid fa-arrow-left me-2"></i>Voltar</a>
              <cfif VARIABLES.userManagerActorIsAdmin AND VARIABLES.userManagerShowingDetail AND !VARIABLES.userManagerFormIsDeleted AND VARIABLES.userManagerFormIsActive>
                <cfoutput>
                  <form method="post" action="./" target="_blank" rel="noopener noreferrer" class="m-0" data-dev-login
                    data-confirm="#encodeForHTMLAttribute('Abrir o DEV como ' & qUserManagerUser.name & '? A sessão do Business será preservada e esta operação será registrada na auditoria. Use apenas para suporte técnico.')#">
                    <input type="hidden" name="user_manager_action" value="logar_como_dev"/>
                    <input type="hidden" name="user_manager_csrf" value="#encodeForHTMLAttribute(VARIABLES.userManagerCsrf)#"/>
                    <input type="hidden" name="dev_login_confirmed" value="0"/>
                    <input type="hidden" name="user_id" value="#qUserManagerUser.id#"/>
                    <input type="hidden" name="return_tab" value="#encodeForHTMLAttribute(VARIABLES.userManagerTab)#"/>
                    <button class="btn btn-sm btn-warning" type="submit" title="Abrir sessão de suporte em nova aba, somente no DEV">
                      <i class="fa-solid fa-user-secret me-2"></i>Logar como no DEV
                    </button>
                  </form>
                </cfoutput>
              </cfif>
            </div>
          </div>
        </div>

        <cfif VARIABLES.userManagerShowingDetail>
          <div class="row g-3 mb-4">
            <div class="col-6 col-lg-3">
              <div class="user-manager-metric">
                <div class="d-flex justify-content-between align-items-start"><span class="small text-muted">Páginas</span><span class="user-manager-metric-icon"><i class="fa-regular fa-id-card"></i></span></div>
                <div class="h3 mb-0 mt-2"><cfoutput>#LSNumberFormat(qUserManagerUser.total_paginas)#</cfoutput></div>
              </div>
            </div>
            <div class="col-6 col-lg-3">
              <div class="user-manager-metric">
                <div class="d-flex justify-content-between align-items-start"><span class="small text-muted">Agendas</span><span class="user-manager-metric-icon"><i class="fa-regular fa-calendar-days"></i></span></div>
                <div class="h3 mb-0 mt-2"><cfoutput>#LSNumberFormat(qUserManagerUser.total_agendas)#</cfoutput></div>
              </div>
            </div>
            <div class="col-6 col-lg-3">
              <div class="user-manager-metric">
                <div class="d-flex justify-content-between align-items-start"><span class="small text-muted">Resultados</span><span class="user-manager-metric-icon"><i class="fa-solid fa-medal"></i></span></div>
                <div class="h3 mb-0 mt-2"><cfoutput>#LSNumberFormat(qUserManagerUser.total_resultados)#</cfoutput></div>
              </div>
            </div>
            <div class="col-6 col-lg-3">
              <div class="user-manager-metric">
                <div class="d-flex justify-content-between align-items-start"><span class="small text-muted">Cadastro</span><span class="user-manager-metric-icon"><i class="fa-regular fa-clock"></i></span></div>
                <div class="fw-semibold mt-3"><cfoutput>#dateFormat(qUserManagerUser.data_criacao, "dd/mm/yyyy")#</cfoutput></div>
              </div>
            </div>
          </div>

          <div class="user-manager-tabs mb-4" aria-label="Seções do usuário">
            <cfloop list="conta,paginas,agendas,resultados,social,auditoria" index="VARIABLES.userManagerTabItem">
              <cfset VARIABLES.userManagerTabLabels = {conta="Conta",paginas="Páginas",agendas="Agendas",resultados="Resultados",social="Seguidores",auditoria="Auditoria"}/>
              <cfoutput><a class="btn btn-sm <cfif VARIABLES.userManagerTab EQ VARIABLES.userManagerTabItem>btn-warning<cfelse>btn-outline-secondary</cfif>" href="./?user_id=#qUserManagerUser.id#&amp;aba=#VARIABLES.userManagerTabItem#">#VARIABLES.userManagerTabLabels[VARIABLES.userManagerTabItem]#</a></cfoutput>
            </cfloop>
          </div>
        </cfif>

        <cfif VARIABLES.userManagerIsNew OR VARIABLES.userManagerTab EQ "conta">
          <div class="user-manager-panel p-3 p-lg-4">
            <div class="d-flex justify-content-between align-items-start gap-3 mb-4">
              <div>
                <h5 class="mb-1"><cfif VARIABLES.userManagerShowingDetail>Dados da conta<cfelse>Criar conta</cfif></h5>
                <p class="text-muted small mb-0">Credenciais e tokens de integrações não são exibidos nem editados por segurança.</p>
              </div>
            </div>

            <form method="post" action="./">
              <input type="hidden" name="user_manager_action" value="salvar_usuario"/>
              <input type="hidden" name="user_manager_csrf" value="<cfoutput>#VARIABLES.userManagerCsrf#</cfoutput>"/>
              <input type="hidden" name="user_id" value="<cfoutput>#VARIABLES.userManagerFormUserId#</cfoutput>"/>
              <input type="hidden" name="return_tab" value="conta"/>

              <fieldset <cfif VARIABLES.userManagerShowingDetail AND (!VARIABLES.userManagerCanMutateDetail OR VARIABLES.userManagerFormIsDeleted)>disabled</cfif>>
                <div class="user-manager-form-section mb-3">
                  <div class="user-manager-form-section-title mb-3">Identificação</div>
                  <div class="row g-3">
                    <div class="col-12 col-lg-6">
                      <label class="form-label">Nome *</label>
                      <input class="form-control" name="name" required maxlength="256" value="<cfif VARIABLES.userManagerShowingDetail><cfoutput>#encodeForHTMLAttribute(qUserManagerUser.name)#</cfoutput></cfif>"/>
                    </div>
                    <div class="col-12 col-lg-6">
                      <label class="form-label">E-mail</label>
                      <input class="form-control" type="email" name="email" maxlength="256" value="<cfif VARIABLES.userManagerShowingDetail><cfoutput>#encodeForHTMLAttribute(qUserManagerUser.email)#</cfoutput></cfif>" placeholder="Vazio gera um e-mail temporário"/>
                    </div>
                    <div class="col-12 col-md-6 col-lg-3">
                      <label class="form-label">Username</label>
                      <input class="form-control" name="username" value="<cfif VARIABLES.userManagerShowingDetail><cfoutput>#encodeForHTMLAttribute(userManagerDisplayValue(qUserManagerUser.username, ''))#</cfoutput></cfif>"/>
                    </div>
                    <div class="col-12 col-md-6 col-lg-3">
                      <label class="form-label">Nome conhecido / AKA</label>
                      <input class="form-control" name="aka" value="<cfif VARIABLES.userManagerShowingDetail><cfoutput>#encodeForHTMLAttribute(userManagerDisplayValue(qUserManagerUser.aka, ''))#</cfoutput></cfif>"/>
                    </div>
                    <div class="col-6 col-lg-3">
                      <label class="form-label">Sexo</label>
                      <select class="form-select" name="genero">
                        <option value="">Não informado</option>
                        <option value="M" <cfif VARIABLES.userManagerShowingDetail AND qUserManagerUser.genero EQ "M">selected</cfif>>Masculino</option>
                        <option value="F" <cfif VARIABLES.userManagerShowingDetail AND qUserManagerUser.genero EQ "F">selected</cfif>>Feminino</option>
                      </select>
                    </div>
                    <div class="col-6 col-lg-3">
                      <label class="form-label">CBAT</label>
                      <input class="form-control" name="cbat" value="<cfif VARIABLES.userManagerShowingDetail><cfoutput>#encodeForHTMLAttribute(userManagerDisplayValue(qUserManagerUser.cbat, ''))#</cfoutput></cfif>"/>
                    </div>
                    <div class="col-6 col-lg-3">
                      <label class="form-label">Nascimento</label>
                      <input class="form-control" type="date" name="data_nascimento" value="<cfif VARIABLES.userManagerShowingDetail><cfoutput>#userManagerDateInput(qUserManagerUser.data_nascimento)#</cfoutput></cfif>"/>
                    </div>
                    <div class="col-6 col-lg-3">
                      <label class="form-label">Ano de nascimento</label>
                      <input class="form-control" type="number" min="1900" max="2100" name="ano_nascimento" value="<cfif VARIABLES.userManagerShowingDetail AND val(qUserManagerUser.ano_nascimento) GT 0><cfoutput>#qUserManagerUser.ano_nascimento#</cfoutput></cfif>"/>
                    </div>
                    <div class="col-12 col-lg-6">
                      <label class="form-label">Assessoria</label>
                      <input class="form-control" name="assessoria" value="<cfif VARIABLES.userManagerShowingDetail><cfoutput>#encodeForHTMLAttribute(userManagerDisplayValue(qUserManagerUser.assessoria, ''))#</cfoutput></cfif>"/>
                    </div>
                    <div class="col-12 col-lg-6">
                      <label class="form-label">Imagem da conta</label>
                      <input class="form-control" name="imagem_usuario" value="<cfif VARIABLES.userManagerShowingDetail><cfoutput>#encodeForHTMLAttribute(userManagerDisplayValue(qUserManagerUser.imagem_usuario, ''))#</cfoutput></cfif>" placeholder="URL ou caminho já existente"/>
                    </div>
                  </div>
                </div>

                <div class="user-manager-form-section mb-3">
                  <div class="user-manager-form-section-title mb-3">Localização e contato</div>
                  <div class="row g-3">
                    <div class="col-12 col-md-4">
                      <label class="form-label">País</label>
                      <select class="form-select" name="pais">
                        <cfoutput query="qUserManagerCountries">
                          <option value="#qUserManagerCountries.cod_alpha2#" <cfif (VARIABLES.userManagerShowingDetail AND qUserManagerUser.pais EQ qUserManagerCountries.cod_alpha2) OR (!VARIABLES.userManagerShowingDetail AND qUserManagerCountries.cod_alpha2 EQ "BR")>selected</cfif>>#encodeForHTML(qUserManagerCountries.nome_pais)#</option>
                        </cfoutput>
                      </select>
                    </div>
                    <div class="col-6 col-md-2">
                      <label class="form-label">Estado</label>
                      <select class="form-select" name="estado">
                        <option value="">-</option>
                        <cfoutput query="qUserManagerStates"><option value="#qUserManagerStates.uf#" <cfif VARIABLES.userManagerShowingDetail AND qUserManagerUser.estado EQ qUserManagerStates.uf>selected</cfif>>#qUserManagerStates.uf#</option></cfoutput>
                      </select>
                    </div>
                    <div class="col-6 col-md-3">
                      <label class="form-label">Cidade</label>
                      <input class="form-control" name="cidade" value="<cfif VARIABLES.userManagerShowingDetail><cfoutput>#encodeForHTMLAttribute(userManagerDisplayValue(qUserManagerUser.cidade, ''))#</cfoutput></cfif>"/>
                    </div>
                    <div class="col-6 col-md-3">
                      <label class="form-label">CEP</label>
                      <input class="form-control" name="cep" value="<cfif VARIABLES.userManagerShowingDetail><cfoutput>#encodeForHTMLAttribute(userManagerDisplayValue(qUserManagerUser.cep, ''))#</cfoutput></cfif>"/>
                    </div>
                    <div class="col-12 col-md-6">
                      <label class="form-label">Endereço</label>
                      <input class="form-control" name="endereco" value="<cfif VARIABLES.userManagerShowingDetail><cfoutput>#encodeForHTMLAttribute(userManagerDisplayValue(qUserManagerUser.endereco, ''))#</cfoutput></cfif>"/>
                    </div>
                    <div class="col-4 col-md-2">
                      <label class="form-label">DDI</label>
                      <input class="form-control" name="ddi_usuario" value="<cfif VARIABLES.userManagerShowingDetail><cfoutput>#encodeForHTMLAttribute(userManagerDisplayValue(qUserManagerUser.ddi_usuario, ''))#</cfoutput></cfif>"/>
                    </div>
                    <div class="col-4 col-md-2">
                      <label class="form-label">DDD</label>
                      <input class="form-control" name="ddd_usuario" value="<cfif VARIABLES.userManagerShowingDetail><cfoutput>#encodeForHTMLAttribute(userManagerDisplayValue(qUserManagerUser.ddd_usuario, ''))#</cfoutput></cfif>"/>
                    </div>
                    <div class="col-4 col-md-2">
                      <label class="form-label">Telefone</label>
                      <input class="form-control" name="telefone_usuario" value="<cfif VARIABLES.userManagerShowingDetail><cfoutput>#encodeForHTMLAttribute(userManagerDisplayValue(qUserManagerUser.telefone_usuario, ''))#</cfoutput></cfif>"/>
                    </div>
                  </div>
                </div>

                <div class="user-manager-form-section mb-3">
                  <div class="user-manager-form-section-title mb-3">Plataforma e permissões</div>
                  <div class="row g-3">
                    <div class="col-12 col-md-4"><label class="form-label">Tag de usuário</label><input class="form-control" name="tag_usuario" value="<cfif VARIABLES.userManagerShowingDetail><cfoutput>#encodeForHTMLAttribute(userManagerDisplayValue(qUserManagerUser.tag_usuario, ''))#</cfoutput></cfif>"/></div>
                    <div class="col-12 col-md-4"><label class="form-label">URL do usuário</label><input class="form-control" name="url_usuario" value="<cfif VARIABLES.userManagerShowingDetail><cfoutput>#encodeForHTMLAttribute(userManagerDisplayValue(qUserManagerUser.url_usuario, ''))#</cfoutput></cfif>"/></div>
                    <div class="col-12 col-md-4"><label class="form-label">Fonte do lead</label><input class="form-control" name="fonte_lead" value="<cfif VARIABLES.userManagerShowingDetail><cfoutput>#encodeForHTMLAttribute(userManagerDisplayValue(qUserManagerUser.fonte_lead, ''))#</cfoutput></cfif>"/></div>
                    <div class="col-12 col-md-4"><label class="form-label">ManyChat subscriber ID</label><input class="form-control" type="number" name="manychat_subscriber_id" value="<cfif VARIABLES.userManagerShowingDetail AND val(qUserManagerUser.manychat_subscriber_id) GT 0><cfoutput>#qUserManagerUser.manychat_subscriber_id#</cfoutput></cfif>"/></div>
                    <div class="col-12 col-md-8 d-flex flex-wrap align-items-end gap-4 pb-2">
                      <div class="form-check"><input class="form-check-input" type="checkbox" name="is_email_verified" value="true" id="um-email-verified"<cfif !VARIABLES.userManagerShowingDetail OR userManagerBoolean(qUserManagerUser.is_email_verified)> checked</cfif>/><label class="form-check-label" for="um-email-verified">E-mail verificado</label></div>
                      <div class="form-check"><input class="form-check-input" type="checkbox" name="optin_usuario" value="true" id="um-optin"<cfif !VARIABLES.userManagerShowingDetail OR userManagerBoolean(qUserManagerUser.optin_usuario)> checked</cfif>/><label class="form-check-label" for="um-optin">Opt-in</label></div>
                    </div>
                    <cfif VARIABLES.userManagerActorCanManageAll>
                      <div class="col-12 d-flex flex-wrap gap-4 pt-2 border-top border-secondary-subtle">
                        <div class="form-check"><input class="form-check-input" type="checkbox" name="is_admin" value="true" id="um-admin"<cfif VARIABLES.userManagerShowingDetail AND userManagerBoolean(qUserManagerUser.is_admin)> checked</cfif>/><label class="form-check-label" for="um-admin">ADMIN</label></div>
                        <div class="form-check"><input class="form-check-input" type="checkbox" name="is_dev" value="true" id="um-dev"<cfif VARIABLES.userManagerShowingDetail AND userManagerBoolean(qUserManagerUser.is_dev)> checked</cfif>/><label class="form-check-label" for="um-dev">DEV</label></div>
                        <div class="form-check"><input class="form-check-input" type="checkbox" name="is_partner" value="true" id="um-partner"<cfif VARIABLES.userManagerShowingDetail AND userManagerBoolean(qUserManagerUser.is_partner)> checked</cfif>/><label class="form-check-label" for="um-partner">PARTNER</label></div>
                      </div>
                    </cfif>
                    <cfif NOT VARIABLES.userManagerShowingDetail>
                      <div class="col-12 pt-2 border-top border-secondary-subtle">
                        <div class="form-check"><input class="form-check-input" type="checkbox" name="criar_pagina" value="true" id="um-create-page" checked/><label class="form-check-label" for="um-create-page">Criar também uma página de atleta com slug automático</label></div>
                      </div>
                    </cfif>
                  </div>
                </div>

                <div class="d-flex flex-wrap gap-2">
                  <button class="btn btn-warning" type="submit"><i class="fa-solid fa-check me-2"></i>Salvar conta</button>
                  <a class="btn btn-outline-secondary" href="./">Cancelar</a>
                </div>
              </fieldset>
            </form>

            <cfif VARIABLES.userManagerShowingDetail>
              <div class="user-manager-form-section mt-4">
                <div class="user-manager-form-section-title mb-3">Integrações protegidas</div>
                <div class="row g-3 small" data-user-integrations>
                  <div class="col-12 col-md-4">
                    <div class="text-muted">Strava</div>
                    <div class="fw-semibold">
                      <cfswitch expression="#qUserManagerUser.strava_status#">
                        <cfcase value="sem_permissao"><span class="text-warning">Sem permissão de leitura de atividades</span></cfcase>
                        <cfcase value="reconectar"><span class="text-warning">Precisa reconectar</span></cfcase>
                        <cfcase value="ativo">Vinculado</cfcase>
                        <cfdefaultcase>Não conectado</cfdefaultcase>
                      </cfswitch>
                      <cfif val(qUserManagerUser.strava_id) GT 0><cfoutput> · atleta ## #qUserManagerUser.strava_id#</cfoutput></cfif>
                    </div>
                    <cfif userManagerBoolean(qUserManagerUser.strava_conectado)
                        AND VARIABLES.userManagerStravaAllowed AND NOT VARIABLES.userManagerFormIsDeleted>
                      <cfif userManagerBoolean(qUserManagerUser.strava_shared)>
                        <p class="mt-2 mb-0 text-warning">Outra conta usa o mesmo atleta do Strava. Revise os vínculos antes de revogar o acesso.</p>
                      <cfelseif NOT userManagerBoolean(qUserManagerUser.strava_revocable)>
                        <p class="mt-2 mb-0 text-warning">Faltam dados para revogar o acesso. O atleta pode removê-lo em Meus aplicativos no Strava.</p>
                      <cfelse>
                        <cfoutput>
                          <form method="post" action="./?user_id=#qUserManagerUser.id#&amp;aba=conta" class="mt-2" data-strava-revoke
                              data-confirm="#encodeForHTMLAttribute('Desvincular o Strava de ' & qUserManagerUser.name & ' e liberar a vaga? O Road Runners pedirá a revogação ao Strava antes de apagar as credenciais e os dados de perfil da integração. As atividades importadas serão mantidas. Para voltar a sincronizar, o atleta precisará autorizar o acesso novamente.')#">
                            <input type="hidden" name="user_manager_action" value="desvincular_strava"/>
                            <input type="hidden" name="user_manager_csrf" value="#encodeForHTMLAttribute(VARIABLES.userManagerCsrf)#"/>
                            <input type="hidden" name="user_id" value="#qUserManagerUser.id#"/>
                            <input type="hidden" name="strava_revision" value="#encodeForHTMLAttribute(qUserManagerUser.strava_revision)#"/>
                            <input type="hidden" name="strava_confirmed" value="0"/>
                            <input type="hidden" name="return_tab" value="conta"/>
                            <button class="btn btn-sm btn-outline-danger" type="submit"><i class="fa-solid fa-link-slash me-2" aria-hidden="true"></i>Desvincular e liberar vaga</button>
                          </form>
                        </cfoutput>
                      </cfif>
                    </cfif>
                  </div>
                  <div class="col-12 col-md-4"><div class="text-muted">Última alteração da conta</div><div class="fw-semibold"><cfif isDate(qUserManagerUser.data_alteracao)><cfoutput>#dateTimeFormat(qUserManagerUser.data_alteracao, "dd/mm/yyyy HH:nn")#</cfoutput><cfelse>-</cfif></div></div>
                  <div class="col-12 col-md-4"><div class="text-muted">Chaves e tokens</div><div class="fw-semibold">Ocultos por segurança</div></div>
                  <cfif isDefined("qUserManagerStravaChallenges") AND qUserManagerStravaChallenges.recordCount GT 0>
                    <div class="col-12">
                      <form class="border-top pt-3" method="post" action="./?user_id=<cfoutput>#qUserManagerUser.id#</cfoutput>&amp;aba=conta" data-strava-sync>
                        <input type="hidden" name="user_manager_action" value="sincronizar_strava"/>
                        <input type="hidden" name="user_manager_csrf" value="<cfoutput>#encodeForHTMLAttribute(VARIABLES.userManagerCsrf)#</cfoutput>"/>
                        <input type="hidden" name="user_id" value="<cfoutput>#qUserManagerUser.id#</cfoutput>"/>
                        <fieldset>
                          <legend class="float-none w-auto fs-6 fw-semibold mb-1">Sincronizar atividades do Strava</legend>
                          <p class="mb-2"><cfoutput>#encodeForHTML(valueList(qUserManagerStravaChallenges.titulo," · "))#</cfoutput></p>
                          <div class="d-grid d-sm-flex flex-wrap gap-2">
                            <button type="submit" name="strava_sync_mode" value="recentes" class="btn btn-sm btn-warning text-black">
                              <i class="fa-solid fa-rotate me-2" aria-hidden="true"></i>10 mais recentes
                            </button>
                            <button type="submit" name="strava_sync_mode" value="ano" class="btn btn-sm btn-outline-warning">
                              <i class="fa-regular fa-calendar me-2" aria-hidden="true"></i>Ano atual
                            </button>
                            <button type="submit" name="strava_sync_mode" value="historico" class="btn btn-sm btn-outline-warning">
                              <i class="fa-solid fa-clock-rotate-left me-2" aria-hidden="true"></i>Histórico desde 2020
                            </button>
                          </div>
                          <p class="text-muted mt-2 mb-0">As opções de ano e histórico também atualizam o perfil do Strava e podem levar alguns minutos.</p>
                        </fieldset>
                        <div class="mt-2" role="status" aria-live="polite" data-strava-feedback></div>
                      </form>
                    </div>
                  </cfif>
                </div>
              </div>
            </cfif>

            <cfif VARIABLES.userManagerShowingDetail AND VARIABLES.userManagerCanMutateDetail AND VARIABLES.userManagerSchemaReady>
              <div class="user-manager-form-section user-manager-danger-zone mt-4">
                <div class="d-flex flex-column flex-lg-row justify-content-between gap-3">
                  <div>
                    <div class="user-manager-form-section-title text-danger mb-1">Controle de acesso</div>
                    <p class="small text-muted mb-0">Desativar bloqueia o login. Excluir é uma exclusão lógica: preserva resultados, agendas e auditoria.</p>
                    <cfif structKeyExists(VARIABLES,"userManagerDeletionMailView") AND VARIABLES.userManagerDeletionMailView.status EQ "devolvido">
                      <p class="small text-warning-emphasis mt-2 mb-0" role="status">O e-mail de confirmação não foi entregue. Confira o endereço cadastrado antes de reenviar.</p>
                    </cfif>
                  </div>
                  <div class="d-flex flex-wrap gap-2">
                    <cfif VARIABLES.userManagerFormIsDeleted>
                      <cfif VARIABLES.userManagerDeletionMailRetry ?: false>
                        <form method="post" action="./" data-confirm="Reenviar a confirmação de exclusão para o e-mail cadastrado?">
                          <input type="hidden" name="user_manager_action" value="reenviar_email_exclusao"/>
                          <input type="hidden" name="user_manager_csrf" value="<cfoutput>#VARIABLES.userManagerCsrf#</cfoutput>"/>
                          <input type="hidden" name="user_id" value="<cfoutput>#qUserManagerUser.id#</cfoutput>"/>
                          <button class="btn btn-outline-warning" type="submit"><i class="fa-regular fa-envelope me-2" aria-hidden="true"></i>Reenviar e-mail de confirmação</button>
                        </form>
                      </cfif>
                      <form method="post" action="./">
                        <input type="hidden" name="user_manager_action" value="restaurar_usuario"/><input type="hidden" name="user_manager_csrf" value="<cfoutput>#VARIABLES.userManagerCsrf#</cfoutput>"/><input type="hidden" name="user_id" value="<cfoutput>#qUserManagerUser.id#</cfoutput>"/>
                        <button class="btn btn-outline-success" type="submit"><i class="fa-solid fa-rotate-left me-2"></i>Restaurar conta</button>
                      </form>
                    <cfelse>
                      <form method="post" action="./" data-confirm="Confirma a alteração de acesso desta conta?">
                        <input type="hidden" name="user_manager_action" value="alternar_usuario"/><input type="hidden" name="user_manager_csrf" value="<cfoutput>#VARIABLES.userManagerCsrf#</cfoutput>"/><input type="hidden" name="user_id" value="<cfoutput>#qUserManagerUser.id#</cfoutput>"/><input type="hidden" name="ativo" value="<cfif VARIABLES.userManagerFormIsActive>false<cfelse>true</cfif>"/>
                        <button class="btn btn-outline-warning" type="submit"><cfif VARIABLES.userManagerFormIsActive>Desativar<cfelse>Ativar</cfif></button>
                      </form>
                      <form method="post" action="./" data-confirm="Excluir esta conta e todas as páginas vinculadas? O histórico será preservado. Se houver um e-mail válido, enviaremos a confirmação ao titular.">
                        <input type="hidden" name="user_manager_action" value="excluir_usuario"/><input type="hidden" name="user_manager_csrf" value="<cfoutput>#VARIABLES.userManagerCsrf#</cfoutput>"/><input type="hidden" name="user_id" value="<cfoutput>#qUserManagerUser.id#</cfoutput>"/><input type="hidden" name="motivo" value="Exclusão administrativa pelo gerenciador"/>
                        <button class="btn btn-outline-danger" type="submit"><i class="fa-regular fa-trash-can me-2"></i>Excluir conta</button>
                      </form>
                    </cfif>
                  </div>
                </div>
              </div>
            </cfif>
          </div>
        </cfif>

        <cfif VARIABLES.userManagerShowingDetail AND VARIABLES.userManagerTab EQ "paginas">
          <cfif VARIABLES.userManagerCanManageContributor>
            <link rel="stylesheet" href="/assets/css/contributor-actions.css?v=20261229-1"/>
            <link rel="stylesheet" href="/assets/css/verified-grant.css?v=20261229-1"/>
          </cfif>
          <div class="d-flex flex-column flex-lg-row justify-content-between align-items-lg-center gap-3 mb-3">
            <div><h5 class="mb-1">Páginas vinculadas</h5><p class="small text-muted mb-0">Edite perfis, privacidade, redes e estado administrativo separadamente.</p></div>
          </div>

          <cfif VARIABLES.userManagerCanMutateDetail AND NOT VARIABLES.userManagerFormIsDeleted>
            <details class="user-manager-page-card mb-3">
              <summary class="p-3 d-flex justify-content-between align-items-center gap-3">
                <span><i class="fa-solid fa-circle-plus text-warning me-2"></i><strong>Criar nova página</strong></span>
                <span class="small text-muted">Abrir formulário</span>
              </summary>
              <div class="p-3"><cfinclude template="includes/page_form.cfm"/></div>
            </details>
          </cfif>

          <cfif qUserManagerPages.recordcount>
            <cfloop query="qUserManagerPages">
              <cfset VARIABLES.userManagerPageRow = queryGetRow(qUserManagerPages, qUserManagerPages.currentRow)/>
              <cfset VARIABLES.userManagerShowContributor = VARIABLES.userManagerCanManageContributor AND structKeyExists(VARIABLES.userManagerContributors, qUserManagerPages.id_pagina & "")/>
              <cfset VARIABLES.userManagerShowBadgeHistory = VARIABLES.userManagerShowContributor AND val(URL.colaborador ?: 0) EQ qUserManagerPages.id_pagina/>
              <cfset VARIABLES.userManagerIsAthlete = compare(qUserManagerPages.tag_prefix,"atleta") EQ 0/>
              <cfset VARIABLES.userManagerShowVerified = VARIABLES.userManagerIsAthlete AND VARIABLES.userManagerCanManageContributor/>
              <cfset VARIABLES.userManagerShowVerifiedHistory = VARIABLES.userManagerShowVerified AND val(URL.verificado ?: 0) EQ qUserManagerPages.id_pagina/>
              <cfif VARIABLES.userManagerShowVerified>
                <cfset VARIABLES.userManagerVerified = VARIABLES.userManagerVerifiedProfiles[qUserManagerPages.id_pagina & ""]/>
                <cfif NOT VARIABLES.userManagerFormIsActive OR VARIABLES.userManagerFormIsDeleted>
                  <cfset VARIABLES.userManagerVerified.canGrant = false/>
                  <cfset VARIABLES.userManagerVerified.grantToken = ""/>
                  <cfset VARIABLES.userManagerVerified.grantBlocked = "A conta vinculada está inativa."/>
                  <cfif VARIABLES.userManagerVerified.eligible>
                    <cfset VARIABLES.userManagerVerified.eligible = false/>
                    <cfset VARIABLES.userManagerVerified.signature = ""/>
                    <cfset VARIABLES.userManagerVerified.blocked = "A conta vinculada está inativa."/>
                  </cfif>
                </cfif>
                <cfset VARIABLES.userManagerVerifiedActive = VARIABLES.userManagerVerified.active/>
              <cfelse>
                <cfset VARIABLES.userManagerVerifiedActive = VARIABLES.userManagerIsAthlete ? qUserManagerPages.verified_active : qUserManagerPages.verificado/>
              </cfif>
              <details class="user-manager-page-card mb-3" <cfif VARIABLES.userManagerShowBadgeHistory OR VARIABLES.userManagerShowVerifiedHistory OR (VARIABLES.userManagerShowVerified AND qUserManagerPages.recordcount EQ 1)>open</cfif>>
                <cfoutput>
                <summary class="p-3 d-flex flex-column flex-lg-row justify-content-between align-items-lg-center gap-2">
                  <div class="d-flex align-items-center gap-3">
                    <span class="user-manager-status-dot <cfif userManagerBoolean(qUserManagerPages.gestao_excluido)>is-deleted<cfelseif NOT userManagerBoolean(qUserManagerPages.gestao_ativo)>is-inactive</cfif>"></span>
                    <div>
                      <div class="fw-semibold">#encodeForHTML(qUserManagerPages.nome)#</div>
                      <div class="small text-muted">## #qUserManagerPages.id_pagina# · /#encodeForHTML(qUserManagerPages.tag_prefix)#/#encodeForHTML(qUserManagerPages.tag)#/ · #LSNumberFormat(qUserManagerPages.seguidores)# seguidores</div>
                    </div>
                  </div>
                  <div class="d-flex flex-wrap gap-2">
                    <a class="btn btn-sm btn-outline-secondary" target="_blank" rel="noopener" href="https://roadrunners.run/#urlEncodedFormat(qUserManagerPages.tag_prefix)#/#urlEncodedFormat(qUserManagerPages.tag)#/"><i class="fa-solid fa-arrow-up-right-from-square"></i></a>
                    <cfif VARIABLES.userManagerShowContributor>
                      <cfif VARIABLES.userManagerContributors[qUserManagerPages.id_pagina & ""].badge_id GT 0>
                        <span class="badge badge-warning">Atleta Colaborador</span>
                      <cfelse>
                        <span class="badge badge-secondary">Sem selo de colaborador</span>
                      </cfif>
                    </cfif>
                    <span class="badge <cfif userManagerBoolean(VARIABLES.userManagerVerifiedActive)>badge-success<cfelse>badge-secondary</cfif>"><cfif VARIABLES.userManagerIsAthlete><cfif userManagerBoolean(VARIABLES.userManagerVerifiedActive)>Atleta Verificado<cfelse>Sem selo de verificado</cfif><cfelseif userManagerBoolean(VARIABLES.userManagerVerifiedActive)>Verificada<cfelse>Não verificada</cfif></span>
                    <span class="badge <cfif userManagerBoolean(qUserManagerPages.gestao_ativo) AND NOT userManagerBoolean(qUserManagerPages.gestao_excluido)>badge-info<cfelse>badge-secondary</cfif>"><cfif userManagerBoolean(qUserManagerPages.gestao_excluido)>Excluída<cfelseif userManagerBoolean(qUserManagerPages.gestao_ativo)>Ativa<cfelse>Inativa</cfif></span>
                  </div>
                </summary>
                </cfoutput>
                <div class="p-3">
                  <cfif VARIABLES.userManagerShowContributor>
                    <section class="rr-contributor rr-contributor-user" aria-label="Selo de Atleta Colaborador">
                      <div><strong>Atleta Colaborador</strong><small>Selo gratuito para este perfil</small></div>
                      <cfset contributorPanel={
                        athlete=VARIABLES.userManagerContributors[qUserManagerPages.id_pagina & ""],
                        token=VARIABLES.userManagerCsrf,linkedUserId=VARIABLES.userManagerUserId,
                        url="/administracao/usuarios/?user_id=" & VARIABLES.userManagerUserId & "&aba=paginas",
                        canChange=VARIABLES.userManagerFormIsActive AND NOT VARIABLES.userManagerFormIsDeleted AND NOT userManagerBoolean(qUserManagerPages.gestao_excluido),
                        showHistory=VARIABLES.userManagerShowBadgeHistory
                      }/>
                      <cfinclude template="../../includes/estrutura/contributor_actions.cfm"/>
                    </section>
                  </cfif>
                  <cfif VARIABLES.userManagerShowVerified>
                    <cfset verifiedGrantPanel={
                      status=VARIABLES.userManagerVerified,profileId=qUserManagerPages.id_pagina,
                      name=qUserManagerPages.nome,tag=qUserManagerPages.tag,
                      linkedUserId=VARIABLES.userManagerUserId,token=VARIABLES.userManagerCsrf,
                      url="/administracao/usuarios/?user_id=" & VARIABLES.userManagerUserId & "&aba=paginas",
                      showHistory=VARIABLES.userManagerShowVerifiedHistory
                    }/>
                    <cfinclude template="../../includes/estrutura/verified_grant.cfm"/>
                  </cfif>
                  <cfif VARIABLES.userManagerCanMutateDetail AND NOT userManagerBoolean(qUserManagerPages.gestao_excluido)>
                    <cfinclude template="includes/page_form.cfm"/>
                  <cfelse>
                    <div class="alert alert-secondary small">Esta página está em modo somente leitura.</div>
                  </cfif>

                  <cfif VARIABLES.userManagerCanMutateDetail AND VARIABLES.userManagerSchemaReady>
                    <div class="d-flex flex-wrap gap-2 pt-3 mt-3 border-top border-secondary-subtle">
                      <cfif userManagerBoolean(qUserManagerPages.gestao_excluido)>
                        <cfoutput><form method="post" action="./"><input type="hidden" name="user_manager_action" value="restaurar_pagina"/><input type="hidden" name="user_manager_csrf" value="#VARIABLES.userManagerCsrf#"/><input type="hidden" name="user_id" value="#qUserManagerUser.id#"/><input type="hidden" name="page_id" value="#qUserManagerPages.id_pagina#"/><input type="hidden" name="return_tab" value="paginas"/><button class="btn btn-sm btn-outline-success" type="submit">Restaurar</button></form></cfoutput>
                      <cfelse>
                        <cfoutput><form method="post" action="./"><input type="hidden" name="user_manager_action" value="alternar_pagina"/><input type="hidden" name="user_manager_csrf" value="#VARIABLES.userManagerCsrf#"/><input type="hidden" name="user_id" value="#qUserManagerUser.id#"/><input type="hidden" name="page_id" value="#qUserManagerPages.id_pagina#"/><input type="hidden" name="return_tab" value="paginas"/><input type="hidden" name="ativo" value="#userManagerBoolean(qUserManagerPages.gestao_ativo) ? 'false' : 'true'#"/><button class="btn btn-sm btn-outline-warning" type="submit"><cfif userManagerBoolean(qUserManagerPages.gestao_ativo)>Desativar<cfelse>Ativar</cfif></button></form>
                        <form method="post" action="./" data-confirm="Excluir logicamente esta página?"><input type="hidden" name="user_manager_action" value="excluir_pagina"/><input type="hidden" name="user_manager_csrf" value="#VARIABLES.userManagerCsrf#"/><input type="hidden" name="user_id" value="#qUserManagerUser.id#"/><input type="hidden" name="page_id" value="#qUserManagerPages.id_pagina#"/><input type="hidden" name="return_tab" value="paginas"/><button class="btn btn-sm btn-outline-danger" type="submit">Excluir página</button></form></cfoutput>
                      </cfif>
                    </div>
                  </cfif>
                </div>
              </details>
            </cfloop>
          <cfelse>
            <div class="user-manager-panel user-manager-empty p-4"><i class="fa-regular fa-id-card fa-2x text-muted mb-3"></i><h6>Nenhuma página vinculada</h6><p class="small text-muted mb-0">Crie o primeiro perfil desta conta pelo formulário acima.</p></div>
          </cfif>
        </cfif>

        <cfif VARIABLES.userManagerShowingDetail AND VARIABLES.userManagerTab EQ "agendas">
          <div class="user-manager-panel p-3 p-lg-4">
            <div class="d-flex justify-content-between align-items-start gap-3 mb-3"><div><h5 class="mb-1">Agendas do usuário</h5><p class="small text-muted mb-0">A edição completa continua centralizada no gerenciador de Agendas.</p></div><a class="btn btn-sm btn-outline-warning" href="/portal/agendas/?agenda_nova=1">Nova agenda</a></div>
            <div class="table-responsive">
              <table class="table table-hover user-manager-table mb-0">
                <thead><tr><th>ID</th><th>Agenda</th><th>Modo</th><th>Status</th><th>Composição</th><th class="user-manager-actions">Ação</th></tr></thead>
                <tbody>
                  <cfif qUserManagerAgendas.recordcount>
                    <cfoutput query="qUserManagerAgendas"><tr><td class="user-manager-id" data-label="ID">#qUserManagerAgendas.id_agenda#</td><td data-label="Agenda"><div class="fw-semibold">#encodeForHTML(qUserManagerAgendas.nome)#</div><div class="small text-muted">#encodeForHTML(qUserManagerAgendas.dominio_permitido)#</div></td><td data-label="Modo">#encodeForHTML(qUserManagerAgendas.modo)#</td><td data-label="Status"><span class="badge badge-secondary">#encodeForHTML(qUserManagerAgendas.status)#</span></td><td data-label="Composição"><span class="small">#qUserManagerAgendas.eventos_manuais# eventos · #qUserManagerAgendas.filtros# filtros</span></td><td class="user-manager-actions" data-label="Ação"><a class="btn btn-sm btn-outline-warning" href="/portal/agendas/?agenda_id=#qUserManagerAgendas.id_agenda#">Editar</a></td></tr></cfoutput>
                  <cfelse><tr><td colspan="6"><div class="user-manager-empty"><i class="fa-regular fa-calendar-xmark fa-2x text-muted mb-3"></i><span class="text-muted">Nenhuma agenda vinculada.</span></div></td></tr></cfif>
                </tbody>
              </table>
            </div>
          </div>
        </cfif>

        <cfif VARIABLES.userManagerShowingDetail AND VARIABLES.userManagerTab EQ "resultados">
          <div class="user-manager-panel p-3 p-lg-4">
            <div class="d-flex flex-column flex-lg-row justify-content-between gap-3 mb-3">
              <div><h5 class="mb-1">Resultados vinculados</h5><p class="small text-muted mb-0">Vínculos são alterados sem excluir o resultado esportivo original.</p></div>
              <cfif VARIABLES.userManagerCanMutateDetail AND NOT VARIABLES.userManagerFormIsDeleted>
                <form method="post" action="./" class="d-flex gap-2">
                  <input type="hidden" name="user_manager_action" value="vincular_resultado"/><input type="hidden" name="user_manager_csrf" value="<cfoutput>#VARIABLES.userManagerCsrf#</cfoutput>"/><input type="hidden" name="user_id" value="<cfoutput>#qUserManagerUser.id#</cfoutput>"/><input type="hidden" name="return_tab" value="resultados"/>
                  <input class="form-control form-control-sm" type="number" min="1" name="result_id" placeholder="ID do resultado" required/><button class="btn btn-sm btn-outline-warning" type="submit">Vincular</button>
                </form>
              </cfif>
            </div>
            <div class="table-responsive"><table class="table table-hover user-manager-table mb-0"><thead><tr><th>ID</th><th>Evento</th><th>Resultado</th><th>Tempo</th><th class="user-manager-actions">Ação</th></tr></thead><tbody>
              <cfif qUserManagerResults.recordcount>
                <cfoutput query="qUserManagerResults"><tr><td class="user-manager-id" data-label="ID">#qUserManagerResults.id_resultado#</td><td data-label="Evento"><div class="fw-semibold">#encodeForHTML(qUserManagerResults.nome_evento)#</div><div class="small text-muted">#dateFormat(qUserManagerResults.data_final,"dd/mm/yyyy")# · #encodeForHTML(userManagerDisplayValue(qUserManagerResults.cidade))#/#encodeForHTML(userManagerDisplayValue(qUserManagerResults.estado))#</div></td><td data-label="Resultado"><div>#encodeForHTML(qUserManagerResults.nome)#</div><div class="small text-muted">#encodeForHTML(userManagerDisplayValue(qUserManagerResults.modalidade))# · #userManagerDisplayValue(qUserManagerResults.percurso)# km · peito #userManagerDisplayValue(qUserManagerResults.num_peito)#</div></td><td data-label="Tempo">#userManagerDisplayValue(qUserManagerResults.tempo_total)#</td><td class="user-manager-actions" data-label="Ação"><cfif VARIABLES.userManagerCanMutateDetail><form method="post" action="./" data-confirm="Desvincular este resultado do usuário?"><input type="hidden" name="user_manager_action" value="desvincular_resultado"/><input type="hidden" name="user_manager_csrf" value="#VARIABLES.userManagerCsrf#"/><input type="hidden" name="user_id" value="#qUserManagerUser.id#"/><input type="hidden" name="return_tab" value="resultados"/><input type="hidden" name="result_id" value="#qUserManagerResults.id_resultado#"/><button class="btn btn-sm btn-outline-danger" type="submit"><i class="fa-solid fa-link-slash"></i></button></form></cfif></td></tr></cfoutput>
              <cfelse><tr><td colspan="5"><div class="user-manager-empty"><i class="fa-solid fa-medal fa-2x text-muted mb-3"></i><span class="text-muted">Nenhum resultado vinculado.</span></div></td></tr></cfif>
            </tbody></table></div>
          </div>
        </cfif>

        <cfif VARIABLES.userManagerShowingDetail AND VARIABLES.userManagerTab EQ "social">
          <div class="user-manager-panel p-3 p-lg-4">
            <div class="d-flex flex-column flex-lg-row justify-content-between gap-3 mb-3">
              <div><h5 class="mb-1">Seguidores e seguindo</h5><p class="small text-muted mb-0">Cada vínculo conecta uma página de origem a uma página de destino.</p></div>
              <cfif VARIABLES.userManagerCanMutateDetail AND qUserManagerPages.recordcount>
                <form method="post" action="./" class="d-flex flex-wrap gap-2 align-items-end">
                  <input type="hidden" name="user_manager_action" value="adicionar_vinculo_social"/><input type="hidden" name="user_manager_csrf" value="<cfoutput>#VARIABLES.userManagerCsrf#</cfoutput>"/><input type="hidden" name="user_id" value="<cfoutput>#qUserManagerUser.id#</cfoutput>"/><input type="hidden" name="return_tab" value="social"/>
                  <div><label class="form-label small">Página deste usuário</label><select class="form-select form-select-sm" name="origin_page_id"><cfoutput query="qUserManagerPages"><option value="#qUserManagerPages.id_pagina#">#encodeForHTML(qUserManagerPages.nome)#</option></cfoutput></select></div>
                  <div><label class="form-label small">Seguir página ID</label><input class="form-control form-control-sm" type="number" min="1" name="destination_page_id" required/></div>
                  <input type="hidden" name="vinculo_validado" value="true"/><button class="btn btn-sm btn-outline-warning" type="submit">Adicionar</button>
                </form>
              </cfif>
            </div>
            <div class="table-responsive"><table class="table table-hover user-manager-table mb-0"><thead><tr><th>Direção</th><th>Origem</th><th>Destino</th><th>Status</th><th>Data</th><th class="user-manager-actions">Ação</th></tr></thead><tbody>
              <cfif qUserManagerSocial.recordcount>
                <cfoutput query="qUserManagerSocial"><tr><td data-label="Direção"><span class="badge <cfif userManagerBoolean(qUserManagerSocial.usuario_seguindo)>badge-info<cfelse>badge-primary</cfif>"><cfif userManagerBoolean(qUserManagerSocial.usuario_seguindo)>Seguindo<cfelse>Seguidor</cfif></span></td><td data-label="Origem"><div class="fw-semibold">#encodeForHTML(qUserManagerSocial.origem_nome)#</div><div class="small text-muted">Página ## #qUserManagerSocial.id_pagina_origem#</div></td><td data-label="Destino"><div class="fw-semibold">#encodeForHTML(qUserManagerSocial.destino_nome)#</div><div class="small text-muted">Página ## #qUserManagerSocial.id_pagina_destino#</div></td><td data-label="Status"><span class="badge <cfif userManagerBoolean(qUserManagerSocial.vinculo_validado)>badge-success<cfelse>badge-warning</cfif>"><cfif userManagerBoolean(qUserManagerSocial.vinculo_validado)>Confirmado<cfelse>Pendente</cfif></span></td><td data-label="Data">#dateTimeFormat(qUserManagerSocial.data_cadastramento,"dd/mm/yyyy HH:nn")#</td><td class="user-manager-actions" data-label="Ação"><div class="d-flex gap-1"><cfif VARIABLES.userManagerCanMutateDetail AND NOT userManagerBoolean(qUserManagerSocial.vinculo_validado)><form method="post" action="./"><input type="hidden" name="user_manager_action" value="aprovar_vinculo_social"/><input type="hidden" name="user_manager_csrf" value="#VARIABLES.userManagerCsrf#"/><input type="hidden" name="user_id" value="#qUserManagerUser.id#"/><input type="hidden" name="return_tab" value="social"/><input type="hidden" name="origin_page_id" value="#qUserManagerSocial.id_pagina_origem#"/><input type="hidden" name="destination_page_id" value="#qUserManagerSocial.id_pagina_destino#"/><button class="btn btn-sm btn-outline-success" title="Aprovar"><i class="fa-solid fa-check"></i></button></form></cfif><cfif VARIABLES.userManagerCanMutateDetail><form method="post" action="./" data-confirm="Remover este relacionamento?"><input type="hidden" name="user_manager_action" value="remover_vinculo_social"/><input type="hidden" name="user_manager_csrf" value="#VARIABLES.userManagerCsrf#"/><input type="hidden" name="user_id" value="#qUserManagerUser.id#"/><input type="hidden" name="return_tab" value="social"/><input type="hidden" name="origin_page_id" value="#qUserManagerSocial.id_pagina_origem#"/><input type="hidden" name="destination_page_id" value="#qUserManagerSocial.id_pagina_destino#"/><button class="btn btn-sm btn-outline-danger" title="Remover"><i class="fa-solid fa-xmark"></i></button></form></cfif></div></td></tr></cfoutput>
              <cfelse><tr><td colspan="6"><div class="user-manager-empty"><i class="fa-solid fa-user-group fa-2x text-muted mb-3"></i><span class="text-muted">Nenhum relacionamento encontrado.</span></div></td></tr></cfif>
            </tbody></table></div>
          </div>
        </cfif>

        <cfif VARIABLES.userManagerShowingDetail AND VARIABLES.userManagerTab EQ "auditoria">
          <div class="user-manager-panel p-3 p-lg-4">
            <div class="mb-3"><h5 class="mb-1">Auditoria administrativa</h5><p class="small text-muted mb-0">Registro imutável das ações realizadas por este gerenciador.</p></div>
            <div class="table-responsive"><table class="table table-hover user-manager-table mb-0"><thead><tr><th>Data</th><th>Ação</th><th>Autor</th><th>Página</th><th>Origem</th></tr></thead><tbody>
              <cfif qUserManagerAudit.recordcount>
                <cfoutput query="qUserManagerAudit"><tr><td data-label="Data">#dateTimeFormat(qUserManagerAudit.data_criacao,"dd/mm/yyyy HH:nn:ss")#</td><td data-label="Ação"><span class="badge badge-secondary">#encodeForHTML(replace(qUserManagerAudit.acao,"_"," ","all"))#</span></td><td data-label="Autor">#encodeForHTML(userManagerDisplayValue(qUserManagerAudit.autor_nome, "Sistema"))#</td><td data-label="Página">#encodeForHTML(userManagerDisplayValue(qUserManagerAudit.pagina_nome))#</td><td data-label="Origem"><span class="small">#encodeForHTML(userManagerDisplayValue(qUserManagerAudit.endereco_ip))#</span></td></tr></cfoutput>
              <cfelse><tr><td colspan="5"><div class="user-manager-empty"><i class="fa-solid fa-shield-halved fa-2x text-muted mb-3"></i><span class="text-muted">Nenhum registro de auditoria.</span></div></td></tr></cfif>
            </tbody></table></div>
          </div>
        </cfif>
      <cfelse>
        <div class="d-flex flex-column flex-lg-row justify-content-between gap-3 mb-4">
          <div><h3 class="business-page-title mb-1">Administração - Usuários</h3><p class="text-muted mb-0">Gerencie contas, perfis e relacionamentos da plataforma em um único lugar.</p></div>
          <div class="d-flex gap-2 align-self-lg-start"><a class="btn btn-outline-warning" href="./?merge=1"><i class="fa-solid fa-code-merge me-2"></i>Mesclar duplicados</a><a class="btn btn-warning" href="./?novo=1"><i class="fa-solid fa-user-plus me-2"></i>Novo usuário</a></div>
        </div>

        <cfif VARIABLES.userManagerStravaBatchAllowed>
          <cfset VARIABLES.userManagerListHref = "./?pagina=" & VARIABLES.userManagerPage & "&busca=" & urlEncodedFormat(VARIABLES.userManagerSearch)
              & "&status=" & VARIABLES.userManagerStatus & "&papel=" & VARIABLES.userManagerRole
              & "&aquisicao_dias=" & (structKeyExists(URL,"aquisicao_dias") ? val(URL.aquisicao_dias) : 30)/>
          <nav class="user-manager-tabs mb-3" aria-label="Administração de usuários">
            <cfoutput>
              <a class="btn btn-sm #VARIABLES.userManagerInactiveTab ? 'btn-outline-secondary' : 'btn-warning'#"
                 href="#encodeForHTMLAttribute(VARIABLES.userManagerListHref)#" <cfif NOT VARIABLES.userManagerInactiveTab>aria-current="page"</cfif>>
                <i class="fa-solid fa-users me-2" aria-hidden="true"></i>Usuários
              </a>
              <a class="btn btn-sm #VARIABLES.userManagerInactiveTab ? 'btn-warning' : 'btn-outline-secondary'#"
                 href="#encodeForHTMLAttribute(VARIABLES.userManagerListHref & '&aba=strava_inativos')#" <cfif VARIABLES.userManagerInactiveTab>aria-current="page"</cfif>>
                <i class="fa-brands fa-strava me-2" aria-hidden="true"></i>Strava inativos
              </a>
            </cfoutput>
          </nav>
        </cfif>
        <cfif VARIABLES.userManagerInactiveTab>
          <cfinclude template="includes/strava_inativos_view.cfm"/>
        <cfelse>
        <div class="row g-3 mb-4">
          <div class="col-6 col-lg"><div class="user-manager-metric"><div class="d-flex justify-content-between"><span class="small text-muted">Total</span><span class="user-manager-metric-icon"><i class="fa-solid fa-users"></i></span></div><div class="h3 mt-2 mb-0"><cfoutput>#LSNumberFormat(qUserManagerStats.total)#</cfoutput></div></div></div>
          <div class="col-6 col-lg"><div class="user-manager-metric"><div class="d-flex justify-content-between"><span class="small text-muted">Ativos</span><span class="user-manager-metric-icon"><i class="fa-solid fa-user-check"></i></span></div><div class="h3 mt-2 mb-0"><cfoutput>#LSNumberFormat(qUserManagerStats.ativos)#</cfoutput></div></div></div>
          <div class="col-6 col-lg"><div class="user-manager-metric"><div class="d-flex justify-content-between"><span class="small text-muted">Inativos</span><span class="user-manager-metric-icon"><i class="fa-solid fa-user-lock"></i></span></div><div class="h3 mt-2 mb-0"><cfoutput>#LSNumberFormat(qUserManagerStats.inativos)#</cfoutput></div></div></div>
          <div class="col-6 col-lg"><div class="user-manager-metric"><div class="d-flex justify-content-between"><span class="small text-muted">Excluídos</span><span class="user-manager-metric-icon"><i class="fa-solid fa-user-xmark"></i></span></div><div class="h3 mt-2 mb-0"><cfoutput>#LSNumberFormat(qUserManagerStats.excluidos)#</cfoutput></div></div></div>
          <div class="col-12 col-lg"><div class="user-manager-metric"><div class="d-flex justify-content-between"><span class="small text-muted">Com Strava</span><span class="user-manager-metric-icon"><i class="fa-brands fa-strava"></i></span></div><div class="h3 mt-2 mb-0"><cfoutput>#LSNumberFormat(qUserManagerStats.com_strava)#</cfoutput></div></div></div>
        </div>

        <cfinclude template="includes/acquisition.cfm"/>

        <form class="user-manager-panel p-3 mb-4" method="get" action="./" data-user-list-filters>
          <input type="hidden" name="aquisicao_dias" value="<cfoutput>#VARIABLES.userAcquisitionDays#</cfoutput>"/>
          <div class="row g-3 align-items-end">
            <div class="col-12 col-lg-6"><label class="form-label">Buscar usuário</label><div class="input-group"><span class="input-group-text"><i class="fa-solid fa-magnifying-glass"></i></span><input class="form-control" name="busca" value="<cfoutput>#encodeForHTMLAttribute(VARIABLES.userManagerSearch)#</cfoutput>" placeholder="Nome, e-mail, username ou ID"/></div></div>
            <div class="col-6 col-lg-2"><label class="form-label">Status</label><select class="form-select" name="status"><option value="ativos" <cfif VARIABLES.userManagerStatus EQ "ativos">selected</cfif>>Ativos</option><option value="inativos" <cfif VARIABLES.userManagerStatus EQ "inativos">selected</cfif>>Inativos</option><option value="excluidos" <cfif VARIABLES.userManagerStatus EQ "excluidos">selected</cfif>>Excluídos</option><option value="todos" <cfif VARIABLES.userManagerStatus EQ "todos">selected</cfif>>Todos</option></select></div>
            <div class="col-6 col-lg-2">
              <label class="form-label" for="user-manager-role">Perfil</label>
              <select class="form-select" id="user-manager-role" name="papel">
                <option value="todos">Todos</option>
                <option value="admin" <cfif VARIABLES.userManagerRole EQ "admin">selected</cfif>>ADMIN</option>
                <option value="dev" <cfif VARIABLES.userManagerRole EQ "dev">selected</cfif>>DEV</option>
                <option value="partner" <cfif VARIABLES.userManagerRole EQ "partner">selected</cfif>>PARTNER</option>
                <option value="com_strava" <cfif VARIABLES.userManagerRole EQ "com_strava">selected</cfif>>Com Strava</option>
                <option value="strava_reconectar" <cfif VARIABLES.userManagerRole EQ "strava_reconectar">selected</cfif>>Strava precisa reconectar</option>
                <option value="sem_pagina" <cfif VARIABLES.userManagerRole EQ "sem_pagina">selected</cfif>>Sem página</option>
              </select>
            </div>
            <div class="col-12 col-lg-2"><button class="btn btn-outline-warning w-100" type="submit">Aplicar filtros</button></div>
          </div>
        </form>

        <div class="user-manager-panel p-2 p-lg-3">
          <div class="d-flex justify-content-between align-items-center px-2 pb-3"><span class="small text-muted"><cfoutput>#LSNumberFormat(VARIABLES.userManagerTotal)# usuário(s) encontrado(s)</cfoutput></span><span class="small text-muted"><cfoutput>Página #VARIABLES.userManagerPage# de #VARIABLES.userManagerPagesTotal#</cfoutput></span></div>
          <div class="table-responsive"><table class="table table-hover user-manager-table mb-0"><thead><tr><th>ID</th><th>Usuário</th><th>Status</th><th>Perfis</th><th>Resultados</th><th>Cadastro</th><th class="user-manager-actions">Ações</th></tr></thead><tbody>
            <cfif qUserManagerUsers.recordcount>
              <cfoutput query="qUserManagerUsers">
                <cfset VARIABLES.userManagerListAvatar = userManagerDisplayValue(qUserManagerUsers.imagem_usuario, userManagerDisplayValue(qUserManagerUsers.strava_profile, "/assets/user.png"))/>
                <tr>
                  <td class="user-manager-id" data-label="ID">#qUserManagerUsers.id#</td>
                  <td data-label="Usuário">
                    <div class="d-flex align-items-center gap-2">
                      <img class="user-manager-avatar-sm" src="#encodeForHTMLAttribute(VARIABLES.userManagerListAvatar)#" alt="" onerror="this.onerror=null;this.src='/assets/user.png';"/>
                      <div>
                        <div class="fw-semibold">#encodeForHTML(qUserManagerUsers.name)#</div>
                        <div class="small text-muted">#encodeForHTML(qUserManagerUsers.email)#</div>
                        <div class="d-flex flex-wrap gap-1 mt-1">
                          <cfif userManagerBoolean(qUserManagerUsers.is_admin)><span class="badge badge-warning">ADMIN</span></cfif>
                          <cfif userManagerBoolean(qUserManagerUsers.is_dev)><span class="badge badge-info">DEV</span></cfif>
                          <cfif userManagerBoolean(qUserManagerUsers.is_partner)><span class="badge badge-primary">PARTNER</span></cfif>
                          <cfif qUserManagerUsers.strava_status EQ "sem_permissao">
                            <span class="badge badge-warning">Strava sem permissão</span>
                          <cfelseif qUserManagerUsers.strava_status EQ "reconectar">
                            <span class="badge badge-warning">Reconectar Strava</span>
                          </cfif>
                        </div>
                      </div>
                    </div>
                  </td>
                  <td data-label="Status"><div class="d-flex align-items-center gap-2"><span class="user-manager-status-dot <cfif userManagerBoolean(qUserManagerUsers.gestao_excluido)>is-deleted<cfelseif NOT userManagerBoolean(qUserManagerUsers.gestao_ativo)>is-inactive</cfif>"></span><span><cfif userManagerBoolean(qUserManagerUsers.gestao_excluido)>Excluído<cfelseif userManagerBoolean(qUserManagerUsers.gestao_ativo)>Ativo<cfelse>Inativo</cfif></span></div></td>
                  <td data-label="Perfis"><div class="fw-semibold">#LSNumberFormat(qUserManagerUsers.total_paginas)#</div><cfif len(trim(qUserManagerUsers.pagina_principal & ""))><div class="small text-muted">#encodeForHTML(qUserManagerUsers.pagina_principal)#</div></cfif></td>
                  <td data-label="Resultados">#LSNumberFormat(qUserManagerUsers.total_resultados)#</td>
                  <td data-label="Cadastro"><span class="small">#dateFormat(qUserManagerUsers.data_criacao,"dd/mm/yyyy")#</span></td>
                  <td class="user-manager-actions" data-label="Ações">
                    <div class="d-flex gap-1">
                      <a class="btn btn-sm btn-outline-warning" href="./?user_id=#qUserManagerUsers.id#" title="Abrir ficha"><i class="fa-solid fa-pen-to-square"></i></a>
                      <cfif VARIABLES.userManagerActorIsAdmin AND userManagerBoolean(qUserManagerUsers.gestao_ativo) AND !userManagerBoolean(qUserManagerUsers.gestao_excluido)>
                        <form method="post" action="./" target="_blank" rel="noopener noreferrer" class="m-0" data-dev-login
                          data-confirm="#encodeForHTMLAttribute('Abrir o DEV como ' & qUserManagerUsers.name & '? A sessão do Business será preservada e esta operação será registrada na auditoria. Use apenas para suporte técnico.')#">
                          <input type="hidden" name="user_manager_action" value="logar_como_dev"/>
                          <input type="hidden" name="user_manager_csrf" value="#encodeForHTMLAttribute(VARIABLES.userManagerCsrf)#"/>
                          <input type="hidden" name="dev_login_confirmed" value="0"/>
                          <input type="hidden" name="user_id" value="#qUserManagerUsers.id#"/>
                          <input type="hidden" name="return_tab" value="conta"/>
                          <button class="btn btn-sm btn-outline-secondary" type="submit" title="Logar como no DEV" aria-label="Logar como #encodeForHTMLAttribute(qUserManagerUsers.name)# no DEV"><i class="fa-solid fa-user-secret" aria-hidden="true"></i></button>
                        </form>
                      </cfif>
                    </div>
                  </td>
                </tr>
              </cfoutput>
            <cfelse><tr><td colspan="7"><div class="user-manager-empty"><i class="fa-solid fa-user-slash fa-2x text-muted mb-3"></i><h6>Nenhum usuário encontrado</h6><p class="small text-muted mb-0">Ajuste os filtros ou crie uma nova conta.</p></div></td></tr></cfif>
          </tbody></table></div>

          <cfif VARIABLES.userManagerPagesTotal GT 1>
            <nav class="d-flex justify-content-center pt-3" aria-label="Paginação de usuários" data-user-pagination><ul class="pagination pagination-sm mb-0">
              <cfset VARIABLES.userManagerPageStart = max(1, VARIABLES.userManagerPage - 2)/><cfset VARIABLES.userManagerPageEnd = min(VARIABLES.userManagerPagesTotal, VARIABLES.userManagerPage + 2)/>
              <cfoutput><li class="page-item <cfif VARIABLES.userManagerPage LTE 1>disabled</cfif>"><a class="page-link" href="./?pagina=#max(1,VARIABLES.userManagerPage-1)#&amp;busca=#urlEncodedFormat(VARIABLES.userManagerSearch)#&amp;status=#VARIABLES.userManagerStatus#&amp;papel=#VARIABLES.userManagerRole#&amp;aquisicao_dias=#VARIABLES.userAcquisitionDays#">Anterior</a></li></cfoutput>
              <cfloop from="#VARIABLES.userManagerPageStart#" to="#VARIABLES.userManagerPageEnd#" index="VARIABLES.userManagerPageIndex"><cfoutput><li class="page-item <cfif VARIABLES.userManagerPageIndex EQ VARIABLES.userManagerPage>active</cfif>"><a class="page-link" href="./?pagina=#VARIABLES.userManagerPageIndex#&amp;busca=#urlEncodedFormat(VARIABLES.userManagerSearch)#&amp;status=#VARIABLES.userManagerStatus#&amp;papel=#VARIABLES.userManagerRole#&amp;aquisicao_dias=#VARIABLES.userAcquisitionDays#">#VARIABLES.userManagerPageIndex#</a></li></cfoutput></cfloop>
              <cfoutput><li class="page-item <cfif VARIABLES.userManagerPage GTE VARIABLES.userManagerPagesTotal>disabled</cfif>"><a class="page-link" href="./?pagina=#min(VARIABLES.userManagerPagesTotal,VARIABLES.userManagerPage+1)#&amp;busca=#urlEncodedFormat(VARIABLES.userManagerSearch)#&amp;status=#VARIABLES.userManagerStatus#&amp;papel=#VARIABLES.userManagerRole#&amp;aquisicao_dias=#VARIABLES.userAcquisitionDays#">Próxima</a></li></cfoutput>
            </ul></nav>
          </cfif>
        </div>
        </cfif>
      </cfif>
      </cfif>
    </div>
  </div>
</section>

<script>
document.addEventListener("DOMContentLoaded", function () {
  const sync = document.querySelector("form[data-strava-sync]");
  if (sync) {
    const feedback = sync.querySelector("[data-strava-feedback]");
    const buttons = sync.closest("[data-user-integrations]").querySelectorAll("button");
    sync.addEventListener("submit", async function (event) {
      if (sync.getAttribute("aria-busy") === "true") {
        event.preventDefault();
        return;
      }
      if (!event.submitter || !window.fetch) return;
      event.preventDefault();
      const mode = event.submitter.value;
      if (mode === "historico" && !window.confirm("Buscar atividades até 2020 e atualizar o perfil do Strava? Esta consulta pode levar alguns minutos.")) return;
      const data = new FormData(sync);
      data.set("strava_sync_mode", mode);
      sync.setAttribute("aria-busy", "true");
      buttons.forEach(button => { button.disabled = true; });
      feedback.className = "mt-2 text-muted";
      feedback.textContent = "Sincronizando atividades…";
      try {
        const response = await fetch(sync.action, {
          method: "POST", body: data, headers: {Accept: "application/json"}, redirect: "error"
        });
        if (!response.ok) throw new Error();
        const result = await response.json();
        const colors = {sucesso: "success", aviso: "warning", erro: "danger"};
        if (!colors[result.level] || !result.message) throw new Error();
        feedback.className = "mt-2 text-" + colors[result.level];
        feedback.textContent = result.message;
      } catch {
        feedback.className = "mt-2 text-danger";
        feedback.textContent = "Não foi possível confirmar a sincronização. Confira a sessão e as atividades antes de repetir.";
      } finally {
        sync.removeAttribute("aria-busy");
        buttons.forEach(button => { button.disabled = false; });
      }
    });
  }
  document.querySelectorAll("[data-page-verification]").forEach(function (field) {
    const prefix = field.closest("form").elements.tag_prefix;
    const update = function () {
      field.hidden = prefix.value.trim().toLowerCase() === "atleta";
      field.querySelector("input").disabled = field.hidden;
    };
    prefix.addEventListener("input", update);
    update();
  });
  document.querySelectorAll("form[data-confirm]").forEach(function (form) {
    const revoke = form.hasAttribute("data-strava-revoke");
    if (revoke) {
      window.addEventListener("pageshow", function () {
        form.elements.namedItem("strava_confirmed").value = "0";
        form.removeAttribute("aria-busy");
        form.querySelector("button").disabled = false;
      });
    }
    form.addEventListener("submit", function (event) {
      if (revoke && (form.hasAttribute("aria-busy") || sync?.hasAttribute("aria-busy"))) {
        event.preventDefault();
        return;
      }
      if (!window.confirm(form.getAttribute("data-confirm"))) {
        event.preventDefault();
        return;
      }
      if (form.hasAttribute("data-dev-login")) {
        form.elements.namedItem("dev_login_confirmed").value = "1";
      }
      if (revoke) {
        form.elements.namedItem("strava_confirmed").value = "1";
        form.setAttribute("aria-busy", "true");
        form.querySelector("button").disabled = true;
      }
    });
  });
});
</script>
