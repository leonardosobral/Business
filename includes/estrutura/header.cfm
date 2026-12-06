<cfif NOT isDefined("qPerfil")
    OR NOT isDefined("qNotificacoes")
    OR NOT isDefined("qNotificacoesNaoLidas")
    OR NOT isDefined("VARIABLES.roadRunnersBaseUrl")>
    <cfinclude template="../backend/backend_login.cfm"/>
</cfif>

<link rel="stylesheet" href="/assets/css/business-shell.css?v=20261024-1"/>
<link rel="stylesheet" href="/assets/css/runpro-navbar.css?v=20261206"/>
<link rel="stylesheet" href="/assets/css/runpro-sidenav.css?v=20261206"/>
<header class="business-shell-header">

    <cfif structKeyExists(REQUEST,"businessAccessContext") AND REQUEST.businessAccessContext.accessMode EQ "DELEGATED">
        <cfinclude template="navbar.cfm">
        <cfinclude template="sidenav.cfm">
    <cfelse>
        <!--- The standard menu determines which administrative controls are available. --->
        <cfinclude template="sidenav.cfm">
        <cfinclude template="navbar.cfm">
    </cfif>
</header>
<script src="/assets/js/runpro-navigation.js?v=20261206" defer></script>
<script src="/assets/js/business-shell.js?v=20261024-1"></script>
<cfinclude template="business_support_banner.cfm"/>
