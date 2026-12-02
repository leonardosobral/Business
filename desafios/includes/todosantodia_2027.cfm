<cfprocessingdirective pageencoding="utf-8"/>
<cfif NOT (VARIABLES.requireAdminAllowed ?: false) OR NOT (VARIABLES.isTsd2027Dashboard ?: false)>
    <cfheader statuscode="403"/>
    <cfabort/>
</cfif>

<cfset VARIABLES.tsdBase = "/desafios/todosantodia/2027/"/>
<cfset VARIABLES.tsdList = VARIABLES.tsdBase & "?tela=inscricoes"/>
<cfset VARIABLES.tsdFunnel = (URL.tela ?: "") EQ "funil"/>
<cfset VARIABLES.tsdRegistrations = (URL.tela ?: "") EQ "inscricoes"/>
<cfif VARIABLES.tsdRegistrations>
    <cfset VARIABLES.tsdPageLink = VARIABLES.tsdList & "&status=" & urlEncodedFormat(VARIABLES.tsdStatus) & "&busca=" & urlEncodedFormat(VARIABLES.tsdSearch)/>
</cfif>
<cfset VARIABLES.tsdCurrency = function(cents) {
    return lsCurrencyFormat(arguments.cents / 100);
}/>

<cfoutput>
<section class="container-fluid px-2 px-md-3 pb-4" aria-labelledby="tsd-2027-title">
    <header class="d-flex flex-wrap justify-content-between align-items-start gap-3 mb-3">
        <div>
            <h1 class="h3 mb-1" id="tsd-2027-title">Todo Santo Dia 2027</h1>
            <p class="text-muted mb-0">Audiência do hotsite, inscrições e pagamentos da edição virtual.</p>
        </div>
        <a class="btn btn-sm btn-outline-secondary" href="/desafios/todosantodia/">
            <i class="fa-solid fa-arrow-left me-1" aria-hidden="true"></i> Painel 2026
        </a>
    </header>

    <nav class="d-flex flex-wrap gap-2 mb-3" aria-label="Painel Todo Santo Dia 2027">
        <a class="btn btn-sm #(VARIABLES.tsdRegistrations OR VARIABLES.tsdFunnel) ? 'btn-outline-secondary' : 'btn-warning'#"
           href="#VARIABLES.tsdBase#"<cfif NOT VARIABLES.tsdRegistrations AND NOT VARIABLES.tsdFunnel> aria-current="page"</cfif>>Resumo</a>
        <a class="btn btn-sm #VARIABLES.tsdFunnel ? 'btn-warning' : 'btn-outline-secondary'#"
           href="#VARIABLES.tsdBase#?tela=funil"<cfif VARIABLES.tsdFunnel> aria-current="page"</cfif>>Funil do hotsite</a>
        <a class="btn btn-sm #VARIABLES.tsdRegistrations ? 'btn-warning' : 'btn-outline-secondary'#"
           href="#VARIABLES.tsdList#"<cfif VARIABLES.tsdRegistrations> aria-current="page"</cfif>>Inscrições</a>
    </nav>

    <cfif VARIABLES.tsdFunnel>
        <cfinclude template="todosantodia_2027_funil.cfm"/>
    <cfelseif NOT VARIABLES.tsdRegistrations>
        <cfset VARIABLES.tsdMetrics = [
            {label = "Pedidos registrados", value = qTsd2027.total, status = ""},
            {label = "Confirmadas", value = qTsd2027.confirmed, status = "confirmado"},
            {label = "Aguardando pagamento", value = qTsd2027.pending, status = "pendente"},
            {label = "Em análise", value = qTsd2027.review, status = "analise"}
        ]/>
        <div class="row g-3 mb-3">
            <cfloop array="#VARIABLES.tsdMetrics#" index="tsdMetric">
                <div class="col-6 col-xl-3">
                    <article class="card h-100">
                        <div class="card-body">
                            <h2 class="h6 mb-2">#tsdMetric.label#</h2>
                            <strong class="fs-3">#lsNumberFormat(tsdMetric.value)#</strong>
                            <a class="d-block small mt-2" href="#VARIABLES.tsdList#&amp;status=#tsdMetric.status#" aria-label="Ver inscrições · #tsdMetric.label#">Ver inscrições</a>
                        </div>
                    </article>
                </div>
            </cfloop>
        </div>

        <div class="row g-3">
            <div class="col-lg-8">
                <article class="card h-100">
                    <div class="card-body">
                        <h2 class="h5 mb-1">Pagamentos confirmados</h2>
                        <p class="text-muted small mb-3">Valores brutos confirmados no checkout.</p>
                        <p class="fs-3 fw-bold mb-3">#VARIABLES.tsdCurrency(qTsd2027.confirmed_cents)#</p>
                        <div class="table-responsive">
                            <table class="table table-sm align-middle mb-0">
                                <thead>
                                    <tr><th scope="col">Pagamento</th><th scope="col" class="text-end">Inscrições</th><th scope="col" class="text-end">Valor</th></tr>
                                </thead>
                                <tbody>
                                    <tr><th scope="row">Pix</th><td class="text-end">#lsNumberFormat(qTsd2027.pix_count)#</td><td class="text-end">#VARIABLES.tsdCurrency(qTsd2027.pix_cents)#</td></tr>
                                    <tr><th scope="row">Cartão de crédito</th><td class="text-end">#lsNumberFormat(qTsd2027.card_count)#</td><td class="text-end">#VARIABLES.tsdCurrency(qTsd2027.card_cents)#</td></tr>
                                </tbody>
                            </table>
                        </div>
                    </div>
                </article>
            </div>
            <div class="col-lg-4">
                <article class="card h-100">
                    <div class="card-body">
                        <h2 class="h5 mb-2">Checkouts encerrados</h2>
                        <p class="fs-3 fw-bold mb-1">#lsNumberFormat(qTsd2027.closed)#</p>
                        <p class="text-muted small mb-2">Expirados ou com falha no pagamento.</p>
                        <a href="#VARIABLES.tsdList#&amp;status=encerrado">Ver inscrições</a>
                    </div>
                </article>
            </div>
        </div>
    <cfelse>
        <article class="card">
            <div class="card-body">
                <h2 class="h5 mb-3">Inscrições da edição</h2>
                <form class="row g-2 align-items-end mb-3" action="#VARIABLES.tsdBase#" method="get">
                    <input type="hidden" name="tela" value="inscricoes"/>
                    <cfif len(VARIABLES.tsdEnrollmentId)>
                        <input type="hidden" name="inscricao" value="#encodeForHTMLAttribute(VARIABLES.tsdEnrollmentId)#"/>
                    </cfif>
                    <div class="col-sm">
                        <label for="tsd-2027-search" class="form-label">Nome ou @tag</label>
                        <input id="tsd-2027-search" class="form-control" type="search" name="busca" maxlength="120"
                               value="#encodeForHTMLAttribute(VARIABLES.tsdSearch)#"/>
                    </div>
                    <div class="col-sm">
                        <label for="tsd-2027-status" class="form-label">Situação</label>
                        <select class="form-select" id="tsd-2027-status" name="status">
                            <option value="">Todas</option>
                            <cfloop list="confirmado,pendente,analise,encerrado" index="tsdKey">
                                <option value="#tsdKey#"<cfif VARIABLES.tsdStatus EQ tsdKey> selected</cfif>>#VARIABLES.tsdStatusLabels[tsdKey]#</option>
                            </cfloop>
                        </select>
                    </div>
                    <div class="col-auto d-flex flex-wrap gap-2">
                        <button class="btn btn-warning" type="submit">Filtrar</button>
                        <cfif len(VARIABLES.tsdEnrollmentId)>
                            <a class="btn btn-outline-secondary" href="#VARIABLES.tsdList#">Ver todas as inscrições</a>
                        <cfelseif len(VARIABLES.tsdSearch) OR len(VARIABLES.tsdStatus)>
                            <a class="btn btn-outline-secondary" href="#VARIABLES.tsdList#">Limpar filtros</a>
                        </cfif>
                    </div>
                </form>

                <cfif qTsd2027.total EQ 0>
                    <p class="text-muted mb-0">Nenhuma inscrição encontrada.</p>
                <cfelse>
                    <p class="text-muted small mb-2">#lsNumberFormat(qTsd2027.total)# #qTsd2027.total EQ 1 ? 'inscrição' : 'inscrições'#</p>
                    <div class="table-responsive">
                        <table class="table align-middle mb-0">
                            <thead>
                                <tr>
                                    <th scope="col">Atleta</th>
                                    <th scope="col">Situação</th>
                                    <th scope="col">Valor</th>
                                    <th scope="col">Pagamento</th>
                                    <th scope="col">Checkout iniciado</th>
                                    <th scope="col">Vigência</th>
                                </tr>
                            </thead>
                            <tbody>
                                <cfloop query="qTsd2027">
                                    <tr>
                                        <th scope="row">
                                            <cfif len(qTsd2027.tag)>
                                                <a href="https://perfil.run/#urlEncodedFormat(qTsd2027.tag)#" target="_blank" rel="noopener">#encodeForHTML(qTsd2027.athlete_name)#</a>
                                                <span class="d-block small fw-normal text-muted">@#encodeForHTML(qTsd2027.tag)#</span>
                                            <cfelse>
                                                #encodeForHTML(qTsd2027.athlete_name)#
                                            </cfif>
                                            <span class="d-block small fw-normal text-muted">#qTsd2027.strava_connected ? 'Strava conectado' : 'Sem Strava conectado'#</span>
                                        </th>
                                        <td><span class="badge badge-#VARIABLES.tsdStatusStyles[qTsd2027.status]#">#VARIABLES.tsdStatusLabels[qTsd2027.status]#</span></td>
                                        <td class="text-nowrap">#isNumeric(qTsd2027.amount) ? VARIABLES.tsdCurrency(qTsd2027.amount) : '—'#</td>
                                        <td class="text-nowrap">
                                            <cfif qTsd2027.status EQ "confirmado">
                                                #VARIABLES.tsdMethods[qTsd2027.method]#
                                                <span class="d-block small text-muted">#qTsd2027.paid_label#</span>
                                            <cfelse>—</cfif>
                                        </td>
                                        <td class="text-nowrap">#qTsd2027.created_label ?: '—'#</td>
                                        <td class="text-nowrap">
                                            <cfif qTsd2027.status EQ "confirmado">#qTsd2027.valid_from# a #qTsd2027.valid_through#<cfelse>—</cfif>
                                        </td>
                                    </tr>
                                </cfloop>
                            </tbody>
                        </table>
                    </div>
                    <cfif qTsd2027.page_count GT 1>
                        <nav class="d-flex align-items-center flex-wrap gap-2 mt-3" aria-label="Páginas de inscrições">
                            <cfif qTsd2027.page_number GT 1>
                                <a class="btn btn-sm btn-outline-secondary" href="#encodeForHTMLAttribute(VARIABLES.tsdPageLink & '&pagina=' & (qTsd2027.page_number - 1))#">Anterior</a>
                            </cfif>
                            <span class="small">Página #qTsd2027.page_number# de #qTsd2027.page_count#</span>
                            <cfif qTsd2027.page_number LT qTsd2027.page_count>
                                <a class="btn btn-sm btn-outline-secondary" href="#encodeForHTMLAttribute(VARIABLES.tsdPageLink & '&pagina=' & (qTsd2027.page_number + 1))#">Próxima</a>
                            </cfif>
                        </nav>
                    </cfif>
                </cfif>
            </div>
        </article>
    </cfif>
</section>
</cfoutput>
