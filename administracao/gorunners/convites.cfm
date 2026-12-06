<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfheader name="Referrer-Policy" value="no-referrer"/>
<cfset VARIABLES.theme = "dark"/>
<cfset VARIABLES.template = "/administracao/gorunners/"/>
<cfset VARIABLES.goRunnersAdminTab = "convites"/>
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
inviteOperationsPath = "/administracao/gorunners/convites.cfm";
inviteOperationsShowWaitlist = isSimpleValue(url.aba ?: "") && compare(url.aba ?: "", "espera") EQ 0;
inviteOperationsOriginal = inviteOperationsShowWaitlist ? "waitlist" : "invites";
inviteOperationsRetry = inviteOperationsPath & (inviteOperationsShowWaitlist ? "?aba=espera" : "");
inviteOperationsData = new administracao.gorunners.InviteOperations(new ads.gorunners.CommerceClient()).load();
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
                    <h1 class="business-page-title mb-0">Convites e lista de espera</h1>
                    <a class="btn btn-sm btn-outline-light" href="https://gorunners.roadrunners.run/admin/#inviteOperationsOriginal#"
                       target="_blank" rel="noopener noreferrer">#inviteOperationsShowWaitlist ? "Abrir lista de espera no GoRunners" : "Abrir convites no GoRunners"#</a>
                </header>
                <nav class="nav business-tabs mb-3" aria-label="Convites e lista de espera">
                    <a class="nav-link<cfif NOT inviteOperationsShowWaitlist> active</cfif>" href="#inviteOperationsPath#"
                       <cfif NOT inviteOperationsShowWaitlist>aria-current="page"</cfif>>Convites</a>
                    <a class="nav-link<cfif inviteOperationsShowWaitlist> active</cfif>" href="#inviteOperationsPath#?aba=espera"
                       <cfif inviteOperationsShowWaitlist>aria-current="page"</cfif>>Lista de espera</a>
                </nav>
                <cfif inviteOperationsData.status NEQ "ready">
                    <p class="alert alert-warning" role="alert">Não foi possível consultar os indicadores do GoRunners.
                        <a class="alert-link" href="#encodeForHTMLAttribute(inviteOperationsRetry)#">Tentar novamente</a></p>
                <cfelseif inviteOperationsShowWaitlist>
                    <cfset waitlistMetrics = inviteOperationsData.metrics/>
                    <cfset waitlistKpis = [
                        {key="total", name="Inscrições"}, {key="waiting", name="Na fila"},
                        {key="invited", name="Convidados"}, {key="converted", name="Convertidos"},
                        {key="removed", name="Removidos"}
                    ]/>
                    <section class="mb-3" aria-labelledby="gr-waitlist-metrics">
                        <h2 class="h5" id="gr-waitlist-metrics">Indicadores da lista de espera</h2>
                        <dl class="business-kpi-grid mb-0">
                            <cfloop array="#waitlistKpis#" item="waitlistMetric">
                                <div class="business-kpi">
                                    <dt class="business-label">#waitlistMetric.name#</dt>
                                    <dd class="business-kpi-value mb-0">#lsNumberFormat(waitlistMetrics[waitlistMetric.key], ",0", "pt_BR")#</dd>
                                </div>
                            </cfloop>
                            <div class="business-kpi">
                                <dt class="business-label">Conversão</dt>
                                <dd class="business-kpi-value mb-0">#lsNumberFormat(waitlistMetrics.conversion, ",0.0", "pt_BR")#%</dd>
                            </div>
                            <div class="business-kpi">
                                <dt class="business-label">Tempo médio até o uso do convite</dt>
                                <dd class="business-kpi-value mb-0">
                                    <cfif waitlistMetrics.averageAvailable>#lsNumberFormat(waitlistMetrics.average, ",0.0", "pt_BR")# h<cfelse>—</cfif>
                                </dd>
                            </div>
                        </dl>
                    </section>
                    <section class="business-panel mb-3" aria-labelledby="gr-waitlist-cycle">
                        <h2 class="h5 mb-3" id="gr-waitlist-cycle">Envio de convites</h2>
                        <cfset waitlistCycle = inviteOperationsData.cycle/>
                        <cfif structIsEmpty(waitlistCycle)>
                            <p class="small text-muted mb-0">A programação da fila está indisponível.</p>
                        <cfelse>
                            <dl class="row g-3 mb-0">
                                <div class="col-12 col-sm-6">
                                    <dt>Intervalo entre convites</dt><dd class="mb-0">#lsNumberFormat(waitlistCycle.interval, ",0", "pt_BR")# min</dd>
                                </div>
                                <div class="col-12 col-sm-6">
                                    <dt>Próximo convite regular</dt>
                                    <dd class="mb-0"><cfif len(waitlistCycle.nextAt)>
                                        <time datetime="#encodeForHTMLAttribute(waitlistCycle.nextAt)#">#waitlistCycle.nextLabel#</time> (Brasília)
                                    <cfelse>Sem horário previsto</cfif></dd>
                                </div>
                            </dl>
                        </cfif>
                    </section>
                <cfelse>
                    <section class="business-panel mb-3" aria-labelledby="gr-invite-origin">
                        <h2 class="h5 mb-3" id="gr-invite-origin">Convites por origem</h2>
                        <cfif arrayLen(inviteOperationsData.invites)>
                            <div class="table-responsive" role="region" aria-label="Contagem de convites por origem" tabindex="0">
                                <table class="table table-sm business-table align-middle mb-0">
                                    <thead><tr><th scope="col">Origem</th><th scope="col" class="text-end">Total</th>
                                        <th scope="col" class="text-end">Ativos</th><th scope="col" class="text-end">Expirados</th>
                                        <th scope="col" class="text-end">Esgotados</th><th scope="col" class="text-end">Revogados</th>
                                        <th scope="col" class="text-end">Usos registrados</th>
                                        <th scope="col" class="text-end">Cotas livres nos ativos</th></tr></thead>
                                    <tbody><cfloop array="#inviteOperationsData.invites#" item="inviteOrigin">
                                        <tr><th scope="row">#inviteOrigin.origin#</th>
                                            <td class="text-end">#lsNumberFormat(inviteOrigin.total, ",0", "pt_BR")#</td>
                                            <td class="text-end">#lsNumberFormat(inviteOrigin.active, ",0", "pt_BR")#</td>
                                            <td class="text-end">#lsNumberFormat(inviteOrigin.expired, ",0", "pt_BR")#</td>
                                            <td class="text-end">#lsNumberFormat(inviteOrigin.exhausted, ",0", "pt_BR")#</td>
                                            <td class="text-end">#lsNumberFormat(inviteOrigin.revoked, ",0", "pt_BR")#</td>
                                            <td class="text-end">#lsNumberFormat(inviteOrigin.used, ",0", "pt_BR")#</td>
                                            <td class="text-end">#lsNumberFormat(inviteOrigin.available, ",0", "pt_BR")#</td></tr>
                                    </cfloop></tbody>
                                </table>
                            </div>
                        <cfelse>
                            <p class="small text-muted mb-0">Nenhum convite registrado.</p>
                        </cfif>
                    </section>
                </cfif>
            </cfoutput>
        </div>
    </main>
    <cfinclude template="../../includes/estrutura/footer.cfm"/>
</body>
</html>
