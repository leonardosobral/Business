<!DOCTYPE html>
<cfinclude template="/includes/estrutura/business_html.cfm"/>

<cfprocessingdirective pageencoding="utf-8"/>
<cfset VARIABLES.template = "/ads/legacy/"/>

<cfinclude template="../../includes/backend/backend_login.cfm"/>

<cfif NOT isDefined("VARIABLES.businessRealIsAdmin") OR NOT VARIABLES.businessRealIsAdmin>
    <cfcontent reset="true"/>
    <cfheader statuscode="403"/>
    <!DOCTYPE html>
    <cfinclude template="/includes/estrutura/business_html.cfm"/>
    <head>
        <meta charset="utf-8"/>
        <meta name="viewport" content="width=device-width, initial-scale=1"/>
        <title>Acesso restrito</title>
        <link rel="stylesheet" href="/assets/css/mdb.min.css"/>
        <cfinclude template="/includes/estrutura/theme_head.cfm"/>
    </head>
    <body class="business-body">
        <div class="business-theme-standalone"><cfinclude template="/includes/estrutura/theme_switch.cfm"/></div>
        <main class="runpro-main-content px-3 py-5">
            <div class="card shadow-0 mx-auto" style="max-width: 42rem;">
                <div class="card-body">
                    <h1 class="h4 mb-2">Acesso restrito</h1>
                    <p class="text-muted mb-4">O historico anterior esta disponivel somente para administradores internos.</p>
                    <a class="btn btn-warning" href="/ads/">Voltar para Publicidade</a>
                </div>
            </div>
        </main>
    </body>
    </html>
    <cfabort/>
</cfif>

<cfinclude template="includes/backend.cfm"/>
<cfinclude template="../../includes/estrutura/head.cfm"/>

<body class="business-body">
    <cfinclude template="../../includes/estrutura/header.cfm"/>

    <main style="margin-top: -55px;">
        <div class="runpro-main-content">
            <cfinclude template="includes/home.cfm"/>
        </div>
    </main>

    <cfinclude template="../../includes/estrutura/footer.cfm"/>
</body>
</html>
