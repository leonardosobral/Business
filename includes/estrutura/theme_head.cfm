<meta name="theme-color" content="<cfif REQUEST.businessTheme EQ 'dark'>#101010<cfelse>#f5f5f5</cfif>"/>
<link rel="stylesheet" href="/assets/css/business-theme.css?v=20270102-3"/>
<!--- Public sign-in and registration never sync the private workspace preference. --->
<cfif REQUEST.businessFixedDark>
    <meta name="color-scheme" content="dark"/>
<cfelse>
    <script src="/assets/js/business-theme.js?v=20270102-2"></script>
</cfif>
