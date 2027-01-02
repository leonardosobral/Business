<cfparam name="URL.pagina" default="1"/>
<cfparam name="URL.busca" default=""/>
<cfparam name="URL.publicacao" default=""/>
<cfparam name="URL.timer" default=""/>
<cfparam name="URL.cliente" default=""/>
<cfparam name="URL.periodo" default="30"/>
<cfparam name="URL.id" default=""/>
<cfparam name="URL.grupo" default=""/>
<cfparam name="URL.vinculo" default=""/>
<cfparam name="URL.status" default="#reFindNoCase('^[0-9a-f]{32}$', URL.grupo & '') ? '' : 'pendente'#"/>
<cfparam name="URL.descarte" default=""/>
<cfparam name="URL.processamento" default=""/>
<cfparam name="FORM.result_import_queue_action" default=""/>
<cfparam name="FORM.submission_id" default=""/>
<cfparam name="FORM.result_import_queue_csrf" default=""/>
<cfparam name="FORM.search" default=""/>
<cfparam name="FORM.event_id" default=""/>
<cfparam name="FORM.previous_event_id" default=""/>
<cfparam name="FORM.review_stamp" default=""/>
<cfparam name="FORM.paired_number" default=""/>
<cfparam name="FORM.uf" default=""/>
<cfparam name="FORM.name" default=""/>
<cfparam name="FORM.start_date" default=""/>
<cfparam name="FORM.end_date" default=""/>
<cfparam name="FORM.city_id" default=""/>
<cfparam name="FORM.event_type" default=""/>

<cfset VARIABLES.resultImportError = ""/>
<cfset VARIABLES.resultImportDetailError = ""/>
<cfset VARIABLES.resultImportSchemaReady = false/>
<cfset VARIABLES.resultImportPerPage = 25/>
<cfset VARIABLES.resultImportPage = max(1, val(URL.pagina))/>
<cfset VARIABLES.resultImportSearch = left(trim(URL.busca & ""), 160)/>
<cfset VARIABLES.resultImportStatus = lCase(trim(URL.status & ""))/>
<cfset VARIABLES.resultImportPublicationStatus = lCase(trim(URL.publicacao & ""))/>
<cfset VARIABLES.resultImportTimer = left(lCase(trim(URL.timer & "")), 64)/>
<cfset VARIABLES.resultImportClient = left(lCase(trim(URL.cliente & "")), 128)/>
<cfset VARIABLES.resultImportPeriodDays = listFind("0,1,7,30,90", trim(URL.periodo & "")) ? val(URL.periodo) : 30/>
<cfset VARIABLES.resultImportSelectedId = lCase(trim(URL.id & ""))/>
<cfset VARIABLES.resultImportGroup = reFindNoCase("^[0-9a-f]{32}$", URL.grupo & "") ? lCase(URL.grupo) : ""/>
<cfset VARIABLES.resultImportLinkFilter = ""/>
<cfif VARIABLES.resultImportStatus EQ "pendente" AND NOT len(VARIABLES.resultImportGroup) AND listFindNoCase("com,sem,revisao,bloqueios", URL.vinculo)>
    <!--- Saved review URLs continue directly to the link triage. --->
    <cfset VARIABLES.resultImportLinkFilter = compareNoCase(URL.vinculo,"revisao") EQ 0 ? "sem" : lCase(URL.vinculo)/>
</cfif>
<cfset VARIABLES.resultImportTotal = 0/>
<cfset VARIABLES.resultImportTotalPages = 1/>
<cfset VARIABLES.resultImportOffset = 0/>
<cfset VARIABLES.resultImportUnscopedAccess = isDefined("VARIABLES.businessEffectiveIsAdmin") AND VARIABLES.businessEffectiveIsAdmin/>
<cfset VARIABLES.resultImportScopeAccountId = isDefined("VARIABLES.businessPermissionAccountId") ? val(VARIABLES.businessPermissionAccountId) : 0/>
<cfset VARIABLES.resultImportCanProcess = businessHasPermission("result_imports.process")/>
<cfset VARIABLES.resultImportLinkActor = isDefined("REQUEST.businessIdentity.id") ? val(REQUEST.businessIdentity.id) : 0/>
<cfset VARIABLES.resultImportCanSaveLink = VARIABLES.resultImportUnscopedAccess AND VARIABLES.resultImportCanProcess
    AND VARIABLES.resultImportLinkActor GT 0/>
<cfset VARIABLES.resultImportDiscardOutcome = lCase(trim(URL.descarte & ""))/>
<cfset VARIABLES.resultImportRunReport = []/>

<cfif NOT structKeyExists(SESSION, "resultImportQueueCsrf") OR NOT len(trim(SESSION.resultImportQueueCsrf & ""))>
    <cfset SESSION.resultImportQueueCsrf = lCase(hash(createUUID() & now() & getTickCount(), "SHA-256"))/>
</cfif>
<cfset VARIABLES.resultImportQueueCsrf = SESSION.resultImportQueueCsrf/>

<!--- Only explicit suggestion/preview requests read provider metadata. --->
<cfif listFindNoCase("buscar_vinculo,salvar_vinculo,sugerir_vinculo,comparar_vinculo,confirmar_vinculo_lote,inspecionar_fonte_resultado,preparar_evento_expresso,buscar_municipio_expresso,criar_evento_expresso,aguardar_dados,retomar_dados,listar_provaveis_lote,listar_expresso_lote,criar_evento_expresso_lote", FORM.result_import_queue_action)>
    <cfset VARIABLES.resultImportLinkHttp = 200/>
    <cfset VARIABLES.resultImportLinkResponse = {status="ok"}/>
    <cfif compareNoCase(CGI.request_method, "POST") NEQ 0>
        <cfheader name="Allow" value="POST"/>
        <cfset VARIABLES.resultImportLinkHttp = 405/>
        <cfset VARIABLES.resultImportLinkResponse = {status="method_not_allowed",error="Use a ação de vínculo da fila."}/>
    <cfelseif NOT VARIABLES.resultImportCanSaveLink OR NOT isSimpleValue(FORM.result_import_queue_csrf) OR NOT len(trim(FORM.result_import_queue_csrf & ""))
        OR compare(FORM.result_import_queue_csrf, VARIABLES.resultImportQueueCsrf) NEQ 0>
        <cfset VARIABLES.resultImportLinkHttp = 403/>
        <cfset VARIABLES.resultImportLinkResponse = {status="forbidden",error="Vínculo indisponível. Recarregue a fila e confira seu acesso."}/>
    <cfelse>
        <cftry>
            <cfif listFindNoCase("listar_provaveis_lote,listar_expresso_lote", FORM.result_import_queue_action)>
                <cfset VARIABLES.resultImportLinkService = new services.ResultImportQueueService()/>
                <cfset VARIABLES.resultImportLinkResponse.items = VARIABLES.resultImportLinkService.reviewedBatch(
                    FORM.result_import_queue_action EQ "listar_provaveis_lote" ? "probable" : "express")/>
            <cfelseif listFindNoCase("aguardar_dados,retomar_dados", FORM.result_import_queue_action)>
                <cfset VARIABLES.resultImportHoldId = isSimpleValue(FORM.submission_id) ? lCase(trim(FORM.submission_id & "")) : ""/>
                <cfset VARIABLES.resultImportAwaitingData = compareNoCase(FORM.result_import_queue_action,"aguardar_dados") EQ 0/>
                <cfif NOT reFindNoCase("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$",VARIABLES.resultImportHoldId)>
                    <cfset VARIABLES.resultImportLinkHttp = 400/>
                    <cfset VARIABLES.resultImportLinkResponse = {status="invalid_request",error="Selecione uma submissão válida."}/>
                <cfelse>
                    <cfset VARIABLES.resultImportHoldService = new services.ResultImportQueueService()/>
                    <cfif VARIABLES.resultImportHoldService.setAwaitingData(VARIABLES.resultImportHoldId,VARIABLES.resultImportLinkActor,VARIABLES.resultImportAwaitingData)>
                        <cfset VARIABLES.resultImportLinkResponse = VARIABLES.resultImportAwaitingData
                            ? {status="awaiting_data",message="Prova movida para Aguardando dados. Os envios foram preservados."}
                            : {status="resumed_data",message="Prova devolvida para Pendentes."}/>
                    <cfelse>
                        <cfset VARIABLES.resultImportLinkHttp = 409/>
                        <cfset VARIABLES.resultImportLinkResponse = {status="unavailable",error="A prova mudou de estado ou recebeu um envio mais recente. Atualize a fila e tente novamente."}/>
                    </cfif>
                </cfif>
            <cfelseif compareNoCase(FORM.result_import_queue_action, "buscar_vinculo") EQ 0>
                <cfset VARIABLES.resultImportLinkTerm = trim(FORM.search & "")/>
                <cfset VARIABLES.resultImportLinkResponse.events = []/>
                <cfif len(VARIABLES.resultImportLinkTerm) GT 100>
                    <cfset VARIABLES.resultImportLinkHttp = 400/>
                    <cfset VARIABLES.resultImportLinkResponse = {status="invalid_request",error="Digite até 100 caracteres para buscar a prova."}/>
                <cfelseif len(VARIABLES.resultImportLinkTerm) GTE 3
                    OR reFind("^[1-9][0-9]?$", VARIABLES.resultImportLinkTerm)>
                    <cfset VARIABLES.resultImportLinkService = new services.ResultImportQueueService()/>
                    <cfset VARIABLES.resultImportLinkResponse.events = VARIABLES.resultImportLinkService.searchManualLinkEvents(VARIABLES.resultImportLinkTerm)/>
                </cfif>
            <cfelseif listFindNoCase("comparar_vinculo,confirmar_vinculo_lote", FORM.result_import_queue_action)>
                <!--- One independent decision per POST. Never accept an arbitrary pair or a replacement link in a batch. --->
                <cfset VARIABLES.reviewConfirm = FORM.result_import_queue_action EQ "confirmar_vinculo_lote"/>
                <cfset VARIABLES.reviewSubmission = isSimpleValue(FORM.submission_id) ? lCase(trim(FORM.submission_id & "")) : ""/>
                <cfif NOT reFind("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$", VARIABLES.reviewSubmission)
                    OR (VARIABLES.reviewConfirm AND (NOT isSimpleValue(FORM.event_id) OR NOT reFind("^[1-9][0-9]{0,9}$",FORM.event_id)
                        OR val(FORM.event_id) GT 2147483647 OR NOT isSimpleValue(FORM.review_stamp) OR NOT reFindNoCase("^[a-f0-9]{64}$",FORM.review_stamp)))>
                    <cfset VARIABLES.resultImportLinkHttp = 400/>
                    <cfset VARIABLES.resultImportLinkResponse = {status="invalid_request",error="Confira a submissão e o evento selecionado."}/>
                <cfelse>
                    <cfsetting requesttimeout="35"/>
                    <cfset VARIABLES.reviewService = new services.RaceTagReviewSuggestionService()/>
                    <cfset VARIABLES.reviewData = VARIABLES.reviewService.compareSuggestion(VARIABLES.reviewSubmission,NOT VARIABLES.reviewConfirm)/>
                    <cfset VARIABLES.reviewPaired = VARIABLES.reviewData.pairedNumber ?: 0/>
                    <cfset VARIABLES.reviewMatched = false/>
                    <cfloop array="#VARIABLES.reviewData.events#" item="reviewEvent">
                        <!--- Ordered fields keep the evidence stamp stable across CF struct orderings. --->
                        <cfset VARIABLES.reviewSource = VARIABLES.reviewData.source/>
                        <cfset reviewEvent.stamp = hash(serializeJSON([VARIABLES.reviewSubmission,
                            VARIABLES.reviewPaired,VARIABLES.reviewData.timerUrl ?: "",VARIABLES.reviewData.timerPublicUrl ?: "",
                            VARIABLES.reviewData.memberNumbers ?: [],
                            VARIABLES.reviewData.status,arrayLen(VARIABLES.reviewData.events),VARIABLES.reviewSource.explicitState,
                            reviewEvent.sameCity,reviewEvent.sameDate,reviewEvent.editionConflict,reviewEvent.incomplete,VARIABLES.reviewSource.incomplete,
                            VARIABLES.reviewSource.name,VARIABLES.reviewSource.startDate,VARIABLES.reviewSource.endDate,
                            VARIABLES.reviewSource.place,VARIABLES.reviewSource.distances,VARIABLES.reviewSource.url,VARIABLES.reviewSource.publicUrl,
                            VARIABLES.reviewSource.authorization,reviewEvent.eventId,reviewEvent.label,reviewEvent.endDate,reviewEvent.distances,
                            reviewEvent.nameCandidate,reviewEvent.cityComparison,reviewEvent.stateComparison,
                            reviewEvent.technicalComparison,reviewEvent.publicComparison,
                            reviewEvent.url,reviewEvent.publicUrl,reviewEvent.hasResults,reviewEvent.hasUrls,reviewEvent.urlMatch]),"SHA-256")/>
                        <cfif VARIABLES.reviewConfirm AND reviewEvent.eventId EQ val(FORM.event_id) AND compare(reviewEvent.stamp,FORM.review_stamp) EQ 0>
                            <cfset VARIABLES.reviewMatched = true/>
                        </cfif>
                    </cfloop>
                    <cfif NOT VARIABLES.reviewConfirm>
                        <cfset VARIABLES.resultImportLinkResponse = VARIABLES.reviewData/>
                    <cfelseif NOT VARIABLES.reviewMatched OR NOT isSimpleValue(FORM.paired_number)
                        OR compare(trim(FORM.paired_number & ""),VARIABLES.reviewPaired GT 0 ? toString(VARIABLES.reviewPaired) : "") NEQ 0>
                        <cfset VARIABLES.resultImportLinkHttp = 409/>
                        <cfset VARIABLES.resultImportLinkResponse = {status="changed",error="A sugestão mudou ou não está disponível. Confira novamente."}/>
                    <cfelse>
                        <cfset VARIABLES.reviewQueue = new services.ResultImportQueueService()/>
                        <cfset VARIABLES.resultImportLinkResponse = VARIABLES.reviewQueue.saveManualLink(
                            VARIABLES.reviewSubmission,val(FORM.event_id),0,VARIABLES.resultImportLinkActor,true,VARIABLES.reviewPaired)/>
                        <cfif NOT listFind("saved,unchanged",VARIABLES.resultImportLinkResponse.status)>
                            <cfset VARIABLES.resultImportLinkHttp = 409/>
                            <cfset VARIABLES.resultImportLinkResponse.error = VARIABLES.resultImportLinkResponse.status EQ "conflict"
                                ? "Outra fonte usa este evento. Confira o vínculo individualmente."
                                : "A submissão ou o cadastro mudou. Atualize a fila antes de vincular."/>
                            <cfif VARIABLES.resultImportLinkResponse.status EQ "pair_mismatch">
                                <cfset VARIABLES.resultImportLinkResponse.error = "Não foi possível confirmar o mesmo código, cloudId e percursos nas origens. Nenhum vínculo foi salvo."/>
                            </cfif>
                        </cfif>
                    </cfif>
                </cfif>
            <cfelseif listFindNoCase("sugerir_vinculo,inspecionar_fonte_resultado,preparar_evento_expresso", FORM.result_import_queue_action)>
                <cfset VARIABLES.resultImportLinkSubmissionId = isSimpleValue(FORM.submission_id) ? lCase(trim(FORM.submission_id & "")) : ""/>
                <cfif NOT reFindNoCase("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$", VARIABLES.resultImportLinkSubmissionId)>
                    <cfset VARIABLES.resultImportLinkHttp = 400/>
                    <cfset VARIABLES.resultImportLinkResponse = {status="invalid_request",error="Selecione uma submissão válida para conferir a prova."}/>
                <cfelse>
                    <cfsetting requesttimeout="20"/>
                    <cfset VARIABLES.resultImportSuggestionService = new services.RaceTagReviewSuggestionService()/>
                    <cfif compareNoCase(FORM.result_import_queue_action, "preparar_evento_expresso") EQ 0>
                        <cfset VARIABLES.resultImportLinkResponse = VARIABLES.resultImportSuggestionService.prepareExpressEvent(VARIABLES.resultImportLinkSubmissionId)/>
                    <cfelseif compareNoCase(FORM.result_import_queue_action, "inspecionar_fonte_resultado") EQ 0>
                        <cfset VARIABLES.resultImportLinkResponse = VARIABLES.resultImportSuggestionService.inspectSource(VARIABLES.resultImportLinkSubmissionId)/>
                    <cfelse>
                        <cfset VARIABLES.resultImportLinkResponse = VARIABLES.resultImportSuggestionService.analyze(VARIABLES.resultImportLinkSubmissionId)/>
                    </cfif>
                </cfif>
            <cfelseif compareNoCase(FORM.result_import_queue_action, "buscar_municipio_expresso") EQ 0>
                <cfset VARIABLES.resultImportExpressUf = isSimpleValue(FORM.uf) ? uCase(trim(FORM.uf & "")) : ""/>
                <cfset VARIABLES.resultImportExpressSearch = isSimpleValue(FORM.search) ? trim(FORM.search & "") : ""/>
                <cfif NOT listFind("AC,AL,AP,AM,BA,CE,DF,ES,GO,MA,MT,MS,MG,PA,PB,PR,PE,PI,RJ,RN,RS,RO,RR,SC,SP,SE,TO", VARIABLES.resultImportExpressUf)
                    OR NOT isSimpleValue(FORM.search) OR len(VARIABLES.resultImportExpressSearch) GT 100
                    OR reFind("[[:cntrl:]]", VARIABLES.resultImportExpressSearch)>
                    <cfset VARIABLES.resultImportLinkHttp = 400/>
                    <cfset VARIABLES.resultImportLinkResponse = {status="invalid_request",error="Escolha a UF e digite até 100 caracteres para buscar o município."}/>
                <cfelse>
                    <cfset VARIABLES.resultImportLinkService = new services.ResultImportQueueService()/>
                    <cfset VARIABLES.resultImportLinkResponse.cities = VARIABLES.resultImportLinkService.expressCityChoices(
                        VARIABLES.resultImportExpressUf, VARIABLES.resultImportExpressSearch)/>
                </cfif>
            <cfelseif listFindNoCase("criar_evento_expresso,criar_evento_expresso_lote", FORM.result_import_queue_action)>
                <cfset VARIABLES.resultImportLinkSubmissionId = isSimpleValue(FORM.submission_id) ? lCase(trim(FORM.submission_id & "")) : ""/>
                <cfset VARIABLES.resultImportExpress = {
                    name = isSimpleValue(FORM.name) ? trim(FORM.name & "") : "",
                    startDate = isSimpleValue(FORM.start_date) ? trim(FORM.start_date & "") : "",
                    endDate = isSimpleValue(FORM.end_date) ? trim(FORM.end_date & "") : "",
                    uf = isSimpleValue(FORM.uf) ? uCase(trim(FORM.uf & "")) : "",
                    cityId = isSimpleValue(FORM.city_id) ? trim(FORM.city_id & "") : "",
                    type = isSimpleValue(FORM.event_type) ? lCase(trim(FORM.event_type & "")) : ""
                }/>
                <cfif isSimpleValue(FORM.end_date) AND NOT len(VARIABLES.resultImportExpress.endDate)>
                    <cfset VARIABLES.resultImportExpress.endDate = VARIABLES.resultImportExpress.startDate/>
                </cfif>
                <cfif NOT reFindNoCase("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$", VARIABLES.resultImportLinkSubmissionId)
                    OR NOT len(VARIABLES.resultImportExpress.name) OR len(VARIABLES.resultImportExpress.name) GT 180
                    OR reFind("[<>[:cntrl:]]", VARIABLES.resultImportExpress.name)
                    OR NOT reFind("^[0-9]{4}-[0-9]{2}-[0-9]{2}$", VARIABLES.resultImportExpress.startDate)
                    OR NOT reFind("^[0-9]{4}-[0-9]{2}-[0-9]{2}$", VARIABLES.resultImportExpress.endDate)
                    OR NOT listFind("AC,AL,AP,AM,BA,CE,DF,ES,GO,MA,MT,MS,MG,PA,PB,PR,PE,PI,RJ,RN,RS,RO,RR,SC,SP,SE,TO", VARIABLES.resultImportExpress.uf)
                    OR NOT reFind("^[1-9][0-9]{0,9}$", VARIABLES.resultImportExpress.cityId)
                    OR val(VARIABLES.resultImportExpress.cityId) GT 2147483647
                    OR NOT listFind("rua,trail,treino", VARIABLES.resultImportExpress.type)>
                    <cfset VARIABLES.resultImportLinkHttp = 422/>
                    <cfset VARIABLES.resultImportLinkResponse = {status="invalid",error="Confira nome, datas, município e tipo de prova antes de cadastrar."}/>
                <cfelse>
                    <cfset VARIABLES.resultImportExpress.cityId = val(VARIABLES.resultImportExpress.cityId)/>
                    <cfset VARIABLES.resultImportLinkService = new services.ResultImportQueueService()/>
                    <cfset VARIABLES.expressArgs = { submissionId=VARIABLES.resultImportLinkSubmissionId,
                        eventData=VARIABLES.resultImportExpress, actorId=VARIABLES.resultImportLinkActor, remoteAddress=CGI.remote_addr }/>
                    <cfif FORM.result_import_queue_action EQ "criar_evento_expresso_lote">
                        <cfset VARIABLES.expressArgs.reviewStamp = isSimpleValue(FORM.review_stamp) ? trim(FORM.review_stamp & "") : ""/>
                    </cfif>
                    <cfset VARIABLES.resultImportLinkOutcome = VARIABLES.resultImportLinkService.createExpressEvent(argumentCollection=VARIABLES.expressArgs)/>
                    <cfswitch expression="#VARIABLES.resultImportLinkOutcome.status#">
                        <cfcase value="created">
                            <cfset VARIABLES.resultImportLinkHttp = 201/>
                            <cfset VARIABLES.resultImportLinkResponse = {status="created",eventId=VARIABLES.resultImportLinkOutcome.eventId,
                                message="Evento cadastrado e vinculado. O cron só importa se o provedor autorizar."}/>
                        </cfcase>
                        <cfcase value="duplicate">
                            <cfset VARIABLES.resultImportLinkHttp = 409/>
                            <cfset VARIABLES.resultImportLinkResponse = {status="duplicate",events=VARIABLES.resultImportLinkOutcome.events ?: [],
                                error=VARIABLES.resultImportLinkOutcome.message ?: "Já existe uma prova parecida no catálogo. Confira antes de criar outra."}/>
                        </cfcase>
                        <cfcase value="invalid">
                            <cfset VARIABLES.resultImportLinkHttp = 422/>
                            <cfset VARIABLES.resultImportLinkResponse = {status="invalid",
                                error=VARIABLES.resultImportLinkOutcome.message ?: "Confira nome, datas, município e tipo de prova antes de cadastrar."}/>
                        </cfcase>
                        <cfcase value="unavailable">
                            <cfset VARIABLES.resultImportLinkHttp = 409/>
                            <cfset VARIABLES.resultImportLinkResponse = {status="unavailable",
                                error=VARIABLES.resultImportLinkOutcome.message ?: "A submissão mudou ou já tem um vínculo. Atualize a fila."}/>
                        </cfcase>
                        <cfdefaultcase>
                            <cfthrow type="RaceTag.UnexpectedExpressOutcome"/>
                        </cfdefaultcase>
                    </cfswitch>
                </cfif>
            <cfelse>
                <cfset VARIABLES.resultImportLinkSubmissionId = lCase(trim(FORM.submission_id & ""))/>
                <cfset VARIABLES.resultImportLinkEventId = trim(FORM.event_id & "")/>
                <cfset VARIABLES.resultImportLinkPreviousId = trim(FORM.previous_event_id & "")/>
                <cfif NOT reFindNoCase("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$", VARIABLES.resultImportLinkSubmissionId)
                    OR NOT reFind("^[1-9][0-9]{0,9}$", VARIABLES.resultImportLinkEventId)
                    OR NOT reFind("^(0|[1-9][0-9]{0,9})$", VARIABLES.resultImportLinkPreviousId)
                    OR val(VARIABLES.resultImportLinkEventId) GT 2147483647 OR val(VARIABLES.resultImportLinkPreviousId) GT 2147483647>
                    <cfset VARIABLES.resultImportLinkHttp = 400/>
                    <cfset VARIABLES.resultImportLinkResponse = {status="invalid_request",error="Selecione uma prova válida para esta submissão."}/>
                <cfelse>
                    <cfset VARIABLES.resultImportLinkService = new services.ResultImportQueueService()/>
                    <cfset VARIABLES.resultImportLinkOutcome = VARIABLES.resultImportLinkService.saveManualLink(
                        VARIABLES.resultImportLinkSubmissionId, val(VARIABLES.resultImportLinkEventId),
                        val(VARIABLES.resultImportLinkPreviousId), VARIABLES.resultImportLinkActor)/>
                    <cfswitch expression="#VARIABLES.resultImportLinkOutcome.status#">
                        <cfcase value="saved">
                            <cfset VARIABLES.resultImportLinkResponse = {status="saved",message="Vínculo salvo sem importar. O cron só importa se o provedor autorizar."}/>
                        </cfcase>
                        <cfcase value="unchanged">
                            <cfset VARIABLES.resultImportLinkResponse = {status="unchanged",message="Esta prova já é o vínculo salvo. Nenhum resultado foi importado por esta ação."}/>
                        </cfcase>
                        <cfcase value="invalid_event">
                            <cfset VARIABLES.resultImportLinkHttp = 422/>
                            <cfset VARIABLES.resultImportLinkResponse = {status="invalid_event",error="A prova selecionada não está mais ativa. Escolha outra prova."}/>
                        </cfcase>
                        <cfcase value="changed">
                            <cfset VARIABLES.resultImportLinkHttp = 409/>
                            <cfset VARIABLES.resultImportLinkResponse = {status="changed",error="O vínculo mudou desde que você abriu a fila. Atualize a lista antes de salvar."}/>
                        </cfcase>
                        <cfcase value="unavailable">
                            <cfset VARIABLES.resultImportLinkHttp = 409/>
                            <cfset VARIABLES.resultImportLinkResponse = {status="unavailable",error="A submissão já mudou de estado ou deixou de ser a mais recente. Atualize a fila."}/>
                        </cfcase>
                        <cfdefaultcase>
                            <cfthrow type="RaceTag.UnexpectedLinkOutcome"/>
                        </cfdefaultcase>
                    </cfswitch>
                </cfif>
            </cfif>
            <cfcatch type="any">
                <cflog file="business_result_imports" type="error" text="action=queue_link_error actor_id=#VARIABLES.resultImportLinkActor#"/>
                <cfset VARIABLES.resultImportLinkHttp = 500/>
                <cfset VARIABLES.resultImportLinkResponse = {status="error",error="A fila não conseguiu concluir a ação de vínculo. Atualize a lista e tente novamente."}/>
            </cfcatch>
        </cftry>
    </cfif>

    <cfsetting showdebugoutput="false"/>
    <cfheader statuscode="#VARIABLES.resultImportLinkHttp#"/>
    <cfheader name="Cache-Control" value="no-store"/>
    <cfheader name="X-Content-Type-Options" value="nosniff"/>
    <cfcontent type="application/json; charset=utf-8" reset="true"/>
    <cfoutput>#serializeJSON(VARIABLES.resultImportLinkResponse)#</cfoutput>
    <cfabort/>
</cfif>

<cfif NOT listFindNoCase("pendente,nao_importar,aguardando_dados,testes,processando,processado,falhou,cancelado,arquivado", VARIABLES.resultImportStatus)>
    <cfset VARIABLES.resultImportStatus = ""/>
</cfif>
<cfif NOT listFindNoCase("extraoficial,final,atualizacao", VARIABLES.resultImportPublicationStatus)>
    <cfset VARIABLES.resultImportPublicationStatus = ""/>
</cfif>

<cfset VARIABLES.resultImportFilters = {
    days=VARIABLES.resultImportPeriodDays, search=VARIABLES.resultImportSearch,
    status=VARIABLES.resultImportStatus, status_publicacao=VARIABLES.resultImportPublicationStatus,
    cod_timer=VARIABLES.resultImportTimer, client_id=VARIABLES.resultImportClient,
    event_group=VARIABLES.resultImportGroup, link=VARIABLES.resultImportLinkFilter, page=VARIABLES.resultImportPage
}/>
<cfset VARIABLES.resultImportQueueReturn = "./?periodo=" & VARIABLES.resultImportPeriodDays
    & "&pagina=" & VARIABLES.resultImportPage
    & "&status=" & encodeForURL(VARIABLES.resultImportStatus)
    & "&publicacao=" & encodeForURL(VARIABLES.resultImportPublicationStatus)
    & "&timer=" & encodeForURL(VARIABLES.resultImportTimer)
    & "&cliente=" & encodeForURL(VARIABLES.resultImportClient)
    & "&busca=" & encodeForURL(VARIABLES.resultImportSearch)
    & "&grupo=" & encodeForURL(VARIABLES.resultImportGroup)
    & "&vinculo=" & encodeForURL(VARIABLES.resultImportLinkFilter)/>

<cfif structKeyExists(SESSION, "resultImportRunFlash") AND len(URL.processamento)>
    <cflock scope="session" type="exclusive" timeout="3">
        <cfif structKeyExists(SESSION, "resultImportRunFlash")
            AND compare(SESSION.resultImportRunFlash.key, URL.processamento) EQ 0>
            <cfif SESSION.resultImportRunFlash.accountId EQ VARIABLES.resultImportScopeAccountId
                AND SESSION.resultImportRunFlash.unscoped EQ VARIABLES.resultImportUnscopedAccess
                AND VARIABLES.resultImportCanProcess>
                <cfset VARIABLES.resultImportRunReport = [SESSION.resultImportRunFlash.item]/>
            </cfif>
            <cfset structDelete(SESSION, "resultImportRunFlash")/>
        </cfif>
    </cflock>
</cfif>

<cfif listFindNoCase("processar_vinculada,processar_lote", FORM.result_import_queue_action)>
    <cfset VARIABLES.resultImportRunBatch = compareNoCase(FORM.result_import_queue_action, "processar_lote") EQ 0/>
    <cfset VARIABLES.resultImportRetryProcedureError = VARIABLES.resultImportStatus EQ "falhou" AND NOT len(VARIABLES.resultImportGroup)/>
    <cfset VARIABLES.resultImportRunJson = structKeyExists(CGI, "http_accept") AND findNoCase("application/json", CGI.http_accept)/>
    <cfset VARIABLES.resultImportRunId = lCase(trim(FORM.submission_id & ""))/>
    <cfset VARIABLES.resultImportRunActor = isDefined("REQUEST.businessIdentity.id") ? val(REQUEST.businessIdentity.id) : 0/>
    <cfset VARIABLES.resultImportRunStatus = 200/>
    <cfset VARIABLES.resultImportRunResponse = {}/>

    <cfif compareNoCase(CGI.request_method, "POST") NEQ 0>
        <cfset VARIABLES.resultImportRunStatus = 405/>
        <cfset VARIABLES.resultImportRunResponse.error = "Use a ação de processamento da fila."/>
    <cfelseif NOT VARIABLES.resultImportCanProcess OR VARIABLES.resultImportRunActor LTE 0
        OR NOT len(trim(FORM.result_import_queue_csrf))
        OR compare(FORM.result_import_queue_csrf, VARIABLES.resultImportQueueCsrf) NEQ 0>
        <cfset VARIABLES.resultImportRunStatus = 403/>
        <cfset VARIABLES.resultImportRunResponse.error = "Processamento indisponível. Recarregue a fila e confira seu acesso."/>
    <cfelseif VARIABLES.resultImportRunBatch AND (NOT VARIABLES.resultImportRunJson OR (
        NOT VARIABLES.resultImportRetryProcedureError
        AND (VARIABLES.resultImportStatus NEQ "pendente" OR VARIABLES.resultImportLinkFilter NEQ "com")))>
        <cfset VARIABLES.resultImportRunStatus = 400/>
        <cfset VARIABLES.resultImportRunResponse.error = "Use a ação em lote na aba Com vínculo ou na lista de falhas."/>
    <cfelseif NOT VARIABLES.resultImportRunBatch AND NOT reFindNoCase("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$", VARIABLES.resultImportRunId)>
        <cfset VARIABLES.resultImportRunStatus = 400/>
        <cfset VARIABLES.resultImportRunResponse.error = "Identificador de submissão inválido."/>
    <cfelse>
        <cftry>
            <cfset VARIABLES.resultImportQueueService = createObject("component", "services.ResultImportQueueService")/>
            <cfif VARIABLES.resultImportRunBatch>
                <cfset VARIABLES.resultImportRunResponse.ids = VARIABLES.resultImportQueueService.batchCandidates(
                    VARIABLES.resultImportFilters, VARIABLES.resultImportUnscopedAccess, VARIABLES.resultImportScopeAccountId)/>
            <cfelse>
                <cfsetting requesttimeout="300"/>
                <cfset VARIABLES.resultImportRunResponse.item = createObject("component", "services.RaceTagQueueProcessor").process(
                    VARIABLES.resultImportRunId, VARIABLES.resultImportUnscopedAccess, VARIABLES.resultImportScopeAccountId,
                    VARIABLES.resultImportRunActor, VARIABLES.resultImportRetryProcedureError)/>
                <cfif structKeyExists(VARIABLES.resultImportRunResponse.item, "defer") AND VARIABLES.resultImportRunResponse.item.defer>
                    <cftry>
                        <cfset VARIABLES.resultImportQueueService.deferProcessing(VARIABLES.resultImportRunId,
                            VARIABLES.resultImportUnscopedAccess, VARIABLES.resultImportScopeAccountId,
                            VARIABLES.resultImportRunResponse.item.message, VARIABLES.resultImportRetryProcedureError,
                            VARIABLES.resultImportRunResponse.item.reason ?: "")/>
                        <cfcatch type="any">
                            <cflog file="business_result_imports" type="warning" text="action=queue_defer_failed submission_id=#VARIABLES.resultImportRunId#"/>
                        </cfcatch>
                    </cftry>
                </cfif>
            </cfif>
            <cfcatch type="any">
                <cflog file="business_result_imports" type="error" text="action=queue_run_error actor_id=#VARIABLES.resultImportRunActor#"/>
                <cfset VARIABLES.resultImportRunStatus = 500/>
                <cfset VARIABLES.resultImportRunResponse = {error="A fila não conseguiu concluir a solicitação. Atualize a lista para conferir o estado."}/>
            </cfcatch>
        </cftry>
    </cfif>

    <cfif VARIABLES.resultImportRunJson>
        <cfsetting showdebugoutput="false"/>
        <cfheader statuscode="#VARIABLES.resultImportRunStatus#"/>
        <cfheader name="Cache-Control" value="no-store"/>
        <cfcontent type="application/json; charset=utf-8" reset="true"/>
        <cfoutput>#serializeJSON(VARIABLES.resultImportRunResponse)#</cfoutput>
        <cfabort/>
    </cfif>

    <cfset VARIABLES.resultImportRunFlashKey = lCase(createUUID())/>
    <cflock scope="session" type="exclusive" timeout="3">
        <cfset SESSION.resultImportRunFlash = {
            key=VARIABLES.resultImportRunFlashKey, accountId=VARIABLES.resultImportScopeAccountId, unscoped=VARIABLES.resultImportUnscopedAccess,
            item=structKeyExists(VARIABLES.resultImportRunResponse, "item") ? VARIABLES.resultImportRunResponse.item : {
                submissionId="", label="", status="falhou", message=VARIABLES.resultImportRunResponse.error
            }
        }/>
    </cflock>
    <cflocation addtoken="false" statuscode="303" url="#VARIABLES.resultImportQueueReturn#&processamento=#encodeForURL(VARIABLES.resultImportRunFlashKey)#"/>
</cfif>

<cfif listFindNoCase("descartar,descartar_grupo", FORM.result_import_queue_action)>
    <cfset VARIABLES.resultImportDiscardSubmissionId = lCase(trim(FORM.submission_id & ""))/>
    <cfset VARIABLES.resultImportDiscardSucceeded = false/>
    <cfset VARIABLES.resultImportDiscardGrouped = compareNoCase(FORM.result_import_queue_action,"descartar_grupo") EQ 0/>

    <cfif CGI.request_method EQ "POST" AND VARIABLES.resultImportCanProcess
        AND (NOT VARIABLES.resultImportDiscardGrouped OR (NOT len(VARIABLES.resultImportGroup) AND NOT listFindNoCase("cancelado,arquivado",VARIABLES.resultImportStatus)))
        AND reFindNoCase("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$", VARIABLES.resultImportDiscardSubmissionId)
        AND len(trim(FORM.result_import_queue_csrf & ""))
        AND compare(FORM.result_import_queue_csrf, VARIABLES.resultImportQueueCsrf) EQ 0>
        <cftry>
            <cfset VARIABLES.resultImportDiscardCount = new services.ResultImportQueueService().discardSubmissions(
                VARIABLES.resultImportDiscardSubmissionId, VARIABLES.resultImportUnscopedAccess,
                VARIABLES.resultImportScopeAccountId, VARIABLES.resultImportDiscardGrouped)/>
            <cfset VARIABLES.resultImportDiscardSucceeded = VARIABLES.resultImportDiscardCount GT 0/>
            <cfcatch type="any">
                <cfset VARIABLES.resultImportDiscardSucceeded = false/>
            </cfcatch>
        </cftry>
    </cfif>

    <cfset VARIABLES.resultImportDiscardRedirect = VARIABLES.resultImportQueueReturn
        & "&descarte=" & (VARIABLES.resultImportDiscardSucceeded ? (VARIABLES.resultImportDiscardGrouped ? "grupo" : "ok") : "erro")/>
    <cflocation addtoken="false" statuscode="303" url="#VARIABLES.resultImportDiscardRedirect#"/>
</cfif>

<cfset qResultImportDetail = queryNew("submission_id")/>
<cftry>
    <cfset VARIABLES.resultImportQueueService = createObject("component", "services.ResultImportQueueService")/>
    <cfset VARIABLES.resultImportData = VARIABLES.resultImportQueueService.queue(VARIABLES.resultImportFilters,
        VARIABLES.resultImportUnscopedAccess, VARIABLES.resultImportScopeAccountId, VARIABLES.resultImportCanSaveLink)/>
    <cfset qResultImportSummary = VARIABLES.resultImportData.summary/>
    <cfset qResultImports = VARIABLES.resultImportData.rows/>
    <cfset qResultImportTimers = VARIABLES.resultImportData.timers/>
    <cfset qResultImportClients = VARIABLES.resultImportData.clients/>
    <cfset VARIABLES.resultImportTotal = VARIABLES.resultImportData.total/>
    <cfset VARIABLES.resultImportPage = VARIABLES.resultImportData.page/>
    <cfset VARIABLES.resultImportTotalPages = VARIABLES.resultImportData.pages/>
    <cfset VARIABLES.resultImportSchemaReady = true/>

    <cfif len(VARIABLES.resultImportSelectedId)>
        <cfif reFindNoCase("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$", VARIABLES.resultImportSelectedId)>
            <cfset qResultImportDetail = VARIABLES.resultImportQueueService.submission(
                VARIABLES.resultImportSelectedId, VARIABLES.resultImportUnscopedAccess, VARIABLES.resultImportScopeAccountId)/>
            <cfif NOT qResultImportDetail.recordcount>
                <cfset VARIABLES.resultImportDetailError = "Submissão não encontrada."/>
            </cfif>
        <cfelse>
            <cfset VARIABLES.resultImportDetailError = "Identificador de submissão inválido."/>
        </cfif>
    </cfif>
    <cfcatch type="any">
        <cfset VARIABLES.resultImportError = "Não foi possível consultar a fila de importações: " & CFCATCH.message/>
    </cfcatch>
</cftry>
