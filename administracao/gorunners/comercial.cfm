<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfset VARIABLES.theme = "dark"/>
<cfset VARIABLES.template = "/administracao/gorunners/"/>
<cfset VARIABLES.goRunnersAdminTab = "comercial"/>
<cfif NOT listFindNoCase("GET,HEAD", CGI.request_method)>
    <cfheader name="Allow" value="GET, HEAD"/><cfheader statuscode="405"/><cfabort/>
</cfif>
<cfinclude template="../../includes/backend/backend_login.cfm"/>
<cfinclude template="../../includes/backend/require_admin.cfm"/>
<cfinclude template="../../includes/backend/gorunners_admin_access.cfm"/>
<cfif NOT VARIABLES.goRunnersAdminAllowed>
    <cfheader statuscode="403"/><cfcontent reset="true" type="text/plain; charset=utf-8"/>A administração do GoRunners está disponível no contexto global do Business.<cfabort/>
</cfif>
<cfset commerceOverviewData = new administracao.gorunners.CommerceOverview(new ads.gorunners.CommerceClient()).load()/>
<!doctype html>
<html lang="pt-BR">
<cfinclude template="../../includes/estrutura/head.cfm"/>
<body data-mdb-theme="dark" class="bg-dark-subtle">
    <cfinclude template="../../includes/estrutura/header.cfm"/>
    <main style="margin-top: -55px;">
        <div class="business-page container-fluid px-3 px-md-4">
            <header class="business-page-header d-flex flex-wrap justify-content-between align-items-start gap-2 mb-3">
                <h1 class="business-page-title mb-0">Visão comercial</h1>
                <a class="btn btn-sm btn-outline-light" href="https://gorunners.roadrunners.run/admin/comercial/visao-geral"
                   target="_blank" rel="noopener noreferrer">Abrir comercial no GoRunners</a>
            </header>
            <cfif commerceOverviewData.status NEQ "ready">
                <p class="alert alert-warning" role="alert">Não foi possível consultar a visão comercial do GoRunners.
                    <a class="alert-link" href="/administracao/gorunners/comercial.cfm">Tentar novamente</a></p>
            <cfelse>
                <cfset commerceRevenue = commerceOverviewData.revenue/>
                <cfoutput>
                    <dl class="business-kpi-grid mb-3">
                        <div class="business-kpi">
                            <dt class="business-label">Receita de zonas e direitos no mês</dt>
                            <dd class="business-kpi-value mb-0">#encodeForHTML(lsCurrencyFormat(commerceRevenue.current, "local", "pt_BR"))#</dd>
                            <cfif commerceRevenue.previous GT 0>
                                <cfset commerceMonthDelta = round(100 * (commerceRevenue.current - commerceRevenue.previous) / commerceRevenue.previous)/>
                                <dd class="small text-muted mb-0"><cfif commerceMonthDelta GT 0>+</cfif>#lsNumberFormat(commerceMonthDelta, ",0", "pt_BR")#% em relação ao mês anterior</dd>
                            </cfif>
                        </div>
                        <div class="business-kpi">
                            <dt class="business-label">Zonas ativas</dt>
                            <dd class="business-kpi-value mb-0">#lsNumberFormat(commerceOverviewData.activeZones, ",0", "pt_BR")#</dd>
                        </div>
                        <div class="business-kpi">
                            <dt class="business-label">Direitos de nome ativos</dt>
                            <dd class="business-kpi-value mb-0">#lsNumberFormat(commerceOverviewData.activeNamingRights, ",0", "pt_BR")#</dd>
                        </div>
                        <div class="business-kpi">
                            <dt class="business-label">Campanhas ativas</dt>
                            <dd class="business-kpi-value mb-0">#lsNumberFormat(commerceOverviewData.activeCampaigns, ",0", "pt_BR")#</dd>
                        </div>
                        <div class="business-kpi">
                            <dt class="business-label">Pedidos aguardando pagamento</dt>
                            <dd class="business-kpi-value mb-0">#lsNumberFormat(commerceOverviewData.pendingOrders, ",0", "pt_BR")#</dd>
                            <cfif commerceOverviewData.pendingOrders GT 0>
                                <dd class="small mb-0"><a href="/administracao/gorunners/?aba=pedidos&amp;situacao=pending_payment">Ver pedidos pendentes</a></dd>
                            </cfif>
                        </div>
                    </dl>
                    <section class="business-panel mb-3" aria-labelledby="gr-commerce-revenue">
                        <div class="d-flex flex-wrap gap-2 align-items-baseline justify-content-between">
                            <h2 class="h5" id="gr-commerce-revenue">Receita mensal de zonas e direitos</h2>
                            <span class="small text-muted">#encodeForHTML(lsCurrencyFormat(commerceRevenue.total, "local", "pt_BR"))# em 12 meses</span>
                        </div>
                        <cfif commerceRevenue.hasRevenue>
                            <cfset commerceMonths = []/>
                            <cfset commerceZoneSeries = []/>
                            <cfset commerceNamingSeries = []/>
                            <cfloop array="#commerceRevenue.months#" item="commerceMonth">
                                <cfset arrayAppend(commerceMonths, commerceMonth.label)/>
                                <cfset arrayAppend(commerceZoneSeries, commerceMonth.zones)/>
                                <cfset arrayAppend(commerceNamingSeries, commerceMonth.namingRights)/>
                            </cfloop>
                            <cfset commerceChart = {"type":"bar","labels":commerceMonths,"datasets":[
                                {"label":"Zonas patrocinadas","data":commerceZoneSeries},
                                {"label":"Direitos de nome","data":commerceNamingSeries}
                            ]}/>
                            <div class="position-relative">
                                <canvas hidden role="img" aria-label="Receita mensal em reais de zonas patrocinadas e direitos de nome. Os valores estão na tabela abaixo."
                                    data-gorunners-chart="#encodeForHTMLAttribute(serializeJSON(commerceChart))#"></canvas>
                            </div>
                            <details class="mt-2" open>
                                <summary>Ver valores mensais</summary>
                                <div class="table-responsive mt-2" role="region" aria-label="Receita mensal em reais" tabindex="0">
                                    <table class="table table-sm business-table mb-0">
                                        <thead><tr><th scope="col">Mês</th><th scope="col" class="text-end">Zonas patrocinadas</th>
                                            <th scope="col" class="text-end">Direitos de nome</th><th scope="col" class="text-end">Total</th></tr></thead>
                                        <tbody><cfloop array="#commerceRevenue.months#" item="commerceMonth">
                                            <tr>
                                                <th scope="row"><time datetime="#commerceMonth.key#">#commerceMonth.label#</time></th>
                                                <td class="text-end text-nowrap">#encodeForHTML(lsCurrencyFormat(commerceMonth.zones, "local", "pt_BR"))#</td>
                                                <td class="text-end text-nowrap">#encodeForHTML(lsCurrencyFormat(commerceMonth.namingRights, "local", "pt_BR"))#</td>
                                                <td class="text-end text-nowrap">#encodeForHTML(lsCurrencyFormat(commerceMonth.total, "local", "pt_BR"))#</td>
                                            </tr>
                                        </cfloop></tbody>
                                    </table>
                                </div>
                            </details>
                        <cfelse>
                            <p class="small text-muted mb-0">Sem receita registrada para zonas e direitos de nome nos últimos 12 meses.</p>
                        </cfif>
                    </section>
                    <section class="business-panel mb-3" aria-labelledby="gr-commerce-recent">
                        <div class="d-flex flex-wrap gap-2 align-items-start justify-content-between mb-2">
                            <h2 class="h5 mb-0" id="gr-commerce-recent">Últimos pedidos</h2>
                            <a class="btn btn-sm btn-outline-light" href="/administracao/gorunners/?aba=pedidos">Ver todos os pedidos</a>
                        </div>
                        <cfif arrayLen(commerceOverviewData.orders)>
                            <div class="table-responsive" role="region" aria-label="Últimos pedidos comerciais" tabindex="0">
                                <table class="table table-sm business-table align-middle mb-0">
                                    <thead><tr><th scope="col">Pedido</th><th scope="col">Produto</th><th scope="col">Origem</th>
                                        <th scope="col">Situação</th><th scope="col" class="text-end">Valor</th></tr></thead>
                                    <tbody><cfloop array="#commerceOverviewData.orders#" item="commerceRecent">
                                        <cfset commerceOrderNumber = numberFormat(commerceRecent.id, "0")/>
                                        <tr>
                                            <th scope="row">
                                                <a href="https://gorunners.roadrunners.run/admin/comercial/pedidos?order=#commerceOrderNumber#"
                                                   target="_blank" rel="noopener noreferrer">Pedido #commerceOrderNumber#</a>
                                                <cfif len(commerceRecent.sponsor)><span class="d-block">#encodeForHTML(commerceRecent.sponsor)#</span></cfif>
                                                <small class="d-block fw-normal text-muted">
                                                    <time datetime="#encodeForHTMLAttribute(commerceRecent.createdAt)#">#encodeForHTML(commerceRecent.createdLabel)#</time>
                                                    <cfif commerceRecent.areaCount GT 0>
                                                        · #lsNumberFormat(commerceRecent.areaCount, ",0", "pt_BR")# #commerceRecent.areaCount EQ 1 ? "área" : "áreas"#
                                                    </cfif>
                                                </small>
                                            </th>
                                            <td>#encodeForHTML(commerceRecent.product)#</td>
                                            <td>#encodeForHTML(commerceRecent.source)#</td>
                                            <td>#encodeForHTML(commerceRecent.status)#</td>
                                            <td class="text-end text-nowrap">#encodeForHTML(lsCurrencyFormat(commerceRecent.total, "local", "pt_BR"))#</td>
                                        </tr>
                                    </cfloop></tbody>
                                </table>
                            </div>
                        <cfelse>
                            <p class="small text-muted mb-0">Nenhum pedido comercial encontrado.</p>
                        </cfif>
                    </section>
                </cfoutput>
            </cfif>
        </div>
    </main>
    <cfinclude template="../../includes/estrutura/footer.cfm"/>
    <script type="module" src="/assets/js/gorunners-charts.js?v=1"></script>
</body>
</html>
