<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfset VARIABLES.theme="dark"/>
<cfset VARIABLES.template="/administracao/gorunners/"/>
<cfset VARIABLES.goRunnersAdminTab="atividades"/>
<cfif NOT listFindNoCase("GET,HEAD", CGI.request_method)>
    <cfheader name="Allow" value="GET, HEAD"/><cfheader statuscode="405"/><cfabort/>
</cfif>
<cfinclude template="../../includes/backend/backend_login.cfm"/>
<cfinclude template="../../includes/backend/require_admin.cfm"/>
<cfinclude template="../../includes/backend/gorunners_admin_access.cfm"/>
<cfif NOT VARIABLES.goRunnersAdminAllowed>
    <cfheader statuscode="403"/><cfcontent reset="true" type="text/plain; charset=utf-8"/>A administração do GoRunners está disponível no contexto global do Business.<cfabort/>
</cfif>
<cfset activitiesData = new administracao.gorunners.ActivityOperations(new ads.gorunners.CommerceClient()).load(url)/>
<cfset activitiesPath = "/administracao/gorunners/atividades.cfm"/>
<!doctype html>
<html lang="pt-BR">
<cfinclude template="../../includes/estrutura/head.cfm"/>
<body data-mdb-theme="dark" class="bg-dark-subtle">
    <cfinclude template="../../includes/estrutura/header.cfm"/>
    <main style="margin-top: -55px;">
        <div class="business-page container-fluid px-3 px-md-4">
            <header class="business-page-header d-flex flex-wrap justify-content-between align-items-start gap-2 mb-3">
                <h1 class="business-page-title mb-0">Atividades</h1>
                <a class="btn btn-sm btn-outline-light" href="https://gorunners.roadrunners.run/admin/atividades"
                    target="_blank" rel="noopener noreferrer">Abrir atividades no GoRunners</a>
            </header>
            <cfoutput>
                <form method="get" action="#activitiesPath#" class="business-panel mb-3">
                    <div class="row g-2 align-items-end">
                        <cfloop array="#activitiesData.fields#" item="activityFilter">
                            <div class="col-6 col-md-4 col-xl-2">
                                <label for="gr-activity-#activityFilter.key#" class="business-label mb-1">#encodeForHTML(activityFilter.label)#</label>
                                <input name="#activityFilter.key#" id="gr-activity-#activityFilter.key#" class="form-control form-control-sm"
                                    inputmode="#activityFilter.unit EQ 'pace' ? 'text' : 'decimal'#" maxlength="24"
                                    placeholder="#encodeForHTMLAttribute(activityFilter.example)#"
                                    value="#encodeForHTMLAttribute(activitiesData.form[activityFilter.key])#"/>
                            </div>
                        </cfloop>
                        <div class="col-12 col-md-auto d-flex flex-wrap align-items-end gap-2 pt-2">
                            <div>
                                <label for="gr-activity-order" class="business-label mb-1">Ordenação</label>
                                <select name="ordem" id="gr-activity-order" class="form-select form-select-sm">
                                    <cfloop array="#activitiesData.sorts#" item="activitiesSort">
                                        <option value="#activitiesSort.key#"<cfif activitiesData.sort EQ activitiesSort.key> selected</cfif>>#encodeForHTML(activitiesSort.label)#</option>
                                    </cfloop>
                                </select>
                            </div>
                            <div class="form-check py-1">
                                <input type="checkbox" name="alertas" value="1" id="gr-activity-warnings" class="form-check-input"<cfif activitiesData.warning> checked</cfif>/>
                                <label class="form-check-label" for="gr-activity-warnings">Com alertas pendentes ou confirmados</label>
                            </div>
                            <button class="btn btn-warning btn-sm" type="submit">Filtrar</button>
                            <a href="#activitiesPath#" class="btn btn-outline-light btn-sm">Limpar</a>
                        </div>
                    </div>
                    <p class="small text-muted mt-2 mb-0">Use minutos ou minutos:segundos para o ritmo. Exemplo de ritmo por km: 4:30.</p>
                </form>
                <cfif activitiesData.status EQ "invalid">
                    <p class="alert alert-warning" role="alert">Revise os filtros. Use valores numéricos e um mínimo menor ou igual ao máximo.</p>
                <cfelseif activitiesData.status NEQ "ready">
                    <p class="alert alert-warning" role="alert">Não foi possível consultar as atividades.
                        <a class="alert-link" href="#encodeForHTMLAttribute(activitiesPath & '?' & activitiesData.pageQuery & '&pagina=' & activitiesData.page)#">Tentar novamente</a></p>
                <cfelse>
                    <section class="business-panel mb-3" aria-labelledby="gr-activity-results">
                        <h2 class="h5" id="gr-activity-results">Corridas elegíveis</h2>
                        <p class="small text-muted mb-2">#lsNumberFormat(activitiesData.total, ",0", "pt_BR")# atividades nos filtros · datas no horário de Brasília</p>
                        <cfif arrayLen(activitiesData.items)>
                            <div class="table-responsive" role="region" aria-labelledby="gr-activity-results" tabindex="0">
                                <table class="table table-sm business-table align-middle mb-0">
                                    <thead><tr><th scope="col">ID da atividade</th><th scope="col">Data</th><th scope="col">Modalidade</th>
                                        <th scope="col" class="text-end">Distância</th><th scope="col" class="text-end">Duração</th>
                                        <th scope="col" class="text-end">Ritmo</th><th scope="col" class="text-end">Alertas</th></tr></thead>
                                    <tbody><cfloop array="#activitiesData.items#" item="activityRow"><tr>
                                        <th scope="row">#encodeForHTML(activityRow.id)#</th>
                                        <td><cfif len(activityRow.date)><time datetime="#encodeForHTMLAttribute(activityRow.date)#">#encodeForHTML(activityRow.label)#</time><cfelse>—</cfif></td>
                                        <td>#encodeForHTML(activityRow.sport)#</td>
                                        <td class="text-end text-nowrap">#lsNumberFormat(activityRow.km, ",0.00", "pt_BR")# km</td>
                                        <td class="text-end text-nowrap">#int(activityRow.seconds/60)#m #numberFormat(activityRow.seconds MOD 60,"00")#s</td>
                                        <td class="text-end text-nowrap">#encodeForHTML(activityRow.pace)#/km</td>
                                        <td class="text-end">#lsNumberFormat(activityRow.warnings, ",0", "pt_BR")#</td>
                                    </tr></cfloop></tbody>
                                </table>
                            </div>
                        <cfelse>
                            <p class="small text-muted mb-0">Nenhuma atividade nesta página.</p>
                        </cfif>
                        <cfif activitiesData.pages GT 1>
                            <nav class="d-flex align-items-center gap-2 mt-3" aria-label="Paginação de atividades">
                                <cfset activityPageLink=activitiesPath & "?" & activitiesData.pageQuery & "&pagina="/>
                                <cfif activitiesData.page GT 1>
                                    <a class="btn btn-sm btn-outline-light" href="#encodeForHTMLAttribute(activityPageLink & (activitiesData.page-1))#">Anterior</a>
                                </cfif>
                                <span class="small text-muted">Página #lsNumberFormat(activitiesData.page, ",0", "pt_BR")# de #lsNumberFormat(activitiesData.pages, ",0", "pt_BR")#</span>
                                <cfif activitiesData.page LT activitiesData.pages>
                                    <a class="btn btn-sm btn-outline-light" href="#encodeForHTMLAttribute(activityPageLink & (activitiesData.page+1))#">Próxima</a>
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
