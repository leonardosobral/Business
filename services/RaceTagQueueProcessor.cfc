component output="false" {
    variables.queue = new services.ResultImportQueueService();

    public string function formatRouteDistance(required string metersValue) {
        var original = trim(arguments.metersValue);
        if (len(original) GT 32 OR NOT reFind("^[0-9]+(\.[0-9]+)?$", original)) return "";

        var meters = createObject("java", "java.math.BigDecimal").init(original);
        if (meters.signum() LTE 0) return "";

        var kilometers = meters.compareTo(createObject("java", "java.math.BigDecimal").init("1000")) GTE 0;
        var distance = kilometers ? meters.movePointLeft(javaCast("int", 3)) : meters;
        return replace(distance.stripTrailingZeros().toPlainString(), ".", ",") & (kilometers ? " km" : " m");
    }

    public struct function authorization(
        required struct eventPayload,
        boolean payloadEnabled = true,
        boolean hasPersistedPayload = false,
        boolean isInternalAdmin = false,
        boolean overrideRequested = false,
        boolean requireProviderAuthorization = false
    ) {
        var state = "missing";
        var standardAllowed = true;
        var decisionSource = "legacy";

        if (structKeyExists(arguments.eventPayload, "openResultsEnabled")
            AND NOT isNull(arguments.eventPayload.openResultsEnabled)) {
            var serialized = lCase(trim(serializeJSON(arguments.eventPayload.openResultsEnabled)));
            state = compare(serialized, "true") EQ 0 ? "enabled" : (compare(serialized, "false") EQ 0 ? "disabled" : "invalid");
            standardAllowed = state EQ "enabled";
            decisionSource = "event_json";
        } else if (arguments.hasPersistedPayload) {
            standardAllowed = arguments.payloadEnabled;
            decisionSource = "payload";
        }

        if (arguments.requireProviderAuthorization) {
            standardAllowed = state EQ "enabled";
            decisionSource = "event_json";
        }
        var overrideAvailable = arguments.isInternalAdmin AND NOT arguments.requireProviderAuthorization AND NOT standardAllowed;
        var overrideAccepted = overrideAvailable AND arguments.overrideRequested;
        return {
            state = state,
            eventState = state,
            decisionSource = decisionSource,
            divergent = arguments.hasPersistedPayload AND listFind("enabled,disabled", state) GT 0
                AND ((state EQ "enabled") NEQ arguments.payloadEnabled),
            payloadEnabled = arguments.payloadEnabled,
            hasPersistedPayload = arguments.hasPersistedPayload,
            standardAllowed = standardAllowed,
            overrideAvailable = overrideAvailable,
            overrideAccepted = overrideAccepted,
            processingAllowed = standardAllowed OR overrideAccepted
        };
    }

    public struct function automaticSource(required string sourceUrl, string externalEventId = "", string clientId="", string timerCode="") {
        var technicalUrl = trim(arguments.sourceUrl);
        // Partner domains are only available to the configured API credential.
        if (len(technicalUrl) GT 2048) return {};
        var match = reFind(variables.queue.automaticSourcePattern(variables.queue.partnerDomainsAllowed(arguments.clientId,arguments.timerCode)), technicalUrl, 1, true);
        if (arrayLen(match.pos) LT 2 OR NOT match.pos[2]) return {};

        var sourceId = mid(technicalUrl, match.pos[2], match.len[2]);
        if (len(trim(arguments.externalEventId)) AND compare(sourceId, trim(arguments.externalEventId)) NEQ 0) return {};
        return {eventId = sourceId, eventUrl = technicalUrl,
            resultsUrl = left(technicalUrl, len(technicalUrl) - len("event.json")) & "results.json",
            approvedAlias = find("https://resultados.racetag.com.br/", technicalUrl) NEQ 1};
    }

    public boolean function eventMatchesSource(required any eventPayload, required string eventId, boolean requireId=false) {
        return eventValidation(argumentCollection=arguments).valid;
    }

    // An exact path code is not enough to transfer a link across domains.
    // Confirm the tenant and the event in both files, independently of consent.
    public boolean function sameProviderEvent(required any first, required any second, required string code) {
        if (!reFind("^[A-Za-z0-9_-]{1,128}$", arguments.code)
            OR !eventMatchesSource(arguments.first, arguments.code, true)
            OR !eventMatchesSource(arguments.second, arguments.code, true)) return false;
        for (var key in ["tenantId","cloudId"]) {
            if (isNull(arguments.first[key]) OR isNull(arguments.second[key])
                OR !isSimpleValue(arguments.first[key]) OR !isSimpleValue(arguments.second[key])
                OR !reFindNoCase("^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$",arguments.first[key])
                OR compare(arguments.first[key],"00000000-0000-0000-0000-000000000000") EQ 0
                OR compare(arguments.first[key],arguments.second[key]) NEQ 0) return false;
        }
        return true;
    }

    private boolean function allowedSourcePair(required string firstUrl, required string secondUrl, required string code, required string clientId) {
        if (!variables.queue.partnerDomainsAllowed(arguments.clientId,"racezone")
            OR !reFind("^[A-Za-z0-9_-]{1,128}$",arguments.code)) return false;
        var matcher = new services.RaceTagCatalogMatcher();
        var officialCount = 0;
        for (var address in [arguments.firstUrl,arguments.secondUrl]) {
            if (compare(trim(address),address) NEQ 0
                OR structIsEmpty(automaticSource(address,arguments.code,arguments.clientId,"racezone"))
                OR reFindNoCase("(^|[./_-])(test(e)?|mycrono)([./_-]|$)",address)) return false;
            if (len(matcher.officialTimer(address,arguments.code))) officialCount++;
            else if (reFind("^https://(?:[a-z0-9-]+\.)*racetag\.com\.br/",address)) return false;
        }
        return officialCount EQ 1;
    }

    public boolean function confirmSourcePair(required string firstUrl, required string secondUrl, required string code, required string clientId) {
        if (!allowedSourcePair(argumentCollection=arguments)) return false;
        try {
            var first = deserializeJSON(getProviderJson(arguments.firstUrl,4,8*1024*1024,true).fileContent);
            var second = deserializeJSON(getProviderJson(arguments.secondUrl,4,8*1024*1024,true).fileContent);
            return sameProviderEvent(first,second,arguments.code);
        } catch (any unavailableSource) {
            return false;
        }
    }

    private string function confirmedPeerUrl(required query item) {
        return listFindNoCase(arguments.item.columnList,"confirmed_peer") ? (arguments.item.confirmed_peer[1] ?: "") : "";
    }

    public struct function eventValidation(required any eventPayload, required string eventId, boolean requireId=false) {
        var validation = {valid=false, payloadInvalid=false, idMissing=false, idMismatch=false, routesMissing=false, detail=""};
        if (NOT isStruct(arguments.eventPayload)) {
            validation.payloadInvalid = true;
            validation.detail = "O event.json não contém um objeto de evento.";
            return validation;
        }

        var reasons = [];
        if (NOT structKeyExists(arguments.eventPayload,"id") OR isNull(arguments.eventPayload.id)) {
            if (arguments.requireId) {
                validation.idMissing = true;
                arrayAppend(reasons, "O event.json não informou o ID do evento exigido para esta origem.");
            }
        } else if (isSimpleValue(arguments.eventPayload.id) AND NOT len(trim(arguments.eventPayload.id & ""))) {
            validation.idMissing = true;
            arrayAppend(reasons, "O event.json informou um ID de evento em branco.");
        } else if (NOT isSimpleValue(arguments.eventPayload.id) OR compare(arguments.eventPayload.id & "",arguments.eventId) NEQ 0) {
            validation.idMismatch = true;
            var ids = reFind("^[A-Za-z0-9_-]{1,128}$",arguments.eventId) ? " ID esperado na URL: " & arguments.eventId & "." : "";
            if (isSimpleValue(arguments.eventPayload.id) AND reFind("^[A-Za-z0-9_-]{1,128}$",arguments.eventPayload.id & "")) {
                ids &= " ID recebido: " & arguments.eventPayload.id & ".";
            }
            arrayAppend(reasons, "O ID do event.json não corresponde ao ID da URL." & ids);
        }
        if (NOT structKeyExists(arguments.eventPayload,"routes") OR isNull(arguments.eventPayload.routes)
            OR NOT isArray(arguments.eventPayload.routes) OR NOT arrayLen(arguments.eventPayload.routes)) {
            validation.routesMissing = true;
            arrayAppend(reasons, "O event.json não contém uma lista de percursos válida (campo routes ausente, inválido ou vazio).");
        }
        validation.valid = NOT arrayLen(reasons);
        validation.detail = arrayToList(reasons," ");
        return validation;
    }

    private struct function getProviderJson(required string sourceUrl, required numeric seconds, required numeric maxBytes, required boolean approvedAlias) {
        var response = {};
        if (arguments.approvedAlias) {
            response = new services.RaceTagApprovedHostHttp().get(arguments.sourceUrl, arguments.seconds, arguments.maxBytes);
        } else {
            cfhttp(url=arguments.sourceUrl, method="get", result="response", timeout=arguments.seconds,
                redirect=false, throwOnError=false, getAsBinary="never") {
                cfhttpparam(type="header", name="Accept", value="application/json");
                cfhttpparam(type="header", name="User-Agent", value="RunnerHubBusiness-RaceTagImporter/1.0");
            }
        }
        if (val(response.statusCode ?: "") NEQ 200 OR NOT structKeyExists(response, "fileContent")
            OR NOT isSimpleValue(response.fileContent) OR len(response.fileContent) GT arguments.maxBytes
            OR NOT isJSON(response.fileContent)) {
            throw(type="RaceTag.ProviderUnavailable", message="O RaceTag não forneceu um arquivo JSON válido.");
        }
        return response;
    }

    private boolean function publicUrlValid(required string publicUrl) {
        if (len(arguments.publicUrl) GT 2048) return false;
        try {
            var uri = createObject("java", "java.net.URI").init(arguments.publicUrl);
            return compareNoCase(uri.getScheme() ?: "", "https") EQ 0 AND NOT isNull(uri.getHost()) AND isNull(uri.getUserInfo());
        } catch (any invalidUrl) {
            return false;
        }
    }

    public struct function process(required string submissionId, required boolean unscoped, required numeric accountId, required numeric actorId, boolean retryProcedureError = false) {
        if (arguments.actorId LTE 0) return unavailable(arguments.submissionId);
        return processCandidate(arguments.submissionId, arguments.unscoped, arguments.accountId,
            "actor_id=" & int(arguments.actorId), arguments.retryProcedureError);
    }

    // Server-only scheduled identity. No user override or retry of failed items.
    public struct function processScheduled(required string submissionId) {
        return processCandidate(arguments.submissionId, true, 0, "actor=system/racetag-cron", false);
    }

    private struct function unavailable(required string submissionId) {
        return {submissionId=arguments.submissionId, label="Submissão", status="ignorado",
            message="Submissão indisponível para processamento.", defer=false, reason="", warning=false};
    }

    private struct function processCandidate(required string submissionId, required boolean unscoped, required numeric accountId, required string auditActor, required boolean retryProcedureError) {
        var outcome = {submissionId=arguments.submissionId, label="Submissão", status="ignorado", message="", defer=false, reason="", warning=false};
        if (NOT reFindNoCase("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$", arguments.submissionId)) return unavailable(arguments.submissionId);

        var item = variables.queue.processingCandidate(arguments.submissionId, arguments.unscoped, arguments.accountId,
            arguments.retryProcedureError ? "falhou" : "pendente");
        if (NOT item.recordCount) {
            outcome.message = "A chamada já mudou de estado, de vínculo ou de posição no histórico. Atualize a fila.";
            return outcome;
        }
        outcome.label = item.nome_evento[1];
        var source = automaticSource(item.url_resultado[1], item.external_event_id[1] ?: "", item.client_id[1], item.cod_timer[1]);
        if (structIsEmpty(source)) {
            outcome.message = "A origem precisa de conferência no importador detalhado.";
            outcome.reason = "invalid_source";
            outcome.defer = true;
            return outcome;
        }

        var eventPayload = {};
        try {
            eventPayload = deserializeJSON(getProviderJson(source.eventUrl, 8, 8 * 1024 * 1024, source.approvedAlias).fileContent);
        } catch (any sourceError) {
            outcome.message = "Não foi possível confirmar a autorização no RaceTag agora.";
            outcome.reason = "provider_unavailable";
            outcome.defer = true;
            return outcome;
        }
        var eventCheck = eventValidation(eventPayload,source.eventId,source.approvedAlias);
        if (NOT eventCheck.valid) {
            if (!variables.queue.failInvalidEvent(arguments.submissionId, arguments.unscoped, arguments.accountId,
                item.tentativas[1], arguments.retryProcedureError, eventCheck.detail)) {
                outcome.message = "A chamada já mudou de estado, de vínculo ou de posição no histórico. Atualize a fila.";
                return outcome;
            }
            outcome.status = "falhou";
            outcome.message = eventCheck.detail;
            outcome.reason = "invalid_event";
            writeLog(file="business_result_imports", type="information", text="action=queue_import #arguments.auditActor# submission_id=#arguments.submissionId# road_event_id=#item.suggested_event_id[1]# outcome=falhou reason=invalid_event");
            return outcome;
        }

        var policy = authorization(eventPayload);
        var peer = confirmedPeerUrl(item);
        if (policy.state EQ "enabled" AND len(peer)) {
            // An earlier confirmation is not permission to publish. Recheck the
            // current identity and authorization of both endpoints before results.
            try {
                if (!allowedSourcePair(source.eventUrl,peer,source.eventId,item.client_id[1])) {
                    outcome.message = "O par de origens da prova precisa de conferência.";
                    outcome.reason = "invalid_source";
                    outcome.defer = true;
                    return outcome;
                }
                var peerEvent = deserializeJSON(getProviderJson(peer,4,8*1024*1024,true).fileContent);
                if (!sameProviderEvent(eventPayload,peerEvent,source.eventId)) {
                    outcome.message = "Os arquivos das duas origens não confirmam a mesma prova e o mesmo cronometrador.";
                    outcome.reason = "invalid_source";
                    outcome.defer = true;
                    return outcome;
                }
                policy = authorization(peerEvent);
            } catch (any peerError) {
                outcome.message = "Não foi possível conferir a outra origem da prova agora.";
                outcome.reason = "provider_unavailable";
                outcome.defer = true;
                return outcome;
            }
        }
        if (policy.state NEQ "enabled") {
            outcome.message = policy.state EQ "disabled" ? "O provedor desautorizou o envio dos resultados."
                : "O provedor não confirmou a autorização no arquivo do evento.";
            outcome.reason = policy.state EQ "disabled" ? "authorization_denied" : "authorization_unconfirmed";
            outcome.defer = true;
            return outcome;
        }

        var publicUrl = len(trim(item.url_resultado_publica[1] ?: "")) ? trim(item.url_resultado_publica[1]) : source.eventUrl;
        if (NOT publicUrlValid(publicUrl)) {
            outcome.message = "A URL pública precisa de conferência no importador detalhado.";
            outcome.reason = "invalid_public_url";
            outcome.defer = true;
            return outcome;
        }

        try {
            var response = getProviderJson(source.resultsUrl, 20, 64 * 1024 * 1024, source.approvedAlias);
            var imported = publish(
                eventId=item.suggested_event_id[1], eventPayload=eventPayload, resultsResponse=response,
                sourceEvent={id=source.eventId}, eventUrl=source.eventUrl,
                publicUrl=publicUrl,
                submissionId=arguments.submissionId, unscoped=arguments.unscoped, accountId=arguments.accountId,
                automated=true, retryProcedureError=arguments.retryProcedureError, confirmedPeer=peer
            );
            outcome.status = "processado";
            outcome.message = "#imported.total# resultado(s) importados.";
            outcome.warning = imported.warning;
            if (outcome.warning) outcome.message &= " O banco rejeitou registros individuais. Consulte os avisos no importador detalhado.";
        } catch (RaceTag.QueueConflict conflict) {
            outcome.message = conflict.message;
        } catch (RaceTag.Superseded superseded) {
            outcome.message = superseded.message;
        } catch (RaceTag.ProviderUnavailable unavailable) {
            outcome.status = "falhou";
            outcome.message = "O RaceTag não forneceu resultados válidos. O estado da submissão foi preservado.";
            outcome.reason = "results_unavailable";
            outcome.defer = true;
        } catch (any failure) {
            outcome.status = "falhou";
            outcome.message = findNoCase("RaceTag.", failure.type) EQ 1 ? failure.message
                : "Não foi possível importar os resultados. Confira a fonte e o histórico da submissão.";
            outcome.reason = "import_error";
            outcome.defer = true;
        }

        writeLog(file="business_result_imports", type="information", text="action=queue_import #arguments.auditActor# submission_id=#arguments.submissionId# road_event_id=#item.suggested_event_id[1]# outcome=#outcome.status#");
        return outcome;
    }

    private string function renderImport(required numeric eventId, required struct eventPayload, required struct resultsResponse, required struct sourceEvent, required boolean includeDetails) {
        var eventoJSON = arguments.eventPayload;
        var raceTagResultsPreflight = arguments.resultsResponse;
        var raceTagParserEventId = arguments.eventId;
        var raceTagParserDetailed = arguments.includeDetails;
        var details = "";
        variables.evento = arguments.sourceEvent;
        savecontent variable="details" {
            include "../racetag/parse.cfm";
        }
        return arguments.includeDetails ? details : "";
    }

    // Choose catalogue links only after publication. Provider authorization,
    // downloads and the original submission always use the submitted source.
    private void function saveCatalogueUrls(required query activeEvent, required query fresh,
        required string sourceId, required string eventUrl, required string publicUrl) {
        var matcher = new services.RaceTagCatalogMatcher();
        var technical = arguments.eventUrl;
        var official = arguments.publicUrl;
        var timer = matcher.officialTimer(technical, arguments.sourceId);
        var savedUrl = trim(arguments.activeEvent.url_wiclax[1] ?: "");
        var savedTimer = matcher.officialTimer(savedUrl, arguments.sourceId);
        var peer = confirmedPeerUrl(arguments.fresh);
        if (len(peer) OR (arguments.fresh.recordCount AND arguments.fresh.link_source[1] EQ "confirmed_origin")) {
            var existing = reReplace(len(savedUrl) ? savedUrl : trim(arguments.activeEvent.url_resultado[1] ?: ""),"[/##]+$","");
            if (len(existing) AND !reFindNoCase("(^|[./_-])test(e)?([./_-]|$)",existing)
                AND (compare(existing,peer) EQ 0 OR compare(existing,technical) EQ 0)) return;
        }
        if (compare(timer, "mycrono") EQ 0) {
            // Never replace the real timer's pair with its MyCrono mirror.
            if (len(savedTimer) AND compare(savedTimer, "mycrono") NEQ 0) return;
            if ((NOT len(savedUrl) OR compare(savedTimer, "mycrono") EQ 0)
                AND listFindNoCase(arguments.fresh.columnList, "timer_event_url")
                AND listFindNoCase(arguments.fresh.columnList, "timer_public_url")) {
                var directUrl = trim(arguments.fresh.timer_event_url[1] ?: "");
                var directPublic = matcher.reviewUrl(arguments.fresh.timer_public_url[1] ?: "");
                var directTimer = matcher.officialTimer(directUrl, arguments.sourceId);
                if (len(directTimer) AND compare(directTimer, "mycrono") NEQ 0
                    AND reFind("^https://result(?:ados)?\.racetag\.com\.br/" & directTimer & "/##", directPublic)) {
                    technical = directUrl;
                    official = directPublic;
                }
            }
        } else if (len(timer) AND compare(savedTimer, "mycrono") EQ 0
            AND (NOT len(trim(official)) OR compare(trim(official), trim(technical)) EQ 0)) {
            // No real public link was supplied; keep the usable public link.
            official = arguments.activeEvent.url_resultado[1] ?: "";
        }
        queryExecute("UPDATE public.tb_evento_corridas SET url_wiclax = :event_url, url_resultado = :public_url
            WHERE id_evento = :event_id", {
            event_id={value=arguments.activeEvent.id_evento[1], cfsqltype="cf_sql_integer"},
            event_url={value=technical, cfsqltype="cf_sql_varchar"},
            public_url={value=official, cfsqltype="cf_sql_varchar", null=NOT len(official)}
        });
    }

    public struct function publish(
        required numeric eventId,
        required struct eventPayload,
        required struct resultsResponse,
        required struct sourceEvent,
        required string eventUrl,
        required string publicUrl,
        string submissionId = "",
        boolean unscoped = true,
        numeric accountId = 0,
        boolean automated = false,
        boolean includeDetails = false,
        boolean retryProcedureError = false,
        string confirmedPeer = ""
    ) {
        var hasSubmission = len(arguments.submissionId) GT 0;
        if (arguments.automated AND (NOT hasSubmission OR authorization(arguments.eventPayload).state NEQ "enabled")) {
            throw(type="RaceTag.QueueConflict", message="O provedor não confirmou a autorização para processar pela fila.");
        }
        var item = hasSubmission ? variables.queue.submission(arguments.submissionId, arguments.unscoped, arguments.accountId) : queryNew("");
        if (hasSubmission AND NOT item.recordCount) {
            throw(type="RaceTag.QueueConflict", message="A submissão não está mais no escopo autorizado da conta.");
        }
        var catalogueDiscovery = hasSubmission AND item.catalogue_discovery[1];
        if (catalogueDiscovery AND NOT authorization(eventPayload=arguments.eventPayload,requireProviderAuthorization=true).processingAllowed) {
            throw(type="RaceTag.QueueConflict", message="A descoberta do catálogo exige autorização explícita do provedor no event.json.");
        }

        var params = {event_id={value=arguments.eventId, cfsqltype="cf_sql_integer"}};
        var result = {detailsHtml="", total=0, warning=false, archivedCount=0};
        var expectedQueueStatus = arguments.retryProcedureError ? "falhou" : "pendente";
        var attempted = false;
        var attemptParams = {};
        try {
            transaction isolation="read_committed" {
                queryExecute("SET LOCAL lock_timeout = '8s'");
                if (hasSubmission) {
                    // Keep the lock namespace and order shared by the manual path.
                    queryExecute("SELECT pg_advisory_xact_lock(20260914, hashtext(:event_group))",
                        {event_group={value=item.event_group[1], cfsqltype="cf_sql_varchar"}});
                }
                queryExecute("SELECT pg_advisory_xact_lock(20260806, :event_id)", params);

                var fresh = item;
                if (hasSubmission) {
                    fresh = arguments.automated
                        ? variables.queue.processingCandidate(arguments.submissionId, arguments.unscoped, arguments.accountId, expectedQueueStatus)
                        : variables.queue.submission(arguments.submissionId, arguments.unscoped, arguments.accountId);
                    if (NOT fresh.recordCount OR compare(fresh.event_group[1], item.event_group[1]) NEQ 0) {
                        throw(type="RaceTag.QueueConflict", message="A chamada deixou de ser elegível. Atualize a fila.");
                    }
                    if (fresh.is_superseded[1]) {
                        throw(type="RaceTag.Superseded", message="Uma chamada posterior já concluiu o processamento deste evento.");
                    }
                    var eligibleStatuses = arguments.automated ? expectedQueueStatus : "pendente,falhou";
                    if (NOT listFind(eligibleStatuses, fresh.queue_status[1])) {
                        throw(type="RaceTag.QueueConflict", message="A submissão não está disponível para novo processamento.");
                    }
                    var savedEventId=val(fresh.saved_link_event_id[1] ?: "");
                    if (savedEventId GT 0 AND savedEventId NEQ arguments.eventId) {
                        throw(type="RaceTag.QueueConflict",message="O evento selecionado difere do vínculo salvo. Revise o vínculo antes de processar.");
                    }
                    if (arguments.automated OR catalogueDiscovery) {
                        var freshSource=automaticSource(fresh.url_resultado[1], fresh.external_event_id[1] ?: "", fresh.client_id[1], fresh.cod_timer[1]);
                        if (structIsEmpty(freshSource) OR fresh.suggested_event_id[1] NEQ arguments.eventId OR NOT fresh.event_active[1]
                            OR (arguments.automated AND compare(confirmedPeerUrl(fresh),arguments.confirmedPeer) NEQ 0)
                            OR compare(freshSource.eventUrl, arguments.eventUrl) NEQ 0 OR compare(freshSource.eventId, arguments.sourceEvent.id & "") NEQ 0) {
                            throw(type="RaceTag.QueueConflict", message="A origem ou o vínculo da prova mudou durante a conferência.");
                        }
                    }

                    attemptParams = {
                        submission_id={value=arguments.submissionId, cfsqltype="cf_sql_varchar"},
                        previous_status={value=fresh.status_processamento[1], cfsqltype="cf_sql_varchar"},
                        attempts={value=fresh.tentativas[1], cfsqltype="cf_sql_integer"}
                    };
                    var claimParams = duplicate(attemptParams);
                    claimParams.event_id = params.event_id;
                    claimParams.external_id = {value=arguments.sourceEvent.id & "", cfsqltype="cf_sql_varchar"};
                    var claim = queryExecute("UPDATE public.tb_resultados_importacoes
                        SET id_evento = :event_id, external_event_id = coalesce(external_event_id, :external_id),
                            status_processamento = 'processando', tentativas = tentativas + 1, data_inicio = now(),
                            data_atualizacao = now(), data_processamento = NULL, erro_codigo = NULL, erro_detalhe = NULL
                        WHERE public_id = CAST(:submission_id AS uuid) AND lower(trim(cod_timer)) = 'racezone'
                            AND status_processamento = :previous_status AND tentativas = :attempts
                        RETURNING id_resultado_importacao", claimParams);
                    if (NOT claim.recordCount) {
                        throw(type="RaceTag.QueueConflict", message="Outra operação alterou a submissão. Atualize a fila.");
                    }
                    attempted = true;
                }

                var activeEvent = queryExecute("SELECT id_evento, url_wiclax, url_resultado FROM public.tb_evento_corridas
                    WHERE id_evento = :event_id AND ativo=true FOR NO KEY UPDATE", params);
                if (NOT activeEvent.recordCount) throw(type="RaceTag.QueueConflict", message="O evento vinculado não está ativo.");

                var previousLog = queryExecute("SELECT CAST(chave_processamento AS text) AS run_key FROM public.tb_resultados_processa
                    WHERE id_evento = :event_id ORDER BY data_processamento_inicial DESC NULLS LAST LIMIT 1", params);
                result.detailsHtml = renderImport(arguments.eventId, arguments.eventPayload, arguments.resultsResponse, arguments.sourceEvent, arguments.includeDetails);
                var newLog = queryExecute("SELECT CAST(chave_processamento AS text) AS run_key, erro_execucao FROM public.tb_resultados_processa
                    WHERE id_evento = :event_id AND data_processamento_inicial >= transaction_timestamp() - interval '5 seconds'
                        AND data_processamento_final IS NOT NULL AND chave_processamento IS NOT NULL
                    ORDER BY data_processamento_inicial DESC NULLS LAST LIMIT 1", params);
                if (NOT newLog.recordCount OR (previousLog.recordCount AND compare(previousLog.run_key[1], newLog.run_key[1]) EQ 0)) {
                    throw(type="RaceTag.NoProcessingLog", message="A procedure não registrou uma nova execução para esta submissão.");
                }
                // The procedure sets erro_execucao on rejected individual rows and continues.
                // Only rows owned by this completed execution count as imported.
                var production = queryExecute("SELECT count(*) AS total FROM public.tb_resultados
                    WHERE id_evento = :event_id AND modalidade IS NOT NULL AND chave_processamento=CAST(:run_key AS uuid)", {
                    event_id=params.event_id,
                    run_key={value=newLog.run_key[1], cfsqltype="cf_sql_varchar"}
                });
                result.total = production.total[1];
                if (NOT result.total) {
                    throw(type="RaceTag.EmptyProduction", message="A nova execução não gravou resultados. Os resultados anteriores foram preservados.");
                }
                result.warning = newLog.erro_execucao[1];

                saveCatalogueUrls(activeEvent, fresh, arguments.sourceEvent.id & "", arguments.eventUrl, arguments.publicUrl);
                if (hasSubmission) {
                    queryExecute("UPDATE public.tb_resultados_importacoes SET status_processamento='processado',
                        total_resultados=:total, data_processamento=now(), data_atualizacao=now(),
                        erro_codigo=CASE WHEN :warning THEN 'procedure_warning' END,
                        erro_detalhe=CASE WHEN :warning THEN 'A execução gravou resultados e rejeitou registros individuais. Consulte o log detalhado.' END
                        WHERE public_id=CAST(:submission_id AS uuid)", {
                        submission_id=attemptParams.submission_id,
                        total={value=result.total, cfsqltype="cf_sql_integer"},
                        warning={value=result.warning, cfsqltype="cf_sql_bit"}
                    });
                    result.archivedCount = variables.queue.archivePrevious(arguments.submissionId, arguments.unscoped, arguments.accountId);
                }
            }
        } catch (any failure) {
            // The transaction rolled back the claim and all results. Record
            // the failure only if a concurrent attempt hasn't claimed it since.
            if (attempted AND failure.type NEQ "RaceTag.QueueConflict") {
                attemptParams.error_code = {value=left(listLast(failure.type, "."), 64), cfsqltype="cf_sql_varchar"};
                attemptParams.error_detail = {
                    value=findNoCase("RaceTag.", failure.type) EQ 1 ? left(failure.message, 1024) : "Falha no processamento dos resultados. Confira a execução no importador detalhado.",
                    cfsqltype="cf_sql_varchar"
                };
                queryExecute("UPDATE public.tb_resultados_importacoes SET status_processamento='falhou',
                    tentativas=tentativas+1, data_inicio=now(), data_processamento=now(), data_atualizacao=now(),
                    erro_codigo=:error_code, erro_detalhe=:error_detail
                    WHERE public_id=CAST(:submission_id AS uuid) AND status_processamento=:previous_status AND tentativas=:attempts", attemptParams);
            }
            rethrow;
        }
        return result;
    }
}
