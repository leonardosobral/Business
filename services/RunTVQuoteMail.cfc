component output=false {
    variables.db = {datasource="runner_dba",timeout=5};

    private string function keyForBrevo() {
        var env = createObject("java","java.lang.System").getenv();
        if (env.containsKey("RR_BREVO_TRANSACTIONAL_API_KEY")) return trim(env.get("RR_BREVO_TRANSACTIONAL_API_KEY"));
        var cfg = deserializeJSON(fileRead("/etc/runnerhub/brevo-transactional.json","utf-8"));
        if (!len(trim(cfg.apiKey))) throw(type="RunTVMail.Configuration");
        return trim(cfg.apiKey);
    }

    private array function records(required string apiKey, required string value, boolean lookup=false, string dayUTC="") {
        // Evitar rajadas inclusive quando as respostas do provedor forem imediatas.
        var elapsed=getTickCount()-(variables.lastCall ?: 0);
        if (elapsed>=0 && elapsed<650) sleep(650-elapsed);
        variables.lastCall=getTickCount();
        var response = {};
        var endpoint = lookup ? "emails" : "statistics/events";
        var filter = lookup ? "email" : "messageId";
        var field = lookup ? "transactionalEmails" : "events";
        cfhttp(method="GET",url="https://api.brevo.com/v3/smtp/" & endpoint,result="local.response",
               throwOnError=false,redirect=false,timeout=5,charset="utf-8") {
            cfhttpparam(type="header",name="api-key",value=apiKey);
            cfhttpparam(type="header",name="accept",value="application/json");
            cfhttpparam(type="url",name=filter,value=value);
            cfhttpparam(type="url",name="limit",value=lookup ? "100" : "500");
            if (lookup) {
                cfhttpparam(type="url",name="startDate",value=dayUTC);
                cfhttpparam(type="url",name="endDate",value=dayUTC);
            } else {
                cfhttpparam(type="url",name="sort",value="asc");
            }
        }
        if (val(response.statusCode)==429) throw(type="RunTVMail.RateLimit");
        if (val(response.statusCode)!=200) throw(type="RunTVMail.Provider");
        var data = deserializeJSON(response.fileContent);
        if (!isStruct(data) || !structKeyExists(data,field) || !isArray(data[field])) throw(type="RunTVMail.Response");
        // Não reconstruir o ID se o resultado puder ter outras páginas.
        if (lookup && (arrayLen(data[field])>=100 || (structKeyExists(data,"count") && data.count>arrayLen(data[field])))) return [];
        return data[field];
    }

    private numeric function secondsUtc(required string stamp) {
        var normalized = reReplace(trim(stamp),"([+-][0-9]{2})([0-9]{2})$","\1:\2");
        return createObject("java","java.time.OffsetDateTime").parse(normalized).toEpochSecond();
    }

    // Somente se o envio não retornou ID. Exige uma única combinação de destinatário,
    // assunto, horário e pedido. Não vincular e-mails só pelo endereço.
    private struct function recover(required struct row,required array messages) {
        var result = {id="",stamp=0};
        for (var mail in messages) {
            if (compareNoCase(trim(mail.email),row.recipient) || compare(mail.subject,row.subject)) continue;
            var epoch = secondsUtc(mail.date);
            if (epoch<row.created_epoch-2 || epoch>row.created_epoch+60 || !len(trim(mail.messageId))) continue;
            if (len(result.id)) return {id="",stamp=0};
            result = {id=mail.messageId,stamp=epoch};
        }
        return result;
    }

    public struct function classify(required array events,required string messageId,required string recipient) {
        var result = {sent=0,delivery="",stamp=0};
        var kinds = {
            deferred="adiada",softbounce="adiada",softbounces="adiada",
            hardbounce="devolvida",hardbounces="devolvida",blocked="bloqueada",
            invalid="invalida",invalidemail="invalida",error="falha",delivered="entregue"
        };
        for (var evt in events) {
            if (compare(evt.messageId,messageId) || compareNoCase(trim(evt.email),recipient)) continue;
            var kind = lcase(reReplace(evt.event,"[^a-zA-Z]","","all"));
            if (listFind("sent,request,requests",kind)) {
                var sent = secondsUtc(evt.date);
                if (result.sent==0 || sent<result.sent) result.sent=sent;
            } else if (structKeyExists(kinds,kind)) {
                var atTime = secondsUtc(evt.date);
                var state = kinds[kind];
                if (result.delivery=="entregue" || (state=="adiada" && len(result.delivery) && result.delivery!="adiada")) continue;
                if (state=="entregue" || atTime>=result.stamp || (result.delivery=="adiada" && state!="adiada")) {
                    result.delivery=state;
                    result.stamp=atTime;
                }
            }
        }
        return result;
    }

    private string function latestEvents() {
        return "
            registros AS MATERIALIZED (
                SELECT id_log,cast(log_item_id AS jsonb) AS doc
                FROM public.tb_log
                WHERE log_item='runtv_orcamento_email' AND site='RunTV' AND log_user='RunTV'
                  AND pg_input_is_valid(log_item_id,'jsonb')
            ), ultimo AS (
                SELECT DISTINCT ON (doc->>'id_lead',doc->>'destino')
                       id_log,cast(doc->>'id_lead' AS integer) AS id_lead,doc->>'destino' AS destino,doc
                FROM registros ORDER BY doc->>'id_lead',doc->>'destino',id_log DESC
            )
        ";
    }

    private query function candidates(required boolean historical) {
        // As execuções agendadas consultam apenas a fila. A recuperação histórica é explícita.
        var pageOrder = historical ? "id_lead DESC,destino" : "due,id_lead,destino";
        var source = "
            FROM ultimo m
            INNER JOIN public.tb_leads l ON l.id_lead=m.id_lead
            CROSS JOIN LATERAL (SELECT m.destino, false AS wrapped) d
            WHERE cast(m.doc->>'proxima_consulta' AS bigint)<=extract(epoch FROM now())
        ";
        // A fila encolhe quando encontramos um recibo. Continuar pela chave do último
        // destinatário examinado evita saltos e permite rever os inconclusivos no ciclo seguinte.
        if (historical) source = "
            FROM public.tb_leads l
            LEFT JOIN (
                SELECT cast(log_item_id AS jsonb) AS pos
                FROM public.tb_log
                WHERE log_item='runtv_orcamento_cursor' AND site='RunTV' AND log_user='RunTV'
                  AND pg_input_is_valid(log_item_id,'jsonb')
                ORDER BY id_log DESC LIMIT 1
            ) c ON true
            CROSS JOIN LATERAL (
                SELECT v.destino, coalesce(
                    l.id_lead > cast(c.pos->>'id_lead' AS integer)
                    OR (l.id_lead = cast(c.pos->>'id_lead' AS integer) AND v.destino <= c.pos->>'destino'),
                    false) AS wrapped
                FROM (VALUES ('comercial'),('organizador')) v(destino)
            ) d
            LEFT JOIN ultimo m ON m.id_lead=l.id_lead AND m.destino=d.destino
            WHERE m.id_lead IS NULL AND l.data_inclusao BETWEEN localtimestamp-interval '29 days' AND localtimestamp-interval '2 minutes'
            AND (replace(l.body,chr(13),'') LIKE 'Produto: RunTV'||chr(10)||'Origem: /runtv/'||chr(10)||'%'
                OR replace(l.body,chr(13),'') LIKE 'Produto: Pacote RunTV'||chr(10)||'Origem: /runtv/pacote/'||chr(10)||'%'
                OR replace(l.body,chr(13),'') LIKE 'Orçamento detalhado do pacote de transmissão com o RunTV, o Canal Corrida no Ar e a Produção de Vídeo.'
                    ||chr(10)||'Evento: %')
        ";
        return queryExecute("
            WITH " & latestEvents() & ", lote AS (
                SELECT l.id_lead, d.destino, d.wrapped, l.empresa, l.email, l.data_inclusao,
                       CASE WHEN l.body LIKE 'Produto: Pacote RunTV%' THEN 'Pacote RunTV' ELSE 'RunTV' END AS produto,
                       coalesce(m.doc->>'message_id','') AS message_id, coalesce(m.id_log,0) AS id_log,
                       cast(m.doc->>'proxima_consulta' AS bigint) AS due
                " & source & "
                ORDER BY d.wrapped,due,l.id_lead DESC,d.destino LIMIT 20
            )
            SELECT lote.*, to_char(data_inclusao AT TIME ZONE 'America/Sao_Paulo' AT TIME ZONE 'UTC','YYYY-MM-DD') AS day_utc,
                   extract(epoch FROM data_inclusao AT TIME ZONE 'America/Sao_Paulo') AS created_epoch,
                   CASE WHEN destino='comercial' THEN 'contato@runnerhub.run' ELSE trim(email) END AS recipient,
                   left(produto || CASE WHEN destino='comercial' THEN ' | Pedido de orçamento para ' || empresa
                       ELSE ' | Recebemos seu pedido de orçamento' END,200) AS subject,
                   CASE WHEN message_id='' THEN EXISTS (
                       SELECT 1 FROM public.tb_leads other WHERE other.id_lead<>lote.id_lead
                       AND other.data_inclusao BETWEEN lote.data_inclusao-interval '62 seconds' AND lote.data_inclusao+interval '62 seconds'
                       AND (CASE WHEN lote.destino='comercial' THEN other.empresa=lote.empresa ELSE lower(other.email)=lower(lote.email) END)
                   ) ELSE false END AS ambiguous
            FROM lote
            WHERE NOT wrapped OR NOT EXISTS (SELECT 1 FROM lote WHERE NOT wrapped)
            ORDER BY " & pageOrder & "
        ",{},variables.db);
    }

    private void function saveCursor(required struct position) {
        // O painel e a fila de entrega leem apenas runtv_orcamento_email.
        queryExecute("
            /* begin-runtv-cursor */
            INSERT INTO public.tb_log (log_item,log_item_id,site,log_user)
            VALUES ('runtv_orcamento_cursor',cast(jsonb_build_object(
                'id_lead',cast(:id_lead AS integer),'destino',cast(:destino AS text)
            ) AS text),'RunTV','RunTV')
            /* end-runtv-cursor */
        ",{
            id_lead={value=position.id_lead,cfsqltype="cf_sql_integer"},
            destino={value=position.destino,cfsqltype="cf_sql_varchar"}
        },variables.db);
    }

    // Cada observação é acrescentada ao histórico. Uma leitura concorrente ou um
    // recibo mais novo impede a gravação de uma observação obsoleta.
    private void function save(required struct row, required struct match, required struct evidence) {
        queryExecute("
            /* begin-runtv-update */
            WITH " & latestEvents() & ", params AS (
                SELECT cast(:id AS integer) AS lead,cast(:destino AS text) AS recipient,
                       nullif(cast(:msg AS text),'') AS msg,
                       nullif(cast(:sent AS bigint),0) AS sent,
                       nullif(cast(:accepted AS bigint),0) AS accepted,
                       cast(:delivery AS text) AS delivery,
                       nullif(cast(:occurred AS bigint),0) AS occurred,
                       cast(:oldlog AS integer) AS previous,
                       floor(extract(epoch FROM now())) AS stamp
            ), state AS (
                SELECT p.*,u.doc,coalesce(cast(u.doc->>'tentativas' AS integer),0)+1 AS tries,
                       l.data_inclusao < localtimestamp-interval '7 days' AS expired
                FROM params p INNER JOIN public.tb_leads l ON l.id_lead=p.lead
                LEFT JOIN ultimo u ON u.id_lead=p.lead AND u.destino=p.recipient
                WHERE coalesce(u.id_log,0)=p.previous
                  AND (u.doc->>'message_id' IS NULL OR u.doc->>'message_id'=p.msg)
                  AND NOT EXISTS (SELECT 1 FROM ultimo other WHERE other.doc->>'message_id'=p.msg
                                  AND (other.id_lead<>p.lead OR other.destino<>p.recipient))
            )
            INSERT INTO public.tb_log (log_item,log_item_id,site,log_user)
            SELECT 'runtv_orcamento_email',cast(jsonb_build_object(
                'id_lead',lead,'destino',recipient,'message_id',msg,
                'envio',CASE WHEN msg IS NULL THEN 'incerto'
                        WHEN sent IS NOT NULL OR delivery='entregue' OR doc->>'envio'='enviado' THEN 'enviado'
                        ELSE 'aceito' END,
                'enviado_em',coalesce(sent,accepted,cast(doc->>'enviado_em' AS bigint)),
                'entrega',CASE WHEN expired AND delivery IN ('','adiada') THEN 'sem_confirmacao'
                               ELSE coalesce(nullif(delivery,''),doc->>'entrega','pendente') END,
                'entrega_em',coalesce(occurred,cast(doc->>'entrega_em' AS bigint)),
                'tentativas',tries,
                'proxima_consulta',CASE WHEN NOT expired AND delivery IN ('','adiada')
                    THEN stamp+CASE WHEN tries<=3 THEN 60 WHEN tries<=8 THEN 300
                                    WHEN tries<=16 THEN 900 WHEN tries<=24 THEN 3600 ELSE 21600 END END
            ) AS text),'RunTV','RunTV' FROM state
            /* end-runtv-update */
        ",{
            id={value=row.id_lead,cfsqltype="cf_sql_integer"},
            destino={value=row.destino,cfsqltype="cf_sql_varchar"},
            msg={value=match.id,cfsqltype="cf_sql_varchar"},
            sent={value=evidence.sent,cfsqltype="cf_sql_bigint"},
            accepted={value=match.stamp,cfsqltype="cf_sql_bigint"},
            delivery={value=evidence.delivery,cfsqltype="cf_sql_varchar"},
            occurred={value=evidence.stamp,cfsqltype="cf_sql_bigint"},
            oldlog={value=row.id_log,cfsqltype="cf_sql_integer"}
        },variables.db);
    }

    public struct function reconcile(boolean dryRun=false, boolean historical=false) {
        var started=getTickCount();
        var result={success=true,checked=0,matched=0,delivered=0,errors=0,dryRun=dryRun};
        var apiKey=keyForBrevo();
        var queue=candidates(historical);
        var historyCache={};
        var lastExamined={};
        for (var row in queue) {
            if (getTickCount()-started>33000 || result.matched>=4) break;
            result.checked++;
            try {
                var match={id=row.message_id,stamp=0};
                if (!len(match.id) && !row.ambiguous) {
                    var lookupKey=hash(row.day_utc & "|" & row.recipient,"SHA-256");
                    if (!structKeyExists(historyCache,lookupKey))
                        historyCache[lookupKey]=records(apiKey,row.recipient,true,row.day_utc);
                    match=recover(row,historyCache[lookupKey]);
                }
                var evidence={sent=0,delivery="",stamp=0};
                if (len(match.id)) {
                    result.matched++;
                    evidence=classify(records(apiKey,match.id),match.id,row.recipient);
                    if (evidence.delivery=="entregue") result.delivered++;
                }
                if (!dryRun && (len(match.id) || !historical)) save(row,match,evidence);
            } catch (any unavailable) {
                result.errors++;
                result.success=false;
                // Uma falha na leitura não comprova falha no envio.
                if (unavailable.type=="RunTVMail.RateLimit") break;
            }
            if (historical && !dryRun) lastExamined={id_lead=row.id_lead,destino=row.destino};
            if (result.errors>=3) break;
        }
        if (!structIsEmpty(lastExamined)) saveCursor(lastExamined);
        return result;
    }
}
