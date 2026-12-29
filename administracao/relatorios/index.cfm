<cfprocessingdirective pageencoding="utf-8"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfheader name="X-Robots-Tag" value="noindex, nofollow"/>
<cfheader name="Referrer-Policy" value="no-referrer"/>
<cfset VARIABLES.template = "/administracao/relatorios/"/>
<cfinclude template="../../includes/backend/backend_login.cfm"/>
<cfinclude template="../../includes/backend/require_admin.cfm"/>
<cfinclude template="../../includes/backend/require_real_platform_context.cfm"/>
<cfset VARIABLES.reportRoot = getDirectoryFromPath(getCurrentTemplatePath())/>
<cfdirectory action="list" directory="#VARIABLES.reportRoot#" name="VARIABLES.reportFolders"
             type="dir" recurse="false" sort="name desc"/>
<cfscript>
VARIABLES.reports = [];
for (reportFolder in VARIABLES.reportFolders) {
    reportSlug = reportFolder.name;
    if (!reFind("^[A-Za-z0-9][A-Za-z0-9_-]*$", reportSlug)) {
        continue;
    }
    reportPath = VARIABLES.reportRoot & reportSlug & "/index.cfm";
    if (!fileExists(reportPath)) {
        continue;
    }

    // Read only static metadata. Never execute a report while building the list.
    reportTitle = replace(replace(reportSlug, "-", " ", "all"), "_", " ", "all");
    reportDescription = "";
    try {
        reportFile = fileOpen(reportPath, "read", "utf-8");
        try {
            reportHead = fileRead(reportFile, 4096);
        } finally {
            fileClose(reportFile);
        }
        titleMatch = reFindNoCase("<title>\s*([^<>##]+?)\s*</title>", reportHead, 1, true);
        if (titleMatch.pos[1] > 0) {
            reportTitle = trim(listFirst(mid(reportHead, titleMatch.pos[2], titleMatch.len[2]), "·"));
        }
        descriptionMatch = reFindNoCase('<meta\s+name="description"\s+content="([^"<>##]+)"', reportHead, 1, true);
        if (descriptionMatch.pos[1] > 0) {
            reportDescription = mid(reportHead, descriptionMatch.pos[2], descriptionMatch.len[2]);
        }
    } catch (any reportReadError) {
        if (!fileExists(reportPath)) {
            continue;
        }
    }
    arrayAppend(VARIABLES.reports, {
        "path" = "/administracao/relatorios/" & reportSlug & "/",
        "title" = reportTitle,
        "description" = reportDescription
    });
}
</cfscript>
<!doctype html>
<cfinclude template="/includes/estrutura/business_html.cfm"/>
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width,initial-scale=1">
    <title>Relatórios · Road Runners Business</title>
    <link rel="stylesheet" href="/assets/css/business-ui.css?v=20261229-1">
    <script>
        // Links compartilhados antes da mudança de endereço do relatório de 2026.
        if (location.hash === '#pendencias' || location.hash === '#todas') {
            location.replace('/administracao/relatorios/ranking-cr-2026/' + location.hash);
        }
    </script>
<link rel="stylesheet" href="/administracao/relatorios/relatorios.css">
<link rel="stylesheet" href="/administracao/relatorios/menu.css?v=3">
    <cfinclude template="/includes/estrutura/theme_head.cfm"/>
</head>
<body>
<cfinclude template="menu.cfm"/>
<main class="wrap">
    <div class="heading">
        <h1>Relatórios</h1>
        <cfif arrayLen(VARIABLES.reports) GT 1>
            <input id="search" type="search" placeholder="Buscar relatório" aria-label="Buscar relatório">
        </cfif>
    </div>
    <cfif arrayLen(VARIABLES.reports)>
        <ul id="reports">
            <cfloop array="#VARIABLES.reports#" index="reportItem">
                <cfoutput>
                <li>
                    <a href="#encodeForHTMLAttribute(reportItem.path)#">
                        <div>
                            <strong>#encodeForHTML(reportItem.title)#</strong>
                            <cfif len(reportItem.description)>
                                <span class="description">#encodeForHTML(reportItem.description)#</span>
                            </cfif>
                        </div>
                        <span class="arrow" aria-hidden="true">→</span>
                    </a>
                </li>
                </cfoutput>
            </cfloop>
        </ul>
        <p id="empty" role="status" hidden>Nenhum relatório encontrado para essa busca.</p>
    <cfelse>
        <p>Ainda não há relatórios publicados.</p>
    </cfif>
</main>
<script>
    const search = document.getElementById('search');
    if (search) {
        const items = [...document.querySelectorAll('#reports li')];
        const normalize = value => value.toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g, '').trim();
        search.addEventListener('input', () => {
            const query = normalize(search.value);
            for (const item of items) {
                item.hidden = !normalize(item.textContent).includes(query);
            }
            document.getElementById('empty').hidden = items.some(item => !item.hidden);
        });
    }
</script>
</body>
</html>
