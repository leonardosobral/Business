<cfprocessingdirective pageencoding="utf-8"/>
<cfif NOT (VARIABLES.requireAdminAllowed ?: false) OR NOT (VARIABLES.isTsd2027Dashboard ?: false)>
    <cfheader statuscode="403"/>
    <cfabort/>
</cfif>

<cfparam name="URL.tela" default="resumo"/>
<cfparam name="URL.busca" default=""/>
<cfparam name="URL.status" default=""/>
<cfparam name="URL.pagina" default="1"/>
<cfparam name="URL.inscricao" default=""/>
<cfset VARIABLES.tsdRegistrations = URL.tela EQ "inscricoes"/>
<cfset VARIABLES.tsdEnrollmentId = VARIABLES.tsdRegistrations ? lcase(left(trim(URL.inscricao), 37)) : ""/>
<cfset VARIABLES.tsdSearch = left(trim(URL.busca), 120)/>
<cfset VARIABLES.tsdStatusLabels = {
    confirmado = "Confirmada",
    cortesia = "Confirmada por cortesia",
    pendente = "Aguardando pagamento",
    analise = "Em análise",
    estornado = "Pagamento estornado",
    encerrado = "Checkout encerrado"
}/>
<cfset VARIABLES.tsdStatusStyles = {confirmado = "success", cortesia = "success", pendente = "warning", analise = "secondary", estornado = "secondary", encerrado = "secondary"}/>
<cfset VARIABLES.tsdMethods = {pix = "Pix", credit_card = "Cartão de crédito", cortesia = "Cortesia"}/>
<cfset VARIABLES.tsdStatus = structKeyExists(VARIABLES.tsdStatusLabels, URL.status) ? lcase(URL.status) : ""/>
<cfset VARIABLES.tsdPageSize = 30/>
<cfset VARIABLES.tsdRequestedPage = reFind("^[1-9][0-9]{0,5}$", URL.pagina) ? val(URL.pagina) : 1/>

<cfif VARIABLES.tsdRegistrations>
    <cfscript>
        VARIABLES.tsdCourtesyCsrf = csrfGenerateToken("tsd-2027-courtesy");
        VARIABLES.tsdCourtesyLookup = "";
        VARIABLES.tsdCourtesyReason = "";
        VARIABLES.tsdCourtesyError = "";
        VARIABLES.tsdCourtesySuccess = "";
        VARIABLES.tsdCourtesyAccount = queryNew("id_usuario,athlete_name,tag,email");

        if (CGI.request_method == "GET" && structKeyExists(SESSION, "tsd2027CourtesyFlash")
            && SESSION.tsd2027CourtesyFlash.id == VARIABLES.tsdEnrollmentId) {
            VARIABLES.tsdCourtesySuccess = SESSION.tsd2027CourtesyFlash.message;
            structDelete(SESSION, "tsd2027CourtesyFlash");
        }

        if (CGI.request_method == "POST" && isSimpleValue(FORM.action ?: "")
            && listFind("find_courtesy_account,grant_courtesy", FORM.action ?: "")) {
            if (!isSimpleValue(FORM.tsd_courtesy_csrf ?: "") || !len(FORM.tsd_courtesy_csrf ?: "")
                || !csrfVerifyToken(FORM.tsd_courtesy_csrf, "tsd-2027-courtesy")) {
                cfheader(statuscode = 403);
                VARIABLES.tsdCourtesyError = "A sessão deste formulário expirou. Localize a conta novamente.";
            } else {
                VARIABLES.tsdCourtesyLookup = isSimpleValue(FORM.cortesia_conta ?: "") ? trim(FORM.cortesia_conta ?: "") : "";
                VARIABLES.tsdCourtesyReason = isSimpleValue(FORM.tsd_courtesy_reason ?: "") ? trim(FORM.tsd_courtesy_reason ?: "") : "";
                try {
                    if (!len(VARIABLES.tsdCourtesyLookup) || len(VARIABLES.tsdCourtesyLookup) > 320) {
                        throw(type = "TodoSantoDiaCourtesy.Validation", message = "Informe a @tag, o ID ou o e-mail da conta.");
                    }

                    VARIABLES.tsdCourtesyService = new services.TodoSantoDiaCourtesy();
                    VARIABLES.tsdCourtesyAccount = VARIABLES.tsdCourtesyService.findAccount(VARIABLES.tsdCourtesyLookup);
                    if (VARIABLES.tsdCourtesyAccount.recordCount != 1) {
                        throw(type = "TodoSantoDiaCourtesy.Validation", message = "Não foi possível localizar uma única conta ativa. Confira a @tag, o ID ou o e-mail.");
                    }

                    if (FORM.action == "grant_courtesy") {
                        VARIABLES.tsdCourtesyUserId = VARIABLES.tsdCourtesyAccount.id_usuario[1];
                        if (!isSimpleValue(FORM.tsd_courtesy_user_id ?: "")
                            || compare(toString(VARIABLES.tsdCourtesyUserId), FORM.tsd_courtesy_user_id ?: "") != 0) {
                            throw(type = "TodoSantoDiaCourtesy.Validation", message = "A conta localizada mudou. Confira os dados antes de confirmar.");
                        }
                        VARIABLES.tsdCourtesyResult = VARIABLES.tsdCourtesyService.grant(
                            VARIABLES.tsdCourtesyUserId, REQUEST.businessIdentity.id, VARIABLES.tsdCourtesyReason
                        );
                        SESSION.tsd2027CourtesyFlash = {id = VARIABLES.tsdCourtesyResult.id, message = VARIABLES.tsdCourtesyResult.existing
                            ? "Esta conta já tem uma cortesia confirmada." : "Cortesia confirmada na conta Road Runners."};
                        location(url = "/desafios/todosantodia/2027/?tela=inscricoes&inscricao=" & encodeForURL(VARIABLES.tsdCourtesyResult.id),
                            addToken = false, statusCode = 303);
                    }
                } catch (TodoSantoDiaCourtesy.Validation validation) {
                    VARIABLES.tsdCourtesyError = validation.message;
                } catch (any failure) {
                    writeLog(file = "tsd-courtesy", type = "error", text = "Falha ao processar uma ação de cortesia do Todo Santo Dia 2027.");
                    VARIABLES.tsdCourtesyError = "Não foi possível concluir esta ação. Tente novamente.";
                }
            }
        }
    </cfscript>
</cfif>

<cfquery name="qTsd2027" timeout="10">
    WITH editions AS (
        SELECT id_usuario, selected.receipt
        FROM public.desafios
        CROSS JOIN LATERAL (
            SELECT body->'tsd_checkout_2027' AS receipt
            <cfif len(VARIABLES.tsdEnrollmentId)>
            UNION ALL
            SELECT body->'tsd_checkout_2027_refunds'-><cfqueryparam value="#VARIABLES.tsdEnrollmentId#" cfsqltype="cf_sql_varchar"/>
            </cfif>
        ) selected
        WHERE desafio = 'todosantodia'
          AND selected.receipt->>'product' = 'todosantodia2027'
          AND selected.receipt->>'edition' = '2027'
        <cfif len(VARIABLES.tsdEnrollmentId)>
          AND selected.receipt->>'id' = <cfqueryparam value="#VARIABLES.tsdEnrollmentId#" cfsqltype="cf_sql_varchar"/>
        </cfif>
    ), receipts AS (
        SELECT id_usuario, receipt,
               CASE
                   WHEN receipt->>'state' = 'courtesy' AND receipt->>'amount' = '0'
                     AND coalesce(receipt->>'grantedAt', '') <> ''
                     AND coalesce(receipt->>'validFrom', '') <> ''
                     AND coalesce(receipt->>'validUntil', '') <> '' THEN 'cortesia'
                   WHEN receipt->>'state' = 'paid'
                     AND receipt->>'providerOrder' LIKE 'or!_%' ESCAPE '!'
                     AND receipt->>'paymentMethod' IN ('pix', 'credit_card')
                     AND receipt->>'amount' ~ '^[1-9][0-9]{0,8}$'
                     AND coalesce(receipt->>'paidAt', '') <> ''
                     AND coalesce(receipt->>'validFrom', '') <> ''
                     AND coalesce(receipt->>'validUntil', '') <> '' THEN 'confirmado'
                   WHEN receipt->>'state' IN ('creating', 'pending') THEN 'pendente'
                   WHEN receipt->>'state' = 'refunded' THEN 'estornado'
                   WHEN receipt->>'state' IN ('failed', 'expired') THEN 'encerrado'
                   ELSE 'analise'
               END AS status
        FROM editions
    ), athletes AS (
        SELECT DISTINCT ON (id_usuario) id_usuario, status,
               CASE WHEN receipt->>'created' ~ '^[0-9]{1,12}$'
                    THEN to_timestamp(CAST(receipt->>'created' AS bigint)) AT TIME ZONE 'America/Sao_Paulo' END AS created_at,
               CASE WHEN status = 'cortesia' THEN 0
                    WHEN receipt->>'amount' ~ '^[1-9][0-9]{0,8}$' THEN CAST(receipt->>'amount' AS integer) END AS amount,
               CASE WHEN status = 'confirmado' THEN receipt->>'paymentMethod' WHEN status = 'cortesia' THEN 'cortesia' END AS method,
               CASE WHEN status = 'confirmado' THEN CAST(receipt->>'paidAt' AS timestamptz) AT TIME ZONE 'America/Sao_Paulo' END AS paid_at,
               CASE WHEN status = 'cortesia' THEN CAST(receipt->>'grantedAt' AS timestamptz) AT TIME ZONE 'America/Sao_Paulo' END AS granted_at,
               CASE WHEN status = 'cortesia' THEN receipt->>'reason' END AS courtesy_reason,
               CASE WHEN status = 'cortesia' AND receipt->>'grantedBy' ~ '^[1-9][0-9]{0,9}$'
                    THEN CAST(receipt->>'grantedBy' AS bigint) END AS courtesy_actor,
               CASE WHEN status IN ('confirmado', 'cortesia') THEN CAST(receipt->>'validFrom' AS date) END AS starts_on,
               CASE WHEN status IN ('confirmado', 'cortesia') THEN to_char(CAST(receipt->>'validUntil' AS date) - 1, 'DD/MM/YYYY') END AS valid_through
        FROM receipts
        ORDER BY id_usuario, (status IN ('confirmado', 'cortesia')) DESC, created_at DESC NULLS LAST, receipt->>'id' DESC
    )
    <cfif VARIABLES.tsdRegistrations>
        , matching AS (
            SELECT a.*, coalesce(nullif(pag.nome, ''), nullif(u.name, ''), 'Atleta') AS athlete_name,
                   coalesce(nullif(pag.tag, ''), u.tag_usuario, '') AS tag,
                   coalesce(nullif(actor.name, ''), 'ID ' || a.courtesy_actor) AS courtesy_granted_by,
                   coalesce(u.strava_id > 0 AND (
                       nullif(trim(u.strava_refresh_token), '') IS NOT NULL
                       OR (nullif(trim(u.strava_access_token), '') IS NOT NULL AND u.strava_expires_at > extract(epoch FROM now()))
                   ), false) AS strava_connected
            FROM athletes a
            JOIN public.tb_usuarios u ON u.id = a.id_usuario
            LEFT JOIN public.tb_usuarios actor ON actor.id = a.courtesy_actor
            LEFT JOIN LATERAL (
                SELECT nome, tag
                FROM public.tb_paginas
                WHERE id_usuario_cadastro = u.id AND tag_prefix = 'atleta'
                ORDER BY id_pagina
                LIMIT 1
            ) pag ON true
            WHERE true
            <cfif VARIABLES.tsdStatus EQ "confirmado">
                AND a.status IN ('confirmado', 'cortesia')
            <cfelseif len(VARIABLES.tsdStatus)>
                AND a.status = <cfqueryparam value="#VARIABLES.tsdStatus#" cfsqltype="cf_sql_varchar"/>
            </cfif>
            <cfif len(VARIABLES.tsdSearch)>
                AND strpos(lower(unaccent(concat_ws(' ', pag.nome, u.name, pag.tag, u.tag_usuario))),
                    lower(unaccent(<cfqueryparam value="#reReplace(VARIABLES.tsdSearch, '^@+', '')#" cfsqltype="cf_sql_varchar"/>))) > 0
            </cfif>
        ), totals AS (
            SELECT count(*) AS total,
                   greatest(1, CAST(ceil(count(*) / #VARIABLES.tsdPageSize#.0) AS integer)) AS page_count
            FROM matching
        ), bounds AS (
            SELECT total, page_count,
                   least(<cfqueryparam value="#VARIABLES.tsdRequestedPage#" cfsqltype="cf_sql_integer"/>, page_count) AS page_number
            FROM totals
        )
        SELECT b.*, a.id_usuario, a.athlete_name, a.tag, a.status, a.amount, a.method,
               to_char(a.created_at, 'DD/MM/YYYY HH24:MI') AS created_label,
               to_char(coalesce(a.paid_at, a.granted_at), 'DD/MM/YYYY HH24:MI') AS paid_label,
               to_char(a.starts_on, 'DD/MM/YYYY') AS valid_from, a.valid_through, a.strava_connected,
               a.courtesy_reason, a.courtesy_granted_by
        FROM bounds b
        LEFT JOIN LATERAL (
            SELECT *
            FROM matching
            ORDER BY created_at DESC NULLS LAST, id_usuario DESC
            LIMIT #VARIABLES.tsdPageSize# OFFSET ((b.page_number - 1) * #VARIABLES.tsdPageSize#)
        ) a ON true
        ORDER BY a.created_at DESC NULLS LAST, a.id_usuario DESC
    <cfelse>
        , newcomers AS (
            SELECT a.starts_on, u.strava_id,
                   CAST(now() AT TIME ZONE 'America/Sao_Paulo' AS date) AS today
            FROM athletes a
            JOIN public.tb_usuarios u ON u.id = a.id_usuario
            WHERE a.status IN ('confirmado', 'cortesia')
              AND NOT EXISTS (
                  SELECT 1 FROM public.desafios previous
                  CROSS JOIN LATERAL (SELECT previous.body->'tsd_checkout_2027' AS edition) history
                  WHERE previous.id_usuario = a.id_usuario
                    AND previous.desafio = 'todosantodia' AND previous.status = 'C'
                    AND CASE WHEN history.edition->>'state' = 'courtesy'
                        THEN history.edition->>'priorStatus' = 'C'
                        WHEN history.edition->>'state' = 'paid'
                        -- Before priorStatus was recorded, only a new enrollment received the 2027 order number.
                        THEN coalesce(history.edition->>'priorStatus' = 'C',
                                      previous.num_pedido IS DISTINCT FROM (history.edition->>'providerOrder'))
                        ELSE previous.data_inscricao IS NULL OR CAST(previous.data_inscricao AS date) <= CAST(coalesce(a.paid_at, a.granted_at) AS date)
                    END
              )
        ), first_week AS MATERIALIZED (
            SELECT starts_on, today,
                   CASE WHEN starts_on <= today AND strava_id > 0 THEN EXISTS (
                       SELECT 1 FROM public.tb_strava_activities run
                       WHERE run.athlete_id = newcomers.strava_id
                         AND run.activity_date BETWEEN starts_on AND least(starts_on + 6, today)
                         AND run.type IN ('Run', 'TrailRun', 'VirtualRun') AND run.distance >= 990
                   ) ELSE false END AS ran
            FROM newcomers
        ), activation AS (
            SELECT count(*) FILTER (WHERE today < starts_on) AS future_count,
                   count(*) FILTER (WHERE today BETWEEN starts_on AND starts_on + 6) AS open_count,
                   count(*) FILTER (WHERE today BETWEEN starts_on AND starts_on + 6 AND ran) AS open_ran,
                   count(*) FILTER (WHERE today >= starts_on + 7) AS closed_window_count,
                   count(*) FILTER (WHERE today >= starts_on + 7 AND ran) AS closed_window_ran
            FROM first_week
        ), payments AS (
            SELECT count(*) AS total,
                   count(*) FILTER (WHERE status IN ('confirmado', 'cortesia')) AS confirmed,
                   count(*) FILTER (WHERE status = 'cortesia') AS courtesy,
                   count(*) FILTER (WHERE status = 'pendente') AS pending,
                   count(*) FILTER (WHERE status = 'analise') AS review,
                   count(*) FILTER (WHERE status IN ('encerrado','estornado')) AS closed,
                   coalesce(sum(amount) FILTER (WHERE status = 'confirmado'), 0) AS confirmed_cents,
                   count(*) FILTER (WHERE method = 'pix') AS pix_count,
                   coalesce(sum(amount) FILTER (WHERE method = 'pix'), 0) AS pix_cents,
                   count(*) FILTER (WHERE method = 'credit_card') AS card_count,
                   coalesce(sum(amount) FILTER (WHERE method = 'credit_card'), 0) AS card_cents
            FROM athletes
        )
        SELECT payments.*, activation.* FROM payments CROSS JOIN activation
    </cfif>
</cfquery>
