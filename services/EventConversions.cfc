component output="false" {
    variables.options={datasource="runner_dba",timeout=8};

    public any function init(string datasource="runner_dba") {
        variables.options.datasource=arguments.datasource;
        return this;
    }

    private struct function param(required any value, string type="varchar") {
        return {value=arguments.value,cfsqltype="cf_sql_" & arguments.type};
    }

    public boolean function validExternalId(required any value) {
        return isSimpleValue(arguments.value) && reFind("^[1-9][0-9]{0,19}$", toString(arguments.value)) > 0;
    }

    public struct function parseOrder(required struct payload) {
        var orderId=payload.id_pedido ?: "";
        var eventData=payload.evento ?: {};
        if (!isStruct(eventData) || !validExternalId(eventData.id_evento ?: "") || !validExternalId(orderId)) return {};

        var rawStatus=payload.status ?: "";
        if (!isSimpleValue(rawStatus)) return {};
        var statusMap={pago="paid",cortesia="courtesy",cancelado="cancelled",pendente="pending"};
        var status=statusMap[lCase(trim(rawStatus))] ?: "";
        if (!len(status)) return {};

        var amount=0;
        if (status=="paid") {
            var rawAmount=payload.valor ?: "";
            if (!isSimpleValue(rawAmount)) return {};
            if (isInstanceOf(rawAmount, "java.lang.Number")) {
                // JSON numbers are BRL. The documented string format is pt-BR.
                if (!reFind("^[0-9]{1,10}(\.[0-9]{1,2})?$", toString(rawAmount))) return {};
                amount=round(rawAmount * 100);
            } else {
                if (!reFind("^(?:[0-9]{1,10}|[0-9]{1,3}(\.[0-9]{3}){1,3}),[0-9]{2}$", trim(rawAmount))) return {};
                amount=val(reReplace(rawAmount, "[.,]", "", "all"));
            }
            if (!amount) status="courtesy";
        }

        var participants=payload.participantes ?: [];
        return {
            orderId=toString(orderId),
            externalEvent=toString(eventData.id_evento),
            status=status,
            amount=amount,
            participants=isArray(participants) ? arrayLen(participants) : 0
        };
    }

    public query function accountsForEvent(required numeric eventId, numeric accountId=0) {
        return queryExecute("
            SELECT DISTINCT account.id_conta, account.nome_conta
            FROM tb_conta_eventos binding
            JOIN tb_contas account ON account.id_conta=binding.id_conta
            JOIN tb_evento_corridas event_row ON event_row.id_evento=binding.id_evento
            WHERE binding.id_evento=:event AND binding.status='ATIVO'
              AND account.status='ATIVA' AND event_row.ativo=true
              AND (:account=0 OR binding.id_conta=:account)
            ORDER BY account.id_conta LIMIT 2",
            {event=param(eventId,"integer"),account=param(accountId,"bigint")},variables.options);
    }

    public query function configuration(required numeric accountId,required numeric eventId,required boolean showUrl) {
        return queryExecute("
            SELECT link.external_event_id, link.enabled, link.created_at, link.last_delivery_at,
                   connection.verified_at,
                   coalesce(connection.test_until>now() AND (
                       connection.verified_at IS NULL OR connection.verified_at<connection.test_until-interval '20 minutes'
                   ),false) AS testing,
                   coalesce(connection.validation_key IS NOT NULL,false) AS has_validation_key,
                   CASE WHEN :show_url THEN connection.webhook_token ELSE '' END AS webhook_token
            FROM tb_event_conversion_events link
            JOIN tb_event_conversion_connections connection USING (account_id)
            WHERE link.account_id=:account AND link.event_id=:event",
            {account=param(accountId,"bigint"),event=param(eventId,"integer"),show_url=param(showUrl,"bit")},variables.options);
    }

    public void function configure(required numeric accountId,required numeric eventId, required string action, required string externalId,required string key) {
        var params={account=param(accountId,"bigint"),event=param(eventId,"integer")};
        transaction {
            var eligible=queryExecute("
                SELECT link.id_evento
                FROM tb_conta_eventos link
                JOIN tb_contas account ON account.id_conta=link.id_conta
                JOIN tb_evento_corridas event_row ON event_row.id_evento=link.id_evento
                WHERE link.id_conta=:account AND link.id_evento=:event
                  AND link.status='ATIVO' AND account.status='ATIVA' AND event_row.ativo=true
                FOR SHARE OF link, account, event_row",params,variables.options);
            if (!eligible.recordCount) throw(type="EventConversions.Validation",message="O evento não está disponível nesta conta.");

            if (action=="generate" || action=="edit") {
                if (!validExternalId(externalId)) throw(type="EventConversions.Validation",message="Informe o código numérico do evento na Ticket Sports.");
                queryExecute("
                    INSERT INTO tb_event_conversion_connections(account_id,webhook_token)
                    VALUES (:account,:token) ON CONFLICT (account_id) DO NOTHING",
                    {account=params.account,token=param(lCase(binaryEncode(binaryDecode(generateSecretKey("AES",256),"base64"),"hex")))},variables.options);

                // Serialize edits for the same account before checking duplicate bindings.
                queryExecute("SELECT account_id FROM tb_event_conversion_connections WHERE account_id=:account FOR UPDATE",
                    {account=params.account},variables.options);
                var other=queryExecute("
                    SELECT event_id FROM tb_event_conversion_events
                    WHERE account_id=:account AND external_event_id=:external AND event_id<>:event",
                    {account=params.account,event=params.event,external=param(externalId)},variables.options);
                if (other.recordCount) throw(type="EventConversions.Validation",message="Esse código da Ticket Sports já está vinculado a outra edição nesta conta.");

                var binding={account=params.account,event=params.event,external=param(externalId)};
                if (action=="generate") {
                    queryExecute("
                        INSERT INTO tb_event_conversion_events(account_id,event_id,external_event_id)
                        VALUES (:account,:event,:external) ON CONFLICT (account_id,event_id) DO NOTHING",
                        binding,variables.options);
                } else {
                    var changed=queryExecute("
                        UPDATE tb_event_conversion_events SET external_event_id=:external
                        WHERE account_id=:account AND event_id=:event AND last_delivery_at IS NULL
                        RETURNING event_id",binding,variables.options);
                    if (!changed.recordCount) throw(type="EventConversions.Validation",message="O código não pode ser alterado após o recebimento de pedidos.");
                }
                return;
            }

            if (action=="test") {
                // A shared connection can be tested again without dropping deliveries for other events.
                if (len(key) && !reFind("^[!-~]{1,200}$",key)) throw(type="EventConversions.Validation",message="Confira a chave de validação gerada pela Ticket Sports.");
                var configured=queryExecute("
                    UPDATE tb_event_conversion_connections
                    SET validation_key=coalesce(nullif(:key,''),validation_key), test_until=now()+interval '20 minutes'
                    WHERE account_id=:account AND (validation_key IS NOT NULL OR length(:key)>0)
                      AND EXISTS (SELECT 1 FROM tb_event_conversion_events WHERE account_id=:account AND event_id=:event)
                    RETURNING account_id",
                    {account=params.account,event=params.event,key=param(key)},variables.options);
                if (!configured.recordCount) throw(type="EventConversions.Validation",message="Gere o pixel e informe a chave de validação da Ticket Sports.");
                return;
            }

            if (listFind("pause,resume",action)) {
                params.enabled=param(action=="resume","bit");
                queryExecute("UPDATE tb_event_conversion_events SET enabled=:enabled WHERE account_id=:account AND event_id=:event",params,variables.options);
                return;
            }
            throw(type="EventConversions.Validation",message="Ação indisponível.");
        }
    }

    public query function connection(required string token) {
        return queryExecute("
            SELECT connection.account_id, connection.verified_at IS NOT NULL AS verified
            FROM tb_event_conversion_connections connection
            JOIN tb_contas account ON account.id_conta=connection.account_id
            WHERE connection.webhook_token=:token AND account.status='ATIVA'",
            {token=param(token)},variables.options);
    }

    public string function verifyConnection(required string token) {
        var verified=queryExecute("
            UPDATE tb_event_conversion_connections connection
            SET verified_at=now()
            FROM tb_contas account
            WHERE connection.webhook_token=:token AND account.id_conta=connection.account_id
              AND account.status='ATIVA' AND connection.test_until>now() AND connection.validation_key IS NOT NULL
            RETURNING connection.validation_key",
            {token=param(token)},variables.options);
        return verified.recordCount ? verified.validation_key[1] : "";
    }

    public void function recordOrder(required string token,required struct order) {
        var params={token=param(token),external=param(order.externalEvent)};
        transaction {
            var target=queryExecute("
                SELECT link.account_id, link.event_id
                FROM tb_event_conversion_events link
                JOIN tb_event_conversion_connections connection USING (account_id)
                JOIN tb_contas account ON account.id_conta=link.account_id AND account.status='ATIVA'
                JOIN tb_conta_eventos ownership ON ownership.id_conta=link.account_id AND ownership.id_evento=link.event_id
                JOIN tb_evento_corridas event_row ON event_row.id_evento=link.event_id AND event_row.ativo=true
                WHERE connection.webhook_token=:token AND connection.verified_at IS NOT NULL
                  AND link.external_event_id=:external AND link.enabled AND ownership.status='ATIVO'
                FOR UPDATE OF link FOR SHARE OF connection, account, ownership, event_row",
                params,variables.options);
            if (!target.recordCount) return;

            var scope={account=param(target.account_id[1],"bigint"),event=param(target.event_id[1],"integer")};
            queryExecute("UPDATE tb_event_conversion_events SET last_delivery_at=now() WHERE account_id=:account AND event_id=:event",scope,variables.options);
            if (order.status=="pending") return;

            scope.order_id=param(order.orderId);
            scope.status=param(order.status);
            scope.amount=param(order.amount,"bigint");
            scope.participants=param(order.participants,"integer");
            queryExecute("
                INSERT INTO tb_event_conversion_orders(account_id,event_id,order_id,status,amount_minor,participants)
                VALUES (:account,:event,:order_id,:status,:amount,:participants)
                ON CONFLICT (account_id,event_id,order_id) DO UPDATE
                SET status=excluded.status, amount_minor=excluded.amount_minor,
                    participants=excluded.participants, recorded_at=now()
                WHERE (tb_event_conversion_orders.status IN ('paid','courtesy') AND excluded.status='cancelled')
                   OR (tb_event_conversion_orders.status='courtesy' AND excluded.status='paid')",
                scope,variables.options);
        }
    }

    public query function results(required numeric accountId, required numeric eventId, required numeric days) {
        return queryExecute("
            SELECT count(*) FILTER (WHERE status='paid') AS paid,
                   coalesce(sum(participants) FILTER (WHERE status='paid'),0) AS paid_participants,
                   coalesce(sum(amount_minor) FILTER (WHERE status='paid'),0) AS paid_amount,
                   count(*) FILTER (WHERE status='courtesy') AS courtesy,
                   count(*) FILTER (WHERE status='cancelled') AS cancelled
            FROM tb_event_conversion_orders
            WHERE account_id=:account AND event_id=:event
              AND (:days=0 OR recorded_at>=now()-(:days * interval '1 day'))",
            {account=param(accountId,"bigint"),event=param(eventId,"integer"),days=param(days,"integer")},variables.options);
    }
}
