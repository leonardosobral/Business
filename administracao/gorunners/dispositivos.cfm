<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfset VARIABLES.theme = "dark"/>
<cfset VARIABLES.template = "/administracao/gorunners/"/>
<cfset VARIABLES.goRunnersAdminTab = "dispositivos"/>
<cfif NOT listFindNoCase("GET,HEAD", CGI.request_method)>
    <cfheader name="Allow" value="GET, HEAD"/><cfheader statuscode="405"/><cfabort/>
</cfif>
<cfinclude template="../../includes/backend/backend_login.cfm"/>
<cfinclude template="../../includes/backend/require_admin.cfm"/>
<cfinclude template="../../includes/backend/gorunners_admin_access.cfm"/>
<cfif NOT VARIABLES.goRunnersAdminAllowed>
    <cfheader statuscode="403"/><cfcontent reset="true" type="text/plain; charset=utf-8"/>Os indicadores de acesso do GoRunners estão disponíveis no contexto global do Business.<cfabort/>
</cfif>
<cfscript>
deviceMetric = isSimpleValue(url.indicador ?: "") && compare(url.indicador ?: "", "acessos") EQ 0 ? "logins" : "users";
deviceMetricLabel = deviceMetric EQ "logins" ? "Acessos" : "Usuários";
try {
    deviceReport = new administracao.gorunners.DeviceAnalytics(new ads.gorunners.CommerceClient()).load(url.dias ?: "");
} catch (any unavailable) {
    deviceReport = {status="unavailable", days=30};
}
</cfscript>
<!doctype html>
<html lang="pt-BR">
<cfinclude template="../../includes/estrutura/head.cfm"/>
<body data-mdb-theme="dark" class="bg-dark-subtle">
    <cfinclude template="../../includes/estrutura/header.cfm"/>
    <main style="margin-top: -55px;">
        <div class="container-fluid px-3 px-md-4 business-page">
            <header class="business-page-header d-flex flex-wrap align-items-start justify-content-between gap-2 mb-3">
                <h1 class="business-page-title mb-0">Acessos e dispositivos</h1>
                <a class="btn btn-outline-light btn-sm" href="https://gorunners.roadrunners.run/admin/analytics" target="_blank" rel="noopener noreferrer">Abrir no GoRunners</a>
            </header>
            <cfoutput>
            <form class="business-panel p-3 mb-3 d-flex flex-wrap align-items-end gap-3" method="get" action="/administracao/gorunners/dispositivos.cfm">
                <div>
                    <label for="gr-devices-period" class="form-label mb-1">Período</label>
                    <select id="gr-devices-period" name="dias" class="form-select">
                        <cfloop array="#[7,30,90,365]#" item="devicePeriod">
                            <option value="#devicePeriod#"<cfif deviceReport.days EQ devicePeriod> selected</cfif>>#devicePeriod# dias</option>
                        </cfloop>
                    </select>
                </div>
                <div>
                    <label for="gr-devices-metric" class="form-label mb-1">Indicador nas tabelas</label>
                    <select id="gr-devices-metric" name="indicador" class="form-select">
                        <option value="usuarios"<cfif deviceMetric EQ "users"> selected</cfif>>Usuários únicos</option>
                        <option value="acessos"<cfif deviceMetric EQ "logins"> selected</cfif>>Acessos</option>
                    </select>
                </div>
                <button class="btn btn-warning btn-sm mb-1" type="submit">Aplicar</button>
            </form>
            <cfif deviceReport.status EQ "ready">
                <section class="mb-3" aria-labelledby="gr-device-summary">
                    <h2 id="gr-device-summary" class="h5">Acessos registrados</h2>
                    <dl class="business-kpi-grid mb-0">
                        <div class="business-kpi"><dt class="business-label">Acessos</dt><dd class="business-kpi-value mb-0">#lsNumberFormat(deviceReport.logins,",0","pt_BR")#</dd></div>
                        <div class="business-kpi"><dt class="business-label">Usuários únicos</dt><dd class="business-kpi-value mb-0">#lsNumberFormat(deviceReport.users,",0","pt_BR")#</dd></div>
                    </dl>
                </section>
                <cfif NOT structIsEmpty(deviceReport.nativeApps)>
                    <section class="business-panel p-3 mb-3" aria-labelledby="gr-device-apps">
                        <h2 id="gr-device-apps" class="h5">Aplicativos nativos</h2>
                        <dl class="business-kpi-grid mb-0">
                            <div class="business-kpi"><dt class="business-label">Usuários ativos no app</dt><dd class="business-kpi-value mb-0">#lsNumberFormat(deviceReport.nativeApps.users,",0","pt_BR")#</dd></div>
                            <cfloop array="#deviceReport.nativeApps.platforms#" item="devicePlatform">
                                <div class="business-kpi"><dt class="business-label">#devicePlatform.label#</dt>
                                    <dd class="business-kpi-value mb-1">#lsNumberFormat(devicePlatform.users,",0","pt_BR")#</dd>
                                    <cfif len(devicePlatform.lastSeen)><dd class="small text-muted mb-0">Última atividade em #encodeForHTML(devicePlatform.lastSeen)# (Brasília)</dd></cfif>
                                </div>
                            </cfloop>
                        </dl>
                    </section>
                </cfif>
                <div class="row g-3">
                    <cfloop array="#deviceReport.groups#" index="deviceGroupIndex" item="deviceGroup">
                        <section class="col-12 col-lg-4" aria-labelledby="gr-device-group-#deviceGroupIndex#"><div class="business-panel p-3 h-100">
                            <h2 id="gr-device-group-#deviceGroupIndex#" class="h5">#deviceGroup.title#</h2>
                            <cfif arrayLen(deviceGroup.rows)>
                                <cfset deviceLabels=[]/>
                                <cfset deviceCounts=[]/>
                                <cfloop array="#deviceGroup.rows#" item="deviceRow">
                                    <cfset arrayAppend(deviceLabels,deviceRow.label)/><cfset arrayAppend(deviceCounts,deviceRow[deviceMetric])/>
                                </cfloop>
                                <cfset deviceChart={"type":"bar","indexAxis":"y","labels":deviceLabels,"datasets":[{"label":deviceMetricLabel,"data":deviceCounts}]}/>
                                <div class="mb-2"><canvas hidden aria-hidden="true" data-gorunners-chart="#encodeForHTMLAttribute(serializeJSON(deviceChart))#"></canvas></div>
                                <div class="table-responsive"><table class="table business-table table-sm mb-0">
                                    <thead><tr><th scope="col">Categoria</th><th scope="col" class="text-end">#deviceMetricLabel#</th></tr></thead>
                                    <tbody><cfloop array="#deviceGroup.rows#" item="deviceRow">
                                        <tr><th scope="row">#encodeForHTML(deviceRow.label)#</th>
                                            <td class="text-end">#lsNumberFormat(deviceRow[deviceMetric],",0","pt_BR")#</td></tr>
                                    </cfloop></tbody>
                                </table></div>
                            <cfelse><p class="text-muted small mb-0">Sem dados no período.</p></cfif>
                        </div></section>
                    </cfloop>
                </div>
                <script type="module" src="/assets/js/gorunners-charts.js?v=1"></script>
            <cfelse>
                <p class="alert alert-warning" role="alert">Não foi possível consultar os indicadores de acesso do GoRunners.</p>
            </cfif>
            </cfoutput>
        </div>
    </main>
    <cfinclude template="../../includes/estrutura/footer.cfm"/>
</body>
</html>
