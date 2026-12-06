<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfheader name="Referrer-Policy" value="no-referrer"/>
<cfset VARIABLES.theme="dark"/>
<cfset VARIABLES.template="/administracao/gorunners/"/>
<cfset VARIABLES.goRunnersAdminTab="pessoas"/>
<cfif NOT listFindNoCase("GET,HEAD", CGI.request_method)>
    <cfheader name="Allow" value="GET, HEAD"/><cfheader statuscode="405"/><cfabort/>
</cfif>
<cfinclude template="../../includes/backend/backend_login.cfm"/>
<cfinclude template="../../includes/backend/require_admin.cfm"/>
<cfinclude template="../../includes/backend/gorunners_admin_access.cfm"/>
<cfif NOT VARIABLES.goRunnersAdminAllowed>
    <cfheader statuscode="403"/><cfcontent reset="true" type="text/plain; charset=utf-8"/>A lista de usuários do GoRunners está disponível no contexto global do Business.<cfabort/>
</cfif>
<cfscript>
try {
    grPeople=new administracao.gorunners.PeopleDirectory(new ads.gorunners.CommerceClient()).load(url);
} catch (any unavailable) {
    grPeople={status="unavailable",filters={page=1,q="",role="",level="",hasStrikes=false,accessBlocked=false}};
}
grPeopleFilters=grPeople.filters;
grProfilesAvailable=false;
if (grPeople.profilesAvailable ?: false) {
    grPeopleProof=new administracao.gorunners.BusinessActorProof();
    grProfilesAvailable=!structIsEmpty(grPeopleProof.verifiedActor(SESSION,REQUEST.businessIdentity)) && grPeopleProof.ready();
}
grPeopleRoles=[{id="",label="Todos"},{id="admin",label="Administradores"},{id="user",label="Usuários"}];
grPeopleLevels=[{id="",label="Todos"},{id="iniciante",label="Iniciante"},{id="intermediario",label="Intermediário"},{id="avancado",label="Avançado"},{id="elite",label="Elite"}];
grPeopleNext="/administracao/gorunners/pessoas.cfm?q=" & encodeForURL(grPeopleFilters.q) & "&papel=" & grPeopleFilters.role & "&nivel=" & grPeopleFilters.level
    & (grPeopleFilters.hasStrikes ? "&alertas=1" : "") & (grPeopleFilters.accessBlocked ? "&bloqueados=1" : "") & "&pagina=";
</cfscript>
<!doctype html>
<html lang="pt-BR">
<cfinclude template="../../includes/estrutura/head.cfm"/>
<body data-mdb-theme="dark" class="bg-dark-subtle">
    <cfinclude template="../../includes/estrutura/header.cfm"/>
    <main style="margin-top:-55px">
        <div class="container-fluid px-3 px-md-4 business-page">
            <header class="business-page-header d-flex flex-wrap justify-content-between align-items-start gap-2 mb-3">
                <h1 class="business-page-title mb-0">Usuários do GoRunners</h1>
                <a class="btn btn-outline-light btn-sm" href="https://gorunners.roadrunners.run/admin/users" target="_blank" rel="noopener noreferrer">Abrir gestão no GoRunners</a>
            </header>
            <cfoutput>
            <form class="business-panel p-3 d-flex flex-wrap align-items-end gap-3 mb-3" method="get" action="/administracao/gorunners/pessoas.cfm">
                <div class="flex-grow-1">
                    <label for="gr-people-q" class="form-label mb-1">Buscar por nome, usuário ou cidade</label>
                    <input name="q" id="gr-people-q" type="search" class="form-control" maxlength="100" value="#encodeForHTMLAttribute(grPeopleFilters.q)#"/>
                </div>
                <div>
                    <label for="gr-people-role" class="form-label mb-1">Papel</label>
                    <select name="papel" id="gr-people-role" class="form-select">
                        <cfloop array="#grPeopleRoles#" item="grPeopleOption"><option value="#grPeopleOption.id#"<cfif grPeopleFilters.role EQ grPeopleOption.id> selected</cfif>>#grPeopleOption.label#</option></cfloop>
                    </select>
                </div>
                <div>
                    <label for="gr-people-level" class="form-label mb-1">Nível</label>
                    <select name="nivel" id="gr-people-level" class="form-select">
                        <cfloop array="#grPeopleLevels#" item="grPeopleOption"><option value="#grPeopleOption.id#"<cfif grPeopleFilters.level EQ grPeopleOption.id> selected</cfif>>#grPeopleOption.label#</option></cfloop>
                    </select>
                </div>
                <div class="mb-1">
                    <div class="form-check"><input class="form-check-input" type="checkbox" id="gr-people-strikes" name="alertas" value="1"<cfif grPeopleFilters.hasStrikes> checked</cfif>/><label class="form-check-label" for="gr-people-strikes">Com alertas ou denúncias confirmadas</label></div>
                    <div class="form-check"><input class="form-check-input" type="checkbox" id="gr-people-blocked" name="bloqueados" value="1"<cfif grPeopleFilters.accessBlocked> checked</cfif>/><label class="form-check-label" for="gr-people-blocked">Com acesso bloqueado</label></div>
                </div>
                <button class="btn btn-sm btn-warning mb-1" type="submit">Filtrar</button>
            </form>
            <cfif grPeople.status EQ "ready">
                <section class="business-panel p-3" aria-labelledby="gr-people-results">
                    <h2 class="h5" id="gr-people-results">Usuários encontrados <span class="text-muted small">#lsNumberFormat(grPeople.total,",0","pt_BR")#</span></h2>
                    <cfif arrayLen(grPeople.rows)>
                        <div class="table-responsive"><table class="table table-sm business-table align-middle mb-0">
                            <thead><tr><th scope="col">Usuário</th><th scope="col">Papel e nível</th><th scope="col">Situação</th><th scope="col" class="text-end">Atividades</th><th scope="col" class="text-end">Áreas</th><th scope="col">Última atividade</th></tr></thead>
                            <tbody><cfloop array="#grPeople.rows#" item="grPerson">
                                <tr><th scope="row"><a href="https://gorunners.roadrunners.run/admin/users/#encodeForURL(grPerson.profileId)#" target="_blank" rel="noopener noreferrer">#encodeForHTML(grPerson.name ?: (grPerson.username ?: "Usuário"))#</a>
                                    <cfif len(grPerson.username) AND compare(grPerson.name,grPerson.username) NEQ 0><span class="d-block text-muted small">@#encodeForHTML(grPerson.username)#</span></cfif>
                                    <cfif grProfilesAvailable><a class="d-block small" href="/administracao/gorunners/perfil-usuario.cfm?id=#encodeForURL(grPerson.profileId)#">Perfil operacional</a></cfif>
                                    <cfif len(grPerson.city)><span class="d-block text-muted small">#encodeForHTML(grPerson.city)#</span></cfif></th>
                                    <td>#grPerson.role#<span class="d-block text-muted small">#grPerson.level#</span></td>
                                    <td>
                                        <cfif grPerson.blocked><span class="text-danger">Acesso bloqueado</span><cfelseif grPerson.importBlocked><span class="text-warning">Importação bloqueada</span><cfelse>Regular</cfif>
                                        <cfif grPerson.strikes GT 0><span class="d-block small">#lsNumberFormat(grPerson.strikes,",0","pt_BR")# ocorrências ativas</span></cfif>
                                    </td>
                                    <td class="text-end">#lsNumberFormat(grPerson.activities,",0","pt_BR")#</td><td class="text-end">#lsNumberFormat(grPerson.areas,",0","pt_BR")#</td>
                                    <td>#encodeForHTML(grPerson.lastActivity ?: "—")#</td></tr>
                            </cfloop></tbody>
                        </table></div>
                    <cfelse><p class="small text-muted mb-0">Nenhum usuário encontrado nesta página.</p></cfif>
                    <cfif grPeopleFilters.page GT 1 OR grPeople.pages GT grPeopleFilters.page>
                        <nav class="d-flex align-items-center flex-wrap gap-2 mt-3" aria-label="Páginas de usuários do GoRunners">
                            <cfif grPeopleFilters.page GT 1><a class="btn btn-sm btn-outline-light" href="#encodeForHTMLAttribute(grPeopleNext & (grPeopleFilters.page-1))#">Anterior</a></cfif>
                            <span class="small text-muted">Página #grPeopleFilters.page#</span>
                            <cfif grPeopleFilters.page LT grPeople.pages AND grPeopleFilters.page LT 9999><a class="btn btn-sm btn-outline-light" href="#encodeForHTMLAttribute(grPeopleNext & (grPeopleFilters.page+1))#">Próxima</a></cfif>
                        </nav>
                    </cfif>
                </section>
            <cfelse>
                <p class="alert alert-warning" role="alert">Não foi possível consultar os usuários do GoRunners.</p>
            </cfif>
            </cfoutput>
        </div>
    </main>
    <cfinclude template="../../includes/estrutura/footer.cfm"/>
</body>
</html>
