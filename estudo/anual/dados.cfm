<cfinclude template="_guard.cfm"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfcontent type="application/json; charset=utf-8" reset="true"/>
<cftry>
    <cfset annualContent=new estudo.includes.AnnualWeb().read(URL.edicao ?: "",true,URL.pacote ?: "")/>
    <cfoutput>#annualContent#</cfoutput>
    <cfcatch>
        <cflog file="estudo" type="error" text="Leitor anual. #left(cfcatch.message,200)#"/>
        <cfheader statuscode="409"/><cfoutput>#serializeJSON({error="Não foi possível abrir a edição anual completa."})#</cfoutput>
    </cfcatch>
</cftry>
