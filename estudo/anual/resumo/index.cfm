<cfinclude template="../_guard.cfm"/>
<!--- Revisão interna da peça gratuita antes da liberação pública. Recorte fixo 800/11. --->
<cfloop collection="#url#" item="resumoKey">
    <cfif NOT listFindNoCase("ano,edicao,pacote", resumoKey)>
        <cfheader statuscode="400"/><cfabort/>
    </cfif>
</cfloop>
<cfif (structKeyExists(url,"edicao") AND compare(url.edicao,"800") NEQ 0)
    OR (structKeyExists(url,"pacote") AND compare(url.pacote,"11") NEQ 0)>
    <cfheader statuscode="404"/><cfabort/>
</cfif>
<cfcontent type="text/html; charset=utf-8" file="/var/lib/runnerhub/business-anual/resumo/800-11/index.html" reset="true" deletefile="false"/>
