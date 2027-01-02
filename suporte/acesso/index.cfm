<cfprocessingdirective pageencoding="utf-8"><cfsetting showdebugoutput="false">
<cfheader name="Cache-Control" value="private, no-store"><cfheader name="Referrer-Policy" value="same-origin">
<cfscript>
supportService=new services.BusinessSupportSession();supportError='';supportTarget={};supportActive=structKeyExists(SESSION,'businessSupportSession');supportToken='';
supportPrincipal=structKeyExists(REQUEST,'businessAuthenticatedActor')?REQUEST.businessAuthenticatedActor:{};
supportMeta={method=CGI.request_method,path=CGI.script_name,ip=CGI.remote_addr,agent=CGI.http_user_agent};
try {
 if(!listFind('GET,POST',CGI.request_method))throw(type='BusinessSupport.Forbidden',message='Método não permitido.');
 if(CGI.request_method=='POST') {
  if(!structKeyExists(FORM,'action')||!isSimpleValue(FORM.action)||!structKeyExists(FORM,'csrf')||!isSimpleValue(FORM.csrf))throw(type='BusinessSupport.Forbidden',message='Solicitação inválida.');
  lock scope='session' type='exclusive' timeout=10 {
   if(FORM.action=='start') {
    if(!structKeyExists(FORM,'user_id')||!structKeyExists(FORM,'confirmed')||!isSimpleValue(FORM.confirmed))throw(type='BusinessSupport.Forbidden',message='Confirme o usuário escolhido.');
    supportService.begin(SESSION,supportPrincipal,FORM.user_id,FORM.csrf,CGI.request_method,FORM.confirmed,supportMeta);
   } else if(FORM.action=='stop'){supportMeta.reason='retorno_administrador';supportService.finish(SESSION,supportPrincipal,FORM.csrf,CGI.request_method,supportMeta);}
   else throw(type='BusinessSupport.Forbidden',message='Solicitação inválida.');
   sessionRotate();
  }
  location(url=FORM.action=='stop'?'/administracao/usuarios/':'/',statuscode=303,addtoken=false);
 }
 if(!supportActive) {
  if(!structKeyExists(URL,'user_id')){location(url='/administracao/usuarios/',statuscode=303,addtoken=false);}
  supportTarget=supportService.target(supportPrincipal,SESSION,URL.user_id);
  lock scope='session' type='exclusive' timeout=10 {supportToken=supportService.startToken(SESSION,supportTarget.id);}
 }
}catch(BusinessSupport.Forbidden e){supportError=e.message;cfheader(statuscode=403);}
catch(any e){supportError='Não foi possível abrir a sessão de suporte. Tente novamente.';cfheader(statuscode=503);writeLog(file='business_auth',type='error',text='Business support transition rejected: ' & e.type);}
</cfscript>
<!doctype html><cfinclude template="/includes/estrutura/business_html.cfm"/><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Acesso de suporte | Road Runners Business</title>
<link rel="stylesheet" href="/assets/css/business-ui.css?v=20261229-1">
<link rel="stylesheet" media="screen" href="/assets/css/runpro-standalone.css?v=20261207-1">
    <cfinclude template="/includes/estrutura/theme_head.cfm"/>
</head><body class="rp-access">
<div class="business-theme-standalone"><cfinclude template="/includes/estrutura/theme_switch.cfm"/></div>
<main><div class="rp-access-card">
<header class="rp-access-intro runpro-stripes">
    <a href="/" aria-label="Início do Road Runners Business"><img class="business-wordmark-compact" src="/lib/images/business-compact.svg" alt="Road Runners Business" width="116" height="17"></a>
    <h1>Acesso de suporte</h1>
</header>
<div class="rp-access-body">
<cfif len(supportError)><p role="alert"><cfoutput>#encodeForHTML(supportError)#</cfoutput></p><p><a href="/selecionar-conta/">Escolher meu acesso</a></p>
<cfelseif supportActive><p>A sessão de suporte já está ativa. Use o botão abaixo para voltar ao administrador.</p>
<cfelse><cfoutput>
<p>Você vai acessar como <strong>#encodeForHTML(supportTarget.name)#</strong><br>#encodeForHTML(supportTarget.email)#</p>
<p>Durante 30 minutos, o Business usará somente as permissões desse usuário. Suas ações serão registradas como suporte realizado pelo seu administrador.</p>
<p role="note">A troca vale para todas as abas do Business neste perfil do navegador. Alterações afetam os dados reais do usuário.</p>
<form method="post" action="/suporte/acesso/"><input type="hidden" name="action" value="start"><input type="hidden" name="csrf" value="#encodeForHTMLAttribute(supportToken)#"><input type="hidden" name="user_id" value="#supportTarget.id#">
<label><input type="checkbox" name="confirmed" value="1" required>Confirmo o acesso de suporte a este usuário.</label><button type="submit">Entrar como #encodeForHTML(supportTarget.name)#</button></form>
<p><a href="/administracao/usuarios/?user_id=#supportTarget.id#">Cancelar e voltar</a></p>
</cfoutput></cfif></div></div></main><cfinclude template="../../includes/estrutura/business_support_banner.cfm"></body></html>
