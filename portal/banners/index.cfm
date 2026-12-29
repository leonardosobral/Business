<cfprocessingdirective pageencoding="utf-8"/>

<cfsilent>
<cfset VARIABLES.template = "/portal/banners/"/>

<cfinclude template="../../includes/backend/backend_login.cfm"/>
<cfinclude template="../../ads/includes/access.cfm"/>
<cfinclude template="../includes/paid_banner_helpers.cfm"/>
<cfset VARIABLES.paidBannerWorkspaceView = paidBannerWorkspaceView(URL, FORM, VARIABLES.adsAccessCanReviewCampaign)/>
<cfif VARIABLES.paidBannerWorkspaceView EQ "paid">
<cfinclude template="../includes/paid_banner_backend.cfm"/>
<cfelse>
<cfinclude template="../includes/banner_management_backend.cfm"/>
<cfinclude template="../includes/banner_dashboard_backend.cfm"/>
</cfif>
</cfsilent>
<!DOCTYPE html>
<cfinclude template="/includes/estrutura/business_html.cfm"/>
<cfinclude template="../../includes/estrutura/head.cfm"/>

<body class="business-body">
    <cfinclude template="../../includes/estrutura/header.cfm"/>

    <main class="" style="margin-top: -55px;">
      <div class="runpro-main-content">
        <cfinclude template="home.cfm">
      </div>
    </main>

    <cfinclude template="../../includes/estrutura/footer.cfm"/>
</body>

</html>
