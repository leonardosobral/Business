<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfset VARIABLES.theme="dark"/>
<cfset VARIABLES.template="/administracao/gorunners/"/>
<cfset VARIABLES.goRunnersAdminTab="zonas"/>
<cfif NOT listFindNoCase("GET,HEAD",CGI.request_method)>
    <cfheader name="Allow" value="GET, HEAD"/><cfheader statuscode="405"/><cfabort/>
</cfif>
<cfinclude template="../../includes/backend/backend_login.cfm"/>
<cfinclude template="../../includes/backend/require_admin.cfm"/>
<cfinclude template="../../includes/backend/gorunners_admin_access.cfm"/>
<cfif NOT VARIABLES.goRunnersAdminAllowed>
    <cfheader statuscode="403"/><cfcontent reset="true" type="text/plain; charset=utf-8"/>A administração do GoRunners está disponível no contexto global do Business.<cfabort/>
</cfif>
<cfscript>
api=new ads.gorunners.CommerceClient();
workspaceId=0;
allAccounts=true;
zoneGameMapAuthorized=isSimpleValue(url.origem ?: "") && (url.origem ?: "")=="jogo";
canStart=false;
zoneManagementPath="/administracao/gorunners/zonas.cfm";
zoneManagementAuthorized=true;
</cfscript>
<cfinclude template="../../ads/gorunners/gestao_workspace.cfm"/>
