<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfheader name="Referrer-Policy" value="no-referrer"/>
<cfset VARIABLES.theme = "dark"/>
<cfset VARIABLES.template = "/administracao/gorunners/"/>
<cfset VARIABLES.goRunnersAdminTab = "backlog"/>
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
grBacklog = {status="unavailable"};
try {
    grBacklogActor = new administracao.gorunners.BusinessActorProof().verifiedActor(SESSION, REQUEST.businessIdentity);
    if (structIsEmpty(grBacklogActor)) {
        grBacklog.status = "forbidden";
    } else {
        grBacklog = new administracao.gorunners.AdminBacklogView(new ads.gorunners.CommerceClient()).load(grBacklogActor);
    }
} catch (any unavailable) {}
if (grBacklog.status EQ "forbidden") {
    cfheader(statuscode=403);
} else if (grBacklog.status NEQ "ready") {
    cfheader(statuscode=503);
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
                <h1 class="business-page-title mb-0">Backlog do GoRunners</h1>
                <a class="btn btn-sm btn-outline-light" href="https://gorunners.roadrunners.run/admin/backlog"
                    target="_blank" rel="noopener noreferrer">Abrir quadro no GoRunners</a>
            </header>
            <cfoutput>
                <cfif grBacklog.status EQ "forbidden">
                    <p class="alert alert-warning" role="alert">A consulta ao backlog exige uma conta de superadministrador no GoRunners.</p>
                <cfelseif grBacklog.status NEQ "ready">
                    <p class="alert alert-warning" role="alert">Não foi possível consultar o backlog do GoRunners agora.
                        <a class="alert-link" href="/administracao/gorunners/backlog.cfm">Tentar novamente</a></p>
                <cfelse>
                    <p class="small text-muted mb-3">#lsNumberFormat(grBacklog.total, ",0", "pt_BR")# #grBacklog.total EQ 1 ? "cartão" : "cartões"#</p>
                    <div class="overflow-auto pb-3" role="region" tabindex="0" aria-label="Quadro de backlog por etapa">
                        <div class="d-flex align-items-start gap-3">
                            <cfloop array="#grBacklog.columns#" item="grBacklogColumn">
                                <section class="business-panel" style="flex: 1 0 13.75rem; min-width: 13.75rem;"
                                    aria-labelledby="gr-backlog-#grBacklogColumn.key#">
                                    <h2 class="h6 d-flex justify-content-between gap-2 mb-3" id="gr-backlog-#grBacklogColumn.key#">
                                        #encodeForHTML(grBacklogColumn.label)#
                                        <span class="small text-muted">#lsNumberFormat(grBacklogColumn.count, ",0", "pt_BR")#</span>
                                    </h2>
                                    <cfif arrayLen(grBacklogColumn.items)>
                                        <ol class="list-unstyled mb-0">
                                            <cfloop array="#grBacklogColumn.items#" item="grBacklogCard">
                                                <li class="py-3 border-top">
                                                    <p class="fw-semibold text-break mb-1">#encodeForHTML(grBacklogCard.title)#</p>
                                                    <small class="d-block text-muted">#encodeForHTML(grBacklogCard.priority)# · #grBacklogCard.saved ? "Etapa salva" : "Etapa padrão"#</small>
                                                </li>
                                            </cfloop>
                                        </ol>
                                    <cfelse>
                                        <p class="small text-muted mb-0">Nenhum cartão nesta etapa.</p>
                                    </cfif>
                                </section>
                            </cfloop>
                        </div>
                    </div>
                </cfif>
            </cfoutput>
        </div>
    </main>
    <cfinclude template="../../includes/estrutura/footer.cfm"/>
</body>
</html>
