<cfprocessingdirective pageencoding="utf-8"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfheader name="Referrer-Policy" value="no-referrer"/>
<cfset VARIABLES.template="/gestao-clientes/"/>
<cfinclude template="../includes/backend/backend_login.cfm"/>
<cfinclude template="includes/backend.cfm"/>
<!doctype html><cfinclude template="/includes/estrutura/business_html.cfm"/>
<cfinclude template="../includes/estrutura/head.cfm"/>
<body class="business-body">
<noscript><style>@media(max-width:1199.98px){#main-sidenav{display:none!important}}</style></noscript>
<cfinclude template="../includes/estrutura/header.cfm"/>
<main class="runpro-main-content business-workspace" id="conteudo"><cfinclude template="home.cfm"/></main>
<cfinclude template="../includes/estrutura/footer.cfm"/>
</body></html>
