<cfif NOT isDefined("qPerfil")
    OR NOT isDefined("qNotificacoes")
    OR NOT isDefined("qNotificacoesNaoLidas")
    OR NOT isDefined("VARIABLES.roadRunnersBaseUrl")>
    <cfinclude template="../backend/backend_login.cfm"/>
</cfif>

<link rel="stylesheet" href="/assets/css/business-shell.css?v=20261024-1"/>
<link rel="stylesheet" href="/assets/css/runpro-navbar.css?v=20270102-1"/>
<link rel="stylesheet" href="/assets/css/runpro-sidenav.css?v=20270102-1"/>
<link rel="stylesheet" href="/assets/css/runpro-main-width.css?v=20261207-1"/>
<link rel="stylesheet" href="/assets/css/runpro-module-width.css?v=20261207-1"/>
<!--- Dedicated workspaces have their own layout. Limit the shared styling to
      internal screens inside the authenticated shell. --->
<cfif structKeyExists(VARIABLES,"template") AND len(VARIABLES.template)
    AND NOT listFindNoCase("/,/cadastro/,/selecionar-conta/,/eventos/,/inscricoes/,/administracao/contas/",VARIABLES.template)>
    <link rel="stylesheet" href="/assets/css/runpro-stripes.css?v=20261206-2"/>
    <link rel="stylesheet" class="rp-interior-style" href="/assets/css/runpro-interior.css?v=20261207-1"/>
    <script src="/assets/js/runpro-interior.js?v=20261206-1" defer></script>
</cfif>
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
<script src="/assets/js/business-shell.js?v=8d3a76c261c2"></script>
<cfinclude template="business_support_banner.cfm"/>
