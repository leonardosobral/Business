<cfprocessingdirective pageencoding="utf-8"/>
<cfinclude template="../_context.cfm"/>
<cfheader name="Content-Security-Policy" value="default-src 'none'; frame-ancestors 'self'; script-src 'unsafe-inline'; style-src 'unsafe-inline'; img-src data:; font-src data:; base-uri 'none'; form-action 'none'"/>
<cfscript>
if (CGI.request_method!="GET") {cfheader(statuscode=405);cfheader(name="Allow",value="GET");abort;}
if (!studyActor) {cfheader(statuscode=401);writeOutput('Entre no Business pela sua <a href="/estudos/?interesse=anual##biblioteca">biblioteca</a>.');abort;}
for (deliveryKey in url) {
    if (!listFindNoCase("id,formato",deliveryKey) || !isSimpleValue(url[deliveryKey])) {cfheader(statuscode=400);abort;}
}
param name="url.formato" default="web";
if (!structKeyExists(url,"id") || !reFind("^[1-9][0-9]{0,17}$",url.id) ||
    !listFind("web,pdf,export,dados",url.formato)) {cfheader(statuscode=400);abort;}
try {
    deliveryPacket=new estudo.includes.StudyRelease().delivery(studyActor,url.id,url.formato);
} catch (any unavailable) {
    cfheader(statuscode=403);
    writeOutput('Leitura indisponível. Confira a edição e as permissões na sua <a href="/estudos/?interesse=anual##biblioteca">biblioteca</a>.');
    abort;
}
</cfscript>
<cfif structKeyExists(deliveryPacket,"name")>
    <cfheader name="Content-Disposition" value="attachment; filename=#deliveryPacket.name#"/>
</cfif>
<cfcontent reset="true" type="#deliveryPacket.type#" variable="#deliveryPacket.content#"/>
