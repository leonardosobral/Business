<cfprocessingdirective pageencoding="utf-8"/>
<cfif NOT structKeyExists(VARIABLES,"eventosShowOnboarding")>
    <cfheader statuscode="403"/><cfabort/>
</cfif>
<cfset VARIABLES.rpEventsAdmin = VARIABLES.adminIsAdmin ?: false/>
<cfset VARIABLES.rpEventsRequest = VARIABLES.eventoSolicitacaoCanRequest AND VARIABLES.eventoSolicitacaoTablesReady/>
<cfset VARIABLES.rpEventsFeedback = len(trim(VARIABLES.eventoSolicitacaoNoticeMessage)) OR len(trim(VARIABLES.eventoSolicitacaoErrorMessage))/>
<cfset VARIABLES.eventosShowRequestPanel = VARIABLES.eventoSolicitacaoCanRequest OR VARIABLES.eventoSolicitacaoCanReview OR VARIABLES.rpEventsFeedback/>
<cfset VARIABLES.eventosRequestPanelCollapsed = false/>
<cfset VARIABLES.rpEventsPending = VARIABLES.eventoSolicitacaoCanReview ? qEventoSolicitacoesPendentes.recordcount : VARIABLES.eventoMinhasSolicitacoesPendentes/>
<cfset VARIABLES.rpEventsName = trim(VARIABLES.businessActiveAccountName ?: "")/>
<cfif NOT len(VARIABLES.rpEventsName)>
    <cfset VARIABLES.rpEventsName = trim(VARIABLES.businessPendingAccountName ?: "")/>
</cfif>
<cfif NOT len(VARIABLES.rpEventsName)>
    <cfset VARIABLES.rpEventsName = VARIABLES.rpEventsAdmin ? "Todas as contas" : "Minha conta"/>
    <cfif NOT VARIABLES.rpEventsAdmin AND qEventoSolicitacaoContas.recordcount EQ 1>
        <cfset VARIABLES.rpEventsName = qEventoSolicitacaoContas.nome_conta[1]/>
    </cfif>
</cfif>

<!--- Query-of-query statistics can see rows beyond qEventos.maxrows. Count
      exactly the filtered list, including rows beyond the compact view. --->
<cfset VARIABLES.rpTotals = {insc=0, address=0, content=0, results=0, distances=0}/>
<cfif NOT VARIABLES.eventosShowOnboarding>
    <cfloop index="rpRow" from="1" to="#qEventos.recordcount#">
        <cfif len(trim(qEventos.url_inscricao[rpRow]))><cfset VARIABLES.rpTotals.insc++/></cfif>
        <cfif len(trim(qEventos.endereco[rpRow]))><cfset VARIABLES.rpTotals.address++/></cfif>
        <cfif len(trim(qEventos.descricao[rpRow]))><cfset VARIABLES.rpTotals.content++/></cfif>
        <cfif len(trim(qEventos.categorias[rpRow]))><cfset VARIABLES.rpTotals.distances++/></cfif>
        <cfif URL.preset NEQ "futuros" AND val(qEventos.total[rpRow]) GT 0><cfset VARIABLES.rpTotals.results++/></cfif>
    </cfloop>
</cfif>

<link rel="stylesheet" href="/assets/css/runpro-stripes.css?v=20261206-1"/>
<link rel="stylesheet" href="/eventos/assets/runpro-events.css?v=20261207-1"/>
<link rel="stylesheet" href="/eventos/assets/runpro-events-list.css?v=20261206-1"/>
<link rel="stylesheet" href="/eventos/assets/runpro-events-panels.css?v=20261206-1"/>

<section class="rp-events" aria-labelledby="rp-events-title"<cfif VARIABLES.rpEventsFeedback OR len(trim(VARIABLES.eventoSolicitacaoReferencia))> data-request-default</cfif>>
    <header class="rp-events-hero runpro-stripes">
        <div>
            <p class="rp-events-context"><cfoutput>#encodeForHTML(VARIABLES.rpEventsName)#</cfoutput></p>
            <h1 id="rp-events-title">Eventos</h1>
        </div>
        <cfif VARIABLES.rpEventsAdmin AND NOT VARIABLES.eventosShowOnboarding>
            <a class="rp-events-primary" href="/eventos/?id_evento=0"><i class="fa-solid fa-plus" aria-hidden="true"></i>Novo evento</a>
        <cfelseif VARIABLES.rpEventsRequest>
            <a class="rp-events-primary" href="<cfif VARIABLES.eventosShowOnboarding>#primeiro-evento<cfelse>#event-request-panel</cfif>"><i class="fa-solid fa-link" aria-hidden="true"></i>Solicitar vínculo</a>
        </cfif>
    </header>

    <cfif VARIABLES.eventosShowRequestPanel>
        <nav class="rp-events-tabs" aria-label="Seções de Eventos">
            <a id="rp-events-list-tab" aria-controls="eventos-vinculados" href="#eventos-vinculados">
                <cfif VARIABLES.rpEventsAdmin>Todos os eventos<cfelse>Eventos vinculados</cfif>
            </a>
            <a id="rp-events-requests-tab" aria-controls="rp-event-requests" href="#event-request-panel">
                Solicitações
                <cfif VARIABLES.rpEventsPending GT 0>
                    <span class="rp-events-count"><cfoutput>#LSNumberFormat(VARIABLES.rpEventsPending)#</cfoutput><span class="visually-hidden"> pendentes</span></span>
                </cfif>
            </a>
        </nav>
    </cfif>

    <div id="eventos-vinculados" class="rp-events-pane">
        <cfif VARIABLES.eventosShowOnboarding>
            <cfif VARIABLES.rpEventsRequest>
                <cfinclude template="onboarding_eventos.cfm"/>
            <cfelse>
                <section id="primeiro-evento" class="rp-events-empty">
                    <h2>Nenhum evento vinculado</h2>
                    <p>As provas aparecerão aqui quando forem vinculadas à conta.</p>
                </section>
            </cfif>
        <cfelse>
            <cfinclude template="guia_cliente_eventos.cfm"/>
            <cfinclude template="runpro_filters.cfm"/>
            <cfinclude template="runpro_list.cfm"/>
        </cfif>
    </div>

    <cfif VARIABLES.eventosShowRequestPanel>
        <div class="rp-events-pane" id="rp-event-requests">
            <cfinclude template="solicitacoes_eventos.cfm"/>
            <cfif NOT VARIABLES.eventoSolicitacaoTablesReady OR NOT (VARIABLES.eventoSolicitacaoCanReview OR VARIABLES.eventoSolicitacaoCanRequest)>
                <div id="event-request-panel">
                    <cfif VARIABLES.eventoSolicitacaoCanRequest AND NOT VARIABLES.eventoSolicitacaoCanReview>
                        <p class="rp-events-empty">As solicitações de vínculo estão indisponíveis no momento. Tente novamente mais tarde.</p>
                    </cfif>
                </div>
            </cfif>
        </div>
    </cfif>
</section>
<script src="/eventos/assets/runpro-events.js?v=20261206-1" defer></script>
