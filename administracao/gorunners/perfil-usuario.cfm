<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfheader name="Referrer-Policy" value="no-referrer"/>
<cfset VARIABLES.theme = "dark"/>
<cfset VARIABLES.template = "/administracao/gorunners/"/>
<cfset VARIABLES.goRunnersAdminTab = "pessoas"/>
<cfif NOT listFindNoCase("GET,HEAD", CGI.request_method)>
    <cfheader name="Allow" value="GET, HEAD"/><cfheader statuscode="405"/><cfabort/>
</cfif>
<cfinclude template="../../includes/backend/backend_login.cfm"/>
<cfinclude template="../../includes/backend/require_admin.cfm"/>
<cfinclude template="../../includes/backend/gorunners_admin_access.cfm"/>
<cfif NOT VARIABLES.goRunnersAdminAllowed>
    <cfheader statuscode="403"/><cfcontent reset="true" type="text/plain; charset=utf-8"/>O perfil do GoRunners está disponível no contexto global do Business.<cfabort/>
</cfif>
<cfscript>
grProfile = {status="unavailable"};
try {
    grProfileActor = new administracao.gorunners.BusinessActorProof().verifiedActor(SESSION, REQUEST.businessIdentity);
    if (structIsEmpty(grProfileActor)) {
        grProfile = {status="forbidden"};
    } else {
        grProfile = new administracao.gorunners.PeopleProfile(new ads.gorunners.CommerceClient()).load(url.id ?: "", grProfileActor);
    }
} catch (any unavailable) {}
grProfileMessages = {
    not_found={code=404, text="Perfil do GoRunners não encontrado."},
    forbidden={code=403, text="Sua conta não tem permissão para consultar este perfil do GoRunners."},
    unavailable={code=503, text="Não foi possível consultar o perfil do GoRunners agora."}
};
if (grProfile.status NEQ "ready") cfheader(statuscode=grProfileMessages[grProfile.status].code);
</cfscript>
<!doctype html>
<html lang="pt-BR">
<cfinclude template="../../includes/estrutura/head.cfm"/>
<body data-mdb-theme="dark" class="bg-dark-subtle">
    <cfinclude template="../../includes/estrutura/header.cfm"/>
    <main style="margin-top: -55px;">
        <div class="business-page container-fluid px-3 px-md-4">
            <cfoutput>
                <header class="business-page-header d-flex flex-wrap gap-2 justify-content-between align-items-start mb-3">
                    <h1 class="business-page-title mb-0">Perfil operacional do GoRunners</h1>
                    <div class="d-flex flex-wrap gap-2">
                        <a class="btn btn-sm btn-outline-light" href="/administracao/gorunners/pessoas.cfm">Voltar aos usuários</a>
                        <cfif grProfile.status EQ "ready">
                            <a class="btn btn-sm btn-outline-light" href="https://gorunners.roadrunners.run/admin/users/#encodeForURL(grProfile.id)#"
                                target="_blank" rel="noopener noreferrer">Abrir no GoRunners</a>
                        </cfif>
                    </div>
                </header>
                <cfif grProfile.status NEQ "ready">
                    <p class="alert alert-warning" role="alert">#encodeForHTML(grProfileMessages[grProfile.status].text)#</p>
                <cfelse>
                    <div class="row g-3 mb-3">
                        <div class="col-12 col-lg-6">
                            <section class="business-panel h-100" aria-labelledby="gr-profile-account">
                                <h2 class="h5 mb-3" id="gr-profile-account">Conta</h2>
                                <dl class="row g-3 mb-0">
                                    <div class="col-6"><dt>Papel</dt><dd class="mb-0">#encodeForHTML(grProfile.account.role)#</dd></div>
                                    <div class="col-6"><dt>Nível</dt><dd class="mb-0">#encodeForHTML(grProfile.account.level)#</dd></div>
                                    <div class="col-6">
                                        <dt>Acesso</dt>
                                        <dd class="mb-0<cfif grProfile.account.accessBlocked> text-danger</cfif>">#grProfile.account.accessBlocked ? "Bloqueado" : "Liberado"#</dd>
                                    </div>
                                    <div class="col-6">
                                        <dt>Importação</dt>
                                        <dd class="mb-0<cfif grProfile.account.importBlocked> text-warning</cfif>">#grProfile.account.importBlocked ? "Bloqueada" : "Liberada"#</dd>
                                    </div>
                                    <div class="col-6">
                                        <dt>Cadastro</dt>
                                        <dd class="mb-0"><time datetime="#encodeForHTMLAttribute(grProfile.account.created.iso)#">#encodeForHTML(grProfile.account.created.label)#</time></dd>
                                    </div>
                                    <div class="col-6">
                                        <dt>Validade do nível</dt>
                                        <dd class="mb-0">
                                            <cfif structIsEmpty(grProfile.account.levelExpires)>Sem data de expiração
                                            <cfelse><time datetime="#encodeForHTMLAttribute(grProfile.account.levelExpires.iso)#">#encodeForHTML(grProfile.account.levelExpires.label)#</time></cfif>
                                        </dd>
                                    </div>
                                </dl>
                            </section>
                        </div>
                        <div class="col-12 col-lg-6">
                            <section class="business-panel h-100" aria-labelledby="gr-profile-grant">
                                <h2 class="h5 mb-3" id="gr-profile-grant">Concessão de nível</h2>
                                <cfif structIsEmpty(grProfile.grant)>
                                    <p class="text-muted mb-0">Sem concessão ativa.</p>
                                <cfelse>
                                    <dl class="row g-3 mb-0">
                                        <div class="col-6"><dt>Tipo</dt><dd class="mb-0">#encodeForHTML(grProfile.grant.type)#</dd></div>
                                        <div class="col-6"><dt>Nível</dt><dd class="mb-0">#encodeForHTML(grProfile.grant.level)#</dd></div>
                                        <div class="col-6">
                                            <dt>Início</dt>
                                            <dd class="mb-0"><time datetime="#encodeForHTMLAttribute(grProfile.grant.starts.iso)#">#encodeForHTML(grProfile.grant.starts.label)#</time></dd>
                                        </div>
                                        <div class="col-6">
                                            <dt>Expiração</dt>
                                            <dd class="mb-0">
                                                <cfif structIsEmpty(grProfile.grant.expires)>Sem data de expiração
                                                <cfelse><time datetime="#encodeForHTMLAttribute(grProfile.grant.expires.iso)#">#encodeForHTML(grProfile.grant.expires.label)#</time></cfif>
                                            </dd>
                                        </div>
                                    </dl>
                                </cfif>
                            </section>
                        </div>
                    </div>
                    <section class="mb-3" aria-labelledby="gr-profile-stats">
                        <h2 class="h5" id="gr-profile-stats">Atividades e ocorrências</h2>
                        <dl class="business-kpi-grid mb-2">
                            <div class="business-kpi"><dt class="business-label">Atividades</dt><dd class="business-kpi-value mb-0">#lsNumberFormat(grProfile.stats.activities, ",0", "pt_BR")#</dd></div>
                            <div class="business-kpi"><dt class="business-label">Atividades ignoradas</dt><dd class="business-kpi-value mb-0">#lsNumberFormat(grProfile.stats.ignored, ",0", "pt_BR")#</dd></div>
                            <div class="business-kpi"><dt class="business-label">Áreas</dt><dd class="business-kpi-value mb-0">#lsNumberFormat(grProfile.stats.areas, ",0", "pt_BR")#</dd></div>
                            <div class="business-kpi"><dt class="business-label">Ocorrências ativas</dt><dd class="business-kpi-value mb-0">#lsNumberFormat(grProfile.stats.strikes, ",0", "pt_BR")#</dd></div>
                        </dl>
                        <p class="small text-muted mb-0">Última atividade
                            <cfif structIsEmpty(grProfile.stats.lastActivity)> não registrada
                            <cfelse> em <time datetime="#encodeForHTMLAttribute(grProfile.stats.lastActivity.iso)#">#encodeForHTML(grProfile.stats.lastActivity.label)#</time></cfif>.
                        </p>
                    </section>
                    <p class="small text-muted mb-0">Horários de Brasília.</p>
                </cfif>
            </cfoutput>
        </div>
    </main>
    <cfinclude template="../../includes/estrutura/footer.cfm"/>
</body>
</html>
