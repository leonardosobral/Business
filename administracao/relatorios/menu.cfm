<cfprocessingdirective pageencoding="utf-8"/>
<cfif compareNoCase(getBaseTemplatePath(), getCurrentTemplatePath()) EQ 0 OR NOT structKeyExists(VARIABLES, "requireAdminAllowed") OR NOT VARIABLES.requireAdminAllowed>
    <cfheader statuscode="403"/>
    <cfabort/>
</cfif>
<header class="reports-bar">
    <nav class="reports-bar-inner wrap" aria-label="Navegação do Business">
        <a href="/" aria-label="RunPro, início">
            <img src="/lib/images/runpro.svg" alt="RunPro" width="126" height="36">
        </a>
        <a href="/administracao/relatorios/"<cfif VARIABLES.template EQ "/administracao/relatorios/"> aria-current="page"<cfelse> aria-current="location"</cfif>>Relatórios</a>
        <cfinclude template="/includes/estrutura/theme_switch.cfm"/>
    </nav>
</header>
