<cfif NOT structKeyExists(REQUEST, "goRunnersAudiencePage") OR (adminDashboard.status ?: "") NEQ "ready">
    <cfheader statuscode="403"/><cfabort/>
</cfif>
<cfscript>
dashboardOverview = adminDashboard.overview;
dashboardSections = [
    {id="gr-dashboard-game", title="Indicadores do jogo", metrics=[
        {key="total_users",label="Atletas cadastrados"}, {key="new_users_7d",label="Novos atletas em 7 dias"},
        {key="new_users_30d",label="Novos atletas em 30 dias"}, {key="blocked_users",label="Bloqueios de importação"},
        {key="real_activities",label="Atividades registradas"}, {key="distance_km",label="Distância acumulada",unit=" km"},
        {key="total_hexes",label="Áreas conquistadas"}, {key="users_with_hexes",label="Atletas com áreas"},
        {key="total_hex_visits",label="Passagens em áreas (estimativa)"}, {key="total_clubs",label="Clubes"}]},
    {id="gr-dashboard-trust", title="Alertas e denúncias", metrics=[
        {key="warnings_pending",label="Alertas pendentes"}, {key="warnings_confirmed",label="Alertas confirmados"},
        {key="warnings_dismissed",label="Alertas descartados"}, {key="reports_open",label="Denúncias abertas"},
        {key="reports_under_review",label="Denúncias em análise"}]},
    {id="gr-dashboard-feedback", title="Feedbacks", metrics=[
        {key="feedbacks_open",label="Abertos"}, {key="feedbacks_in_progress",label="Em andamento"},
        {key="feedbacks_resolved",label="Resolvidos"}, {key="feedbacks_closed",label="Fechados"}]}
];
dashboardOverview.distance_km = round(dashboardOverview.total_distance_m / 1000);
dashboardSourceLabels = {strava="Strava", strava_archive="Arquivo Strava", seed="Base inicial", manual="Manual", runnershub="Road Runners"};
dashboardLevelLabels = {iniciante="Iniciante", intermediario="Intermediário", avancado="Avançado", elite="Elite"};
dashboardVersionLabels = {ok="Em dia", update_available="Atualização disponível", update_required="Atualização obrigatória"};
dashboardDistributions = [
    {id="gr-dashboard-sources", title="Origem das atividades", series=adminDashboard.sources, labels=dashboardSourceLabels},
    {id="gr-dashboard-levels", title="Níveis dos atletas", series=adminDashboard.levels, labels=dashboardLevelLabels}
];
dashboardActivityChart = {"type":"bar", "labels":arrayMap(adminDashboard.activity.values, function(row) {return goRunnersReportDate(row.label);}),
    "datasets":[{"label":"Atividades", "data":arrayMap(adminDashboard.activity.values, function(row) {return row.count;})}]};
</cfscript>
<cfoutput>
    <div class="d-flex flex-wrap align-items-center gap-2 justify-content-between mb-3">
        <cfif len(adminDashboard.generatedAt)>
            <p class="small text-muted mb-0">Indicadores consultados em #encodeForHTML(adminDashboard.generatedAt)# (Brasília).</p>
        </cfif>
        <a class="btn btn-sm btn-outline-light" href="/administracao/gorunners/rankings.cfm">Rankings de atletas</a>
    </div>
    <cfloop array="#dashboardSections#" item="dashboardSection">
        <section class="mb-3" aria-labelledby="#dashboardSection.id#">
            <h2 class="h5" id="#dashboardSection.id#">#dashboardSection.title#</h2>
            <dl class="business-kpi-grid mb-0">
                <cfloop array="#dashboardSection.metrics#" item="dashboardMetric">
                    <div class="business-kpi"><dt class="business-label">#dashboardMetric.label#</dt>
                        <dd class="business-kpi-value mb-0">#lsNumberFormat(dashboardOverview[dashboardMetric.key], ",0", "pt_BR")##dashboardMetric.unit ?: ""#</dd>
                    </div>
                </cfloop>
            </dl>
        </section>
    </cfloop>
    <section class="business-panel p-3 mb-3" aria-labelledby="gr-dashboard-activity">
        <h2 class="h5" id="gr-dashboard-activity">Atividades por dia</h2>
        <cfif arrayLen(adminDashboard.activity.values)>
            <div class="mb-2"><canvas hidden aria-hidden="true" data-gorunners-chart="#encodeForHTMLAttribute(serializeJSON(dashboardActivityChart))#"></canvas></div>
            <div class="overflow-auto" style="max-height: 18rem" tabindex="0" role="region" aria-label="Atividades dos últimos 30 dias">
                <table class="table business-table table-sm mb-0">
                    <thead><tr><th scope="col">Dia</th><th scope="col" class="text-end">Atividades</th></tr></thead>
                    <tbody><cfloop array="#adminDashboard.activity.values#" item="dashboardDay">
                        <tr><th scope="row">#goRunnersReportDate(dashboardDay.label)#</th>
                            <td class="text-end">#lsNumberFormat(dashboardDay.count, ",0", "pt_BR")#</td></tr>
                    </cfloop></tbody>
                </table>
            </div>
        <cfelse><p class="small text-muted mb-0">Sem atividades no período.</p></cfif>
    </section>
    <div class="row g-3 mb-3">
        <cfloop array="#dashboardDistributions#" item="dashboardDistribution">
            <section class="col-12 col-lg-6" aria-labelledby="#dashboardDistribution.id#"><div class="business-panel h-100 p-3">
                <h2 class="h5" id="#dashboardDistribution.id#">#dashboardDistribution.title#</h2>
                <cfif arrayLen(dashboardDistribution.series.values)>
                    <cfset dashboardCategoryLabels=[]/>
                    <cfset dashboardCategoryCounts=[]/>
                    <cfloop array="#dashboardDistribution.series.values#" item="dashboardCategory">
                        <cfset arrayAppend(dashboardCategoryLabels,dashboardDistribution.labels[dashboardCategory.label] ?: dashboardCategory.label)/>
                        <cfset arrayAppend(dashboardCategoryCounts,dashboardCategory.count)/>
                    </cfloop>
                    <cfset dashboardCategoryChart={"type":"bar","indexAxis":"y","labels":dashboardCategoryLabels,
                        "datasets":[{"label":dashboardDistribution.title,"data":dashboardCategoryCounts}]}/>
                    <div class="mb-2"><canvas hidden aria-hidden="true" data-gorunners-chart="#encodeForHTMLAttribute(serializeJSON(dashboardCategoryChart))#"></canvas></div>
                    <dl class="mb-0"><cfloop array="#dashboardDistribution.series.values#" item="dashboardCategory">
                        <div class="d-flex justify-content-between border-bottom gap-3 py-2">
                            <dt>#encodeForHTML(dashboardDistribution.labels[dashboardCategory.label] ?: dashboardCategory.label)#</dt>
                            <dd class="mb-0">#lsNumberFormat(dashboardCategory.count, ",0", "pt_BR")#</dd>
                        </div>
                    </cfloop></dl>
                <cfelse><p class="small text-muted mb-0">Sem dados para exibir.</p></cfif>
            </div></section>
        </cfloop>
    </div>
    <section class="business-panel p-3 mb-3" aria-labelledby="gr-dashboard-queue">
        <h2 class="h5" id="gr-dashboard-queue">Fila de processamento do mapa</h2>
        <cfif NOT structIsEmpty(adminDashboard.queue)>
            <dl class="business-kpi-grid mb-0">
                <cfloop array="#[{key='waiting',label='Em espera'},{key='active',label='Em execução'},{key='completed',label='Concluídos'},{key='failed',label='Falhas'},{key='delayed',label='Agendados'}]#" item="dashboardMetric">
                    <div class="business-kpi"><dt class="business-label">#dashboardMetric.label#</dt>
                        <dd class="business-kpi-value mb-0">#lsNumberFormat(adminDashboard.queue[dashboardMetric.key], ",0", "pt_BR")#</dd></div>
                </cfloop>
            </dl>
        <cfelse><p class="small text-muted mb-0">A fila não respondeu à última consulta.</p></cfif>
    </section>
    <section class="business-panel p-3 mb-3" aria-labelledby="gr-dashboard-versions">
        <h2 class="h5" id="gr-dashboard-versions">Versões do aplicativo em uso</h2>
        <cfif structKeyExists(adminDashboard.appVersions,"platforms")>
            <cfif NOT adminDashboard.appVersions.forceUpdate><p class="small text-muted">A atualização obrigatória está desativada.</p></cfif>
            <div class="row g-3">
                <cfloop array="#adminDashboard.appVersions.platforms#" item="dashboardPlatform">
                    <div class="col-12 col-xl-6">
                        <h3 class="h6">#dashboardPlatform.name#</h3>
                        <p class="small text-muted mb-1">Atual #encodeForHTML(dashboardPlatform.latest ?: "—")# · Mínima #encodeForHTML(dashboardPlatform.minimum ?: "—")#</p>
                        <p class="small">#lsNumberFormat(dashboardPlatform.totals.active_30d, ",0", "pt_BR")# ativos em 30 dias · #lsNumberFormat(dashboardPlatform.totals.outdated, ",0", "pt_BR")# desatualizados · #lsNumberFormat(dashboardPlatform.totals.required, ",0", "pt_BR")# exigem atualização</p>
                        <cfif arrayLen(dashboardPlatform.versions)>
                            <div class="table-responsive"><table class="table table-sm business-table mb-0">
                                <thead><tr><th scope="col">Versão</th><th scope="col" class="text-end">Ativos</th><th scope="col">Situação</th></tr></thead>
                                <tbody><cfloop array="#dashboardPlatform.versions#" item="dashboardVersion">
                                    <tr><th scope="row">#encodeForHTML(dashboardVersion.label)#</th>
                                        <td class="text-end">#lsNumberFormat(dashboardVersion.active, ",0", "pt_BR")#</td><td>#dashboardVersionLabels[dashboardVersion.status]#</td></tr>
                                </cfloop></tbody>
                            </table></div>
                        <cfelse><p class="small text-muted mb-0">Sem versões em uso no período.</p></cfif>
                    </div>
                </cfloop>
            </div>
        <cfelse><p class="small text-muted mb-0">Os dados de versões não responderam à última consulta.</p></cfif>
    </section>
    <section class="business-panel p-3 mb-3" aria-labelledby="gr-dashboard-competitions">
        <h2 id="gr-dashboard-competitions" class="h5">Competições</h2>
        <dl class="business-kpi-grid mb-3">
            <cfloop array="#[{key='competitions_open',label='Abertas'},{key='competitions_closed',label='Encerradas'},{key='competitions_awarded',label='Premiadas'}]#" item="dashboardMetric">
                <div class="business-kpi"><dt class="business-label">#dashboardMetric.label#</dt>
                    <dd class="business-kpi-value mb-0">#lsNumberFormat(dashboardOverview[dashboardMetric.key], ",0", "pt_BR")#</dd></div>
            </cfloop>
        </dl>
        <cfif NOT adminDashboard.openCompetitions.available><p class="small text-muted mb-0">A lista de competições abertas está indisponível.</p>
        <cfelseif arrayLen(adminDashboard.openCompetitions.rows)>
            <div class="table-responsive"><table class="table table-sm business-table mb-0">
                <thead><tr><th scope="col">Competição global aberta</th><th scope="col">Início</th><th scope="col">Fim</th><th scope="col" class="text-end">Participantes</th></tr></thead>
                <tbody><cfloop array="#adminDashboard.openCompetitions.rows#" item="dashboardCompetition">
                    <tr><th scope="row">#encodeForHTML(dashboardCompetition.title)#</th>
                        <td>#dashboardCompetition.starts#</td><td>#dashboardCompetition.ends#</td>
                        <td class="text-end">#lsNumberFormat(dashboardCompetition.entries, ",0", "pt_BR")#</td></tr>
                </cfloop></tbody>
            </table></div>
        <cfelse><p class="small text-muted mb-0">Nenhuma competição global aberta.</p></cfif>
    </section>
</cfoutput>
<script type="module" src="/assets/js/gorunners-charts.js?v=20261229-1"></script>
