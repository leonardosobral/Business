<cfprocessingdirective pageencoding="utf-8"/>
<cfset VARIABLES.template = "/cadastro/"/>
<!DOCTYPE html>
<cfinclude template="/includes/estrutura/business_html.cfm"/>
<head>
    <meta charset="utf-8"/>
    <meta name="viewport" content="width=device-width, initial-scale=1"/>
    <title>Solicitar acesso | RunPro</title>
    <meta name="description" content="Solicite acesso ao RunPro com sua conta Google e CPF ou CNPJ. Cadastre seu negócio ou peça acesso a uma conta existente."/>
    <meta name="theme-color" content="#101010"/>
    <link rel="canonical" href="https://business.roadrunners.run/cadastro/"/>
    <link rel="icon" href="/favicon.ico"/>
    <link rel="preload" href="/assets/fonts/runpro-public/display.woff2" as="font" type="font/woff2" crossorigin/>
    <link rel="preload" href="/assets/fonts/runpro-public/body.woff2" as="font" type="font/woff2" crossorigin/>
    <link rel="stylesheet" href="/assets/css/business-ui.css?v=20261229-1"/>
    <link rel="stylesheet" href="/assets/css/runpro-public.css?v=20261207-1"/>
    <link rel="stylesheet" href="/assets/css/runpro-registration.css?v=20261207-1"/>
    <cfinclude template="/includes/estrutura/theme_head.cfm"/>
</head>
<body class="runpro-registration-body">
    <cfinclude template="home.cfm"/>
</body>
</html>
