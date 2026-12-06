<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfheader name="Referrer-Policy" value="no-referrer"/>
<cfset VARIABLES.theme = "dark"/>
<cfset VARIABLES.template = "/administracao/gorunners/"/>
<cfset VARIABLES.goRunnersAdminTab = "onboarding"/>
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
onboardingPath = "/administracao/gorunners/onboarding.cfm";
onboardingAnchor = chr(35) & "gr-onboarding-preview";
onboardingCatalog = new administracao.gorunners.OnboardingCatalog(new ads.gorunners.CommerceClient());
onboardingData = onboardingCatalog.load();
onboardingPreview = onboardingCatalog.loadPreview(onboardingData, URL);
onboardingLocale = onboardingPreview.locale ?: "pt-BR";
switch (onboardingPreview.status) {
    case "invalid": cfheader(statuscode=400); break;
    case "not_found": cfheader(statuscode=404); break;
    case "unavailable": cfheader(statuscode=503); break;
}
</cfscript>
<!doctype html>
<html lang="pt-BR">
<cfinclude template="../../includes/estrutura/head.cfm"/>
<body data-mdb-theme="dark" class="bg-dark-subtle">
    <cfinclude template="../../includes/estrutura/header.cfm"/>
    <main style="margin-top: -55px;">
        <div class="business-page container-fluid px-3 px-md-4">
            <header class="business-page-header d-flex flex-wrap justify-content-between align-items-start gap-2 mb-3">
                <h1 class="business-page-title mb-0">Onboarding do GoRunners</h1>
                <a class="btn btn-sm btn-outline-light" href="https://gorunners.roadrunners.run/admin/onboarding"
                   target="_blank" rel="noopener noreferrer">Abrir onboarding no GoRunners</a>
            </header>
            <cfif onboardingData.status NEQ "ready">
                <p class="alert alert-warning" role="alert">Não foi possível consultar as etapas do GoRunners.
                    <a class="alert-link" href="/administracao/gorunners/onboarding.cfm">Tentar novamente</a></p>
            <cfelse>
                <cfif onboardingPreview.status NEQ "idle">
                    <cfoutput>
                        <section class="business-panel mb-3" id="gr-onboarding-preview" aria-labelledby="gr-onboarding-preview-title">
                            <header class="d-flex flex-wrap justify-content-between align-items-start gap-2 mb-3">
                                <h2 class="h5 mb-0" id="gr-onboarding-preview-title">Prévia da etapa</h2>
                                <a class="btn btn-sm btn-outline-light" href="#encodeForHTMLAttribute(onboardingPath)#">Voltar às etapas</a>
                            </header>
                            <cfif onboardingPreview.status EQ "ready">
                                <nav class="nav business-tabs mb-3" aria-label="Idioma da prévia">
                                    <cfloop array="#onboardingPreview.locales#" item="previewOption">
                                        <a class="nav-link<cfif previewOption.id EQ onboardingLocale> active</cfif>"
                                            href="#encodeForHTMLAttribute(onboardingPath & "?etapa=" & onboardingPreview.id & "&idioma=" & previewOption.id & onboardingAnchor)#"
                                            <cfif previewOption.id EQ onboardingLocale>aria-current="page"</cfif>>#encodeForHTML(previewOption.label)#</a>
                                    </cfloop>
                                </nav>
                                <h3 class="h6" lang="#encodeForHTMLAttribute(onboardingPreview.titleLanguage)#">#encodeForHTML(onboardingPreview.title)#</h3>
                                <cfif onboardingPreview.titleFallback AND onboardingPreview.contentFallback>
                                    <p class="small text-body-secondary">Título e texto exibidos em português.</p>
                                <cfelseif onboardingPreview.titleFallback>
                                    <p class="small text-body-secondary">Título exibido em português.</p>
                                <cfelseif onboardingPreview.contentFallback>
                                    <p class="small text-body-secondary">Texto exibido em português.</p>
                                </cfif>
                                <cfif len(trim(onboardingPreview.content))>
                                    <div class="text-break" style="white-space: pre-wrap" data-gorunners-onboarding-copy lang="#encodeForHTMLAttribute(onboardingPreview.contentFallback ? "pt-BR" : onboardingLocale)#">#encodeForHTML(onboardingPreview.content)#</div>
                                <cfelse>
                                    <p class="text-body-secondary">Nenhum texto para esta etapa.</p>
                                </cfif>
                                <cfif len(onboardingPreview.media) OR len(onboardingPreview.action)>
                                    <dl class="row small mt-3 mb-0">
                                        <cfif len(onboardingPreview.media)>
                                            <dt class="col-sm-3">Mídia cadastrada</dt><dd class="col-sm-9">#encodeForHTML(onboardingPreview.media)#</dd>
                                        </cfif>
                                        <cfif len(onboardingPreview.action)>
                                            <dt class="col-sm-3">Ação na etapa</dt><dd class="col-sm-9">#encodeForHTML(onboardingPreview.action)#</dd>
                                        </cfif>
                                    </dl>
                                </cfif>
                            <cfelseif onboardingPreview.status EQ "invalid">
                                <p class="alert alert-warning mb-0" role="alert">Selecione uma etapa e um idioma válidos.</p>
                            <cfelseif onboardingPreview.status EQ "not_found">
                                <p class="alert alert-warning mb-0" role="alert">A etapa selecionada está indisponível para prévia.</p>
                            <cfelse>
                                <p class="alert alert-warning mb-0" role="alert">Não foi possível consultar a prévia.
                                    <a class="alert-link" href="#encodeForHTMLAttribute(onboardingPath & "?etapa=" & onboardingPreview.id & "&idioma=" & onboardingLocale & onboardingAnchor)#">Tentar novamente</a></p>
                            </cfif>
                        </section>
                    </cfoutput>
                </cfif>
                <section class="business-panel mb-3" aria-labelledby="gr-onboarding-steps">
                    <h2 class="h5 mb-3" id="gr-onboarding-steps">Etapas do onboarding</h2>
                    <cfif arrayLen(onboardingData.steps)>
                        <div class="table-responsive" role="region" aria-label="Etapas cadastradas" tabindex="0">
                            <table class="table table-sm business-table align-middle mb-0">
                                <thead><tr><th scope="col">Ordem</th><th scope="col">Etapa</th><th scope="col">Situação</th>
                                    <th scope="col">Idiomas cadastrados</th><th scope="col">Mídia</th><th scope="col">Ação na etapa</th>
                                    <th scope="col">Prévia</th></tr></thead>
                                <tbody><cfoutput><cfloop from="1" to="#arrayLen(onboardingData.steps)#" index="onboardingPosition">
                                    <cfset onboardingStep = onboardingData.steps[onboardingPosition]/>
                                    <tr>
                                        <td class="text-nowrap">#numberFormat(onboardingPosition, "0")#</td>
                                        <th scope="row">#encodeForHTML(onboardingStep.title)#</th>
                                        <td><cfif onboardingStep.active><span class="badge text-bg-success">Ativa</span>
                                            <cfelse><span class="badge text-bg-secondary">Inativa</span></cfif></td>
                                        <td>#encodeForHTML(len(onboardingStep.languages) ? onboardingStep.languages : "—")#</td>
                                        <td>#encodeForHTML(len(onboardingStep.media) ? onboardingStep.media : "—")#</td>
                                        <td>#encodeForHTML(len(onboardingStep.action) ? onboardingStep.action : "—")#</td>
                                        <td><cfif onboardingStep.active AND len(onboardingStep.id)>
                                            <cfset onboardingPreviewCurrent = onboardingPreview.status EQ "ready" AND onboardingStep.id EQ onboardingPreview.id/>
                                            <a class="btn btn-sm <cfif onboardingPreviewCurrent>btn-warning<cfelse>btn-outline-light</cfif>"
                                                href="#encodeForHTMLAttribute(onboardingPath & "?etapa=" & onboardingStep.id & "&idioma=" & onboardingLocale & onboardingAnchor)#"
                                                aria-label="#encodeForHTMLAttribute("Ver prévia de " & onboardingStep.title)#"
                                                <cfif onboardingPreviewCurrent>aria-current="page"</cfif>>Abrir</a>
                                            <cfelse>—</cfif>
                                        </td>
                                    </tr>
                                </cfloop></cfoutput></tbody>
                            </table>
                        </div>
                    <cfelse>
                        <p class="small text-muted mb-0">Nenhuma etapa cadastrada.</p>
                    </cfif>
                </section>
            </cfif>
        </div>
    </main>
    <cfinclude template="../../includes/estrutura/footer.cfm"/>
    <cfif onboardingPreview.status EQ "ready" AND len(trim(onboardingPreview.content))>
        <script src="/estudo/assets/vendor/marked.js" defer></script>
        <script src="/assets/js/gorunners-onboarding-preview.js?v=1" defer></script>
    </cfif>
</body>
</html>
