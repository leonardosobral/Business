<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfheader name="Referrer-Policy" value="no-referrer"/>
<cfset VARIABLES.theme = "dark"/>
<cfset VARIABLES.template = "/administracao/gorunners/"/>
<cfset VARIABLES.goRunnersAdminTab = "auditoria"/>
<cfif NOT listFindNoCase("GET,HEAD", CGI.request_method)>
    <cfheader name="Allow" value="GET, HEAD"/><cfheader statuscode="405"/><cfabort/>
</cfif>
<cfinclude template="../../includes/backend/backend_login.cfm"/>
<cfinclude template="../../includes/backend/require_admin.cfm"/>
<cfinclude template="../../includes/backend/gorunners_admin_access.cfm"/>
<cfif NOT VARIABLES.goRunnersAdminAllowed>
    <cfheader statuscode="403"/><cfcontent reset="true" type="text/plain; charset=utf-8"/>A auditoria do GoRunners está disponível no contexto global do Business.<cfabort/>
</cfif>
<cfscript>
grAuditPath = "/administracao/gorunners/auditoria.cfm";
grAudit = {status="unavailable", filters={}, canonicalQuery=""};
grAuditChoices = {};
try {
    grAuditActor = new administracao.gorunners.BusinessActorProof().verifiedActor(SESSION, REQUEST.businessIdentity);
    if (structIsEmpty(grAuditActor)) {
        grAudit.status = "forbidden";
    } else {
        grAuditView = new administracao.gorunners.AdminAuditView(new ads.gorunners.CommerceClient());
        grAuditChoices = grAuditView.filterOptions();
        grAudit = grAuditView.load(url, grAuditActor);
    }
} catch (any unavailable) {}
grAuditFields = [
    {key="action_type", label="Tipo de ação"},
    {key="actor_role", label="Papel do operador"},
    {key="outcome", label="Resultado"}
];
grAuditMessages = {
    invalid={code=400, text="Confira o número do evento, as opções de filtro e o período."},
    forbidden={code=403, text="A consulta à auditoria exige uma conta de superadministrador no GoRunners."},
    unavailable={code=503, text="Não foi possível consultar a auditoria do GoRunners agora."}
};
grAuditCurrentUrl = grAuditPath & (len(grAudit.canonicalQuery) ? "?" & grAudit.canonicalQuery : "");
if (grAudit.status NEQ "ready") cfheader(statuscode=grAuditMessages[grAudit.status].code);
</cfscript>
<!doctype html>
<html lang="pt-BR">
<cfinclude template="../../includes/estrutura/head.cfm"/>
<body data-mdb-theme="dark" class="bg-dark-subtle">
    <cfinclude template="../../includes/estrutura/header.cfm"/>
    <main style="margin-top: -55px;">
        <div class="business-page container-fluid px-3 px-md-4">
            <header class="business-page-header d-flex flex-wrap justify-content-between align-items-start gap-2 mb-3">
                <h1 class="business-page-title mb-0">Auditoria do GoRunners</h1>
                <a class="btn btn-sm btn-outline-light" href="https://gorunners.roadrunners.run/admin/audit"
                    target="_blank" rel="noopener noreferrer">Abrir auditoria no GoRunners</a>
            </header>
            <cfoutput>
                <cfif grAudit.status NEQ "ready">
                    <p class="alert alert-warning" role="alert">
                        #encodeForHTML(grAuditMessages[grAudit.status].text)#
                        <cfif grAudit.status EQ "unavailable">
                            <a class="alert-link" href="#encodeForHTMLAttribute(grAuditCurrentUrl)#">Tentar novamente</a>
                        </cfif>
                    </p>
                </cfif>
                <cfif grAudit.status NEQ "forbidden" AND NOT structIsEmpty(grAuditChoices)>
                    <form class="business-panel mb-3" method="get" action="#grAuditPath#" aria-label="Filtrar eventos da auditoria">
                        <div class="row g-3 align-items-end">
                            <div class="col-12 col-sm-6 col-xl-2">
                                <label for="gr-audit-event" class="form-label">Número do evento</label>
                                <input id="gr-audit-event" name="event_id" class="form-control" type="text" inputmode="numeric"
                                    maxlength="19" pattern="[1-9][0-9]{0,18}" value="#encodeForHTMLAttribute(grAudit.filters.event_id ?: '')#">
                            </div>
                            <cfloop array="#grAuditFields#" item="grAuditField">
                                <div class="col-12 col-sm-6 col-xl-2">
                                    <label for="gr-audit-#grAuditField.key#" class="form-label">#encodeForHTML(grAuditField.label)#</label>
                                    <select id="gr-audit-#grAuditField.key#" name="#grAuditField.key#" class="form-select">
                                        <option value="">Todos</option>
                                        <cfloop array="#grAuditChoices[grAuditField.key]#" item="grAuditOption">
                                            <option value="#encodeForHTMLAttribute(grAuditOption.key)#"<cfif compare(grAudit.filters[grAuditField.key] ?: "", grAuditOption.key) EQ 0> selected</cfif>>
                                                #encodeForHTML(grAuditOption.label)#
                                            </option>
                                        </cfloop>
                                    </select>
                                </div>
                            </cfloop>
                            <div class="col-6 col-xl-2">
                                <label for="gr-audit-from" class="form-label">De</label>
                                <input id="gr-audit-from" name="from" type="date" class="form-control" value="#encodeForHTMLAttribute(grAudit.filters.from ?: '')#">
                            </div>
                            <div class="col-6 col-xl-2">
                                <label for="gr-audit-to" class="form-label">Até</label>
                                <input id="gr-audit-to" name="to" type="date" class="form-control" value="#encodeForHTMLAttribute(grAudit.filters.to ?: '')#">
                            </div>
                        </div>
                        <div class="d-flex flex-wrap align-items-center gap-2 mt-3">
                            <button class="btn btn-sm btn-warning" type="submit">Filtrar</button>
                            <a class="btn btn-sm btn-outline-light" href="#grAuditPath#">Limpar filtros</a>
                        </div>
                    </form>
                </cfif>
                <cfif grAudit.status EQ "ready">
                    <section class="business-panel" aria-labelledby="gr-audit-history">
                        <h2 class="h5 mb-3" id="gr-audit-history">Eventos de auditoria</h2>
                        <cfif arrayLen(grAudit.rows)>
                            <div class="table-responsive" role="region" aria-label="Eventos de auditoria" tabindex="0">
                                <table class="table table-sm business-table align-middle mb-0">
                                    <thead><tr><th scope="col">Evento</th><th scope="col">Data e hora (Brasília)</th><th scope="col">Tipo de ação</th>
                                        <th scope="col">Papel do operador</th><th scope="col">Resultado</th><th scope="col">Tipo de alvo</th></tr></thead>
                                    <tbody><cfloop array="#grAudit.rows#" item="grAuditRow">
                                        <tr>
                                            <th scope="row"><a href="#encodeForHTMLAttribute(grAuditPath & '?event_id=' & grAuditRow.id)#">#encodeForHTML(grAuditRow.id)#</a></th>
                                            <td class="text-nowrap"><time datetime="#encodeForHTMLAttribute(grAuditRow.iso)#">#encodeForHTML(grAuditRow.occurred)#</time></td>
                                            <td>#encodeForHTML(grAuditRow.action)#</td><td>#encodeForHTML(grAuditRow.actor)#</td>
                                            <td>#encodeForHTML(grAuditRow.outcome)#</td><td>#encodeForHTML(grAuditRow.target)#</td>
                                        </tr>
                                    </cfloop></tbody>
                                </table>
                            </div>
                        <cfelse>
                            <p class="text-muted mb-0">Nenhum evento encontrado para os filtros selecionados.</p>
                        </cfif>
                        <cfif len(grAudit.filters.before_id) OR grAudit.hasMore>
                            <nav class="d-flex flex-wrap gap-2 mt-3" aria-label="Páginas da auditoria">
                                <cfif len(grAudit.filters.before_id)>
                                    <a class="btn btn-sm btn-outline-light" href="#encodeForHTMLAttribute(grAuditPath & (len(grAudit.firstQuery) ? '?' & grAudit.firstQuery : ''))#">Voltar à primeira página</a>
                                </cfif>
                                <cfif grAudit.hasMore>
                                    <a class="btn btn-sm btn-outline-light" href="#encodeForHTMLAttribute(grAuditPath & '?' & grAudit.nextQuery)#">Eventos anteriores</a>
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
