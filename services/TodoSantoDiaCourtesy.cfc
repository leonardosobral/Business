component output="false" {
    variables.dbOptions = {datasource = "runner_dba", timeout = 8};

    public query function findAccount(required string lookup) {
        var accountKey = trim(arguments.lookup);
        var field = left(accountKey, 1) == "@" ? "tag" : (find("@", accountKey) ? "email" : "tag");
        if (reFind("^[1-9][0-9]{0,9}$", accountKey) && val(accountKey) <= 2147483647) field = "id";

        var matchSql = "(lower(u.tag_usuario) = :lookup OR EXISTS (
            SELECT 1 FROM public.tb_paginas profile
            WHERE profile.id_usuario_cadastro = u.id AND profile.tag_prefix = 'atleta' AND lower(profile.tag) = :lookup
        ))";
        var lookupParam = {value = lcase(reReplace(accountKey, "^@", "")), cfsqltype = "cf_sql_varchar"};
        if (field == "email") matchSql = "lower(u.email) = :lookup";
        if (field == "id") {
            matchSql = "u.id = :lookup";
            lookupParam = userParam(val(accountKey));
        }

        return queryExecute("
            SELECT u.id AS id_usuario, coalesce(nullif(pag.nome, ''), nullif(u.name, ''), 'Atleta') AS athlete_name,
                   coalesce(nullif(pag.tag, ''), u.tag_usuario, '') AS tag, coalesce(u.email, '') AS email
            FROM public.tb_usuarios u
            LEFT JOIN LATERAL (
                SELECT p.nome, p.tag FROM public.tb_paginas p
                WHERE p.id_usuario_cadastro = u.id AND p.tag_prefix = 'atleta'
                ORDER BY (lower(p.tag) = lower(u.tag_usuario)) DESC NULLS LAST, p.id_pagina LIMIT 1
            ) pag ON true
            WHERE " & matchSql & " AND u.id > 0 AND NOT EXISTS (
                SELECT 1 FROM public.tb_usuarios_gestao g WHERE g.id_usuario = u.id
                  AND (NOT coalesce(g.ativo, true) OR coalesce(g.excluido, false))
            )
            ORDER BY u.id LIMIT 2", {lookup = lookupParam}, variables.dbOptions);
    }

    public struct function grant(required numeric userId, required numeric actorId, required string reason) {
        var grantReason = trim(arguments.reason);
        if (arguments.userId <= 0 || arguments.actorId <= 0 || len(grantReason) < 3 || len(grantReason) > 500) {
            throw(type = "TodoSantoDiaCourtesy.Validation", message = "Informe um motivo de 3 a 500 caracteres.");
        }
        var usr = userParam(arguments.userId);
        var receiptId = lcase(createObject("java", "java.util.UUID").randomUUID().toString());
        transaction {
            // The athlete checkout reserves a payment under this same account lock.
            queryExecute("SELECT pg_advisory_xact_lock(hashtext('rr:tsd:checkout:2027'), :usr)", {usr = usr}, variables.dbOptions);
            var entries = queryExecute("
                SELECT d.produto, coalesce(receipt->>'state', '') AS checkout_state,
                       coalesce(receipt->>'id', '') AS receipt_id,
                       coalesce(receipt->>'paymentMethod' = 'pix', false)
                       OR CASE WHEN jsonb_typeof(receipt->'priorPixLinks') = 'array'
                            THEN jsonb_array_length(receipt->'priorPixLinks') > 0 ELSE false END AS has_pix
                FROM public.desafios d
                CROSS JOIN LATERAL (SELECT d.body->'tsd_checkout_2027' AS receipt) checkout
                WHERE d.id_usuario = :usr AND d.desafio = 'todosantodia'
                  AND (d.produto = 'todosantodia' OR d.status = 'C' OR jsonb_typeof(receipt) = 'object')
                ORDER BY coalesce(jsonb_typeof(receipt) = 'object', false) DESC,
                         (d.status = 'C') DESC, (d.produto = 'todosantodia') DESC, d.produto
                FOR UPDATE OF d", {usr = usr}, variables.dbOptions);

            for (var entry in entries) {
                if (entry.checkout_state == "courtesy") return {id = entry.receipt_id, existing = true};
                if (entry.checkout_state == "paid") {
                    throw(type = "TodoSantoDiaCourtesy.Validation", message = "Esta conta já tem uma inscrição paga para 2027.");
                }
                if (len(entry.checkout_state) && (!listFind("refunded,failed,expired", entry.checkout_state)
                    || (entry.checkout_state != "refunded" && entry.has_pix))) {
                    throw(type = "TodoSantoDiaCourtesy.Validation", message = "Confira o checkout anterior desta conta antes de conceder a cortesia.");
                }
            }

            // The dates follow the same annual coverage rule as the athlete checkout.
            var saved = queryExecute("
                WITH local_orders AS (
                    SELECT DISTINCT t.json_transacao->'data'->>'id' AS order_key
                    FROM public.tb_transacoes t
                    WHERE t.id_usuario = :usr AND t.origem_transacao = 'pagarme'
                      AND t.status_atual = 'order.paid' AND t.valor_transacao > 0
                      AND lower(t.json_transacao->'data'->'items'->0->>'code') IN ('todosantodia', 'todosantodiavip')
                ), coverage AS (
                    SELECT greatest(DATE '2027-01-01', CAST(statement_timestamp() AT TIME ZONE 'America/Sao_Paulo' AS date),
                        CAST(max(s.paid_at AT TIME ZONE 'America/Sao_Paulo') + interval '1 year' AS date)) AS starts_on
                    FROM crm_interno.conversion_order_state s
                    JOIN crm_interno.pagarme_order_audit a ON a.provider_order_id = s.order_key AND a.classification = s.classification
                    WHERE s.source = 'pagarme' AND s.account_scope = 'roadrunners'
                      AND s.coverage_kind IN ('linked_future', 'provider_historical')
                      AND s.product_code IN ('todosantodia', 'todosantodiavip')
                      AND s.status = 'confirmed' AND s.classification = 'confirmed' AND s.paid_at <= statement_timestamp()
                      AND (s.user_id = :usr OR (s.user_id IS NULL AND s.order_key IN (SELECT order_key FROM local_orders)
                          AND NOT EXISTS (SELECT 1 FROM public.tb_transacoes other
                              WHERE other.origem_transacao = 'pagarme' AND other.status_atual = 'order.paid'
                                AND other.id_usuario > 0 AND other.id_usuario <> :usr
                                AND other.json_transacao->'data'->>'id' = s.order_key)))
                )
                INSERT INTO public.desafios AS d (id_usuario, produto, desafio, status, body)
                SELECT :usr, :product, 'todosantodia', 'C', jsonb_build_object('tsd_checkout_2027', jsonb_build_object(
                    'id', :receiptId, 'product', 'todosantodia2027', 'edition', 2027,
                    'state', 'courtesy', 'amount', 0, 'created', CAST(extract(epoch FROM statement_timestamp()) AS bigint),
                    'grantedAt', statement_timestamp(), 'grantedBy', :actor, 'reason', :reason,
                    'validFrom', to_char(starts_on, 'YYYY-MM-DD'),
                    'validUntil', to_char(starts_on + interval '1 year', 'YYYY-MM-DD'),
                    'priorStatus', 'I', 'welcomeEmail', jsonb_build_object('state', 'pending')
                ))
                FROM coverage
                WHERE EXISTS (SELECT 1 FROM public.tb_usuarios u WHERE u.id = :usr AND NOT EXISTS (
                    SELECT 1 FROM public.tb_usuarios_gestao g WHERE g.id_usuario = u.id
                        AND (NOT coalesce(g.ativo, true) OR coalesce(g.excluido, false))
                ))
                ON CONFLICT (id_usuario, produto) DO UPDATE SET status = 'C', body = jsonb_set(
                    coalesce(nullif(d.body, CAST('null' AS jsonb)), CAST('{}' AS jsonb))
                    || CASE WHEN d.body->'tsd_checkout_2027'->>'state' = 'refunded' THEN
                        jsonb_build_object('tsd_checkout_2027_refunds',
                            coalesce(d.body->'tsd_checkout_2027_refunds', CAST('{}' AS jsonb))
                            || jsonb_build_object(d.body->'tsd_checkout_2027'->>'id', (d.body->'tsd_checkout_2027') - 'url'))
                        ELSE CAST('{}' AS jsonb) END,
                    '{tsd_checkout_2027}', (EXCLUDED.body->'tsd_checkout_2027') || jsonb_build_object('priorStatus', d.status)
                )
                WHERE d.desafio = 'todosantodia'
                  AND coalesce(d.body->'tsd_checkout_2027'->>'state', '') IN ('', 'refunded', 'failed', 'expired')
                RETURNING id_usuario", {
                    usr = usr,
                    product = {value = entries.recordCount ? entries.produto[1] : "todosantodia", cfsqltype = "cf_sql_varchar"},
                    receiptId = {value = receiptId, cfsqltype = "cf_sql_varchar"},
                    actor = userParam(arguments.actorId),
                    reason = {value = grantReason, cfsqltype = "cf_sql_varchar"}
                }, variables.dbOptions);
            if (!saved.recordCount) {
                throw(type = "TodoSantoDiaCourtesy.Validation", message = "O cadastro ou a inscrição mudou. Localize a conta novamente.");
            }
        }
        return {id = receiptId, existing = false};
    }

    private struct function userParam(required numeric value) {
        return {value = arguments.value, cfsqltype = "cf_sql_integer"};
    }
}
