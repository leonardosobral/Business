<cfinclude template="../_guard.cfm"/>
<!--- Edição fixa. A navegação do leitor usa apenas fragmentos #pN. --->
<cfif structCount(URL) GT 0><cfheader statuscode="400"/><cfabort/></cfif>
<cfcontent type="text/html; charset=utf-8" file="/mnt/linode-dados/runnerhub-business-anual/tendencias-2027/800-11/index.html" reset="true" deletefile="false"/>
