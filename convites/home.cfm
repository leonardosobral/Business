<cfprocessingdirective pageencoding="utf-8"/>
<!doctype html>
<html lang="pt-br"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Convite de acesso | RunPro</title>
<link rel="stylesheet" href="/assets/css/business-ui.css?v=rr-neutral-20261026">
<link rel="stylesheet" media="screen" href="/assets/css/runpro-standalone.css?v=20261207-1">
</head><body class="rp-access"><main><div class="rp-access-card">
<header class="rp-access-intro runpro-stripes">
    <a href="/" aria-label="Início do RunPro"><img src="/lib/images/runpro.svg" alt="RunPro" width="116" height="34"></a>
    <h1>Convite de acesso</h1>
</header>
<div class="rp-access-body">
<cfif len(VARIABLES.inviteMessage)><p role="alert"><cfoutput>#encodeForHTML(VARIABLES.inviteMessage)#</cfoutput></p></cfif>
<cfif NOT structIsEmpty(VARIABLES.inviteProjection) AND VARIABLES.inviteHttpStatus EQ 200>
    <cfoutput><p><cfif VARIABLES.inviteProjection.type EQ 'TITULAR'>Você recebeu um convite para confirmar a titularidade da conta. Se a conta ainda estiver pendente, a ativação dependerá de aprovação interna.<cfelseif VARIABLES.inviteProjection.type EQ 'AMPLIACAO'>Foi proposta uma ampliação do acesso da gestora à conta.<cfelse>Foi proposta uma relação de gestão entre contas.</cfif></p>
    <p><strong>Conta cliente:</strong> #encodeForHTML(VARIABLES.inviteProjection.clientAccountName)# (ID #encodeForHTML(VARIABLES.inviteProjection.clientAccountId)#)</p>
    <p><strong>Gestora vinculada:</strong> #encodeForHTML(VARIABLES.inviteProjection.managerAccountName)#</p>
    <p><strong>Situação da conta cliente:</strong> #encodeForHTML(VARIABLES.inviteProjection.clientAccountStatus)#</p>
    <cfif VARIABLES.inviteProjection.clientAccountStatus EQ 'PENDENTE'><p role="note">Aceitar este convite não ativa a conta. A ativação ainda depende de aprovação interna.</p></cfif>
    <cfif structKeyExists(VARIABLES.inviteProjection,'capabilities')><p class="muted">Permissões propostas: #encodeForHTML(arrayToList(VARIABLES.inviteProjection.capabilities,', '))#</p></cfif>
    <p class="muted">Este convite vence em #encodeForHTML(dateTimeFormat(VARIABLES.inviteProjection.expiresAt,'dd/mm/yyyy HH:nn'))#.</p>
    <form method="post" action="/convites/">
        <input type="hidden" name="token" value="#encodeForHTMLAttribute(VARIABLES.inviteReturn.pendingToken(SESSION))#">
        <input type="hidden" name="invite_csrf" value="#encodeForHTMLAttribute(SESSION.businessInviteCsrf)#">
        <input type="hidden" name="expectedVersion" value="#encodeForHTMLAttribute(VARIABLES.inviteProjection.type EQ 'TITULAR'?VARIABLES.inviteProjection.version:VARIABLES.inviteProjection.relationshipVersion)#">
        </cfoutput>
        <cfinclude template="../includes/parts/business_delegation_form.cfm"/>
        <button type="submit" name="action" value="accept">Aceitar convite</button>
        <button type="submit" name="action" value="reject">Recusar convite</button>
    </form>
</cfif>
<p><a href="/">Voltar ao início</a></p>
</div></div></main></body></html>
