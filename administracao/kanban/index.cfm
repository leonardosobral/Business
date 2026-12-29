<!DOCTYPE html>
<cfinclude template="/includes/estrutura/business_html.cfm"/>

<cfprocessingdirective pageencoding="utf-8"/>

<cfset VARIABLES.template = "/administracao/kanban/"/>

<cfinclude template="../../includes/backend/backend_login.cfm"/>
<cfinclude template="../../includes/backend/require_admin.cfm"/>
<cfinclude template="includes/backend.cfm"/>
<cfinclude template="../../includes/estrutura/head.cfm"/>
<link rel="stylesheet" href="/administracao/kanban/assets/kanban.css?v=20261229-1"/>
<link rel="stylesheet" href="/assets/css/admin-suite.css?v=20261229-1"/>

<body class="business-body">
    <cfinclude template="../../includes/estrutura/header.cfm"/>

    <main class="admin-suite-main">
        <div class="runpro-main-content">
            <cfinclude template="home.cfm"/>
        </div>
    </main>

    <cfinclude template="../../includes/estrutura/footer.cfm"/>
    <script src="/administracao/kanban/assets/kanban.js?v=20260905-agenda-1"></script>
</body>
</html>
