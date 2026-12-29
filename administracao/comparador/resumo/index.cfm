<cfprocessingdirective pageencoding="utf-8">
<cfsetting showdebugoutput="false">
<cfset VARIABLES.theme="dark"><cfset VARIABLES.template="/administracao/comparador/resumo/">
<cfinclude template="../../../includes/backend/backend_login.cfm">
<cfinclude template="../../../includes/backend/require_admin.cfm">
<cfheader name="Cache-Control" value="private, no-store">
<cfset REQUEST.comparadorAdminPage=true>
<cfinclude template="backend.cfm">
<!doctype html><cfinclude template="/includes/estrutura/business_html.cfm"/>
<cfinclude template="../../../includes/estrutura/head.cfm">
<body class="business-body">
<cfinclude template="../../../includes/estrutura/header.cfm">
<main style="margin-top: -55px;"><div class="runpro-main-content comparador-admin"><cfinclude template="home.cfm"></div></main>
<cfinclude template="../../../includes/estrutura/footer.cfm">
</body></html>
