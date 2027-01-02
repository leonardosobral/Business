<meta name="theme-color" content="<cfif REQUEST.businessTheme EQ 'dark'>#101010<cfelse>#f5f5f5</cfif>"/>
<meta name="application-name" content="Business"/>
<meta name="apple-mobile-web-app-title" content="Business"/>
<link rel="icon" href="/favicon.ico?v=20270102-b1" sizes="16x16 32x32 48x48 64x64 128x128 256x256"/>
<link rel="icon" type="image/svg+xml" sizes="any" href="/favicon.svg?v=20270102-b1"/>
<link rel="icon" type="image/png" sizes="32x32" href="/assets/favicon-32x32.png?v=20270102-b1"/>
<link rel="icon" type="image/png" sizes="16x16" href="/assets/favicon-16x16.png?v=20270102-b1"/>
<link rel="apple-touch-icon" sizes="180x180" href="/apple-touch-icon.png?v=20270102-b1"/>
<link rel="manifest" href="/site.webmanifest?v=20270102-b1"/>
<link rel="stylesheet" href="/assets/css/business-theme.css?v=20270102-3"/>
<!--- Public sign-in and registration never sync the private workspace preference. --->
<cfif REQUEST.businessFixedDark>
    <meta name="color-scheme" content="dark"/>
<cfelse>
    <script src="/assets/js/business-theme.js?v=20270102-2"></script>
</cfif>
