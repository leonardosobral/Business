<!DOCTYPE html>
<cfinclude template="/includes/estrutura/business_html.cfm"/>

<cfprocessingdirective pageencoding="utf-8"/>

<!--- TEMPLATE --->

<cfset VARIABLES.template = "/desafios/"/>
<cfset VARIABLES.desafiosQueryDebugEnabled = false/>

<!--- BACKEND --->

<cfinclude template="../includes/backend/backend_login.cfm"/>
<cfparam name="URL.desafio" default="todosantodia"/>
<cfset VARIABLES.challengeAccessTag = lcase(trim(replace(URL.desafio, "/", "")))/>
<cfif listFindNoCase("catarinensecorridaderua,catarinensetrailrun", VARIABLES.challengeAccessTag)>
    <cfinclude template="../includes/backend/require_catarinense_challenge_access.cfm"/>
<cfelseif VARIABLES.challengeAccessTag EQ "circuitobrasilgigante">
    <cfinclude template="../includes/backend/require_brasil_gigante_challenge_access.cfm"/>
<cfelse>
    <cfinclude template="../includes/backend/require_admin.cfm"/>
</cfif>

<cfset VARIABLES.isTsd2027Dashboard = VARIABLES.challengeAccessTag EQ "todosantodia2027"/>
<cfif VARIABLES.isTsd2027Dashboard>
    <cfheader name="Cache-Control" value="private, no-store"/>
    <cfset VARIABLES.tsdBase = "/desafios/todosantodia/2027/"/>
    <cfset VARIABLES.tsdDistances = (URL.tela ?: "") EQ "distancias"/>
    <cfif VARIABLES.tsdDistances>
        <cfinclude template="includes/todosantodia_distancias_backend.cfm"/>
    <cfelseif (URL.tela ?: "") NEQ "funil">
        <cfinclude template="includes/todosantodia_2027_backend.cfm"/>
    </cfif>
</cfif>

<!--- HEAD --->

<cfinclude template="../includes/estrutura/head.cfm"/>

<!--- CONTEUDO --->

<body class="business-body">


    <!--- HEADER --->

    <cfinclude template="../includes/estrutura/header.cfm"/>

    <!--- CONTEUDO --->

    <main class="" style="margin-top: -80px;">

      <div class="runpro-main-content">

        <cfif VARIABLES.isTsd2027Dashboard>
            <cfinclude template="includes/todosantodia_2027.cfm"/>
        <cfelse>
            <cfif VARIABLES.challengeAccessTag EQ "todosantodia">
                <a class="btn btn-sm btn-outline-warning mb-3" href="/desafios/todosantodia/2027/">Painel da edição 2027</a>
                <a class="btn btn-sm btn-outline-secondary mb-3" href="/desafios/todosantodia/2027/?tela=distancias">Revisar distâncias da Missão Lua</a>
                <a class="btn btn-sm btn-outline-secondary mb-3" href="/portal/funil/campanhas/?campanha=missao-lua-2026">Funil da Missão Lua</a>
            </cfif>
            <cfinclude template="home.cfm"/>
        </cfif>

      </div>

    </main>

    <cfif VARIABLES.desafiosQueryDebugEnabled>
        <cfinclude template="includes/query_debug_bar.cfm"/>
    </cfif>

    <!--- FOOTER --->

    <cfinclude template="../includes/estrutura/footer.cfm"/>

</body>

</html>
