<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false" requesttimeout="15"/>
<cfheader name="Cache-Control" value="no-store"/>
<cfheader name="X-Content-Type-Options" value="nosniff"/>
<cfcontent type="text/plain; charset=utf-8" reset="true"/>
<cfscript>
    if (!listFind("GET,POST",CGI.request_method)) {
        cfheader(statuscode=405);
        cfheader(name="Allow",value="GET, POST");
        abort;
    }
    webhookToken=URL.pixel ?: "";
    if (!isSimpleValue(webhookToken) || !reFind("^[0-9a-f]{64}$",webhookToken)) {
        cfheader(statuscode=404);
        abort;
    }
    try {
        conversions=new services.EventConversions();
        webhookAccount=conversions.connection(webhookToken);
        if (!webhookAccount.recordCount) {
            cfheader(statuscode=404);
            abort;
        }
        if (val(CGI.content_length ?: 0)>262144) {
            cfheader(statuscode=413);
            abort;
        }
        body="";
        if (CGI.request_method=="POST") {
            rawBody=getHttpRequestData().content;
            body=trim(isBinary(rawBody) ? charsetEncode(rawBody,"UTF-8") : toString(rawBody));
            if (len(body)>262144) {
                cfheader(statuscode=413);
                abort;
            }
        }
        if (!len(body) || body=="{}") {
            challenge=conversions.verifyConnection(webhookToken);
            if (!len(challenge)) cfheader(statuscode=409);
            else cfcontent(type="text/plain; charset=utf-8",variable=charsetDecode(challenge,"UTF-8"),reset=true);
        } else if (!webhookAccount.verified[1]) {
            cfheader(statuscode=409);
        } else if (!isJSON(body)) {
            cfheader(statuscode=400);
        } else {
            received=deserializeJSON(body);
            normalized=isStruct(received) ? conversions.parseOrder(received) : {};
            if (structIsEmpty(normalized)) cfheader(statuscode=422);
            else {
                conversions.recordOrder(webhookToken,normalized);
                writeOutput("OK");
            }
        }
    } catch (any failure) {
        // The payload may contain personal data. Keep it out of responses and application logs.
        cfheader(statuscode=503);
    }
</cfscript>
