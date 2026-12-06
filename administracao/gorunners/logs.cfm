<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfset VARIABLES.theme="dark"/>
<cfset VARIABLES.template="/administracao/gorunners/"/>
<cfset VARIABLES.goRunnersAdminTab="logs"/>
<cfif NOT listFindNoCase("GET,HEAD",CGI.request_method)>
    <cfheader name="Allow" value="GET, HEAD"/><cfheader statuscode="405"/><cfabort/>
</cfif>
<cfinclude template="../../includes/backend/backend_login.cfm"/>
<cfinclude template="../../includes/backend/require_admin.cfm"/>
<cfinclude template="../../includes/backend/gorunners_admin_access.cfm"/>
<cfif NOT VARIABLES.goRunnersAdminAllowed>
    <cfheader statuscode="403"/><cfcontent reset="true" type="text/plain; charset=utf-8"/>A administração do GoRunners está disponível no contexto global do Business.<cfabort/>
</cfif>
<cfset logSummary=new administracao.gorunners.SystemLogs(new ads.gorunners.CommerceClient()).load()/>
<!doctype html>
<html lang="pt-BR">
<cfinclude template="../../includes/estrutura/head.cfm"/>
<body data-mdb-theme="dark" class="bg-dark-subtle">
    <cfinclude template="../../includes/estrutura/header.cfm"/>
    <main style="margin-top: -55px;">
        <div class="business-page container-fluid px-3 px-md-4">
            <header class="business-page-header d-flex flex-wrap justify-content-between align-items-start gap-2 mb-3">
                <h1 class="business-page-title mb-0">Logs operacionais</h1>
                <a class="btn btn-sm btn-outline-light" href="https://gorunners.roadrunners.run/admin/logs"
                    target="_blank" rel="noopener noreferrer">Abrir logs no GoRunners</a>
            </header>
            <cfoutput>
                <cfif logSummary.status NEQ "ready">
                    <p class="alert alert-warning" role="alert">Não foi possível consultar os logs operacionais do GoRunners.
                        <a class="alert-link" href="/administracao/gorunners/logs.cfm">Tentar novamente</a></p>
                <cfelse>
                    <section class="business-panel mb-3" aria-labelledby="gr-logs-overview">
                        <h2 class="h5" id="gr-logs-overview">Eventos registrados nos últimos 30 dias</h2>
                        <dl class="business-kpi-grid mb-0">
                            <div class="business-kpi"><dt class="business-label">Total</dt>
                                <dd class="business-kpi-value mb-0">#lsNumberFormat(logSummary.total,",0","pt_BR")#</dd></div>
                            <cfloop array="#logSummary.categories#" item="logCategory">
                                <div class="business-kpi"><dt class="business-label">#encodeForHTML(logCategory.label)#</dt>
                                    <dd class="business-kpi-value mb-0">#lsNumberFormat(logCategory.events,",0","pt_BR")#</dd></div>
                            </cfloop>
                        </dl>
                    </section>
                    <section class="business-panel mb-3" aria-labelledby="gr-logs-daily">
                        <h2 class="h5" id="gr-logs-daily">Eventos por dia no horário de Brasília</h2>
                        <cfset logChart={"type":"bar","labels":[],"datasets":[{"label":"Eventos registrados","data":[]}]}/>
                        <cfloop array="#logSummary.daily#" item="logDay">
                            <cfset arrayAppend(logChart.labels,logDay.label)/>
                            <cfset arrayAppend(logChart.datasets[1].data,logDay.events)/>
                        </cfloop>
                        <div class="mb-2"><canvas hidden aria-hidden="true"
                            data-gorunners-chart="#encodeForHTMLAttribute(serializeJSON(logChart))#"></canvas></div>
                        <details open>
                            <summary>Valores diários</summary>
                            <div class="table-responsive mt-2" role="region" aria-label="Eventos por dia" tabindex="0">
                                <table class="table table-sm business-table mb-0">
                                    <thead><tr><th scope="col">Dia</th><th scope="col" class="text-end">Eventos</th></tr></thead>
                                    <tbody><cfloop array="#logSummary.daily#" item="logDay"><tr>
                                        <th scope="row"><time datetime="#encodeForHTMLAttribute(logDay.day)#">#encodeForHTML(logDay.label)#</time></th>
                                        <td class="text-end">#lsNumberFormat(logDay.events,",0","pt_BR")#</td>
                                    </tr></cfloop></tbody>
                                </table>
                            </div>
                        </details>
                    </section>
                </cfif>
            </cfoutput>
        </div>
    </main>
    <cfinclude template="../../includes/estrutura/footer.cfm"/>
    <script type="module" src="/assets/js/gorunners-charts.js?v=1"></script>
</body>
</html>
