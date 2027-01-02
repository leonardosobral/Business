<cfprocessingdirective pageencoding="utf-8"/>
<cfif NOT (VARIABLES.requireAdminAllowed ?: false) OR NOT (VARIABLES.isTsd2027Dashboard ?: false)
    OR NOT (VARIABLES.tsdDistances ?: false) OR NOT isDefined("REQUEST.businessIdentity.id")>
    <cfheader statuscode="403"/><cfabort/>
</cfif>

<cfscript>
    VARIABLES.tsdReview = {
        labels = {
            all = "Todas", flagged = "Sinalizadas pelo Strava", revisao = "Em revisão",
            corrigida = "Corrigida", original = "Original liberada", automatico = "Automática"
        },
        base = VARIABLES.tsdBase & "?tela=distancias",
        search = left(trim(URL.busca ?: ""), 120),
        page = reFind("^[1-9][0-9]{0,5}$", URL.pagina ?: "") ? val(URL.pagina) : 1,
        activityId = trim(URL.atividade ?: ""),
        error = "", saved = false, available = false
    };
    tsdReview.status = listFindNoCase("all,flagged,revisao,corrigida,original,automatico", URL.status ?: "") ? lCase(URL.status) : "all";
    tsdReview.filters = tsdReview.base & "&status=" & tsdReview.status & "&busca=" & urlEncodedFormat(tsdReview.search);
    tsdReview.back = tsdReview.filters & "&pagina=" & tsdReview.page;
    tsdReview.detail = len(tsdReview.activityId) > 0;

    if (tsdReview.detail && !reFind("^[1-9][0-9]{0,18}$", tsdReview.activityId)) {
        cfheader(statusCode = 400);
        tsdReview.error = "Informe um ID de atividade válido.";
    } else if (CGI.request_method == "POST" && (!tsdReview.detail
        || !isSimpleValue(FORM.csrf ?: "") || !len(FORM.csrf ?: "") || !csrfVerifyToken(FORM.csrf, "tsd-distance-review"))) {
        cfheader(statusCode = 403);
        tsdReview.error = "O formulário expirou. Abra a atividade de novo para revisar a distância.";
    } else {
        tsdReview.action = tsdReview.back & "&atividade=" & tsdReview.activityId;
        try {
            tsdReviewService = new services.TodoSantoDiaDistanceReview();
            if (CGI.request_method == "POST") {
                try {
                    tsdReviewService.saveReview(
                        activityId = tsdReview.activityId,
                        state = FORM.estado ?: "",
                        kilometers = FORM.quilometros ?: "",
                        reason = FORM.motivo ?: "",
                        expectedRevision = structKeyExists(FORM, "revisao") ? FORM.revisao : "",
                        adminId = REQUEST.businessIdentity.id
                    );
                    SESSION.tsdDistanceSaved = tsdReview.activityId;
                    location(url = tsdReview.action, addToken = false, statusCode = 303);
                } catch (TodoSantoDiaDistanceReview.Validation validation) {
                    tsdReview.error = validation.message;
                }
            }

            if (tsdReview.detail) {
                // A decisão pode tirar a atividade da lista filtrada. Reabra sempre pelo ID.
                tsdReview.result = tsdReviewService.listActivities(search = tsdReview.activityId, status = "all", page = 1);
                qTsdDistances = tsdReview.result.rows;
                if (qTsdDistances.recordCount != 1 || compare(toString(qTsdDistances.activity_id[1]), tsdReview.activityId) != 0) {
                    cfheader(statusCode = 404);
                    tsdReview.error = "Atividade não encontrada na Missão Lua de 2026.";
                } else {
                    qTsdDistanceHistory = tsdReviewService.history(tsdReview.activityId);
                    tsdReview.csrf = csrfGenerateToken("tsd-distance-review");
                    tsdReview.state = qTsdDistances.state[1];
                    tsdReview.km = tsdReview.state == "corrigida" ? reReplace(lsNumberFormat(qTsdDistances.effective_meters[1] / 1000, "0.000"), ",000$", "") : "";
                    tsdReview.reason = "";
                    // Só reapresente o rascunho se outro administrador não mudou a decisão.
                    if (CGI.request_method == "POST" && structKeyExists(FORM, "revisao")
                        && compare(FORM.revisao, toString(qTsdDistances.revision_id[1])) == 0
                        && listFind("automatico,revisao,corrigida,original", FORM.estado ?: "")) {
                        tsdReview.state = FORM.estado;
                        tsdReview.km = left(FORM.quilometros ?: "", 11);
                        tsdReview.reason = left(FORM.motivo ?: "", 400);
                    }
                    if (CGI.request_method == "GET" && compare(SESSION.tsdDistanceSaved ?: "", tsdReview.activityId) == 0) {
                        tsdReview.saved = true;
                        structDelete(SESSION, "tsdDistanceSaved");
                    }
                    tsdReview.available = true;
                }
            } else {
                tsdReview.result = tsdReviewService.listActivities(search = tsdReview.search, status = tsdReview.status, page = tsdReview.page);
                qTsdDistances = tsdReview.result.rows;
                tsdReview.available = true;
            }
        } catch (TodoSantoDiaDistanceReview.Validation validation) {
            tsdReview.error = validation.message;
        } catch (any failure) {
            writeLog(file = "business-tsd", type = "error", text = "Falha ao processar a revisão de distâncias da Missão Lua.");
            tsdReview.error = "Não foi possível concluir a operação. Confira o histórico da atividade antes de tentar novamente.";
        }
    }
</cfscript>
