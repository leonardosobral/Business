<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfset VARIABLES.theme="dark"/>
<cfset VARIABLES.template="/administracao/gorunners/"/>
<cfset VARIABLES.goRunnersAdminTab="direitos-de-nome"/>
<cfif NOT listFindNoCase("GET,HEAD", CGI.request_method)>
    <cfheader name="Allow" value="GET, HEAD"/><cfheader statuscode="405"/><cfabort/>
</cfif>
<cfinclude template="../../includes/backend/backend_login.cfm"/>
<cfinclude template="../../includes/backend/require_admin.cfm"/>
<cfinclude template="../../includes/backend/gorunners_admin_access.cfm"/>
<cfif NOT VARIABLES.goRunnersAdminAllowed>
    <cfheader statuscode="403"/><cfcontent reset="true" type="text/plain; charset=utf-8"/>Os direitos de nome do GoRunners estão disponíveis no contexto global do Business.<cfabort/>
</cfif>
<cfscript>
isHonorees=isSimpleValue(url.aba ?: "") && compare(url.aba ?: "","homenagens")==0;
grNamingPath="/administracao/gorunners/direitos-de-nome.cfm";
try {
    namingApi=new ads.gorunners.CommerceClient();
    if (isHonorees) {
        namingRows=new administracao.gorunners.NamingHonorees(namingApi).load(url.pagina ?: "");
    } else {
        namingRows=new administracao.gorunners.CommerceOrders(namingApi).load(url.pagina ?: "",url.situacao ?: "","naming_right",false,url.q ?: "");
        namingRows.status=namingRows.state;
    }
} catch (any unavailable) {
    namingRows={status="unavailable",search="",statusFilter="",statusOptions=[],page=1};
}
grNamingPage=grNamingPath & (isHonorees ? "?aba=homenagens" : "?q=" & encodeForURL(namingRows.search ?: "") & "&situacao=" & encodeForURL(namingRows.statusFilter ?: "")) & "&pagina=";
</cfscript>
<!doctype html>
<html lang="pt-BR">
<cfinclude template="../../includes/estrutura/head.cfm"/>
<body data-mdb-theme="dark" class="bg-dark-subtle">
    <cfinclude template="../../includes/estrutura/header.cfm"/>
    <main style="margin-top:-55px;">
        <div class="container-fluid px-3 px-md-4 business-page">
            <header class="business-page-header d-flex flex-wrap align-items-start justify-content-between gap-2 mb-3">
                <h1 class="business-page-title mb-0">Direitos de nome</h1>
                <a class="btn btn-sm btn-outline-light" href="https://gorunners.roadrunners.run/admin/comercial/naming-rights" target="_blank" rel="noopener noreferrer">Abrir gestão no GoRunners</a>
            </header>
            <cfoutput>
            <nav class="nav business-tabs mb-3" aria-label="Seções de direitos de nome">
                <a class="nav-link<cfif NOT isHonorees> active</cfif>" href="#grNamingPath#"<cfif NOT isHonorees> aria-current="page"</cfif>>Direitos vendidos</a>
                <a class="nav-link<cfif isHonorees> active</cfif>" href="#grNamingPath#?aba=homenagens"<cfif isHonorees> aria-current="page"</cfif>>Homenagens</a>
            </nav>
            <cfif NOT isHonorees AND arrayLen(namingRows.statusOptions)>
                <form class="business-panel p-3 mb-3 d-flex flex-wrap align-items-end gap-2" method="get" action="#grNamingPath#">
                    <div><label class="form-label mb-1" for="gr-naming-search">Buscar por nome ou pedido</label>
                        <input class="form-control" id="gr-naming-search" name="q" type="search" maxlength="100" value="#encodeForHTMLAttribute(namingRows.search)#"/></div>
                    <div><label class="form-label mb-1" for="gr-naming-status">Situação</label>
                        <select class="form-select" id="gr-naming-status" name="situacao"><option value="">Todas</option>
                            <cfloop array="#namingRows.statusOptions#" item="grNamingStatus"><option value="#encodeForHTMLAttribute(grNamingStatus.id)#"<cfif namingRows.statusFilter EQ grNamingStatus.id> selected</cfif>>#encodeForHTML(grNamingStatus.label)#</option></cfloop>
                        </select></div>
                    <button class="btn btn-sm btn-warning mb-1" type="submit">Filtrar</button>
                </form>
            </cfif>
            <cfif namingRows.status EQ "ready">
                <section class="business-panel p-3" aria-labelledby="gr-naming-list">
                    <h2 class="h5" id="gr-naming-list">#isHonorees ? "Homenagens" : "Direitos vendidos"#</h2>
                    <cfif arrayLen(namingRows.rows)>
                        <div class="table-responsive"><table class="table table-sm business-table align-middle mb-0">
                            <thead><tr><th scope="col">Nome</th><th scope="col">Vigência</th><th scope="col" class="text-end">Áreas</th>
                                <cfif NOT isHonorees><th scope="col">Situação</th><th scope="col" class="text-end">Valor</th></cfif></tr></thead>
                            <tbody><cfloop array="#namingRows.rows#" item="namingEntry">
                                <tr><th scope="row">
                                    <cfif isHonorees>#encodeForHTML(namingEntry.name)#
                                    <cfelse><a href="/administracao/gorunners/?aba=relatorio-pedido&amp;pedido=#encodeForURL(numberFormat(namingEntry.id,'0'))#">#encodeForHTML(namingEntry.namingSponsor ?: ("Pedido " & numberFormat(namingEntry.id,"0")))#</a></cfif>
                                </th><td>#encodeForHTML(namingEntry.starts ?: "—")# a #encodeForHTML(namingEntry.ends ?: "—")#</td>
                                    <td class="text-end">#lsNumberFormat(isHonorees ? namingEntry.areas : namingEntry.namedAreas,",0","pt_BR")#</td>
                                    <cfif NOT isHonorees><td>#encodeForHTML(namingEntry.status)#</td><td class="text-end">#encodeForHTML(lsCurrencyFormat(namingEntry.total,"local","pt_BR"))#</td></cfif>
                                </tr>
                            </cfloop></tbody>
                        </table></div>
                    <cfelse><p class="small text-muted mb-0">Nenhum resultado nesta página.</p></cfif>
                    <cfset grNamingHasNext=isHonorees ? (namingRows.page LT namingRows.pages AND namingRows.page LT 9999) : namingRows.hasNext/>
                    <cfif namingRows.page GT 1 OR grNamingHasNext>
                        <nav class="d-flex flex-wrap align-items-center gap-2 mt-3" aria-label="Páginas dos direitos de nome">
                            <cfif namingRows.page GT 1><a class="btn btn-sm btn-outline-light" href="#encodeForHTMLAttribute(grNamingPage & (namingRows.page-1))#">Anterior</a></cfif>
                            <span class="small text-muted">Página #namingRows.page#</span>
                            <cfif grNamingHasNext><a class="btn btn-sm btn-outline-light" href="#encodeForHTMLAttribute(grNamingPage & (namingRows.page+1))#">Próxima</a></cfif>
                        </nav>
                    </cfif>
                </section>
            <cfelse><p class="alert alert-warning" role="alert">Não foi possível consultar esta lista do GoRunners.</p></cfif>
            </cfoutput>
        </div>
    </main>
    <cfinclude template="../../includes/estrutura/footer.cfm"/>
</body>
</html>
