<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfset VARIABLES.theme = "dark"/>
<cfset VARIABLES.template = "/administracao/gorunners/"/>
<cfset VARIABLES.goRunnersAdminTab = "mapas"/>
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
mapPath = "/administracao/gorunners/mapas.cfm";
mapUsageResult = new administracao.gorunners.MapUsage(new ads.gorunners.CommerceClient()).load(
    url.dias ?: "30", url.ambiente ?: "production", url.plataforma ?: "all", url.servico ?: "web_load");
mapUsageFilters = mapUsageResult.filters;
mapUsageOptions = mapUsageResult.options;
mapServicePath = mapPath & "?dias=" & mapUsageFilters.days & "&ambiente=" & mapUsageFilters.environment
    & "&plataforma=" & mapUsageFilters.platform & "&servico=";
</cfscript>
<!doctype html>
<html lang="pt-BR">
<cfinclude template="../../includes/estrutura/head.cfm"/>
<body data-mdb-theme="dark" class="bg-dark-subtle">
    <cfinclude template="../../includes/estrutura/header.cfm"/>
    <main style="margin-top: -55px;">
        <div class="business-page container-fluid px-3 px-md-4">
            <header class="business-page-header d-flex flex-wrap justify-content-between align-items-start gap-2 mb-3">
                <h1 class="business-page-title mb-0">Consumo de mapas</h1>
                <a class="btn btn-sm btn-outline-light" href="https://gorunners.roadrunners.run/admin/maps"
                   target="_blank" rel="noopener noreferrer">Abrir mapas no GoRunners</a>
            </header>
            <cfoutput>
                <form class="d-flex flex-wrap align-items-end gap-2 mb-3" method="get" action="#mapPath#">
                    <input type="hidden" name="servico" value="#encodeForHTMLAttribute(mapUsageFilters.service)#"/>
                    <div>
                        <label class="form-label mb-1" for="gr-map-days">Período</label>
                        <select class="form-select" id="gr-map-days" name="dias">
                            <cfloop array="#mapUsageOptions.days#" item="mapOption">
                                <option value="#mapOption#"<cfif mapUsageFilters.days EQ mapOption> selected</cfif>>Últimos #mapOption# dias</option>
                            </cfloop>
                        </select>
                    </div>
                    <div>
                        <label class="form-label mb-1" for="gr-map-environment">Ambiente</label>
                        <select class="form-select" id="gr-map-environment" name="ambiente">
                            <cfloop array="#mapUsageOptions.environments#" item="mapOption">
                                <option value="#mapOption.id#"<cfif mapUsageFilters.environment EQ mapOption.id> selected</cfif>>#encodeForHTML(mapOption.name)#</option>
                            </cfloop>
                        </select>
                    </div>
                    <div>
                        <label class="form-label mb-1" for="gr-map-platform">Plataforma</label>
                        <select class="form-select" id="gr-map-platform" name="plataforma">
                            <cfloop array="#mapUsageOptions.platforms#" item="mapOption">
                                <option value="#mapOption.id#"<cfif mapUsageFilters.platform EQ mapOption.id> selected</cfif>>#encodeForHTML(mapOption.name)#</option>
                            </cfloop>
                        </select>
                    </div>
                    <button type="submit" class="btn btn-warning">Atualizar</button>
                </form>
                <cfif mapUsageResult.status EQ "invalid">
                    <p class="alert alert-warning" role="alert">Confira os filtros para consultar o consumo de mapas.</p>
                <cfelseif mapUsageResult.status NEQ "ready">
                    <p class="alert alert-warning" role="alert">Não foi possível consultar o consumo de mapas do GoRunners.</p>
                <cfelseif NOT len(mapUsageResult.data.firstDay)>
                    <p class="business-panel text-muted">Ainda não há registros neste ambiente.</p>
                <cfelse>
                    <cfset mapData = mapUsageResult.data/>
                    <p class="small text-muted">Primeiro registro no ambiente em <time datetime="#mapData.firstDay#">#mapData.firstLabel#</time> (UTC).</p>
                    <nav class="business-kpi-grid mb-3" aria-label="Serviços de mapas">
                        <cfloop array="#mapUsageOptions.services#" item="mapService">
                            <a class="business-kpi d-block text-reset text-decoration-none<cfif mapUsageFilters.service EQ mapService.id> border-warning</cfif>"
                               href="#encodeForHTMLAttribute(mapServicePath & mapService.id)#"<cfif mapUsageFilters.service EQ mapService.id> aria-current="true"</cfif>>
                                <span class="business-label d-block">#encodeForHTML(mapService.name)#</span>
                                <strong class="business-kpi-value">#lsNumberFormat(mapData.totals[mapService.id], ",0", "pt_BR")#</strong>
                            </a>
                        </cfloop>
                    </nav>
                    <section class="business-panel mb-3" aria-labelledby="gr-maps-history">
                        <h2 class="h5" id="gr-maps-history">#encodeForHTML(mapData.serviceName)# por dia</h2>
                        <cfif mapData.totals[mapUsageFilters.service] GT 0>
                            <cfset mapChartLabels = []/>
                            <cfset mapChartPoints = []/>
                            <cfloop array="#mapData.history#" item="mapDay">
                                <cfset arrayAppend(mapChartLabels, mapDay.label)/>
                                <!--- Preserve each unmeasured day as JSON null even with CF null support disabled. --->
                                <cfset arrayAppend(mapChartPoints, mapDay.covered ? serializeJSON(mapDay.count) : "null")/>
                            </cfloop>
                            <cfset mapChartJson = '{"type":"bar","labels":' & serializeJSON(mapChartLabels) &
                                ',"datasets":[{"label":' & serializeJSON(mapData.serviceName) &
                                ',"data":[' & arrayToList(mapChartPoints, ",") & ']}]}'/>
                            <div class="position-relative">
                                <canvas hidden role="img" aria-label="Eventos diários de #encodeForHTMLAttribute(mapData.serviceName)#. Consulte os valores na tabela abaixo."
                                    data-gorunners-chart="#encodeForHTMLAttribute(mapChartJson)#"></canvas>
                            </div>
                        <cfelse>
                            <p class="small text-muted">Nenhum evento para o serviço no período selecionado.</p>
                        </cfif>
                        <p class="small text-muted mt-2 mb-2">#mapData.history[1].label# a #mapData.history[arrayLen(mapData.history)].label# (UTC)</p>
                        <details open>
                            <summary>Ver valores por dia</summary>
                            <div class="overflow-auto mt-2" style="max-height:20rem;" role="region" aria-label="Valores por dia" tabindex="0">
                                <table class="table table-sm business-table mb-0">
                                    <thead><tr><th scope="col">Dia</th><th scope="col" class="text-end">Eventos</th></tr></thead>
                                    <tbody><cfloop array="#mapData.history#" item="mapDay">
                                        <tr><th scope="row"><time datetime="#mapDay.iso#">#mapDay.label#</time></th>
                                            <td class="text-end">#mapDay.covered ? lsNumberFormat(mapDay.count, ",0", "pt_BR") : "Sem medição"#</td></tr>
                                    </cfloop></tbody>
                                </table>
                            </div>
                        </details>
                    </section>
                    <section class="business-panel mb-3" aria-labelledby="gr-maps-features">
                        <h2 class="h5" id="gr-maps-features">Uso por recurso</h2>
                        <cfif arrayLen(mapData.breakdown)>
                            <div class="table-responsive" role="region" aria-label="Uso por recurso" tabindex="0">
                                <table class="table table-sm business-table mb-0">
                                    <thead><tr><th scope="col">Recurso</th><th scope="col">Fornecedor</th>
                                        <th scope="col">Plataforma</th><th scope="col" class="text-end">Eventos</th></tr></thead>
                                    <tbody><cfloop array="#mapData.breakdown#" item="mapResource">
                                        <tr><th scope="row">#encodeForHTML(mapResource.feature)#</th>
                                            <td>#encodeForHTML(mapResource.provider)#</td><td>#encodeForHTML(mapResource.platform)#</td>
                                            <td class="text-end">#lsNumberFormat(mapResource.count, ",0", "pt_BR")#</td></tr>
                                    </cfloop></tbody>
                                </table>
                            </div>
                        <cfelse>
                            <p class="small text-muted mb-0">Nenhum recurso registrou eventos nos filtros selecionados.</p>
                        </cfif>
                    </section>
                </cfif>
                <p class="small text-muted">Os eventos medem inicializações e tentativas de requisição. O consumo faturável é apurado no Mapbox Console.</p>
            </cfoutput>
        </div>
    </main>
    <cfinclude template="../../includes/estrutura/footer.cfm"/>
    <script type="module" src="/assets/js/gorunners-charts.js?v=1"></script>
</body>
</html>
