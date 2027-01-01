<!--- VARIAVEIS DA APLICACAO --->

<cfset VARIABLES.devMode = false/>
<cfset VARIABLES.adminIsAdmin = false/>
<cfset VARIABLES.eventoApiTokenParam = ""/>

<cfif isDefined("APPLICATION.eventoApiToken") AND len(trim(APPLICATION.eventoApiToken))>
    <cfset VARIABLES.eventoApiTokenParam = "&token=#urlEncodedFormat(APPLICATION.eventoApiToken)#"/>
</cfif>

<cfif isDefined("VARIABLES.businessEffectiveIsAdmin")>
    <cfset VARIABLES.adminIsAdmin = VARIABLES.businessEffectiveIsAdmin/>
<cfelseif isDefined("qPerfil") AND qPerfil.recordcount AND isDefined("qPerfil.is_admin") AND qPerfil.is_admin>
    <cfset VARIABLES.adminIsAdmin = true/>
</cfif>

<cfif structKeyExists(REQUEST,"businessAccessContext") AND REQUEST.businessAccessContext.accessMode EQ "DELEGATED">
    <cfset VARIABLES.adminIsAdmin=false/>
    <cfset VARIABLES.eventoApiTokenParam=""/>
</cfif>

<!--- URL PARAMS --->

<cfparam name="URL.regiao" default=""/>
<cfparam name="URL.estado" default=""/>
<cfparam name="URL.cidade" default=""/>

<cfparam name="URL.preset" default=""/>
<!--- Apenas a ausência do parâmetro usa o padrão. periodo= representa Todos. --->
<cfparam name="URL.periodo" default="2027"/>
<cfparam name="URL.busca" default=""/>
<cfparam name="URL.mostrar" default=""/>
<cfparam name="URL.sessao" default="dados"/>

<cfif NOT VARIABLES.adminIsAdmin AND listFindNoCase("configuracoes,or,inscricoes,fontes", URL.sessao)>
    <cfset URL.sessao = "dados"/>
</cfif>

<cfparam name="URL.id_evento" default=""/>
<cfparam name="URL.agregador_tag" default=""/>
<cfparam name="URL.id_agrega_evento" default=""/>

<!--- DEV --->

<cfif CGI.HTTP_HOST CONTAINS 'dev.'>
    <cfset VARIABLES.devMode = true/>
</cfif>
