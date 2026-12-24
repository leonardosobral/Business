<cfinclude template="../_guard.cfm"/>
<cfif structCount(URL) GT 0><cfheader statuscode="400"/><cfabort/></cfif>
<cfheader name="Content-Disposition" value="attachment; filename=RunnerHub-Tendencias-Corrida-de-Rua-2027.pdf"/>
<cfcontent type="application/pdf" file="/mnt/linode-dados/runnerhub-business-anual/tendencias-2027/800-11/relatorio.pdf" reset="true" deletefile="false"/>
