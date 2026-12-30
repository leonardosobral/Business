<!--- Resolve before any styles are requested, including standalone and 403 responses. --->
<cfset REQUEST.businessTheme = "light"/>
<cfif structKeyExists(COOKIE,"rr_business_theme") AND isSimpleValue(COOKIE.rr_business_theme)
    AND compare(COOKIE.rr_business_theme,"dark") EQ 0>
    <cfset REQUEST.businessTheme = "dark"/>
</cfif>
<cfset VARIABLES.theme = REQUEST.businessTheme/>
<cfoutput><html lang="pt-BR" data-mdb-theme="#REQUEST.businessTheme#"></cfoutput>
