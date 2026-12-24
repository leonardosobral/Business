<cfif getBaseTemplatePath() EQ getCurrentTemplatePath()><cfheader statuscode="404"/><cfabort/></cfif>
<cfsetting showdebugoutput="false"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfheader name="Referrer-Policy" value="no-referrer"/>
<cfheader name="X-Frame-Options" value="DENY"/>
<cfheader name="X-Content-Type-Options" value="nosniff"/>
<cfset VARIABLES.template = "/administracao/fila-strava/"/>
<cfif NOT isDefined("REQUEST.businessIdentity.id")>
    <cfif VARIABLES.sqPage><cflocation addtoken="false" url="/?login=1&redirect=#urlEncodedFormat(VARIABLES.template)#"/></cfif>
    <cfheader statuscode="401"/><cfcontent reset="true"/><cfabort/>
</cfif>
<cfinclude template="../../../includes/backend/backend_login.cfm"/>
<cfinclude template="../../../includes/backend/require_admin.cfm"/>
<cfinclude template="../../../includes/backend/business_internal_privileges.cfm"/>
<cfif NOT VARIABLES.businessInternalPrivilegesAllowed OR NOT (VARIABLES.businessEffectiveIsAdmin ?: false)
    OR len(trim(VARIABLES.businessActiveAccountId ?: "")) OR structKeyExists(SESSION,"businessSupportSession")
    OR NOT isDefined("qPerfil") OR NOT qPerfil.recordCount OR NOT qPerfil.is_admin
    OR val(qPerfil.id) NEQ val(REQUEST.businessIdentity.id)>
    <cfheader statuscode="403"/><cfcontent reset="true" type="text/plain; charset=utf-8"/>Acesso restrito à administração global.<cfabort/>
</cfif>
<cfset VARIABLES.sqTokenName = "strava-queue-retry-" & val(qPerfil.id)/>
