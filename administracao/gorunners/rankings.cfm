<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfheader name="Referrer-Policy" value="no-referrer"/>
<cfset VARIABLES.theme = "dark"/>
<cfset VARIABLES.template = "/administracao/gorunners/"/>
<cfset VARIABLES.goRunnersAdminTab = "geral"/>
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
grRankings = {status="unavailable"};
try {
    grRankingActor = new administracao.gorunners.BusinessActorProof().verifiedActor(SESSION, REQUEST.businessIdentity);
    if (structIsEmpty(grRankingActor)) {
        grRankings.status = "forbidden";
    } else {
        grRankings = new administracao.gorunners.DashboardRankingsView(new ads.gorunners.CommerceClient()).load(grRankingActor);
    }
} catch (any unavailable) {}
if (grRankings.status EQ "forbidden") {
    cfheader(statuscode=403);
} else if (grRankings.status NEQ "ready") {
    cfheader(statuscode=503);
} else {
    grRankingSections = [
        {key="territorios", title="Territórios atuais", unit="Áreas", ranking=grRankings.territories},
        {key="distancia", title="Distância acumulada", unit="Quilômetros", ranking=grRankings.distance,
            note="Soma das corridas de rua e trilha elegíveis no histórico do perfil público, arredondada em quilômetros."}
    ];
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
                <h1 class="business-page-title mb-0">Rankings do GoRunners</h1>
                <div class="d-flex flex-wrap gap-2">
                    <a class="btn btn-sm btn-outline-light" href="/administracao/gorunners/">Voltar à visão geral</a>
                    <a class="btn btn-sm btn-outline-light" href="https://gorunners.roadrunners.run/admin/dashboard"
                        target="_blank" rel="noopener noreferrer">Abrir painel no GoRunners</a>
                </div>
            </header>
            <cfoutput>
                <cfif grRankings.status EQ "forbidden">
                    <p class="alert alert-warning" role="alert">A consulta aos rankings exige uma conta de administrador ativa no GoRunners.</p>
                <cfelseif grRankings.status NEQ "ready">
                    <p class="alert alert-warning" role="alert">Não foi possível consultar os rankings do GoRunners agora.
                        <a class="alert-link" href="/administracao/gorunners/rankings.cfm">Tentar novamente</a></p>
                <cfelse>
                    <p class="small text-muted mb-3">Atualizado em
                        <time datetime="#encodeForHTMLAttribute(grRankings.generated.iso)#">#encodeForHTML(grRankings.generated.label)#</time> (Brasília).
                    </p>
                    <div class="row g-3 pb-3">
                        <cfloop array="#grRankingSections#" item="grRankingSection">
                            <div class="col-12 col-xl-6">
                                <section class="business-panel h-100" aria-labelledby="gr-rank-#grRankingSection.key#">
                                    <h2 class="h5" id="gr-rank-#grRankingSection.key#">#encodeForHTML(grRankingSection.title)#</h2>
                                    <cfif len(grRankingSection.note ?: "")>
                                        <p class="small text-muted">#encodeForHTML(grRankingSection.note)#</p>
                                    </cfif>
                                    <cfif arrayLen(grRankingSection.ranking.rows)>
                                        <div class="position-relative mb-2">
                                            <canvas hidden aria-hidden="true" data-gorunners-chart="#encodeForHTMLAttribute(serializeJSON(grRankingSection.ranking.chart))#"></canvas>
                                        </div>
                                        <div class="table-responsive" tabindex="0" role="region" aria-labelledby="gr-rank-#grRankingSection.key#">
                                            <table class="table table-sm business-table mb-0">
                                                <thead><tr><th scope="col">Posição</th><th scope="col">Perfil público</th>
                                                    <th scope="col" class="text-end">#encodeForHTML(grRankingSection.unit)#</th></tr></thead>
                                                <tbody><cfloop array="#grRankingSection.ranking.rows#" item="grRankingRow">
                                                    <tr><td>#numberFormat(grRankingRow.position, "0")#</td>
                                                        <th scope="row">#encodeForHTML(grRankingRow.handle)#</th>
                                                        <td class="text-end">#lsNumberFormat(grRankingRow.value, ",0", "pt_BR")#</td></tr>
                                                </cfloop></tbody>
                                            </table>
                                        </div>
                                    <cfelse>
                                        <p class="small text-muted mb-0">Nenhum perfil público elegível para este ranking.</p>
                                    </cfif>
                                </section>
                            </div>
                        </cfloop>
                    </div>
                </cfif>
            </cfoutput>
        </div>
    </main>
    <cfinclude template="../../includes/estrutura/footer.cfm"/>
    <cfif grRankings.status EQ "ready" AND (arrayLen(grRankings.territories.rows) OR arrayLen(grRankings.distance.rows))>
        <script type="module" src="/assets/js/gorunners-charts.js?v=1"></script>
    </cfif>
</body>
</html>
