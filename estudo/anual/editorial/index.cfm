<cfinclude template="../_guard.cfm"/>
<!--- A edição editorial é fixa. Os recortes dinâmicos continuam no leitor de consultas. --->
<cfloop collection="#url#" item="editorialKey">
    <cfif NOT listFindNoCase("ano,edicao,pacote", editorialKey)>
        <cfheader statuscode="400"/><cfabort/>
    </cfif>
</cfloop>
<cfif (structKeyExists(url,"edicao") AND compare(url.edicao,"800") NEQ 0)
    OR (structKeyExists(url,"pacote") AND compare(url.pacote,"11") NEQ 0)>
    <cfheader statuscode="404"/><cfabort/>
</cfif>
<cfcontent type="text/html; charset=utf-8" file="/var/lib/runnerhub/business-anual/editorial/800-11/index.html" reset="true" deletefile="false"/>
