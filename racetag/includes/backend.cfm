<cfparam name="URL.submission_id" default=""/>
<cfparam name="URL.vinculo_salvo" default=""/>
<cfparam name="URL.return_url" default=""/>
<cfparam name="FORM.submission_id" default=""/>
<cfparam name="FORM.return_url" default=""/>
<cfparam name="FORM.action" default=""/>
<cfparam name="FORM.url_resultado" default=""/>
<cfparam name="FORM.url_resultado_publica" default=""/>
<cfparam name="FORM.url_racetag" default=""/>
<cfparam name="FORM.cod_evento" default=""/>
<cfparam name="FORM.external_event_id" default=""/>
<cfparam name="FORM.path_evento" default=""/>
<cfparam name="FORM.id_evento" default=""/>
<cfparam name="FORM.previous_link_event_id" default=""/>
<cfparam name="FORM.preview_event_slug" default=""/>
<cfparam name="FORM.result_import_csrf" default=""/>
<cfparam name="FORM.open_results_override" default=""/>

<cfset VARIABLES.raceTagError = ""/>
<cfset VARIABLES.raceTagNotice = ""/>
<cfset VARIABLES.raceTagSubmissionId = lCase(trim(len(FORM.submission_id) ? FORM.submission_id : URL.submission_id)) />
<cfset VARIABLES.raceTagSubmissionReady = false/>
<cfset VARIABLES.raceTagSubmissionCanProcess = true/>
<cfset VARIABLES.raceTagSubmissionCanSaveLink = false/>
<cfset VARIABLES.raceTagSavedLinkEventId = 0/>
<cfset VARIABLES.raceTagLinkFeedback = {}/>
<cfset VARIABLES.raceTagLinkRedirect = ""/>
<cfset VARIABLES.raceTagReturnUrl = "/administracao/importacoes-resultados/"/>
<cfset VARIABLES.raceTagReturnCandidate = isSimpleValue(FORM.return_url) AND len(FORM.return_url)
    ? FORM.return_url : (isSimpleValue(URL.return_url) ? URL.return_url : "")/>
<!--- Only the queue's local path and URL-encoded query characters are allowed. --->
<cfif len(VARIABLES.raceTagReturnCandidate) LTE 2048 AND reFind(
    "^/administracao/importacoes-resultados/(?:\?(?:[A-Za-z0-9_.~+&=-]|%[0-9A-Fa-f]{2})+)?$", VARIABLES.raceTagReturnCandidate)
    AND NOT reFind("[\r\n]", VARIABLES.raceTagReturnCandidate)>
    <cfset VARIABLES.raceTagReturnUrl = VARIABLES.raceTagReturnCandidate/>
</cfif>
<cfset VARIABLES.raceTagPayloadIntentAvailable = false/>
<cfset VARIABLES.raceTagPayloadOpenResultsEnabled = true/>
<cfset VARIABLES.raceTagUnscopedAccess = isDefined("VARIABLES.businessEffectiveIsAdmin") AND VARIABLES.businessEffectiveIsAdmin/>
<cfset VARIABLES.raceTagScopeAccountId = isDefined("VARIABLES.businessPermissionAccountId") ? val(VARIABLES.businessPermissionAccountId) : 0/>
<cfset VARIABLES.raceTagStandaloneAllowed = VARIABLES.raceTagUnscopedAccess/>
<cfset qRaceTagSubmission = queryNew("id_resultado_importacao,submission_id,id_evento,client_id,cod_timer,external_account_id,external_event_id,url_resultado,url_resultado_publica,status_publicacao,open_results_enabled,status_processamento,tentativas")/>
<cfset VARIABLES.raceTagQueueService = createObject("component", "services.ResultImportQueueService")/>

<cfif NOT structKeyExists(SESSION, "resultImportManualCsrf") OR NOT len(trim(SESSION.resultImportManualCsrf & ""))>
    <cfset SESSION.resultImportManualCsrf = lCase(hash(createUUID() & now() & getTickCount(), "SHA-256"))/>
</cfif>
<cfset VARIABLES.raceTagCsrf = SESSION.resultImportManualCsrf/>
<cfset VARIABLES.raceTagLinkActorId = isDefined("REQUEST.businessIdentity.id") ? val(REQUEST.businessIdentity.id) : 0/>

<!--- Handle the write before pre-selection or rendering can read a provider URL. --->
<cfif compareNoCase(FORM.action, "salvar_vinculo") EQ 0>
    <cfset VARIABLES.raceTagLinkFeedback = {success=false, message="Não foi possível salvar o vínculo. Reabra a submissão e confira seu acesso."}/>
    <cfif compareNoCase(CGI.request_method, "POST") EQ 0 AND VARIABLES.raceTagUnscopedAccess AND VARIABLES.raceTagLinkActorId GT 0
        AND len(FORM.result_import_csrf) AND compare(FORM.result_import_csrf, VARIABLES.raceTagCsrf) EQ 0
        AND reFindNoCase("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$", trim(FORM.submission_id))>
        <cfif NOT reFind("^[1-9][0-9]{0,9}$", trim(FORM.id_evento)) OR val(FORM.id_evento) GT 2147483647
            OR NOT reFind("^(0|[1-9][0-9]{0,9})$", trim(FORM.previous_link_event_id)) OR val(FORM.previous_link_event_id) GT 2147483647>
            <cfset VARIABLES.raceTagLinkFeedback.message = "Escolha um evento ativo no catálogo antes de salvar o vínculo."/>
        <cfelse>
            <cftry>
                <cfset qRaceTagSaveOrigin = VARIABLES.raceTagQueueService.submission(VARIABLES.raceTagSubmissionId, true, 0)/>
                <cfset VARIABLES.raceTagLinkSourceMatches = false/>
                <cfif qRaceTagSaveOrigin.recordCount EQ 1 AND compareNoCase(trim(qRaceTagSaveOrigin.cod_timer), "racezone") EQ 0>
                    <cftry>
                        <cfset VARIABLES.raceTagLinkSourceMatches = VARIABLES.raceTagQueueService.sameSource(
                            {url_resultado=qRaceTagSaveOrigin.url_resultado, url_resultado_publica=qRaceTagSaveOrigin.url_resultado_publica,
                             external_event_id=qRaceTagSaveOrigin.external_event_id & ""},
                            FORM.url_resultado, FORM.external_event_id, FORM.preview_event_slug)/>
                        <cfcatch type="any"><cfset VARIABLES.raceTagLinkSourceMatches = false/></cfcatch>
                    </cftry>
                </cfif>
                <cfif NOT VARIABLES.raceTagLinkSourceMatches>
                    <cfset VARIABLES.raceTagLinkFeedback.message = "A prova externa exibida não corresponde à origem desta submissão. Reabra a chamada correta na fila."/>
                <cfelse>
                    <cfset VARIABLES.raceTagLinkResult = VARIABLES.raceTagQueueService.saveManualLink(
                        VARIABLES.raceTagSubmissionId, val(FORM.id_evento), val(FORM.previous_link_event_id), VARIABLES.raceTagLinkActorId)/>
                    <cfif listFind("saved,unchanged", VARIABLES.raceTagLinkResult.status)>
                        <cfset VARIABLES.raceTagLinkFlashKey = lCase(createUUID())/>
                        <cflock scope="session" type="exclusive" timeout="3">
                            <cfset SESSION.raceTagLinkFlash = {key=VARIABLES.raceTagLinkFlashKey, actorId=VARIABLES.raceTagLinkActorId,
                                submissionId=VARIABLES.raceTagSubmissionId, eventId=val(FORM.id_evento), status=VARIABLES.raceTagLinkResult.status}/>
                        </cflock>
                        <cfset VARIABLES.raceTagLinkRedirect = "/racetag/?submission_id=" & encodeForURL(VARIABLES.raceTagSubmissionId)
                            & "&vinculo_salvo=" & encodeForURL(VARIABLES.raceTagLinkFlashKey)
                            & "&return_url=" & encodeForURL(VARIABLES.raceTagReturnUrl)/>
                    <cfelseif VARIABLES.raceTagLinkResult.status EQ "invalid_event">
                        <cfset VARIABLES.raceTagLinkFeedback.message = "O evento selecionado não está ativo no catálogo. Reabra a submissão e escolha outro evento."/>
                    <cfelseif VARIABLES.raceTagLinkResult.status EQ "changed">
                        <cfset VARIABLES.raceTagLinkFeedback.message = "O vínculo foi alterado por outra ação. Reabra a submissão para conferir o vínculo atual."/>
                    <cfelse>
                        <cfset VARIABLES.raceTagLinkFeedback.message = "Esta chamada não está mais disponível para salvar o vínculo. Confira a chamada mais recente na fila."/>
                    </cfif>
                </cfif>
                <cfcatch type="any">
                    <cflog file="business_result_imports" type="warning" text="action=save_manual_link_failed submission_id=#VARIABLES.raceTagSubmissionId# actor_id=#VARIABLES.raceTagLinkActorId#"/>
                    <cfset VARIABLES.raceTagLinkFeedback.message = "Não foi possível confirmar o vínculo agora. Reabra a submissão para checar o estado atual."/>
                </cfcatch>
            </cftry>
        </cfif>
    </cfif>
    <cfif len(VARIABLES.raceTagLinkRedirect)>
        <cflocation addtoken="false" statuscode="303" url="#VARIABLES.raceTagLinkRedirect#"/>
    </cfif>
<cfelseif compareNoCase(CGI.request_method, "GET") EQ 0 AND VARIABLES.raceTagUnscopedAccess AND VARIABLES.raceTagLinkActorId GT 0
    AND len(URL.vinculo_salvo) AND structKeyExists(SESSION, "raceTagLinkFlash")>
    <cflock scope="session" type="exclusive" timeout="3">
        <cfif structKeyExists(SESSION, "raceTagLinkFlash")
            AND compare(SESSION.raceTagLinkFlash.key, URL.vinculo_salvo) EQ 0
            AND compare(SESSION.raceTagLinkFlash.submissionId, VARIABLES.raceTagSubmissionId) EQ 0
            AND SESSION.raceTagLinkFlash.actorId EQ VARIABLES.raceTagLinkActorId>
            <cfset VARIABLES.raceTagLinkFeedback = {success=true, eventId=SESSION.raceTagLinkFlash.eventId,
                message=SESSION.raceTagLinkFlash.status EQ "saved" ? "Vínculo salvo sem importar." : "Este vínculo já estava salvo."}/>
            <cfset structDelete(SESSION, "raceTagLinkFlash")/>
        </cfif>
    </cflock>
</cfif>

<cfif NOT structCount(VARIABLES.raceTagLinkFeedback) AND len(VARIABLES.raceTagSubmissionId)>
    <cfif reFindNoCase("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$", VARIABLES.raceTagSubmissionId)>
        <cfset qRaceTagSubmission = VARIABLES.raceTagQueueService.submission(
            VARIABLES.raceTagSubmissionId, VARIABLES.raceTagUnscopedAccess, VARIABLES.raceTagScopeAccountId)/>

        <cfif qRaceTagSubmission.recordcount AND compareNoCase(qRaceTagSubmission.cod_timer, "racezone") NEQ 0>
            <cfset VARIABLES.raceTagError = "A submissão informada não utiliza o adaptador RaceTag Pro."/>
        <cfelseif qRaceTagSubmission.recordcount>
            <cfset VARIABLES.raceTagSubmissionReady = true/>
            <cfset VARIABLES.raceTagSubmissionCanProcess = listFindNoCase("pendente,falhou", qRaceTagSubmission.queue_status) GT 0/>
            <cfset VARIABLES.raceTagSubmissionCanSaveLink = VARIABLES.raceTagUnscopedAccess AND VARIABLES.raceTagLinkActorId GT 0
                AND qRaceTagSubmission.queue_status EQ "pendente"/>
            <cfset VARIABLES.raceTagSavedLinkEventId = val(qRaceTagSubmission.saved_link_event_id & "")/>
            <cfset VARIABLES.raceTagPayloadIntentAvailable = true/>
            <cfset VARIABLES.raceTagPayloadOpenResultsEnabled = qRaceTagSubmission.open_results_enabled/>
            <cfif NOT VARIABLES.raceTagUnscopedAccess>
                <!--- Para contas externas, a fonte permanece a mesma validada no envio da API. --->
                <cfset FORM.url_resultado = qRaceTagSubmission.url_resultado/>
                <cfset FORM.url_resultado_publica = qRaceTagSubmission.url_resultado_publica/>
                <cfif len(trim(qRaceTagSubmission.external_event_id & ""))>
                    <cfset FORM.external_event_id = qRaceTagSubmission.external_event_id/>
                    <cfset FORM.cod_evento = qRaceTagSubmission.external_event_id/>
                </cfif>
            <cfelseif NOT len(trim(FORM.url_resultado))>
                <cfset FORM.url_resultado = qRaceTagSubmission.url_resultado/>
            </cfif>
            <cfif VARIABLES.raceTagUnscopedAccess AND NOT len(trim(FORM.url_resultado_publica))>
                <cfset FORM.url_resultado_publica = qRaceTagSubmission.url_resultado_publica/>
            </cfif>
            <cfif VARIABLES.raceTagUnscopedAccess AND NOT len(trim(FORM.external_event_id)) AND len(trim(qRaceTagSubmission.external_event_id & ""))>
                <cfset FORM.external_event_id = qRaceTagSubmission.external_event_id/>
            </cfif>
            <cfif VARIABLES.raceTagUnscopedAccess AND NOT len(trim(FORM.cod_evento)) AND len(trim(qRaceTagSubmission.external_event_id & ""))>
                <cfset FORM.cod_evento = qRaceTagSubmission.external_event_id/>
            </cfif>
            <cfif NOT len(trim(FORM.id_evento)) AND qRaceTagSubmission.link_source EQ "manual" AND VARIABLES.raceTagSavedLinkEventId GT 0>
                <cfset FORM.id_evento = VARIABLES.raceTagSavedLinkEventId/>
            <cfelseif NOT len(trim(FORM.id_evento)) AND val(qRaceTagSubmission.id_evento) GT 0>
                <cfset FORM.id_evento = qRaceTagSubmission.id_evento/>
            </cfif>

            <cfif NOT len(trim(FORM.id_evento)) AND val(qRaceTagSubmission.suggested_event_id) GT 0>
                <cfset FORM.id_evento = qRaceTagSubmission.suggested_event_id/>
                <cfif qRaceTagSubmission.link_source NEQ "manual">
                    <cfset VARIABLES.raceTagNotice = qRaceTagSubmission.link_source EQ "history"
                        ? "Vínculo reaproveitado do histórico deste evento externo."
                        : "Evento pré-selecionado pela URL cadastrada em url_resultado ou url_wiclax. Confira o vínculo antes de processar."/>
                </cfif>
            <cfelseif qRaceTagSubmission.link_source EQ "ambiguous">
                <cfset VARIABLES.raceTagNotice = "Há mais de um evento compatível com esta origem. Escolha o vínculo correto manualmente."/>
            </cfif>
            <cfif qRaceTagSubmission.link_source EQ "manual">
                <cfset VARIABLES.raceTagNotice = "Vínculo salvo anteriormente para este evento externo."/>
            </cfif>
            <cfif qRaceTagSubmission.queue_status EQ "arquivado">
                <cfset VARIABLES.raceTagNotice = "Esta chamada está arquivada: uma submissão posterior deste evento já foi processada. Consulte o histórico da fila."/>
            </cfif>
        <cfelse>
            <cfset VARIABLES.raceTagError = "A submissão informada não foi encontrada na fila."/>
        </cfif>
    <cfelse>
        <cfset VARIABLES.raceTagError = "O identificador da submissão é inválido."/>
    </cfif>
</cfif>

<!--- A edição de uma prova só pode iniciar a conferência avulsa. A fila e os POSTs mantêm sua própria seleção. --->
<cfif VARIABLES.raceTagStandaloneAllowed AND NOT len(VARIABLES.raceTagSubmissionId)
    AND CGI.request_method EQ "GET" AND structKeyExists(URL, "id_evento")>
    <cfif NOT isSimpleValue(URL.id_evento) OR NOT reFind("^[1-9][0-9]{0,9}$", URL.id_evento) OR val(URL.id_evento) GT 2147483647>
        <cfset VARIABLES.raceTagError = "Identificador de evento inválido."/>
    <cfelse>
        <cfquery name="qRaceTagEntry">
            SELECT id_evento, nome_evento, url_wiclax, url_resultado
            FROM public.tb_evento_corridas
            WHERE id_evento = <cfqueryparam cfsqltype="cf_sql_integer" value="#URL.id_evento#"/>
              AND ativo = true
        </cfquery>
        <cfif qRaceTagEntry.recordCount EQ 1>
            <cfset FORM.id_evento = qRaceTagEntry.id_evento[1]/>
            <cfset VARIABLES.raceTagNotice = "Evento selecionado para conferência: " & qRaceTagEntry.nome_evento[1] & " (ID " & FORM.id_evento & ")."/>
            <!--- Só consultar automaticamente endereços específicos de prova nos hosts oficiais. --->
            <cfset raceTagEntryMatcher = new services.RaceTagCatalogMatcher()/>
            <cfset VARIABLES.raceTagSavedPublicUrl = trim(qRaceTagEntry.url_resultado[1] & "")/>
            <cfloop array="#[qRaceTagEntry.url_wiclax[1] & '', VARIABLES.raceTagSavedPublicUrl]#" item="raceTagEntryUrl">
                <cfset raceTagEntryUrl = reReplaceNoCase(trim(raceTagEntryUrl), "^https?://resultados\.racezone\.com\.br/", "https://resultados.racetag.com.br/")/>
                <cfif reFind("^https://result(?:ados)?\.racetag\.com\.br/", raceTagEntryUrl)>
                    <cfif NOT len(FORM.url_resultado)>
                        <cfset FORM.url_resultado = raceTagEntryMatcher.reviewUrl(raceTagEntryUrl, true)/>
                    </cfif>
                    <cfif len(raceTagEntryMatcher.reviewUrl(raceTagEntryUrl))>
                        <cfset FORM.url_resultado_publica = raceTagEntryUrl/>
                    </cfif>
                </cfif>
            </cfloop>
            <cfif NOT len(FORM.url_resultado)>
                <cfset FORM.url_resultado = FORM.url_resultado_publica/>
            </cfif>
            <cfif NOT len(FORM.url_resultado)>
                <cfset VARIABLES.raceTagNotice &= " Informe a URL RaceTag para ler e conferir o evento."/>
            </cfif>
        <cfelse>
            <cfset VARIABLES.raceTagError = "Evento não encontrado ou inativo."/>
        </cfif>
    </cfif>
</cfif>

<cfif NOT VARIABLES.raceTagStandaloneAllowed AND NOT VARIABLES.raceTagSubmissionReady AND NOT len(VARIABLES.raceTagError)>
    <cfset VARIABLES.raceTagError = "Selecione uma submissão autorizada na fila de resultados para iniciar o processamento."/>
</cfif>
