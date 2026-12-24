<cfif getBaseTemplatePath() EQ getCurrentTemplatePath()><cfheader statuscode="404"/><cfabort/></cfif>
<cfscript>
// One import serves the athlete's activities. Only the Foco route also queues Foco points.
function userManagerStravaChallenges(required numeric userId) {
    return queryExecute("WITH calendar AS (
            SELECT CAST(now() AT TIME ZONE 'America/Sao_Paulo' AS date) AS today
        ), eligible AS (
            SELECT DISTINCT d.desafio, cal.today
            FROM public.desafios d
            JOIN public.tb_usuarios usr ON usr.id=d.id_usuario
            LEFT JOIN public.tb_usuarios_gestao g ON g.id_usuario=usr.id
            CROSS JOIN calendar cal
            CROSS JOIN LATERAL (SELECT d.body->'tsd_checkout_2027' AS receipt) tsd
            WHERE d.id_usuario=:userId AND d.status='C'
              AND (d.data_inscricao IS NULL OR CAST(d.data_inscricao AS date)<=cal.today)
              AND coalesce(g.ativo,true) AND NOT coalesce(g.excluido,false)
              AND usr.strava_expires_at IS NOT NULL
              AND (" & VARIABLES.businessStravaStatusSql & ")='ativo'
              AND d.desafio NOT IN ('desafiofoco','catarinensecorridaderua','catarinensetrailrun','circuitobrasilgigante')
              -- A future TSD enrollment can share a row with an earlier confirmed membership.
              AND CASE WHEN d.desafio='todosantodia' AND receipt->>'state' IN ('paid','courtesy')
                  THEN (to_char(cal.today,'YYYY-MM-DD')>=receipt->>'validFrom'
                        AND to_char(cal.today,'YYYY-MM-DD')<receipt->>'validUntil')
                    OR (to_char(cal.today,'YYYY-MM-DD')<receipt->>'validFrom'
                        AND coalesce(receipt->>'priorStatus'='C',
                            receipt->>'state'='paid' AND d.num_pedido IS DISTINCT FROM (receipt->>'providerOrder')))
                  ELSE true END
        )
        SELECT e.tag,coalesce(nullif(trim(e.titulo),''),e.tag) titulo
        FROM eligible d
        JOIN LATERAL (
            SELECT tag,titulo,ativo,flg_strava,data_inicio,data_fim FROM public.desafios_eventos
            WHERE tag=d.desafio ORDER BY id_desafio DESC LIMIT 1
        ) e ON true
        WHERE e.ativo AND e.flg_strava AND coalesce(e.data_inicio,d.today)<=d.today
          AND (e.data_fim IS NULL OR e.data_fim>=d.today)
        ORDER BY (e.tag='foco') DESC,e.tag",
        {userId={value=userId,cfsqltype="cf_sql_integer"}},{timeout=5});
}

function userManagerStravaFull(required string mode) {
    switch(mode) {
        case "recentes": return "";
        case "ano": return "true";
        case "historico": return "promax";
        default: throw(type="UserStrava.InvalidMode",message="Escolha uma opção de sincronização.");
    }
}

// Only accept the versioned summary. A diagnostic HTML row does not confirm a saved activity.
function userManagerStravaResponse(required numeric status,required string body) {
    var result={"level"="erro","activities"=0,"message"="Não foi possível confirmar a sincronização. Confira as atividades antes de tentar novamente."};
    if (status!=200 || !len(trim(body)) || len(body)>4096) return result;
    var data={};
    try {
        data=deserializeJSON(body);
        if (!isStruct(data) || !structKeyExists(data,"truncated") || !isInstanceOf(data.truncated,"java.lang.Boolean")) return result;
        for (var field in ["version","pages","activities","saved","preserved","queued","errors"]) {
            if (!structKeyExists(data,field) || !isInstanceOf(data[field],"java.lang.Number")
                || data[field]<0 || data[field]>10000 || data[field]!=fix(data[field])) return result;
        }
    } catch(any invalidSummary) {
        return result;
    }
    var confirmed=data.saved+data.preserved;
    if (data.version!=1 || data.pages>20 || data.activities>data.pages*200
        || confirmed>data.activities || data.queued>confirmed) return result;

    result.activities=data.activities;
    result.summary={paginas=data.pages,gravadas=data.saved,preservadas=data.preserved,
        pontos_enfileirados=data.queued,erros=data.errors,limite_atingido=data.truncated};
    if (!data.pages || data.errors || confirmed!=data.activities) {
        result.message="Sincronização incompleta. Confira as atividades antes de tentar novamente.";
    } else if (data.truncated) {
        result.level="aviso";
        result.message="Sincronização parcial. A consulta atingiu o limite de 20 páginas.";
    } else if (!data.activities) {
        result.level="aviso";
        result.message="Nenhuma atividade encontrada no período consultado.";
    } else {
        result.level="sucesso";
        result.message="Sincronização concluída.";
    }
    if (data.activities) {
        result.message &= data.activities==1 ? " 1 atividade encontrada." : " " & data.activities & " atividades encontradas.";
        result.message &= data.saved==1 ? " 1 gravada" : " " & data.saved & " gravadas";
        result.message &= data.preserved==1 ? " e 1 preservada." : " e " & data.preserved & " preservadas.";
    }
    if (data.queued) {
        result.message &= data.queued==1 ? " 1 novo ponto da Foco entrou na fila de envio."
            : " " & data.queued & " novos pontos da Foco entraram na fila de envio.";
    }
    return result;
}

function userManagerStravaImport(required numeric userId,required string challenge,required string full) {
    var token=trim(APPLICATION.eventoApiToken ?: "");
    if (!len(token)) return {"level"="erro","activities"=0,"message"="A integração com o Road Runners não está configurada."};
    var reply={};
    try {
        cfhttp(method="GET",url="https://roadrunners.run/api/strava/atualizar/",result="local.reply",
               redirect=false,throwOnError=false,timeout=185,charset="utf-8") {
            cfhttpparam(type="url",name="desafio",value=challenge);
            cfhttpparam(type="url",name="id_usuario",value=userId);
            cfhttpparam(type="url",name="token",value=token);
            cfhttpparam(type="url",name="debug",value="false");
            cfhttpparam(type="url",name="resumo",value="1");
            if (len(full)) cfhttpparam(type="url",name="full",value=full);
        }
        return userManagerStravaResponse(val(reply.statusCode),reply.fileContent);
    } catch(any unavailable) {
        return userManagerStravaResponse(0,"");
    }
}

function userManagerStravaSync(required numeric userId,required string mode) {
    var full=userManagerStravaFull(mode);
    var result={};
    // Same advisory key used by the batch and unlink. The portal must be free to update the user row.
    transaction {
        var guard=queryExecute("SELECT pg_try_advisory_xact_lock(CAST(941100000 AS bigint)+:id) acquired",
            {id={value=userId,cfsqltype="cf_sql_integer"}});
        if (!userManagerBoolean(guard.acquired[1]))
            return {"level"="aviso","message"="Já existe uma atualização em andamento para esta conta. Aguarde e tente novamente."};
        var challenges=userManagerStravaChallenges(userId);
        if (!challenges.recordCount)
            return {"level"="erro","message"="Esta conta não tem uma conexão válida e uma inscrição confirmada em desafio ativo do Strava."};
        result=userManagerStravaImport(userId,challenges.tag[1],full);
        var audit={modo=mode,desafios=valueList(challenges.tag),resultado=result.level,atividades_retornadas=result.activities};
        if (structKeyExists(result,"summary")) {
            structAppend(audit,result.summary);
            structDelete(result,"summary");
        }
        userManagerAudit("sincronizacao_strava",userId,0,{},audit);
    }
    return result;
}
</cfscript>
