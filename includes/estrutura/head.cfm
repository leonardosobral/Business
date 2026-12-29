<head>

    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1, shrink-to-fit=no" />
    <meta http-equiv="x-ua-compatible" content="ie=edge" />

    <title><cfif isDefined("VARIABLES.template") AND VARIABLES.template EQ "/portal/seo/">SEO · <cfelseif isDefined("VARIABLES.template") AND VARIABLES.template EQ "/portal/conteudo/">Conteúdo das provas · </cfif>Road Runners Business</title>

    <cfif isDefined("VARIABLES.template") AND VARIABLES.template EQ "/cadastro/">
        <meta name="description" content="Cadastre sua empresa no Road Runners Business para gerenciar provas, inscrições e serviços para corredores." />
    </cfif>

    <!--- FONT AWESOME --->
    <link rel="stylesheet" href="https://use.fontawesome.com/releases/v7.1.0/css/all.css" />

    <!--- GOOGLE FONTS ROBOTO --->
    <link rel="stylesheet" href="https://fonts.googleapis.com/css?family=Roboto:300,400,500,700&display=swap" />

    <!--- MDB ESSENTIAL --->
    <link rel="stylesheet" href="/assets/css/mdb.min.css" />

    <!--- MDB PLUGINS --->
    <link rel="stylesheet" href="/assets/plugins/css/all.min.css" />

    <!--- GOOGLE --->
    <meta name="google-signin-client_id" content="921450846888-qa9a1alk06v6i0ao4jbiihdfrn8j7528.apps.googleusercontent.com">

    <!--- CUSTOM STYLES --->
    <link rel="stylesheet" href="/assets/css/style.css?v=20261229-1" />
    <link rel="stylesheet" href="/assets/css/cores_admin.css?202512062" />
    <cfinclude template="theme_head.cfm"/>
    <script src="/assets/js/business-visuals.js?v=20261229-1"></script>

    <cfif isDefined("VARIABLES.businessPendingWorkspace") AND VARIABLES.businessPendingWorkspace>
        <link rel="preconnect" href="https://fonts.googleapis.com" />
        <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin="anonymous" />
        <link href="https://fonts.googleapis.com/css2?family=Barlow+Condensed:wght@700;800&amp;display=swap" rel="stylesheet" />
    </cfif>

    <cfif isDefined("VARIABLES.template") AND VARIABLES.template EQ "/cadastro/">
        <link rel="preconnect" href="https://fonts.googleapis.com" />
        <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin="anonymous" />
        <link href="https://fonts.googleapis.com/css2?family=Barlow+Condensed:ital,wght@0,600;0,700;0,800;0,900;1,700;1,800&amp;family=Inter:wght@400;500;600;700;800&amp;display=swap" rel="stylesheet" />
        <link rel="stylesheet" href="/assets/css/runpro-cadastro.css?v=20260727-9" />
        <script src="https://accounts.google.com/gsi/client" async defer></script>
    </cfif>

    <cfif isDefined("VARIABLES.template") AND VARIABLES.template EQ "/administracao/pesquisas/">
        <link rel="stylesheet" href="/administracao/pesquisas/assets/pesquisas.css?v=20261229-1" />
    </cfif>

</head>
