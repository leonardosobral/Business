<cfprocessingdirective pageencoding="utf-8"/>
<cfif NOT (VARIABLES.requireAdminAllowed ?: false) OR NOT (VARIABLES.isTsd2027Dashboard ?: false)>
    <cfheader statuscode="403"/>
    <cfabort/>
</cfif>

<cfset VARIABLES.tsdList = VARIABLES.tsdBase & "?tela=inscricoes"/>
<cfset VARIABLES.tsdFunnel = (URL.tela ?: "") EQ "funil"/>
<cfset VARIABLES.tsdRegistrations = (URL.tela ?: "") EQ "inscricoes"/>
<cfset VARIABLES.tsdSummary = NOT (VARIABLES.tsdRegistrations OR VARIABLES.tsdFunnel OR VARIABLES.tsdDistances)/>
<cfif VARIABLES.tsdRegistrations>
    <cfset VARIABLES.tsdPageLink = VARIABLES.tsdList & "&status=" & urlEncodedFormat(VARIABLES.tsdStatus) & "&busca=" & urlEncodedFormat(VARIABLES.tsdSearch)/>
</cfif>
<cfset VARIABLES.tsdCurrency = function(cents) {
    return lsCurrencyFormat(arguments.cents / 100);
}/>

<cfoutput>
<section class="pb-4" aria-labelledby="tsd-2027-title">
    <header class="d-flex flex-wrap justify-content-between align-items-start gap-3 mb-3">
        <div>
            <h1 class="h3 mb-1" id="tsd-2027-title">Todo Santo Dia<cfif NOT VARIABLES.tsdDistances> 2027</cfif></h1>
            <cfif NOT VARIABLES.tsdDistances>
                <p class="text-muted mb-0">Audiência do hotsite, inscrições e pagamentos da edição virtual.</p>
            </cfif>
        </div>
        <a class="btn btn-sm btn-outline-secondary" href="/desafios/todosantodia/">
            <i class="fa-solid fa-arrow-left me-1" aria-hidden="true"></i> Painel 2026
        </a>
    </header>

    <nav class="d-flex flex-wrap gap-2 mb-3" aria-label="Painel Todo Santo Dia 2027">
        <a class="btn btn-sm #VARIABLES.tsdSummary ? 'btn-warning' : 'btn-outline-secondary'#"
           href="#VARIABLES.tsdBase#"<cfif VARIABLES.tsdSummary> aria-current="page"</cfif>>Resumo</a>
        <a class="btn btn-sm #VARIABLES.tsdFunnel ? 'btn-warning' : 'btn-outline-secondary'#"
           href="#VARIABLES.tsdBase#?tela=funil"<cfif VARIABLES.tsdFunnel> aria-current="page"</cfif>>Funil do hotsite</a>
        <a class="btn btn-sm #VARIABLES.tsdRegistrations ? 'btn-warning' : 'btn-outline-secondary'#"
           href="#VARIABLES.tsdList#"<cfif VARIABLES.tsdRegistrations> aria-current="page"</cfif>>Inscrições</a>
        <a class="btn btn-sm #VARIABLES.tsdDistances ? 'btn-warning' : 'btn-outline-secondary'#"
           href="#VARIABLES.tsdBase#?tela=distancias"<cfif VARIABLES.tsdDistances> aria-current="page"</cfif>>Revisão de distâncias</a>
        <a class="btn btn-sm btn-outline-secondary" href="/portal/funil/campanhas/?campanha=missao-lua-2026">Funil da Missão Lua</a>
    </nav>

    <cfif VARIABLES.tsdDistances>
        <cfinclude template="todosantodia_distancias.cfm"/>
    <cfelseif VARIABLES.tsdFunnel>
        <cfinclude template="todosantodia_2027_funil.cfm"/>
    <cfelseif NOT VARIABLES.tsdRegistrations>
        <cfset VARIABLES.tsdMetrics = [
            {label = "Inscrições registradas", value = qTsd2027.total, status = ""},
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
                            <cfif tsdMetric.status EQ "confirmado" AND qTsd2027.courtesy GT 0>
                                <a class="d-block small mt-1" href="#VARIABLES.tsdList#&amp;status=cortesia">#lsNumberFormat(qTsd2027.courtesy)# #qTsd2027.courtesy EQ 1 ? 'cortesia' : 'cortesias'#</a>
                            </cfif>
                        </div>
                    </article>
                </div>
            </cfloop>
        </div>

        <article class="card mb-3" aria-labelledby="tsd-first-run-title">
            <div class="card-body">
                <h2 class="h5 mb-1" id="tsd-first-run-title">Primeira corrida em até 7 dias</h2>
                <p class="text-muted small mb-3">Estreantes com inscrição confirmada. Os sete dias contam a partir do início da anuidade de cada atleta.</p>
                <dl class="row gy-3 mb-0">
                    <div class="col-12 col-md-5">
                        <dt class="fw-normal">Correram na primeira semana</dt>
                        <dd class="mb-0">
                            <cfif qTsd2027.closed_window_count GT 0>
                                <strong class="fs-3">#lsNumberFormat(100 * qTsd2027.closed_window_ran / qTsd2027.closed_window_count, '0.0')#%</strong>
                                <span class="d-block small text-muted">#lsNumberFormat(qTsd2027.closed_window_ran)# de #lsNumberFormat(qTsd2027.closed_window_count)# com a primeira semana encerrada</span>
                            <cfelse>
                                <span class="text-muted">Nenhuma primeira semana encerrada</span>
                            </cfif>
                        </dd>
                    </div>
                    <div class="col-6 col-md-4">
                        <dt class="fw-normal">Na primeira semana</dt>
                        <dd class="mb-0"><strong class="fs-4">#lsNumberFormat(qTsd2027.open_count)#</strong>
                            <cfif qTsd2027.open_count GT 0><span class="d-block small text-muted">#lsNumberFormat(qTsd2027.open_ran)# com corrida validada</span></cfif></dd>
                    </div>
                    <div class="col-6 col-md-3">
                        <dt class="fw-normal">Aguardando o início da anuidade</dt>
                        <dd class="fs-4 fw-bold mb-0">#lsNumberFormat(qTsd2027.future_count)#</dd>
                    </div>
                </dl>
            </div>
        </article>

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
        <cfif len(VARIABLES.tsdCourtesySuccess)>
            <div class="alert alert-success" role="status">#encodeForHTML(VARIABLES.tsdCourtesySuccess)#</div>
        </cfif>
        <details class="card mb-3"<cfif len(VARIABLES.tsdCourtesyLookup) OR len(VARIABLES.tsdCourtesyError)> open</cfif>>
            <summary class="card-header fw-semibold">Conceder cortesia</summary>
            <div class="card-body">
                <cfif len(VARIABLES.tsdCourtesyError)>
                    <div class="alert alert-danger" role="alert">#encodeForHTML(VARIABLES.tsdCourtesyError)#</div>
                </cfif>
                <form method="post" action="#encodeForHTMLAttribute(VARIABLES.tsdList)#" class="row g-2 align-items-end">
                    <input type="hidden" name="action" value="find_courtesy_account"/>
                    <input type="hidden" name="tsd_courtesy_csrf" value="#encodeForHTMLAttribute(VARIABLES.tsdCourtesyCsrf)#"/>
                    <div class="col-sm">
                        <label for="tsd-courtesy-account" class="form-label">E-mail, @tag ou ID da conta Road Runners</label>
                        <input type="search" id="tsd-courtesy-account" class="form-control" name="cortesia_conta" maxlength="320"
                               value="#encodeForHTMLAttribute(left(VARIABLES.tsdCourtesyLookup, 320))#" autocomplete="off" required/>
                    </div>
                    <div class="col-sm-auto"><button type="submit" class="btn btn-outline-secondary">Buscar conta</button></div>
                </form>
                <cfif isQuery(VARIABLES.tsdCourtesyAccount) AND VARIABLES.tsdCourtesyAccount.recordCount EQ 1>
                    <cfset VARIABLES.tsdCourtesyRecipient = VARIABLES.tsdCourtesyAccount/>
                    <form method="post" action="#encodeForHTMLAttribute(VARIABLES.tsdList)#" class="mt-3 pt-3 border-top">
                        <input type="hidden" name="action" value="grant_courtesy"/>
                        <input type="hidden" name="tsd_courtesy_csrf" value="#encodeForHTMLAttribute(VARIABLES.tsdCourtesyCsrf)#"/>
                        <input type="hidden" name="tsd_courtesy_user_id" value="#encodeForHTMLAttribute(VARIABLES.tsdCourtesyRecipient.id_usuario[1])#"/>
                        <input type="hidden" name="cortesia_conta" value="#encodeForHTMLAttribute(VARIABLES.tsdCourtesyLookup)#"/>
                        <p class="mb-3">
                            <strong>#encodeForHTML(VARIABLES.tsdCourtesyRecipient.athlete_name[1])#</strong>
                            <span class="d-block small text-muted text-break">
                                <cfif len(VARIABLES.tsdCourtesyRecipient.tag[1] ?: '')>@#encodeForHTML(VARIABLES.tsdCourtesyRecipient.tag[1])# · </cfif>
                                <cfif len(VARIABLES.tsdCourtesyRecipient.email[1] ?: '')>#encodeForHTML(VARIABLES.tsdCourtesyRecipient.email[1])# · </cfif>
                                ID #encodeForHTML(VARIABLES.tsdCourtesyRecipient.id_usuario[1])#
                            </span>
                        </p>
                        <div class="mb-3">
                            <label for="tsd-courtesy-reason" class="form-label">Motivo da cortesia</label>
                            <textarea id="tsd-courtesy-reason" class="form-control" name="tsd_courtesy_reason" rows="2" minlength="3" maxlength="500" required>#encodeForHTML(left(VARIABLES.tsdCourtesyReason, 500))#</textarea>
                        </div>
                        <button type="submit" class="btn btn-warning">Confirmar cortesia · R$ 0,00</button>
                    </form>
                </cfif>
            </div>
        </details>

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
                            <cfloop list="confirmado,cortesia,pendente,analise,encerrado" index="tsdKey">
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
                                    <th scope="col">Confirmação</th>
                                    <th scope="col">Checkout iniciado</th>
                                    <th scope="col">Vigência</th>
                                </tr>
                            </thead>
                            <tbody>
                                <cfloop query="qTsd2027">
                                    <cfset VARIABLES.tsdIsCourtesy = qTsd2027.status EQ "cortesia"/>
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
                                        <td>
                                            <cfif VARIABLES.tsdIsCourtesy>
                                                #encodeForHTML(qTsd2027.paid_label ?: '—')#
                                                <cfif len(qTsd2027.courtesy_granted_by ?: '')>
                                                    <span class="d-block small text-muted">Por #encodeForHTML(qTsd2027.courtesy_granted_by)#</span>
                                                </cfif>
                                                <cfif len(qTsd2027.courtesy_reason ?: '')>
                                                    <span class="d-block small text-muted text-break">#encodeForHTML(qTsd2027.courtesy_reason)#</span>
                                                </cfif>
                                            <cfelseif qTsd2027.status EQ "confirmado">
                                                <span class="text-nowrap">#VARIABLES.tsdMethods[qTsd2027.method]#</span>
                                                <span class="d-block small text-muted text-nowrap">#qTsd2027.paid_label#</span>
                                            <cfelse>—</cfif>
                                        </td>
                                        <td class="text-nowrap">#VARIABLES.tsdIsCourtesy ? '—' : (qTsd2027.created_label ?: '—')#</td>
                                        <td class="text-nowrap">
                                            <cfif VARIABLES.tsdIsCourtesy OR qTsd2027.status EQ "confirmado">#qTsd2027.valid_from# a #qTsd2027.valid_through#<cfelse>—</cfif>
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
