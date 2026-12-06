<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false"/>
<cfheader name="Cache-Control" value="private, no-store"/>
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
<cfscript>
csvReport = new administracao.gorunners.CommerceReports(new ads.gorunners.CommerceClient())
    .orderCsv(url.pedido ?: "", url.inicio ?: "", url.fim ?: "");
if (csvReport.status EQ "ready") {
    cfheader(name="Content-Disposition", value='attachment; filename="gorunners-pedido-' & csvReport.query.target & '.csv"');
    cfheader(name="X-Content-Type-Options", value="nosniff");
    cfcontent(reset=true, type="text/csv; charset=utf-8", variable=charsetDecode(csvReport.csv, "UTF-8"));
    abort;
}
cfcontent(reset=true, type="text/plain; charset=utf-8");
if (csvReport.status EQ "invalid" || csvReport.status EQ "idle") {
    cfheader(statuscode=400);
    writeOutput("Confira o ID do pedido e as datas do relatório.");
} else if (csvReport.status EQ "not_found") {
    cfheader(statuscode=404);
    writeOutput("Relatório do pedido indisponível.");
} else if (csvReport.status EQ "unconfigured") {
    cfheader(statuscode=503);
    writeOutput("A integração do GoRunners precisa da permissão de leitura de relatórios.");
} else {
    cfheader(statuscode=502);
    writeOutput("Não foi possível carregar o CSV do pedido. Tente novamente.");
}
</cfscript>
