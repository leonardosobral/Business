<!--- Included only from the institutional workspace, on explicit request. --->
<cfif NOT structKeyExists(VARIABLES,"bannerManagementIsAdmin") OR NOT VARIABLES.bannerManagementIsAdmin
    OR NOT VARIABLES.adsAccessCanReviewCampaign OR VARIABLES.paidBannerWorkspaceView NEQ "house"
    OR NOT VARIABLES.bannerDashboardReady OR VARIABLES.bannerDashboardFilter.invalidBanner
    OR VARIABLES.bannerDashboardFilter.invalidPeriod>
    <cfexit method="exittemplate"/>
</cfif>
<section class="banner-panel" id="banner-funnel" aria-labelledby="banner-funnel-title">
    <div class="banner-eyebrow">Audiência externa</div>
    <h2 class="h5" id="banner-funnel-title">Funil do banner</h2>
    <cfif NOT len(VARIABLES.bannerDashboardFilter.banner)>
        <p class="mb-0">Selecione um banner no <a href="#banner-performance">filtro de desempenho</a> e clique em “Ver funil”.</p>
    <cfelse>
        <cfsilent>
        <cfscript>
        VARIABLES.houseFunnelCampaign = VARIABLES.bannerDashboardFilter.banner;
        VARIABLES.houseFunnelStart = VARIABLES.bannerDashboardFilter.fromDate;
        VARIABLES.houseFunnelEnd = VARIABLES.bannerDashboardFilter.toDate;
        VARIABLES.houseFunnelReady = false;
        try {
            qHouseFunnel=queryExecute(
                fileRead(expandPath("/portal/banners/queries/house_funnel.sql"),"UTF-8"),
                {account_id={value=VARIABLES.bannerOwnerAccountId,cfsqltype="cf_sql_bigint"},
                 campaign_id={value=VARIABLES.houseFunnelCampaign,cfsqltype="cf_sql_varchar"},
                 start_date={value=VARIABLES.houseFunnelStart,cfsqltype="cf_sql_varchar"},
                 end_date={value=VARIABLES.houseFunnelEnd,cfsqltype="cf_sql_varchar"}},
                {datasource="runnerhub",timeout=25,cachedWithin=createTimeSpan(0,0,3,0)});
            VARIABLES.houseFunnelDays={};
            VARIABLES.houseFunnelCreatives=[];
            VARIABLES.houseFunnelStages=[];
            for (houseFunnelRow in qHouseFunnel) {
                if (houseFunnelRow.raw_clicks NEQ houseFunnelRow.internal_clicks + houseFunnelRow.linked_clicks + houseFunnelRow.unmatched_clicks
                    OR houseFunnelRow.internal_impressions + houseFunnelRow.linked_impressions GT houseFunnelRow.impressions)
                    throw(type="HouseFunnel.Totals",message="Totais inconsistentes.");
                switch(houseFunnelRow.row_type) {
                    case "total": VARIABLES.houseFunnelTotal=houseFunnelRow; break;
                    case "creative": arrayAppend(VARIABLES.houseFunnelCreatives,houseFunnelRow); break;
                    case "stage": arrayAppend(VARIABLES.houseFunnelStages,houseFunnelRow); break;
                    case "day": VARIABLES.houseFunnelDays[houseFunnelRow.row_id]=houseFunnelRow; break;
                }
            }
            VARIABLES.houseFunnelReady=structKeyExists(VARIABLES,"houseFunnelTotal");
        } catch(any funnelError) {
            writeLog(file="business_ads_v1",type="error",text="HOUSE funnel unavailable. Type " & funnelError.type);
        }
        </cfscript>
        </cfsilent>
        <cfoutput><p class="text-muted small text-break">#encodeForHTML(VARIABLES.bannerDashboardFilter.name)# · #dateFormat(VARIABLES.houseFunnelStart,"dd/mm/yyyy")# a #dateFormat(VARIABLES.houseFunnelEnd,"dd/mm/yyyy")# · Brasília</p></cfoutput>
        <cfif NOT VARIABLES.houseFunnelReady>
            <p class="alert alert-warning mb-0">O funil está indisponível. Tente novamente com um período mais curto. Os totais brutos continuam no gráfico.</p>
        <cfelse>
            <cfsilent>
            <cftry>
                <cfinclude template="banner_traffic.cfm"/>
                <cfcatch type="any">
                    <cfset VARIABLES.houseFunnelFiltered=-1/>
                    <cfset VARIABLES.houseFunnelHistoricalBots=-1/>
                    <cfset VARIABLES.houseFunnelFilteredByCreative={}/>
                    <cfset VARIABLES.houseFunnelHistoricalBotsByCreative={}/>
                    <cfset VARIABLES.houseFunnelDiagnosticDays=0/>
                    <cfset VARIABLES.houseFunnelDaily=[]/>
                    <cflog file="business_ads_v1" type="warning" text="HOUSE traffic diagnostics unavailable."/>
                </cfcatch>
            </cftry>
            <cfset VARIABLES.houseFunnelTrafficDays={}/>
            <cfloop array="#VARIABLES.houseFunnelDaily#" index="houseTrafficDay">
                <cfset VARIABLES.houseFunnelTrafficDays[houseTrafficDay.date]=houseTrafficDay/>
            </cfloop>
            </cfsilent>
            <cfinclude template="banner_house_funnel_results.cfm"/>
        </cfif>
    </cfif>
</section>
