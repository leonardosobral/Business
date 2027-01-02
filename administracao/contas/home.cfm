<cfset VARIABLES.accountsPostedAccountId = isDefined("FORM.id_conta") ? trim(FORM.id_conta) : ""/>
<cfset VARIABLES.accountsUsingPostedAccount = len(trim(VARIABLES.accountsSaveErrorMessage))
    AND isDefined("FORM.account_action")
    AND FORM.account_action EQ "salvar"/>
<cfset VARIABLES.accountsShowNewForm = VARIABLES.businessAccountsCanAdminAll
    AND ((VARIABLES.accountsUsingPostedAccount AND NOT len(VARIABLES.accountsPostedAccountId))
        OR (isDefined("URL.conta_nova") AND URL.conta_nova))/>

<cfif VARIABLES.accountsUsingPostedAccount>
    <cfset VARIABLES.accountFormId = isDefined("FORM.id_conta") ? trim(FORM.id_conta) : ""/>
    <cfset VARIABLES.accountFormNome = isDefined("FORM.nome_conta") ? trim(FORM.nome_conta) : ""/>
    <cfset VARIABLES.accountFormTipoTitular = isDefined("FORM.tipo_titular") ? uCase(trim(FORM.tipo_titular)) : "PJ"/>
    <cfset VARIABLES.accountFormDocumento = isDefined("FORM.documento") ? trim(FORM.documento) : ""/>
    <cfset VARIABLES.accountFormNomeTitular = isDefined("FORM.nome_titular") ? trim(FORM.nome_titular) : ""/>
    <cfset VARIABLES.accountFormEmail = isDefined("FORM.email_principal") ? trim(FORM.email_principal) : ""/>
    <cfset VARIABLES.accountFormTelefone = isDefined("FORM.telefone_principal") ? trim(FORM.telefone_principal) : ""/>
    <cfset VARIABLES.accountFormStatus = isDefined("FORM.status") ? uCase(trim(FORM.status)) : "PENDENTE"/>
<cfelseif qBusinessAccountEdit.recordcount>
    <cfset VARIABLES.accountFormId = qBusinessAccountEdit.id_conta/>
    <cfset VARIABLES.accountFormNome = qBusinessAccountEdit.nome_conta/>
    <cfset VARIABLES.accountFormTipoTitular = qBusinessAccountEdit.tipo_titular/>
    <cfset VARIABLES.accountFormDocumento = qBusinessAccountEdit.documento/>
    <cfset VARIABLES.accountFormNomeTitular = qBusinessAccountEdit.nome_titular/>
    <cfset VARIABLES.accountFormEmail = qBusinessAccountEdit.email_principal/>
    <cfset VARIABLES.accountFormTelefone = qBusinessAccountEdit.telefone_principal/>
    <cfset VARIABLES.accountFormStatus = qBusinessAccountEdit.status/>
<cfelse>
    <cfset VARIABLES.accountFormId = ""/>
    <cfset VARIABLES.accountFormNome = ""/>
    <cfset VARIABLES.accountFormTipoTitular = "PJ"/>
    <cfset VARIABLES.accountFormDocumento = ""/>
    <cfset VARIABLES.accountFormNomeTitular = ""/>
    <cfset VARIABLES.accountFormEmail = ""/>
    <cfset VARIABLES.accountFormTelefone = ""/>
    <cfset VARIABLES.accountFormStatus = "PENDENTE"/>
</cfif>

<cfset VARIABLES.accountManagementTab = lCase(trim(URL.tab))/>
<cfif NOT listFindNoCase("usuarios,vouchers,eventos,dados,acessos,gestoras,precadastro", VARIABLES.accountManagementTab)>
    <cfif VARIABLES.businessAccountsCanAdminAll
        AND qBusinessAccountEdit.recordcount
        AND ((isDefined("URL.editar_conta") AND URL.editar_conta)
            OR (VARIABLES.accountsUsingPostedAccount AND len(VARIABLES.accountsPostedAccountId)))>
        <cfset VARIABLES.accountManagementTab = "dados"/>
    <cfelseif len(trim(URL.evento_busca)) OR (isDefined("URL.sucesso") AND listFindNoCase("evento,evento_removido", URL.sucesso))>
        <cfset VARIABLES.accountManagementTab = "eventos"/>
    <cfelseif isDefined("URL.sucesso") AND URL.sucesso EQ "voucher">
        <cfset VARIABLES.accountManagementTab = "vouchers"/>
    <cfelse>
        <cfset VARIABLES.accountManagementTab = "usuarios"/>
    </cfif>
</cfif>
<cfif VARIABLES.accountManagementTab EQ "vouchers" AND NOT VARIABLES.businessAccountsCanAdminAll>
    <cfset VARIABLES.accountManagementTab = "usuarios"/>
</cfif>
<cfif VARIABLES.accountManagementTab EQ "eventos" AND NOT VARIABLES.businessAccountsCanAdminAll>
    <cfset VARIABLES.accountManagementTab = "usuarios"/>
</cfif>
<cfif listFindNoCase("dados,precadastro", VARIABLES.accountManagementTab) AND NOT VARIABLES.businessAccountsCanAdminAll>
    <cfset VARIABLES.accountManagementTab = "usuarios"/>
</cfif>
<cfif VARIABLES.accountManagementTab EQ "acessos" AND NOT VARIABLES.businessAccountsCanAdminAll>
    <cfset VARIABLES.accountManagementTab = "usuarios"/>
</cfif>
<cfif VARIABLES.accountManagementTab EQ "gestoras" AND NOT (VARIABLES.businessDelegationAdminReady AND (VARIABLES.businessAccountsCanAdminAll OR VARIABLES.businessDelegationCanSeeClientManagers))>
    <cfset VARIABLES.accountManagementTab = "usuarios"/>
</cfif>

<cfset VARIABLES.accountPermissionGrantMap = {}/>
<cfif isDefined("qBusinessAccountPermissionGrants") AND qBusinessAccountPermissionGrants.recordcount>
    <cfloop query="qBusinessAccountPermissionGrants">
        <cfset VARIABLES.accountPermissionGrantMap[qBusinessAccountPermissionGrants.id_permissao & ":" & uCase(qBusinessAccountPermissionGrants.papel)] = true/>
    </cfloop>
</cfif>

<cfset VARIABLES.accountsClientOverviewReady = NOT VARIABLES.businessAccountsCanAdminAll AND VARIABLES.businessAccountsTablesReady/>
<cfset VARIABLES.accountsClientHasAccount = false/>
<cfset VARIABLES.accountsClientSelectedId = ""/>
<cfset VARIABLES.accountsClientName = "Conta Business"/>
<cfset VARIABLES.accountsClientStatus = ""/>
<cfset VARIABLES.accountsClientUsersTotal = 0/>
<cfset VARIABLES.accountsClientUsersActive = 0/>
<cfset VARIABLES.accountsClientEventsTotal = 0/>
<cfset VARIABLES.accountsClientEventsActive = 0/>
<cfset VARIABLES.accountsClientRole = isDefined("VARIABLES.businessCurrentAccountRole") ? uCase(trim(VARIABLES.businessCurrentAccountRole)) : ""/>
<cfset VARIABLES.accountsClientRoleLabel = "Acesso Business"/>
<cfif VARIABLES.accountsClientRole EQ "OWNER">
    <cfset VARIABLES.accountsClientRoleLabel = "Titular"/>
<cfelseif VARIABLES.accountsClientRole EQ "ADMIN">
    <cfset VARIABLES.accountsClientRoleLabel = "Administrador"/>
<cfelseif VARIABLES.accountsClientRole EQ "OPERADOR">
    <cfset VARIABLES.accountsClientRoleLabel = "Operador"/>
<cfelseif VARIABLES.accountsClientRole EQ "MEDICO">
    <cfset VARIABLES.accountsClientRoleLabel = "Médico"/>
<cfelseif VARIABLES.accountsClientRole EQ "VISUALIZADOR">
    <cfset VARIABLES.accountsClientRoleLabel = "Auditor"/>
</cfif>

<cfif VARIABLES.accountsClientOverviewReady>
    <cfif qBusinessAccountEdit.recordcount>
        <cfset VARIABLES.accountsClientHasAccount = true/>
        <cfset VARIABLES.accountsClientSelectedId = qBusinessAccountEdit.id_conta/>
        <cfset VARIABLES.accountsClientName = qBusinessAccountEdit.nome_conta/>
        <cfset VARIABLES.accountsClientStatus = qBusinessAccountEdit.status/>
        <cfset VARIABLES.accountsClientUsersTotal = val(qBusinessAccountEdit.total_usuarios)/>
        <cfset VARIABLES.accountsClientUsersActive = val(qBusinessAccountEdit.usuarios_ativos)/>
        <cfset VARIABLES.accountsClientEventsTotal = val(qBusinessAccountEdit.total_eventos)/>
        <cfset VARIABLES.accountsClientEventsActive = val(qBusinessAccountEdit.eventos_ativos)/>
    <cfelseif qBusinessAccountList.recordcount>
        <cfset VARIABLES.accountsClientHasAccount = true/>
        <cfset VARIABLES.accountsClientSelectedId = qBusinessAccountList.id_conta/>
        <cfset VARIABLES.accountsClientName = qBusinessAccountList.nome_conta/>
        <cfset VARIABLES.accountsClientStatus = qBusinessAccountList.status/>
        <cfset VARIABLES.accountsClientUsersTotal = val(qBusinessAccountList.total_usuarios)/>
        <cfset VARIABLES.accountsClientUsersActive = val(qBusinessAccountList.usuarios_ativos)/>
        <cfset VARIABLES.accountsClientEventsTotal = val(qBusinessAccountList.total_eventos)/>
        <cfset VARIABLES.accountsClientEventsActive = val(qBusinessAccountList.eventos_ativos)/>
    </cfif>
</cfif>

<style>
  .accounts-page .accounts-kpis {
    display: grid;
    grid-template-columns: repeat(auto-fit, minmax(160px, 1fr));
    gap: .75rem;
  }

  .accounts-page .accounts-kpi {
    border: 1px solid var(--business-light-line, rgba(255,255,255,.1));
    border-radius: 8px;
    padding: .9rem 1rem;
    background: var(--business-light-tint, rgba(255,255,255,.03));
  }

  .accounts-page .accounts-kpi-label {
    color: var(--mdb-secondary-color);
    font-size: .78rem;
    text-transform: uppercase;
    letter-spacing: 0;
  }

  .accounts-page .accounts-kpi-value {
    font-size: 1.6rem;
    font-weight: 700;
    line-height: 1.1;
  }

  .accounts-page .accounts-panel {
    border: 1px solid var(--business-light-line, rgba(255,255,255,.1));
    border-radius: 8px;
    background: var(--business-light-tint, rgba(255,255,255,.025));
  }

  .accounts-detail-modal .modal-dialog {
    max-width: min(1480px, calc(100vw - 2rem));
  }

  .accounts-detail-modal .modal-content {
    border: 1px solid var(--business-light-line, rgba(255,255,255,.14));
    background: var(--business-light-subtle, #444);
    color: var(--mdb-body-color);
  }

  .accounts-detail-modal .modal-body {
    max-height: calc(100vh - 3rem);
    overflow: auto;
  }

  .accounts-detail-modal .accounts-selected-panel {
    position: static;
    max-height: none;
    overflow: visible;
    border: 0;
    background: transparent;
  }

  .accounts-detail-modal .accounts-management-header {
    padding-right: .25rem;
  }

  .accounts-page .accounts-table td,
  .accounts-page .accounts-table th {
    vertical-align: middle;
  }

  @media (max-width: 991.98px) {
    .accounts-page .accounts-voucher-list,
    .accounts-page .accounts-voucher-list tbody {
      display: block;
    }
    .accounts-page .accounts-voucher-list thead {
      position: absolute;
      width: 1px;
      height: 1px;
      overflow: hidden;
      clip-path: inset(50%);
    }
    .accounts-page .accounts-voucher-list tbody tr {
      display: grid;
      grid-template-columns: minmax(0, 1fr);
      margin-bottom: .75rem;
      padding: .5rem;
      border: 1px solid var(--mdb-border-color);
      border-radius: 8px;
    }
    .accounts-page .accounts-voucher-list td {
      max-width: none;
      padding: .4rem .6rem;
      border: 0;
    }
    .accounts-page .accounts-voucher-list td[data-label]::before {
      content: attr(data-label);
      display: block;
      color: var(--mdb-secondary-color);
      font-size: .8rem;
    }
    .accounts-page .accounts-voucher-list button {
      width: 100%;
      min-height: 44px;
    }
  }

  .accounts-page .accounts-cell {
    max-width: 300px;
    overflow-wrap: anywhere;
    word-break: break-word;
  }

  .accounts-page .accounts-status {
    display: inline-flex;
    align-items: center;
    border-radius: 999px;
    padding: .2rem .55rem;
    font-size: .76rem;
    border: 1px solid var(--business-light-strong, rgba(255,255,255,.16));
  }

  .accounts-page .accounts-user-row {
    display: grid;
    grid-template-columns: minmax(220px, 1fr) 150px 150px auto;
    gap: .75rem;
    align-items: center;
    padding: .9rem 0;
    border-bottom: 1px solid var(--business-light-line, rgba(255,255,255,.08));
  }

  .accounts-page .accounts-user-row:last-child {
    border-bottom: 0;
  }

  .accounts-page .accounts-user-row .accounts-cell {
    max-width: none;
    min-width: 0;
  }

  .accounts-page .accounts-event-row {
    display: grid;
    grid-template-columns: minmax(0, 1fr);
    gap: .75rem;
    align-items: start;
    padding: .7rem 0;
    border-bottom: 1px solid var(--business-light-line, rgba(255,255,255,.08));
  }

  .accounts-page .accounts-event-row:last-child {
    border-bottom: 0;
  }

  .accounts-page .accounts-registration-row {
    border: 1px solid var(--business-light-line, rgba(255,255,255,.12));
    border-radius: 8px;
    background: var(--business-light-tint, rgba(255,255,255,.025));
    margin-bottom: 1rem;
    overflow: hidden;
  }

  .accounts-page .accounts-registration-row:last-child {
    margin-bottom: 0;
  }

  .accounts-page .accounts-registration-header {
    align-items: flex-start;
    border-bottom: 1px solid var(--business-light-line, rgba(255,255,255,.09));
    display: flex;
    gap: 1rem;
    justify-content: space-between;
    padding: 1rem 1.25rem;
  }

  .accounts-page .accounts-registration-summary {
    color: var(--mdb-secondary-color);
    margin: .35rem 0 0;
  }

  .accounts-page .accounts-registration-body {
    display: grid;
    grid-template-columns: minmax(0, 1fr) minmax(300px, 390px);
  }

  .accounts-page .accounts-registration-details {
    max-width: none;
    min-width: 0;
    padding: 1.25rem;
  }

  .accounts-page .accounts-registration-actions {
    background: var(--business-light-tint-strong, rgba(0,0,0,.08));
    border-left: 1px solid var(--business-light-line, rgba(255,255,255,.09));
    padding: 1.25rem;
  }

  .accounts-page .accounts-request-decision {
    display: flex;
    flex-direction: column;
  }

  .accounts-page .accounts-request-decision-copy {
    color: var(--mdb-secondary-color);
    font-size: .82rem;
    margin: -.35rem 0 1rem;
  }

  .accounts-page .accounts-request-decision-actions {
    display: grid;
    gap: .6rem;
    grid-template-columns: minmax(0, 1fr) auto;
    margin-top: auto;
    padding-top: .25rem;
  }

  .accounts-page .accounts-test-reset {
    border-top: 1px solid rgba(255, 82, 105, .32);
    margin-top: 1rem;
    padding-top: 1rem;
  }

  .accounts-page .accounts-test-reset > summary {
    color: var(--mdb-danger);
    cursor: pointer;
    font-size: .82rem;
    font-weight: 700;
    list-style-position: inside;
  }

  .accounts-page .accounts-test-reset-form {
    background: rgba(255, 82, 105, .06);
    border: 1px solid rgba(255, 82, 105, .28);
    border-radius: 8px;
    margin-top: .85rem;
    padding: 1rem;
  }

  .accounts-page .accounts-request-grid {
    display: grid;
    grid-template-columns: repeat(2, minmax(0, 1fr));
    gap: .35rem .9rem;
    margin-top: .75rem;
  }

  .accounts-page .accounts-request-label {
    color: var(--mdb-secondary-color);
    display: block;
    font-size: .72rem;
    line-height: 1.2;
    margin-bottom: .1rem;
    text-transform: uppercase;
  }

  .accounts-page .accounts-request-value {
    overflow-wrap: anywhere;
  }

  .accounts-page .accounts-action-title {
    color: var(--mdb-secondary-color);
    font-size: .78rem;
    font-weight: 700;
    letter-spacing: 0;
    margin-bottom: .75rem;
    text-transform: uppercase;
  }

  .accounts-page .accounts-empty-state {
    min-height: 230px;
    display: flex;
    flex-direction: column;
    justify-content: center;
  }

  .accounts-page .accounts-scroll-list {
    max-height: 540px;
    overflow: auto;
    padding-right: .35rem;
  }

  .accounts-page .accounts-scroll-list::-webkit-scrollbar {
    width: 8px;
  }

  .accounts-page .accounts-scroll-list::-webkit-scrollbar-thumb {
    background: var(--business-light-tint-strong, rgba(255,255,255,.18));
    border-radius: 999px;
  }

  .accounts-page .accounts-event-actions {
    display: flex;
    flex-wrap: wrap;
    gap: .45rem;
    align-items: center;
  }

  .accounts-page .accounts-event-actions .form-select {
    width: auto;
    min-width: 118px;
  }

  .accounts-page .accounts-admin-workspace {
    align-items: flex-start;
  }

  .accounts-page .accounts-selected-panel {
    min-width: 0;
    position: static;
    max-height: none;
    overflow: visible;
  }

  .accounts-page .accounts-list-panel .accounts-table {
    font-size: .9rem;
  }

  .accounts-page .accounts-list-panel {
    max-height: calc(100vh - 104px);
    overflow: auto;
  }

  .accounts-page .accounts-list-panel .table-responsive {
    overflow: visible;
  }

  .accounts-page .accounts-list-panel .accounts-table,
  .accounts-page .accounts-list-panel .accounts-table tbody {
    display: block;
  }

  .accounts-page .accounts-list-panel .accounts-table thead {
    display: none;
  }

  .accounts-page .accounts-list-panel .accounts-table tbody {
    display: grid;
    gap: .45rem;
  }

  .accounts-page .accounts-list-panel .accounts-table tr {
    display: grid;
    grid-template-columns: minmax(0, 1fr) auto;
    gap: .25rem .6rem;
    align-items: center;
    padding: .65rem .5rem;
    border-bottom: 1px solid var(--business-light-line, rgba(255,255,255,.08));
  }

  .accounts-page .accounts-list-panel .accounts-table tr:last-child {
    border-bottom: 0;
  }

  .accounts-page .accounts-list-panel .accounts-table td {
    border-bottom: 0;
    padding: 0;
  }

  .accounts-page .accounts-list-panel .accounts-cell {
    max-width: none;
    min-width: 0;
    overflow-wrap: normal;
    word-break: normal;
  }

  .accounts-page .accounts-list-panel .accounts-cell .fw-bold,
  .accounts-page .accounts-list-panel .accounts-cell .small {
    display: block;
    overflow: hidden;
    text-overflow: ellipsis;
    white-space: nowrap;
  }

  .accounts-page .accounts-list-panel .accounts-account-email {
    display: none;
  }

  .accounts-page .accounts-list-panel .accounts-status {
    white-space: nowrap;
  }

  .accounts-page .accounts-list-panel .accounts-table .btn {
    min-width: 0;
    padding: .32rem .6rem;
  }

  .accounts-page .accounts-list-panel .accounts-table td:nth-child(1) {
    grid-column: 1;
    grid-row: 1;
  }

  .accounts-page .accounts-list-panel .accounts-table td:nth-child(3) {
    grid-column: 1;
    grid-row: 2;
  }

  .accounts-page .accounts-list-panel .accounts-table td:nth-child(5) {
    grid-column: 1;
    grid-row: 3;
    font-size: .85rem;
  }

  .accounts-page .accounts-list-panel .accounts-table td:nth-child(6) {
    grid-column: 2;
    grid-row: 1 / span 3;
    justify-self: end;
  }

  .accounts-page .accounts-list-panel .accounts-page-count {
    display: none;
  }

  .accounts-page .accounts-list-search-row {
    display: grid;
    grid-template-columns: minmax(0, 1fr) minmax(130px, 180px);
    gap: .5rem;
    align-items: end;
  }

  .accounts-page .accounts-list-panel .accounts-list-search-row {
    grid-template-columns: 1fr;
  }

  .accounts-page .accounts-selected-panel .accounts-user-row {
    grid-template-columns: minmax(180px, 1fr) minmax(110px, 135px) minmax(110px, 135px) auto;
  }

  .accounts-page .accounts-selected-panel .accounts-user-row .d-flex {
    flex-wrap: wrap;
    justify-content: flex-end;
  }

  .accounts-page .accounts-requests-compact {
    padding: .9rem 1rem !important;
  }

  .accounts-page .accounts-requests-compact > .d-flex {
    margin-bottom: .45rem !important;
  }

  .accounts-page .accounts-requests-compact .accounts-requests-empty {
    padding-top: .15rem !important;
    padding-bottom: .15rem !important;
  }

  @media (min-width: 1200px) {
    .accounts-page .accounts-list-panel .accounts-table th:nth-child(2),
    .accounts-page .accounts-list-panel .accounts-table td:nth-child(2),
    .accounts-page .accounts-list-panel .accounts-table th:nth-child(4),
    .accounts-page .accounts-list-panel .accounts-table td:nth-child(4) {
      display: none;
    }

    .accounts-page .accounts-list-panel .accounts-table th,
    .accounts-page .accounts-list-panel .accounts-table td {
      padding-left: .45rem;
      padding-right: .45rem;
    }
  }

  .accounts-page .accounts-event-search-list {
    display: grid;
    gap: .5rem;
    max-height: 320px;
    overflow: auto;
    padding-right: .35rem;
  }

  .accounts-page .accounts-event-bulk-toolbar {
    display: grid;
    grid-template-columns: minmax(150px, 220px) minmax(180px, 1fr);
    gap: .75rem;
    align-items: end;
    padding: .75rem;
    border: 1px solid var(--business-light-line, rgba(255,255,255,.1));
    border-radius: 8px;
    background: var(--business-light-tint, rgba(255,255,255,.025));
  }

  .accounts-page .accounts-event-search-row {
    display: grid;
    grid-template-columns: auto minmax(0, 1fr) auto;
    gap: .75rem;
    align-items: start;
    padding: .65rem .75rem;
    border: 1px solid var(--business-light-line, rgba(255,255,255,.1));
    border-radius: 8px;
    background: var(--business-light-tint, rgba(255,255,255,.025));
  }

  .accounts-page .accounts-event-search-row:has(input:enabled):hover {
    border-color: rgba(244,177,32,.35);
    background: var(--business-light-tint, rgba(255,255,255,.045));
  }

  .accounts-page .accounts-event-search-row input[type="checkbox"] {
    margin-top: .25rem;
  }

  @media (max-width: 575.98px) {
    .accounts-page .accounts-event-search-row {
      grid-template-columns: auto minmax(0, 1fr);
      row-gap: .4rem;
    }
    .accounts-page .accounts-event-search-row .accounts-status {
      grid-column: 2;
      justify-self: start;
    }
  }

  .accounts-page .accounts-management-header {
    display: flex;
    gap: 1rem;
    justify-content: space-between;
    align-items: flex-start;
    border-bottom: 1px solid var(--business-light-line, rgba(255,255,255,.08));
    padding-bottom: 1rem;
    margin-bottom: 1.25rem;
  }

  .accounts-page .accounts-management-meta {
    display: flex;
    flex-wrap: wrap;
    gap: .5rem;
  }

  .accounts-page .accounts-management-tabs .nav-link {
    color: var(--mdb-secondary-color);
  }

  .accounts-page .accounts-management-tabs .nav-link.active {
    background: var(--business-light-tint-strong, rgba(255,255,255,.08));
    border-color: var(--business-light-strong, rgba(255,255,255,.18));
    color: var(--mdb-body-color);
  }

  .accounts-page .accounts-client-overview {
    border: 0;
    background: transparent;
    padding: 0 !important;
  }

  .accounts-page .accounts-client-hero {
    display: flex;
    flex-wrap: wrap;
    justify-content: space-between;
    align-items: flex-start;
    gap: 1rem;
    padding-bottom: .7rem;
    border-bottom: 1px solid var(--business-light-line, rgba(255,255,255,.08));
  }

  .accounts-page .accounts-client-chipbar,
  .accounts-page .accounts-client-tasks {
    display: flex;
    flex-wrap: wrap;
    gap: .5rem;
  }

  .accounts-page .accounts-client-chip {
    display: inline-flex;
    align-items: center;
    min-height: 1.7rem;
    padding: .2rem .55rem;
    border: 1px solid var(--business-light-line, rgba(255,255,255,.14));
    border-radius: 999px;
    background: var(--business-light-tint, rgba(255,255,255,.05));
    color: var(--mdb-secondary-color);
    font-size: .78rem;
    font-weight: 700;
  }

  .accounts-page .accounts-client-task {
    display: grid;
    grid-template-columns: auto minmax(0, 1fr) auto;
    gap: .65rem;
    align-items: center;
    flex: 1 1 260px;
    min-height: 66px;
    padding: .6rem .7rem;
    border: 1px solid var(--business-light-line, rgba(255,255,255,.1));
    border-radius: 8px;
    background: var(--business-light-tint, rgba(255,255,255,.025));
  }

  .accounts-page .accounts-client-task.is-current {
    border-color: rgba(244,177,32,.5);
    background: rgba(244,177,32,.06);
  }

  .accounts-page .accounts-client-task.is-complete {
    border-color: rgba(20,164,77,.36);
  }

  .accounts-page .accounts-client-task.is-muted {
    opacity: .72;
  }

  .accounts-page .accounts-client-task-marker {
    display: inline-flex;
    align-items: center;
    justify-content: center;
    width: 1.8rem;
    height: 1.8rem;
    border-radius: 999px;
    background: var(--business-light-tint-strong, rgba(255,255,255,.1));
    font-weight: 800;
  }

  .accounts-page .accounts-client-task.is-complete .accounts-client-task-marker {
    background: var(--mdb-success);
    color: #fff;
  }

  .accounts-page .accounts-client-task.is-current .accounts-client-task-marker {
    background: var(--mdb-warning);
    color: #111;
  }

  .accounts-page .accounts-collapsible {
    border: 1px solid var(--business-light-line, rgba(255,255,255,.1));
    border-radius: 8px;
    background: var(--business-light-tint, rgba(255,255,255,.025));
  }

  .accounts-page .accounts-collapsible summary {
    display: flex;
    justify-content: space-between;
    gap: 1rem;
    align-items: center;
    cursor: pointer;
    list-style: none;
    padding: .7rem .85rem;
  }

  .accounts-page .accounts-collapsible summary::-webkit-details-marker {
    display: none;
  }

  .accounts-page .accounts-collapsible summary i {
    color: var(--mdb-secondary-color);
    transition: transform .16s ease;
  }

  .accounts-page .accounts-collapsible[open] summary {
    border-bottom: 1px solid var(--business-light-line, rgba(255,255,255,.08));
  }

  .accounts-page .accounts-collapsible[open] summary i {
    transform: rotate(180deg);
  }

  .accounts-page .accounts-collapsible-body {
    padding: 1rem;
  }

  .accounts-page .accounts-management-header.is-client {
    margin-bottom: .65rem;
    padding-bottom: .65rem;
  }

  .accounts-page .accounts-panel.accounts-client-management {
    border: 0;
    background: transparent;
    padding: 0 !important;
  }

  .accounts-page .accounts-client-management .accounts-management-header {
    display: none;
  }

  .accounts-page .accounts-client-management .accounts-management-tabs {
    margin-bottom: .9rem !important;
  }

  .accounts-page .accounts-client-management .accounts-tab-panel > .mb-3 {
    margin-bottom: .75rem !important;
  }

  .accounts-page .accounts-tab-panel.d-none {
    display: none !important;
  }

  @media (max-width: 991.98px) {
    .accounts-page .accounts-user-row,
    .accounts-page .accounts-event-row,
    .accounts-page .accounts-registration-body {
      grid-template-columns: 1fr;
    }

    .accounts-page .accounts-registration-header {
      flex-direction: column;
    }

    .accounts-page .accounts-registration-actions {
      border-left: 0;
      border-top: 1px solid var(--business-light-line, rgba(255,255,255,.09));
    }

    .accounts-page .accounts-request-grid {
      grid-template-columns: 1fr;
    }

    .accounts-page .accounts-management-header {
      flex-direction: column;
    }

    .accounts-page .accounts-selected-panel {
      position: static;
      max-height: none;
    }

    .accounts-page .accounts-list-panel {
      max-height: none;
      overflow: visible;
    }

    .accounts-page .accounts-client-task {
      grid-template-columns: auto minmax(0, 1fr);
    }

    .accounts-page .accounts-client-task .btn {
      grid-column: 2;
      justify-self: start;
    }

    .accounts-page .accounts-event-bulk-toolbar {
      grid-template-columns: 1fr;
    }

    .accounts-page .accounts-list-search-row {
      grid-template-columns: 1fr;
    }
  }
</style>
<link rel="stylesheet" href="/assets/css/runpro-team.css?v=20261206-4"/>
<script src="/assets/js/runpro-team.js?v=20261206" defer></script>

<section class="accounts-page business-page">
  <div class="row gx-xl-5">
    <div class="col-lg-12 mb-4 mb-lg-0 h-100">
      <div class="card shadow-0 business-page-card">
        <div class="card-body business-page-body">

          <cfif VARIABLES.businessAccountsCanAdminAll>
            <div class="business-page-header d-flex flex-column flex-lg-row justify-content-between gap-3 mb-3">
              <div>
                <div class="team-kicker">Business / Administração</div>
                <h1 class="business-page-title mb-1">Administração de contas</h1>
                <p class="text-muted mb-0">
                    Cadastre empresas, aprove solicitações de acesso e gerencie usuários e eventos vinculados.
                </p>
              </div>

              <div class="text-lg-end">
                <cfoutput><a class="btn btn-warning" href="./?conta_nova=1&busca=#urlEncodedFormat(URL.busca)#">Nova conta</a></cfoutput>
              </div>
            </div>
          </cfif>

          <cfif VARIABLES.businessAccountsCanAdminAll>
            <div class="accounts-kpis business-kpi-grid mb-4">
              <div class="accounts-kpi business-kpi">
                <div class="accounts-kpi-label">Contas</div>
                <div class="accounts-kpi-value"><cfoutput>#LSNumberFormat(VARIABLES.accountsTotal)#</cfoutput></div>
              </div>
              <div class="accounts-kpi business-kpi">
                <div class="accounts-kpi-label">Ativas</div>
                <div class="accounts-kpi-value"><cfoutput>#LSNumberFormat(VARIABLES.accountsActiveTotal)#</cfoutput></div>
              </div>
              <div class="accounts-kpi business-kpi">
                <div class="accounts-kpi-label">Pendentes</div>
                <div class="accounts-kpi-value"><cfoutput>#LSNumberFormat(VARIABLES.accountsPendingTotal)#</cfoutput></div>
              </div>
              <div class="accounts-kpi business-kpi">
                <div class="accounts-kpi-label">Revisões</div>
                <div class="accounts-kpi-value"><cfoutput>#LSNumberFormat(VARIABLES.accountsRegistrationPendingTotal + VARIABLES.accountsMedicalAccessPendingTotal)#</cfoutput></div>
              </div>
              <div class="accounts-kpi business-kpi">
                <div class="accounts-kpi-label">Usuários vinculados</div>
                <div class="accounts-kpi-value"><cfoutput>#LSNumberFormat(VARIABLES.accountsLinkedUsersTotal)#</cfoutput></div>
              </div>
              <div class="accounts-kpi business-kpi">
                <div class="accounts-kpi-label">Eventos ativos</div>
                <div class="accounts-kpi-value"><cfoutput>#LSNumberFormat(VARIABLES.accountsLinkedEventsTotal)#</cfoutput></div>
              </div>
            </div>
          </cfif>
          <cfinclude template="delegation_queue.cfm"/>

          <cfif len(trim(VARIABLES.accountsNoticeMessage))>
            <div class="alert alert-success" role="alert">
              <cfoutput>#encodeForHTML(VARIABLES.accountsNoticeMessage)#</cfoutput>
            </div>
          </cfif>

          <cfif NOT VARIABLES.businessAccountsTablesReady>
            <div class="alert alert-warning" role="alert">
              <strong>Estrutura pendente.</strong> Aplique as tabelas de contas, usuários e eventos para liberar o cadastro.
            </div>
          </cfif>

          <cfif VARIABLES.businessAccountsCanAdminAll AND VARIABLES.businessAccountsTablesReady AND NOT VARIABLES.businessAccountRegistrationTableReady>
            <div class="alert alert-warning" role="alert">
              <strong>Estrutura pendente.</strong> Aplique a tabela de solicitações para revisar cadastros externos.
            </div>
          </cfif>

          <cfif len(trim(VARIABLES.accountsSaveErrorMessage)) AND VARIABLES.businessAccountsTablesReady>
            <div class="alert alert-danger" role="alert">
              <cfoutput>#encodeForHTML(VARIABLES.accountsSaveErrorMessage)#</cfoutput>
            </div>
          </cfif>

          <cfif len(trim(VARIABLES.accountsUserSaveErrorMessage))>
            <div class="alert alert-danger" role="alert">
              <cfoutput>#encodeForHTML(VARIABLES.accountsUserSaveErrorMessage)#</cfoutput>
            </div>
          </cfif>

          <cfif len(trim(VARIABLES.accountsEventSaveErrorMessage))>
            <div class="alert alert-danger" role="alert">
              <cfoutput>#encodeForHTML(VARIABLES.accountsEventSaveErrorMessage)#</cfoutput>
            </div>
          </cfif>

          <cfif len(trim(VARIABLES.accountsRegistrationSaveErrorMessage))>
            <div class="alert alert-danger" role="alert">
              <cfoutput>#encodeForHTML(VARIABLES.accountsRegistrationSaveErrorMessage)#</cfoutput>
            </div>
          </cfif>

          <cfif len(trim(VARIABLES.accountsVoucherSaveErrorMessage))>
            <div class="alert alert-danger" role="alert">
              <cfoutput>#encodeForHTML(VARIABLES.accountsVoucherSaveErrorMessage)#</cfoutput>
            </div>
          </cfif>

          <cfif len(trim(VARIABLES.accountsAccessSaveErrorMessage))>
            <div class="alert alert-danger" role="alert">
              <cfoutput>#encodeForHTML(VARIABLES.accountsAccessSaveErrorMessage)#</cfoutput>
            </div>
          </cfif>

          <cfif len(trim(VARIABLES.accountsMedicalAccessErrorMessage))>
            <div class="alert alert-danger" role="alert">
              <cfoutput>#encodeForHTML(VARIABLES.accountsMedicalAccessErrorMessage)#</cfoutput>
            </div>
          </cfif>

          <cfif VARIABLES.accountsClientOverviewReady>
            <cfif VARIABLES.accountsClientHasAccount>
              <div class="business-panel accounts-client-overview p-3 mb-3">
                <div class="accounts-client-hero mb-3">
                  <div>
                    <div class="team-kicker">Business / Equipe da conta</div>
                    <div class="d-flex flex-wrap align-items-center gap-2 mb-2">
                      <h1 class="mb-0"><cfoutput>#encodeForHTML(VARIABLES.accountsClientName)#</cfoutput></h1>
                      <span class="accounts-status"><cfoutput>#encodeForHTML(VARIABLES.accountsClientStatus)#</cfoutput></span>
                    </div>
                    <div class="accounts-client-chipbar">
                      <span class="accounts-client-chip"><cfoutput>#encodeForHTML(VARIABLES.accountsClientRoleLabel)#</cfoutput></span>
                      <span class="accounts-client-chip"><cfoutput>#LSNumberFormat(VARIABLES.accountsClientUsersActive)#</cfoutput> <cfif VARIABLES.accountsClientUsersActive EQ 1>usuário ativo<cfelse>usuários ativos</cfif></span>
                      <span class="accounts-client-chip"><cfoutput>#LSNumberFormat(VARIABLES.accountsClientEventsActive)#</cfoutput> <cfif VARIABLES.accountsClientEventsActive EQ 1>evento ativo<cfelse>eventos ativos</cfif></span>
                    </div>
                  </div>
                </div>

                <details class="team-operations">
                  <summary>Situação da conta e dos eventos</summary>
                <div class="accounts-client-tasks">
                  <div class="accounts-client-task <cfif VARIABLES.accountsClientStatus EQ 'ATIVA'>is-complete<cfelse>is-current</cfif>">
                    <span class="accounts-client-task-marker"><cfif VARIABLES.accountsClientStatus EQ "ATIVA"><i class="fa-solid fa-check"></i><cfelse>1</cfif></span>
                    <div>
                      <h6 class="mb-1">Conta aprovada</h6>
                      <p class="text-muted small mb-0"><cfif VARIABLES.accountsClientStatus EQ "ATIVA">Acesso liberado para operar a empresa.<cfelse>Aguardando aprovação da conta.</cfif></p>
                    </div>
                    <span class="accounts-status"><cfoutput>#encodeForHTML(VARIABLES.accountsClientStatus)#</cfoutput></span>
                  </div>

                  <div class="accounts-client-task <cfif VARIABLES.accountsClientUsersActive GT 0>is-complete<cfelse>is-current</cfif>">
                    <span class="accounts-client-task-marker"><cfif VARIABLES.accountsClientUsersActive GT 0><i class="fa-solid fa-check"></i><cfelse>2</cfif></span>
                    <div>
                      <h6 class="mb-1">Equipe</h6>
                      <p class="text-muted small mb-0"><cfoutput>#LSNumberFormat(VARIABLES.accountsClientUsersActive)#</cfoutput> usuário(s) ativo(s) nesta conta.</p>
                    </div>
                    <cfoutput><a class="btn btn-sm btn-outline-warning" href="./?conta_id=#urlEncodedFormat(VARIABLES.accountsClientSelectedId)#&tab=usuarios##conta-gerenciamento">Gerenciar</a></cfoutput>
                  </div>

                  <div class="accounts-client-task <cfif VARIABLES.accountsClientEventsActive GT 0>is-complete<cfelseif VARIABLES.accountsClientStatus EQ 'ATIVA'>is-current<cfelse>is-muted</cfif>">
                    <span class="accounts-client-task-marker"><cfif VARIABLES.accountsClientEventsActive GT 0><i class="fa-solid fa-check"></i><cfelse>3</cfif></span>
                    <div>
                      <h6 class="mb-1">Eventos</h6>
                      <p class="text-muted small mb-0"><cfif VARIABLES.accountsClientEventsActive GT 0>Eventos ativos liberados para operação.<cfelse>Solicite o primeiro evento para liberar inscrições e marketing.</cfif></p>
                    </div>
                    <cfif VARIABLES.accountsClientEventsActive GT 0>
                      <a class="btn btn-sm btn-outline-warning" href="/eventos/">Operar</a>
                    <cfelse>
                      <a class="btn btn-sm btn-warning" href="/eventos/">Solicitar</a>
                    </cfif>
                  </div>
                </div>
                </details>
              </div>
            <cfelse>
              <div class="business-empty-state mb-4">
                <h5 class="mb-2">Conta ainda não localizada</h5>
                <p class="text-muted mb-3">Quando sua empresa for aprovada, este espaço mostrará equipe, eventos e próximas ações.</p>
                <a class="btn btn-sm btn-outline-warning" href="/cadastro/">Abrir cadastro</a>
              </div>
            </cfif>
          </cfif>

          <cfif VARIABLES.businessAccountsCanReviewExistingRequests>
            <div id="solicitacoes-saude" class="accounts-panel accounts-review mb-4 <cfif VARIABLES.accountsMedicalAccessPendingTotal EQ 0>accounts-requests-compact</cfif>">
              <div class="accounts-review-heading">
                <div>
                  <h2 class="accounts-review-title">Acesso médico às Centrais de Saúde</h2>
                  <div class="text-muted small">
                    <cfoutput><strong>#LSNumberFormat(VARIABLES.accountsMedicalAccessPendingTotal)#</strong> aguardando decisão</cfoutput>
                  </div>
                </div>
              </div>

              <cfif NOT VARIABLES.businessMedicalAccessTableReady>
                <div class="text-muted py-3">A fila médica será exibida depois que sua estrutura for aplicada.</div>
              <cfelseif qBusinessMedicalAccessRequests.recordcount>
                <cfoutput query="qBusinessMedicalAccessRequests">
                  <details class="accounts-registration-row"<cfif qBusinessMedicalAccessRequests.recordcount EQ 1> open</cfif>>
                    <summary class="accounts-registration-header">
                      <span class="accounts-registration-overview">
                        <span class="accounts-registration-summary">
                          <strong class="text-body">#encodeForHTML(usuario_nome)#</strong>
                          solicitou acesso médico à Central de
                          <strong class="text-body">#encodeForHTML(nome_evento)#</strong>.
                        </span>
                        <span class="accounts-review-tags">
                          <span class="accounts-status">Solicitação ## #id_solicitacao#</span>
                          <span class="accounts-status">Evento ## #id_evento#</span>
                          <span class="accounts-status">Médico</span>
                        </span>
                      </span>
                      <span class="accounts-review-control">
                        <span>Aguardando decisão</span>
                        <i class="fa-solid fa-chevron-down" aria-hidden="true"></i>
                      </span>
                    </summary>

                    <div class="accounts-registration-body">
                      <section class="accounts-registration-details accounts-cell" aria-label="Dados da solicitação médica">
                        <div class="accounts-action-title mb-2">Dados da solicitação</div>
                        <div class="accounts-request-grid small">
                          <div>
                            <span class="accounts-request-label">Conta</span>
                            <span class="accounts-request-value">#encodeForHTML(nome_conta)#</span>
                          </div>
                          <div>
                            <span class="accounts-request-label">Usuário</span>
                            <span class="accounts-request-value">#encodeForHTML(usuario_nome)#</span>
                          </div>
                          <div>
                            <span class="accounts-request-label">E-mail</span>
                            <span class="accounts-request-value">#encodeForHTML(usuario_email)#</span>
                          </div>
                          <div>
                            <span class="accounts-request-label">Perfil solicitado</span>
                            <span class="accounts-request-value">Médico</span>
                          </div>
                        </div>
                        <cfif len(trim(mensagem & ""))>
                          <div class="small mt-3">
                            <span class="accounts-request-label">Mensagem</span>
                            #encodeForHTML(mensagem)#
                          </div>
                        </cfif>
                        <div class="small text-muted mt-2">Criada em #dateTimeFormat(data_criacao, "dd/mm/yyyy HH:nn")#</div>
                      </section>

                      <div class="accounts-registration-actions">
                        <form method="post" action="./##solicitacoes-saude" class="accounts-request-decision">
                          <div class="accounts-action-title">Decisão da solicitação</div>
                          <p class="accounts-request-decision-copy">Ao aprovar, o usuário será vinculado à conta com o perfil Médico e poderá operar esta Central.</p>
                          <input type="hidden" name="id_solicitacao_medica" value="#id_solicitacao#"/>
                          <input type="hidden" name="business_account_access_csrf" value="#encodeForHTMLAttribute(VARIABLES.businessAccountContextCsrf)#"/>

                          <label class="form-label small" for="nota-medica-#id_solicitacao#">Nota da decisão <span class="text-muted">(opcional)</span></label>
                          <textarea class="form-control form-control-sm mb-3" id="nota-medica-#id_solicitacao#" name="observacao_revisor_medica" rows="3"></textarea>

                          <div class="accounts-request-decision-actions">
                            <button class="btn btn-sm btn-warning" type="submit" name="medical_access_action" value="aprovar">Aprovar como Médico</button>
                            <button class="btn btn-sm btn-outline-danger" type="submit" name="medical_access_action" value="recusar" onclick="return confirm('Recusar esta solicitação de acesso médico?');">Recusar</button>
                          </div>
                        </form>
                      </div>
                    </div>
                  </details>
                </cfoutput>
              <cfelse>
                <div class="accounts-requests-empty"><i class="fa-solid fa-check" aria-hidden="true"></i> Nenhuma solicitação médica pendente.</div>
              </cfif>
            </div>

            <div class="accounts-panel accounts-review mb-4 <cfif VARIABLES.accountsRegistrationPendingTotal EQ 0>accounts-requests-compact</cfif>">
              <div class="accounts-review-heading">
                <div>
                  <h2 class="accounts-review-title"><cfif VARIABLES.businessAccountsCanAdminAll>Solicitações de acesso<cfelse>Pedidos de acesso à sua conta</cfif></h2>
                  <div class="text-muted small">
                    <cfoutput><strong>#LSNumberFormat(VARIABLES.accountsRegistrationPendingTotal)#</strong> aguardando decisão · #LSNumberFormat(VARIABLES.accountsRegistrationTotal)# no total</cfoutput>
                  </div>
                </div>
                <a class="btn btn-sm btn-outline-warning accounts-review-link" href="/cadastro/" target="_blank" rel="noopener" aria-label="Abrir cadastro público em outra aba">Abrir cadastro público <i class="fa-solid fa-arrow-up-right-from-square ms-2" aria-hidden="true"></i></a>
              </div>

              <cfif NOT VARIABLES.businessAccountRegistrationTableReady>
                <div class="text-muted py-3">A fila será exibida depois que a estrutura de solicitações for aplicada.</div>
              <cfelseif qBusinessAccountRegistrationRequests.recordcount>
                <cfoutput query="qBusinessAccountRegistrationRequests">
                  <details class="accounts-registration-row"<cfif qBusinessAccountRegistrationRequests.recordcount EQ 1> open</cfif>>
                    <summary class="accounts-registration-header">
                      <span class="accounts-registration-overview">
                        <span class="accounts-registration-summary">
                          <strong class="text-body">#encodeForHTML(qBusinessAccountRegistrationRequests.nome_responsavel)#</strong>
                          solicitou acesso à conta
                          <strong class="text-body">#encodeForHTML(qBusinessAccountRegistrationRequests.nome_empresa)#</strong>.
                        </span>
                        <span class="accounts-review-tags">
                          <span class="accounts-status">Solicitação ## #qBusinessAccountRegistrationRequests.id_solicitacao#</span>
                          <span class="accounts-status">#encodeForHTML(qBusinessAccountRegistrationRequests.tipo_prestador)#</span>
                          <span class="accounts-status">#encodeForHTML(qBusinessAccountRegistrationRequests.tipo_titular)#</span>
                          <cfif qBusinessAccountRegistrationRequests.status_conta EQ "ATIVA">
                            <span class="accounts-status">Pedido de acesso à conta existente</span>
                          </cfif>
                          <cfif len(trim(qBusinessAccountRegistrationRequests.voucher_codigo))>
                            <span class="accounts-status">Voucher #encodeForHTML(qBusinessAccountRegistrationRequests.voucher_codigo)#</span>
                          </cfif>
                        </span>
                      </span>
                      <span class="accounts-review-control">
                        <span>Aguardando decisão</span>
                        <i class="fa-solid fa-chevron-down" aria-hidden="true"></i>
                      </span>
                    </summary>

                    <div class="accounts-registration-body">
                      <section class="accounts-registration-details accounts-cell" aria-label="Dados da solicitação">
                      <div class="d-flex flex-wrap align-items-center gap-2 mb-2">
                        <div class="accounts-action-title mb-0">Dados da solicitação</div>
                      </div>
                      <div class="accounts-request-grid small">
                        <div>
                          <span class="accounts-request-label">Documento</span>
                          <span class="accounts-request-value">#encodeForHTML(qBusinessAccountRegistrationRequests.documento)#</span>
                        </div>
                        <div>
                          <span class="accounts-request-label">Responsável</span>
                          <span class="accounts-request-value">#encodeForHTML(qBusinessAccountRegistrationRequests.nome_responsavel)#</span>
                        </div>
                        <div>
                          <span class="accounts-request-label">E-mail</span>
                          <span class="accounts-request-value">#encodeForHTML(qBusinessAccountRegistrationRequests.email_responsavel)#</span>
                        </div>
                        <cfif len(trim(qBusinessAccountRegistrationRequests.telefone_responsavel))>
                          <div>
                            <span class="accounts-request-label">Telefone</span>
                            <span class="accounts-request-value">#encodeForHTML(qBusinessAccountRegistrationRequests.telefone_responsavel)#</span>
                          </div>
                        </cfif>
                        <cfif len(trim(qBusinessAccountRegistrationRequests.cidade)) OR len(trim(qBusinessAccountRegistrationRequests.estado))>
                          <div>
                            <span class="accounts-request-label">Local</span>
                            <span class="accounts-request-value">#encodeForHTML(qBusinessAccountRegistrationRequests.cidade)#<cfif len(trim(qBusinessAccountRegistrationRequests.estado))>/#encodeForHTML(qBusinessAccountRegistrationRequests.estado)#</cfif></span>
                          </div>
                        </cfif>
                        <cfif len(trim(qBusinessAccountRegistrationRequests.site))>
                          <cfset VARIABLES.accountRegistrationSiteUrl = trim(qBusinessAccountRegistrationRequests.site)/>
                          <cfif NOT reFindNoCase("^https?://", VARIABLES.accountRegistrationSiteUrl)>
                            <cfset VARIABLES.accountRegistrationSiteUrl = "https://" & VARIABLES.accountRegistrationSiteUrl/>
                          </cfif>
                          <div>
                            <span class="accounts-request-label">Site</span>
                            <span class="accounts-request-value"><a href="#encodeForHTMLAttribute(VARIABLES.accountRegistrationSiteUrl)#" target="_blank" rel="noopener">#encodeForHTML(qBusinessAccountRegistrationRequests.site)#</a></span>
                          </div>
                        </cfif>
                        <cfif len(trim(qBusinessAccountRegistrationRequests.voucher_codigo))>
                          <div>
                            <span class="accounts-request-label">Voucher</span>
                            <span class="accounts-request-value">#encodeForHTML(qBusinessAccountRegistrationRequests.voucher_codigo)#<cfif len(trim(qBusinessAccountRegistrationRequests.voucher_credito))> - #LSCurrencyFormat(qBusinessAccountRegistrationRequests.voucher_credito)#</cfif></span>
                          </div>
                        </cfif>
                      </div>
                      <cfif len(trim(qBusinessAccountRegistrationRequests.mensagem))>
                        <div class="small mt-3">
                          <span class="accounts-request-label">Mensagem</span>
                          #encodeForHTML(qBusinessAccountRegistrationRequests.mensagem)#
                        </div>
                      </cfif>
                      <div class="small text-muted mt-2">Criada em #dateTimeFormat(qBusinessAccountRegistrationRequests.data_criacao, "dd/mm/yyyy HH:nn")#</div>
                      </section>

                      <div class="accounts-registration-actions">
                        <form method="post" action="./" class="accounts-request-decision">
                          <div class="accounts-action-title">Decisão da solicitação</div>
                          <p class="accounts-request-decision-copy">Revise os dados e defina o acesso que este usuário receberá.</p>
                          <input type="hidden" name="id_solicitacao" value="#qBusinessAccountRegistrationRequests.id_solicitacao#"/>
                          <input type="hidden" name="business_account_access_csrf" value="#encodeForHTMLAttribute(VARIABLES.businessAccountContextCsrf)#"/>

                          <cfif qBusinessAccountRegistrationRequests.status_conta EQ "ATIVA">
                            <label class="form-label small" for="papel-solicitacao-#qBusinessAccountRegistrationRequests.id_solicitacao#">Papel após a aprovação</label>
                            <select class="form-select form-select-sm mb-3" id="papel-solicitacao-#qBusinessAccountRegistrationRequests.id_solicitacao#" name="papel_solicitacao">
                              <option value="OPERADOR" selected>Operador</option>
                              <option value="ADMIN">Administrador</option>
                              <option value="VISUALIZADOR">Auditor</option>
                            </select>
                          <cfelseif VARIABLES.businessAccountsCanAdminAll>
                            <label class="form-label small" for="conta-solicitacao-#qBusinessAccountRegistrationRequests.id_solicitacao#">Associar a uma conta existente</label>
                            <select class="form-select form-select-sm mb-3" id="conta-solicitacao-#qBusinessAccountRegistrationRequests.id_solicitacao#" name="id_conta_existente">
                              <option value="">Criar nova conta</option>
                              <cfloop query="qBusinessAccountRegistrationAccountOptions">
                                <option value="#qBusinessAccountRegistrationAccountOptions.id_conta#">## #qBusinessAccountRegistrationAccountOptions.id_conta# - #encodeForHTML(qBusinessAccountRegistrationAccountOptions.nome_conta)# - #encodeForHTML(qBusinessAccountRegistrationAccountOptions.documento)# (#encodeForHTML(qBusinessAccountRegistrationAccountOptions.status)#)</option>
                              </cfloop>
                            </select>

                            <label class="form-label small" for="papel-solicitacao-#qBusinessAccountRegistrationRequests.id_solicitacao#">Papel se associar à conta existente</label>
                            <select class="form-select form-select-sm mb-3" id="papel-solicitacao-#qBusinessAccountRegistrationRequests.id_solicitacao#" name="papel_solicitacao">
                              <option value="OPERADOR" selected>Operador</option>
                              <option value="ADMIN">Administrador</option>
                              <option value="VISUALIZADOR">Auditor</option>
                            </select>
                          </cfif>

                          <label class="form-label small" for="nota-solicitacao-#qBusinessAccountRegistrationRequests.id_solicitacao#">Nota da decisão <span class="text-muted">(opcional)</span></label>
                          <textarea class="form-control form-control-sm mb-3" id="nota-solicitacao-#qBusinessAccountRegistrationRequests.id_solicitacao#" name="observacao_revisor" rows="3"></textarea>

                          <div class="accounts-request-decision-actions">
                            <button class="btn btn-sm btn-warning" type="submit" name="account_registration_action" value="aprovar">Aprovar acesso</button>
                            <button class="btn btn-sm btn-outline-danger" type="submit" name="account_registration_action" value="recusar" onclick="return confirm('Recusar esta solicitação?');">Recusar</button>
                          </div>
                        </form>

                        <cfif VARIABLES.businessAccountsCanAdminAll AND qBusinessAccountRegistrationRequests.status_conta EQ "PENDENTE">
                          <details class="accounts-test-reset">
                            <summary>Eliminar solicitação e dados de teste</summary>
                            <form method="post" action="./" class="accounts-test-reset-form">
                              <input type="hidden" name="account_pending_reset_action" value="reset"/>
                              <input type="hidden" name="id_solicitacao" value="#qBusinessAccountRegistrationRequests.id_solicitacao#"/>
                              <input type="hidden" name="business_account_access_csrf" value="#encodeForHTMLAttribute(VARIABLES.businessAccountContextCsrf)#"/>

                              <p class="small text-muted mb-3">
                                Remove esta solicitação, a conta provisória, vínculos de evento, reserva de voucher e rascunhos de publicidade. O usuário RoadRunners é preservado e poderá começar novamente.
                              </p>

                              <label class="form-label small" for="reset-email-#qBusinessAccountRegistrationRequests.id_solicitacao#">
                                Digite <strong>#encodeForHTML(qBusinessAccountRegistrationRequests.email_responsavel)#</strong> para confirmar
                              </label>
                              <input class="form-control form-control-sm mb-3" type="email" id="reset-email-#qBusinessAccountRegistrationRequests.id_solicitacao#" name="account_pending_reset_email" autocomplete="off" required/>

                              <label class="form-label small" for="reset-reason-#qBusinessAccountRegistrationRequests.id_solicitacao#">Motivo da eliminação</label>
                              <textarea class="form-control form-control-sm mb-3" id="reset-reason-#qBusinessAccountRegistrationRequests.id_solicitacao#" name="account_pending_reset_reason" rows="3" minlength="5" required></textarea>

                              <button class="btn btn-sm btn-outline-danger w-100" type="submit" onclick="return confirm('Eliminar definitivamente os dados Business desta solicitação de teste?');">
                                Eliminar dados de teste
                              </button>
                            </form>
                          </details>
                        </cfif>
                      </div>
                    </div>
                  </details>
                </cfoutput>
              <cfelse>
                <div class="accounts-requests-empty"><i class="fa-solid fa-check" aria-hidden="true"></i> Nenhuma solicitação pendente.</div>
              </cfif>
            </div>
          </cfif>

          <cfif VARIABLES.accountsShowNewForm AND VARIABLES.businessAccountsTablesReady>
            <div class="accounts-panel p-4 mb-4">
              <div class="d-flex justify-content-between align-items-start gap-3 mb-3">
                <div>
                  <h5 class="mb-1">Nova conta</h5>
                  <p class="text-muted small mb-0">A conta representa a empresa titular do acesso Business.</p>
                </div>
                <cfoutput>
                  <a class="btn btn-sm btn-outline-secondary" href="./?<cfif len(VARIABLES.accountFormId)>conta_id=#urlEncodedFormat(VARIABLES.accountFormId)#&</cfif>busca=#urlEncodedFormat(URL.busca)#&pagina=#VARIABLES.accountsPage#<cfif len(VARIABLES.accountFormId)>##conta-gerenciamento</cfif>">Fechar</a>
                </cfoutput>
              </div>

              <cfoutput>
                <form method="post" action="./?<cfif len(VARIABLES.accountFormId)>conta_id=#urlEncodedFormat(VARIABLES.accountFormId)#&editar_conta=1&</cfif>busca=#urlEncodedFormat(URL.busca)#&pagina=#VARIABLES.accountsPage#<cfif len(VARIABLES.accountFormId)>##conta-gerenciamento</cfif>">
                  <input type="hidden" name="account_action" value="salvar"/>
                  <input type="hidden" name="business_account_access_csrf" value="#encodeForHTMLAttribute(VARIABLES.businessAccountContextCsrf)#"/>
                  <input type="hidden" name="id_conta" value="#encodeForHTMLAttribute(VARIABLES.accountFormId)#"/>

                  <div class="row g-3">
                    <div class="col-12 col-lg-6">
                      <label class="form-label">Nome da conta</label>
                      <input class="form-control" type="text" name="nome_conta" value="#encodeForHTMLAttribute(VARIABLES.accountFormNome)#" maxlength="160" required/>
                    </div>

                    <div class="col-12 col-lg-3">
                      <label class="form-label">Titular</label>
                      <select class="form-select" name="tipo_titular" required>
              </cfoutput>
                        <cfloop list="#VARIABLES.accountTipoTitularList#" item="accountTipoOption">
                          <cfoutput><option value="#accountTipoOption#" <cfif VARIABLES.accountFormTipoTitular EQ accountTipoOption>selected</cfif>>#accountTipoOption#</option></cfoutput>
                        </cfloop>
              <cfoutput>
                      </select>
                    </div>

                    <div class="col-12 col-lg-3">
                      <label class="form-label">Status</label>
                      <select class="form-select" name="status" required>
              </cfoutput>
                        <cfloop list="#VARIABLES.accountStatusList#" item="accountStatusOption">
                          <cfoutput><option value="#accountStatusOption#" <cfif VARIABLES.accountFormStatus EQ accountStatusOption>selected</cfif>>#accountStatusOption#</option></cfoutput>
                        </cfloop>
              <cfoutput>
                      </select>
                    </div>

                    <div class="col-12 col-lg-4">
                      <label class="form-label">Documento</label>
                      <input class="form-control" type="text" name="documento" value="#encodeForHTMLAttribute(VARIABLES.accountFormDocumento)#" maxlength="20"/>
                      <div class="form-text">Pode ficar vazio somente em pré-cadastro PJ pendente. Confirme o CNPJ e a razão social antes de ativar.</div>
                    </div>

                    <div class="col-12 col-lg-8">
                      <label class="form-label">Nome do titular</label>
                      <input class="form-control" type="text" name="nome_titular" value="#encodeForHTMLAttribute(VARIABLES.accountFormNomeTitular)#" maxlength="200" required/>
                    </div>

                    <div class="col-12 col-lg-6">
                      <label class="form-label">E-mail principal</label>
                      <input class="form-control" type="email" name="email_principal" value="#encodeForHTMLAttribute(VARIABLES.accountFormEmail)#" maxlength="255"/>
                    </div>

                    <div class="col-12 col-lg-6">
                      <label class="form-label">Telefone principal</label>
                      <input class="form-control" type="text" name="telefone_principal" value="#encodeForHTMLAttribute(VARIABLES.accountFormTelefone)#" maxlength="30"/>
                    </div>

                    <div class="col-12 d-flex flex-column flex-lg-row gap-2 justify-content-between">
                      <div>
                        <button type="submit" class="btn btn-warning">Salvar conta</button>
                        <a class="btn btn-outline-secondary" href="./?<cfif len(VARIABLES.accountFormId)>conta_id=#urlEncodedFormat(VARIABLES.accountFormId)#&</cfif>busca=#urlEncodedFormat(URL.busca)#&pagina=#VARIABLES.accountsPage#<cfif len(VARIABLES.accountFormId)>##conta-gerenciamento</cfif>">Cancelar</a>
                      </div>
                    </div>
                  </div>
                </form>
              </cfoutput>

              <cfif len(VARIABLES.accountFormId)>
                <cfoutput>
                  <form method="post" action="./" class="mt-3" onsubmit="return confirm('Excluir esta conta? Os vínculos de usuários também serão removidos.');">
                    <input type="hidden" name="account_action" value="excluir"/>
                    <input type="hidden" name="business_account_access_csrf" value="#encodeForHTMLAttribute(VARIABLES.businessAccountContextCsrf)#"/>
                    <input type="hidden" name="id_conta" value="#encodeForHTMLAttribute(VARIABLES.accountFormId)#"/>
                    <button type="submit" class="btn btn-outline-danger btn-sm">Excluir conta</button>
                  </form>
                </cfoutput>
              </cfif>
            </div>
          </cfif>

          <div class="row g-4 <cfif VARIABLES.businessAccountsCanAdminAll>accounts-admin-workspace</cfif>">
            <cfif VARIABLES.businessAccountsCanAdminAll OR qBusinessAccountList.recordcount GT 1 OR len(trim(URL.busca)) GT 0>
              <div class="col-12">
                <div class="accounts-panel p-3">
                  <div class="d-flex justify-content-between align-items-center mb-3">
                    <div>
                      <h5 class="mb-1"><cfif VARIABLES.businessAccountsCanAdminAll>Contas cadastradas<cfelse>Contas da empresa</cfif></h5>
                      <div class="small text-muted"><cfoutput>#LSNumberFormat(VARIABLES.accountsFilteredTotal)# contas encontradas</cfoutput></div>
                    </div>
                    <div class="small text-muted accounts-page-count"><cfoutput>Página #VARIABLES.accountsPage# de #VARIABLES.accountsTotalPages#</cfoutput></div>
                  </div>

                  <cfoutput>
                    <form method="get" action="./" class="mb-3">
                      <label class="form-label" for="team-account-search">Buscar conta</label>
                      <div class="accounts-list-search-row">
                        <input class="form-control" type="text" id="team-account-search" name="busca" value="#encodeForHTMLAttribute(URL.busca)#" placeholder="Nome, titular, documento ou e-mail"/>
                        <button class="btn btn-outline-warning w-100" type="submit">Buscar</button>
                      </div>
                    </form>
                  </cfoutput>

                  <div class="table-responsive">
                    <table class="table table-sm accounts-table team-directory align-middle mb-0">
                      <thead>
                        <tr>
                          <th>Conta</th>
                          <th>Documento</th>
                          <th>Status</th>
                          <th>Usuários</th>
                          <th>Eventos</th>
                          <th></th>
                        </tr>
                      </thead>
                      <tbody>
                        <cfif qBusinessAccountList.recordcount>
                          <cfoutput query="qBusinessAccountList">
                            <tr <cfif qBusinessAccountEdit.recordcount AND qBusinessAccountList.id_conta EQ qBusinessAccountEdit.id_conta>class="table-active"</cfif>>
                              <td class="accounts-cell">
                                <div class="fw-bold">#encodeForHTML(qBusinessAccountList.nome_conta)#</div>
                                <div class="small text-muted">#encodeForHTML(qBusinessAccountList.nome_titular)#</div>
                                <cfif len(trim(qBusinessAccountList.email_principal))>
                                  <div class="small text-muted accounts-account-email">#encodeForHTML(qBusinessAccountList.email_principal)#</div>
                                </cfif>
                              </td>
                              <td>
                                <div>#len(trim(qBusinessAccountList.documento)) ? encodeForHTML(qBusinessAccountList.documento) : "CNPJ pendente"#</div>
                                <div class="small text-muted">#encodeForHTML(qBusinessAccountList.tipo_titular)#</div>
                              </td>
                              <td><span class="accounts-status">#encodeForHTML(qBusinessAccountList.status)#</span></td>
                              <td>
                                <div>#LSNumberFormat(qBusinessAccountList.total_usuarios)#</div>
                                <div class="small text-muted">#LSNumberFormat(qBusinessAccountList.usuarios_ativos)# ativos</div>
                              </td>
                              <td>
                                <div>#LSNumberFormat(qBusinessAccountList.total_eventos)#</div>
                                <div class="small text-muted">#LSNumberFormat(qBusinessAccountList.eventos_ativos)# ativos</div>
                              </td>
                              <td class="text-end">
                                <a class="btn btn-sm btn-outline-warning" aria-label="Abrir conta #encodeForHTMLAttribute(qBusinessAccountList.nome_conta)#" href="./?conta_id=#qBusinessAccountList.id_conta#&busca=#urlEncodedFormat(URL.busca)#&pagina=#VARIABLES.accountsPage###conta-gerenciamento">Abrir</a>
                              </td>
                            </tr>
                          </cfoutput>
                        <cfelse>
                          <tr>
                            <td colspan="6" class="text-muted py-4">Nenhuma conta encontrada.</td>
                          </tr>
                        </cfif>
                      </tbody>
                    </table>
                  </div>

                  <cfif VARIABLES.accountsTotalPages GT 1>
                    <div class="d-flex justify-content-between align-items-center mt-3">
                      <cfoutput>
                        <a class="btn btn-sm btn-outline-secondary <cfif VARIABLES.accountsPage LTE 1>disabled</cfif>" href="./?pagina=#max(1, VARIABLES.accountsPage - 1)#&busca=#urlEncodedFormat(URL.busca)#">Anterior</a>
                        <a class="btn btn-sm btn-outline-secondary <cfif VARIABLES.accountsPage GTE VARIABLES.accountsTotalPages>disabled</cfif>" href="./?pagina=#min(VARIABLES.accountsTotalPages, VARIABLES.accountsPage + 1)#&busca=#urlEncodedFormat(URL.busca)#">Próxima</a>
                      </cfoutput>
                    </div>
                  </cfif>
                </div>
              </div>
            </cfif>

            <cfif qBusinessAccountEdit.recordcount OR NOT VARIABLES.businessAccountsCanAdminAll>
              <cfif VARIABLES.businessAccountsCanAdminAll AND qBusinessAccountEdit.recordcount>
                <div class="modal fade accounts-detail-modal" id="accountDetailModal" tabindex="-1" aria-labelledby="accountDetailModalLabel" aria-hidden="true">
                  <div class="modal-dialog modal-xl modal-dialog-centered modal-dialog-scrollable">
                    <div class="modal-content">
                      <div class="modal-body p-3">
                        <div class="accounts-panel p-3 accounts-selected-panel" id="conta-gerenciamento">
              <cfelse>
                <div class="col-12">
                  <div class="accounts-panel p-3 accounts-client-management" id="conta-gerenciamento">
              </cfif>
                <cfif qBusinessAccountEdit.recordcount>
                  <div class="accounts-management-header <cfif NOT VARIABLES.businessAccountsCanAdminAll>is-client</cfif>">
                    <div>
                      <div class="accounts-action-title mb-1"><cfif VARIABLES.businessAccountsCanAdminAll>Conta selecionada<cfelse>Configuração</cfif></div>
                      <h4 class="mb-2"<cfif VARIABLES.businessAccountsCanAdminAll> id="accountDetailModalLabel"</cfif>><cfif VARIABLES.businessAccountsCanAdminAll><cfoutput>#encodeForHTML(qBusinessAccountEdit.nome_conta)#</cfoutput><cfelse>Equipe da conta</cfif></h4>
                      <div class="accounts-management-meta small text-muted">
                        <cfoutput>
                          <cfif VARIABLES.businessAccountsCanAdminAll>
                            <span>Documento: #len(trim(qBusinessAccountEdit.documento)) ? encodeForHTML(qBusinessAccountEdit.documento) : "CNPJ pendente"#</span>
                            <span>Titular: #encodeForHTML(qBusinessAccountEdit.nome_titular)#</span>
                            <span>Status: #encodeForHTML(qBusinessAccountEdit.status)#</span>
                          <cfelse>
                            <span>#encodeForHTML(qBusinessAccountEdit.nome_conta)#</span>
                          </cfif>
                          <span>#LSNumberFormat(qBusinessAccountUsers.recordcount)# <cfif qBusinessAccountUsers.recordcount EQ 1>usuário<cfelse>usuários</cfif></span>
                          <cfif VARIABLES.businessAccountsCanAdminAll>
                            <span>#LSNumberFormat(qBusinessAccountEvents.recordcount)# <cfif qBusinessAccountEvents.recordcount EQ 1>evento<cfelse>eventos</cfif></span>
                          </cfif>
                        </cfoutput>
                      </div>
                    </div>
                    <div class="d-flex flex-wrap gap-2 justify-content-end">
                      <cfif VARIABLES.businessAccountsCanAdminAll OR qBusinessAccountList.recordcount GT 1 OR len(trim(URL.busca)) GT 0>
                        <cfoutput><a class="btn btn-sm btn-outline-secondary" href="./?busca=#urlEncodedFormat(URL.busca)#&pagina=#VARIABLES.accountsPage#">Fechar detalhes</a></cfoutput>
                      </cfif>
                    </div>
                  </div>

                  <cfoutput>
                    <ul class="nav nav-tabs accounts-management-tabs mb-4" aria-label="Seções da conta">
                      <cfif VARIABLES.businessAccountsCanAdminAll>
                        <li class="nav-item">
                          <a class="nav-link <cfif VARIABLES.accountManagementTab EQ 'dados'>active</cfif>" href="./?conta_id=#qBusinessAccountEdit.id_conta#&tab=dados&busca=#urlEncodedFormat(URL.busca)#&pagina=#VARIABLES.accountsPage###conta-gerenciamento" data-account-tab="dados">
                            Dados
                          </a>
                        </li>
                        <li class="nav-item">
                          <a class="nav-link <cfif VARIABLES.accountManagementTab EQ 'precadastro'>active</cfif>" href="./?conta_id=#qBusinessAccountEdit.id_conta#&tab=precadastro&busca=#urlEncodedFormat(URL.busca)#&pagina=#VARIABLES.accountsPage###conta-gerenciamento" data-account-tab="precadastro">Pré-cadastro</a>
                        </li>
                      </cfif>
                      <li class="nav-item">
                        <a class="nav-link <cfif VARIABLES.accountManagementTab EQ 'usuarios'>active</cfif>" href="./?conta_id=#qBusinessAccountEdit.id_conta#&tab=usuarios&busca=#urlEncodedFormat(URL.busca)#&pagina=#VARIABLES.accountsPage###conta-gerenciamento" data-account-tab="usuarios">
                          Usuários (#LSNumberFormat(qBusinessAccountUsers.recordcount)#)
                        </a>
                      </li>
                      <cfif NOT VARIABLES.businessAccountsCanAdminAll AND VARIABLES.businessAccountsCanReviewExistingRequests>
                        <li class="nav-item" hidden>
                          <a class="nav-link" href="##solicitacoes-saude" data-account-tab="solicitacoes"
                             <cfif len(trim(VARIABLES.accountsRegistrationSaveErrorMessage)) OR len(trim(VARIABLES.accountsMedicalAccessErrorMessage))>data-review-error</cfif>>
                            Solicitações (#LSNumberFormat(VARIABLES.accountsRegistrationPendingTotal + VARIABLES.accountsMedicalAccessPendingTotal)#)
                          </a>
                        </li>
                      </cfif>
                      <cfif VARIABLES.businessAccountsCanAdminAll>
                        <li class="nav-item">
                          <a class="nav-link <cfif VARIABLES.accountManagementTab EQ 'vouchers'>active</cfif>" href="./?conta_id=#qBusinessAccountEdit.id_conta#&tab=vouchers&busca=#urlEncodedFormat(URL.busca)#&pagina=#VARIABLES.accountsPage###conta-gerenciamento" data-account-tab="vouchers">
                            Vouchers (#LSNumberFormat(qBusinessAccountVouchers.recordcount)#)
                          </a>
                        </li>
                      </cfif>
                      <cfif VARIABLES.businessAccountsCanAdminAll>
                        <li class="nav-item">
                          <a class="nav-link <cfif VARIABLES.accountManagementTab EQ 'eventos'>active</cfif>" href="./?conta_id=#qBusinessAccountEdit.id_conta#&tab=eventos&busca=#urlEncodedFormat(URL.busca)#&pagina=#VARIABLES.accountsPage###conta-gerenciamento" data-account-tab="eventos">
                            Eventos (#LSNumberFormat(qBusinessAccountEvents.recordcount)#)
                          </a>
                        </li>
                      </cfif>
                      <cfif VARIABLES.businessAccountsCanAdminAll>
                        <li class="nav-item">
                          <a class="nav-link <cfif VARIABLES.accountManagementTab EQ 'acessos'>active</cfif>" href="./?conta_id=#qBusinessAccountEdit.id_conta#&tab=acessos&busca=#urlEncodedFormat(URL.busca)#&pagina=#VARIABLES.accountsPage###conta-gerenciamento" data-account-tab="acessos">
                            Acessos
                          </a>
                        </li>
                      </cfif>
                      <cfif VARIABLES.businessDelegationAdminReady AND (VARIABLES.businessAccountsCanAdminAll OR VARIABLES.businessDelegationCanSeeClientManagers)>
                        <li class="nav-item"><a class="nav-link <cfif VARIABLES.accountManagementTab EQ 'gestoras'>active</cfif>" href="./?conta_id=#qBusinessAccountEdit.id_conta#&tab=gestoras&busca=#urlEncodedFormat(URL.busca)#&pagina=#VARIABLES.accountsPage###conta-gerenciamento" data-account-tab="gestoras"<cfif VARIABLES.accountManagementTab EQ 'gestoras'> aria-current="page"</cfif>>Gestoras</a></li>
                      </cfif>
                    </ul>
                  </cfoutput>

                  <cfif VARIABLES.businessDelegationAdminReady AND (VARIABLES.businessAccountsCanAdminAll OR VARIABLES.businessDelegationCanSeeClientManagers)><cfinclude template="delegation_home.cfm"/></cfif>
                  <cfif VARIABLES.businessAccountsCanAdminAll>
                    <div class="accounts-tab-panel <cfif VARIABLES.accountManagementTab NEQ 'precadastro'>d-none</cfif>" data-account-tab-panel="precadastro">
                      <cfinclude template="includes/perfil_publico.cfm"/>
                    </div>
                  </cfif>


                  <cfif VARIABLES.businessAccountsCanAdminAll>
                    <div class="accounts-tab-panel <cfif VARIABLES.accountManagementTab NEQ 'dados'>d-none</cfif>" data-account-tab-panel="dados">
                      <div class="mb-3">
                        <h2 class="team-title mb-1">Dados da conta</h2>
                        <div class="text-muted small">Edite cadastro, titularidade e status operacional desta conta.</div>
                      </div>

                      <cfoutput>
                        <form method="post" action="./?conta_id=#qBusinessAccountEdit.id_conta#&tab=dados&busca=#urlEncodedFormat(URL.busca)#&pagina=#VARIABLES.accountsPage###conta-gerenciamento">
                          <input type="hidden" name="account_action" value="salvar"/>
                          <input type="hidden" name="business_account_access_csrf" value="#encodeForHTMLAttribute(VARIABLES.businessAccountContextCsrf)#"/>
                          <input type="hidden" name="id_conta" value="#encodeForHTMLAttribute(VARIABLES.accountFormId)#"/>

                          <div class="row g-3">
                            <div class="col-12 col-lg-6">
                              <label for="account-edit-nome-conta" class="form-label">Nome da conta</label>
                              <input class="form-control" type="text" id="account-edit-nome-conta" name="nome_conta" value="#encodeForHTMLAttribute(VARIABLES.accountFormNome)#" maxlength="160" required/>
                            </div>

                            <div class="col-12 col-lg-3">
                              <label for="account-edit-tipo-titular" class="form-label">Titular</label>
                              <select class="form-select" id="account-edit-tipo-titular" name="tipo_titular" required>
                      </cfoutput>
                                <cfloop list="#VARIABLES.accountTipoTitularList#" item="accountTipoOption">
                                  <cfoutput><option value="#accountTipoOption#" <cfif VARIABLES.accountFormTipoTitular EQ accountTipoOption>selected</cfif>>#accountTipoOption#</option></cfoutput>
                                </cfloop>
                      <cfoutput>
                              </select>
                            </div>

                            <div class="col-12 col-lg-3">
                              <label for="account-edit-status" class="form-label">Status</label>
                              <select class="form-select" id="account-edit-status" name="status" required>
                      </cfoutput>
                                <cfloop list="#VARIABLES.accountStatusList#" item="accountStatusOption">
                                  <cfoutput><option value="#accountStatusOption#" <cfif VARIABLES.accountFormStatus EQ accountStatusOption>selected</cfif>>#accountStatusOption#</option></cfoutput>
                                </cfloop>
                      <cfoutput>
                              </select>
                            </div>

                            <div class="col-12 col-lg-4">
                              <label for="account-edit-documento" class="form-label">Documento</label>
                              <input class="form-control" type="text" id="account-edit-documento" aria-describedby="account-edit-doc-help" name="documento" value="#encodeForHTMLAttribute(VARIABLES.accountFormDocumento)#" maxlength="20"/>
                      <div id="account-edit-doc-help" class="form-text">Pode ficar vazio somente em pré-cadastro PJ pendente. Confirme o CNPJ e a razão social antes de ativar.</div>
                            </div>

                            <div class="col-12 col-lg-8">
                              <label for="account-edit-nome-titular" class="form-label">Nome do titular</label>
                              <input class="form-control" type="text" id="account-edit-nome-titular" name="nome_titular" value="#encodeForHTMLAttribute(VARIABLES.accountFormNomeTitular)#" maxlength="200" required/>
                            </div>

                            <div class="col-12 col-lg-6">
                              <label for="account-edit-email-principal" class="form-label">E-mail principal</label>
                              <input class="form-control" type="email" id="account-edit-email-principal" name="email_principal" value="#encodeForHTMLAttribute(VARIABLES.accountFormEmail)#" maxlength="255"/>
                            </div>

                            <div class="col-12 col-lg-6">
                              <label for="account-edit-telefone-principal" class="form-label">Telefone principal</label>
                              <input class="form-control" type="text" id="account-edit-telefone-principal" inputmode="tel" name="telefone_principal" value="#encodeForHTMLAttribute(VARIABLES.accountFormTelefone)#" maxlength="30"/>
                            </div>

                            <div class="col-12 d-flex flex-column flex-lg-row gap-2 justify-content-between">
                              <div>
                                <button type="submit" class="btn btn-warning">Salvar dados</button>
                                <a class="btn btn-outline-secondary" href="./?conta_id=#qBusinessAccountEdit.id_conta#&tab=usuarios&busca=#urlEncodedFormat(URL.busca)#&pagina=#VARIABLES.accountsPage###conta-gerenciamento">Cancelar</a>
                              </div>
                            </div>
                          </div>
                        </form>
                      </cfoutput>

                      <cfif len(VARIABLES.accountFormId)>
                        <cfoutput>
                          <form method="post" action="./?conta_id=#qBusinessAccountEdit.id_conta#&tab=dados&busca=#urlEncodedFormat(URL.busca)#&pagina=#VARIABLES.accountsPage###conta-gerenciamento" class="mt-3 team-delete-account" onsubmit="return confirm('Excluir esta conta? Os vínculos de usuários também serão removidos.');">
                            <input type="hidden" name="account_action" value="excluir"/>
                            <input type="hidden" name="business_account_access_csrf" value="#encodeForHTMLAttribute(VARIABLES.businessAccountContextCsrf)#"/>
                            <input type="hidden" name="id_conta" value="#encodeForHTMLAttribute(VARIABLES.accountFormId)#"/>
                            <button type="submit" class="btn btn-outline-danger btn-sm">Excluir conta</button>
                          </form>
                        </cfoutput>
                      </cfif>
                    </div>
                  </cfif>

                  <div class="accounts-tab-panel <cfif VARIABLES.accountManagementTab NEQ 'usuarios'>d-none</cfif>" data-account-tab-panel="usuarios">
                  <h2 class="team-title">Usuários da conta</h2>
                  <cfif VARIABLES.businessAccountsCanManageUsers>
                    <div class="row g-3 mb-3 team-actions">
                      <div class="col-12 col-xl-6">
                        <details class="accounts-collapsible" <cfif isDefined("FORM.account_user_action") AND FORM.account_user_action EQ "convidar">open</cfif>>
                          <summary>
                            <span>
                              <span class="fw-semibold d-block">Adicionar por e-mail</span>
                              <span class="small text-muted">Libera o acesso assim que você adiciona a pessoa.</span>
                            </span>
                            <i class="fa-solid fa-chevron-down" aria-hidden="true"></i>
                          </summary>
                          <div class="accounts-collapsible-body">
                            <cfoutput>
                              <form method="post" action="./?conta_id=#qBusinessAccountEdit.id_conta#&tab=usuarios##conta-gerenciamento">
                                <input type="hidden" name="account_user_action" value="convidar"/>
                                <input type="hidden" name="business_account_access_csrf" value="#encodeForHTMLAttribute(VARIABLES.businessAccountContextCsrf)#"/>
                                <input type="hidden" name="id_conta" value="#qBusinessAccountEdit.id_conta#"/>
                                <div class="row g-3">
                                  <div class="col-12">
                                    <label class="form-label" for="team-name">Nome</label>
                                    <input id="team-name" class="form-control" type="text" name="nome_usuario" maxlength="256" required/>
                                  </div>
                                  <div class="col-12">
                                    <label class="form-label" for="team-email">E-mail da conta Google</label>
                                    <input id="team-email" class="form-control" type="email" name="email_usuario" maxlength="256" aria-describedby="team-email-help" required/>
                                    <small id="team-email-help">Confira o e-mail. Se a pessoa já está na equipe, edite o vínculo na lista abaixo.</small>
                                  </div>
                                  <div class="col-12 col-lg-7">
                                    <label class="form-label" for="team-new-role">Perfil</label>
                                    <select id="team-new-role" class="form-select" name="papel">
                            </cfoutput>
                                      <cfloop list="#VARIABLES.accountUserAssignablePapelList#" item="accountPapelOption">
                                        <cfoutput><option value="#accountPapelOption#" <cfif accountPapelOption EQ "OPERADOR">selected</cfif>>#encodeForHTML(accountPapelOption EQ "OWNER" ? "Titular" : VARIABLES.accountUserPapelLabels[accountPapelOption])#</option></cfoutput>
                                      </cfloop>
                            <cfoutput>
                                    </select>
                                  </div>
                                  <div class="col-12 col-lg-5 d-flex align-items-end">
                                    <button class="btn btn-warning w-100" type="submit">Adicionar</button>
                                  </div>
                                </div>
                              </form>
                            </cfoutput>
                          </div>
                        </details>
                      </div>

                      <div class="col-12 col-xl-6">
                        <details class="accounts-collapsible" <cfif len(VARIABLES.accountUserSearchTerm)>open</cfif>>
                          <summary>
                            <span>
                              <span class="fw-semibold d-block">Vincular usuário existente</span>
                              <span class="small text-muted">Busque por nome, ID ou e-mail completo. O e-mail não aparece nos resultados.</span>
                            </span>
                            <i class="fa-solid fa-chevron-down" aria-hidden="true"></i>
                          </summary>
                          <div class="accounts-collapsible-body">
                            <cfoutput>
                              <form method="post" action="./?conta_id=#qBusinessAccountEdit.id_conta#&amp;busca=#urlEncodedFormat(URL.busca)#&amp;tab=usuarios##conta-gerenciamento">
                                <div class="row g-2 align-items-end">
                                  <div class="col-12 col-lg-8">
                                    <label class="form-label" for="team-lookup">Buscar usuário</label>
                                    <input id="team-lookup" class="form-control" type="text" name="user_busca" value="#encodeForHTMLAttribute(VARIABLES.accountUserSearchDisplay)#" maxlength="256" autocomplete="off" placeholder="Nome, ID ou e-mail completo"/>
                                  </div>
                                  <div class="col-12 col-lg-4">
                                    <button class="btn btn-outline-warning w-100" type="submit">Buscar</button>
                                  </div>
                                </div>
                              </form>
                            </cfoutput>
                          </div>
                        </details>
                      </div>
                    </div>

                    <cfif len(VARIABLES.accountUserSearchTerm)>
                      <cfif qBusinessAccountUserSearch.recordcount>
                        <cfoutput>
                          <form method="post" action="./?conta_id=#qBusinessAccountEdit.id_conta#&amp;tab=usuarios&amp;user_busca=#urlEncodedFormat(VARIABLES.accountUserSearchDisplay)###conta-gerenciamento" class="accounts-panel p-3 mb-3">
                            <input type="hidden" name="account_user_action" value="vincular"/>
                            <input type="hidden" name="business_account_access_csrf" value="#encodeForHTMLAttribute(VARIABLES.businessAccountContextCsrf)#"/>
                            <input type="hidden" name="id_conta" value="#qBusinessAccountEdit.id_conta#"/>
                            <div class="row g-3">
                              <div class="col-12">
                                <label class="form-label" for="team-match">Usuário encontrado</label>
                                <select aria-describedby="team-match-text" id="team-match" class="form-select" name="id_usuario" required>
                        </cfoutput>
                                  <cfoutput query="qBusinessAccountUserSearch">
                                    <option value="#qBusinessAccountUserSearch.id#">
                                      ## #qBusinessAccountUserSearch.id# - #encodeForHTML(qBusinessAccountUserSearch.name)#<cfif len(trim(qBusinessAccountUserSearch.status))> - vínculo atual: #encodeForHTML(VARIABLES.accountUserPapelLabels[qBusinessAccountUserSearch.papel])#/#qBusinessAccountUserSearch.status#</cfif>
                                    </option>
                                  </cfoutput>
                        <cfoutput>
                                </select>
                                <small id="team-match-text" aria-live="polite"></small>
                              </div>
                              <div class="col-12 col-lg-6">
                                <label class="form-label" for="team-link-role">Perfil</label>
                                <select id="team-link-role" class="form-select" name="papel">
                        </cfoutput>
                                  <cfloop list="#VARIABLES.accountUserAssignablePapelList#" item="accountPapelOption">
                                    <cfoutput><option value="#accountPapelOption#" <cfif accountPapelOption EQ "OPERADOR">selected</cfif>>#encodeForHTML(accountPapelOption EQ "OWNER" ? "Titular" : VARIABLES.accountUserPapelLabels[accountPapelOption])#</option></cfoutput>
                                  </cfloop>
                        <cfoutput>
                                </select>
                              </div>
                              <div class="col-12 col-lg-6">
                                <label class="form-label" for="team-link-status">Status</label>
                                <select id="team-link-status" class="form-select" name="status">
                        </cfoutput>
                                  <cfloop list="#VARIABLES.accountUserStatusList#" item="accountUserStatusOption">
                                    <cfoutput><option value="#accountUserStatusOption#" <cfif accountUserStatusOption EQ "ATIVO">selected</cfif>>#accountUserStatusOption#</option></cfoutput>
                                  </cfloop>
                        <cfoutput>
                                </select>
                              </div>
                              <div class="col-12">
                                <button class="btn btn-warning w-100" type="submit">Vincular usuário</button>
                              </div>
                            </div>
                          </form>
                        </cfoutput>
                      <cfelse>
                        <div class="alert alert-warning" role="alert">Nenhum usuário encontrado para esta busca.</div>
                      </cfif>
                    </cfif>
                  <cfelse>
                    <div class="team-readonly">Seu perfil permite apenas consultar os usuários desta conta.</div>
                  </cfif>

                  <div>
                    <cfif qBusinessAccountUsers.recordcount>
                      <cfif qBusinessAccountUsers.recordcount GTE 5>
                        <div class="team-filter" hidden>
                          <label for="team-filter-input">Filtrar equipe</label>
                          <input class="form-control" type="search" id="team-filter-input" data-team-filter autocomplete="off" placeholder="Nome, <cfif VARIABLES.businessAccountsCanAdminAll>e-mail, </cfif>ID, perfil ou status"/>
                          <span data-team-count aria-live="polite" aria-atomic="true"></span>
                        </div>
                      </cfif>
                      <cfoutput query="qBusinessAccountUsers">
                        <cfif VARIABLES.businessAccountsCanManageUsers AND (VARIABLES.businessAccountsCanAdminAll OR qBusinessAccountUsers.papel NEQ "OWNER")>
                          <form method="post" action="./?conta_id=#qBusinessAccountEdit.id_conta#&tab=usuarios##conta-gerenciamento" class="accounts-user-row" aria-label="#encodeForHTMLAttribute(qBusinessAccountUsers.name)#">
                            <input type="hidden" name="id_conta_usuario" value="#qBusinessAccountUsers.id_conta_usuario#"/>
                            <input type="hidden" name="business_account_access_csrf" value="#encodeForHTMLAttribute(VARIABLES.businessAccountContextCsrf)#"/>
                            <input type="hidden" name="id_conta" value="#qBusinessAccountEdit.id_conta#"/>
                            <input type="hidden" name="id_usuario" value="#qBusinessAccountUsers.id_usuario#"/>

                            <div class="accounts-cell">
                              <div class="fw-bold">#encodeForHTML(qBusinessAccountUsers.name)#</div>
                              <div class="small text-muted">ID #qBusinessAccountUsers.id_usuario#<cfif VARIABLES.businessAccountsCanAdminAll> · #encodeForHTML(qBusinessAccountUsers.email)#</cfif></div>
                              <div class="small text-muted">
                                <cfif qBusinessAccountUsers.is_admin>Administração global</cfif><cfif qBusinessAccountUsers.is_admin AND qBusinessAccountUsers.is_partner> / </cfif><cfif qBusinessAccountUsers.is_partner>Parceiro</cfif>
                              </div>
                            </div>

                            <div>
                              <label class="form-label small" for="team-role-#qBusinessAccountUsers.id_usuario#">Perfil</label>
                              <select id="team-role-#qBusinessAccountUsers.id_usuario#" class="form-select form-select-sm" name="papel">
                                <cfloop list="#VARIABLES.accountUserAssignablePapelList#" item="accountPapelOption">
                                  <option value="#accountPapelOption#" <cfif qBusinessAccountUsers.papel EQ accountPapelOption>selected</cfif>>#encodeForHTML(accountPapelOption EQ "OWNER" ? "Titular" : VARIABLES.accountUserPapelLabels[accountPapelOption])#</option>
                                </cfloop>
                              </select>
                            </div>

                            <div>
                              <label class="form-label small" for="team-status-#qBusinessAccountUsers.id_usuario#">Status</label>
                              <select id="team-status-#qBusinessAccountUsers.id_usuario#" class="form-select form-select-sm" name="status">
                                <cfloop list="#VARIABLES.accountUserStatusList#" item="accountUserStatusOption">
                                  <option value="#accountUserStatusOption#" <cfif qBusinessAccountUsers.status EQ accountUserStatusOption>selected</cfif>>#accountUserStatusOption#</option>
                                </cfloop>
                              </select>
                            </div>

                            <div class="d-flex gap-2">
                              <button class="btn btn-sm btn-outline-warning" type="submit" name="account_user_action" value="salvar" aria-label="Salvar alterações de #encodeForHTMLAttribute(qBusinessAccountUsers.name)#">Salvar</button>
                              <button class="btn btn-sm btn-outline-danger" type="submit" name="account_user_action" value="remover" formnovalidate aria-label="Remover vínculo de #encodeForHTMLAttribute(qBusinessAccountUsers.name)#" onclick="return confirm('Remover este vínculo?');">Remover</button>
                            </div>
                          </form>
                        <cfelse>
                          <div class="accounts-user-row">
                            <div class="accounts-cell">
                              <div class="fw-bold">#encodeForHTML(qBusinessAccountUsers.name)#</div>
                              <div class="small text-muted">ID #qBusinessAccountUsers.id_usuario#<cfif VARIABLES.businessAccountsCanAdminAll> · #encodeForHTML(qBusinessAccountUsers.email)#</cfif></div>
                            </div>
                            <div>
                              <span class="accounts-status">#encodeForHTML(qBusinessAccountUsers.papel EQ "OWNER" ? "Titular" : VARIABLES.accountUserPapelLabels[qBusinessAccountUsers.papel])#</span>
                            </div>
                            <div>
                              <span class="accounts-status" data-user-status="#encodeForHTMLAttribute(qBusinessAccountUsers.status)#">#encodeForHTML(qBusinessAccountUsers.status)#</span>
                            </div>
                          </div>
                        </cfif>
                      </cfoutput>
                    <cfelse>
                      <div class="text-muted py-3">Nenhum usuário vinculado a esta conta.</div>
                    </cfif>
                  </div>
                  </div>

                  <cfif VARIABLES.businessAccountsCanAdminAll>
                    <div class="accounts-tab-panel <cfif VARIABLES.accountManagementTab NEQ 'vouchers'>d-none</cfif>" data-account-tab-panel="vouchers">

                    <div class="mb-3">
                      <h2 class="team-title mb-1">Vouchers de publicidade</h2>
                      <div class="text-muted small">
                        Voucher restrito a esta conta. O código não poderá ser reservado ou resgatado por outra conta.
                      </div>
                    </div>

                    <cfif NOT VARIABLES.businessAccountVoucherColumnsReady>
                      <div class="alert alert-warning" role="alert">
                        A estrutura de vouchers Business ainda depende do SQL <code>_codex/sql/2026-06-14_tb_ad_vouchers_contas.sql</code>.
                      </div>
                    <cfelse>
                      <cfoutput>
                        <form method="post" action="./?conta_id=#qBusinessAccountEdit.id_conta#&tab=vouchers##conta-gerenciamento" class="accounts-panel p-3 mb-3">
                          <input type="hidden" name="account_voucher_action" value="salvar"/>
                          <input type="hidden" name="business_account_access_csrf" value="#encodeForHTMLAttribute(VARIABLES.businessAccountContextCsrf)#"/>
                          <input type="hidden" name="voucher_create_token" value="#encodeForHTMLAttribute(VARIABLES.voucherCreateToken)#"/>
                          <input type="hidden" name="id_conta" value="#qBusinessAccountEdit.id_conta#"/>
                          <div class="row g-3">
                            <div class="col-12 col-lg-5">
                              <label class="form-label" for="voucher-code">Código</label>
                              <input class="form-control" type="text" id="voucher-code" aria-describedby="account-voucher-code-help" name="codigo" maxlength="80" pattern="[A-Za-z0-9\-]+" title="Use letras, números e hífens ou deixe em branco para gerar o código." placeholder="Gerar automaticamente"/>
                              <div id="account-voucher-code-help" class="form-text">Deixe em branco para gerar o código.</div>
                            </div>
                            <div class="col-12 col-lg-3">
                              <label class="form-label" for="voucher-credit">Crédito (R$)</label>
                              <input class="form-control" type="number" id="voucher-credit" name="credito" min="1" step="0.01" value="500.00" required/>
                            </div>
                            <div class="col-12 col-lg-4">
                              <label class="form-label" for="voucher-expiration">Validade</label>
                              <input class="form-control" type="date" id="voucher-expiration" name="data_expiracao"/>
                            </div>
                            <div class="col-12 col-lg-5">
                              <label class="form-label" for="voucher-role">Papel no resgate</label>
                              <select class="form-select" id="voucher-role" name="papel_resgate">
                                <option value="OWNER" selected>Dono</option>
                                <option value="ADMIN">Administrador</option>
                                <option value="OPERADOR">Operador</option>
                                <option value="VISUALIZADOR">Auditor</option>
                              </select>
                            </div>
                            <div class="col-12 col-lg-7">
                              <label class="form-label" for="voucher-note">Observação</label>
                              <input class="form-control" type="text" id="voucher-note" name="observacao" maxlength="500"/>
                            </div>
                            <div class="col-12">
                              <button class="btn btn-warning w-100" type="submit">Criar voucher</button>
                            </div>
                          </div>
                        </form>
                      </cfoutput>

                      <cfif qBusinessAccountVouchers.recordcount>
                        <div class="table-responsive">
                          <table role="table" class="table table-sm accounts-table accounts-voucher-list align-middle mb-0" aria-label="Vouchers da conta">
                            <thead role="rowgroup">
                              <tr role="row">
                                <th role="columnheader" scope="col">Código</th>
                                <th role="columnheader" scope="col">Crédito</th>
                                <th role="columnheader" scope="col">Status</th>
                                <th role="columnheader" scope="col">Resgate</th>
                                <th role="columnheader" scope="col"><span class="visually-hidden">Ação</span></th>
                              </tr>
                            </thead>
                            <tbody role="rowgroup">
                              <cfoutput query="qBusinessAccountVouchers">
                                <tr role="row">
                                  <td role="cell" class="accounts-cell" data-label="Código">
                                    <div class="fw-bold">#encodeForHTML(qBusinessAccountVouchers.codigo)#</div>
                                    <cfif len(trim(qBusinessAccountVouchers.observacao))>
                                      <div class="small text-muted">#encodeForHTML(qBusinessAccountVouchers.observacao)#</div>
                                    </cfif>
                                  </td>
                                  <td role="cell" data-label="Crédito">
                                    <div>#LSCurrencyFormat(qBusinessAccountVouchers.credito)#</div>
                                    <div class="small text-muted">saldo #LSCurrencyFormat(qBusinessAccountVouchers.credito_disponivel)#</div>
                                  </td>
                                  <td role="cell" data-label="Status">
                                    <cfif qBusinessAccountVouchers.status EQ 2 OR len(trim(qBusinessAccountVouchers.id_usuario_resgate))>
                                      <span class="accounts-status">Resgatado</span>
                                    <cfelseif qBusinessAccountVouchers.is_reserved>
                                      <span class="accounts-status">Reservado</span>
                                    <cfelseif qBusinessAccountVouchers.is_expired>
                                      <span class="accounts-status">Expirado</span>
                                    <cfelseif qBusinessAccountVouchers.status_locked>
                                      <span class="accounts-status">Indisponível</span>
                                    <cfelseif qBusinessAccountVouchers.status EQ 1>
                                      <span class="accounts-status">Disponível</span>
                                    <cfelse>
                                      <span class="accounts-status">Inativo</span>
                                    </cfif>
                                    <cfif len(trim(qBusinessAccountVouchers.data_expiracao))>
                                      <div class="small text-muted">até #dateFormat(qBusinessAccountVouchers.data_expiracao, "dd/mm/yyyy")#</div>
                                    </cfif>
                                  </td>
                                  <td role="cell" class="accounts-cell" data-label="Resgate">
                                    <cfif len(trim(qBusinessAccountVouchers.id_usuario_resgate))>
                                      <div>#encodeForHTML(qBusinessAccountVouchers.usuario_resgate_nome)#</div>
                                      <div class="small text-muted">#encodeForHTML(qBusinessAccountVouchers.usuario_resgate_email)#</div>
                                      <cfif len(trim(qBusinessAccountVouchers.data_resgate))>
                                        <div class="small text-muted">#dateTimeFormat(qBusinessAccountVouchers.data_resgate, "dd/mm/yyyy HH:nn")#</div>
                                      </cfif>
                                    <cfelseif qBusinessAccountVouchers.status EQ 1 AND NOT qBusinessAccountVouchers.is_expired AND (NOT qBusinessAccountVouchers.status_locked OR qBusinessAccountVouchers.is_reserved)>
                                      <span class="text-muted">Aguardando resgate</span>
                                    <cfelse>
                                      <span class="text-muted">Sem registro de usuário</span>
                                    </cfif>
                                  </td>
                                  <td role="cell" class="text-end">
                                    <cfif NOT qBusinessAccountVouchers.status_locked AND listFind("1,3", qBusinessAccountVouchers.status)>
                                      <form method="post" action="./?conta_id=#qBusinessAccountEdit.id_conta#&tab=vouchers##conta-gerenciamento">
                                        <input type="hidden" name="business_account_access_csrf" value="#encodeForHTMLAttribute(VARIABLES.businessAccountContextCsrf)#"/>
                                        <input type="hidden" name="id_conta" value="#qBusinessAccountEdit.id_conta#"/>
                                        <input type="hidden" name="id_ad_voucher" value="#encodeForHTMLAttribute(qBusinessAccountVouchers.id_ad_voucher)#"/>
                                        <input type="hidden" name="voucher_version" value="#encodeForHTMLAttribute(qBusinessAccountVouchers.voucher_version)#"/>
                                        <cfif qBusinessAccountVouchers.status EQ 1>
                                          <button type="submit" name="account_voucher_action" value="cancelar" class="btn btn-sm btn-outline-danger" aria-label="Cancelar voucher #encodeForHTMLAttribute(qBusinessAccountVouchers.codigo)#" onclick="return confirm('Cancelar este voucher?');">Cancelar</button>
                                        <cfelse>
                                          <button type="submit" name="account_voucher_action" value="reativar" class="btn btn-sm btn-outline-warning" aria-label="Reativar voucher #encodeForHTMLAttribute(qBusinessAccountVouchers.codigo)#" onclick="return confirm('Reativar este voucher?');">Reativar</button>
                                        </cfif>
                                      </form>
                                    </cfif>
                                  </td>
                                </tr>
                              </cfoutput>
                            </tbody>
                          </table>
                        </div>
                      <cfelse>
                        <div class="text-muted py-3">Nenhum voucher criado para esta conta.</div>
                      </cfif>
                    </cfif>
                    </div>
                  </cfif>

                  <cfif VARIABLES.businessAccountsCanAdminAll>
                    <div class="accounts-tab-panel <cfif VARIABLES.accountManagementTab NEQ 'acessos'>d-none</cfif>" data-account-tab-panel="acessos">
                      <div class="mb-3">
                        <h2 class="team-title mb-1">Acessos e integrações</h2>
                        <div class="text-muted small">
                          Conceda capacidades por papel e limite os dados ao cliente da API associado à conta.
                        </div>
                      </div>

                      <cfif NOT VARIABLES.businessAccountAccessTablesReady>
                        <div class="alert alert-warning" role="alert">
                          Aplique o SQL <code>_codex/sql/2026-08-06_tb_conta_permissoes_integracoes_resultados.sql</code> para configurar estes acessos.
                        </div>
                      <cfelse>
                        <div class="accounts-panel p-3 mb-3">
                          <div class="mb-3">
                            <h6 class="mb-1">Permissões por perfil</h6>
                            <div class="small text-muted">
                              A permissão de processamento inclui automaticamente a visualização da fila.
                              O perfil <strong>Titular</strong> também herda as capacidades concedidas a <strong>Administrador</strong>.
                            </div>
                          </div>

                          <cfoutput>
                            <form method="post" action="./?conta_id=#qBusinessAccountEdit.id_conta#&tab=acessos##conta-gerenciamento">
                              <input type="hidden" name="account_access_action" value="salvar_permissoes"/>
                              <input type="hidden" name="id_conta" value="#qBusinessAccountEdit.id_conta#"/>
                              <input type="hidden" name="business_account_access_csrf" value="#encodeForHTMLAttribute(VARIABLES.businessAccountContextCsrf)#"/>
                              <div class="table-responsive mb-3">
                                <table class="table table-sm accounts-table team-permissions align-middle mb-0">
                                  <thead>
                                    <tr>
                                      <th>Capacidade</th>
                                      <cfloop list="#VARIABLES.accountUserPapelList#" item="accountAccessRole">
                                        <th class="text-center">#encodeForHTML(accountAccessRole EQ "OWNER" ? "Titular" : VARIABLES.accountUserPapelLabels[accountAccessRole])#</th>
                                      </cfloop>
                                    </tr>
                                  </thead>
                                  <tbody>
                                    <cfloop query="qBusinessAccountPermissionCatalog">
                                      <tr>
                                        <td class="accounts-cell">
                                          <code class="d-block">#encodeForHTML(qBusinessAccountPermissionCatalog.codigo)#</code>
                                          <span class="small text-muted">#encodeForHTML(qBusinessAccountPermissionCatalog.descricao)#</span>
                                        </td>
                                        <cfloop list="#VARIABLES.accountUserPapelList#" item="accountAccessRole">
                                          <cfset accountAccessGrantKey = qBusinessAccountPermissionCatalog.id_permissao & ":" & accountAccessRole/>
                                          <td class="text-center">
                                            <label class="team-grant">
                                              <span>#encodeForHTML(accountAccessRole EQ "OWNER" ? "Titular" : VARIABLES.accountUserPapelLabels[accountAccessRole])#</span>
                                              <input class="form-check-input"
                                                   type="checkbox"
                                                   name="permission_#qBusinessAccountPermissionCatalog.id_permissao#_#accountAccessRole#"
                                                   value="1"
                                                   aria-label="#encodeForHTMLAttribute(qBusinessAccountPermissionCatalog.codigo)# para #encodeForHTMLAttribute(accountAccessRole EQ "OWNER" ? "Titular" : VARIABLES.accountUserPapelLabels[accountAccessRole])#"
                                                   <cfif structKeyExists(VARIABLES.accountPermissionGrantMap, accountAccessGrantKey)>checked</cfif>/>
                                            </label>
                                          </td>
                                        </cfloop>
                                      </tr>
                                    </cfloop>
                                  </tbody>
                                </table>
                              </div>
                              <button class="btn btn-warning" type="submit">Salvar permissões</button>
                            </form>
                          </cfoutput>
                        </div>

                        <div class="accounts-panel p-3 mb-3">
                          <div class="mb-3">
                            <h6 class="mb-1">Adicionar integração de resultados</h6>
                            <div class="small text-muted">
                              O <code>client_id</code> e o <code>cod_timer</code> devem coincidir com a credencial operacional da API.
                            </div>
                          </div>

                          <cfoutput>
                            <form method="post" action="./?conta_id=#qBusinessAccountEdit.id_conta#&tab=acessos##conta-gerenciamento">
                              <input type="hidden" name="account_integration_action" value="salvar"/>
                              <input type="hidden" name="id_conta" value="#qBusinessAccountEdit.id_conta#"/>
                              <input type="hidden" name="business_account_access_csrf" value="#encodeForHTMLAttribute(VARIABLES.businessAccountContextCsrf)#"/>
                              <div class="row g-3">
                                <div class="col-12 col-lg-4">
                                  <label for="account-edit-client-id" class="form-label">Client ID da API</label>
                                  <input class="form-control" type="text" id="account-edit-client-id" name="client_id" maxlength="128" placeholder="Ex.: timer-racezone" pattern="[a-z0-9][a-z0-9_-]*" required/>
                                </div>
                                <div class="col-12 col-lg-3">
                                  <label for="account-edit-cod-timer" class="form-label">Código do timer</label>
                                  <input class="form-control" type="text" id="account-edit-cod-timer" name="cod_timer" maxlength="64" placeholder="Ex.: racezone" pattern="[a-z0-9][a-z0-9_-]*" required/>
                                </div>
                                <div class="col-12 col-lg-5">
                                  <label for="account-edit-external-account-id" class="form-label">Conta externa específica <span class="text-muted">(opcional)</span></label>
                                  <input class="form-control" type="text" id="account-edit-external-account-id" aria-describedby="account-external-help" name="external_account_id" maxlength="128"/>
                                  <div class="form-text" id="account-external-help">Se deixar o campo vazio e a opção abaixo desmarcada, apenas envios sem conta externa serão incluídos.</div>
                                </div>
                                <div class="col-12">
                                  <div class="form-check">
                                    <input class="form-check-input" type="checkbox" name="abrange_contas_externas" id="accountIntegrationAllExternal" value="1"/>
                                    <label class="form-check-label" for="accountIntegrationAllExternal">
                                      Abranger todas as contas externas deste cliente da API
                                    </label>
                                  </div>
                                </div>
                                <div class="col-12">
                                  <button class="btn btn-outline-warning" type="submit">Adicionar integração</button>
                                </div>
                              </div>
                            </form>
                          </cfoutput>
                        </div>

                        <div>
                          <h6 class="mb-2">Integrações cadastradas</h6>
                          <cfif qBusinessAccountResultIntegrations.recordcount>
                            <div class="table-responsive">
                              <table role="table" class="table table-sm accounts-table team-integrations align-middle mb-0" aria-label="Integrações de resultados">
                                <thead role="rowgroup">
                                  <tr role="row">
                                    <th role="columnheader" scope="col">Cliente</th>
                                    <th role="columnheader" scope="col">Timer</th>
                                    <th role="columnheader" scope="col">Escopo externo</th>
                                    <th role="columnheader" scope="col">Status</th>
                                    <th role="columnheader" scope="col"><span class="visually-hidden">Ação</span></th>
                                  </tr>
                                </thead>
                                <tbody role="rowgroup">
                                  <cfoutput query="qBusinessAccountResultIntegrations">
                                    <tr role="row">
                                      <td role="cell" data-label="Cliente"><code>#encodeForHTML(client_id)#</code></td>
                                      <td role="cell" data-label="Timer"><code>#encodeForHTML(cod_timer)#</code></td>
                                      <td role="cell" data-label="Escopo externo">
                                        <cfif abrange_contas_externas>
                                          Todas as contas externas
                                        <cfelseif len(trim(external_account_id & ""))>
                                          <code>#encodeForHTML(external_account_id)#</code>
                                        <cfelse>
                                          Somente sem <code>external_account_id</code>
                                        </cfif>
                                      </td>
                                      <td role="cell" data-label="Status"><span class="accounts-status"><cfif ativo>ATIVA<cfelse>INATIVA</cfif></span></td>
                                      <td role="cell" class="text-end">
                                        <form method="post" action="./?conta_id=#qBusinessAccountEdit.id_conta#&tab=acessos##conta-gerenciamento" onsubmit="return confirm('Remover esta integração?');">
                                          <input type="hidden" name="account_integration_action" value="remover"/>
                                          <input type="hidden" name="id_conta" value="#qBusinessAccountEdit.id_conta#"/>
                                          <input type="hidden" name="id_conta_integracao_resultado" value="#id_conta_integracao_resultado#"/>
                                          <input type="hidden" name="business_account_access_csrf" value="#encodeForHTMLAttribute(VARIABLES.businessAccountContextCsrf)#"/>
                                          <button class="btn btn-sm btn-outline-danger" type="submit" aria-label="Remover integração de #encodeForHTMLAttribute(client_id)# com #encodeForHTMLAttribute(cod_timer)#">Remover</button>
                                        </form>
                                      </td>
                                    </tr>
                                  </cfoutput>
                                </tbody>
                              </table>
                            </div>
                          <cfelse>
                            <div class="text-muted py-3">Nenhuma integração de resultados cadastrada para esta conta.</div>
                          </cfif>
                        </div>
                      </cfif>
                    </div>
                  </cfif>

                  <cfif VARIABLES.businessAccountsCanAdminAll>
                  <div class="accounts-tab-panel <cfif VARIABLES.accountManagementTab NEQ 'eventos'>d-none</cfif>" data-account-tab-panel="eventos">

                  <div class="mb-3">
                    <h2 class="team-title mb-1">Eventos da conta</h2>
                    <div class="text-muted small">
                      <cfoutput>#LSNumberFormat(qBusinessAccountEvents.recordcount)# eventos vinculados</cfoutput>
                    </div>
                  </div>

                  <cfif VARIABLES.businessAccountsCanManageEvents>
                    <cfoutput>
                      <form method="get" action="./##conta-gerenciamento" class="mb-3">
                        <input type="hidden" name="conta_id" value="#qBusinessAccountEdit.id_conta#"/>
                        <input type="hidden" name="busca" value="#encodeForHTMLAttribute(URL.busca)#"/>
                        <input type="hidden" name="user_busca" value="#encodeForHTMLAttribute(VARIABLES.accountUserSearchDisplay)#"/>
                        <input type="hidden" name="tab" value="eventos"/>
                        <div class="row g-2 align-items-end">
                          <div class="col-12 col-lg-8">
                            <label for="account-edit-evento-busca" class="form-label">Buscar evento</label>
                            <input class="form-control" type="text" id="account-edit-evento-busca" name="evento_busca" value="#encodeForHTMLAttribute(URL.evento_busca)#" placeholder="Nome, tag, cidade ou ID"/>
                          </div>
                          <div class="col-12 col-lg-4">
                            <button class="btn btn-outline-warning w-100" type="submit">Buscar</button>
                          </div>
                        </div>
                      </form>
                    </cfoutput>

                    <cfif len(trim(URL.evento_busca))>
                      <cfif qBusinessAccountEventSearch.recordcount>
                        <cfset VARIABLES.allEventsLinked = NOT len(VARIABLES.eventBatchToken)/>
                        <cfoutput>
                          <form method="post" action="./?conta_id=#qBusinessAccountEdit.id_conta#&tab=eventos&evento_busca=#urlEncodedFormat(URL.evento_busca)###conta-gerenciamento" class="accounts-panel p-3 mb-3">
                            <input type="hidden" name="account_event_action" value="vincular"/>
                            <input type="hidden" name="business_account_access_csrf" value="#encodeForHTMLAttribute(VARIABLES.businessAccountContextCsrf)#"/>
                            <input type="hidden" name="event_batch_token" value="#encodeForHTMLAttribute(VARIABLES.eventBatchToken)#"/>
                            <input type="hidden" name="id_conta" value="#qBusinessAccountEdit.id_conta#"/>
                            <div class="row g-3">
                              <div class="col-12 d-flex flex-wrap justify-content-between align-items-center gap-2">
                                <div>
                                  <h3 class="h6 mb-1">Eventos encontrados</h3>
                                  <div class="small text-muted"><cfif VARIABLES.allEventsLinked>Todos os eventos encontrados já estão vinculados.<cfelse>Selecione uma ou mais edições novas.</cfif> Para alterar um vínculo, use a lista abaixo.</div>
                                </div>
                                <div class="d-flex flex-wrap gap-2">
                                  <button class="btn btn-sm btn-outline-secondary" type="button" <cfif VARIABLES.allEventsLinked>disabled</cfif> onclick="this.form.querySelectorAll('input[name=id_evento]:enabled').forEach(function(item){ item.checked = true; });">Marcar todos</button>
                                  <button class="btn btn-sm btn-outline-secondary" type="button" <cfif VARIABLES.allEventsLinked>disabled</cfif> onclick="this.form.querySelectorAll('input[name=id_evento]:enabled').forEach(function(item){ item.checked = false; });">Limpar</button>
                                </div>
                              </div>
                              <div class="col-12">
                                <div class="accounts-event-bulk-toolbar">
                                  <div>
                                    <label class="form-label" for="account-batch-status">Status para selecionados</label>
                                    <select class="form-select" name="status" id="account-batch-status" <cfif VARIABLES.allEventsLinked>disabled</cfif>>
                        </cfoutput>
                                  <cfloop list="#VARIABLES.accountEventStatusList#" item="accountEventStatusOption">
                                    <cfoutput><option value="#accountEventStatusOption#" <cfif accountEventStatusOption EQ "ATIVO">selected</cfif>>#accountEventStatusOption#</option></cfoutput>
                                  </cfloop>
                        <cfoutput>
                                    </select>
                                  </div>
                                  <button class="btn btn-warning w-100" type="submit" <cfif VARIABLES.allEventsLinked>disabled</cfif>>Vincular selecionados</button>
                                </div>
                              </div>
                              <div class="col-12">
                                <div class="accounts-event-search-list">
                        </cfoutput>
                                  <cfoutput query="qBusinessAccountEventSearch">
                                    <label class="accounts-event-search-row">
                                      <input class="form-check-input" type="checkbox" name="id_evento" value="#qBusinessAccountEventSearch.id_evento#" <cfif len(trim(qBusinessAccountEventSearch.status))>disabled</cfif>/>
                                      <span class="accounts-cell">
                                        <span class="fw-semibold d-block">#encodeForHTML(qBusinessAccountEventSearch.nome_evento)#</span>
                                        <span class="small text-muted d-block">## #qBusinessAccountEventSearch.id_evento#<cfif len(trim(qBusinessAccountEventSearch.tag))> - #encodeForHTML(qBusinessAccountEventSearch.tag)#</cfif></span>
                                        <span class="small text-muted d-block"><cfif isDate(qBusinessAccountEventSearch.data_inicial)>#dateFormat(qBusinessAccountEventSearch.data_inicial, "dd/mm/yyyy")#</cfif><cfif len(trim(qBusinessAccountEventSearch.cidade))> - #encodeForHTML(qBusinessAccountEventSearch.cidade)#</cfif><cfif len(trim(qBusinessAccountEventSearch.estado))>/#encodeForHTML(qBusinessAccountEventSearch.estado)#</cfif></span>
                                      </span>
                                      <span class="accounts-status"><cfif len(trim(qBusinessAccountEventSearch.status))>#encodeForHTML(qBusinessAccountEventSearch.status)#<cfelse>NOVO</cfif></span>
                                    </label>
                                  </cfoutput>
                        <cfoutput>
                                </div>
                              </div>
                            </div>
                          </form>
                        </cfoutput>
                      <cfelse>
                        <div class="alert alert-warning" role="alert">Nenhum evento encontrado para esta busca.</div>
                      </cfif>
                    </cfif>
                  <cfelse>
                    <div class="alert alert-info" role="alert">
                      Para incluir um evento nesta conta, use a tela de Eventos e envie uma solicitação de vínculo.
                    </div>
                  </cfif>

                  <div>
                    <cfif qBusinessAccountEvents.recordcount>
                      <h3 class="h6 mt-3 mb-2">Eventos vinculados</h3>
                      <div class="accounts-scroll-list">
                        <cfoutput query="qBusinessAccountEvents">
                          <cfif VARIABLES.businessAccountsCanManageEvents>
                            <form method="post" action="./?conta_id=#qBusinessAccountEdit.id_conta#&tab=eventos##conta-gerenciamento" class="accounts-event-row">
                              <input type="hidden" name="business_account_access_csrf" value="#encodeForHTMLAttribute(VARIABLES.businessAccountContextCsrf)#"/>
                              <input type="hidden" name="id_conta_evento" value="#encodeForHTMLAttribute(qBusinessAccountEvents.id_conta_evento)#"/>
                              <input type="hidden" name="event_version" value="#encodeForHTMLAttribute(qBusinessAccountEvents.event_version)#"/>
                              <input type="hidden" name="id_conta" value="#qBusinessAccountEdit.id_conta#"/>
                              <input type="hidden" name="id_evento" value="#qBusinessAccountEvents.id_evento#"/>

                              <div class="accounts-cell">
                                <div class="fw-bold">#encodeForHTML(qBusinessAccountEvents.nome_evento)#</div>
                                <div class="small text-muted">
                                  ## #qBusinessAccountEvents.id_evento#<cfif len(trim(qBusinessAccountEvents.tag))> - #encodeForHTML(qBusinessAccountEvents.tag)#</cfif>
                                </div>
                                <div class="small text-muted">
                                  <cfif isDate(qBusinessAccountEvents.data_inicial)>#dateFormat(qBusinessAccountEvents.data_inicial, "dd/mm/yyyy")#</cfif><cfif len(trim(qBusinessAccountEvents.cidade))> - #encodeForHTML(qBusinessAccountEvents.cidade)#</cfif><cfif len(trim(qBusinessAccountEvents.estado))>/#encodeForHTML(qBusinessAccountEvents.estado)#</cfif>
                                </div>
                              </div>

                              <div class="accounts-event-actions">
                                <select class="form-select form-select-sm" name="status" aria-label="Status do vínculo de #encodeForHTMLAttribute(qBusinessAccountEvents.nome_evento)#">
                                  <cfloop list="#VARIABLES.accountEventStatusList#" item="accountEventStatusOption">
                                    <option value="#accountEventStatusOption#" <cfif qBusinessAccountEvents.status EQ accountEventStatusOption>selected</cfif>>#accountEventStatusOption#</option>
                                  </cfloop>
                                </select>
                                <button class="btn btn-sm btn-outline-warning" type="submit" name="account_event_action" value="salvar" aria-label="Salvar vínculo de #encodeForHTMLAttribute(qBusinessAccountEvents.nome_evento)#">Salvar</button>
                                <button class="btn btn-sm btn-outline-danger" type="submit" name="account_event_action" value="remover" aria-label="Remover vínculo de #encodeForHTMLAttribute(qBusinessAccountEvents.nome_evento)#" onclick="return confirm('Remover este vínculo de evento?');" formnovalidate>Remover</button>
                              </div>
                            </form>
                          <cfelse>
                            <div class="accounts-event-row">
                              <div class="accounts-cell">
                                <div class="fw-bold">#encodeForHTML(qBusinessAccountEvents.nome_evento)#</div>
                                <div class="small text-muted">
                                  ## #qBusinessAccountEvents.id_evento#<cfif len(trim(qBusinessAccountEvents.tag))> - #encodeForHTML(qBusinessAccountEvents.tag)#</cfif>
                                </div>
                                <div class="small text-muted">
                                  <cfif isDate(qBusinessAccountEvents.data_inicial)>#dateFormat(qBusinessAccountEvents.data_inicial, "dd/mm/yyyy")#</cfif><cfif len(trim(qBusinessAccountEvents.cidade))> - #encodeForHTML(qBusinessAccountEvents.cidade)#</cfif><cfif len(trim(qBusinessAccountEvents.estado))>/#encodeForHTML(qBusinessAccountEvents.estado)#</cfif>
                                </div>
                              </div>
                              <div>
                                <span class="accounts-status">#encodeForHTML(qBusinessAccountEvents.status)#</span>
                              </div>
                            </div>
                          </cfif>
                        </cfoutput>
                      </div>
                    <cfelse>
                      <cfif VARIABLES.businessAccountsCanAdminAll>
                        <div class="text-muted py-3">Nenhum evento vinculado a esta conta.</div>
                      <cfelse>
                        <div class="business-empty-state">
                          <h5 class="mb-2">Vincule seu primeiro evento</h5>
                          <p class="text-muted mb-3">
                            Após a aprovação do vínculo, inscrições, cupons, conteúdo e campanhas passam a trabalhar com essa conta.
                          </p>
                          <a class="btn btn-sm btn-outline-warning" href="/eventos/">Abrir eventos</a>
                        </div>
                      </cfif>
                    </cfif>
                  </div>
                  </div>
                  </cfif>
                <cfelse>
                  <div class="accounts-empty-state">
                    <h5 class="mb-2">Selecione uma conta</h5>
                    <p class="text-muted mb-3">Abra uma conta da lista para gerenciar usuários, eventos vinculados e permissões de acesso.</p>
                    <cfif VARIABLES.businessAccountsCanAdminAll>
                      <div>
                        <cfoutput><a class="btn btn-sm btn-outline-warning" href="./?conta_nova=1&busca=#urlEncodedFormat(URL.busca)#">Criar nova conta</a></cfoutput>
                      </div>
                    </cfif>
                  </div>
                </cfif>
                  <cfif VARIABLES.businessAccountsCanAdminAll AND qBusinessAccountEdit.recordcount>
                        </div>
                      </div>
                    </div>
                  </div>
                </div>
              <cfelse>
                  </div>
                </div>
              </cfif>
            </cfif>
          </div>

        </div>
      </div>
    </div>
  </div>
</section>

<cfif VARIABLES.businessAccountsCanAdminAll AND qBusinessAccountEdit.recordcount>
  <cfoutput>
    <script>
      document.addEventListener('DOMContentLoaded', function () {
        var modalElement = document.getElementById('accountDetailModal');
        if (!modalElement || !window.mdb) return;

        var modal = new mdb.Modal(modalElement);
        var closeUrl = './?busca=#urlEncodedFormat(URL.busca)#&pagina=#VARIABLES.accountsPage#';

        modalElement.addEventListener('hidden.mdb.modal', function () {
          window.location.href = closeUrl;
        });
        modalElement.addEventListener('hidden.bs.modal', function () {
          window.location.href = closeUrl;
        });

        modal.show();
      });
    </script>
  </cfoutput>
</cfif>
