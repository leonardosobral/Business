<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfset VARIABLES.theme="dark"/>
<cfset VARIABLES.template="/ads/gorunners/"/>
<cfif NOT listFindNoCase("GET,HEAD",CGI.request_method)>
    <cfheader name="Allow" value="GET, HEAD"/><cfheader statuscode="405"/><cfabort/>
</cfif>
<cfinclude template="../../includes/backend/backend_login.cfm"/>
<cfinclude template="../includes/access.cfm"/>
<cfinclude template="../../includes/backend/gorunners_admin_access.cfm"/>
<cfscript>
gameTabRequested=isSimpleValue(url.origem ?: "") && (url.origem ?: "")=="jogo";
if (goRunnersAdminAllowed && !adsAccessHasAccount) {
    legacyTarget="/administracao/gorunners/zonas.cfm";
    legacyQuery=[];
    if (gameTabRequested) arrayAppend(legacyQuery,"origem=jogo");
    for (legacyField in ["busca","situacao","pagina"]) {
        if (isSimpleValue(url[legacyField] ?: "") && len(url[legacyField] ?: ""))
            arrayAppend(legacyQuery,legacyField & "=" & encodeForURL(left(url[legacyField],100)));
    }
    if (arrayLen(legacyQuery)) legacyTarget &= "?" & arrayToList(legacyQuery,"&");
    location(url=legacyTarget,addtoken=false,statuscode=302);
}
api=new ads.gorunners.CommerceClient();
workspaceId=adsAccessAccountId;
if (!adsAccessHasAccount || workspaceId<=0 || !adsAccessHasActor || !adsAccessCanViewZones || !adsAccessCanViewPayments
    || adsAccessDelegated || (businessAccountSimulationActive ?: false) || structKeyExists(session,"businessSupportSession")
    || !listFindNoCase(adsAccessPaymentRoles,adsAccessRole)
    || api.workspaceAccountId(workspaceId,false,adsAccessRole)!=workspaceId) {
    cfheader(statuscode=403); writeOutput("Selecione uma conta autorizada a gerenciar zonas patrocinadas."); abort;
}
if (gameTabRequested) {
    cfheader(statuscode=403); writeOutput("A visão global está disponível na administração do GoRunners."); abort;
}
allAccounts=false;
zoneGameMapAuthorized=false;
canStart=adsAccessCanPurchaseCredit;
zoneManagementPath="/ads/gorunners/gestao.cfm";
zoneManagementAuthorized=true;
</cfscript>
<cfinclude template="gestao_workspace.cfm"/>
