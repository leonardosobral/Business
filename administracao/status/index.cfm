<!DOCTYPE html>
<cfinclude template="/includes/estrutura/business_html.cfm"/>

<cfprocessingdirective pageencoding="utf-8"/>

<cfset VARIABLES.template = "/administracao/status/"/>

<cfinclude template="../../includes/backend/backend_login.cfm"/>
<cfinclude template="../../includes/backend/require_admin.cfm"/>
<cfinclude template="../../includes/backend/uptime_status.cfm"/>
<cfinclude template="../../includes/estrutura/head.cfm"/>

<body class="business-body">

    <cfinclude template="../../includes/estrutura/header.cfm"/>

    <main style="margin-top: -55px;">
      <div class="runpro-main-content">
        <cfinclude template="home.cfm">
      </div>
    </main>

    <cfinclude template="../../includes/estrutura/footer.cfm"/>

</body>

</html>
