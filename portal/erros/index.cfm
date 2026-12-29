<cfprocessingdirective pageencoding="utf-8"/>

<cfset VARIABLES.template = "/portal/erros/"/>

<cfinclude template="../../includes/backend/backend_login.cfm"/>
<cfinclude template="../../includes/backend/require_admin.cfm"/>
<cfinclude template="includes/init.cfm"/>
<cfinclude template="includes/actions.cfm"/>
<cfheader name="Cache-Control" value="no-store"/>
<!DOCTYPE html>
<cfinclude template="/includes/estrutura/business_html.cfm"/>
<cfinclude template="../../includes/estrutura/head.cfm"/>

<body class="business-body">
    <cfinclude template="../../includes/estrutura/header.cfm"/>

    <main class="" style="margin-top: -55px;">
      <div class="runpro-main-content">
        <cfinclude template="home.cfm">
      </div>
    </main>

    <cfinclude template="../../includes/estrutura/footer.cfm"/>
</body>

</html>
