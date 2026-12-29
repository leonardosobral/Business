<!DOCTYPE html>
<cfinclude template="/includes/estrutura/business_html.cfm"/>

<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting requesttimeout="600"/>

<cfset VARIABLES.template = "/racetag/"/>

<cfinclude template="../includes/backend/backend_login.cfm"/>
<cfset VARIABLES.requiredBusinessPermission = "result_imports.process"/>
<cfinclude template="../includes/backend/require_business_permission.cfm"/>
<cfinclude template="includes/backend.cfm"/>
<cfinclude template="../includes/estrutura/head.cfm"/>

<body class="business-body">
    <cfinclude template="../includes/estrutura/header.cfm"/>

    <main style="margin-top: -55px;">
        <div class="runpro-main-content py-5">
            <cfinclude template="home.cfm"/>
        </div>
    </main>

    <cfinclude template="../includes/estrutura/footer.cfm"/>
</body>
</html>
