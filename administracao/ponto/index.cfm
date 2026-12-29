<cfprocessingdirective pageencoding="utf-8"/>
<cfset VARIABLES.template = "/administracao/ponto/"/>
<cfinclude template="../../includes/backend/backend_login.cfm"/>
<cfinclude template="../../includes/backend/require_admin.cfm"/>
<cfinclude template="../../includes/backend/require_real_platform_context.cfm"/>
<cfinclude template="includes/backend.cfm"/>
<!doctype html>
<cfinclude template="/includes/estrutura/business_html.cfm"/>
<cfinclude template="../../includes/estrutura/head.cfm"/>
<body class="business-body">
    <cfinclude template="../../includes/estrutura/header.cfm"/>
    <main style="margin-top: -55px;">
        <div class="runpro-main-content pb-5">
            <cfinclude template="home.cfm"/>
        </div>
    </main>
    <cfinclude template="../../includes/estrutura/footer.cfm"/>
    <script src="assets/ponto.js" defer></script>
</body>
</html>
