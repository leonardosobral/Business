<cfprocessingdirective pageencoding="utf-8"/>
<cfset VARIABLES.sqPage = true/>
<cfinclude template="includes/access.cfm"/>
<cfif NOT listFind("GET,HEAD",CGI.request_method)><cfheader statuscode="405"/><cfabort/></cfif>
<!doctype html>
<cfinclude template="/includes/estrutura/business_html.cfm"/>
<cfinclude template="../../includes/estrutura/head.cfm"/>
<body class="business-body">
    <cfinclude template="../../includes/estrutura/header.cfm"/>
    <main style="margin-top: -55px;">
        <div class="runpro-main-content">
            <cfinclude template="home.cfm"/>
        </div>
    </main>
    <cfinclude template="../../includes/estrutura/footer.cfm"/>
</body>
</html>
