<cfprocessingdirective pageencoding="utf-8"/>
<cfset VARIABLES.sqPage = true/>
<cfset VARIABLES.theme = "dark"/>
<cfinclude template="includes/access.cfm"/>
<cfif NOT listFind("GET,HEAD",CGI.request_method)><cfheader statuscode="405"/><cfabort/></cfif>
<!doctype html>
<html lang="pt-br">
<cfinclude template="../../includes/estrutura/head.cfm"/>
<body data-mdb-theme="dark" class="bg-dark-subtle">
    <cfinclude template="../../includes/estrutura/header.cfm"/>
    <main style="margin-top: -55px;">
        <div class="runpro-main-content">
            <cfinclude template="home.cfm"/>
        </div>
    </main>
    <cfinclude template="../../includes/estrutura/footer.cfm"/>
</body>
</html>
