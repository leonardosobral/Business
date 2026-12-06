<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfset VARIABLES.theme="dark"/>
<cfset VARIABLES.template="/administracao/gorunners/"/>
<cfset VARIABLES.goRunnersAdminTab="run-points"/>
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
rpPath = "/administracao/gorunners/run-points.cfm";
rpPeriodParam = url.dias ?: "";
rpPeriodQuery = isSimpleValue(rpPeriodParam) && listFind("14,30,90", rpPeriodParam) ? "dias=" & rpPeriodParam : "";
rpOverviewUrl = rpPath & (len(rpPeriodQuery) ? "?" & rpPeriodQuery : "");
rpSettingsUrl = rpPath & "?aba=parametros" & (len(rpPeriodQuery) ? "&" & rpPeriodQuery : "");
rpSettingsSelected = isSimpleValue(url.aba ?: "") && compare(url.aba ?: "", "parametros") EQ 0;
rpClient = new ads.gorunners.CommerceClient();
if (rpSettingsSelected) {
    rpSettings = new administracao.gorunners.RunPointsSettings(rpClient).load();
    if (rpSettings.status NEQ "ready") cfheader(statuscode=503);
} else {
    runPoints = new administracao.gorunners.RunPointsAdmin(rpClient).load(rpPeriodParam);
}
</cfscript>
<!doctype html>
<html lang="pt-BR">
<cfinclude template="../../includes/estrutura/head.cfm"/>
<body data-mdb-theme="dark" class="bg-dark-subtle">
    <cfinclude template="../../includes/estrutura/header.cfm"/>
    <main style="margin-top: -55px;">
        <div class="business-page container-fluid px-3 px-md-4">
            <header class="business-page-header d-flex flex-wrap justify-content-between align-items-start gap-2 mb-3">
                <h1 class="business-page-title mb-0">Economia Run Points</h1>
                <cfoutput><a class="btn btn-sm btn-outline-light" href="https://gorunners.roadrunners.run/admin/rp<cfif rpSettingsSelected>?view=params</cfif>"
                    target="_blank" rel="noopener noreferrer">Abrir Run Points no GoRunners</a></cfoutput>
            </header>
            <cfoutput><nav class="nav business-tabs mb-3" aria-label="Economia Run Points">
                <a class="nav-link<cfif NOT rpSettingsSelected> active</cfif>" href="#encodeForHTMLAttribute(rpOverviewUrl)#"
                    <cfif NOT rpSettingsSelected>aria-current="page"</cfif>>Visão geral</a>
                <a class="nav-link<cfif rpSettingsSelected> active</cfif>" href="#encodeForHTMLAttribute(rpSettingsUrl)#"
                    <cfif rpSettingsSelected>aria-current="page"</cfif>>Parâmetros</a>
            </nav></cfoutput>
            <cfif rpSettingsSelected>
                <cfinclude template="_run-points-settings.cfm"/>
            <cfelse>
            <cfoutput>
                <cfif runPoints.status NEQ "ready">
                    <p class="alert alert-warning" role="alert">Não foi possível consultar a economia do GoRunners.
                        <a class="alert-link" href="#rpPath#?dias=#runPoints.days#">Tentar novamente</a></p>
                <cfelse>
                    <dl class="business-kpi-grid mb-3">
                        <cfloop array="#runPoints.metrics#" item="rpMetric">
                            <div class="business-kpi">
                                <dt class="business-label">#encodeForHTML(rpMetric.label)#</dt>
                                <dd class="business-kpi-value mb-0">#lsNumberFormat(rpMetric.value, (rpMetric.decimal ?: false) ? ",0.0" : ",0", "pt_BR")#</dd>
                            </div>
                        </cfloop>
                    </dl>
                    <section class="business-panel mb-3" aria-labelledby="rp-daily-title">
                        <div class="d-flex flex-wrap align-items-start justify-content-between gap-2 mb-2">
                            <h2 class="h5 mb-0" id="rp-daily-title">Emissão e gasto de RP por dia</h2>
                            <nav class="d-flex flex-wrap gap-2" aria-label="Período da economia de Run Points">
                                <cfloop list="14,30,90" index="rpPeriod">
                                    <a class="btn btn-sm <cfif runPoints.days EQ rpPeriod>btn-warning<cfelse>btn-outline-light</cfif>"
                                        href="#rpPath#?dias=#rpPeriod#"<cfif runPoints.days EQ rpPeriod> aria-current="page"</cfif>>#rpPeriod# dias</a>
                                </cfloop>
                            </nav>
                        </div>
                        <p class="small text-muted mb-2">#lsNumberFormat(runPoints.earned, ",0", "pt_BR")# RP emitidos ·
                            #lsNumberFormat(runPoints.spent, ",0", "pt_BR")# RP gastos ·
                            saldo do período #lsNumberFormat(runPoints.earned-runPoints.spent, ",0", "pt_BR")# RP</p>
                        <cfset rpLabels=[]/>
                        <cfset rpEarned=[]/>
                        <cfset rpSpent=[]/>
                        <cfloop array="#runPoints.daily#" item="rpDay">
                            <cfset arrayAppend(rpLabels, rpDay.label)/>
                            <cfset arrayAppend(rpEarned, rpDay.earned)/>
                            <cfset arrayAppend(rpSpent, -rpDay.spent)/>
                        </cfloop>
                        <cfset rpChart={"type":"bar","labels":rpLabels,"datasets":[
                            {"label":"RP emitidos","data":rpEarned},{"label":"RP gastos","data":rpSpent}
                        ]}/>
                        <div class="position-relative">
                            <canvas hidden role="img" aria-label="Run Points emitidos acima de zero e gastos abaixo de zero. Os valores estão na tabela abaixo."
                                data-gorunners-chart="#encodeForHTMLAttribute(serializeJSON(rpChart))#"></canvas>
                        </div>
                        <details class="mt-2" open>
                            <summary>Valores diários no horário de São Paulo</summary>
                            <div class="table-responsive mt-2" role="region" aria-label="Movimentos diários de Run Points" tabindex="0">
                                <table class="table table-sm business-table mb-0">
                                    <thead><tr><th scope="col">Dia</th><th scope="col" class="text-end">Emitidos</th>
                                        <th scope="col" class="text-end">Gastos</th><th scope="col" class="text-end">Usuários</th></tr></thead>
                                    <tbody><cfloop array="#runPoints.daily#" item="rpDay"><tr>
                                        <th scope="row"><time datetime="#encodeForHTMLAttribute(rpDay.date)#">#encodeForHTML(rpDay.label)#</time></th>
                                        <td class="text-end">#lsNumberFormat(rpDay.earned, ",0", "pt_BR")#</td>
                                        <td class="text-end">#lsNumberFormat(rpDay.spent, ",0", "pt_BR")#</td>
                                        <td class="text-end">#lsNumberFormat(rpDay.users, ",0", "pt_BR")#</td>
                                    </tr></cfloop></tbody>
                                </table>
                            </div>
                        </details>
                    </section>
                    <section class="business-panel mb-3" aria-labelledby="rp-reasons-title">
                        <h2 class="h5" id="rp-reasons-title">Movimentos por motivo · últimos 7 dias</h2>
                        <cfif NOT arrayLen(runPoints.reasons)>
                            <p class="small text-muted mb-0">Nenhum movimento no período.</p>
                        <cfelse>
                            <div class="table-responsive" role="region" aria-labelledby="rp-reasons-title" tabindex="0">
                                <table class="table table-sm business-table mb-0">
                                    <thead><tr><th scope="col">Motivo</th><th scope="col" class="text-end">Saldo em RP</th>
                                        <th scope="col" class="text-end">Movimentos</th><th scope="col" class="text-end">Usuários</th></tr></thead>
                                    <tbody><cfloop array="#runPoints.reasons#" item="rpReason"><tr>
                                        <th scope="row">#encodeForHTML(rpReason.label)#</th>
                                        <td class="text-end">#lsNumberFormat(rpReason.total, ",0", "pt_BR")#</td>
                                        <td class="text-end">#lsNumberFormat(rpReason.entries, ",0", "pt_BR")#</td>
                                        <td class="text-end">#lsNumberFormat(rpReason.users, ",0", "pt_BR")#</td>
                                    </tr></cfloop></tbody>
                                </table>
                            </div>
                        </cfif>
                    </section>
                    <section class="business-panel mb-3" aria-labelledby="rp-shop-title">
                        <h2 class="h5" id="rp-shop-title">Catálogo da loja</h2>
                        <cfif NOT arrayLen(runPoints.items)>
                            <p class="small text-muted mb-0">Nenhum item no catálogo.</p>
                        <cfelse>
                            <div class="table-responsive" role="region" aria-labelledby="rp-shop-title" tabindex="0">
                                <table class="table table-sm business-table align-middle mb-0">
                                    <thead><tr><th scope="col">Item</th><th scope="col">Tipo</th><th scope="col">Plano</th>
                                        <th scope="col">Situação</th><th scope="col" class="text-end">Preço (RP)</th>
                                        <th scope="col" class="text-end">Proprietários</th></tr></thead>
                                    <tbody><cfloop array="#runPoints.items#" item="rpItem"><tr>
                                        <th scope="row">#encodeForHTML(rpItem.name)# <small class="d-block text-muted">#encodeForHTML(rpItem.code)#</small></th>
                                        <td>#encodeForHTML(rpItem.kind)#</td><td>#rpItem.requiresPlan ? "GO+" : "Qualquer plano"#</td>
                                        <td>#rpItem.active ? "Ativo" : "Inativo"#</td>
                                        <td class="text-end">#lsNumberFormat(rpItem.price, ",0", "pt_BR")#</td>
                                        <td class="text-end">#lsNumberFormat(rpItem.owners, ",0", "pt_BR")#</td>
                                    </tr></cfloop></tbody>
                                </table>
                            </div>
                        </cfif>
                    </section>
                </cfif>
            </cfoutput>
            </cfif>
        </div>
    </main>
    <cfinclude template="../../includes/estrutura/footer.cfm"/>
    <cfif NOT rpSettingsSelected><script type="module" src="/assets/js/gorunners-charts.js?v=1"></script></cfif>
</body>
</html>
