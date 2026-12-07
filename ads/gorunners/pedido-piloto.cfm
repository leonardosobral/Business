<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false" requesttimeout="90"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfset VARIABLES.theme="dark"/>
<cfset VARIABLES.template="/ads/gorunners/"/>
<cfinclude template="../../includes/backend/backend_login.cfm"/>
<cfinclude template="../includes/access.cfm"/>
<cfinclude template="../../includes/backend/gorunners_admin_access.cfm"/>
<cfscript>
if (!goRunnersAdminAllowed || !adsAccessHasActor || !adsAccessCanViewZones || adsAccessDelegated
    || (businessAccountSimulationActive ?: false) || structKeyExists(session,"businessSupportSession")) {
    cfheader(statuscode=403); writeOutput("Acesso restrito à administração do piloto."); abort;
}
if (!listFind("GET,HEAD,POST",cgi.request_method)) {
    cfheader(name="Allow",value="GET, HEAD, POST"); cfheader(statuscode=405); abort;
}
api=new ads.gorunners.CommerceClient();
plan=api.preparedZone();
if (structIsEmpty(plan)) {cfheader(statuscode=404);writeOutput("Nenhum pedido piloto preparado.");abort;}
accountId=api.workspaceAccountId(adsAccessAccountId,adsAccessRealIsAdmin,adsAccessRole);
if (accountId!=plan.accountId) {cfheader(statuscode=403);writeOutput("Selecione a conta autorizada para este pedido.");abort;}
account=queryExecute("SELECT nome_conta FROM public.tb_contas WHERE id_conta=:id AND status='ATIVA'",
    {id:{value:accountId,cfsqltype:"cf_sql_bigint"}},{datasource:"runnerhub",timeout:8});
if (account.recordCount!=1) {cfheader(statuscode=403);writeOutput("Conta indisponível para o piloto.");abort;}
// Bind the confirmation to exactly the campaign and price shown when the form was rendered.
tokenName="gorunners-pedido-" & hash(serializeJSON([adsAccessActorId,accountId,plan.reference,plan.amountCents,
    plan.sponsor,plan.logo,plan.hex,plan.start,plan.end]),"SHA-256");
isPost=cgi.request_method=="POST";
if (isPost && ((form.op ?: "")!="gerar" || !csrfVerifyToken(form.csrf ?: "",tokenName))) {
    cfheader(statuscode=403);writeOutput("Atualize a página e confira os dados do pedido antes de confirmar.");abort;
}
token=csrfGenerateToken(tokenName);
service=new ads.gorunners.ZoneSales(api);
detailUrl="/ads/gorunners/?ref=" & encodeForURL(plan.reference);
fault=""; blocked=""; row={}; canGenerate=false;
try {
    row=service.preparedSale(plan);
    if (!structIsEmpty(row) && (len(row.checkout_url ?: "") || len(row.received_at ?: "") || (row.game_status ?: "")=="active"))
        location(url=detailUrl,addtoken=false,statuscode=303);
    blocked=service.preparedBlock(plan,row);
    if (isPost && !len(blocked)) {
        service.checkoutPrepared(plan,adsAccessActorId,trim(qPerfil.name[1] ?: ""),trim(qPerfil.email[1] ?: ""));
        location(url=detailUrl,addtoken=false,statuscode=303);
    }
    canGenerate=!len(blocked);
} catch (Zones.Input e) {cfheader(statuscode=422);fault=e.message;}
  catch (Zones.CheckoutUnavailable e) {cfheader(statuscode=503);fault=e.message;}
  catch (any e) {
    cfheader(statuscode=503);
    cflog(file="gorunners_zones",type="warning",text="Falha no pedido preparado do GoRunners (#e.type#).");
    fault="Não foi possível confirmar esta etapa. Atualize o pedido para consultar a situação antes de continuar.";
}
</cfscript>
<!doctype html><html lang="pt-BR">
<cfinclude template="../../includes/estrutura/head.cfm"/>
<body data-mdb-theme="dark" class="bg-dark-subtle">
<cfinclude template="../../includes/estrutura/header.cfm"/>
<main><div class="container-fluid px-3 px-md-4 pb-5">
    <header class="d-flex flex-wrap align-items-center justify-content-between gap-2 mb-3">
        <h1 class="h4 mb-0">Confirmar pedido de zona patrocinada</h1>
        <a class="btn btn-sm btn-outline-light" href="/administracao/gorunners/zonas.cfm">Zonas patrocinadas</a>
    </header>
    <cfoutput><section class="card p-3 p-md-4" style="max-width:48rem">
        <div class="d-flex align-items-center gap-3 mb-3">
            <img src="#encodeForHTMLAttribute(plan.logo)#" alt="Logo de #encodeForHTMLAttribute(plan.sponsor)#" width="72" height="72" style="object-fit:contain" referrerpolicy="no-referrer">
            <div><h2 class="h5 mb-1">#encodeForHTML(plan.sponsor)#</h2><span class="small text-muted">Conta #encodeForHTML(account.nome_conta[1])#</span></div>
        </div>
        <dl class="row mb-2">
            <dt class="col-sm-4">Hexágono H3</dt><dd class="col-sm-8"><code>#encodeForHTML(plan.hex)#</code></dd>
            <dt class="col-sm-4">Primeiro dia</dt><dd class="col-sm-8">#dateFormat(plan.start,"dd/mm/yyyy")#</dd>
            <dt class="col-sm-4">Primeiro dia fora da campanha</dt><dd class="col-sm-8">#dateFormat(plan.end,"dd/mm/yyyy")#</dd>
            <dt class="col-sm-4">Cobrança real</dt><dd class="col-sm-8"><strong>#encodeForHTML(lsCurrencyFormat(plan.amountCents/100,"local","pt_BR"))#</strong></dd>
        </dl>
        <cfif len(fault) OR len(blocked)>
            <p role="alert" class="alert alert-warning">#encodeForHTML(len(fault) ? fault : blocked)#</p>
            <div><cfif !structIsEmpty(row)><a class="btn btn-outline-light" href="#encodeForHTMLAttribute(detailUrl)#">Ver pedido</a></cfif>
                <cfif len(fault)><a class="btn btn-outline-light" href="/ads/gorunners/pedido-piloto.cfm">Atualizar pedido</a></cfif></div>
        <cfelseif canGenerate>
            <p>Ao confirmar, o Business reserva a área e registra o pedido no GoRunners com o nome e o e-mail do seu perfil. Você paga depois pelo link do Pagar.me.</p>
            <form method="post" action="/ads/gorunners/pedido-piloto.cfm">
                <input type="hidden" name="csrf" value="#encodeForHTMLAttribute(token)#">
                <button type="submit" class="btn btn-warning" name="op" value="gerar">Gerar link de #encodeForHTML(lsCurrencyFormat(plan.amountCents/100,"local","pt_BR"))#</button>
            </form>
        </cfif>
    </section></cfoutput>
</div></main>
<cfinclude template="../../includes/estrutura/footer.cfm"/>
</body></html>
