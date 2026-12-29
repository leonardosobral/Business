<!DOCTYPE html>
<cfinclude template="/includes/estrutura/business_html.cfm"/>
<cfprocessingdirective pageencoding="utf-8"/>
<cfset VARIABLES.template = "/saude-eventos/"/>
<cfinclude template="../includes/backend/backend_login.cfm"/>
<cfinclude template="../includes/estrutura/head.cfm"/>
<link rel="stylesheet" href="/saude-eventos/assets/saude-eventos.css?v=20261229-1"/>
<body class="business-body">
    <cfinclude template="../includes/estrutura/header.cfm"/>
    <main class="saude-eventos-main">
        <div class="runpro-main-content">
            <cfinclude template="home.cfm"/>
        </div>
    </main>
    <cfinclude template="../includes/estrutura/footer.cfm"/>
</body>
</html>
