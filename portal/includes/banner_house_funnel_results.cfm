<cfif NOT structKeyExists(VARIABLES,"houseFunnelReady") OR NOT VARIABLES.houseFunnelReady OR NOT VARIABLES.bannerManagementIsAdmin OR NOT VARIABLES.adsAccessCanReviewCampaign>
    <cfexit method="exittemplate"/>
</cfif>
<cfset VARIABLES.hf=VARIABLES.houseFunnelTotal/>
<cfoutput>
    <div class="banner-kpis">
        <div class="banner-kpi"><span>Cliques brutos</span><strong>#LSNumberFormat(hf.raw_clicks)#</strong></div>
        <div class="banner-kpi"><span>Internos</span><strong>#LSNumberFormat(hf.internal_clicks)#</strong></div>
        <div class="banner-kpi"><span>Sem vínculo único</span><strong>#LSNumberFormat(hf.unmatched_clicks)#</strong></div>
        <div class="banner-kpi"><span>Cliques com vínculo externo</span><strong>#LSNumberFormat(hf.linked_clicks)#</strong></div>
        <div class="banner-kpi"><span>Sessões externas</span><strong class="text-info">#LSNumberFormat(hf.sessions)#</strong></div>
    </div>
    <cfif VARIABLES.houseFunnelHistoricalBots GT 0>
        <p class="small">A auditoria histórica identificou #LSNumberFormat(VARIABLES.houseFunnelHistoricalBots)# acessos automatizados entre os cliques sem vínculo único. Eles já estão fora do funil externo.</p>
    <cfelseif VARIABLES.houseFunnelHistoricalBots LT 0>
        <p class="small">A classificação de automação histórica está indisponível.</p>
    </cfif>
    <p class="small text-muted">
        <cfif VARIABLES.houseFunnelFiltered GTE 0 AND VARIABLES.houseFunnelDiagnosticDays GT 0>
            O filtro barrou #LSNumberFormat(VARIABLES.houseFunnelFiltered)# requisições antes da contagem, em #LSNumberFormat(VARIABLES.houseFunnelDiagnosticDays)# dia(s) com diagnóstico.
        <cfelse>
            Sem relatório do filtro preventivo neste período.
        </cfif>
        Dias sem arquivo podem indicar ausência de bloqueios ou falta de monitoramento.
    </p>
    <div class="banner-period-totals">
        <div><span>Chegaram ao destino interno</span><strong>#LSNumberFormat(hf.arrivals)#</strong></div>
        <div><span>Abriram uma etapa LIVE!</span><strong>#LSNumberFormat(hf.visits)#</strong></div>
        <div><span>Copiaram o cupom</span><strong>#LSNumberFormat(hf.copies)#</strong></div>
        <div><span>Saíram para inscrição</span><strong>#LSNumberFormat(hf.exits)#</strong></div>
        <div><span>Copiaram ou saíram</span><strong>#LSNumberFormat(hf.acted)#</strong></div>
    </div>
    <p class="small text-muted">Cada indicador conta uma vez a sessão, mesmo com mais de um clique ou etapa. Uma saída indica intenção de inscrição. O pagamento depende de confirmação da LIVE!</p>
    <details class="banner-technical">
        <summary>Impressões, origem do vínculo e limites da medição</summary>
        <div class="banner-period-totals">
            <div><span>Impressões visíveis</span><strong>#LSNumberFormat(hf.impressions)#</strong></div>
            <div><span>Com vínculo externo</span><strong>#LSNumberFormat(hf.linked_impressions)#</strong></div>
            <div><span>Internas</span><strong>#LSNumberFormat(hf.internal_impressions)#</strong></div>
            <div><span>Sem vínculo único</span><strong>#LSNumberFormat(hf.impressions-hf.internal_impressions-hf.linked_impressions)#</strong></div>
        </div>
        <p>O servidor aceita os cliques independentemente do tempo de exposição. A impressão visível exige pelo menos 50% da peça por um segundo. Esses registros podem incluir tráfego interno.</p>
        <p>Dos cliques vinculados, #LSNumberFormat(hf.browser_clicks)# também foram registrados pelo navegador. Em #LSNumberFormat(hf.explicit_arrivals)# sessões, a página de destino confirmou a referência do banner. Na ausência desses sinais, o painel procura a mesma entrega exibida na audiência e a abertura posterior do endereço de destino na mesma sessão. O horário sozinho não cria um vínculo.</p>
        <p>Ações LIVE! exigem clique com destino ao circuito ou à etapa e visita posterior à prova na mesma sessão, mesmo quando falta a abertura da lista. Só entram ações da mesma página da prova, com tolerância de um segundo para inversões na ordem de chegada dos registros. Uma sessão pode incluir outros canais. Os dados medem participação na jornada.</p>
        <p>A retenção de audiência e as preferências de privacidade limitam os vínculos. Uma janela longa pode ter cobertura parcial. A atualização pode levar até três minutos.</p>
    </details>
</cfoutput>
<cfif arrayLen(VARIABLES.houseFunnelStages)>
    <details class="banner-technical" open>
        <summary>Etapas LIVE! visitadas</summary>
        <div class="table-responsive mt-2">
            <table class="table table-sm">
                <caption>Sessões por prova. Uma sessão pode visitar várias etapas.</caption>
                <thead><tr><th scope="col">Etapa</th><th scope="col">Visitas</th><th scope="col">Cópias</th><th scope="col">Saídas</th><th scope="col">Cópia ou saída</th></tr></thead>
                <tbody><cfoutput><cfloop array="#VARIABLES.houseFunnelStages#" index="hfStage">
                    <tr><th scope="row">#encodeForHTML(hfStage.row_label)#</th><td>#LSNumberFormat(hfStage.visits)#</td><td>#LSNumberFormat(hfStage.copies)#</td><td>#LSNumberFormat(hfStage.exits)#</td><td>#LSNumberFormat(hfStage.acted)#</td></tr>
                </cfloop></cfoutput></tbody>
            </table>
        </div>
    </details>
</cfif>
<cfscript>
VARIABLES.houseFunnelByDay=[];
for(hfDay in VARIABLES.bannerDashboardRows) {
    hfDate=hfDay.date;
    hfDailyMetrics=structKeyExists(VARIABLES.houseFunnelDays,hfDate)
        ? VARIABLES.houseFunnelDays[hfDate]
        : {row_id=hfDate,row_label=hfDate,impressions=0,linked_impressions=0,internal_impressions=0,
           raw_clicks=0,linked_clicks=0,internal_clicks=0,unmatched_clicks=0,sessions=0,arrivals=0,visits=0,copies=0,exits=0};
    arrayAppend(VARIABLES.houseFunnelByDay,hfDailyMetrics);
}
</cfscript>
<cfloop list="creative,day" index="hfGroup">
    <cfset hfIsDay=(hfGroup EQ "day")/>
    <cfset hfRows=hfIsDay ? VARIABLES.houseFunnelByDay : VARIABLES.houseFunnelCreatives/>
    <cfif arrayLen(hfRows)>
        <details class="banner-technical">
            <summary><cfif hfIsDay>Evolução diária<cfelse>Resultados por peça</cfif></summary>
            <div class="table-responsive mt-2">
                <table class="table table-sm text-nowrap">
                    <caption class="text-wrap">Os acessos automatizados históricos já fazem parte da coluna “Sem vínculo”. As requisições barradas ficam fora dos cliques brutos. O traço indica falta de diagnóstico. As sessões podem se repetir em dias ou peças diferentes.</caption>
                    <thead><tr>
                        <th scope="col"><cfif hfIsDay>Dia do clique<cfelse>Peça</cfif></th>
                        <th scope="col">Impressões</th><th scope="col">Impr. internas</th><th scope="col">Impr. externas vinculadas</th>
                        <th scope="col">Cliques brutos</th><th scope="col">Internos</th><th scope="col">Sem vínculo</th>
                        <th scope="col">Robôs históricos</th><th scope="col">Barradas</th><th scope="col">Cliques externos vinculados</th>
                        <th scope="col">Sessões</th><th scope="col">Chegadas</th><th scope="col">Visitas a etapas</th><th scope="col">Cópias</th><th scope="col">Saídas</th>
                    </tr></thead>
                    <tbody><cfoutput><cfloop array="#hfRows#" index="hfItem">
                        <cfset hfFiltered=-1/>
                        <cfset hfHistory=-1/>
                        <cfif hfIsDay>
                            <cfif structKeyExists(VARIABLES.houseFunnelTrafficDays,hfItem.row_id)>
                                <cfset hfFiltered=VARIABLES.houseFunnelTrafficDays[hfItem.row_id].filtered/>
                                <cfset hfHistory=VARIABLES.houseFunnelTrafficDays[hfItem.row_id].historicalBots/>
                            </cfif>
                        <cfelse>
                            <cfif structKeyExists(VARIABLES.houseFunnelFilteredByCreative,hfItem.row_id)><cfset hfFiltered=VARIABLES.houseFunnelFilteredByCreative[hfItem.row_id]/></cfif>
                            <cfif structKeyExists(VARIABLES.houseFunnelHistoricalBotsByCreative,hfItem.row_id)><cfset hfHistory=VARIABLES.houseFunnelHistoricalBotsByCreative[hfItem.row_id]/></cfif>
                        </cfif>
                        <tr>
                            <th scope="row" class="text-wrap text-break"><cfif hfIsDay>#dateFormat(hfItem.row_id,"dd/mm/yyyy")#<cfelse>#encodeForHTML(hfItem.row_label)#</cfif></th>
                            <td>#LSNumberFormat(hfItem.impressions)#</td><td>#LSNumberFormat(hfItem.internal_impressions)#</td><td>#LSNumberFormat(hfItem.linked_impressions)#</td>
                            <td>#LSNumberFormat(hfItem.raw_clicks)#</td><td>#LSNumberFormat(hfItem.internal_clicks)#</td><td>#LSNumberFormat(hfItem.unmatched_clicks)#</td>
                            <td><cfif hfHistory GT 0>#LSNumberFormat(hfHistory)#<cfelse>—</cfif></td>
                            <td><cfif hfFiltered GTE 0>#LSNumberFormat(hfFiltered)#<cfelse>—</cfif></td>
                            <td>#LSNumberFormat(hfItem.linked_clicks)#</td><td>#LSNumberFormat(hfItem.sessions)#</td><td>#LSNumberFormat(hfItem.arrivals)#</td>
                            <td>#LSNumberFormat(hfItem.visits)#</td><td>#LSNumberFormat(hfItem.copies)#</td><td>#LSNumberFormat(hfItem.exits)#</td>
                        </tr>
                    </cfloop></cfoutput></tbody>
                </table>
            </div>
        </details>
    </cfif>
</cfloop>
