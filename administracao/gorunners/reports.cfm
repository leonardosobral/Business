<cfif NOT (REQUEST.goRunnersAudiencePage ?: false)
    OR NOT listFind("relatorio-pedido,relatorio-patrocinador", VARIABLES.audienceTab ?: "")>
    <cfheader statuscode="403"/><cfabort/>
</cfif>
<cfscript>
isSponsorReport = audienceTab EQ "relatorio-patrocinador";
reportQuery = commerceReport.query;
reportDateFormatter = createObject("java", "java.time.format.DateTimeFormatter").ofPattern("dd/MM/yyyy HH:mm")
    .withZone(createObject("java", "java.time.ZoneId").of("America/Sao_Paulo"));

function grReportNumber(required any value, boolean decimal=false) {
    if (arguments.value EQ "<5") return "Menos de 5";
    return lsNumberFormat(arguments.value, arguments.decimal ? ",0.0" : ",0", "pt_BR");
}

function grReportInstant(required string value) {
    return reportDateFormatter.format(createObject("java", "java.time.Instant").parse(arguments.value));
}

function grReportPeriod(required struct period) {
    if (arguments.period.from EQ arguments.period.to) return "Sem intervalo no recorte";
    return grReportInstant(arguments.period.from) & " a " & grReportInstant(arguments.period.to);
}

reportProducts = {
    sponsor_zone="Zona patrocinada", naming_right="Direito de nome",
    sponsored_competition="Competição patrocinada", sponsored_challenge="Desafio patrocinado", user_plan="Plano de atleta"
};
reportOrderStatuses = {
    draft="Rascunho", pending_payment="Aguardando pagamento", active="Ativo",
    expired="Expirado", cancelled="Cancelado", refunded="Estornado"
};
reportWeekdays = ["Dom", "Seg", "Ter", "Qua", "Qui", "Sex", "Sáb"];
reportDateQuery = (len(reportQuery.from) ? "&inicio=" & encodeForURL(reportQuery.from) : "")
    & (len(reportQuery.to) ? "&fim=" & encodeForURL(reportQuery.to) : "");
</cfscript>
<cfoutput>
<section class="business-panel mb-3" aria-labelledby="gr-commerce-report-title">
    <h2 id="gr-commerce-report-title" class="h5 mb-3">#isSponsorReport ? "Relatório por patrocinador" : "Relatório por pedido"#</h2>
    <form method="get" action="/administracao/gorunners/">
        <input type="hidden" name="aba" value="#encodeForHTMLAttribute(audienceTab)#"/>
        <div class="row g-2 align-items-end">
            <div class="col-12 col-lg">
                <cfif isSponsorReport>
                    <label class="form-label mb-1" for="gr-report-target">Nome do patrocinador</label>
                    <input id="gr-report-target" class="form-control" type="text" name="patrocinador" autocomplete="off"
                        maxlength="120" value="#encodeForHTMLAttribute(reportQuery.target)#" required/>
                <cfelse>
                    <label class="form-label mb-1" for="gr-report-target">ID do pedido</label>
                    <input id="gr-report-target" class="form-control" type="text" name="pedido" inputmode="numeric" autocomplete="off"
                        pattern="[0-9]+" maxlength="16" value="#encodeForHTMLAttribute(reportQuery.target)#" required/>
                </cfif>
            </div>
            <div class="col-6 col-lg-auto">
                <label class="form-label mb-1" for="gr-report-from">Data inicial</label>
                <input id="gr-report-from" class="form-control" type="date" name="inicio" value="#encodeForHTMLAttribute(reportQuery.from)#"/>
            </div>
            <div class="col-6 col-lg-auto">
                <label class="form-label mb-1" for="gr-report-to">Data final</label>
                <input id="gr-report-to" class="form-control" type="date" name="fim" value="#encodeForHTMLAttribute(reportQuery.to)#"/>
            </div>
            <div class="col-12 col-lg-auto">
                <button class="btn btn-warning" type="submit">Consultar</button>
            </div>
        </div>
    </form>
    <p class="small text-muted mt-2 mb-0">
        <cfif isSponsorReport>
            Use o nome público da marca cadastrado no GoRunners.
        <cfelse>
            Você também pode abrir o relatório pela <a href="?aba=pedidos">lista de pedidos comerciais</a>.
        </cfif>
        As datas são opcionais e incluem o último dia no horário de Brasília.
    </p>
</section>

<cfif commerceReport.status EQ "invalid">
    <div class="alert alert-warning" role="alert">
        <cfif commerceReport.validation EQ "dates">
            Confira as datas. O início deve ser anterior ou igual ao fim.
        <cfelseif isSponsorReport>
            Informe o nome público da marca ou o identificador do nome no GoRunners.
        <cfelse>
            Informe um ID de pedido válido.
        </cfif>
    </div>
<cfelseif commerceReport.status EQ "unconfigured">
    <div class="alert alert-warning" role="status">A integração do GoRunners precisa da permissão de leitura de relatórios.</div>
<cfelseif commerceReport.status EQ "unavailable">
    <div class="alert alert-warning" role="alert">Não foi possível localizar ou carregar o relatório. Confira o #isSponsorReport ? "nome do patrocinador" : "ID do pedido"# e tente novamente.</div>
<cfelseif commerceReport.status EQ "ready">
    <cfset reportData = commerceReport.data/>
    <cfset reportSummary = reportData.summary/>
    <cfset hasReportPeriod = reportData.period.from NEQ reportData.period.to/>
    <cfset isCampaignReport = NOT isSponsorReport AND listFind("sponsored_competition,sponsored_challenge", reportData.product)/>
    <cfset reportMetrics = [
        {key="logo_views", label=(isCampaignReport ? "Visualizações da campanha" : "Visualizações da marca")},
        {key="reach", label="Alcance"},
        {key="area_interactions", label="Interações com áreas"},
        {key="area_clicks", label="Cliques nas áreas"},
        {key="total_link_clicks", label="Cliques em links"},
        {key="passes", label="Passagens nos hexágonos"},
        {key="unique_runners", label="Corredores únicos"},
        {key="runs_crossing", label="Corridas com passagem"},
        {key="km_in_area", label="Distância estimada nas áreas", unit=" km"}
    ]/>
    <cfif isCampaignReport>
        <cfset reportCampaignMetrics = [
            {key="entries", label="Inscrições"}, {key="active_participants", label="Participantes ativos"},
            {key="runs", label="Corridas dos participantes"}, {key="km", label="Distância dos participantes", unit=" km"},
            {key="areas", label="Áreas percorridas"}, {key="completions", label="Conclusões"},
            {key="medals", label=(reportData.product EQ "sponsored_competition" ? "Premiados" : "Placas")}
        ]/>
    </cfif>
    <section class="mb-3" aria-labelledby="gr-commerce-results">
        <header class="d-flex flex-wrap justify-content-between align-items-start gap-2 mb-2">
            <div>
                <h3 id="gr-commerce-results" class="h5 mb-1">
                    <cfif isSponsorReport>
                        #encodeForHTML(reportData.sponsor_name)#
                    <cfelse>
                        Pedido #numberFormat(reportData.order_id,"0")# · #encodeForHTML(reportProducts[reportData.product] ?: "Outro produto")#
                    </cfif>
                </h3>
                <p class="small text-muted mb-0">#encodeForHTML(grReportPeriod(reportData.period))#<cfif hasReportPeriod> (Brasília)</cfif></p>
            </div>
            <cfif NOT isSponsorReport>
                <cfset reportCsvUrl = "/administracao/gorunners/relatorio-pedido-csv.cfm?pedido=" & numberFormat(reportData.order_id, "0") & reportDateQuery/>
                <a class="btn btn-sm btn-outline-light" href="#encodeForHTMLAttribute(reportCsvUrl)#">Baixar CSV diário</a>
            </cfif>
        </header>
        <cfif hasReportPeriod>
        <dl class="business-kpi-grid mb-2">
            <cfloop array="#reportMetrics#" item="reportMetric">
                <cfif structKeyExists(reportSummary,reportMetric.key) AND
                    (NOT isCampaignReport OR NOT listFind("area_interactions,area_clicks",reportMetric.key))>
                    <div class="business-kpi">
                        <dt class="business-label">#reportMetric.label#</dt>
                        <dd class="business-kpi-value fw-semibold mb-0">#grReportNumber(reportSummary[reportMetric.key], structKeyExists(reportMetric,"unit"))##reportMetric.unit ?: ""#</dd>
                    </div>
                </cfif>
            </cfloop>
        </dl>
        <cfif isSponsorReport AND (structKeyExists(reportSummary, "campaign_views") OR structKeyExists(reportSummary, "campaign_link_clicks"))>
            <p class="small text-muted mb-1">Competições e desafios patrocinados já incluídos nos totais acima</p>
            <dl class="d-flex flex-wrap gap-3 mb-0">
                <cfif structKeyExists(reportSummary, "campaign_views")>
                    <div>
                        <dt class="small">Visualizações de campanhas</dt>
                        <dd class="fw-semibold mb-0">#grReportNumber(reportSummary.campaign_views)#</dd>
                    </div>
                </cfif>
                <cfif structKeyExists(reportSummary, "campaign_link_clicks")>
                    <div>
                        <dt class="small">Cliques em links de campanhas</dt>
                        <dd class="fw-semibold mb-0">#grReportNumber(reportSummary.campaign_link_clicks)#</dd>
                    </div>
                </cfif>
            </dl>
        </cfif>
        </cfif>
    </section>

    <cfif isSponsorReport AND arrayLen(reportData.orders)>
        <details class="business-panel mb-3" open>
            <summary class="fw-semibold">Pedidos incluídos (#grReportNumber(arrayLen(reportData.orders))#)</summary>
            <div class="table-responsive mt-2" role="region" aria-label="Pedidos incluídos" tabindex="0">
                <table class="table table-sm business-table mb-0">
                    <thead><tr><th scope="col">Pedido</th><th scope="col">Produto</th><th scope="col">Situação</th><th scope="col">Intervalo (Brasília)</th></tr></thead>
                    <tbody><cfloop array="#reportData.orders#" item="sponsorReportOrder">
                        <cfset sponsorReportOrderId = numberFormat(sponsorReportOrder.order_id, "0")/>
                        <tr>
                            <th scope="row"><a href="#encodeForHTMLAttribute('?aba=relatorio-pedido&pedido=' & sponsorReportOrderId & reportDateQuery)#">#sponsorReportOrderId#</a></th>
                            <td>#encodeForHTML(reportProducts[sponsorReportOrder.product] ?: "Outro produto")#</td>
                            <td>#encodeForHTML(reportOrderStatuses[sponsorReportOrder.status] ?: "Outro status")#</td>
                            <td>#encodeForHTML(grReportPeriod(sponsorReportOrder.period))#</td>
                        </tr>
                    </cfloop></tbody>
                </table>
            </div>
        </details>
    </cfif>

    <cfif isCampaignReport>
        <details class="business-panel mb-3" open>
            <summary class="fw-semibold">Desempenho da campanha</summary>
            <dl class="business-kpi-grid my-2">
                <cfloop array="#reportCampaignMetrics#" item="reportMetric">
                    <cfif structKeyExists(reportSummary, reportMetric.key)>
                        <div class="business-kpi">
                            <dt class="business-label">#reportMetric.label#</dt>
                            <dd class="business-kpi-value fw-semibold mb-0">#grReportNumber(reportSummary[reportMetric.key], structKeyExists(reportMetric, "unit"))##reportMetric.unit ?: ""#</dd>
                        </div>
                    </cfif>
                </cfloop>
            </dl>
            <cfif arrayLen(reportData.top_ranking)>
                <h4 class="h6 mt-3">Ranking anonimizado</h4>
                <div class="table-responsive" role="region" aria-label="Ranking anonimizado" tabindex="0">
                    <table class="table table-sm business-table mb-0">
                        <thead><tr><th scope="col">Posição</th><th scope="col" class="text-end">Pontuação</th></tr></thead>
                        <tbody><cfloop array="#reportData.top_ranking#" item="reportRanking">
                            <tr><th scope="row">#grReportNumber(reportRanking.position)#</th><td class="text-end">#grReportNumber(reportRanking.value, true)#</td></tr>
                        </cfloop></tbody>
                    </table>
                </div>
            </cfif>
        </details>
    </cfif>

    <cfif hasReportPeriod>
    <details class="business-panel mb-3">
        <summary class="fw-semibold">Série diária</summary>
        <cfif arrayLen(reportData.daily)>
            <div class="table-responsive mt-2" role="region" aria-label="Série diária" tabindex="0">
                <table class="table table-sm business-table mb-0">
                    <thead><tr>
                        <th scope="col">Data (Brasília)</th>
                        <th scope="col" class="text-end">Visualizações</th>
                        <cfif NOT isCampaignReport><th scope="col" class="text-end">Interações</th><th scope="col" class="text-end">Cliques nas áreas</th></cfif>
                        <th scope="col" class="text-end">Cliques em links</th>
                        <th scope="col" class="text-end">Passagens</th>
                        <th scope="col" class="text-end">Corredores únicos</th>
                    </tr></thead>
                    <tbody><cfloop array="#reportData.daily#" item="reportDay">
                        <tr>
                            <th scope="row" class="text-nowrap">#encodeForHTML(goRunnersReportDate(reportDay.date))#</th>
                            <td class="text-end">#grReportNumber(reportDay.logo_views)#</td>
                            <cfif NOT isCampaignReport>
                                <td class="text-end">#grReportNumber(reportDay.area_interactions)#</td>
                                <td class="text-end">#grReportNumber(reportDay.area_clicks)#</td>
                            </cfif>
                            <td class="text-end">#grReportNumber(reportDay.link_clicks)#</td>
                            <td class="text-end">#grReportNumber(reportDay.passes)#</td>
                            <td class="text-end">#grReportNumber(reportDay.unique_runners)#</td>
                        </tr>
                    </cfloop></tbody>
                </table>
            </div>
        <cfelse><p class="small text-muted mt-2 mb-0">Sem série diária para este recorte.</p></cfif>
    </details>

    <details class="business-panel mb-3">
        <summary class="fw-semibold">Distribuição das passagens</summary>
        <cfif reportSummary.passes GT 0>
            <div class="row g-3 mt-1">
                <div class="col-12 col-xl-5">
                    <h4 class="h6">Por hora (Brasília)</h4>
                    <dl class="row g-2 mb-0"><cfloop array="#reportData.by_hour#" item="reportHour">
                        <div class="col-4 col-sm-3 col-lg-2"><dt class="small text-muted">#numberFormat(reportHour.hour,"00")#h</dt><dd class="mb-0">#grReportNumber(reportHour.passes)#</dd></div>
                    </cfloop></dl>
                </div>
                <div class="col-12 col-md-5 col-xl-3">
                    <h4 class="h6">Por dia da semana</h4>
                    <dl class="mb-0"><cfloop array="#reportData.by_weekday#" item="reportWeekday">
                        <div class="d-flex justify-content-between gap-2"><dt>#reportWeekdays[reportWeekday.weekday+1]#</dt><dd>#grReportNumber(reportWeekday.passes)#</dd></div>
                    </cfloop></dl>
                </div>
                <div class="col-12 col-md-7 col-xl-4">
                    <h4 class="h6">Hexágonos mais visitados</h4>
                    <dl class="mb-0"><cfloop array="#reportData.top_hexes#" item="reportHex">
                        <div class="d-flex justify-content-between gap-2"><dt class="font-monospace text-break">#encodeForHTML(reportHex.hex_id)#</dt><dd>#grReportNumber(reportHex.passes)#</dd></div>
                    </cfloop></dl>
                </div>
            </div>
        <cfelse><p class="small text-muted mt-2 mb-0">Nenhuma passagem no período.</p></cfif>
    </details>

    <details class="business-panel mb-3">
        <summary class="fw-semibold">Perfil da audiência e cliques em links</summary>
        <div class="row g-3 mt-1">
            <cfset reportAudienceGroups = [
                {label="Cidades", rows=reportData.audience.cities}, {label="Plataformas", rows=reportData.audience.platforms}
            ]/>
            <cfloop array="#reportAudienceGroups#" item="reportAudienceGroup">
                <div class="col-12 col-lg-4">
                    <h4 class="h6">#reportAudienceGroup.label#</h4>
                    <cfif arrayLen(reportAudienceGroup.rows)>
                        <dl class="mb-0"><cfloop array="#reportAudienceGroup.rows#" item="reportAudienceRow">
                            <div class="d-flex justify-content-between gap-2"><dt class="text-break">#encodeForHTML(reportAudienceRow.name)#</dt><dd>#grReportNumber(reportAudienceRow.pct, true)#%</dd></div>
                        </cfloop></dl>
                    <cfelse><p class="small text-muted mb-0">Sem distribuição disponível.</p></cfif>
                </div>
            </cfloop>
            <div class="col-12 col-lg-4">
                <h4 class="h6">Cliques por destino</h4>
                <cfif NOT structIsEmpty(reportSummary.link_clicks)>
                    <dl class="mb-0"><cfloop collection="#reportSummary.link_clicks#" item="reportLinkName">
                        <div class="d-flex justify-content-between gap-2"><dt class="text-break">#encodeForHTML(reportLinkName)#</dt><dd>#grReportNumber(reportSummary.link_clicks[reportLinkName])#</dd></div>
                    </cfloop></dl>
                <cfelse><p class="small text-muted mb-0">Nenhum clique registrado.</p></cfif>
            </div>
        </div>
    </details>
    </cfif>
</cfif>
</cfoutput>
