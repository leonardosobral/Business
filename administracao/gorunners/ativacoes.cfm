<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfheader name="Referrer-Policy" value="no-referrer"/>
<cfset VARIABLES.theme = "dark"/>
<cfset VARIABLES.template = "/administracao/gorunners/"/>
<cfset VARIABLES.goRunnersAdminTab = "ativacoes"/>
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
activationsPath = "/administracao/gorunners/ativacoes.cfm";
activationsShowPrizes = isSimpleValue(URL.aba ?: "") && compare(URL.aba ?: "", "premios") EQ 0;
activationsShowStats = !activationsShowPrizes && structKeyExists(URL, "campanha");
activationReader = new administracao.gorunners.AdminActivations(new ads.gorunners.CommerceClient());
if (activationsShowStats) {
    activationStats = activationReader.loadStats(URL.campanha);
    switch (activationStats.status) {
        case "invalid": cfheader(statuscode=400); break;
        case "not_found": cfheader(statuscode=404); break;
        case "unavailable": cfheader(statuscode=503); break;
    }
} else {
    activationsData = activationReader.load();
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
                <h1 class="business-page-title mb-0">Ativações do GoRunners</h1>
                <a class="btn btn-sm btn-outline-light" href="https://gorunners.roadrunners.run/admin/comercial/ativacoes"
                   target="_blank" rel="noopener noreferrer">Abrir ativações no GoRunners</a>
            </header>
            <cfoutput>
                <nav class="nav business-tabs mb-3" aria-label="Ativações e prêmios">
                    <a class="nav-link<cfif NOT activationsShowPrizes> active</cfif>" href="#activationsPath#"
                       <cfif NOT activationsShowPrizes>aria-current="page"</cfif>>Campanhas</a>
                    <a class="nav-link<cfif activationsShowPrizes> active</cfif>" href="#activationsPath#?aba=premios"
                       <cfif activationsShowPrizes>aria-current="page"</cfif>>Prêmios</a>
                </nav>
            </cfoutput>
            <cfif activationsShowStats>
                <cfinclude template="_activation-stats.cfm"/>
            <cfelse>
            <cfoutput>
                <cfif activationsData.status NEQ "ready">
                    <p class="alert alert-warning" role="alert">Não foi possível consultar as ativações do GoRunners.
                        <a class="alert-link" href="#activationsPath#<cfif activationsShowPrizes>?aba=premios</cfif>">Tentar novamente</a></p>
                <cfelseif activationsShowPrizes>
                    <section class="business-panel mb-3" aria-labelledby="gr-activation-prizes">
                        <h2 class="h5 mb-3" id="gr-activation-prizes">Catálogo de prêmios</h2>
                        <cfif arrayLen(activationsData.catalog.prizes)>
                            <cfif NOT activationsData.catalog.hasStock><p class="small text-muted">Estoque sem registro no catálogo.</p></cfif>
                            <div class="table-responsive" role="region" aria-label="Prêmios de ativações" tabindex="0">
                                <table class="table table-sm business-table align-middle mb-0">
                                    <thead><tr><th scope="col">Prêmio</th><th scope="col">Tipo</th><th scope="col">Situação</th>
                                        <cfif activationsData.catalog.hasStock><th scope="col" class="text-end">Estoque</th></cfif></tr></thead>
                                    <tbody><cfloop array="#activationsData.catalog.prizes#" item="activationPrize">
                                        <tr>
                                            <th scope="row">
                                                #encodeForHTML(activationPrize.name)#
                                                <cfif len(activationPrize.sponsor)><span class="d-block small fw-normal text-muted">#encodeForHTML(activationPrize.sponsor)#</span></cfif>
                                            </th>
                                            <td>#encodeForHTML(activationPrize.type)#</td>
                                            <td><cfif activationPrize.active><span class="badge text-bg-success">Ativo</span>
                                                <cfelse><span class="badge text-bg-secondary">Inativo</span></cfif></td>
                                            <cfif activationsData.catalog.hasStock>
                                                <td class="text-end">#activationPrize.hasStock ? lsNumberFormat(activationPrize.remaining, ",0", "pt_BR") : "Sem registro"#</td>
                                            </cfif>
                                        </tr>
                                    </cfloop></tbody>
                                </table>
                            </div>
                        <cfelse>
                            <p class="small text-muted mb-0">Nenhum prêmio cadastrado.</p>
                        </cfif>
                    </section>
                <cfelse>
                    <section class="business-panel mb-3" aria-labelledby="gr-activation-campaigns">
                        <h2 class="h5 mb-1" id="gr-activation-campaigns">Campanhas de ativação</h2>
                        <cfif arrayLen(activationsData.campaigns)>
                            <p class="small text-muted">Vigência no horário de Brasília.</p>
                            <div class="table-responsive" role="region" aria-label="Campanhas de ativação" tabindex="0">
                                <table class="table table-sm business-table align-middle mb-0">
                                    <thead><tr><th scope="col">Campanha</th><th scope="col">Tipo</th><th scope="col">Situação</th>
                                        <th scope="col">Início</th><th scope="col">Fim</th><th scope="col" class="text-end">Participações</th>
                                        <th scope="col" class="text-end">Resultados</th></tr></thead>
                                    <tbody><cfloop array="#activationsData.campaigns#" item="activationCampaign">
                                        <tr>
                                            <th scope="row">
                                                #encodeForHTML(activationCampaign.name)#
                                                <span class="d-block small fw-normal text-muted">#encodeForHTML(len(activationCampaign.sponsor) ? activationCampaign.sponsor : "Plataforma")#</span>
                                            </th>
                                            <td>#encodeForHTML(activationCampaign.type)#</td>
                                            <td><span class="badge text-bg-#activationCampaign.tone#">#encodeForHTML(activationCampaign.status)#</span></td>
                                            <td class="text-nowrap"><time datetime="#encodeForHTMLAttribute(activationCampaign.startsAt)#">#activationCampaign.startsLabel#</time></td>
                                            <td class="text-nowrap"><time datetime="#encodeForHTMLAttribute(activationCampaign.endsAt)#">#activationCampaign.endsLabel#</time></td>
                                            <td class="text-end">#activationCampaign.hasCount ? lsNumberFormat(activationCampaign.participations, ",0", "pt_BR") : "Indisponível"#</td>
                                            <td class="text-end"><cfif len(activationCampaign.id)>
                                                <a class="btn btn-sm btn-outline-light" href="#encodeForHTMLAttribute(activationsPath & "?campanha=" & activationCampaign.id)#"
                                                   aria-label="#encodeForHTMLAttribute("Ver resultados de " & activationCampaign.name)#">Abrir</a>
                                            <cfelse>—</cfif></td>
                                        </tr>
                                    </cfloop></tbody>
                                </table>
                            </div>
                        <cfelse>
                            <p class="small text-muted mb-0">Nenhuma campanha cadastrada.</p>
                        </cfif>
                    </section>
                </cfif>
            </cfoutput>
            </cfif>
        </div>
    </main>
    <cfinclude template="../../includes/estrutura/footer.cfm"/>
    <cfif activationsShowStats AND activationStats.status EQ "ready" AND NOT structIsEmpty(activationStats.chart)>
        <script type="module" src="/assets/js/gorunners-charts.js?v=1"></script>
    </cfif>
</body>
</html>
