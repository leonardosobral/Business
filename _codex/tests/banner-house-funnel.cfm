<cfscript>
if (createObject('java','java.lang.System').getenv('RUNNERHUB_OFFLINE_CFML_TESTS') != '1') abort;
root=getDirectoryFromPath(getCurrentTemplatePath()) & '../../';
function check(required boolean ok, required string label) {
    if (!ok) throw(message='FAIL: ' & label);
    writeOutput('PASS: ' & label & chr(10));
}
include root & 'portal/includes/banner_dashboard_helpers.cfm';
campaign='28c3eb44-60ec-4745-9128-25969c4172ba';
choices=queryNew('id_banner,nome','varchar,varchar',[{id_banner=campaign,nome='Live!'}]);
f=bannerDashboardFilters({periodo='120',ate='2026-02-28',banner=uCase(campaign)},choices);
check(f.days==120 AND !f.invalidPeriod AND f.fromDate=='2025-11-01' AND f.toDate=='2026-02-28','120 inclusive Brazil dates');
check(!f.invalidBanner AND f.name=='Live!' AND f.banner==campaign,'verified campaign');
check(bannerDashboardFilters({banner='another-account'},choices).invalidBanner,'other account is unavailable');
check(bannerDashboardFilters({periodo='365'},choices).invalidPeriod,'overlong interval');
for (bad in ['2026-02-29','14/12/2026','9999-01-01','-999999999-01-01','<invalid>']) {
    check(bannerDashboardFilters({ate=bad},choices).invalidPeriod,'invalid date ' & bad);
}
check(bannerDashboardFilters({ate=''},choices).until=='','empty end date');
VARIABLES.bannerManagementIsAdmin=true;
VARIABLES.adsAccessCanReviewCampaign=true;
VARIABLES.houseFunnelReady=true;
VARIABLES.houseFunnelTotal={impressions=100,linked_impressions=71,internal_impressions=3,
    raw_clicks=58,linked_clicks=30,internal_clicks=2,unmatched_clicks=26,browser_clicks=6,
    sessions=22,arrivals=19,explicit_arrivals=3,visits=8,copies=4,exits=5,acted=6};
VARIABLES.houseFunnelHistoricalBots=11;
VARIABLES.houseFunnelFiltered=17;
VARIABLES.houseFunnelDiagnosticDays=1;
VARIABLES.houseFunnelStages=[{row_label='<script>Etapa</script>',visits=8,copies=4,exits=5,acted=6}];
VARIABLES.bannerDashboardRows=[{date='2026-02-27'},{date='2026-02-28'}];
asset=duplicate(VARIABLES.houseFunnelTotal);
asset.row_id='piece';
asset.row_label='<img>Banner';
VARIABLES.houseFunnelCreatives=[asset];
VARIABLES.houseFunnelHistoricalBotsByCreative={piece=11};
VARIABLES.houseFunnelFilteredByCreative={piece=17};
dayRow=duplicate(VARIABLES.houseFunnelTotal);
dayRow.row_id='2026-02-28';
VARIABLES.houseFunnelDays={'2026-02-28'=dayRow};
VARIABLES.houseFunnelTrafficDays={'2026-02-28'={historicalBots=11,filtered=17}};
savecontent variable='html' { include root & 'portal/includes/banner_house_funnel_results.cfm'; }
check(find('Etapa',html) AND find('Banner',html) AND !find('<script>',html) AND !find('<img>',html),'escaped stage and asset names');
check(find('11 acessos automatizados',html) AND find('17 requisições',html) AND find('>58<',html),'historical and preventive counts apart');
check(find('27/02/2026',html) AND find('28/02/2026',html) AND find('—',html),'days without receipts and missing diagnostic');
check(find('Copiaram ou saíram',html) AND find('>6<',html),'union by session');
VARIABLES.houseFunnelHistoricalBots=-1;
VARIABLES.houseFunnelFiltered=-1;
savecontent variable='html' { include root & 'portal/includes/banner_house_funnel_results.cfm'; }
check(find('Sem relatório',html) AND find('indisponível',html),'missing reports are unknown');
VARIABLES.bannerManagementIsAdmin=false;
savecontent variable='html' { include root & 'portal/includes/banner_house_funnel_results.cfm'; }
check(!len(trim(html)),'admin only');
writeOutput('HOUSE FUNNEL PASS' & chr(10));
</cfscript>
