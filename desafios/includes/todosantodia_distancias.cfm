<cfprocessingdirective pageencoding="utf-8"/>
<cfif NOT (VARIABLES.requireAdminAllowed ?: false) OR NOT (VARIABLES.isTsd2027Dashboard ?: false)
    OR NOT (VARIABLES.tsdDistances ?: false)>
    <cfheader statuscode="403"/><cfabort/>
</cfif>

<cfset VARIABLES.tsdReviewKm = function(meters) {
    return reReplace(lsNumberFormat(arguments.meters / 1000, ",.000"), ",000$", "");
}/>
<cfoutput>
<section aria-labelledby="tsd-distances-heading">
    <h2 class="h5 mb-1" id="tsd-distances-heading">Distâncias da Missão Lua de 2026</h2>
    <p class="small text-muted mb-3">
        Na regra automática, uma corrida sinalizada pelo Strava vale 1 km. Em revisão, também vale 1 km.
        A decisão fica salva nas próximas sincronizações e preserva o dia e a sequência do atleta.
    </p>

    <cfif tsdReview.detail>
        <a href="#encodeForHTMLAttribute(tsdReview.back)#" class="btn btn-sm btn-outline-secondary mb-3">
            <i class="fa-solid fa-arrow-left me-1" aria-hidden="true"></i> Voltar à lista
        </a>
    <cfelse>
        <form method="get" action="#VARIABLES.tsdBase#" class="row g-2 align-items-end mb-3">
            <input type="hidden" name="tela" value="distancias"/>
            <label class="col-12 col-md-5">Nome do atleta ou ID da atividade no Strava
                <input type="search" class="form-control mt-1" name="busca" value="#encodeForHTMLAttribute(tsdReview.search)#" maxlength="120"/>
            </label>
            <label class="col-12 col-md-4 col-lg-3">Situação
                <select class="form-select mt-1" name="status">
                    <cfloop list="all,flagged,revisao,corrigida,original,automatico" index="tsdFilter">
                        <option value="#tsdFilter#"<cfif tsdFilter EQ tsdReview.status> selected</cfif>>#tsdReview.labels[tsdFilter]#<cfif tsdReview.available> (#lsNumberFormat(tsdReview.result.counts[tsdFilter])#)</cfif></option>
                    </cfloop>
                </select>
            </label>
            <div class="col-auto"><button class="btn btn-warning" type="submit">Filtrar</button></div>
            <div class="col-auto"><a class="btn btn-outline-secondary" href="#tsdReview.base#">Limpar</a></div>
        </form>
        <p class="small text-muted">Sem busca, a lista mostra apenas corridas sinalizadas ou já revisadas. Busque pelo nome ou ID para consultar outras corridas.</p>
    </cfif>

    <cfif len(tsdReview.error)>
        <p class="alert alert-danger" role="alert">#encodeForHTML(tsdReview.error)#</p>
    <cfelseif tsdReview.saved>
        <p class="alert alert-success" role="status">Decisão registrada. O dia e a sequência foram preservados.</p>
    </cfif>
    <cfif tsdReview.available>
        <cfif NOT tsdReview.detail>
            <p class="small fw-semibold mb-2">#lsNumberFormat(tsdReview.result.total)# #tsdReview.result.total EQ 1 ? 'corrida encontrada' : 'corridas encontradas'#</p>
        </cfif>
        <cfloop query="qTsdDistances">
            <article class="card mb-2">
                <div class="card-body py-3">
                    <div class="row g-2 align-items-center">
                        <div class="col-12 col-md-6 col-xl-4 text-break">
                            <h3 class="h6 mb-1">#encodeForHTML(qTsdDistances.athlete_name)#</h3>
                            <span class="small">#dateFormat(qTsdDistances.activity_date, "dd/mm/yyyy")# ·
                                <a href="https://www.strava.com/activities/#encodeForURL(qTsdDistances.activity_id)#" target="_blank" rel="noopener noreferrer">
                                    Strava #encodeForHTML(qTsdDistances.activity_id)# <i class="fa-solid fa-arrow-up-right-from-square" aria-hidden="true"></i>
                                </a>
                            </span>
                        </div>
                        <div class="col-12 col-md-6 col-xl-3">
                            <strong>#tsdReview.labels[qTsdDistances.state]#</strong>
                            <cfif qTsdDistances.flagged>
                                <span class="badge bg-warning text-dark">Sinalizada pelo Strava</span>
                            </cfif>
                            <cfif isDate(qTsdDistances.changed_at)>
                                <span class="small text-muted d-block">Decisão em #dateTimeFormat(qTsdDistances.changed_at, "dd/mm/yyyy HH:nn")#</span>
                            </cfif>
                        </div>
                        <div class="col-6 col-md-4 col-xl-2">
                            <span class="small d-block text-muted">Original</span>
                            #tsdReviewKm(qTsdDistances.original_meters)# km
                        </div>
                        <div class="col-6 col-md-4 col-xl-2">
                            <span class="small d-block text-muted">Na Missão Lua</span>
                            <strong>#tsdReviewKm(qTsdDistances.effective_meters)# km</strong>
                        </div>
                        <cfif NOT tsdReview.detail>
                            <div class="col-12 col-md-4 col-xl-1 text-md-end">
                                <a class="btn btn-sm btn-outline-secondary px-2" aria-label="Revisar atividade #encodeForHTMLAttribute(qTsdDistances.activity_id)#"
                                    href="#encodeForHTMLAttribute(tsdReview.filters & '&pagina=' & tsdReview.result.page & '&atividade=' & qTsdDistances.activity_id)#">Revisar</a>
                            </div>
                        </cfif>
                    </div>
                </div>
            </article>
        </cfloop>

        <cfif tsdReview.detail>
            <div class="row g-3 mt-1">
                <div class="col-lg-6">
                    <form class="card" action="#encodeForHTMLAttribute(tsdReview.action)#" method="post" id="tsd-review-form">
                        <div class="card-body">
                            <h3 class="h6">Revisar distância</h3>
                            <input type="hidden" name="csrf" value="#encodeForHTMLAttribute(tsdReview.csrf)#"/>
                            <input type="hidden" name="revisao" value="#encodeForHTMLAttribute(qTsdDistances.revision_id[1])#"/>
                            <label class="d-block mb-3">Decisão
                                <select class="form-select mt-1" name="estado" required>
                                    <option value="automatico"<cfif tsdReview.state EQ "automatico"> selected</cfif>>Automática · 1 km se sinalizada</option>
                                    <option value="revisao"<cfif tsdReview.state EQ "revisao"> selected</cfif>>Em revisão · 1 km</option>
                                    <option value="corrigida"<cfif tsdReview.state EQ "corrigida"> selected</cfif>>Corrigir distância</option>
                                    <option value="original"<cfif tsdReview.state EQ "original"> selected</cfif>>Liberar original mesmo se sinalizada</option>
                                </select>
                            </label>
                            <label class="mb-3 w-100" id="tsd-review-km">Distância corrigida em km
                                <input class="form-control mt-1" type="text" name="quilometros" inputmode="decimal" maxlength="11" pattern="[0-9]{1,7}([.,][0-9]{1,3})?"
                                    value="#encodeForHTMLAttribute(tsdReview.km)#"/>
                                <span class="small text-muted">Só para correção. Mínimo de 1 km, com até três casas decimais e sem separador de milhar.</span>
                            </label>
                            <label class="d-block mb-3">Justificativa
                                <textarea class="form-control mt-1" name="motivo" rows="3" minlength="3" maxlength="400" required>#encodeForHTML(tsdReview.reason)#</textarea>
                            </label>
                            <button class="btn btn-warning" type="submit">Salvar decisão</button>
                        </div>
                    </form>
                </div>
                <div class="col-lg-6">
                    <section class="card">
                        <div class="card-body">
                            <h3 class="h6">Histórico de decisões</h3>
                            <cfif NOT qTsdDistanceHistory.recordCount>
                                <p class="small text-muted mb-0">Nenhuma decisão registrada.</p>
                            <cfelse>
                                <ol class="list-unstyled mb-0">
                                    <cfloop query="qTsdDistanceHistory">
                                        <li class="border-top py-2 text-break">
                                            <strong>#tsdReview.labels[qTsdDistanceHistory.state]#</strong>
                                            <cfif qTsdDistanceHistory.state EQ "corrigida"> · #tsdReviewKm(qTsdDistanceHistory.corrected_meters)# km</cfif>
                                            <div class="small text-muted">#dateTimeFormat(qTsdDistanceHistory.changed_at, "dd/mm/yyyy HH:nn")# · <cfif val(qTsdDistanceHistory.admin_id)>Admin #encodeForHTML(qTsdDistanceHistory.admin_id)#<cfelse>Revisão inicial</cfif></div>
                                            #encodeForHTML(qTsdDistanceHistory.reason)#
                                        </li>
                                    </cfloop>
                                </ol>
                            </cfif>
                        </div>
                    </section>
                </div>
            </div>
            <script>
                (() => {
                    const form = document.getElementById('tsd-review-form');
                    const field = document.getElementById('tsd-review-km');
                    const sync = () => {
                        const editing = form.elements.estado.value === 'corrigida';
                        field.hidden = !editing;
                        form.elements.quilometros.disabled = !editing;
                        form.elements.quilometros.required = editing;
                    };
                    form.elements.estado.addEventListener('change', sync);
                    sync();
                })();
            </script>
        <cfelseif tsdReview.result.pageCount GT 1>
            <nav class="d-flex align-items-center flex-wrap gap-2 mt-3" aria-label="Páginas de atividades">
                <cfif tsdReview.result.page GT 1>
                    <a class="btn btn-sm btn-outline-secondary" href="#encodeForHTMLAttribute(tsdReview.filters & '&pagina=' & (tsdReview.result.page - 1))#">Anterior</a>
                </cfif>
                <span class="small">Página #tsdReview.result.page# de #tsdReview.result.pageCount#</span>
                <cfif tsdReview.result.page LT tsdReview.result.pageCount>
                    <a class="btn btn-sm btn-outline-secondary" href="#encodeForHTMLAttribute(tsdReview.filters & '&pagina=' & (tsdReview.result.page + 1))#">Próxima</a>
                </cfif>
            </nav>
        </cfif>
    </cfif>
</section>
</cfoutput>
