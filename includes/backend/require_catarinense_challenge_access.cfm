<cfinclude template="catarinense_challenge_access.cfm"/>

<cfif NOT VARIABLES.businessCanManageCatarinenseChallenges>
    <cfcontent reset="true"/>
    <cfheader statuscode="403"/>
    <!doctype html>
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
        <main class="container py-5">
            <div class="card shadow-0">
                <div class="card-body">
                    <h1 class="h4 mb-2">Acesso restrito</h1>
                    <p class="text-muted mb-4">Este painel esta disponivel somente para ADMINs, DEVs ou membros operacionais ativos da Federacao Catarinense de Atletismo.</p>
                    <a class="btn btn-warning" href="/">Voltar para o dashboard</a>
                </div>
            </div>
        </main>
    </body>
    </html>
    <cfabort/>
</cfif>
