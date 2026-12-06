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
clubsPath = "/administracao/gorunners/clubes.cfm";
clubsResult = new administracao.gorunners.AdminClubs(new ads.gorunners.CommerceClient()).load(
    url.busca ?: "", url.filtro ?: "all", url.pagina ?: "1");
clubsQuery = clubsResult.query;
clubsContext = "?filtro=" & clubsQuery.filter;
if (len(clubsQuery.search)) clubsContext &= "&busca=" & encodeForURL(clubsQuery.search);
clubsPagingPath = clubsPath & clubsContext;
clubsDetailPath = "/administracao/gorunners/detalhe-clube.cfm" & clubsContext & "&pagina=" & numberFormat(clubsQuery.page, "0") & "&id=";
</cfscript>
<!doctype html>
<html lang="pt-BR">
<cfinclude template="../../includes/estrutura/head.cfm"/>
<body data-mdb-theme="dark" class="bg-dark-subtle">
    <cfinclude template="../../includes/estrutura/header.cfm"/>
    <main style="margin-top: -55px;">
        <div class="business-page container-fluid px-3 px-md-4">
            <header class="business-page-header mb-3">
                <h1 class="business-page-title mb-0">Clubes do GoRunners</h1>
            </header>
            <cfoutput>
                <form class="row g-2 align-items-end mb-3" method="get" action="#clubsPath#">
                    <div class="col-12 col-lg-5">
                        <label class="form-label mb-1" for="gr-club-search">Buscar clube por nome ou descrição</label>
                        <input class="form-control" type="search" id="gr-club-search" name="busca" maxlength="120"
                               value="#encodeForHTMLAttribute(clubsQuery.search)#"/>
                    </div>
                    <div class="col-8 col-sm-auto">
                        <label class="form-label mb-1" for="gr-club-filter">Filtro</label>
                        <select class="form-select" id="gr-club-filter" name="filtro">
                            <cfloop array="#clubsResult.filters#" item="clubOption">
                                <option value="#clubOption.id#"<cfif clubsQuery.filter EQ clubOption.id> selected</cfif>>#encodeForHTML(clubOption.name)#</option>
                            </cfloop>
                        </select>
                    </div>
                    <div class="col-auto"><button class="btn btn-warning" type="submit">Consultar</button></div>
                </form>
                <cfif clubsResult.status EQ "invalid">
                    <p class="alert alert-warning" role="alert">Confira a busca e os filtros do diretório.</p>
                <cfelseif clubsResult.status NEQ "ready">
                    <p class="alert alert-warning" role="alert">Não foi possível consultar os clubes do GoRunners.
                        <a class="alert-link" href="#encodeForHTMLAttribute(clubsPagingPath & '&pagina=' & numberFormat(clubsQuery.page, '0'))#">Tentar novamente</a></p>
                <cfelseif clubsResult.data.total EQ 0>
                    <p class="business-panel text-muted">Nenhum clube encontrado com os filtros selecionados.</p>
                <cfelseif clubsResult.data.page GT clubsResult.data.pages>
                    <p class="business-panel text-muted">Nenhum clube nesta página.
                        <a href="#encodeForHTMLAttribute(clubsPagingPath)#">Voltar à primeira página</a></p>
                <cfelse>
                    <cfset directory = clubsResult.data/>
                    <section class="business-panel mb-3" aria-label="Diretório de clubes">
                        <p class="small text-muted mb-2">#lsNumberFormat(directory.total, ",0", "pt_BR")#
                            #directory.total EQ 1 ? "clube encontrado" : "clubes encontrados"#</p>
                        <div class="table-responsive" role="region" aria-label="Clubes encontrados" tabindex="0">
                            <table class="table table-sm business-table align-middle mb-0">
                                <thead><tr><th scope="col">Clube</th><th scope="col">Visibilidade</th>
                                    <th scope="col" class="text-end">Membros</th><th scope="col" class="text-end">Competições abertas / total</th>
                                    <th scope="col" class="text-end">Solicitações pendentes</th><th scope="col">Criação</th></tr></thead>
                                <tbody><cfloop array="#directory.rows#" item="clubRow">
                                    <tr>
                                        <th scope="row">
                                            <a href="#encodeForHTMLAttribute(clubsDetailPath & numberFormat(clubRow.id, '0'))#">#encodeForHTML(clubRow.name)#</a>
                                            <cfif clubRow.verified><span class="d-block text-success small fw-normal">Verificado</span>
                                            <cfelse><span class="d-block text-muted small fw-normal">Sem verificação</span></cfif>
                                        </th>
                                        <td>#encodeForHTML(clubRow.visibility)#</td>
                                        <td class="text-end">#lsNumberFormat(clubRow.members, ",0", "pt_BR")#</td>
                                        <td class="text-end">#lsNumberFormat(clubRow.openCompetitions, ",0", "pt_BR")# / #lsNumberFormat(clubRow.totalCompetitions, ",0", "pt_BR")#</td>
                                        <td class="text-end">#lsNumberFormat(clubRow.pendingRequests, ",0", "pt_BR")#</td>
                                        <td class="text-nowrap"><time datetime="#encodeForHTMLAttribute(clubRow.createdAt)#">#encodeForHTML(clubRow.createdLabel)#</time></td>
                                    </tr>
                                </cfloop></tbody>
                            </table>
                        </div>
                        <cfif directory.pages GT 1>
                            <nav class="d-flex flex-wrap align-items-center gap-2 mt-3" aria-label="Páginas do diretório">
                                <cfif directory.page GT 1>
                                    <a class="btn btn-sm btn-outline-light" href="#encodeForHTMLAttribute(clubsPagingPath & '&pagina=' & numberFormat(directory.page - 1, '0'))#">Anterior</a>
                                </cfif>
                                <span class="small text-muted">Página #lsNumberFormat(directory.page, ",0", "pt_BR")# de #lsNumberFormat(directory.pages, ",0", "pt_BR")#</span>
                                <cfif directory.page LT directory.pages>
                                    <a class="btn btn-sm btn-outline-light" href="#encodeForHTMLAttribute(clubsPagingPath & '&pagina=' & numberFormat(directory.page + 1, '0'))#">Próxima</a>
                                </cfif>
                            </nav>
                        </cfif>
                    </section>
                </cfif>
            </cfoutput>
        </div>
    </main>
    <cfinclude template="../../includes/estrutura/footer.cfm"/>
</body>
</html>
