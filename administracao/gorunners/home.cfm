<cfif NOT structKeyExists(REQUEST,"goRunnersAudiencePage")><cfheader statuscode="403"/><cfabort/></cfif>
<cfscript>
audienceTabs = [
    {key="geral", label="Visão geral"},
    {key="resumo", label="Audiência"},
    {key="perfil", label="Cidades e plataformas"},
    {key="historico", label="Meses e horários"},
    {key="pedidos", label="Pedidos comerciais"},
    {key="relatorio-pedido", label="Relatório por pedido"},
    {key="relatorio-patrocinador", label="Relatório por patrocinador"}
];
function goRunnersReportDate(required string isoDate) {
    return mid(arguments.isoDate, 9, 2) & "/" & mid(arguments.isoDate, 6, 2) & "/" & left(arguments.isoDate, 4);
}
</cfscript>
<div class="business-page">
    <header class="business-page-header d-flex flex-wrap justify-content-between gap-3 mb-3">
        <div>
            <h1 class="business-page-title mb-1">GoRunners</h1>
            <cfif listFind("resumo,perfil,historico", audienceTab) AND report.status EQ "ready"><cfoutput>
                <p class="small text-muted mb-0">Últimos 30 dias · #encodeForHTML(goRunnersReportDate(report.data.period.from))# a #encodeForHTML(goRunnersReportDate(report.data.period.to))# (UTC)</p>
            </cfoutput></cfif>
        </div>
        <cfif audienceTab EQ "geral">
            <div class="d-flex flex-wrap align-items-start gap-2">
                <a class="btn btn-sm btn-warning" href="/administracao/gorunners/nova-zona.cfm">Nova zona</a>
                <a class="btn btn-sm btn-outline-light" href="https://gorunners.roadrunners.run/admin/dashboard" target="_blank" rel="noopener noreferrer">Abrir painel no GoRunners</a>
            </div>
        <cfelseif audienceTab EQ "pedidos">
            <a class="btn btn-sm btn-outline-light" href="https://gorunners.roadrunners.run/admin/comercial/pedidos" target="_blank" rel="noopener noreferrer">Abrir pedidos no GoRunners</a>
        <cfelseif listFind("resumo,perfil,historico", audienceTab)>
            <a class="btn btn-sm btn-outline-light" href="https://gorunners.roadrunners.run/admin/comercial/relatorios?view=midia-kit" target="_blank" rel="noopener noreferrer">Abrir relatório no GoRunners</a>
        </cfif>
    </header>

    <nav class="nav business-tabs mb-3" aria-label="Seções do GoRunners">
        <cfoutput><cfloop array="#audienceTabs#" item="audienceNav">
            <a class="nav-link<cfif audienceTab EQ audienceNav.key> active</cfif>" href="?aba=#audienceNav.key#"<cfif audienceTab EQ audienceNav.key> aria-current="page"</cfif>>#audienceNav.label#</a>
        </cfloop></cfoutput>
    </nav>
    <cfif audienceTab EQ "geral">
        <cfif (adminDashboard.status ?: "") EQ "ready">
            <cfinclude template="dashboard.cfm"/>
        <cfelseif overview.status EQ "ready">
            <cfscript>
                overviewUpdated = createObject("java","java.time.Instant").parse(overview.data.updated_at)
                    .atZone(createObject("java","java.time.ZoneId").of("America/Sao_Paulo"))
                    .format(createObject("java","java.time.format.DateTimeFormatter").ofPattern("dd/MM/yyyy HH:mm"));
                overviewMetrics = [
                    {key="users",label="Atletas cadastrados"},
                    {key="activities",label="Corridas registradas"},
                    {key="distance_km",label="Distância acumulada"},
                    {key="hexes",label="Áreas conquistadas no mapa"},
                    {key="clubs",label="Clubes cadastrados"}
                ];
            </cfscript>
            <section aria-labelledby="gr-overview">
                <h2 id="gr-overview" class="h5 mb-2">Indicadores do jogo</h2>
                <cfoutput><p class="small text-muted">Atualizado pelo GoRunners em <time datetime="#encodeForHTMLAttribute(overview.data.updated_at)#">#encodeForHTML(overviewUpdated)#</time> (Brasília).</p>
                <dl class="business-kpi-grid"><cfloop array="#overviewMetrics#" item="overviewMetric">
                    <div class="business-kpi"><dt class="business-label">#overviewMetric.label#</dt>
                        <dd class="business-kpi-value fw-semibold mb-0">#lsNumberFormat(overview.data[overviewMetric.key],",0","pt_BR")#<cfif overviewMetric.key EQ "distance_km"> km</cfif></dd></div>
                </cfloop></dl></cfoutput>
                <p class="small text-muted">Os detalhes operacionais estão disponíveis no painel do GoRunners enquanto a leitura administrativa da integração estiver indisponível.</p>
            </section>
        <cfelse>
            <div class="alert alert-warning" role="alert">Não foi possível carregar os indicadores do GoRunners. <a class="alert-link" href="?aba=geral">Tentar novamente</a></div>
        </cfif>
    <cfelseif audienceTab EQ "pedidos">
        <cfinclude template="orders.cfm"/>
    <cfelseif listFind("relatorio-pedido,relatorio-patrocinador", audienceTab)>
        <cfinclude template="reports.cfm"/>
    <cfelseif report.status EQ "unconfigured">
        <div class="alert alert-warning" role="status">A integração precisa da permissão de leitura de relatórios do GoRunners para exibir a audiência.</div>
    <cfelseif report.status NEQ "ready">
        <div class="alert alert-warning" role="alert">
            Não foi possível carregar a audiência do GoRunners. <cfoutput><a class="alert-link" href="?aba=#encodeForURL(audienceTab)#">Tentar novamente</a></cfoutput>
        </div>
    <cfelse>
        <cfset audienceData = report.data/>
        <cfif audienceTab EQ "resumo">
            <section aria-labelledby="gr-active" class="mb-4">
                <h2 id="gr-active" class="h5 mb-2">Usuários ativos</h2>
                <p class="small text-muted">O jogo conta quem passou pelo mapa ou teve atividade registrada no aplicativo até o fim de cada janela.</p>
                <dl class="business-kpi-grid"><cfoutput>
                    <cfloop array="#[{key='dau',label='Últimas 24 horas'},{key='wau',label='Últimos 7 dias'},{key='mau',label='Últimos 30 dias'}]#" item="audienceMetric">
                        <div class="business-kpi"><dt class="business-label">#audienceMetric.label#</dt>
                            <dd class="business-kpi-value fw-semibold mb-0">#lsNumberFormat(audienceData[audienceMetric.key],",0","pt_BR")#</dd></div>
                    </cfloop>
                </cfoutput></dl>
            </section>
            <section aria-labelledby="gr-running">
                <h2 id="gr-running" class="h5 mb-3">Corridas com passagem no mapa</h2>
                <dl class="business-kpi-grid"><cfoutput>
                    <cfloop array="#[{key='active_runners',label='Corredores únicos'},{key='runs',label='Corridas'},{key='km',label='Distância percorrida'},{key='areas_conquered',label='Áreas conquistadas'}]#" item="audienceMetric">
                        <div class="business-kpi"><dt class="business-label">#audienceMetric.label#</dt>
                            <dd class="business-kpi-value fw-semibold mb-0"><cfif audienceMetric.key EQ 'km'>#lsNumberFormat(audienceData.km,",0.0","pt_BR")# km<cfelse>#lsNumberFormat(audienceData[audienceMetric.key],",0","pt_BR")#</cfif></dd></div>
                    </cfloop>
                </cfoutput></dl>
                <cfif audienceData.runs EQ 0><p class="text-muted small">Nenhuma corrida com passagem no mapa neste período.</p></cfif>
            </section>
        <cfelseif audienceTab EQ "perfil">
            <div class="row g-3 align-items-start">
                <section class="col-12 col-lg-7" aria-labelledby="gr-cities"><div class="business-panel">
                    <h2 id="gr-cities" class="h5">Cidades com mais corredores</h2>
                    <cfif arrayLen(audienceData.cities)>
                        <div class="table-responsive"><table class="table table-sm business-table mb-0">
                            <thead><tr><th scope="col">Cidade</th><th scope="col">UF</th><th scope="col" class="text-end">Corredores únicos</th></tr></thead>
                            <tbody><cfoutput><cfloop array="#audienceData.cities#" item="audienceCity"><tr>
                                <th scope="row">#encodeForHTML(audienceCity.name)#</th><td>#len(audienceCity.state) ? encodeForHTML(audienceCity.state) : "—"#</td>
                                <td class="text-end"><cfif isNumeric(audienceCity.users)>#lsNumberFormat(audienceCity.users,",0","pt_BR")#<cfelse>Menos de 5</cfif></td>
                            </tr></cfloop></cfoutput></tbody>
                        </table></div>
                    <cfelse><p class="small text-muted mb-0">Nenhuma cidade identificada no período.</p></cfif>
                </div></section>
                <section class="col-12 col-lg-5" aria-labelledby="gr-platforms"><div class="business-panel">
                    <h2 id="gr-platforms" class="h5">Plataformas dos corredores</h2>
                    <cfif arrayLen(audienceData.platforms)>
                        <cfset audiencePlatformChart={"type":"bar", "indexAxis":"y", "labels":[], "datasets":[{"label":"Corredores (%)","data":[]}]}/>
                        <cfloop array="#audienceData.platforms#" item="audiencePlatform">
                            <cfset arrayAppend(audiencePlatformChart.labels, audiencePlatform.name)/>
                            <cfset arrayAppend(audiencePlatformChart.datasets[1].data, audiencePlatform.pct)/>
                        </cfloop>
                        <cfoutput><div class="mb-2"><canvas hidden aria-hidden="true"
                            data-gorunners-chart="#encodeForHTMLAttribute(serializeJSON(audiencePlatformChart))#"></canvas></div></cfoutput>
                        <dl class="mb-0"><cfoutput><cfloop array="#audienceData.platforms#" item="audiencePlatform">
                            <div class="d-flex justify-content-between align-items-baseline border-bottom py-2 gap-3">
                                <dt>#encodeForHTML(audiencePlatform.name)#</dt><dd class="mb-0">#lsNumberFormat(audiencePlatform.pct,"0.0","pt_BR")#%</dd>
                            </div>
                        </cfloop></cfoutput></dl>
                    <cfelse><p class="small text-muted mb-0">A distribuição por plataforma exige pelo menos cinco registros no período.</p></cfif>
                </div></section>
            </div>
        <cfelse>
            <div class="row g-3 align-items-start">
                <section class="col-12 col-xl-6" aria-labelledby="gr-months"><div class="business-panel">
                    <h2 id="gr-months" class="h5">Atividade mensal</h2>
                    <p class="small text-muted">Cada corrida é agrupada pelo mês da primeira passagem no mapa, no horário de Brasília.</p>
                    <cfif arrayLen(audienceData.monthly)>
                        <cfset audienceMonthChart={"type":"bar", "labels":[], "datasets":[
                            {"label":"Corredores","data":[]},{"label":"Corridas","data":[]}
                        ]}/>
                        <cfloop array="#audienceData.monthly#" item="audienceMonth">
                            <cfset arrayAppend(audienceMonthChart.labels, mid(audienceMonth.month,6,2) & "/" & left(audienceMonth.month,4))/>
                            <cfset arrayAppend(audienceMonthChart.datasets[1].data, audienceMonth.active_runners)/>
                            <cfset arrayAppend(audienceMonthChart.datasets[2].data, audienceMonth.runs)/>
                        </cfloop>
                        <cfoutput><div class="mb-2"><canvas hidden aria-hidden="true"
                            data-gorunners-chart="#encodeForHTMLAttribute(serializeJSON(audienceMonthChart))#"></canvas></div></cfoutput>
                        <div class="table-responsive"><table class="table table-sm business-table mb-0">
                            <thead><tr><th scope="col">Mês</th><th scope="col" class="text-end">Corredores</th><th scope="col" class="text-end">Corridas</th><th scope="col" class="text-end">Km</th></tr></thead>
                            <tbody><cfoutput><cfloop array="#audienceData.monthly#" item="audienceMonth"><tr>
                                <th scope="row" class="text-nowrap">#encodeForHTML(mid(audienceMonth.month,6,2) & "/" & left(audienceMonth.month,4))#</th>
                                <td class="text-end">#lsNumberFormat(audienceMonth.active_runners,",0","pt_BR")#</td>
                                <td class="text-end">#lsNumberFormat(audienceMonth.runs,",0","pt_BR")#</td>
                                <td class="text-end">#lsNumberFormat(audienceMonth.km,",0.0","pt_BR")#</td>
                            </tr></cfloop></cfoutput></tbody>
                        </table></div>
                    <cfelse><p class="small text-muted mb-0">Nenhum mês com corridas no histórico disponível.</p></cfif>
                </div></section>
                <section class="col-12 col-xl-6" aria-labelledby="gr-hours"><div class="business-panel">
                    <h2 id="gr-hours" class="h5">Horários das corridas</h2>
                    <p class="small text-muted">Percentual de corridas pela hora da primeira passagem no mapa durante o período, no horário de Brasília.</p>
                    <cfif audienceData.runs GT 0 AND arrayLen(audienceData.run_hours)>
                        <cfset audienceHourChart={"type":"bar", "labels":[], "datasets":[{"label":"Corridas (%)","data":[]}]}/>
                        <cfloop array="#audienceData.run_hours#" item="audienceHour">
                            <cfset arrayAppend(audienceHourChart.labels, numberFormat(audienceHour.hour,"00") & "h")/>
                            <cfset arrayAppend(audienceHourChart.datasets[1].data, audienceHour.pct)/>
                        </cfloop>
                        <cfoutput><div class="mb-2"><canvas hidden aria-hidden="true"
                            data-gorunners-chart="#encodeForHTMLAttribute(serializeJSON(audienceHourChart))#"></canvas></div></cfoutput>
                        <dl class="row g-2 mb-0"><cfoutput><cfloop array="#audienceData.run_hours#" item="audienceHour">
                            <div class="col-4 col-sm-3"><dt class="small text-muted">#numberFormat(audienceHour.hour,"00")#h</dt>
                                <dd class="fw-semibold mb-0">#lsNumberFormat(audienceHour.pct,"0.0","pt_BR")#%</dd></div>
                        </cfloop></cfoutput></dl>
                    <cfelse><p class="small text-muted mb-0">Sem distribuição por horário neste período.</p></cfif>
                </div></section>
            </div>
        </cfif>
    </cfif>
</div>
