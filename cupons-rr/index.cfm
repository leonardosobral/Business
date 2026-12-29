<!DOCTYPE html>
<cfinclude template="/includes/estrutura/business_html.cfm"/>

<cfprocessingdirective pageencoding="utf-8"/>

<!--- TEMPLATE --->

<cfset VARIABLES.template = "/cupons-rr/"/>

<!--- BACKEND --->

<cfinclude template="../includes/backend/backend_login.cfm"/>
<cfinclude template="includes/backend.cfm"/>

<!--- HEAD --->

<cfinclude template="../includes/estrutura/head.cfm"/>

<!--- CONTEUDO --->

<body class="business-body">


    <!--- HEADER --->

    <cfinclude template="../includes/estrutura/header.cfm"/>

    <!--- CONTEUDO --->

    <main id="" class="" style="margin-top: -55px;">

      <div class="runpro-main-content">

        <cfinclude template="home.cfm">

      </div>

    </main>

    <!--- FOOTER --->

    <cfinclude template="../includes/estrutura/footer.cfm"/>

</body>

</html>
