<style>
  .event-request-panel {
    border: 1px solid var(--mdb-border-color);
    background: var(--business-light-tint, rgba(255, 255, 255, .03));
    border-radius: .5rem;
  }

  .event-request-table th,
  .event-request-table td {
    vertical-align: middle;
  }

  .event-request-meta {
    color: var(--mdb-secondary-color);
    font-size: .85rem;
  }

  .event-request-scroll {
    max-height: 275px;
    overflow-y: auto;
  }

  .event-request-history {
    border: 1px solid var(--business-light-line, rgba(255,255,255,.12));
    border-radius: .5rem;
    background: var(--business-light-tint, rgba(255,255,255,.03));
  }

  .event-request-history summary {
    cursor: pointer;
    padding: .75rem 1rem;
    color: var(--mdb-secondary-color);
    font-weight: 600;
  }

  .event-request-history[open] summary {
    border-bottom: 1px solid var(--business-light-line, rgba(255,255,255,.08));
  }

  .event-request-panel-summary {
    align-items: center;
    cursor: pointer;
    display: flex;
    gap: 1rem;
    justify-content: space-between;
    list-style: none;
    padding: .85rem 1rem;
  }

  .event-request-panel-summary::-webkit-details-marker {
    display: none;
  }

  .event-request-panel-summary strong {
    display: block;
  }

  .event-request-panel-summary small {
    color: var(--mdb-secondary-color);
    display: block;
    margin-top: .15rem;
  }

  .event-request-panel-summary .fa-chevron-down {
    transition: transform .15s ease;
  }

  .event-request-panel[open] .event-request-panel-summary {
    border-bottom: 1px solid var(--business-light-line, rgba(255,255,255,.08));
  }

  .event-request-panel[open] .event-request-panel-summary .fa-chevron-down {
    transform: rotate(180deg);
  }
</style>

<cfif len(trim(VARIABLES.eventoSolicitacaoNoticeMessage))>
  <div class="alert alert-success mb-3 d-flex flex-column flex-md-row justify-content-between align-items-md-center gap-2" role="alert">
    <span><cfoutput>#encodeForHTML(VARIABLES.eventoSolicitacaoNoticeMessage)#</cfoutput></span>
    <cfif isDefined("VARIABLES.businessPendingWorkspace") AND VARIABLES.businessPendingWorkspace>
      <a class="btn btn-sm btn-outline-success flex-shrink-0" href="/">Voltar aos primeiros passos</a>
    </cfif>
  </div>
</cfif>

<!--- The workspace manages hash changes and focus across its tabs. --->
<cfif NOT structKeyExists(URL,"id_evento") OR len(trim(URL.id_evento))>
  <script src="/assets/js/event-request-panel.js" defer></script>
</cfif>

<cfif len(trim(VARIABLES.eventoSolicitacaoErrorMessage))>
  <div class="alert alert-danger mb-3" role="alert">
    <cfoutput>#encodeForHTML(VARIABLES.eventoSolicitacaoErrorMessage)#</cfoutput>
  </div>
</cfif>

<cfif VARIABLES.eventoSolicitacaoCanReview AND NOT VARIABLES.eventoSolicitacaoTablesReady>
  <div class="alert alert-warning mb-3" role="alert">
    A tabela <code>tb_conta_evento_solicitacoes</code> ainda não foi encontrada pelo sistema.
  </div>
</cfif>

<cfset VARIABLES.eventRequestPanelIsCollapsed = isDefined("VARIABLES.eventosRequestPanelCollapsed") AND VARIABLES.eventosRequestPanelCollapsed/>

<cfif VARIABLES.eventoSolicitacaoTablesReady AND (VARIABLES.eventoSolicitacaoCanRequest OR VARIABLES.eventoSolicitacaoCanReview)>
  <cfif VARIABLES.eventRequestPanelIsCollapsed>
    <details class="event-request-panel mb-4" id="event-request-panel">
      <summary class="event-request-panel-summary">
        <span>
          <strong>Solicitar outro evento</strong>
          <small>Busque uma prova para pedir novo vínculo à conta.</small>
        </span>
        <span class="d-inline-flex align-items-center gap-2">
          <cfif VARIABLES.eventoMinhasSolicitacoesHistorico GT 0>
            <span class="badge badge-secondary"><cfoutput>#VARIABLES.eventoMinhasSolicitacoesHistorico# no histórico</cfoutput></span>
          </cfif>
          <i class="fa-solid fa-chevron-down"></i>
        </span>
      </summary>
      <div class="p-3 p-lg-4">
  <cfelse>
    <div class="event-request-panel p-3 p-lg-4 mb-4" id="event-request-panel">
  </cfif>
    <div class="row g-4">
      <cfif VARIABLES.eventoSolicitacaoCanRequest>
        <div class="col-12 <cfif VARIABLES.eventoSolicitacaoCanReview>col-xl-7<cfelse>col-xl-12</cfif>">
          <div class="d-flex flex-column flex-lg-row justify-content-between gap-2 mb-3">
            <div>
              <h2 class="h5 mb-1">Solicitar vínculo de evento</h2>
              <p class="event-request-meta mb-0">Busque pelo link do RoadRunners, tag, ID ou nome da prova.</p>
            </div>
          </div>

          <cfoutput>
            <form method="get" action="/eventos/" class="mb-3">
              <div class="row g-2 align-items-end">
                <cfif qEventoSolicitacaoContas.recordcount GT 1>
                  <div class="col-12 col-lg-4">
                    <label class="form-label" for="rp-request-account">Conta</label>
                    <select id="rp-request-account" class="form-select" name="id_conta_solicitacao">
                      <cfloop query="qEventoSolicitacaoContas">
                        <option value="#qEventoSolicitacaoContas.id_conta#" <cfif VARIABLES.eventoSolicitacaoSelectedAccountId EQ qEventoSolicitacaoContas.id_conta>selected</cfif>>#encodeForHTML(qEventoSolicitacaoContas.nome_conta)#</option>
                      </cfloop>
                    </select>
                  </div>
                <cfelse>
                  <input type="hidden" name="id_conta_solicitacao" value="#encodeForHTMLAttribute(VARIABLES.eventoSolicitacaoSelectedAccountId)#"/>
                </cfif>

                <div class="col-12 <cfif qEventoSolicitacaoContas.recordcount GT 1>col-lg-6<cfelse>col-lg-10</cfif>">
                  <label class="form-label" for="rp-request-event">Evento</label>
                  <input id="rp-request-event" class="form-control" type="text" name="evento_referencia" value="#encodeForHTMLAttribute(VARIABLES.eventoSolicitacaoReferencia)#" placeholder="<cfif structKeyExists(URL,'id_evento') AND len(trim(URL.id_evento))>https://roadrunners.run/evento/nome-da-prova/<cfelse>Nome ou link da prova</cfif>"/>
                </div>
                <div class="col-12 col-lg-2">
                  <button class="btn btn-outline-warning w-100" type="submit">Buscar</button>
                </div>
              </div>
            </form>
          </cfoutput>

          <cfif len(trim(VARIABLES.eventoSolicitacaoReferencia)) AND NOT qEventoSolicitacaoBusca.recordcount>
            <div class="alert alert-secondary mb-0" role="alert">
              Nenhum evento encontrado para a busca informada.
            </div>
          </cfif>

          <cfif qEventoSolicitacaoBusca.recordcount>
            <div class="table-responsive">
              <table role="table" aria-label="Resultados da busca para vínculo" class="table table-sm table-dark table-hover event-request-table mb-0">
                <thead role="rowgroup">
                  <tr role="row">
                    <th role="columnheader">Evento</th>
                    <th role="columnheader">Data</th>
                    <th role="columnheader">Status</th>
                    <th role="columnheader" class="text-end">Ação</th>
                  </tr>
                </thead>
                <tbody role="rowgroup">
                  <cfoutput query="qEventoSolicitacaoBusca">
                    <cfset VARIABLES.eventoSolicitacaoResultBlocked = false/>
                    <cfset VARIABLES.eventoSolicitacaoResultStatus = "Disponível"/>
                    <cfif len(trim(qEventoSolicitacaoBusca.status_vinculo))>
                      <cfset VARIABLES.eventoSolicitacaoResultStatus = qEventoSolicitacaoBusca.status_vinculo/>
                    <cfelseif len(trim(qEventoSolicitacaoBusca.status_solicitacao))>
                      <cfset VARIABLES.eventoSolicitacaoResultStatus = qEventoSolicitacaoBusca.status_solicitacao/>
                    </cfif>
                    <cfset VARIABLES.eventoSolicitacaoResultBadge = "secondary"/>
                    <cfif VARIABLES.eventoSolicitacaoResultStatus EQ "ATIVO">
                      <cfset VARIABLES.eventoSolicitacaoResultBadge = "success"/>
                    <cfelseif VARIABLES.eventoSolicitacaoResultStatus EQ "PENDENTE">
                      <cfset VARIABLES.eventoSolicitacaoResultBadge = "warning"/>
                    <cfelseif VARIABLES.eventoSolicitacaoResultStatus NEQ "Disponível">
                      <cfset VARIABLES.eventoSolicitacaoResultBadge = "danger"/>
                    </cfif>
                    <cfif qEventoSolicitacaoBusca.status_vinculo EQ "ATIVO" OR qEventoSolicitacaoBusca.status_solicitacao EQ "PENDENTE">
                      <cfset VARIABLES.eventoSolicitacaoResultBlocked = true/>
                    </cfif>
                    <tr role="row">
                      <td role="cell">
                        <div class="fw-semibold">#encodeForHTML(qEventoSolicitacaoBusca.nome_evento)#</div>
                        <div class="event-request-meta">#encodeForHTML(qEventoSolicitacaoBusca.cidade)#/#encodeForHTML(qEventoSolicitacaoBusca.estado)# - #encodeForHTML(qEventoSolicitacaoBusca.tag)#</div>
                      </td>
                      <td role="cell" data-label="Data">
                        <cfif isDate(qEventoSolicitacaoBusca.data_inicial)>#dateFormat(qEventoSolicitacaoBusca.data_inicial, "dd/mm/yyyy")#</cfif>
                        <cfif isDate(qEventoSolicitacaoBusca.data_final) AND qEventoSolicitacaoBusca.data_final NEQ qEventoSolicitacaoBusca.data_inicial>
                          <span class="event-request-meta">até #dateFormat(qEventoSolicitacaoBusca.data_final, "dd/mm/yyyy")#</span>
                        </cfif>
                      </td>
                      <td role="cell"><span class="badge badge-#VARIABLES.eventoSolicitacaoResultBadge#">#encodeForHTML(VARIABLES.eventoSolicitacaoResultStatus)#</span></td>
                      <td role="cell" class="text-end">
                        <form method="post" action="/eventos/" class="d-inline-block" aria-label="Solicitar vínculo de #encodeForHTMLAttribute(qEventoSolicitacaoBusca.nome_evento)#">
                          <cfinclude template="../includes/parts/business_delegation_form.cfm"/>
                          <cfif NOT eventDelegationActive()>
                            <input type="hidden" name="business_account_access_csrf" value="#encodeForHTMLAttribute(VARIABLES.businessAccountContextCsrf)#"/>
                          </cfif>
                          <input type="hidden" name="event_previous_request" value="#encodeForHTMLAttribute(qEventoSolicitacaoBusca.previous_request)#"/>
                          <input type="hidden" name="evento_solicitacao_action" value="solicitar"/>
                          <input type="hidden" name="id_conta_solicitacao" value="#encodeForHTMLAttribute(VARIABLES.eventoSolicitacaoSelectedAccountId)#"/>
                          <input type="hidden" name="id_evento" value="#qEventoSolicitacaoBusca.id_evento#"/>
                          <input type="hidden" name="evento_referencia" value="#encodeForHTMLAttribute(VARIABLES.eventoSolicitacaoReferencia)#"/>
                          <button class="btn btn-sm btn-warning" type="submit" <cfif VARIABLES.eventoSolicitacaoResultBlocked>disabled</cfif>>Solicitar</button>
                        </form>
                      </td>
                    </tr>
                  </cfoutput>
                </tbody>
              </table>
            </div>
          </cfif>

          <cfif qEventoMinhasSolicitacoes.recordcount>
            <h3 class="h6 mt-4 mb-2">Minhas solicitações</h3>
            <cfif VARIABLES.eventoMinhasSolicitacoesPendentes GT 0>
              <div class="table-responsive event-request-scroll mb-3">
                <table role="table" aria-label="Minhas solicitações pendentes" class="table table-sm table-dark table-striped mb-0">
                  <thead role="rowgroup">
                    <tr role="row">
                      <th role="columnheader">Evento</th>
                      <th role="columnheader">Conta</th>
                      <th role="columnheader">Status</th>
                      <th role="columnheader">Solicitado em</th>
                    </tr>
                  </thead>
                  <tbody role="rowgroup">
                    <cfoutput query="qEventoMinhasSolicitacoes">
                      <cfif compareNoCase(qEventoMinhasSolicitacoes.status, "PENDENTE") EQ 0>
                        <tr role="row">
                          <td role="cell">
                            <div class="fw-semibold">#encodeForHTML(qEventoMinhasSolicitacoes.nome_evento)#</div>
                            <div class="event-request-meta">#encodeForHTML(qEventoMinhasSolicitacoes.cidade)#/#encodeForHTML(qEventoMinhasSolicitacoes.estado)# - #encodeForHTML(qEventoMinhasSolicitacoes.tag)#</div>
                          </td>
                          <td role="cell" data-label="Conta">#encodeForHTML(qEventoMinhasSolicitacoes.nome_conta)#</td>
                          <td role="cell"><span class="badge badge-warning">#encodeForHTML(qEventoMinhasSolicitacoes.status)#</span></td>
                          <td role="cell" data-label="Solicitado em"><cfif isDate(qEventoMinhasSolicitacoes.data_criacao)>#dateFormat(qEventoMinhasSolicitacoes.data_criacao, "dd/mm/yyyy")#</cfif></td>
                        </tr>
                      </cfif>
                    </cfoutput>
                  </tbody>
                </table>
              </div>
            </cfif>

            <cfif VARIABLES.eventoMinhasSolicitacoesHistorico GT 0>
              <details class="event-request-history">
                <summary>
                  <cfoutput>#VARIABLES.eventoMinhasSolicitacoesHistorico# solicitações revisadas no histórico</cfoutput>
                </summary>
                <div class="table-responsive event-request-scroll">
                  <table role="table" aria-label="Histórico das minhas solicitações" class="table table-sm table-dark table-striped mb-0">
                    <thead role="rowgroup">
                      <tr role="row">
                        <th role="columnheader">Evento</th>
                        <th role="columnheader">Conta</th>
                        <th role="columnheader">Status</th>
                        <th role="columnheader">Solicitado em</th>
                      </tr>
                    </thead>
                    <tbody role="rowgroup">
                      <cfoutput query="qEventoMinhasSolicitacoes">
                        <cfif compareNoCase(qEventoMinhasSolicitacoes.status, "PENDENTE") NEQ 0>
                          <tr role="row">
                            <td role="cell">
                              <div class="fw-semibold">#encodeForHTML(qEventoMinhasSolicitacoes.nome_evento)#</div>
                              <div class="event-request-meta">#encodeForHTML(qEventoMinhasSolicitacoes.cidade)#/#encodeForHTML(qEventoMinhasSolicitacoes.estado)# - #encodeForHTML(qEventoMinhasSolicitacoes.tag)#</div>
                            </td>
                            <td role="cell" data-label="Conta">#encodeForHTML(qEventoMinhasSolicitacoes.nome_conta)#</td>
                            <td role="cell"><span class="badge badge-secondary">#encodeForHTML(qEventoMinhasSolicitacoes.status)#</span></td>
                            <td role="cell" data-label="Solicitado em"><cfif isDate(qEventoMinhasSolicitacoes.data_criacao)>#dateFormat(qEventoMinhasSolicitacoes.data_criacao, "dd/mm/yyyy")#</cfif></td>
                          </tr>
                        </cfif>
                      </cfoutput>
                    </tbody>
                  </table>
                </div>
              </details>
            </cfif>
          </cfif>
        </div>
      </cfif>

      <cfif VARIABLES.eventoSolicitacaoCanReview>
        <div class="col-12 <cfif VARIABLES.eventoSolicitacaoCanRequest>col-xl-5<cfelse>col-xl-12</cfif>">
          <div class="d-flex justify-content-between align-items-start gap-2 mb-3">
            <div>
              <h2 class="h5 mb-1">Solicitações pendentes</h2>
              <p class="event-request-meta mb-0">Aprovação libera o evento para a conta.</p>
            </div>
            <span class="badge badge-warning"><cfoutput>#qEventoSolicitacoesPendentes.recordcount#</cfoutput></span>
          </div>

          <cfif NOT qEventoSolicitacoesPendentes.recordcount>
            <div class="alert alert-secondary mb-0" role="alert">
              Nenhuma solicitação pendente.
            </div>
          <cfelse>
            <div class="rp-request-reviews d-flex flex-column gap-3">
              <cfoutput query="qEventoSolicitacoesPendentes">
                <div class="border rounded p-3">
                  <div class="fw-semibold mb-1">#encodeForHTML(qEventoSolicitacoesPendentes.nome_evento)#</div>
                  <div class="event-request-meta mb-2">
                    #encodeForHTML(qEventoSolicitacoesPendentes.nome_conta)# -
                    #encodeForHTML(qEventoSolicitacoesPendentes.cidade)#/#encodeForHTML(qEventoSolicitacoesPendentes.estado)# -
                    #encodeForHTML(qEventoSolicitacoesPendentes.tag)#
                  </div>
                  <cfif len(trim(qEventoSolicitacoesPendentes.usuario_solicitante)) OR len(trim(qEventoSolicitacoesPendentes.email_solicitante))>
                    <div class="event-request-meta mb-2">Solicitado por #encodeForHTML(qEventoSolicitacoesPendentes.usuario_solicitante)# <cfif len(trim(qEventoSolicitacoesPendentes.email_solicitante))>(#encodeForHTML(qEventoSolicitacoesPendentes.email_solicitante)#)</cfif></div>
                  </cfif>
                  <cfif len(trim(qEventoSolicitacoesPendentes.url_informada))>
                    <div class="event-request-meta mb-2">Origem: #encodeForHTML(qEventoSolicitacoesPendentes.url_informada)#</div>
                  </cfif>
                  <form method="post" action="/eventos/" aria-label="Revisar #encodeForHTMLAttribute(qEventoSolicitacoesPendentes.nome_evento)# para #encodeForHTMLAttribute(qEventoSolicitacoesPendentes.nome_conta)#">
                    <input type="hidden" name="business_account_access_csrf" value="#encodeForHTMLAttribute(VARIABLES.businessAccountContextCsrf)#"/>
                    <input type="hidden" name="event_request_version" value="#encodeForHTMLAttribute(qEventoSolicitacoesPendentes.request_version)#"/>
                    <input type="hidden" name="event_link_version" value="#encodeForHTMLAttribute(qEventoSolicitacoesPendentes.link_version)#"/>
                    <input type="hidden" name="id_solicitacao" value="#qEventoSolicitacoesPendentes.id_solicitacao#"/>
                    <div class="mb-2">
                      <label class="visually-hidden" for="rp-review-#qEventoSolicitacoesPendentes.id_solicitacao#">Observação opcional</label>
                      <input class="form-control form-control-sm" id="rp-review-#qEventoSolicitacoesPendentes.id_solicitacao#" type="text" name="observacao_revisor" placeholder="Observação opcional"/>
                    </div>
                    <div class="rp-request-review-actions d-flex gap-2 justify-content-end">
                      <button class="btn btn-sm btn-outline-danger" type="submit" name="evento_solicitacao_action" value="negar">Negar</button>
                      <button class="btn btn-sm btn-warning" type="submit" name="evento_solicitacao_action" value="aprovar">Aprovar</button>
                    </div>
                  </form>
                </div>
              </cfoutput>
            </div>
          </cfif>
        </div>
      </cfif>
    </div>
  <cfif VARIABLES.eventRequestPanelIsCollapsed>
      </div>
    </details>
  <cfelse>
    </div>
  </cfif>
</cfif>
