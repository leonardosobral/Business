<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfheader name="Referrer-Policy" value="no-referrer"/>
<cfset VARIABLES.theme = "dark"/>
<cfset VARIABLES.template = "/administracao/gorunners/"/>
<cfset VARIABLES.goRunnersAdminTab = "clubes"/>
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
grClubDetails = {status="unavailable"};
grClubBack = "/administracao/gorunners/clubes.cfm";
try {
    grClubReader = new administracao.gorunners.AdminClubs(new ads.gorunners.CommerceClient());
    grClubFilters = grClubReader.directoryQuery(url.busca ?: "", url.filtro ?: "all", url.pagina ?: "1");
    if (grClubFilters.valid) {
        grClubBack &= "?filtro=" & grClubFilters.filter;
        if (len(grClubFilters.search)) grClubBack &= "&busca=" & encodeForURL(grClubFilters.search);
        if (grClubFilters.page GT 1) grClubBack &= "&pagina=" & numberFormat(grClubFilters.page, "0");
    }
    grClubDetails = grClubReader.detail(url.id ?: "");
} catch (any unavailable) {}
if (grClubDetails.status EQ "not_found") {
    cfheader(statuscode=404);
} else if (grClubDetails.status NEQ "ready") {
    cfheader(statuscode=503);
}
if (grClubDetails.status EQ "ready") {
    grClub = grClubDetails.club;
    grClubKpis = [
        {label="Membros", total=grClub.members}, {label="Equipes", total=grClub.teamCount},
        {label="Solicitações pendentes", total=grClub.pendingRequests}
    ];
    grClubGroups = [
        {key="competicoes", title="Competições", totals=grClubDetails.competitions},
        {key="papeis", title="Membros por papel", totals=grClubDetails.roles},
        {key="niveis", title="Membros por nível", totals=grClubDetails.levels}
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
            <cfoutput>
                <header class="business-page-header d-flex flex-wrap justify-content-between align-items-start gap-2 mb-3">
                    <h1 class="business-page-title mb-0">#grClubDetails.status EQ "ready" ? encodeForHTML(grClub.name) : "Detalhes do clube"#</h1>
                    <div class="d-flex flex-wrap gap-2">
                        <a class="btn btn-sm btn-outline-light" href="#encodeForHTMLAttribute(grClubBack)#">Voltar aos clubes</a>
                        <a class="btn btn-sm btn-outline-light" href="https://gorunners.roadrunners.run/admin/clubs"
                            target="_blank" rel="noopener noreferrer">Abrir gestão no GoRunners</a>
                    </div>
                </header>
                <cfif grClubDetails.status EQ "not_found">
                    <p class="alert alert-warning" role="alert">Clube do GoRunners não encontrado.</p>
                <cfelseif grClubDetails.status NEQ "ready">
                    <p class="alert alert-warning" role="alert">Não foi possível consultar os detalhes do clube agora.</p>
                <cfelse>
                    <section class="business-panel mb-3" aria-labelledby="gr-club-info">
                        <h2 class="h5 mb-3" id="gr-club-info">Informações do clube</h2>
                        <dl class="row g-3 mb-0">
                            <div class="col-12 col-sm-4"><dt>Visibilidade</dt><dd class="mb-0">#encodeForHTML(grClub.visibility)#</dd></div>
                            <div class="col-12 col-sm-4"><dt>Verificação</dt><dd class="mb-0">#grClub.verified ? "Verificado" : "Sem verificação"#</dd></div>
                            <div class="col-12 col-sm-4">
                                <dt>Criação</dt>
                                <dd class="mb-0"><time datetime="#encodeForHTMLAttribute(grClub.createdAt)#">#encodeForHTML(grClub.createdLabel)#</time></dd>
                            </div>
                        </dl>
                    </section>
                    <dl class="business-kpi-grid mb-3" aria-label="Indicadores do clube">
                        <cfloop array="#grClubKpis#" item="grClubKpi">
                            <div class="business-kpi">
                                <dt class="business-label">#encodeForHTML(grClubKpi.label)#</dt>
                                <dd class="business-kpi-value mb-0">#lsNumberFormat(grClubKpi.total, ",0", "pt_BR")#</dd>
                            </div>
                        </cfloop>
                    </dl>
                    <div class="row g-3 pb-3">
                        <cfloop array="#grClubGroups#" item="grClubGroup">
                            <div class="col-12 col-md-6 col-xl-4">
                                <section class="business-panel h-100" aria-labelledby="gr-club-#grClubGroup.key#">
                                    <h2 class="h5 mb-3" id="gr-club-#grClubGroup.key#">#encodeForHTML(grClubGroup.title)#
                                        <cfif grClubGroup.key EQ "competicoes"><span class="small text-muted">#lsNumberFormat(grClub.totalCompetitions, ",0", "pt_BR")# no total</span></cfif>
                                    </h2>
                                    <cfif arrayLen(grClubGroup.totals)>
                                        <dl class="mb-0">
                                            <cfloop array="#grClubGroup.totals#" item="grClubCount">
                                                <div class="d-flex justify-content-between gap-2 py-2 border-bottom">
                                                    <dt>#encodeForHTML(grClubCount.label)#</dt>
                                                    <dd class="mb-0">#lsNumberFormat(grClubCount.count, ",0", "pt_BR")#</dd>
                                                </div>
                                            </cfloop>
                                        </dl>
                                    <cfelse>
                                        <p class="text-muted mb-0">A distribuição por nível aparece quando o clube tem pelo menos 5 membros elegíveis.</p>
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
</body>
</html>
