<cfinclude template="business_internal_privileges.cfm"/>
<cfset VARIABLES.goRunnersAdminAllowed =
    isDefined("REQUEST.businessIdentity.id")
    AND isDefined("VARIABLES.businessEffectiveIsAdmin") AND VARIABLES.businessEffectiveIsAdmin
    AND VARIABLES.businessInternalPrivilegesAllowed
    AND NOT len(trim(VARIABLES.businessActiveAccountId ?: ""))
    AND NOT structKeyExists(SESSION, "businessSupportSession")/>
