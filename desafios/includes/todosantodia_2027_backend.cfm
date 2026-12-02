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
    pendente = "Aguardando pagamento",
    analise = "Em análise",
    encerrado = "Checkout encerrado"
}/>
<cfset VARIABLES.tsdStatusStyles = {confirmado = "success", pendente = "warning", analise = "secondary", encerrado = "secondary"}/>
<cfset VARIABLES.tsdMethods = {pix = "Pix", credit_card = "Cartão de crédito"}/>
<cfset VARIABLES.tsdStatus = structKeyExists(VARIABLES.tsdStatusLabels, URL.status) ? lcase(URL.status) : ""/>
<cfset VARIABLES.tsdPageSize = 30/>
<cfset VARIABLES.tsdRequestedPage = reFind("^[1-9][0-9]{0,5}$", URL.pagina) ? val(URL.pagina) : 1/>

<cfquery name="qTsd2027" timeout="10">
    WITH editions AS (
        SELECT id_usuario, body->'tsd_checkout_2027' AS receipt
        FROM public.desafios
        WHERE desafio = 'todosantodia'
          AND body->'tsd_checkout_2027'->>'product' = 'todosantodia2027'
          AND body->'tsd_checkout_2027'->>'edition' = '2027'
        <cfif len(VARIABLES.tsdEnrollmentId)>
          AND body->'tsd_checkout_2027'->>'id' = <cfqueryparam value="#VARIABLES.tsdEnrollmentId#" cfsqltype="cf_sql_varchar"/>
        </cfif>
    ), receipts AS (
        SELECT id_usuario, receipt,
               CASE
                   WHEN receipt->>'state' = 'paid'
                     AND receipt->>'providerOrder' LIKE 'or!_%' ESCAPE '!'
                     AND receipt->>'paymentMethod' IN ('pix', 'credit_card')
                     AND receipt->>'amount' ~ '^[1-9][0-9]{0,8}$'
                     AND coalesce(receipt->>'paidAt', '') <> ''
                     AND coalesce(receipt->>'validFrom', '') <> ''
                     AND coalesce(receipt->>'validUntil', '') <> '' THEN 'confirmado'
                   WHEN receipt->>'state' IN ('creating', 'pending') THEN 'pendente'
                   WHEN receipt->>'state' IN ('failed', 'expired') THEN 'encerrado'
                   ELSE 'analise'
               END AS status
        FROM editions
    ), athletes AS (
        SELECT DISTINCT ON (id_usuario) id_usuario, status,
               CASE WHEN receipt->>'created' ~ '^[0-9]{1,12}$'
                    THEN to_timestamp(CAST(receipt->>'created' AS bigint)) AT TIME ZONE 'America/Sao_Paulo' END AS created_at,
               CASE WHEN receipt->>'amount' ~ '^[1-9][0-9]{0,8}$' THEN CAST(receipt->>'amount' AS integer) END AS amount,
               CASE WHEN status = 'confirmado' THEN receipt->>'paymentMethod' END AS method,
               CASE WHEN status = 'confirmado' THEN CAST(receipt->>'paidAt' AS timestamptz) AT TIME ZONE 'America/Sao_Paulo' END AS paid_at,
               CASE WHEN status = 'confirmado' THEN to_char(CAST(receipt->>'validFrom' AS date), 'DD/MM/YYYY') END AS valid_from,
               CASE WHEN status = 'confirmado' THEN to_char(CAST(receipt->>'validUntil' AS date) - 1, 'DD/MM/YYYY') END AS valid_through
        FROM receipts
        ORDER BY id_usuario, (status = 'confirmado') DESC, created_at DESC NULLS LAST, receipt->>'id' DESC
    )
    <cfif VARIABLES.tsdRegistrations>
        , matching AS (
            SELECT a.*, coalesce(nullif(pag.nome, ''), nullif(u.name, ''), 'Atleta') AS athlete_name,
                   coalesce(nullif(pag.tag, ''), u.tag_usuario, '') AS tag,
                   coalesce(u.strava_id > 0 AND (
                       nullif(trim(u.strava_refresh_token), '') IS NOT NULL
                       OR (nullif(trim(u.strava_access_token), '') IS NOT NULL AND u.strava_expires_at > extract(epoch FROM now()))
                   ), false) AS strava_connected
            FROM athletes a
            JOIN public.tb_usuarios u ON u.id = a.id_usuario
            LEFT JOIN LATERAL (
                SELECT nome, tag
                FROM public.tb_paginas
                WHERE id_usuario_cadastro = u.id AND tag_prefix = 'atleta'
                ORDER BY id_pagina
                LIMIT 1
            ) pag ON true
            WHERE true
            <cfif len(VARIABLES.tsdStatus)>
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
               to_char(a.paid_at, 'DD/MM/YYYY HH24:MI') AS paid_label,
               a.valid_from, a.valid_through, a.strava_connected
        FROM bounds b
        LEFT JOIN LATERAL (
            SELECT *
            FROM matching
            ORDER BY created_at DESC NULLS LAST, id_usuario DESC
            LIMIT #VARIABLES.tsdPageSize# OFFSET ((b.page_number - 1) * #VARIABLES.tsdPageSize#)
        ) a ON true
        ORDER BY a.created_at DESC NULLS LAST, a.id_usuario DESC
    <cfelse>
        SELECT count(*) AS total,
               count(*) FILTER (WHERE status = 'confirmado') AS confirmed,
               count(*) FILTER (WHERE status = 'pendente') AS pending,
               count(*) FILTER (WHERE status = 'analise') AS review,
               count(*) FILTER (WHERE status = 'encerrado') AS closed,
               coalesce(sum(amount) FILTER (WHERE status = 'confirmado'), 0) AS confirmed_cents,
               count(*) FILTER (WHERE method = 'pix') AS pix_count,
               coalesce(sum(amount) FILTER (WHERE method = 'pix'), 0) AS pix_cents,
               count(*) FILTER (WHERE method = 'credit_card') AS card_count,
               coalesce(sum(amount) FILTER (WHERE method = 'credit_card'), 0) AS card_cents
        FROM athletes
    </cfif>
</cfquery>
