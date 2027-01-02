component output="false" {
    variables.dbOptions = {datasource = "runner_dba", timeout = 30};
    variables.states = "revisao,corrigida,original,automatico";
    variables.pageSize = 30;

    public struct function listActivities(string search = "", string status = "", numeric page = 1) {
        var term = trim(arguments.search);
        var filter = lcase(trim(arguments.status));
        var requestedPage = min(999999, max(1, int(arguments.page)));
        var params = {
            pageIndex = {value = requestedPage - 1, cfsqltype = "cf_sql_integer"},
            pageSize = {value = variables.pageSize, cfsqltype = "cf_sql_integer"}
        };
        // Restrinja pelos IDs do índice parcial antes de ler o JSON da atividade.
        var scopeSql = "activity_id = ANY(ARRAY(SELECT activity_id FROM public.tsd_distancia_ajustes)) AND (flagged OR revision_id > 0)";
        var selectedSql = "true";
        if (len(term) > 120) {
            throw(type = "TodoSantoDiaDistanceReview.Validation", message = "Use até 120 caracteres na busca.");
        }
        if (reFind("^[0-9]+$", term)) {
            scopeSql = "activity_id = CAST(:activityId AS bigint)";
            params.activityId = idParam(term);
        } else if (len(term)) {
            scopeSql = "strpos(lower(athlete_name), lower(:term)) > 0";
            params.term = {value = term, cfsqltype = "cf_sql_varchar"};
        }
        if (filter == "flagged") {
            selectedSql = "flagged";
        } else if (listFind(variables.states, filter)) {
            selectedSql = "state = :state";
            params.state = {value = filter, cfsqltype = "cf_sql_varchar"};
        }

        // A busca inclui corridas comuns para permitir a primeira revisão.
        // Uma única leitura da visão mantém contadores e página no mesmo instante.
        var result = queryExecute("
            WITH candidates AS MATERIALIZED (
                SELECT activity_id, activity_date, athlete_name, original_meters, effective_meters,
                       flagged, state, revision_id, reason, changed_at, (#selectedSql#) AS selected
                FROM public.tsd_distancias_lua_2026
                WHERE #scopeSql#
            ), totals AS (
                SELECT count(*) AS n_all, count(*) FILTER (WHERE selected) AS n_matches,
                       count(*) FILTER (WHERE flagged) AS n_flagged,
                       count(*) FILTER (WHERE state = 'revisao') AS n_revisao,
                       count(*) FILTER (WHERE state = 'corrigida') AS n_corrigida,
                       count(*) FILTER (WHERE state = 'original') AS n_original,
                       count(*) FILTER (WHERE state = 'automatico') AS n_automatico
                FROM candidates
            )
            SELECT totals.*, items.*
            FROM totals
            LEFT JOIN LATERAL (
                SELECT activity_id, activity_date, athlete_name, original_meters, effective_meters,
                       flagged, state, revision_id, reason, changed_at
                FROM candidates WHERE selected
                ORDER BY original_meters DESC, activity_id DESC
                LIMIT :pageSize OFFSET least(:pageIndex, greatest(0, (totals.n_matches - 1) / :pageSize)) * :pageSize
            ) items ON true
            ORDER BY items.original_meters DESC, items.activity_id DESC", params, variables.dbOptions);

        var total = result.n_matches[1];
        var pageCount = max(1, ceiling(total / variables.pageSize));
        return {
            rows = total ? result : queryNew("activity_id,activity_date,athlete_name,original_meters,effective_meters,flagged,state,revision_id,reason,changed_at"),
            page = min(requestedPage, pageCount), pageCount = pageCount, total = total,
            counts = {
                all = result.n_all[1], flagged = result.n_flagged[1], revisao = result.n_revisao[1],
                corrigida = result.n_corrigida[1], original = result.n_original[1], automatico = result.n_automatico[1]
            }
        };
    }

    public numeric function saveReview(required string activityId, required string state, required string kilometers,
        required string reason, required string expectedRevision, required numeric adminId) {
        var decision = lcase(trim(arguments.state));
        var note = trim(arguments.reason);
        if (!listFind(variables.states, decision)) {
            throw(type = "TodoSantoDiaDistanceReview.Validation", message = "Escolha uma situação válida para a atividade.");
        }
        if (len(note) < 3 || len(note) > 400) {
            throw(type = "TodoSantoDiaDistanceReview.Validation", message = "Informe um motivo de 3 a 400 caracteres.");
        }
        if (arguments.adminId < 1 || arguments.adminId > 2147483647 || arguments.adminId != int(arguments.adminId)) {
            throw(type = "TodoSantoDiaDistanceReview.Validation", message = "Não foi possível identificar o administrador.");
        }
        var meters = decision == "corrigida" ? correctedMeters(arguments.kilometers) : 0;
        // O índice único da revisão anterior também barra dois envios concorrentes.
        var saved = queryExecute("
            INSERT INTO public.tsd_distancia_revisoes
                (activity_id, athlete_id, state, corrected_meters, reason, admin_id, previous_revision)
            SELECT activity_id, athlete_id, :state, :meters, :reason, :adminId, revision_id
            FROM public.tsd_distancias_lua_2026
            WHERE activity_id = CAST(:activityId AS bigint) AND revision_id = CAST(:expectedRevision AS bigint)
            ON CONFLICT (activity_id, athlete_id, previous_revision) DO NOTHING
            RETURNING revision_id", {
                activityId = idParam(arguments.activityId),
                expectedRevision = idParam(arguments.expectedRevision, true),
                state = {value = decision, cfsqltype = "cf_sql_varchar"},
                meters = {value = meters, cfsqltype = "cf_sql_integer", null = decision != "corrigida"},
                reason = {value = note, cfsqltype = "cf_sql_varchar"},
                adminId = {value = arguments.adminId, cfsqltype = "cf_sql_integer"}
            }, variables.dbOptions);
        if (!saved.recordCount) {
            throw(type = "TodoSantoDiaDistanceReview.Validation", message = "A atividade ou a revisão mudou. Confira os dados atuais antes de salvar novamente.");
        }
        return saved.revision_id[1];
    }

    public query function history(required string activityId) {
        return queryExecute("
            SELECT revision_id, state, corrected_meters, reason, changed_at, admin_id
            FROM public.tsd_distancia_revisoes
            WHERE activity_id = CAST(:activityId AS bigint)
            ORDER BY revision_id DESC", {activityId = idParam(arguments.activityId)}, variables.dbOptions);
    }

    private struct function idParam(required string value, boolean allowZero = false) {
        var id = trim(arguments.value);
        if (!(arguments.allowZero && !compare(id, "0")) && (!reFind("^[1-9][0-9]{0,18}$", id)
            || (len(id) == 19 && compare(id, "9223372036854775807") > 0))) {
            throw(type = "TodoSantoDiaDistanceReview.Validation", message = "Confira o ID da atividade e a versão da revisão.");
        }
        // Preserve a precisão do bigint até a conversão no PostgreSQL.
        return {value = id, cfsqltype = "cf_sql_varchar"};
    }

    private numeric function correctedMeters(required string kilometers) {
        var km = replace(trim(arguments.kilometers), ",", ".");
        if (!reFind("^[0-9]{1,7}([.][0-9]{1,3})?$", km)) {
            throw(type = "TodoSantoDiaDistanceReview.Validation", message = "Informe a distância em km, sem separador de milhar e com até três casas decimais.");
        }
        var meters = val(listFirst(km, ".")) * 1000;
        if (find(".", km)) meters += val(left(listLast(km, ".") & "000", 3));
        if (meters < 1000 || meters > 2147483647) {
            throw(type = "TodoSantoDiaDistanceReview.Validation", message = "A distância corrigida deve ser de pelo menos 1 km e caber no campo de metros.");
        }
        return meters;
    }
}
