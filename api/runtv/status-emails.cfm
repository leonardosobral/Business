<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false" requesttimeout="60"/>
<cfscript>
function rtAnswer(required numeric code,required struct payload) {
    cfheader(statuscode=arguments.code);
    cfheader(name="Cache-Control",value="no-store");
    cfheader(name="X-Content-Type-Options",value="nosniff");
    cfcontent(type="application/json; charset=utf-8",reset=true);
    writeOutput(serializeJSON(arguments.payload));
    abort;
}
if (cgi.request_method != "POST") {
    cfheader(name="Allow",value="POST");
    rtAnswer(405,{success=false,status="method_not_allowed"});
}
rtRequest=getHttpRequestData();
if (!structKeyExists(rtRequest.headers,"Authorization")) rtAnswer(401,{success=false,status="unauthorized"});
try {
    rtKey=trim(application.cronJobs.secrets.business_internal);
    if (!len(rtKey)) throw(type="RunTVConfig");
} catch (any missing) {
    rtAnswer(503,{success=false,status="not_configured"});
}
if (!createObject("java","java.security.MessageDigest").isEqual(
        charsetDecode(trim(rtRequest.headers.Authorization),"utf-8"),
        charsetDecode("Bearer " & rtKey,"utf-8"))) rtAnswer(401,{success=false,status="unauthorized"});
rtBody=trim(toString(rtRequest.content));
if (len(rtBody)>512 || !isJSON(rtBody)) rtAnswer(400,{success=false,status="invalid_body"});
rtInput=deserializeJSON(rtBody);
if (!isDefined("rtInput") || !isStruct(rtInput)) rtAnswer(400,{success=false,status="invalid_body"});
for (rtOption in rtInput) {
    if (!listFindNoCase("dryRun,historico",rtOption) || !listFind("true,false",serializeJSON(rtInput[rtOption])))
        rtAnswer(400,{success=false,status="invalid_option"});
}
try {
    lock name="runpro-runtv-quote-emails" type="exclusive" timeout="1" {
        rtResult=new services.RunTVQuoteMail().reconcile(
            structKeyExists(rtInput,"dryRun") && rtInput.dryRun,
            structKeyExists(rtInput,"historico") && rtInput.historico
        );
    }
} catch (any unavailable) {
    rtAnswer(503,{success=false,status="unavailable"});
}
rtAnswer(rtResult.success ? 200 : 503,rtResult);
</cfscript>
