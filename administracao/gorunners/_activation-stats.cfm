<cfprocessingdirective pageencoding="utf-8"/>
<cfif NOT isDefined("VARIABLES.goRunnersAdminAllowed") OR NOT VARIABLES.goRunnersAdminAllowed OR NOT isDefined("VARIABLES.activationStats")>
    <cfheader statuscode="404"/><cfabort/>
</cfif>
<cfoutput>
    <a class="btn btn-sm btn-outline-light mb-3" href="#encodeForHTMLAttribute(activationsPath)#">Voltar às campanhas</a>
    <cfif activationStats.status EQ "invalid">
        <p class="alert alert-warning" role="alert">Selecione uma campanha válida.</p>
    <cfelseif activationStats.status EQ "not_found">
        <p class="alert alert-warning" role="alert">Campanha de ativação não encontrada.</p>
    <cfelseif activationStats.status NEQ "ready">
        <p class="alert alert-warning" role="alert">Não foi possível consultar os resultados da campanha.
            <a class="alert-link" href="#encodeForHTMLAttribute(activationsPath & "?campanha=" & activationStats.id)#">Tentar novamente</a></p>
    <cfelse>
        <cfset statsCampaign = activationStats.campaign/>
        <section class="business-panel mb-3" aria-labelledby="gr-activation-stats-campaign">
            <div class="d-flex flex-wrap align-items-center justify-content-between gap-2 mb-3">
                <h2 class="h5 mb-0" id="gr-activation-stats-campaign">#encodeForHTML(statsCampaign.name)#</h2>
                <span class="badge text-bg-#statsCampaign.tone#">#encodeForHTML(statsCampaign.status)#</span>
            </div>
            <dl class="row mb-0">
                <dt class="col-sm-3">Patrocinador</dt><dd class="col-sm-9">#encodeForHTML(len(statsCampaign.sponsor) ? statsCampaign.sponsor : "Plataforma")#</dd>
                <dt class="col-sm-3">Tipo</dt><dd class="col-sm-9">#encodeForHTML(statsCampaign.type)#</dd>
                <dt class="col-sm-3">Vigência em Brasília</dt><dd class="col-sm-9">
                    <time datetime="#encodeForHTMLAttribute(statsCampaign.startsAt)#">#encodeForHTML(statsCampaign.startsLabel)#</time> a
                    <time datetime="#encodeForHTMLAttribute(statsCampaign.endsAt)#">#encodeForHTML(statsCampaign.endsLabel)#</time></dd>
                <dt class="col-sm-3">Total de participações</dt>
                <dd class="col-sm-9 mb-0">#lsNumberFormat(activationStats.total, ",0", "pt_BR")#</dd>
            </dl>
        </section>
        <section class="business-panel mb-3" aria-labelledby="gr-activation-distribution">
            <h2 class="h5 mb-3" id="gr-activation-distribution">Distribuição dos resultados</h2>
            <cfif arrayLen(activationStats.distribution)>
                <cfif arrayLen(activationStats.distribution) GT arrayLen(activationStats.chart.labels)>
                    <p class="small text-muted mb-2">O gráfico mostra os #arrayLen(activationStats.chart.labels)# resultados com mais participações.</p>
                </cfif>
                <div class="mb-3"><canvas hidden aria-hidden="true"
                    data-gorunners-chart="#encodeForHTMLAttribute(serializeJSON(activationStats.chart))#"></canvas></div>
                <div class="table-responsive" role="region" aria-labelledby="gr-activation-distribution" tabindex="0">
                    <table class="table table-sm business-table align-middle mb-0">
                        <thead><tr><th scope="col">Posição</th><th scope="col">Resultado registrado</th>
                            <th scope="col" class="text-end">Participações</th><th scope="col" class="text-end">Percentual</th></tr></thead>
                        <tbody><cfloop array="#activationStats.distribution#" item="activationResult">
                            <tr><td>#lsNumberFormat(activationResult.segment, ",0", "pt_BR")#</td>
                                <th scope="row" class="text-break">#encodeForHTML(activationResult.label)#</th>
                                <td class="text-end">#lsNumberFormat(activationResult.count, ",0", "pt_BR")#</td>
                                <td class="text-end">#lsNumberFormat(activationResult.pct, ",0.0", "pt_BR")#%</td></tr>
                        </cfloop></tbody>
                    </table>
                </div>
            <cfelse>
                <p class="small text-muted mb-0">Nenhuma participação registrada nesta campanha.</p>
            </cfif>
        </section>
    </cfif>
</cfoutput>
