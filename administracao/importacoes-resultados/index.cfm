<!DOCTYPE html>
<cfinclude template="/includes/estrutura/business_html.cfm"/>

<cfprocessingdirective pageencoding="utf-8"/>

<cfset VARIABLES.template = "/administracao/importacoes-resultados/"/>

<cfinclude template="../../includes/backend/backend_login.cfm"/>
<cfset VARIABLES.requiredBusinessPermission = "result_imports.view"/>
<cfinclude template="../../includes/backend/require_business_permission.cfm"/>
<cfinclude template="includes/backend.cfm"/>
<cfinclude template="../../includes/estrutura/head.cfm"/>

<body class="business-body">

    <cfinclude template="../../includes/estrutura/header.cfm"/>

    <main style="margin-top: -55px;">
        <div class="runpro-main-content">
            <cfinclude template="home.cfm"/>
        </div>
    </main>

    <cfinclude template="../../includes/estrutura/footer.cfm"/>

</body>
</html>
