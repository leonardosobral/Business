<cfprocessingdirective pageencoding="utf-8"/>
<cfsilent>
<cfset VARIABLES.template = "/portal/banners/sites/"/>
<cfinclude template="../../../includes/backend/backend_login.cfm"/>
<cfinclude template="../../../ads/includes/access.cfm"/>
<cfinclude template="backend.cfm"/>
</cfsilent>
<!DOCTYPE html>
<cfinclude template="/includes/estrutura/business_html.cfm"/>
<cfinclude template="../../../includes/estrutura/head.cfm"/>

<body class="business-body">
    <cfinclude template="../../../includes/estrutura/header.cfm"/>

    <main class="" style="margin-top: -55px;">
      <div class="runpro-main-content">
        <cfinclude template="home.cfm">
      </div>
    </main>

    <cfinclude template="../../../includes/estrutura/footer.cfm"/>
</body>

</html>
