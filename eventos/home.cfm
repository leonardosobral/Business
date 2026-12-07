<cfset VARIABLES.eventosShowOnboarding = isDefined("VARIABLES.adminRestrictByConta")
    AND VARIABLES.adminRestrictByConta
    AND isDefined("VARIABLES.adminEventosContaIds")
    AND VARIABLES.adminEventosContaIds EQ "0"
    AND NOT len(trim(URL.id_evento))/>

<cfif NOT len(trim(URL.id_evento))>
    <cfinclude template="runpro_workspace.cfm"/>
<cfelse>
    <cfinclude template="runpro_editor.cfm"/>
</cfif>
