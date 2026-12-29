<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfheader name="Referrer-Policy" value="no-referrer"/>
<cfset VARIABLES.template = "/administracao/gorunners/"/>
<cfset VARIABLES.goRunnersAdminTab = "lancamento"/>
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
grLaunch = {status="unavailable"};
try {
    grLaunchActor = new administracao.gorunners.BusinessActorProof().verifiedActor(SESSION, REQUEST.businessIdentity);
    if (structIsEmpty(grLaunchActor)) {
        grLaunch.status = "forbidden";
    } else {
        grLaunch = new administracao.gorunners.LaunchPlanView(new ads.gorunners.CommerceClient()).load(grLaunchActor);
    }
} catch (any unavailable) {}
if (grLaunch.status EQ "forbidden") {
    cfheader(statuscode=403);
} else if (grLaunch.status NEQ "ready") {
    cfheader(statuscode=503);
}
</cfscript>
<!doctype html>
<cfinclude template="/includes/estrutura/business_html.cfm"/>
<cfinclude template="../../includes/estrutura/head.cfm"/>
<body class="business-body">
    <cfinclude template="../../includes/estrutura/header.cfm"/>
    <main style="margin-top: -55px;">
        <div class="business-page runpro-main-content">
            <header class="business-page-header d-flex flex-wrap justify-content-between align-items-start gap-2 mb-3">
                <h1 class="business-page-title mb-0">Plano de lançamento</h1>
                <a class="btn btn-sm btn-outline-light" href="https://gorunners.roadrunners.run/admin/launch"
                    target="_blank" rel="noopener noreferrer">Abrir plano no GoRunners</a>
            </header>
            <cfoutput>
                <cfif grLaunch.status EQ "forbidden">
                    <p class="alert alert-warning" role="alert">A consulta ao plano de lançamento exige uma conta de superadministrador no GoRunners.</p>
                <cfelseif grLaunch.status NEQ "ready">
                    <p class="alert alert-warning" role="alert">Não foi possível consultar o plano de lançamento agora.
                        <a class="alert-link" href="/administracao/gorunners/lancamento.cfm">Tentar novamente</a></p>
                <cfelse>
                    <section class="business-panel mb-3" aria-labelledby="gr-launch-progress">
                        <h2 class="h5" id="gr-launch-progress">Progresso do lançamento</h2>
                        <progress class="w-100 mb-3" style="accent-color: var(--business-light-link, var(--mdb-warning));" aria-labelledby="gr-launch-progress"
                            value="#numberFormat(grLaunch.counts.checked, '0')#" max="#numberFormat(grLaunch.counts.total, '0')#"></progress>
                        <dl class="row g-2 mb-0">
                            <div class="col"><dt>Itens concluídos</dt><dd class="mb-0">#lsNumberFormat(grLaunch.counts.checked, ",0", "pt_BR")# de #lsNumberFormat(grLaunch.counts.total, ",0", "pt_BR")#</dd></div>
                            <div class="col"><dt>Pendências críticas</dt><dd class="mb-0<cfif grLaunch.counts.criticalPending> text-danger</cfif>">#lsNumberFormat(grLaunch.counts.criticalPending, ",0", "pt_BR")#</dd></div>
                        </dl>
                    </section>
                    <div class="row g-3">
                        <cfloop array="#grLaunch.sections#" item="grLaunchSection">
                            <div class="col-12 col-xl-6">
                                <section class="business-panel h-100" aria-labelledby="gr-launch-#grLaunchSection.key#">
                                    <div class="d-flex flex-wrap justify-content-between align-items-baseline gap-2 mb-2">
                                        <h2 class="h5 mb-0" id="gr-launch-#grLaunchSection.key#">#encodeForHTML(grLaunchSection.title)#</h2>
                                        <p class="small text-muted mb-0">#lsNumberFormat(grLaunchSection.counts.checked, ",0", "pt_BR")# de #lsNumberFormat(grLaunchSection.counts.total, ",0", "pt_BR")# concluídos</p>
                                    </div>
                                    <ul class="list-unstyled mb-0">
                                        <cfloop array="#grLaunchSection.items#" item="grLaunchItem">
                                            <li class="d-flex flex-wrap align-items-baseline justify-content-between gap-2 py-2 border-bottom">
                                                <span>#encodeForHTML(grLaunchItem.label)#</span>
                                                <cfif grLaunchItem.checked><span class="small text-success">Concluído</span>
                                                <cfelseif grLaunchItem.critical><span class="small text-danger">Pendente crítico</span>
                                                <cfelse><span class="small text-muted">Pendente</span></cfif>
                                            </li>
                                        </cfloop>
                                    </ul>
                                    <cfif grLaunchSection.custom.total>
                                        <p class="small text-muted mt-3 mb-0">Itens personalizados
                                            <strong>#lsNumberFormat(grLaunchSection.custom.checked, ",0", "pt_BR")# de #lsNumberFormat(grLaunchSection.custom.total, ",0", "pt_BR")# concluídos</strong>
                                            <cfif grLaunchSection.custom.criticalPending>
                                                <span class="text-danger">· #lsNumberFormat(grLaunchSection.custom.criticalPending, ",0", "pt_BR")# com pendência crítica</span>
                                            </cfif>
                                        </p>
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
