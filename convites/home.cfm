<cfprocessingdirective pageencoding="utf-8"/>
<!doctype html>
<cfinclude template="/includes/estrutura/business_html.cfm"/>
<head>
<meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Convite de acesso | Road Runners Business</title>
<!--- The invite CSP blocks all scripts, external stylesheets, fonts and images.
      Use the saved preference rendered on the html element. --->
<style>
<cfoutput>#fileRead(expandPath('../assets/css/runpro-stripes.css'), 'utf-8')#</cfoutput>
* { box-sizing: border-box; }
body { margin: 0; font: 1rem/1.55 system-ui, sans-serif; overflow-wrap: anywhere; }
main {
    --business-background: #222; --business-panel: #262626; --business-text: #fff;
    --business-muted: #bdbdbd; --business-link: #f4b120; --business-ui-border-strong: #777;
    --business-accent: #f4b120;
    color-scheme: dark;
    min-height: 100vh; padding: clamp(12px, 4vh, 44px) 12px;
    background: var(--business-background); color: var(--business-text);
}
html[data-mdb-theme="light"] main {
    --business-background: #f5f5f5; --business-panel: #fff; --business-text: #191919;
    --business-muted: #565656; --business-link: #704900; --business-ui-border-strong: #858585;
    color-scheme: light;
}
.rp-access-card { margin: auto; max-width: 42rem; background: var(--business-panel); border: 1px solid var(--business-ui-border-strong); border-radius: 8px; }
.rp-access-body, .rp-access-intro { padding: clamp(16px, 4vw, 28px); }
.rp-access-intro { display: flex; align-items: center; flex-wrap: wrap; gap: 12px; background: #101010; color: white; border-radius: 7px 7px 0 0; }
.rp-access-intro svg { width: 116px; height: auto; display: block; }
html[data-mdb-theme="light"] main .rp-access-intro { background: var(--business-panel); color: var(--business-text); }
html[data-mdb-theme="light"] main .rp-access-intro svg [fill="#ffffff"] { fill: #333333; }
@media print {
    .rp-access-intro { background: transparent; color: #151515; }
    .rp-access-intro svg [fill="#ffffff"] { fill: #333333; }
}
.rp-access-intro h1 { margin: 0; flex-basis: 100%; font: 800 clamp(1.5rem, 4vw, 2.5rem)/1.1 system-ui, sans-serif; text-transform: uppercase; }
.rp-access-body a { color: var(--business-link); text-underline-offset: 3px; }
.rp-access-body p { margin: 0 0 1rem; }
.rp-access-body p:last-child { margin: 0; }
.rp-access-body :is([role="alert"],[role="note"]) { border-left: 4px solid var(--business-accent); padding: .6rem .8rem; }
.muted { color: var(--business-muted); }
form { display: flex; flex-wrap: wrap; gap: .75rem; margin: 1.25rem 0; }
button { font: inherit; font-weight: 700; cursor: pointer; border: 1px solid var(--business-accent); min-height: 44px; border-radius: 6px; }
button { flex: 1 1 15rem; padding: .7rem 1rem; background: var(--business-accent); color: #111; }
button[value="reject"] { background: transparent; color: inherit; border-color: var(--business-ui-border-strong); }
:focus-visible { outline: 3px solid currentColor; outline-offset: 4px; }
</style>
</head>
<body class="rp-access">
<main><div class="rp-access-card">
<header class="rp-access-intro runpro-stripes">
    <a href="/" aria-label="Início do Road Runners Business"><cfoutput>#fileRead(expandPath('../lib/images/business-compact.svg'), 'utf-8')#</cfoutput></a>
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
