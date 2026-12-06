<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfheader name="Referrer-Policy" value="no-referrer"/>
<cfset VARIABLES.theme = "dark"/>
<cfset VARIABLES.template = "/administracao/gorunners/"/>
<cfset VARIABLES.goRunnersAdminTab = "integracao"/>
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
integrationPath = "/administracao/gorunners/integracao.cfm";
integrationIsOperations = isSimpleValue(url.aba ?: "") && compare(url.aba ?: "", "operacao") EQ 0;
integrationCatalog = {state="unavailable"};
integrationOperations = {state="unavailable", days=30};
try {
    integrationApi = new ads.gorunners.CommerceClient();
    if (integrationIsOperations) {
        integrationOperations = new administracao.gorunners.CommerceIntegrationOperations(integrationApi).load(url.dias ?: "30");
    } else {
        integrationCatalog = new administracao.gorunners.CommerceIntegration(integrationApi).load();
    }
} catch (any unavailable) {}
</cfscript>
<!doctype html>
<html lang="pt-BR">
<cfinclude template="../../includes/estrutura/head.cfm"/>
<body data-mdb-theme="dark" class="bg-dark-subtle">
    <cfinclude template="../../includes/estrutura/header.cfm"/>
    <main style="margin-top: -55px;">
        <div class="business-page container-fluid px-3 px-md-4">
            <header class="business-page-header mb-3 d-flex flex-wrap align-items-start justify-content-between gap-2">
                <h1 class="business-page-title mb-0">Integração comercial</h1>
                <div class="d-flex flex-wrap gap-2">
                    <a class="btn btn-sm btn-outline-light" href="https://gorunners.roadrunners.run/api/commerce/v1/docs"
                       target="_blank" rel="noopener noreferrer">Documentação da API</a>
                    <a class="btn btn-sm btn-outline-light" href="https://gorunners.roadrunners.run/admin/comercial/integracao"
                       target="_blank" rel="noopener noreferrer">Chaves e webhooks no GoRunners</a>
                </div>
            </header>
            <cfoutput>
                <nav class="nav business-tabs mb-3" aria-label="Integração comercial">
                    <a class="nav-link<cfif NOT integrationIsOperations> active</cfif>" href="#integrationPath#"
                        <cfif NOT integrationIsOperations>aria-current="page"</cfif>>Catálogo e preços</a>
                    <a class="nav-link<cfif integrationIsOperations> active</cfif>" href="#integrationPath#?aba=operacao"
                        <cfif integrationIsOperations>aria-current="page"</cfif>>Operação</a>
                </nav>
            </cfoutput>
            <cfif integrationIsOperations>
                <cfoutput>
                    <form class="business-panel mb-3 d-flex flex-wrap gap-2 align-items-end" method="get" action="#integrationPath#">
                        <input type="hidden" name="aba" value="operacao">
                        <div>
                            <label class="form-label mb-1" for="gr-integration-days">Período de entregas</label>
                            <select class="form-select" id="gr-integration-days" name="dias">
                                <cfloop array="#[7, 30, 90]#" item="integrationWindow">
                                    <option value="#integrationWindow#"<cfif integrationOperations.days EQ integrationWindow> selected</cfif>>#integrationWindow# dias</option>
                                </cfloop>
                            </select>
                        </div>
                        <button class="btn btn-sm btn-warning mb-1" type="submit">Consultar</button>
                    </form>
                    <cfif integrationOperations.state NEQ "ready">
                        <p class="alert alert-warning" role="alert">
                            <cfif integrationOperations.state EQ "unconfigured">
                                A conexão comercial com o GoRunners ainda precisa ser configurada no servidor.
                            <cfelse>
                                Não foi possível consultar a operação da integração comercial.
                                <a class="alert-link" href="#integrationPath#?aba=operacao&amp;dias=#integrationOperations.days#">Tentar novamente</a>
                            </cfif>
                        </p>
                    <cfelse>
                        <cfset integrationKey = integrationOperations.key/>
                        <cfset integrationDeliveries = integrationOperations.deliveries/>
                        <section class="business-panel mb-3" aria-labelledby="gr-integration-key">
                            <h2 class="h5 mb-3" id="gr-integration-key">Chave da integração</h2>
                            <dl class="row g-3 mb-0">
                                <div class="col-6 col-xl-3"><dt>Ambiente</dt><dd class="mb-0">#encodeForHTML(integrationKey.environment)#</dd></div>
                                <div class="col-6 col-xl-3"><dt>Situação</dt><dd class="text-success mb-0">Ativa</dd></div>
                                <div class="col-6 col-xl-3"><dt>Webhook</dt><dd class="mb-0">#integrationKey.webhookConfigured ? "Configurado" : "Sem configuração"#</dd></div>
                                <div class="col-6 col-xl-3">
                                    <dt>Último uso (Brasília)</dt>
                                    <dd class="mb-0">
                                        <cfif structIsEmpty(integrationKey.lastUsed)>Sem uso registrado
                                        <cfelse><time datetime="#encodeForHTMLAttribute(integrationKey.lastUsed.iso)#">#encodeForHTML(integrationKey.lastUsed.label)#</time></cfif>
                                    </dd>
                                </div>
                                <div class="col-12">
                                    <dt>Escopos</dt>
                                    <dd class="mb-0">
                                        <cfif arrayLen(integrationKey.scopes)>
                                            <ul class="list-unstyled d-flex flex-wrap gap-2 mb-0">
                                                <cfloop array="#integrationKey.scopes#" item="integrationScope">
                                                    <li><code class="text-break">#encodeForHTML(integrationScope)#</code></li>
                                                </cfloop>
                                            </ul>
                                        <cfelse>Sem escopos informados</cfif>
                                    </dd>
                                </div>
                            </dl>
                        </section>
                        <section class="mb-3" aria-labelledby="gr-integration-deliveries">
                            <h2 class="h5" id="gr-integration-deliveries">Entregas de webhook no período</h2>
                            <dl class="business-kpi-grid mb-0">
                                <div class="business-kpi"><dt class="business-label">Total</dt><dd class="business-kpi-value mb-0">#lsNumberFormat(integrationDeliveries.total, ",0", "pt_BR")#</dd></div>
                                <div class="business-kpi"><dt class="business-label">Pendentes</dt><dd class="business-kpi-value mb-0">#lsNumberFormat(integrationDeliveries.counts.pending, ",0", "pt_BR")#</dd></div>
                                <div class="business-kpi"><dt class="business-label">Entregues</dt><dd class="business-kpi-value mb-0">#lsNumberFormat(integrationDeliveries.counts.delivered, ",0", "pt_BR")#</dd></div>
                                <div class="business-kpi"><dt class="business-label">Falhas</dt><dd class="business-kpi-value mb-0">#lsNumberFormat(integrationDeliveries.counts.failed, ",0", "pt_BR")#</dd></div>
                            </dl>
                        </section>
                        <section class="business-panel mb-3" aria-labelledby="gr-integration-queue">
                            <h2 class="h5 mb-3" id="gr-integration-queue">Fila atual de webhooks</h2>
                            <dl class="row g-3 mb-0">
                                <div class="col-6"><dt>Pendentes na fila</dt><dd class="mb-0">#lsNumberFormat(integrationDeliveries.queue.pending, ",0", "pt_BR")#</dd></div>
                                <div class="col-6"><dt>Com envio previsto até agora</dt><dd class="mb-0">#lsNumberFormat(integrationDeliveries.queue.due, ",0", "pt_BR")#</dd></div>
                            </dl>
                        </section>
                        <section class="business-panel" aria-labelledby="gr-integration-daily">
                            <h2 class="h5 mb-3" id="gr-integration-daily">Entregas por dia</h2>
                            <cfif integrationDeliveries.total>
                                <div class="position-relative">
                                    <canvas hidden role="img" aria-label="Entregas de webhook por dia em horário de Brasília. Consulte os valores na tabela."
                                        data-gorunners-chart="#encodeForHTMLAttribute(serializeJSON(integrationDeliveries.chart))#"></canvas>
                                </div>
                            </cfif>
                            <details class="mt-2" open>
                                <summary>Ver valores diários</summary>
                                <div class="table-responsive mt-2" role="region" aria-label="Entregas diárias de webhook" tabindex="0">
                                    <table class="table table-sm business-table mb-0">
                                        <thead><tr><th scope="col">Dia (Brasília)</th><th scope="col" class="text-end">Pendentes</th>
                                            <th scope="col" class="text-end">Entregues</th><th scope="col" class="text-end">Falhas</th></tr></thead>
                                        <tbody><cfloop array="#integrationDeliveries.daily#" item="integrationDay">
                                            <tr>
                                                <th scope="row"><time datetime="#encodeForHTMLAttribute(integrationDay.day)#">#encodeForHTML(integrationDay.label)#</time></th>
                                                <td class="text-end">#lsNumberFormat(integrationDay.pending, ",0", "pt_BR")#</td>
                                                <td class="text-end">#lsNumberFormat(integrationDay.delivered, ",0", "pt_BR")#</td>
                                                <td class="text-end">#lsNumberFormat(integrationDay.failed, ",0", "pt_BR")#</td>
                                            </tr>
                                        </cfloop></tbody>
                                    </table>
                                </div>
                            </details>
                        </section>
                    </cfif>
                </cfoutput>
            <cfelseif integrationCatalog.state EQ "ready">
                <cfoutput>
                    <section class="business-panel mb-3" aria-labelledby="gr-commerce-link-heading">
                        <h2 id="gr-commerce-link-heading" class="h5 mb-3">Conexão com o GoRunners</h2>
                        <dl class="row g-3 mb-0">
                            <div class="col-12 col-sm-6 col-lg-3"><dt>Catálogo</dt><dd class="text-success mb-0">Disponível</dd></div>
                            <div class="col-12 col-sm-6 col-lg-3"><dt>Tabela de preços</dt><dd class="mb-0">Versão #numberFormat(integrationCatalog.version, "0")#</dd></div>
                            <div class="col-12 col-sm-6 col-lg-3"><dt>Validade da cotação</dt><dd class="mb-0">#numberFormat(integrationCatalog.quoteMinutes, "0")# min</dd></div>
                            <div class="col-12 col-sm-6 col-lg-3"><dt>Validade da reserva</dt><dd class="mb-0">#numberFormat(integrationCatalog.holdMinutes, "0")# min</dd></div>
                            <cfif arrayLen(integrationCatalog.paymentModes)>
                                <div class="col-12"><dt>Formas de pagamento</dt><dd class="mb-0">#encodeForHTML(arrayToList(integrationCatalog.paymentModes, " · "))#</dd></div>
                            </cfif>
                        </dl>
                    </section>
                    <section class="business-panel" aria-labelledby="gr-commerce-products-heading">
                        <h2 id="gr-commerce-products-heading" class="h5 mb-3">Produtos do catálogo</h2>
                        <cfif arrayLen(integrationCatalog.products)>
                            <div class="table-responsive" role="region" aria-label="Produtos do catálogo" tabindex="0">
                                <table class="table table-sm business-table align-middle mb-0">
                                    <thead><tr><th scope="col">Produto</th><th scope="col">Unidade</th><th scope="col">Duração</th></tr></thead>
                                    <tbody>
                                        <cfloop array="#integrationCatalog.products#" item="catalogProduct">
                                            <tr>
                                                <th scope="row">
                                                    #encodeForHTML(catalogProduct.name)#
                                                    <cfif len(catalogProduct.description)><span class="d-block fw-normal text-muted">#encodeForHTML(catalogProduct.description)#</span></cfif>
                                                    <cfif catalogProduct.negotiated><span class="d-block fw-normal text-warning">Requer valor negociado</span></cfif>
                                                </th>
                                                <td class="text-nowrap">#encodeForHTML(catalogProduct.unit)#</td>
                                                <td class="text-nowrap">
                                                    #numberFormat(catalogProduct.minDays, "0")#<cfif catalogProduct.minDays NEQ catalogProduct.maxDays> a #numberFormat(catalogProduct.maxDays, "0")#</cfif>
                                                    #catalogProduct.maxDays EQ 1 ? "dia" : "dias"#
                                                </td>
                                            </tr>
                                        </cfloop>
                                    </tbody>
                                </table>
                            </div>
                        <cfelse>
                            <p class="text-muted mb-0">O GoRunners retornou um catálogo vazio.</p>
                        </cfif>
                    </section>
                </cfoutput>
            <cfelse>
                <p class="alert alert-warning" role="status">
                    <cfif integrationCatalog.state EQ "unconfigured">
                        A conexão comercial com o GoRunners ainda precisa ser configurada no servidor.
                    <cfelseif integrationCatalog.state EQ "missing_catalog_scope">
                        A chave da integração precisa da permissão <code>catalog:read</code> para consultar o catálogo.
                    <cfelse>
                        Não foi possível consultar o catálogo do GoRunners.
                        <a href="/administracao/gorunners/integracao.cfm" class="alert-link">Tentar novamente</a>.
                    </cfif>
                </p>
            </cfif>
        </div>
    </main>
    <cfinclude template="../../includes/estrutura/footer.cfm"/>
    <cfif integrationIsOperations AND integrationOperations.state EQ "ready" AND integrationOperations.deliveries.total>
        <script type="module" src="/assets/js/gorunners-charts.js?v=1"></script>
    </cfif>
</body>
</html>
