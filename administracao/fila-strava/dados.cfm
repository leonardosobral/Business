<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting requesttimeout="135" showdebugoutput="false"/>
<cfset VARIABLES.sqPage = false/>
<cfinclude template="includes/access.cfm"/>
<cfinclude template="includes/service.cfm"/>
<cfcontent reset="true" type="application/json; charset=utf-8"/>
<cfscript>
sqReply={"ok"=false};
sqCode=200;
sqPost=CGI.request_method EQ "POST";
try {
    if (!listFind("GET,POST",CGI.request_method)) {
        cfheader(name="Allow",value="GET, POST");
        sqCode=405;
    } else if (sqPost AND (!isSimpleValue(form.csrf ?: "") OR !len(form.csrf ?: "")
                 OR !csrfVerifyToken(form.csrf,VARIABLES.sqTokenName))) {
        sqCode=403;
    } else if (sqPost) {
        sqUser=isSimpleValue(form.userId ?: "") ? (form.userId ?: "") : "";
        sqAthlete=isSimpleValue(form.athleteId ?: "") ? (form.athleteId ?: "") : "";
        if (!isSimpleValue(form.action ?: "") OR (form.action ?: "") NEQ "retry"
            OR !reFind("^[1-9][0-9]{0,9}$",sqUser) OR !reFind("^[1-9][0-9]{0,9}$",sqAthlete)
            OR val(sqUser) GT 2147483647 OR val(sqAthlete) GT 2147483647) {
            sqCode=400;
        } else {
            sqOutcome=sqRetry(sqJob(),val(qPerfil.id),val(sqUser),val(sqAthlete));
            sqReply={"ok"=sqOutcome EQ "processado","outcome"=sqOutcome};
        }
    } else {
        sqReply=sqSnapshot(sqJob());
    }
} catch(any unavailable) {
    sqCode=503;
    writeLog(file="business-strava-queue",type="error",text="Fila Strava " & CGI.request_method & " " & left(unavailable.type,60));
}
cfheader(statuscode=sqCode);
writeOutput(serializeJSON(sqReply));
</cfscript>
