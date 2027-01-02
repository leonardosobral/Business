<!--- Links antigos abrem o importador autenticado. Nunca encaminhar ações ou URLs de origem. --->
<cfif NOT listFindNoCase("GET,HEAD", CGI.request_method)>
    <cfheader statuscode="405"/>
    <cfheader name="Allow" value="GET, HEAD"/>
    <cfabort/>
</cfif>
<cfif NOT structKeyExists(URL, "id_evento")>
    <cflocation url="/racetag/" addtoken="false" statuscode="302"/>
</cfif>
<cfif NOT isSimpleValue(URL.id_evento) OR NOT reFind("^[1-9][0-9]{0,9}$", URL.id_evento) OR val(URL.id_evento) GT 2147483647>
    <cfheader statuscode="400"/>
    Identificador de evento inválido.
    <cfabort/>
</cfif>
<cflocation url="/racetag/?id_evento=#encodeForURL(URL.id_evento)#" addtoken="false" statuscode="302"/>
