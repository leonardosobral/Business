<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfset VARIABLES.theme = "dark"/>
<cfset VARIABLES.template = "/administracao/gorunners/"/>
<cfif NOT listFindNoCase("GET,HEAD", CGI.request_method)>
    <cfheader name="Allow" value="GET, HEAD"/><cfheader statuscode="405"/><cfabort/>
</cfif>
<cfinclude template="../../includes/backend/backend_login.cfm"/>
<cfinclude template="../../includes/backend/require_admin.cfm"/>
<cfinclude template="../../includes/backend/gorunners_admin_access.cfm"/>
<cfif NOT VARIABLES.goRunnersAdminAllowed>
    <cfheader statuscode="403"/><cfcontent reset="true" type="text/plain; charset=utf-8"/>A administração do GoRunners está disponível no contexto global do Business.<cfabort/>
</cfif>
<cfset REQUEST.goRunnersAudiencePage = true/>
<cfset audienceTab = isSimpleValue(URL.aba ?: "") ? lCase(trim(URL.aba ?: "")) : ""/>
<cfif NOT listFind("resumo,perfil,historico,pedidos,relatorio-pedido,relatorio-patrocinador", audienceTab)>
    <cfset audienceTab = "geral"/>
    <cftry>
        <cfset adminDashboard = new administracao.gorunners.AdminDashboard(new ads.gorunners.CommerceClient()).load()/>
        <cfcatch type="any"><cfset adminDashboard = {status="unavailable"}/></cfcatch>
    </cftry>
    <cfif adminDashboard.status NEQ "ready"><cfset overview = new administracao.gorunners.GameOverview().load()/></cfif>
<cfelseif audienceTab EQ "pedidos">
    <cftry>
        <cfset ordersPage = new administracao.gorunners.CommerceOrders(new ads.gorunners.CommerceClient()).load(URL.pagina ?: "", URL.situacao ?: "", URL.produto ?: "")/>
        <cfcatch type="any"><cfset ordersPage = {state="unavailable", page=1, statusFilter="", productFilter=""}/></cfcatch>
    </cftry>
<cfelseif listFind("relatorio-pedido,relatorio-patrocinador", audienceTab)>
    <cftry>
        <cfset reportsService = new administracao.gorunners.CommerceReports(new ads.gorunners.CommerceClient())/>
        <cfif audienceTab EQ "relatorio-pedido">
            <cfset commerceReport = reportsService.order(URL.pedido ?: "", URL.inicio ?: "", URL.fim ?: "")/>
        <cfelse>
            <cfset commerceReport = reportsService.sponsor(URL.patrocinador ?: "", URL.inicio ?: "", URL.fim ?: "")/>
        </cfif>
        <cfcatch type="any"><cfset commerceReport = {status="unavailable", query={target="", from="", to=""}, validation=""}/></cfcatch>
    </cftry>
<cfelse>
    <cftry>
        <cfset report = new administracao.gorunners.AudienceReport(new ads.gorunners.CommerceClient()).load()/>
        <cfcatch type="any"><cfset report = {status="unavailable"}/></cfcatch>
    </cftry>
</cfif>
<!doctype html>
<html lang="pt-BR">
<cfinclude template="../../includes/estrutura/head.cfm"/>
<body data-mdb-theme="dark" class="bg-dark-subtle">
    <cfinclude template="../../includes/estrutura/header.cfm"/>
    <main style="margin-top: -55px;">
        <div class="container-fluid px-3 px-md-4">
            <cfinclude template="home.cfm"/>
        </div>
    </main>
    <cfinclude template="../../includes/estrutura/footer.cfm"/>
    <cfif listFind("perfil,historico", audienceTab) AND report.status EQ "ready">
        <script type="module" src="/assets/js/gorunners-charts.js?v=1"></script>
    </cfif>
</body>
</html>
