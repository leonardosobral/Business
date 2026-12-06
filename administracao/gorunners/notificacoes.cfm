<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfset VARIABLES.theme="dark"/>
<cfset VARIABLES.template="/administracao/gorunners/"/>
<cfset VARIABLES.goRunnersAdminTab="notificacoes"/>
<cfif NOT listFindNoCase("GET,HEAD", CGI.request_method)>
    <cfheader name="Allow" value="GET, HEAD"/><cfheader statuscode="405"/><cfabort/>
</cfif>
<cfinclude template="../../includes/backend/backend_login.cfm"/>
<cfinclude template="../../includes/backend/require_admin.cfm"/>
<cfinclude template="../../includes/backend/gorunners_admin_access.cfm"/>
<cfif NOT VARIABLES.goRunnersAdminAllowed>
    <cfheader statuscode="403"/><cfcontent reset="true" type="text/plain; charset=utf-8"/>A administração do GoRunners está disponível no contexto global do Business.<cfabort/>
</cfif>
<cfset grNotifications = new administracao.gorunners.NotificationOperations(new ads.gorunners.CommerceClient()).load()/>
<!doctype html>
<html lang="pt-BR">
<cfinclude template="../../includes/estrutura/head.cfm"/>
<body data-mdb-theme="dark" class="bg-dark-subtle">
    <cfinclude template="../../includes/estrutura/header.cfm"/>
    <main style="margin-top: -55px;">
        <div class="business-page container-fluid px-3 px-md-4">
            <header class="business-page-header d-flex flex-wrap justify-content-between align-items-start gap-2 mb-3">
                <h1 class="business-page-title mb-0">Notificações do GoRunners</h1>
                <a class="btn btn-sm btn-outline-light" href="https://gorunners.roadrunners.run/admin/notifications"
                    target="_blank" rel="noopener noreferrer">Abrir notificações no GoRunners</a>
            </header>
            <cfoutput>
                <cfif grNotifications.status NEQ "ready">
                    <p class="alert alert-warning" role="alert">Não foi possível consultar as notificações do GoRunners.
                        <a class="alert-link" href="/administracao/gorunners/notificacoes.cfm">Tentar novamente</a></p>
                <cfelse>
                    <section class="business-panel mb-3" aria-labelledby="gr-notifications-queue">
                        <h2 class="h5" id="gr-notifications-queue">Fila de processamento</h2>
                        <dl class="business-kpi-grid mb-2">
                            <cfloop array="#grNotifications.queue#" item="grNotificationMetric">
                                <div class="business-kpi"><dt class="business-label">#encodeForHTML(grNotificationMetric.label)#</dt>
                                    <dd class="business-kpi-value mb-0">#lsNumberFormat(grNotificationMetric.value, ",0", "pt_BR")#</dd></div>
                            </cfloop>
                        </dl>
                        <p class="small text-muted mb-0"><cfif len(grNotifications.nextAt)>
                            Próximo agendamento <time datetime="#encodeForHTMLAttribute(grNotifications.nextAt)#">#encodeForHTML(grNotifications.nextLabel)#</time> (Brasília).
                        <cfelse>Nenhum próximo agendamento.</cfif></p>
                    </section>
                    <section class="business-panel mb-3" aria-labelledby="gr-notifications-history">
                        <h2 class="h5" id="gr-notifications-history">Campanhas nos últimos 30 dias</h2>
                        <dl class="business-kpi-grid mb-3">
                            <cfloop array="#grNotifications.metrics#" item="grNotificationMetric">
                                <div class="business-kpi"><dt class="business-label">#encodeForHTML(grNotificationMetric.label)#</dt>
                                    <dd class="business-kpi-value mb-0">#lsNumberFormat(grNotificationMetric.value, ",0", "pt_BR")#</dd></div>
                            </cfloop>
                        </dl>
                        <cfset notificationChart={"type":"bar", "labels":[], "datasets":[
                            {"label":"Criadas", "data":[]},{"label":"Processadas", "data":[]}
                        ]}/>
                        <cfloop array="#grNotifications.daily#" item="grNotificationDay">
                            <cfset arrayAppend(notificationChart.labels, grNotificationDay.label)/>
                            <cfset arrayAppend(notificationChart.datasets[1].data, grNotificationDay.created)/>
                            <cfset arrayAppend(notificationChart.datasets[2].data, grNotificationDay.sent)/>
                        </cfloop>
                        <div class="mb-2"><canvas hidden aria-hidden="true"
                            data-gorunners-chart="#encodeForHTMLAttribute(serializeJSON(notificationChart))#"></canvas></div>
                        <details open>
                            <summary>Campanhas por dia no horário de Brasília</summary>
                            <div class="table-responsive mt-2" role="region" aria-label="Campanhas por dia" tabindex="0">
                                <table class="table table-sm business-table mb-0">
                                    <thead><tr><th scope="col">Dia</th><th scope="col" class="text-end">Criadas</th>
                                        <th scope="col" class="text-end">Processadas</th></tr></thead>
                                    <tbody><cfloop array="#grNotifications.daily#" item="grNotificationDay"><tr>
                                        <th scope="row"><time datetime="#encodeForHTMLAttribute(grNotificationDay.day)#">#encodeForHTML(grNotificationDay.label)#</time></th>
                                        <td class="text-end">#lsNumberFormat(grNotificationDay.created, ",0", "pt_BR")#</td>
                                        <td class="text-end">#lsNumberFormat(grNotificationDay.sent, ",0", "pt_BR")#</td>
                                    </tr></cfloop></tbody>
                                </table>
                            </div>
                        </details>
                    </section>
                    <section class="business-panel mb-3" aria-labelledby="gr-notifications-channels">
                        <h2 class="h5" id="gr-notifications-channels">Processamento por canal</h2>
                        <p class="small text-muted">Destinatários somados por campanha. O histórico registra o processamento e deixa a entrega por destinatário sem confirmação.</p>
                        <cfif arrayLen(grNotifications.channels)>
                            <div class="table-responsive" role="region" aria-labelledby="gr-notifications-channels" tabindex="0">
                                <table class="table table-sm business-table mb-0">
                                    <thead><tr><th scope="col">Canal</th><th scope="col" class="text-end">Campanhas processadas</th>
                                        <th scope="col" class="text-end">Destinatários selecionados</th></tr></thead>
                                    <tbody><cfloop array="#grNotifications.channels#" item="grNotificationChannel"><tr>
                                        <th scope="row">#encodeForHTML(grNotificationChannel.label)#</th>
                                        <td class="text-end">#lsNumberFormat(grNotificationChannel.sent, ",0", "pt_BR")#</td>
                                        <td class="text-end">#lsNumberFormat(grNotificationChannel.recipients, ",0", "pt_BR")#</td>
                                    </tr></cfloop></tbody>
                                </table>
                            </div>
                        <cfelse><p class="small text-muted mb-0">Nenhum canal com processamento no período.</p></cfif>
                    </section>
                </cfif>
            </cfoutput>
        </div>
    </main>
    <cfinclude template="../../includes/estrutura/footer.cfm"/>
    <script type="module" src="/assets/js/gorunners-charts.js?v=1"></script>
</body>
</html>
