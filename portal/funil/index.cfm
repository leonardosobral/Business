<cfprocessingdirective pageencoding="utf-8"/>
<cfset VARIABLES.template = "/portal/funil/"/>
<cfinclude template="../../includes/backend/backend_login.cfm"/>
<cfinclude template="../../includes/backend/require_admin.cfm"/>
<cfinclude template="../../includes/backend/require_real_platform_context.cfm"/>
<!DOCTYPE html>
<cfinclude template="/includes/estrutura/business_html.cfm"/>
<cfinclude template="../../includes/estrutura/head.cfm"/>
<link rel="stylesheet" href="/portal/funil/assets/funil.css?v=20261229-1"/>
<body class="business-body">
    <cfinclude template="../../includes/estrutura/header.cfm"/>
    <main style="margin-top:-55px"><div class="runpro-main-content">
        <cfinclude template="home.cfm"/>
    </div></main>
    <cfinclude template="../../includes/estrutura/footer.cfm"/>
    <script src="/portal/funil/assets/funil.js?v=20261204-movimento-selo" defer></script>
</body>
</html>
