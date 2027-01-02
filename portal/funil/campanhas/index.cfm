<cfprocessingdirective pageencoding="utf-8"/>
<cfset VARIABLES.template = "/portal/funil/"/>
<cfinclude template="../../../includes/backend/backend_login.cfm"/>
<cfinclude template="../../../includes/backend/require_admin.cfm"/>
<cfinclude template="../../../includes/backend/require_real_platform_context.cfm"/>
<cfheader name="Cache-Control" value="private, no-store"/>

<cfscript>
    storyCampaigns = queryNew("slug,title,asset_label,starts_at,tracking_started_at,bell_started_at,has_shuffle");
    storyCampaignRow = 0;
    storyError = "";
    storySqlRoot = getDirectoryFromPath(getCurrentTemplatePath()) & "queries/";
    storyOptions = {datasource="runner_dba", timeout=8};
    try {
        storyCampaigns = queryExecute(fileRead(storySqlRoot & "campaigns.sql", "UTF-8"), {}, storyOptions);
        storyFilter = structKeyExists(URL, "campanha") ? URL.campanha : "";
        if (isSimpleValue(storyFilter) && storyCampaigns.recordCount) {
            for (storyIndex = 1; storyIndex <= storyCampaigns.recordCount; storyIndex++) {
                if (!len(storyFilter) || !compare(storyFilter, storyCampaigns.slug[storyIndex])) {
                    storyCampaignRow = storyIndex;
                    break;
                }
            }
        }
        if (storyCampaignRow > 0) {
            storyReport = queryExecute(fileRead(storySqlRoot & "report.sql", "UTF-8"), {
                slug = {value=storyCampaigns.slug[storyCampaignRow], cfsqltype="cf_sql_varchar"}
            }, storyOptions);
        } else if (storyCampaigns.recordCount) {
            cfheader(statuscode=404);
            storyError = "Campanha não encontrada. Escolha uma campanha na lista.";
        }
    } catch (any storyFailure) {
        cfheader(statuscode=503);
        storyError = "Não foi possível consultar os dados. Tente atualizar o painel em instantes.";
        writeLog(type="error", text="Falha ao consultar o funil de campanhas no Business.");
    }
</cfscript>

<!DOCTYPE html>
<cfinclude template="/includes/estrutura/business_html.cfm"/>
<cfinclude template="../../../includes/estrutura/head.cfm"/>
<link rel="stylesheet" href="/portal/funil/campanhas/painel.css?v=20270101-3"/>
<body class="business-body">
    <cfinclude template="../../../includes/estrutura/header.cfm"/>
    <main style="margin-top:-55px"><div class="runpro-main-content">
        <cfinclude template="painel.cfm"/>
    </div></main>
    <cfinclude template="../../../includes/estrutura/footer.cfm"/>
</body>
</html>
