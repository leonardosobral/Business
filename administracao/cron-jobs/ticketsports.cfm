<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfheader name="Referrer-Policy" value="no-referrer"/>
<cfheader name="X-Frame-Options" value="DENY"/>
<cfheader name="Content-Security-Policy" value="default-src 'none'; style-src 'self' 'unsafe-inline'; img-src 'self'; script-src 'self'; form-action 'self'; base-uri 'none'; frame-ancestors 'none'"/>
<cfset VARIABLES.template = "/administracao/cron-jobs/ticketsports.cfm"/>
<cfif NOT isDefined("REQUEST.businessIdentity.id")>
    <cflocation addtoken="false" url="/?login=1&redirect=#urlEncodedFormat(VARIABLES.template)#"/>
</cfif>
<cfinclude template="../../includes/backend/backend_login.cfm"/>
<cfinclude template="../../includes/backend/business_internal_privileges.cfm"/>
<cfif NOT isDefined("qPerfil") OR NOT qPerfil.recordCount OR NOT qPerfil.is_admin
    OR NOT VARIABLES.businessInternalPrivilegesAllowed OR len(trim(VARIABLES.businessActiveAccountId ?: ""))
    OR NOT (VARIABLES.businessEffectiveIsAdmin ?: false) OR structKeyExists(SESSION,"businessSupportSession")>
    <cfheader statuscode="403"/><cfcontent type="text/plain; charset=utf-8" reset="true"/>
    Acesso restrito à administração global.<cfabort/>
</cfif>
<cfscript>
tsDir = "/var/lib/runnerhub/ticketsports-webhook/88278";
tsKeyFile = tsDir & "/validation";
tsChallenge = tsDir & "/challenge-at";
tsCsrf = "ticketsports-webhook-88278";
tsWarning = "";
if (!listFind("GET,POST", CGI.request_method)) {
    cfheader(statuscode=405);
    abort;
}
if (CGI.request_method == "POST" &&
    (!isSimpleValue(FORM.csrf ?: "") || !csrfVerifyToken(FORM.csrf ?: "",tsCsrf))) {
    cfheader(statuscode=403);
    abort;
}
try {
    tsToken = trim(fileRead(tsDir & "/token","utf-8"));
    if (!reFind("^[a-f0-9]{64}$",tsToken)) throw(message="Missing webhook configuration");
    tsUrl = "https://runnerhub.run/api/ticketsports/webhook/index.cfm?token=" & tsToken;
    if (CGI.request_method == "POST") {
        tsKey = isSimpleValue(FORM.validation_key ?: "") ? trim(FORM.validation_key ?: "") : "";
        if (!reFind("^[a-zA-Z0-9_./+=:-]{16,512}$",tsKey)) {
            cfheader(statuscode=400);
            tsWarning = "Confira a chave de validação gerada pela Ticket. O código de login de seis dígitos não serve aqui.";
        } else {
            tsTmp = tsDir & "/.key-" & createUUID();
            try {
                fileWrite(tsTmp,charsetDecode(tsKey,"utf-8"));
                fileSetAccessMode(tsTmp,"600");
                if (!createObject("java","java.io.File").init(tsTmp).renameTo(createObject("java","java.io.File").init(tsKeyFile)))
                    throw(message="Could not publish key");
            } finally {
                if (fileExists(tsTmp)) fileDelete(tsTmp);
            }
            location(url=VARIABLES.template,addToken=false);
        }
    }
    tsConfigured = fileExists(tsKeyFile);
    tsAnswered = tsConfigured && fileExists(tsChallenge)
        && getFileInfo(tsChallenge).lastModified >= getFileInfo(tsKeyFile).lastModified;
    tsReceipts = directoryList(tsDir & "/inbox",false,"query","*.json","dateLastModified desc");
} catch (any unavailable) {
    cfheader(statuscode=503);
    cfcontent(type="text/plain; charset=utf-8",reset=true);
    writeOutput("Configuração indisponível. Tente novamente em instantes.");
    abort;
}
</cfscript>
<!doctype html>
<cfinclude template="/includes/estrutura/business_html.cfm"/>
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width,initial-scale=1">
  <title>Webhook da Ticket Sports | Floripa 2027</title>
  <link rel="stylesheet" href="/assets/css/business-ui.css?v=20261229-1">
  <style>
    *{box-sizing:border-box}body{background:var(--business-background);color:var(--business-light-text, white);font:1rem/1.5 system-ui;margin:0}
    main{width:min(46rem,100% - 2rem);margin:2rem auto}header,form,.field{display:flex;align-items:center;gap:.75rem;flex-wrap:wrap}
    header{justify-content:space-between}h1,h2{line-height:1.2}h1{margin:.3rem 0 1.2rem}h2{font-size:1.15rem;margin:0}
    section{padding:1.25rem;margin:1rem 0;border:1px solid var(--business-ui-border);border-radius:.6rem;background:var(--business-panel)}
    p{color:var(--business-muted);margin:.6rem 0 1rem}a,strong{color:var(--business-light-link, var(--business-accent))}
    input,button{border-radius:.35rem;padding:.75rem;font:inherit}
    input{width:100%;flex:1 1 16rem;min-width:0;color:var(--business-light-text, white);border:1px solid var(--business-light-control, #777);background:var(--business-field)}
    button{border:none;background:var(--business-accent);color:#151515;font-weight:700;cursor:pointer}
    label{flex-basis:100%}small{display:block;margin-top:1rem}
  </style>
  <script src="ticketsports-copy.js" defer></script>
    <cfinclude template="/includes/estrutura/theme_head.cfm"/>
</head>
<body>
<div class="business-theme-standalone"><cfinclude template="/includes/estrutura/theme_switch.cfm"/></div>
<main>
  <header><img class="business-wordmark-compact" src="/lib/images/business-compact.svg" alt="Road Runners Business" width="116" height="17"><a href="/administracao/cron-jobs/">Cron jobs</a></header>
  <small>MARATONA INTERNACIONAL DE FLORIPA 2027 · 88278</small>
  <h1>Webhook da Ticket Sports</h1>
  <section>
    <h2>1. Cadastre a URL na Ticket</h2>
    <p>No painel do organizador, vá a Integração e cole o endereço completo em “Url do post”. Salve para gerar a chave. Mantenha a URL privada.</p>
    <div class="field">
      <input id="ts-url" aria-label="URL privada do webhook" readonly value="<cfoutput>#encodeForHTMLAttribute(tsUrl)#</cfoutput>">
      <button id="ts-copy" type="button" aria-live="polite">Copiar URL</button>
    </div>
  </section>
  <section>
    <h2>2. Salve a chave de validação</h2>
    <p>Copie a chave que apareceu no painel da Ticket. Depois de salvá-la aqui, volte à Ticket, clique em “Validar” e ative o envio.</p>
    <cfif len(tsWarning)><p role="alert"><strong><cfoutput>#encodeForHTML(tsWarning)#</cfoutput></strong></p></cfif>
    <form method="post" action="ticketsports.cfm" autocomplete="off">
      <input type="hidden" name="csrf" value="<cfoutput>#encodeForHTMLAttribute(csrfGenerateToken(tsCsrf))#</cfoutput>">
      <label for="ts-key"><cfif tsConfigured>Chave salva. Preencha apenas para substituí-la.<cfelse>Chave de validação da Ticket</cfif></label>
      <input id="ts-key" type="password" name="validation_key" autocomplete="new-password" required minlength="16" maxlength="512">
      <button type="submit"><cfif tsConfigured>Substituir chave<cfelse>Salvar chave</cfif></button>
    </form>
  </section>
  <section>
    <h2>Recebimento de pedidos</h2>
    <p><strong><cfif tsAnswered>Solicitação de validação respondida<cfelseif tsConfigured>Chave salva. Aguardando validação na Ticket<cfelse>Aguardando a chave da Ticket</cfif></strong></p>
    <cfoutput>#tsReceipts.recordCount# <cfif tsReceipts.recordCount EQ 1>entrega distinta<cfelse>entregas distintas</cfif><cfif tsReceipts.recordCount> · Última em #dateTimeFormat(tsReceipts.dateLastModified[1],"dd/mm/yyyy HH:nn:ss","America/Sao_Paulo")# (Brasília)</cfif></cfoutput>
    <p>Reenvios idênticos contam uma vez. Alterações e cancelamentos geram novas entregas. Consulte os pedidos pagos e as inscrições no <a href="/inscricoes/?cod_evento=88278">painel de Floripa 2027</a>.</p>
    <a href="ticketsports.cfm">Atualizar status</a>
  </section>
</main></body></html>
