<cfprocessingdirective pageencoding="utf-8">
<cfsetting showdebugoutput="false" requesttimeout="120">
<cfscript>
function todosantodiaResponse(required numeric code, required struct payload) {
    cfheader(statuscode=arguments.code);
    cfheader(name="Cache-Control",value="no-store");
    cfheader(name="X-Content-Type-Options",value="nosniff");
    cfcontent(type="application/json; charset=utf-8",reset=true);
    writeOutput(serializeJSON(arguments.payload));
    abort;
}
if (CGI.request_method NEQ "POST") {
    cfheader(name="Allow",value="POST");
    todosantodiaResponse(405,{success=false,status="method_not_allowed"});
}
requestData=getHTTPRequestData();
secret="";
if (structKeyExists(APPLICATION,"cronJobs") AND isStruct(APPLICATION.cronJobs)
    AND structKeyExists(APPLICATION.cronJobs,"secrets") AND isStruct(APPLICATION.cronJobs.secrets)
    AND structKeyExists(APPLICATION.cronJobs.secrets,"business_internal")) {
    secret=trim(APPLICATION.cronJobs.secrets.business_internal & "");
}
if (!len(secret)) todosantodiaResponse(503,{success=false,status="not_configured"});
if (!structKeyExists(requestData.headers,"Authorization")
    OR hash(trim(requestData.headers.Authorization & ""),"SHA-256") NEQ hash("Bearer " & secret,"SHA-256")) {
    todosantodiaResponse(401,{success=false,status="unauthorized"});
}
body=trim(toString(requestData.content));
if (len(body) GT 1024 OR (len(body) AND !isJSON(body))) {
    todosantodiaResponse(400,{success=false,status="invalid_request"});
}
input=len(body) ? deserializeJSON(body) : {};
if (!isStruct(input)) todosantodiaResponse(400,{success=false,status="invalid_request"});
for (key in input) {
    if (compareNoCase(key,"dryRun") NEQ 0) todosantodiaResponse(400,{success=false,status="invalid_request"});
}
if (structKeyExists(input,"dryRun") AND !listFind("true,false",serializeJSON(input.dryRun))) {
    todosantodiaResponse(400,{success=false,status="invalid_request"});
}
dryRun=structKeyExists(input,"dryRun") AND input.dryRun;
started=getTickCount();
locked=false;
try {
    if (dryRun) {
        ready=queryExecute("SELECT EXISTS (SELECT 1 FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace WHERE n.nspname='public' AND p.proname='atualiza_todosantodia' AND p.pronargs=0 AND p.prokind='p' AND has_function_privilege(current_user,p.oid,'EXECUTE')) AS ready",{},{datasource="runner_dba",timeout=5});
        procedureReady=ready.ready[1] ? true : false;
        result={success=procedureReady,status=procedureReady ? "dry_run" : "procedure_unavailable",executed=false};
    } else {
        transaction {
            // Settings and lock expire with this transaction, including on timeout/rollback.
            queryExecute("SET LOCAL statement_timeout='90s'",{},{datasource="runner_dba"});
            queryExecute("SET LOCAL lock_timeout='2s'",{},{datasource="runner_dba"});
            queryExecute("SET LOCAL TIME ZONE 'America/Sao_Paulo'",{},{datasource="runner_dba"});
            queryExecute("SET LOCAL search_path=public,pg_temp",{},{datasource="runner_dba"});
            executionLock=queryExecute("SELECT pg_try_advisory_xact_lock(941001002::bigint) AS locked",{},{datasource="runner_dba"});
            locked=executionLock.locked[1] ? true : false;
            if (locked) queryExecute("CALL public.atualiza_todosantodia()",{},{datasource="runner_dba",timeout=90});
        }
        result={success=locked,status=locked ? "ok" : "already_running",executed=locked};
    }
} catch (any failed) {
    writeLog(file="todosantodia-cron",type="error",text="atualiza_todosantodia failed type=" & left(reReplace(failed.type,"[^a-zA-Z0-9_.-]","","all"),100));
    todosantodiaResponse(500,{success=false,status="execution_error",executed=false,message="A atualização não foi concluída. A transação foi revertida."});
}
result.duration_ms=getTickCount()-started;
todosantodiaResponse(result.success ? 200 : (dryRun ? 503 : 409),result);
</cfscript>
