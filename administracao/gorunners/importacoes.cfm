<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfset VARIABLES.theme = "dark"/>
<cfset VARIABLES.template = "/administracao/gorunners/"/>
<cfset VARIABLES.goRunnersAdminTab = "importacoes"/>
<cfif NOT listFindNoCase("GET,HEAD", CGI.request_method)>
    <cfheader name="Allow" value="GET, HEAD"/><cfheader statuscode="405"/><cfabort/>
</cfif>
<cfinclude template="../../includes/backend/backend_login.cfm"/>
<cfinclude template="../../includes/backend/require_admin.cfm"/>
<cfinclude template="../../includes/backend/gorunners_admin_access.cfm"/>
<cfif NOT VARIABLES.goRunnersAdminAllowed>
    <cfheader statuscode="403"/><cfcontent reset="true" type="text/plain; charset=utf-8"/>A saúde das importações do GoRunners está disponível no contexto global do Business.<cfabort/>
</cfif>
<cftry>
    <cfset importHealth=new administracao.gorunners.ImportHealth(new ads.gorunners.CommerceClient()).load()/>
    <cfcatch type="any"><cfset importHealth={status="unavailable"}/></cfcatch>
</cftry>
<!doctype html>
<html lang="pt-BR">
<cfinclude template="../../includes/estrutura/head.cfm"/>
<body data-mdb-theme="dark" class="bg-dark-subtle">
    <cfinclude template="../../includes/estrutura/header.cfm"/>
    <main style="margin-top: -55px;">
        <div class="container-fluid px-3 px-md-4 business-page">
            <header class="business-page-header d-flex flex-wrap align-items-start justify-content-between gap-2 mb-3">
                <h1 class="business-page-title mb-0">Saúde das importações</h1>
                <div class="business-page-actions">
                    <a class="btn btn-outline-light btn-sm" href="/administracao/gorunners/importacoes.cfm">Atualizar</a>
                    <a class="btn btn-outline-light btn-sm" href="https://gorunners.roadrunners.run/admin/importacoes" target="_blank" rel="noopener noreferrer">Abrir no GoRunners</a>
                </div>
            </header>
            <cfif importHealth.status NEQ "ready">
                <p class="alert alert-warning" role="alert">Não foi possível consultar a saúde das importações do GoRunners.</p>
            <cfelse>
                <cfoutput>
                <p class="small text-muted">Leitura de #encodeForHTML(importHealth.generatedAt)# (Brasília).</p>
                <section class="mb-3" aria-labelledby="gr-import-summary">
                    <h2 id="gr-import-summary" class="h5">Fila e corridas sem vínculo</h2>
                    <dl class="business-kpi-grid mb-0">
                        <div class="business-kpi"><dt class="business-label">Sem vínculo em #importHealth.orphans.lookback_days# dias</dt>
                            <dd class="business-kpi-value mb-1">#lsNumberFormat(importHealth.orphans.total,",0","pt_BR")#</dd>
                            <dd class="small text-muted mb-0">#lsNumberFormat(importHealth.orphans.with_gps,",0","pt_BR")# com GPS · #lsNumberFormat(importHealth.orphans.users,",0","pt_BR")# atletas</dd></div>
                        <div class="business-kpi"><dt class="business-label">Na fila</dt><dd class="business-kpi-value mb-1">#lsNumberFormat(importHealth.queue.pending,",0","pt_BR")#</dd>
                            <cfif len(importHealth.oldestPending)><dd class="small text-muted mb-0">Mais antiga #encodeForHTML(importHealth.oldestPending)#</dd></cfif></div>
                        <div class="business-kpi"><dt class="business-label">Em processamento</dt><dd class="business-kpi-value mb-0">#lsNumberFormat(importHealth.queue.processing,",0","pt_BR")#</dd></div>
                        <div class="business-kpi"><dt class="business-label">Falhas na fila em 30 dias</dt><dd class="business-kpi-value mb-0">#lsNumberFormat(importHealth.queue.failed_30d,",0","pt_BR")#</dd></div>
                        <div class="business-kpi"><dt class="business-label">Atraso mediano em 7 dias</dt><dd class="business-kpi-value mb-1">#encodeForHTML(importHealth.lag.p50 ?: "—")#</dd>
                            <dd class="small text-muted mb-0">p95 #encodeForHTML(importHealth.lag.p95 ?: "—")# · #lsNumberFormat(importHealth.lag.n,",0","pt_BR")# corridas</dd></div>
                        <div class="business-kpi"><dt class="business-label">Latência p95 da API</dt><dd class="business-kpi-value mb-1">#encodeForHTML(importHealth.apiLatency.p95 ?: "—")#</dd>
                            <dd class="small text-muted mb-0">#lsNumberFormat(importHealth.apiLatency.requests,",0","pt_BR")# requisições na amostra</dd></div>
                    </dl>
                </section>
                <section class="business-panel p-3 mb-3" aria-labelledby="gr-import-priorities">
                    <h2 id="gr-import-priorities" class="h5">Fila por prioridade</h2>
                    <cfif arrayLen(importHealth.timing)>
                        <div class="table-responsive"><table class="table table-sm business-table mb-0">
                            <thead><tr><th scope="col">Prioridade</th><th scope="col">Pendente desde</th><th scope="col">Processando desde</th><th scope="col" class="text-end">Execuções vencidas</th><th scope="col" class="text-end">Concluídas em 1 h</th><th scope="col" class="text-end">Ignoradas em 1 h</th></tr></thead>
                            <tbody><cfloop array="#importHealth.timing#" item="importPriority">
                                <tr><th scope="row">#importPriority.label#</th><td>#encodeForHTML(importPriority.oldestPending ?: "—")#</td><td>#encodeForHTML(importPriority.oldestProcessing ?: "—")#</td>
                                    <td class="text-end">#lsNumberFormat(importPriority.expired,",0","pt_BR")#</td><td class="text-end">#lsNumberFormat(importPriority.completed_1h,",0","pt_BR")#</td><td class="text-end">#lsNumberFormat(importPriority.skipped_1h,",0","pt_BR")#</td></tr>
                            </cfloop></tbody>
                        </table></div>
                    <cfelse><p class="small text-muted mb-0">Sem atividade na fila para exibir.</p></cfif>
                </section>
                <div class="row g-3 mb-3">
                    <section class="col-12 col-lg-6" aria-labelledby="gr-import-week"><div class="business-panel p-3 h-100">
                        <h2 id="gr-import-week" class="h5">Corridas processadas por semana</h2>
                        <cfif arrayLen(importHealth.weekly.processed)>
                            <cfset importChartLabels=[]/>
                            <cfset importChartCounts=[]/>
                            <cfloop array="#importHealth.weekly.processed#" item="importWeek">
                                <cfset arrayAppend(importChartLabels,importWeek.week)/><cfset arrayAppend(importChartCounts,importWeek.count)/>
                            </cfloop>
                            <cfset importChart={"type":"bar","labels":importChartLabels,"datasets":[{"label":"Corridas","data":importChartCounts}]}/>
                            <div class="mb-2"><canvas hidden aria-hidden="true" data-gorunners-chart="#encodeForHTMLAttribute(serializeJSON(importChart))#"></canvas></div>
                            <div class="table-responsive"><table class="table table-sm business-table mb-0">
                                <thead><tr><th scope="col">Início da semana</th><th scope="col" class="text-end">Corridas</th></tr></thead>
                                <tbody><cfloop array="#importHealth.weekly.processed#" item="importWeek">
                                    <tr><th scope="row">#importWeek.week#</th><td class="text-end">#lsNumberFormat(importWeek.count,",0","pt_BR")#</td></tr>
                                </cfloop></tbody>
                            </table></div>
                        <cfelse><p class="small text-muted mb-0">Sem séries no período.</p></cfif>
                    </div></section>
                    <section class="col-12 col-lg-6" aria-labelledby="gr-import-sources"><div class="business-panel p-3 h-100">
                        <h2 id="gr-import-sources" class="h5">Importações por origem</h2>
                        <cfif arrayLen(importHealth.weekly.bySource)>
                            <div class="table-responsive overflow-auto" style="max-height: 17rem" tabindex="0" role="region" aria-label="Detalhamento semanal por origem"><table class="table table-sm business-table mb-0">
                                <thead><tr><th scope="col">Início da semana</th><th scope="col">Origem</th><th scope="col" class="text-end">Importações</th></tr></thead>
                                <tbody><cfloop array="#importHealth.weekly.bySource#" item="importSource">
                                    <tr><th scope="row">#importSource.week#</th><td>#encodeForHTML(importSource.source)#</td><td class="text-end">#lsNumberFormat(importSource.count,",0","pt_BR")#</td></tr>
                                </cfloop></tbody>
                            </table></div>
                        <cfelse><p class="small text-muted mb-0">Sem importações por origem no período.</p></cfif>
                    </div></section>
                </div>
                <section class="business-panel p-3 mb-3" aria-labelledby="gr-import-polling">
                    <h2 id="gr-import-polling" class="h5">Verificação periódica de atividades</h2>
                    <p class="small">#importHealth.polling.enabled ? "Ativa" : "Inativa"# · intervalo de #lsNumberFormat(importHealth.polling.interval,",0","pt_BR")# min<cfif len(importHealth.polling.nextRun)> · próxima execução #encodeForHTML(importHealth.polling.nextRun)#</cfif>.</p>
                    <cfif arrayLen(importHealth.polling.runs)>
                        <div class="table-responsive"><table class="table table-sm business-table mb-0">
                            <thead><tr><th scope="col">Execução</th><th scope="col">Duração</th><th scope="col" class="text-end">Encontradas</th><th scope="col" class="text-end">Enfileiradas</th></tr></thead>
                            <tbody><cfloop array="#importHealth.polling.runs#" item="importRun">
                                <tr><th scope="row">#encodeForHTML(importRun.at)#</th><td>#encodeForHTML(importRun.duration)#</td>
                                    <td class="text-end">#lsNumberFormat(importRun.found,",0","pt_BR")#</td><td class="text-end">#lsNumberFormat(importRun.queued,",0","pt_BR")#</td></tr>
                            </cfloop></tbody>
                        </table></div>
                    <cfelse><p class="small text-muted mb-0">Nenhuma execução registrada.</p></cfif>
                </section>
                <script type="module" src="/assets/js/gorunners-charts.js?v=1"></script>
                </cfoutput>
            </cfif>
        </div>
    </main>
    <cfinclude template="../../includes/estrutura/footer.cfm"/>
</body>
</html>
