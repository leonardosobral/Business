<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfset VARIABLES.theme="dark"/>
<cfset VARIABLES.template="/administracao/gorunners/"/>
<cfset VARIABLES.goRunnersAdminTab="ferramentas-importacao"/>
<cfif NOT listFindNoCase("GET,HEAD",CGI.request_method)>
    <cfheader name="Allow" value="GET, HEAD"/><cfheader statuscode="405"/><cfabort/>
</cfif>
<cfinclude template="../../includes/backend/backend_login.cfm"/>
<cfinclude template="../../includes/backend/require_admin.cfm"/>
<cfinclude template="../../includes/backend/gorunners_admin_access.cfm"/>
<cfif NOT VARIABLES.goRunnersAdminAllowed>
    <cfheader statuscode="403"/><cfcontent reset="true" type="text/plain; charset=utf-8"/>A administração do GoRunners está disponível no contexto global do Business.<cfabort/>
</cfif>
<cfscript>
grImportTools={status="unavailable",days=30};
grImportToolsPath="/administracao/gorunners/ferramentas-importacao.cfm";
try {
    grImportActor=new administracao.gorunners.BusinessActorProof().verifiedActor(SESSION,REQUEST.businessIdentity);
    grImportTools=new administracao.gorunners.ImportToolsView(new ads.gorunners.CommerceClient()).load(url.dias ?: "30",grImportActor);
} catch (any unavailable) {}
if (grImportTools.status EQ "forbidden") cfheader(statuscode=403);
if (grImportTools.status EQ "unavailable") cfheader(statuscode=503);
</cfscript>
<!doctype html>
<html lang="pt-BR">
<cfinclude template="../../includes/estrutura/head.cfm"/>
<body data-mdb-theme="dark" class="bg-dark-subtle">
    <cfinclude template="../../includes/estrutura/header.cfm"/>
    <main style="margin-top: -55px;">
        <div class="business-page container-fluid px-3 px-md-4">
            <header class="business-page-header d-flex flex-wrap justify-content-between align-items-start gap-2 mb-3">
                <h1 class="business-page-title mb-0">Ferramentas de importação</h1>
                <div class="d-flex flex-wrap gap-2">
                    <a class="btn btn-sm btn-outline-light" href="/administracao/gorunners/importacoes.cfm">Saúde das importações</a>
                    <a class="btn btn-sm btn-outline-light" href="https://gorunners.roadrunners.run/admin/import"
                        target="_blank" rel="noopener noreferrer">Abrir ferramentas no GoRunners</a>
                </div>
            </header>
            <cfoutput>
                <cfif grImportTools.status EQ "forbidden">
                    <p class="alert alert-warning" role="alert">Esta consulta exige uma conta vinculada de superadministrador no GoRunners.</p>
                <cfelseif grImportTools.status NEQ "ready">
                    <p class="alert alert-warning" role="alert">Não foi possível consultar as ferramentas de importação.
                        <a class="alert-link" href="#grImportToolsPath#?dias=#grImportTools.days#">Tentar novamente</a></p>
                <cfelse>
                    <div class="d-flex flex-wrap justify-content-between align-items-center gap-2 mb-3">
                        <span class="small text-muted">Consulta de <time datetime="#encodeForHTMLAttribute(grImportTools.updated.iso)#">#encodeForHTML(grImportTools.updated.label)#</time> (Brasília)</span>
                        <nav class="d-flex flex-wrap gap-2" aria-label="Período dos indicadores de importação">
                            <cfloop list="7,30,90" index="grImportDays">
                                <a class="btn btn-sm <cfif grImportTools.days EQ grImportDays>btn-warning<cfelse>btn-outline-light</cfif>"
                                    href="#grImportToolsPath#?dias=#grImportDays#"<cfif grImportTools.days EQ grImportDays> aria-current="page"</cfif>>#grImportDays# dias</a>
                            </cfloop>
                        </nav>
                    </div>
                    <section class="business-panel mb-3" aria-labelledby="gr-backfill-heading">
                        <h2 id="gr-backfill-heading" class="h5">Histórico do RunnerHub</h2>
                        <p class="small text-muted">Atividades com início no período, em UTC. A elegibilidade considera atividades com GPS que ainda aguardam processamento.</p>
                        <dl class="business-kpi-grid mb-0">
                            <cfloop array="#grImportTools.backfill#" item="grImportMetric">
                                <div class="business-kpi"><dt class="business-label">#encodeForHTML(grImportMetric.label)#</dt>
                                    <dd class="business-kpi-value mb-0">#lsNumberFormat(grImportMetric.value,",0","pt_BR")#</dd></div>
                            </cfloop>
                        </dl>
                    </section>
                    <section class="business-panel mb-3" aria-labelledby="gr-reimport-heading">
                        <h2 id="gr-reimport-heading" class="h5">Pesquisa de reimportação</h2>
                        <dl class="business-kpi-grid mb-0">
                            <cfloop array="#grImportTools.history#" item="grImportMetric">
                                <div class="business-kpi"><dt class="business-label">#encodeForHTML(grImportMetric.label)#</dt>
                                    <dd class="business-kpi-value mb-0">#lsNumberFormat(grImportMetric.value,",0","pt_BR")#</dd></div>
                            </cfloop>
                        </dl>
                    </section>
                    <section class="business-panel mb-3" aria-labelledby="gr-geo-status-heading">
                        <h2 id="gr-geo-status-heading" class="h5">Resolução geográfica dos territórios</h2>
                        <dl class="business-kpi-grid mb-3">
                            <cfloop array="#grImportTools.geography#" item="grImportMetric">
                                <div class="business-kpi"><dt class="business-label">#encodeForHTML(grImportMetric.label)#</dt>
                                    <dd class="business-kpi-value mb-0">#lsNumberFormat(grImportMetric.value,",0","pt_BR")#</dd></div>
                            </cfloop>
                        </dl>
                        <dl class="row small mb-0">
                            <dt class="col-6 col-md-4">Agendador</dt><dd class="col-6 col-md-8">#grImportTools.enabled ? "Ativo" : "Desativado"#</dd>
                            <dt class="col-6 col-md-4">Execução</dt><dd class="col-6 col-md-8">#grImportTools.running ? "Em andamento" : "Em espera"#</dd>
                            <dt class="col-6 col-md-4">Intervalo</dt><dd class="col-6 col-md-8">#lsNumberFormat(grImportTools.interval,fix(grImportTools.interval) EQ grImportTools.interval ? ",0" : ",0.0","pt_BR")# h</dd>
                            <dt class="col-6 col-md-4">Última execução</dt><dd class="col-6 col-md-8"><cfif len(grImportTools.last.iso)><time datetime="#encodeForHTMLAttribute(grImportTools.last.iso)#">#encodeForHTML(grImportTools.last.label)#</time><cfelse>—</cfif></dd>
                            <dt class="col-6 col-md-4">Próxima execução</dt><dd class="col-6 col-md-8"><cfif len(grImportTools.next.iso)><time datetime="#encodeForHTMLAttribute(grImportTools.next.iso)#">#encodeForHTML(grImportTools.next.label)#</time><cfelse>—</cfif></dd>
                            <dt class="col-6 col-md-4">Último ciclo</dt><dd class="col-6 col-md-8"><cfif isNumeric(grImportTools.lastResolved) AND isNumeric(grImportTools.lastSkipped)>#lsNumberFormat(grImportTools.lastResolved,",0","pt_BR")# resolvidos · #lsNumberFormat(grImportTools.lastSkipped,",0","pt_BR")# ignorados<cfelse>—</cfif></dd>
                            <dt class="col-6 col-md-4">Falha registrada</dt><dd class="col-6 col-md-8">#grImportTools.hasError ? "Sim" : "Não"#</dd>
                        </dl>
                    </section>
                </cfif>
            </cfoutput>
        </div>
    </main>
    <cfinclude template="../../includes/estrutura/footer.cfm"/>
</body>
</html>
