<cfsetting showdebugoutput="false"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfheader name="X-Content-Type-Options" value="nosniff"/>
<cfheader name="X-Robots-Tag" value="noindex, nofollow"/>
<cfheader name="Referrer-Policy" value="no-referrer"/>
<cfheader name="X-Frame-Options" value="SAMEORIGIN"/>
<cfset VARIABLES.template="/estudo/central/"/>
<cfif getFileFromPath(getBaseTemplatePath()) EQ "acesso.cfm"><cfheader statuscode="404"/><cfabort/></cfif>
<cfif NOT isDefined("REQUEST.businessIdentity.id") OR NOT isValid("integer",REQUEST.businessIdentity.id)>
    <cfif getFileFromPath(getBaseTemplatePath()) EQ "index.cfm"><cflocation url="/" addtoken="false"/></cfif>
    <cfheader statuscode="401"/><cfabort/>
</cfif>
<cfinclude template="../../includes/backend/backend_login.cfm"/>
<cfinclude template="../../includes/backend/require_admin.cfm"/>
<cfinclude template="../../includes/backend/business_internal_privileges.cfm"/>
<cfif NOT VARIABLES.businessInternalPrivilegesAllowed OR len(trim(VARIABLES.businessActiveAccountId ?: "")) OR structKeyExists(SESSION,"businessSupportSession")>
    <cfheader statuscode="403"/><cfcontent reset="true"/>Use a conta administrativa global para abrir a central.<cfabort/>
</cfif>
<cfset studyOwner=REQUEST.businessIdentity.id/>
