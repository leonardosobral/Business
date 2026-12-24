<cfif getBaseTemplatePath() EQ getCurrentTemplatePath()><cfheader statuscode="404"/><cfabort/></cfif>
<cfinclude template="../../../includes/backend/cron_jobs_service.cfm"/>
<cfscript>
function sqJob() {
    var jobs=queryExecute("SELECT ativo,request_body,
            to_char((next_run_at AT TIME ZONE 'UTC') AT TIME ZONE 'America/Sao_Paulo','DD/MM HH24:MI') AS next_label
        FROM public.tb_cron_jobs WHERE id_cron_job=6 AND ambiente='prod'
          AND endpoint_url='https://roadrunners.run/api/integrations/strava/batch-refresh.cfm'
          AND auth_mode='hmac_sha256' AND secret_ref='road_runners_handoff'",{},{timeout=5});
    if (!jobs.recordCount) throw(type="StravaQueue.Configuration",message="Job de sincronização indisponível.");
    var config=deserializeJSON(jobs.request_body[1]);
    if (!isStruct(config)) throw(type="StravaQueue.Configuration",message="Configuração indisponível.");
    return {active=jobs.ativo[1] AND !(config.dryRun ?: false), nextLabel=jobs.next_label[1] ?: "",
        challenges=isArray(config.desafios ?: "") AND arrayLen(config.desafios) ? config.desafios : ["todosantodia","foco","desafiofoco"],
        days=isNumeric(config.lookbackDays ?: "") ? min(7,max(1,int(config.lookbackDays))) : 2};
}

// Use only the versioned queue endpoint. The scheduler's URL and credentials never reach the browser.
function sqRequest(required struct job,numeric userId=0,numeric athleteId=0) {
    var retry=arguments.userId GT 0;
    var payload={"operation"=retry ? "retry" : "queue","dryRun"=!retry,
                 "desafios"=arguments.job.challenges,"lookbackDays"=arguments.job.days};
    if (retry) {
        payload["userId"]=arguments.userId;
        payload["athleteId"]=arguments.athleteId;
    }
    var body=serializeJSON(payload);
    var secret=cronJobsGetSecret("road_runners_handoff");
    if (!len(secret)) throw(type="StravaQueue.Configuration",message="Integração indisponível.");
    var stamp=dateTimeFormat(now(),"yyyy-mm-dd HH:nn:ss");
    var signature=lCase(hmac(stamp & "." & body,secret,"HmacSHA256"));
    var reply={};
    cfhttp(method="POST",url="https://roadrunners.run/api/integrations/strava/queue.cfm",
           result="local.reply",redirect=false,throwOnError=false,timeout=(retry ? 118 : 25),charset="utf-8") {
        cfhttpparam(type="header",name="Content-Type",value="application/json; charset=utf-8");
        cfhttpparam(type="header",name="X-RR-Handoff-Timestamp",value=stamp);
        cfhttpparam(type="header",name="X-RR-Handoff-Signature",value=signature);
        cfhttpparam(type="body",value=body);
    }
    if (!listFind("200,207,502",val(reply.statusCode ?: "")) OR !isJSON(reply.fileContent ?: ""))
        throw(type="StravaQueue.Remote",message="Resposta indisponível.");
    var data=deserializeJSON(reply.fileContent);
    if (!isStruct(data) OR (data.version ?: "") NEQ "strava-queue-v1")
        throw(type="StravaQueue.Remote",message="Versão da fila indisponível.");
    return data;
}

function sqHistory() {
    // History is stored in UTC. Extract only operational fields, even if the preview was truncated.
    var runs=queryExecute("SELECT status,coalesce(http_status,'') AS http,coalesce(duration_ms,0) AS ms,
            to_char((started_at AT TIME ZONE 'UTC') AT TIME ZONE 'America/Sao_Paulo','DD/MM HH24:MI:SS') AS start_label,
            to_char((finished_at AT TIME ZONE 'UTC') AT TIME ZONE 'America/Sao_Paulo','DD/MM HH24:MI:SS') AS end_label,
            coalesce(extract(epoch FROM ((now() AT TIME ZONE 'UTC') - finished_at))::integer,0) AS age,
            coalesce(substring(response_preview FROM '(?i)([0-9]+ de [0-9]+) atleta'),'') AS processed,
            coalesce(substring(response_preview FROM '(?i)Saldo Strava 15min ([0-9]+), dia '),'') AS short_left,
            coalesce(substring(response_preview FROM '(?i)Saldo Strava 15min [0-9]+, dia ([0-9]+)'),'') AS day_left,
            coalesce(response_preview ILIKE '%Lote limitado pela cota%',false) AS limited,
            coalesce(response_preview ILIKE '%Lote limitado pelo tempo%',false) AS time_limited
        FROM public.tb_cron_job_runs WHERE id_cron_job=6 ORDER BY started_at DESC LIMIT 12",{},{timeout=6});
    var output=[];
    for (var row in runs) {
        arrayAppend(output,{"at"=row.start_label,"finished"=row.end_label ?: "","age"=val(row.age),
            "status"=row.status,"http"=left(row.http,3),"duration"=val(row.ms),"processed"=row.processed,
            "window"=len(row.short_left) ? val(row.short_left) : -1,
            "daily"=len(row.day_left) ? val(row.day_left) : -1,"limited"=row.limited,
            "timeLimited"=row.time_limited});
    }
    return output;
}

function sqSnapshot(required struct job) {
    var remote=sqRequest(arguments.job);
    if (!(remote.success ?: false) OR !isArray(remote.rows ?: ""))
        throw(type="StravaQueue.Remote",message="Fila indisponível.");
    var rows=[];
    for (var item in remote.rows) {
        arrayAppend(rows,{"user"=val(item.userId),"athlete"=val(item.athleteId),"name"=left(item.name,160),
            "tsd"=item.tsd,"foco"=item.foco,"legacy"=item.legacy,"go"=item.gorunners,
            "pending"=val(item.pending),"wait"=max(0,val(item.waitSeconds)),
            "oldest"=item.oldest,"streams"=item.streamsOnly});
    }
    return {"ok"=true,"rows"=rows,"runs"=sqHistory(),"active"=arguments.job.active,
            "next"=arguments.job.nextLabel,"days"=arguments.job.days,
            "updated"=dateTimeFormat(now(),"HH:nn:ss")};
}

function sqAudit(required numeric actor,required numeric userId,required numeric athleteId,
                 required string reference,required string outcome) {
    var context=serializeJSON({referencia=arguments.reference,resultado=arguments.outcome});
    var result=queryExecute("INSERT INTO public.tb_usuarios_gestao_auditoria
            (id_usuario_alvo,id_usuario_autor,acao,dados_novos)
        SELECT usr.id,admin.id,'fila_strava_reprocessar',cast(:context AS jsonb)
        FROM public.tb_usuarios usr
        JOIN public.tb_usuarios admin ON admin.id=:actor AND admin.is_admin IS TRUE
        LEFT JOIN public.tb_usuarios_gestao g ON g.id_usuario=usr.id
        WHERE usr.id=:target AND usr.strava_id=:athlete AND coalesce(g.ativo,true) AND NOT coalesce(g.excluido,false)
        RETURNING id_auditoria",
        {actor={value=arguments.actor,cfsqltype="cf_sql_integer"},target={value=arguments.userId,cfsqltype="cf_sql_integer"},
         athlete={value=arguments.athleteId,cfsqltype="cf_sql_bigint"},context={value=context,cfsqltype="cf_sql_varchar"}},{timeout=5});
    return result.recordCount EQ 1;
}

function sqRetryResult(required struct remote) {
    var outcome="falha";
    if ((arguments.remote.status ?: "") EQ "skipped") outcome="ocupado";
    else if (arguments.remote.strava_read_rate_limited ?: false) outcome="cota";
    else if (arguments.remote.time_limited ?: false) outcome="parcial";
    else if (val(arguments.remote.reconnect_required ?: 0)) outcome="reconectar";
    else if ((arguments.remote.success ?: false) AND (arguments.remote.status ?: "") EQ "ok") {
        if (val(arguments.remote.candidates) EQ 0) outcome="ausente";
        else if (val(arguments.remote.streams_retried ?: 0) OR (val(arguments.remote.processed) AND val(arguments.remote.skipped ?: 0))) outcome="parcial";
        else if (val(arguments.remote.candidates) EQ 1 AND val(arguments.remote.processed) EQ 1) outcome="processado";
        else if (val(arguments.remote.skipped ?: 0)) outcome="ocupado";
    }
    return outcome;
}

function sqRetry(required struct job,required numeric actor,required numeric userId,required numeric athleteId) {
    if (!arguments.job.active) return "pausado";
    var reference=createUUID();
    if (!sqAudit(arguments.actor,arguments.userId,arguments.athleteId,reference,"solicitado")) return "invalido";
    var outcome="incerto";
    try {
        outcome=sqRetryResult(sqRequest(arguments.job,arguments.userId,arguments.athleteId));
    } catch(any unavailable) {
        outcome="incerto";
    }
    if (!sqAudit(arguments.actor,arguments.userId,arguments.athleteId,reference,outcome)) return "incerto";
    return outcome;
}
</cfscript>
