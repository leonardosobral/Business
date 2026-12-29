<!DOCTYPE html>
<cfinclude template="/includes/estrutura/business_html.cfm"/>

<cfprocessingdirective pageencoding="utf-8"/>

<cfset VARIABLES.template = "/portal/canais/"/>

<cfinclude template="../../includes/backend/backend_login.cfm"/>
<cfinclude template="../../includes/backend/require_admin.cfm"/>
<cfif structKeyExists(URL,"lookup")>
    <cfinclude template="lookup.cfm"/>
    <cfabort/>
</cfif>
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
