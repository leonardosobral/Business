<cfprocessingdirective pageencoding="utf-8"><cfsetting showdebugoutput="false">
<cfinclude template="includes/backend.cfm">
<cfset VARIABLES.theme="dark"><cfset VARIABLES.template="/administracao/teams/">
<cfinclude template="../../includes/backend/backend_login.cfm">
<!DOCTYPE html><cfinclude template="/includes/estrutura/business_html.cfm"/>
<cfinclude template="../../includes/estrutura/head.cfm">
<body class="business-body">
<link rel="stylesheet" href="/administracao/teams/assets/manager.css?v=20261229-1">
<script src="/teams/assets/teams.js?v=1" defer></script>
<cfinclude template="../../includes/estrutura/header.cfm">
<main style="margin-top:-55px"><div class="runpro-main-content"><cfinclude template="home.cfm"></div></main>
<cfinclude template="../../includes/estrutura/footer.cfm">
</body></html>
