<cfinclude template="_cabecalhos.cfm" />
<cfif structKeyExists(URL,'ano') AND isSimpleValue(URL.ano) AND URL.ano EQ '2026'>
    <cfheader statuscode="410"/>
    <cfcontent type="application/json; charset=utf-8" reset="true"/>
    <cfoutput>{"error":"Esta edição foi retirada de circulação. O estudo anual de 2026 está em preparação.","url":"https://roadrunners.run/brasilquecorreprovas/2026/"}</cfoutput>
    <cfabort/>
</cfif>
<cfinclude template="_consulta.cfm" />
<cfcontent type="application/json; charset=utf-8" reset="true" />
<cftry>
    <cfset VARIABLES.estudoQ = queryExecute(VARIABLES.estudoPreviaSql, {ano={value=URL.ano,cfsqltype="cf_sql_integer"}}, {datasource="runnerhub",timeout=5}) />
    <cfif VARIABLES.estudoQ.recordCount NEQ 1>
        <cfheader statuscode="503" /><cfoutput>{"error":"Edição indisponível no momento."}</cfoutput>
    <cfelse>
        <cfoutput>#VARIABLES.estudoQ.payload[1]#</cfoutput>
    </cfif>
    <cfcatch type="any">
        <cfheader statuscode="503" /><cfoutput>{"error":"Não foi possível carregar a edição. Tente novamente."}</cfoutput>
    </cfcatch>
</cftry>
