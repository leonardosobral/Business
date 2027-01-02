<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false" requesttimeout="105"/>
<cfinclude template="../../../includes/backend/cron_jobs_service.cfm"/>
<cfscript>
function raceTagCronResponse(required numeric code, required struct payload) {
    cfheader(statuscode=arguments.code);
    cfheader(name="Cache-Control",value="no-store");
    cfheader(name="X-Content-Type-Options",value="nosniff");
    cfcontent(type="application/json; charset=utf-8",reset=true);
    writeOutput(serializeJSON(arguments.payload));
    abort;
}

function raceTagCronSignatureValid(required struct headers, required string body, required string secret) {
    var stamp=trim(arguments.headers["X-RR-Handoff-Timestamp"] ?: "");
    var signature=lCase(trim(arguments.headers["X-RR-Handoff-Signature"] ?: ""));
    if (!reFind("^[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}$",stamp)
        OR !reFind("^[0-9a-f]{64}$",signature)) return false;
    try {
        if (abs(dateDiff("s",parseDateTime(stamp),now())) GT 60) return false;
    } catch (any invalidDate) {
        return false;
    }
    var expected=hmac(stamp & "." & arguments.body,arguments.secret,"HmacSHA256");
    return createObject("java","java.security.MessageDigest").isEqual(binaryDecode(expected,"hex"),binaryDecode(signature,"hex"));
}

if (CGI.request_method NEQ "POST") {
    cfheader(name="Allow",value="POST");
    raceTagCronResponse(405,{success=false,status="method_not_allowed"});
}
requestData=getHTTPRequestData();
body=toString(requestData.content);
if (len(body) GT 256) raceTagCronResponse(400,{success=false,status="invalid_request"});
secret=cronJobsGetSecret("business_internal");
if (!len(secret)) raceTagCronResponse(503,{success=false,status="not_configured"});
if (!raceTagCronSignatureValid(requestData.headers,body,secret)) raceTagCronResponse(401,{success=false,status="unauthorized"});

// Exact signed purpose and fixed limits. The caller never supplies IDs or overrides.
if (compare(body,'{"scope":"racetag.pending.v1"}') EQ 0) dryRun=false;
else if (compare(body,'{"scope":"racetag.pending.v1","dryRun":true}') EQ 0) dryRun=true;
else raceTagCronResponse(400,{success=false,status="invalid_request"});

// Allow for transaction rollback and the scheduler's response before the request timeout.
request.raceTagRecoveryDeadline=getTickCount()+90000;
result={success=true,status="already_running",selected=0,processed=0,skipped=0,errors=0,results=[]};
httpStatus=200;
try {
    lock name="business.racetag.pending.cron.v1" type="exclusive" timeout="1" throwOnTimeout="false" {
        queue=new services.ResultImportQueueService();
        if (!dryRun) {
            try {
                queue.confirmPendingOrigin();
            } catch (any checkFailure) {
                // Never interrupt ordinary imports because a separate identity check failed.
                writeLog(file="business_result_imports",type="warning",text="action=origin_check_error type=" & left(reReplace(checkFailure.type,"[^A-Za-z0-9_.-]","","all"),100));
            }
        }
        submissionId=queue.scheduledCandidate();
        // Keep the existing global lock, deadline and one-import budget.
        // A backlog of provider retries must not starve previously imported rosters.
        repair=new services.RaceTagRecoveryService();
        recoveryId=repair.nextEvent(len(submissionId)>0);
        result.selected=(recoveryId OR len(submissionId)) ? 1 : 0;
        result.status=dryRun ? "dry_run" : (result.selected ? "ok" : "idle");
        if (recoveryId) {
            result.recovery={eventId=recoveryId,status="dry_run"};
            if (!dryRun) {
                result.recovery=repair.process(recoveryId);
                result.processed=result.recovery.status=="processed" ? 1 : 0;
                result.errors=result.recovery.status=="error" ? 1 : 0;
                result.skipped=1-result.processed-result.errors;
                arrayAppend(result.results,result.recovery);
                if (result.errors) {
                    result.success=false;
                    result.status="recovery_failed";
                    httpStatus=502;
                }
            }
        } else if (!dryRun AND result.selected) {
            item=new services.RaceTagQueueProcessor().processScheduled(submissionId);
            if (item.defer) queue.deferProcessing(submissionId,true,0,item.message,false,item.reason);
            result.processed=item.status EQ "processado" ? 1 : 0;
            result.skipped=item.status EQ "ignorado" ? 1 : 0;
            result.errors=item.status EQ "falhou" ? 1 : 0;
            arrayAppend(result.results,{submissionId=submissionId,label=left(item.label,160),status=item.status,message=item.message,reason=item.reason,warning=item.warning});
            if (result.errors) {
                result.success=false;
                result.status="import_failed";
                httpStatus=502;
            }
        }
    }
} catch (any failure) {
    writeLog(file="business_result_imports",type="error",text="action=cron_execution_error type=" & left(reReplace(failure.type,"[^A-Za-z0-9_.-]","","all"),100));
    raceTagCronResponse(500,{success=false,status="execution_error"});
}
raceTagCronResponse(httpStatus,result);
</cfscript>
