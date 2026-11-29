<section>
    <div class="card shadow-0">
        <div class="card-body">
            <div class="d-flex flex-column flex-lg-row justify-content-between gap-3 mb-3">
                <div>
                    <div class="text-warning text-uppercase small fw-bold">Resultados</div>
                    <h1 class="h3 mb-1">Importador RaceTag Pro</h1>
                    <p class="text-muted mb-0">Confira o evento externo e escolha se quer salvar o vínculo ou importar manualmente.</p>
                </div>
                <a class="btn btn-outline-warning btn-sm align-self-start" href="<cfoutput>#encodeForHTMLAttribute(VARIABLES.raceTagReturnUrl)#</cfoutput>">
                    <i class="fa-solid fa-list-check me-1"></i>Fila de resultados
                </a>
            </div>

            <cfif structCount(VARIABLES.raceTagLinkFeedback)>
                <div class="alert alert-<cfif VARIABLES.raceTagLinkFeedback.success>success<cfelse>warning</cfif>" role="status">
                    <strong><cfoutput>#encodeForHTML(VARIABLES.raceTagLinkFeedback.message)#</cfoutput></strong>
                    <cfif VARIABLES.raceTagLinkFeedback.success>
                        <p class="mb-0">Evento Road Runners <cfoutput>#val(VARIABLES.raceTagLinkFeedback.eventId)#</cfoutput> vinculado. Esta ação não importou resultados. O cron exige a autorização atual do provedor.</p>
                    </cfif>
                </div>
                <div class="d-flex flex-wrap gap-2">
                    <a class="btn btn-warning" href="<cfoutput>#encodeForHTMLAttribute(VARIABLES.raceTagReturnUrl)#</cfoutput>">Voltar à fila</a>
                    <cfif reFindNoCase("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$", VARIABLES.raceTagSubmissionId)>
                        <cfset raceTagReopenUrl = "/racetag/?submission_id=" & encodeForURL(VARIABLES.raceTagSubmissionId)
                            & "&return_url=" & encodeForURL(VARIABLES.raceTagReturnUrl)/>
                        <a class="btn btn-outline-light" href="<cfoutput>#encodeForHTMLAttribute(raceTagReopenUrl)#</cfoutput>">Reabrir submissão</a>
                    </cfif>
                </div>
            <cfelse>
                <cfif len(VARIABLES.raceTagNotice)>
                    <div class="alert alert-info"><cfoutput>#encodeForHTML(VARIABLES.raceTagNotice)#</cfoutput></div>
                </cfif>

                <cfif VARIABLES.raceTagSubmissionReady>
                    <div class="alert alert-info py-2">
                        <div class="small text-uppercase fw-bold">Submissão da fila</div>
                        <cfoutput>
                            <code>#encodeForHTML(qRaceTagSubmission.submission_id)#</code>
                            · #encodeForHTML(qRaceTagSubmission.status_processamento)#
                            · #encodeForHTML(qRaceTagSubmission.status_publicacao)#
                        </cfoutput>
                    </div>
                </cfif>

                <cfinclude template="form.cfm"/>
            </cfif>
        </div>
    </div>
</section>
