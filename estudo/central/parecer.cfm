<cfinclude template="acesso.cfm"/>
<cfif CGI.request_method NEQ "GET" OR structCount(URL)><cfheader statuscode="400"/><cfabort/></cfif>
<cfheader name="Content-Disposition" value="inline; filename=parecer-editorial-2026-v20.pdf"/>
<cfcontent type="application/pdf" file="/var/lib/runnerhub/business-anual/central/parecer-editorial-2026-v20.pdf" reset="true" deletefile="false"/>
