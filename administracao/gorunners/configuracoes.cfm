<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfheader name="Referrer-Policy" value="no-referrer"/>
<cfset VARIABLES.theme = "dark"/>
<cfset VARIABLES.template = "/administracao/gorunners/"/>
<cfset VARIABLES.goRunnersAdminTab = "configuracoes"/>
<cfif NOT listFindNoCase("GET,HEAD", CGI.request_method)>
    <cfheader name="Allow" value="GET, HEAD"/><cfheader statuscode="405"/><cfabort/>
</cfif>
<cfinclude template="../../includes/backend/backend_login.cfm"/>
<cfinclude template="../../includes/backend/require_admin.cfm"/>
<cfinclude template="../../includes/backend/gorunners_admin_access.cfm"/>
<cfif NOT VARIABLES.goRunnersAdminAllowed>
    <cfheader statuscode="403"/><cfcontent reset="true" type="text/plain; charset=utf-8"/>A administração do GoRunners está disponível no contexto global do Business.<cfabort/>
</cfif>
<cfscript>
grSettings = {status="unavailable"};
try {
    grSettings = new administracao.gorunners.SystemSettings(new ads.gorunners.CommerceClient()).load();
} catch (any unavailable) {}

grSettingsPath = "/administracao/gorunners/configuracoes.cfm";
grSettingsTab = URL.aba ?: "app";
grRegistrationMode = grSettings.status EQ "ready" ? (grSettings.platform.registration_mode ?: "") : "";
grShowInvitations = grRegistrationMode NEQ "open";
if (!isSimpleValue(grSettingsTab) || !listFind("app,convites,notificacoes,airrun", grSettingsTab)
    || (grSettingsTab EQ "convites" && !grShowInvitations)) grSettingsTab = "app";
grSettingsTabs = [
    {key="app", label="Aplicativo", url=grSettingsPath},
    {key="convites", label="Convites", url=grSettingsPath & "?aba=convites"},
    {key="notificacoes", label="Notificações", url=grSettingsPath & "?aba=notificacoes"},
    {key="airrun", label="AirRun", url=grSettingsPath & "?aba=airrun"}
];

grSettingsLocale = createObject("java", "java.util.Locale").forLanguageTag("pt-BR");
grSettingsNumber = createObject("java", "java.text.NumberFormat").getNumberInstance(grSettingsLocale);
grSettingsNumber.setMaximumFractionDigits(javaCast("int", 12));
grSystemLimits = {
    convites={title="Parâmetros de convites", fields=[
        {key="per_user", name="Convites ao se cadastrar", unit=" convites"},
        {key="validity_days", name="Validade do link de convite", unit=" dias"},
        {key="streak_days", name="Dias consecutivos para ganhar um convite extra", unit=" dias"},
        {key="max_unused", name="Máximo de convites não utilizados por usuário", unit=" convites"}
    ]},
    notificacoes={title="Limites diários por usuário", fields=[
        {key="push_per_day", name="Notificações no celular (push)", unit=" por dia"},
        {key="in_app_per_day", name="Notificações dentro do aplicativo", unit=" por dia"},
        {key="email_per_day", name="Notificações por e-mail", unit=" por dia"}
    ]}
};
grAirRunGroups = [
    {id="camera", title="Câmera", fields=[
        {key="follow_zoom", name="Zoom adicional ao acompanhar a corrida", unit=" níveis"},
        {key="follow_pitch", name="Inclinação da câmera", unit="°"}
    ]},
    {id="video", title="Duração e deslocamento", fields=[
        {key="speed_ms_per_km", name="Fator de duração do deslocamento", unit=" ms/√km"},
        {key="duration_min_s", name="Duração mínima do vídeo", unit=" s"},
        {key="duration_max_s", name="Duração máxima do trecho da corrida", unit=" s"}
    ]}
];
grAirRunHud = [
    {key="logo", name="Logotipo"}, {key="title", name="Título e data"},
    {key="top_stats", name="Estatísticas no topo"}, {key="owner", name="Atleta"},
    {key="big_dist", name="Distância em destaque"},
    {key="bottom_stats", name="Estatísticas no rodapé"}
];
</cfscript>
<!doctype html>
<html lang="pt-BR">
<cfinclude template="../../includes/estrutura/head.cfm"/>
<body data-mdb-theme="dark" class="bg-dark-subtle">
    <cfinclude template="../../includes/estrutura/header.cfm"/>
    <main style="margin-top: -55px;">
        <div class="business-page container-fluid px-3 px-md-4">
            <header class="business-page-header d-flex flex-wrap justify-content-between align-items-start gap-2 mb-3">
                <h1 class="business-page-title mb-0">Configurações do GoRunners</h1>
                <a class="btn btn-sm btn-outline-light" href="https://gorunners.roadrunners.run/admin/rules"
                    target="_blank" rel="noopener noreferrer">Abrir configurações no GoRunners</a>
            </header>
            <cfoutput>
                <nav class="nav business-tabs mb-3" aria-label="Configurações do GoRunners">
                    <cfloop array="#grSettingsTabs#" item="grSettingTab">
                        <cfif grSettingTab.key NEQ "convites" OR grShowInvitations>
                            <a class="nav-link<cfif grSettingsTab EQ grSettingTab.key> active</cfif>"
                                href="#encodeForHTMLAttribute(grSettingTab.url)#"<cfif grSettingsTab EQ grSettingTab.key> aria-current="page"</cfif>>#encodeForHTML(grSettingTab.label)#</a>
                        </cfif>
                    </cfloop>
                </nav>
                <cfif grSettings.status NEQ "ready">
                    <p class="alert alert-warning" role="alert">Não foi possível consultar as configurações do GoRunners.
                        <a class="alert-link" href="#encodeForHTMLAttribute(grSettingsPath & "?aba=" & grSettingsTab)#">Tentar novamente</a></p>
                <cfelseif grSettingsTab EQ "app">
                    <section class="business-panel mb-3" aria-labelledby="gr-settings-app">
                        <h2 class="h5 mb-3" id="gr-settings-app">Aplicativo</h2>
                        <dl class="row mb-0">
                            <div class="col-12 col-sm-6">
                                <dt>Versão publicada</dt>
                                <dd class="mb-3 mb-sm-0">
                                    <cfif len(grSettings.version)>#encodeForHTML(grSettings.version)#
                                        <cfif grSettings.platform.is_beta ?: false><span class="badge text-bg-warning ms-1">Beta</span></cfif>
                                    <cfelse><span class="text-muted">Sem versão informada</span></cfif>
                                </dd>
                            </div>
                            <div class="col-12 col-sm-6">
                                <dt>Modo de cadastro</dt>
                                <dd class="mb-0">
                                    <cfif grRegistrationMode EQ "invite_only">Somente por convite
                                    <cfelseif grRegistrationMode EQ "open">Aberto a qualquer pessoa
                                    <cfelse><span class="text-muted">Sem valor informado</span></cfif>
                                </dd>
                            </div>
                        </dl>
                    </section>
                <cfelseif grSettingsTab EQ "convites" OR grSettingsTab EQ "notificacoes">
                    <cfset grLimitGroup = grSystemLimits[grSettingsTab]/>
                    <cfset grLimits = grSettingsTab EQ "convites" ? grSettings.invitations : grSettings.notifications/>
                    <section class="business-panel mb-3" aria-labelledby="gr-settings-limits">
                        <h2 class="h5 mb-3" id="gr-settings-limits">#encodeForHTML(grLimitGroup.title)#</h2>
                        <dl class="row mb-0">
                            <cfloop array="#grLimitGroup.fields#" item="grSettingField">
                                <div class="col-12 col-sm-6">
                                    <dt>#encodeForHTML(grSettingField.name)#</dt>
                                    <dd>
                                        <cfif structKeyExists(grLimits, grSettingField.key)>
                                            #encodeForHTML(grSettingsNumber.format(javaCast("double", grLimits[grSettingField.key])) & grSettingField.unit)#
                                        <cfelse><span class="text-muted">Sem valor informado</span></cfif>
                                    </dd>
                                </div>
                            </cfloop>
                        </dl>
                    </section>
                <cfelse>
                    <section aria-labelledby="gr-settings-airrun">
                        <h2 class="h5" id="gr-settings-airrun">AirRun</h2>
                        <div class="row g-3">
                            <cfloop array="#grAirRunGroups#" item="grAirRunGroup">
                                <div class="col-12 col-md-6 col-xl-4">
                                    <section class="business-panel h-100" aria-labelledby="gr-airrun-#grAirRunGroup.id#">
                                        <h3 class="h6 mb-3" id="gr-airrun-#grAirRunGroup.id#">#encodeForHTML(grAirRunGroup.title)#</h3>
                                        <dl class="mb-0">
                                            <cfloop array="#grAirRunGroup.fields#" item="grSettingField">
                                                <dt>#encodeForHTML(grSettingField.name)#</dt>
                                                <dd>
                                                    <cfif structKeyExists(grSettings.airrun, grSettingField.key)>
                                                        #encodeForHTML(grSettingsNumber.format(javaCast("double", grSettings.airrun[grSettingField.key])) & grSettingField.unit)#
                                                    <cfelse><span class="text-muted">Sem valor informado</span></cfif>
                                                </dd>
                                            </cfloop>
                                        </dl>
                                    </section>
                                </div>
                            </cfloop>
                            <div class="col-12 col-md-6 col-xl-4">
                                <section class="business-panel h-100" aria-labelledby="gr-airrun-hud">
                                    <h3 class="h6 mb-3" id="gr-airrun-hud">Elementos na tela (HUD)</h3>
                                    <dl class="mb-0">
                                        <cfloop array="#grAirRunHud#" item="grSettingField">
                                            <dt>#encodeForHTML(grSettingField.name)#</dt>
                                            <dd>
                                                <cfif structKeyExists(grSettings.hud, grSettingField.key)>
                                                    #grSettings.hud[grSettingField.key] ? "Ativado" : "Desativado"#
                                                <cfelse><span class="text-muted">Sem valor informado</span></cfif>
                                            </dd>
                                        </cfloop>
                                    </dl>
                                </section>
                            </div>
                        </div>
                    </section>
                </cfif>
            </cfoutput>
        </div>
    </main>
    <cfinclude template="../../includes/estrutura/footer.cfm"/>
</body>
</html>
