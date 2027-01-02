<cfif structKeyExists(REQUEST,"businessDelegationEnabled") AND (REQUEST.businessDelegationEnabled OR REQUEST.businessAccessInvalid)>
    <cfif NOT structKeyExists(REQUEST.businessDelegationIdentity,"id")><cflocation url="/" addtoken="false"/></cfif>
    <cfset VARIABLES.businessSelectionOptions=REQUEST.businessDelegationService.listAccess(REQUEST.businessDelegationIdentity)/>
    <cfset VARIABLES.businessSelectionFields=REQUEST.businessRequestBoundary.selectionFields(SESSION)/>
    <cfset VARIABLES.businessSelectionActor=createObject("component","services.accountDelegation.Store").init("runnerhub").actor(REQUEST.businessDelegationIdentity.id)/>
    <cfif structKeyExists(VARIABLES.businessSelectionActor,"is_admin") AND VARIABLES.businessSelectionActor.is_admin>
        <cfset arrayPrepend(VARIABLES.businessSelectionOptions,{selection={accountId=0,accessMode="DIRECT",managerAccountId=0,relationshipId=0},accountName="Administração RunnerHub",managerName="",roleLabel="Acesso interno sem simulação"})/>
    </cfif>
    <cfset VARIABLES.businessSelectionAccountIds=[]/>
    <cfloop array="#VARIABLES.businessSelectionOptions#" item="brandingOption">
        <cfif brandingOption.selection.accountId GT 0>
            <cfset arrayAppend(VARIABLES.businessSelectionAccountIds,brandingOption.selection.accountId)/>
        </cfif>
    </cfloop>
    <cfset VARIABLES.businessSelectionLogos=new services.BusinessAccountBranding().logos(VARIABLES.businessSelectionAccountIds)/>
    <!--- The same account can have multiple independent access paths. --->
    <cfset VARIABLES.pickerContext = REQUEST.businessAccessContext ?: {}/>
    <cfif NOT REQUEST.businessAccessInvalid AND structIsEmpty(VARIABLES.pickerContext)
          AND (VARIABLES.businessSelectionActor.is_admin ?: false)>
        <cfset VARIABLES.pickerContext = {accountId=0,accessMode="DIRECT",managerAccountId=0,relationshipId=0}/>
    </cfif>
    <cfset VARIABLES.pickerRoles = {OWNER="Titular", ADMIN="Administrador", OPERADOR="Operador", MEDICO="Médico", VISUALIZADOR="Auditor"}/>
    <cfcontent type="text/html; charset=utf-8"/><cfprocessingdirective pageencoding="utf-8"/>
    <!doctype html>
    <cfinclude template="/includes/estrutura/business_html.cfm"/>
    <head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width,initial-scale=1">
    <title>Escolher conta · Road Runners Business</title>
    <link rel="stylesheet" href="/assets/css/business-ui.css?v=20261229-1">
    <link rel="stylesheet" href="/assets/css/runpro-account-picker.css?v=20261207-1">
    <script src="/assets/js/runpro-account-picker.js?v=20261206" defer></script>
        <cfinclude template="/includes/estrutura/theme_head.cfm"/>
    </head>
    <body class="runpro-picker-page">
    <header class="picker-top">
        <div>
            <img class="business-wordmark-compact" src="/lib/images/business-compact.svg" alt="Road Runners Business" width="132" height="19">
            <cfif NOT REQUEST.businessAccessInvalid AND NOT structIsEmpty(VARIABLES.pickerContext)>
                <a href="/">Voltar ao painel</a>
            </cfif>
            <cfinclude template="/includes/estrutura/theme_switch.cfm"/>
            <a href="/logout.cfm">Sair</a>
        </div>
    </header>
    <main class="runpro-picker" data-account-picker>
    <div class="picker-intro">
        <h1>Escolha uma conta</h1>
        <p>Confira o perfil e a forma de acesso antes de entrar.</p>
    </div>
    <cfif REQUEST.businessAccessInvalid><p class="picker-message" role="alert">O acesso anterior não está disponível. Escolha novamente para continuar.</p></cfif>
    <div class="picker-tools">
        <div class="picker-search" data-picker-search hidden>
            <svg aria-hidden="true" viewBox="0 0 24 24"><circle cx="10" cy="10" r="7"/><path d="m15 15 6 6"/></svg>
            <input type="search" aria-label="Buscar conta, gestora ou perfil" placeholder="Buscar conta, gestora ou perfil" autocomplete="off" spellcheck="false">
            <button type="button" data-picker-clear aria-label="Limpar busca" hidden>×</button>
        </div>
        <span data-picker-count aria-live="polite" aria-atomic="true"></span>
    </div>
    <div class="picker-modes" role="group" aria-label="Filtrar por forma de acesso" data-picker-modes hidden>
        <button type="button" data-picker-mode="" aria-pressed="true">Todos</button>
        <button type="button" data-picker-mode="DIRECT" aria-pressed="false">Acesso direto</button>
        <button type="button" data-picker-mode="DELEGATED" aria-pressed="false">Pela gestora</button>
        <button type="button" data-picker-mode="INTERNAL_SIMULATION" aria-pressed="false">Simulação</button>
    </div>
    <p class="picker-message" data-picker-empty hidden>Nenhum acesso encontrado. Tente outro nome ou filtro.</p>
    <div class="account-options">
    <cfoutput><cfloop array="#VARIABLES.businessSelectionOptions#" index="businessSelectionOption">
        <cfset VARIABLES.pickerSelection = businessSelectionOption.selection/>
        <cfset VARIABLES.pickerLogo = VARIABLES.businessSelectionLogos[VARIABLES.pickerSelection.accountId] ?: ""/>
        <cfset VARIABLES.pickerCurrent = NOT REQUEST.businessAccessInvalid AND NOT structIsEmpty(VARIABLES.pickerContext)
            AND VARIABLES.pickerSelection.accessMode EQ VARIABLES.pickerContext.accessMode
            AND compare(VARIABLES.pickerSelection.accountId, VARIABLES.pickerContext.accountId) EQ 0
            AND compare(VARIABLES.pickerSelection.managerAccountId, VARIABLES.pickerContext.managerAccountId) EQ 0
            AND compare(VARIABLES.pickerSelection.relationshipId, VARIABLES.pickerContext.relationshipId) EQ 0/>
        <cfset VARIABLES.pickerRole = VARIABLES.pickerRoles[businessSelectionOption.roleLabel] ?: businessSelectionOption.roleLabel/>
        <form method="post" action="/selecionar-conta/">
            <cfloop collection="#VARIABLES.businessSelectionFields#" item="businessSelectionKey"><input type="hidden" name="#encodeForHTMLAttribute(businessSelectionKey)#" value="#encodeForHTMLAttribute(VARIABLES.businessSelectionFields[businessSelectionKey])#"></cfloop>
            <cfloop collection="#businessSelectionOption.selection#" item="businessSelectionKey"><input type="hidden" name="#encodeForHTMLAttribute(businessSelectionKey)#" value="#encodeForHTMLAttribute(businessSelectionOption.selection[businessSelectionKey])#"></cfloop>
            <button class="account-access-card<cfif VARIABLES.pickerCurrent> is-active</cfif>" type="submit">
                <span class="picker-mark" aria-hidden="true">
                    <svg viewBox="0 0 24 24"><path d="M3 21h18M6 21V4l12-2v19M10 21v-4h4v4M10 8h.1M14 8h.1M10 12h.1M14 12h.1"/></svg>
                    <cfif len(VARIABLES.pickerLogo)>
                        <img class="account-access-logo" src="#encodeForHTMLAttribute(VARIABLES.pickerLogo)#" alt="" width="44" height="44" loading="lazy" referrerpolicy="no-referrer">
                    </cfif>
                </span>
                <span class="account-access-copy">
                    <strong>#encodeForHTML(businessSelectionOption.accountName)#</strong>
                    <small><cfif VARIABLES.pickerSelection.accessMode EQ "DELEGATED">Via #encodeForHTML(businessSelectionOption.managerName)# · #encodeForHTML(VARIABLES.pickerRole)#<cfelseif VARIABLES.pickerSelection.accessMode EQ "INTERNAL_SIMULATION">Simulação interna<cfif VARIABLES.pickerRole NEQ "Simulação interna"> · #encodeForHTML(VARIABLES.pickerRole)#</cfif><cfelseif VARIABLES.pickerSelection.accountId EQ 0>#encodeForHTML(VARIABLES.pickerRole)#<cfelse>Acesso direto · #encodeForHTML(VARIABLES.pickerRole)#</cfif></small>
                    <cfif VARIABLES.pickerCurrent><span class="picker-current">Em uso</span></cfif>
                </span>
            </button>
        </form>
    </cfloop></cfoutput>
    </div>
    <cfif NOT arrayLen(VARIABLES.businessSelectionOptions)><p class="picker-message">Nenhuma conta está disponível para este usuário.</p></cfif>
    </main>
    <cfinclude template="../includes/estrutura/business_support_banner.cfm"/>
    </body></html>
    <cfexit method="exittemplate"/>
</cfif>
<!DOCTYPE html>
<cfinclude template="/includes/estrutura/business_html.cfm"/>
<cfprocessingdirective pageencoding="utf-8"/>

<cfset VARIABLES.template = "/selecionar-conta/"/>
<cfinclude template="../includes/backend/backend_login.cfm"/>

<cfif NOT isDefined("qPerfil") OR NOT qPerfil.recordcount>
  <cflocation addtoken="false" url="/"/>
</cfif>
<cfif NOT isDefined("VARIABLES.businessAccountSelectionRequired") OR NOT VARIABLES.businessAccountSelectionRequired>
  <cflocation addtoken="false" url="/"/>
</cfif>

<cfset VARIABLES.businessAccountModalForcedRedirect = "/"/>
<cfif isDefined("URL.redirect")>
  <cfset VARIABLES.businessAccountSelectionRequestedRedirect = trim(URL.redirect & "")/>
  <cfif len(VARIABLES.businessAccountSelectionRequestedRedirect)
      AND left(VARIABLES.businessAccountSelectionRequestedRedirect, 1) EQ "/"
      AND left(VARIABLES.businessAccountSelectionRequestedRedirect, 2) NEQ "//"
      AND NOT find("\", VARIABLES.businessAccountSelectionRequestedRedirect)
      AND NOT find(chr(10), VARIABLES.businessAccountSelectionRequestedRedirect)
      AND NOT find(chr(13), VARIABLES.businessAccountSelectionRequestedRedirect)
      AND NOT findNoCase("/selecionar-conta/", VARIABLES.businessAccountSelectionRequestedRedirect)>
    <cfset VARIABLES.businessAccountModalForcedRedirect = VARIABLES.businessAccountSelectionRequestedRedirect/>
  </cfif>
</cfif>

<cfinclude template="../includes/estrutura/head.cfm"/>
<body class="business-body">
  <main class="min-vh-100"></main>
  <cfset VARIABLES.businessAccountModalRequired = true/>
  <cfinclude template="../includes/estrutura/account_context_modal.cfm"/>
  <cfinclude template="../includes/estrutura/footer.cfm"/>
</body>
</html>
