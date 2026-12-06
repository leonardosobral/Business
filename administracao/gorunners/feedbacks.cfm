<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfset VARIABLES.theme="dark"/>
<cfset VARIABLES.template="/administracao/gorunners/"/>
<cfset VARIABLES.goRunnersAdminTab="feedbacks"/>
<cfif NOT listFindNoCase("GET,HEAD",CGI.request_method)>
    <cfheader name="Allow" value="GET, HEAD"/><cfheader statuscode="405"/><cfabort/>
</cfif>
<cfinclude template="../../includes/backend/backend_login.cfm"/>
<cfinclude template="../../includes/backend/require_admin.cfm"/>
<cfinclude template="../../includes/backend/gorunners_admin_access.cfm"/>
<cfif NOT VARIABLES.goRunnersAdminAllowed>
    <cfheader statuscode="403"/><cfcontent reset="true" type="text/plain; charset=utf-8"/>A administração do GoRunners está disponível no contexto global do Business.<cfabort/>
</cfif>
<cfset feedbackSummary=new administracao.gorunners.FeedbackOperations(new ads.gorunners.CommerceClient()).load()/>
<!doctype html>
<html lang="pt-BR">
<cfinclude template="../../includes/estrutura/head.cfm"/>
<body data-mdb-theme="dark" class="bg-dark-subtle">
    <cfinclude template="../../includes/estrutura/header.cfm"/>
    <main style="margin-top: -55px;">
        <div class="business-page container-fluid px-3 px-md-4">
            <header class="business-page-header d-flex flex-wrap justify-content-between align-items-start gap-2 mb-3">
                <h1 class="business-page-title mb-0">Feedbacks do GoRunners</h1>
                <a class="btn btn-sm btn-outline-light" href="https://gorunners.roadrunners.run/admin/feedbacks"
                    target="_blank" rel="noopener noreferrer">Abrir triagem no GoRunners</a>
            </header>
            <cfoutput>
                <cfif feedbackSummary.status NEQ "ready">
                    <p class="alert alert-warning" role="alert">Não foi possível consultar os feedbacks do GoRunners.
                        <a class="alert-link" href="/administracao/gorunners/feedbacks.cfm">Tentar novamente</a></p>
                <cfelse>
                    <section class="business-panel mb-3" aria-labelledby="gr-feedbacks-overview">
                        <h2 class="h5" id="gr-feedbacks-overview">Feedbacks recebidos nos últimos 30 dias</h2>
                        <dl class="business-kpi-grid mb-0">
                            <div class="business-kpi"><dt class="business-label">Recebidos</dt>
                                <dd class="business-kpi-value mb-0">#lsNumberFormat(feedbackSummary.total,",0","pt_BR")#</dd></div>
                            <cfloop array="#feedbackSummary.states#" item="feedbackState">
                                <div class="business-kpi"><dt class="business-label">#encodeForHTML(feedbackState.label)#</dt>
                                    <dd class="business-kpi-value mb-0">#lsNumberFormat(feedbackState.count,",0","pt_BR")#</dd></div>
                            </cfloop>
                        </dl>
                    </section>
                    <section class="business-panel mb-3" aria-labelledby="gr-feedbacks-types">
                        <h2 class="h5" id="gr-feedbacks-types">Situação atual por tipo</h2>
                        <div class="table-responsive" role="region" aria-labelledby="gr-feedbacks-types" tabindex="0">
                            <table class="table table-sm business-table mb-0">
                                <thead><tr><th scope="col">Tipo</th><th scope="col" class="text-end">Total</th>
                                    <cfloop array="#feedbackSummary.states#" item="feedbackState"><th scope="col" class="text-end">#encodeForHTML(feedbackState.label)#</th></cfloop>
                                </tr></thead>
                                <tbody><cfloop array="#feedbackSummary.types#" item="feedbackType"><tr>
                                    <th scope="row">#encodeForHTML(feedbackType.type)#</th>
                                    <td class="text-end">#lsNumberFormat(feedbackType.total,",0","pt_BR")#</td>
                                    <cfloop array="#feedbackType.counts#" item="feedbackCount">
                                        <td class="text-end">#lsNumberFormat(feedbackCount,",0","pt_BR")#</td>
                                    </cfloop>
                                </tr></cfloop></tbody>
                            </table>
                        </div>
                    </section>
                    <section class="business-panel mb-3" aria-labelledby="gr-feedbacks-daily">
                        <h2 class="h5" id="gr-feedbacks-daily">Recebidos por dia no horário de Brasília</h2>
                        <cfset feedbackChart={"type":"bar","labels":[],"datasets":[{"label":"Recebidos","data":[]}]}/>
                        <cfloop array="#feedbackSummary.daily#" item="feedbackDay">
                            <cfset arrayAppend(feedbackChart.labels,feedbackDay.label)/>
                            <cfset arrayAppend(feedbackChart.datasets[1].data,feedbackDay.count)/>
                        </cfloop>
                        <div class="mb-2"><canvas hidden aria-hidden="true"
                            data-gorunners-chart="#encodeForHTMLAttribute(serializeJSON(feedbackChart))#"></canvas></div>
                        <details open>
                            <summary>Valores diários</summary>
                            <div class="table-responsive mt-2" role="region" aria-label="Feedbacks por dia" tabindex="0">
                                <table class="table table-sm business-table mb-0">
                                    <thead><tr><th scope="col">Dia</th><th scope="col" class="text-end">Recebidos</th></tr></thead>
                                    <tbody><cfloop array="#feedbackSummary.daily#" item="feedbackDay"><tr>
                                        <th scope="row"><time datetime="#encodeForHTMLAttribute(feedbackDay.day)#">#encodeForHTML(feedbackDay.label)#</time></th>
                                        <td class="text-end">#lsNumberFormat(feedbackDay.count,",0","pt_BR")#</td>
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
