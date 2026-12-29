<cfprocessingdirective pageencoding="utf-8"/>
<cfset VARIABLES.template = "/portal/seo/"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfinclude template="../../includes/backend/backend_login.cfm"/>
<cfinclude template="../../includes/backend/require_admin.cfm"/>
<!DOCTYPE html>
<cfinclude template="/includes/estrutura/business_html.cfm"/>
<cfinclude template="../../includes/estrutura/head.cfm"/>
<body class="business-body">
    <cfinclude template="../../includes/estrutura/header.cfm"/>
    <main style="margin-top:-55px"><div class="runpro-main-content">
        <cfinclude template="../conteudo/seo.cfm"/>
    </div></main>
    <cfinclude template="../../includes/estrutura/footer.cfm"/>
</body>
</html>
