<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfheader name="Referrer-Policy" value="no-referrer"/>
<cfset VARIABLES.theme = "dark"/>
<cfset VARIABLES.template = "/administracao/gorunners/"/>
<cfset VARIABLES.goRunnersAdminTab = "confianca"/>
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
trustPath = "/administracao/gorunners/confianca.cfm";
trustTabs = [
    {key="alertas", href=trustPath, label="Alertas", original="warnings", heading="Situação dos alertas",
        summary="alerts", metrics=[
            {key="pending", label="Pendentes"}, {key="confirmed", label="Confirmados"}, {key="dismissed", label="Arquivados"}
        ], details=[
            {source="alertPriorities", title="Pendentes por confiança e strike", heading="Classificação", metrics=[
                {key="high_strike", label="Alta confiança com strike"}, {key="high_no_strike", label="Alta confiança sem strike"},
                {key="low", label="Baixa confiança"}, {key="legacy", label="Legado"}
            ]},
            {source="alertRules", title="Pendentes por regra", heading="Regra", metrics=[
                {key="impossible_pace", label="Pace impossível"}, {key="vehicle_signature", label="Assinatura de veículo"},
                {key="personal_pace", label="Pace fora do padrão pessoal"}, {key="personal_distance", label="Salto de distância"},
                {key="legacy", label="Regra legada"}, {key="other", label="Outras regras"}
            ]}
        ]},
    {key="denuncias", href=trustPath & "?aba=denuncias", label="Denúncias de atividades", original="reports",
        heading="Situação das denúncias de atividades", summary="reports", metrics=[
            {key="open", label="Abertas"}, {key="defense_pending", label="Aguardando defesa"},
            {key="under_review", label="Em análise"}, {key="resolved_confirmed", label="Confirmadas"},
            {key="resolved_archived", label="Arquivadas"}, {key="unresolved_older_than_7d", label="Não finalizadas e registradas há mais de 7 dias"}
        ], details=[]},
    {key="moderacao", href=trustPath & "?aba=moderacao", label="Moderação de comentários", original="moderacao",
        heading="Situação das denúncias de comentários", summary="moderation", metrics=[
            {key="pending", label="Pendentes"}, {key="resolved", label="Resolvidas"}, {key="dismissed", label="Descartadas"}
        ], details=[
            {source="commentAreas", title="Denúncias pendentes por área", heading="Área", metrics=[
                {key="hex_area", label="Área do mapa"}, {key="competition", label="Competição"},
                {key="challenge", label="Desafio"}, {key="club", label="Clube"},
                {key="activity", label="Atividade"}, {key="other", label="Outras áreas"}
            ]},
            {source="commentBans", title="Bloqueios de comentários ativos", heading="Duração", metrics=[
                {key="permanent", label="Permanentes"}, {key="temporary", label="Temporários"}
            ]}
        ]}
];
trustSelected = trustTabs[1];
trustRequested = url.aba ?: "";
if (isSimpleValue(trustRequested)) {
    for (trustOption in trustTabs) {
        if (compare(trustOption.key, trustRequested) EQ 0) trustSelected = trustOption;
    }
}
trustData = {status="unavailable"};
try {
    trustData = new administracao.gorunners.TrustOverview(new ads.gorunners.CommerceClient()).load();
} catch (any unavailable) {}
</cfscript>
<!doctype html>
<html lang="pt-BR">
<cfinclude template="../../includes/estrutura/head.cfm"/>
<body data-mdb-theme="dark" class="bg-dark-subtle">
    <cfinclude template="../../includes/estrutura/header.cfm"/>
    <main style="margin-top: -55px;">
        <div class="business-page container-fluid px-3 px-md-4">
            <cfoutput>
                <header class="business-page-header d-flex flex-wrap justify-content-between align-items-start gap-2 mb-3">
                    <h1 class="business-page-title mb-0">Confiança</h1>
                    <a class="btn btn-sm btn-outline-light" href="https://gorunners.roadrunners.run/admin/#trustSelected.original#"
                        target="_blank" rel="noopener noreferrer">Abrir no GoRunners</a>
                </header>
                <nav class="nav business-tabs mb-3" aria-label="Confiança">
                    <cfloop array="#trustTabs#" item="trustOption">
                        <a class="nav-link<cfif trustOption.key EQ trustSelected.key> active</cfif>" href="#encodeForHTMLAttribute(trustOption.href)#"
                            <cfif trustOption.key EQ trustSelected.key>aria-current="page"</cfif>>#encodeForHTML(trustOption.label)#</a>
                    </cfloop>
                </nav>
                <cfif trustData.status NEQ "ready">
                    <p class="alert alert-warning" role="alert">Não foi possível consultar os indicadores de confiança.
                        <a class="alert-link" href="#encodeForHTMLAttribute(trustSelected.href)#">Tentar novamente</a></p>
                <cfelse>
                    <section class="mb-3" aria-labelledby="gr-trust-summary">
                        <h2 class="h5" id="gr-trust-summary">#encodeForHTML(trustSelected.heading)#</h2>
                        <dl class="business-kpi-grid mb-0">
                            <cfloop array="#trustSelected.metrics#" item="trustMetric">
                                <div class="business-kpi">
                                    <dt class="business-label">#encodeForHTML(trustMetric.label)#</dt>
                                    <dd class="business-kpi-value mb-0">#lsNumberFormat(trustData[trustSelected.summary][trustMetric.key], ",0", "pt_BR")#</dd>
                                </div>
                            </cfloop>
                        </dl>
                    </section>
                    <cfif arrayLen(trustSelected.details)>
                        <div class="row g-3 mb-3">
                            <cfloop array="#trustSelected.details#" item="trustDetail">
                                <cfset trustDetailId = "gr-trust-" & trustDetail.source/>
                                <div class="col-12 col-lg-6">
                                    <section class="business-panel h-100" aria-labelledby="#encodeForHTMLAttribute(trustDetailId)#">
                                        <h2 class="h5 mb-3" id="#encodeForHTMLAttribute(trustDetailId)#">#encodeForHTML(trustDetail.title)#</h2>
                                        <table class="table table-sm business-table align-middle mb-0" aria-labelledby="#encodeForHTMLAttribute(trustDetailId)#">
                                            <thead><tr><th scope="col">#encodeForHTML(trustDetail.heading)#</th><th scope="col" class="text-end">Total</th></tr></thead>
                                            <tbody><cfloop array="#trustDetail.metrics#" item="trustMetric">
                                                <tr><th scope="row">#encodeForHTML(trustMetric.label)#</th>
                                                    <td class="text-end">#lsNumberFormat(trustData[trustDetail.source][trustMetric.key], ",0", "pt_BR")#</td></tr>
                                            </cfloop></tbody>
                                        </table>
                                    </section>
                                </div>
                            </cfloop>
                        </div>
                    </cfif>
                </cfif>
            </cfoutput>
        </div>
    </main>
    <cfinclude template="../../includes/estrutura/footer.cfm"/>
</body>
</html>
