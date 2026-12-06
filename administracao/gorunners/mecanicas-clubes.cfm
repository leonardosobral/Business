<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfset VARIABLES.theme="dark"/>
<cfset VARIABLES.template="/administracao/gorunners/"/>
<cfset VARIABLES.goRunnersAdminTab="mecanicas-clubes"/>
<cfif NOT listFindNoCase("GET,HEAD,POST", CGI.request_method)>
    <cfheader name="Allow" value="GET, HEAD, POST"/><cfheader statuscode="405"/><cfabort/>
</cfif>
<cfinclude template="../../includes/backend/backend_login.cfm"/>
<cfinclude template="../../includes/backend/require_admin.cfm"/>
<cfinclude template="../../includes/backend/gorunners_admin_access.cfm"/>
<cfif NOT VARIABLES.goRunnersAdminAllowed>
    <cfheader statuscode="403"/><cfcontent reset="true" type="text/plain; charset=utf-8"/>As mecânicas de clubes do GoRunners estão disponíveis no contexto global do Business.<cfabort/>
</cfif>
<cfscript>
mechanicsPage="/administracao/gorunners/mecanicas-clubes.cfm";
mechanicsPost=cgi.request_method EQ "POST";
mechanicsGet=cgi.request_method EQ "GET";
mechanicsActor={};
mechanicsClub={};
mechanicsReview={};
mechanicsConfirmed={};
mechanicsRedirect="";
mechanicsFormToken="";
mechanicsError="";
mechanicsNotice="";
mechanicsEditReady=false;
clubMechanics={status="unavailable",term=""};
try {
    mechanicsApi=new ads.gorunners.CommerceClient();
    mechanicsReader=new administracao.gorunners.ClubMechanics(mechanicsApi);
    if (!mechanicsPost) {
        clubMechanics=mechanicsReader.load(url.q ?: "");
        mechanicsQuery=len(clubMechanics.term) ? "?q=" & encodeForURL(clubMechanics.term) : "";
        mechanicsClubLink=mechanicsPage & mechanicsQuery & (len(mechanicsQuery) ? "&" : "?") & "editar=";
    }
    mechanicsProof=new administracao.gorunners.BusinessActorProof();
    mechanicsChanges=new administracao.gorunners.ClubMechanicChanges(mechanicsApi,mechanicsReader,mechanicsProof);
    mechanicsActor=mechanicsProof.verifiedActor(session,request.businessIdentity);
    mechanicsEditReady=!structIsEmpty(mechanicsActor) && mechanicsProof.ready();
    if (mechanicsEditReady) mechanicsTokenName="gorunners-club-mechanics-" & mechanicsActor.id;
    if (mechanicsPost) {
        if (!mechanicsEditReady || !isSimpleValue(form.csrf ?: "")
            || !csrfVerifyToken(form.csrf ?: "",mechanicsTokenName)) {
            cfheader(statuscode=403);
            writeOutput("Atualize a página para continuar.");
            abort;
        }
        if (!isSimpleValue(form.acao ?: "") || compare(form.acao ?: "","confirmar") NEQ 0) {
            cfheader(statuscode=400);
            writeOutput("Ação inválida.");
            abort;
        }
        lock scope="session" type="exclusive" timeout=5 {
            mechanicsTicket=session.businessGoRunnersMechanicsReview ?: {};
            if (structKeyExists(mechanicsTicket,"snapshot") && mechanicsTicket.actor.id EQ mechanicsActor.id
                && compare(mechanicsTicket.actor.sub,mechanicsActor.sub) EQ 0 && mechanicsTicket.expires GT now()
                && isSimpleValue(form.nonce ?: "") && compare(form.nonce ?: "",mechanicsTicket.nonce) EQ 0) {
                mechanicsConfirmed=mechanicsTicket;
                structDelete(session,"businessGoRunnersMechanicsReview");
            }
        }
        if (structIsEmpty(mechanicsConfirmed)) {
            throw(type="ClubMechanics.Input",message="A revisão expirou ou já foi usada. Abra a mecânica novamente.");
        }
        mechanicsChanges.save(mechanicsConfirmed.snapshot,mechanicsActor,mechanicsConfirmed.nonce);
        lock scope="session" type="exclusive" timeout=5 {
            session.businessGoRunnersMechanicsSaved={actor=mechanicsActor,snapshot=mechanicsConfirmed.snapshot};
        }
        mechanicsRedirect=mechanicsConfirmed.returnUrl;
    }
    if (mechanicsGet && mechanicsEditReady && structKeyExists(url,"editar")) {
        mechanicsClub=mechanicsChanges.selectedClub(clubMechanics,url.editar);
        mechanicsClubUrl=mechanicsClubLink & mechanicsClub.id;
        if (structKeyExists(url,"revisar")) {
            mechanicsSnapshot=mechanicsChanges.review(mechanicsClub,url.revisar);
            mechanicsNonce=lCase(hash(generateSecretKey("AES",256),"SHA-256"));
            mechanicsFormToken=csrfGenerateToken(mechanicsTokenName);
            lock scope="session" type="exclusive" timeout=5 {
                session.businessGoRunnersMechanicsReview={actor=mechanicsActor,snapshot=mechanicsSnapshot,
                    nonce=mechanicsNonce,expires=dateAdd("n",10,now()),returnUrl=mechanicsClubUrl,search=clubMechanics.term};
            }
            mechanicsReview=mechanicsSnapshot;
        } else {
            lock scope="session" type="exclusive" timeout=5 {
                mechanicsSaved=session.businessGoRunnersMechanicsSaved ?: {};
                if (structKeyExists(mechanicsSaved,"snapshot") && mechanicsSaved.actor.id EQ mechanicsActor.id
                    && compare(mechanicsSaved.actor.sub,mechanicsActor.sub) EQ 0
                    && compare(mechanicsSaved.snapshot.clubId,mechanicsClub.id) EQ 0) {
                    mechanicsNotice="A mecânica " & mechanicsSaved.snapshot.label & (mechanicsSaved.snapshot.enabled ? " foi ativada." : " foi desativada.");
                    structDelete(session,"businessGoRunnersMechanicsSaved");
                }
            }
        }
    }
} catch (ClubMechanics.Input invalid) {
    mechanicsError=invalid.message;
    if (mechanicsPost) cfheader(statuscode=409);
} catch (ClubMechanics.Unconfirmed unconfirmed) {
    mechanicsError=unconfirmed.message;
    cfheader(statuscode=502);
} catch (any unavailable) {
    if (mechanicsPost || (mechanicsGet && structKeyExists(url,"editar"))) {
        mechanicsError="A edição de mecânicas está indisponível. Consulte a matriz para conferir o estado atual.";
        if (mechanicsPost) cfheader(statuscode=503);
    }
}
if (len(mechanicsRedirect)) location(url=mechanicsRedirect,addtoken=false,statuscode=303);
if (mechanicsPost && isDefined("mechanicsReader")) {
    clubMechanics=mechanicsReader.load(mechanicsConfirmed.search ?: "");
    mechanicsQuery=len(clubMechanics.term) ? "?q=" & encodeForURL(clubMechanics.term) : "";
    mechanicsClubLink=mechanicsPage & mechanicsQuery & (len(mechanicsQuery) ? "&" : "?") & "editar=";
}
</cfscript>
<!doctype html>
<html lang="pt-BR">
<cfinclude template="../../includes/estrutura/head.cfm"/>
<body data-mdb-theme="dark" class="bg-dark-subtle">
    <cfinclude template="../../includes/estrutura/header.cfm"/>
    <main style="margin-top:-55px;">
        <div class="container-fluid px-3 px-md-4 business-page">
            <header class="business-page-header d-flex flex-wrap align-items-start justify-content-between gap-2 mb-3">
                <h1 class="business-page-title mb-0">Mecânicas de clubes</h1>
                <a class="btn btn-sm btn-outline-light" href="https://gorunners.roadrunners.run/admin/club_mechanics" target="_blank" rel="noopener noreferrer">Abrir no GoRunners</a>
            </header>
            <cfoutput>
            <cfif len(mechanicsNotice)><p class="alert alert-success" role="status">#encodeForHTML(mechanicsNotice)#</p></cfif>
            <cfif len(mechanicsError)><p class="alert alert-warning" role="alert">#encodeForHTML(mechanicsError)#</p></cfif>
            <form class="business-panel p-3 mb-3 d-flex flex-wrap gap-2 align-items-end" method="get" action="#mechanicsPage#">
                <div><label for="gr-club-mechanics-query" class="form-label mb-1">Nome do clube</label>
                    <input class="form-control" id="gr-club-mechanics-query" name="q" type="search" maxlength="100" value="#encodeForHTMLAttribute(clubMechanics.term)#"/></div>
                <button class="btn btn-warning btn-sm mb-1" type="submit">Buscar</button>
            </form>
            <cfif NOT structIsEmpty(mechanicsReview)>
                <section class="business-panel p-3 mb-3" aria-labelledby="gr-club-mechanics-review">
                    <h2 id="gr-club-mechanics-review" class="h5">Revisar alteração</h2>
                    <p>#mechanicsReview.enabled ? "Ativar" : "Desativar"# <strong>#encodeForHTML(mechanicsReview.label)#</strong> no clube <strong>#encodeForHTML(mechanicsReview.clubName)#</strong>?</p>
                    <form method="post" action="#mechanicsPage#" class="d-flex flex-wrap gap-2">
                        <input type="hidden" name="acao" value="confirmar">
                        <input type="hidden" name="csrf" value="#encodeForHTMLAttribute(mechanicsFormToken)#">
                        <input type="hidden" name="nonce" value="#encodeForHTMLAttribute(mechanicsNonce)#">
                        <button class="btn btn-warning btn-sm" type="submit">#mechanicsReview.enabled ? "Confirmar ativação" : "Confirmar desativação"#</button>
                        <a class="btn btn-outline-light btn-sm" href="#encodeForHTMLAttribute(mechanicsClubUrl)#">Voltar à edição</a>
                    </form>
                </section>
            <cfelseif NOT structIsEmpty(mechanicsClub)>
                <section class="business-panel p-3 mb-3" aria-labelledby="gr-club-mechanics-edit">
                    <h2 id="gr-club-mechanics-edit" class="h5">Editar mecânicas de #encodeForHTML(mechanicsClub.name)#</h2>
                    <ul class="list-unstyled mb-0">
                        <cfloop array="#mechanicsClub.edits#" item="editableMechanic">
                            <li class="d-flex flex-wrap align-items-center justify-content-between gap-2 py-2 border-bottom">
                                <span>#encodeForHTML(editableMechanic.label)# <small class="ms-2 #editableMechanic.enabled ? 'text-success' : 'text-muted'#">#editableMechanic.enabled ? "Ativa" : "Inativa"#</small></span>
                                <a class="btn btn-outline-light btn-sm" href="#encodeForHTMLAttribute(mechanicsClubUrl & '&revisar=' & editableMechanic.key)#">#editableMechanic.enabled ? "Revisar desativação" : "Revisar ativação"#</a>
                            </li>
                        </cfloop>
                    </ul>
                </section>
            </cfif>
            <cfif clubMechanics.status EQ "ready">
                <section class="business-panel p-3" aria-labelledby="gr-club-mechanics-heading">
                    <h2 id="gr-club-mechanics-heading" class="h5">Mecânicas por clube</h2>
                    <cfif arrayLen(clubMechanics.rows)>
                        <div class="table-responsive" tabindex="0" role="region" aria-label="Matriz de mecânicas por clube">
                            <table class="table table-sm align-middle business-table mb-0">
                                <thead><tr><th scope="col">Clube</th><th scope="col" class="text-end">Membros</th>
                                    <cfloop array="#clubMechanics.columns#" item="clubFeature"><th scope="col" class="text-center">#encodeForHTML(clubFeature.label)#</th></cfloop>
                                </tr></thead>
                                <tbody><cfloop array="#clubMechanics.rows#" item="clubMechanicsRow">
                                    <tr><th scope="row">#encodeForHTML(clubMechanicsRow.name)#<cfif clubMechanicsRow.verified><span class="d-block small text-muted">Verificado</span></cfif>
                                        <cfif mechanicsEditReady AND arrayLen(clubMechanicsRow.edits)>
                                            <a class="d-block small mt-1" href="#encodeForHTMLAttribute(mechanicsClubLink & clubMechanicsRow.id)#" aria-label="#encodeForHTMLAttribute('Editar mecânicas de ' & clubMechanicsRow.name)#">Editar mecânicas</a>
                                        </cfif></th>
                                        <td class="text-end">#lsNumberFormat(clubMechanicsRow.members,",0","pt_BR")#</td>
                                        <cfloop array="#clubMechanicsRow.features#" item="clubFeatureEnabled"><td class="text-center#clubFeatureEnabled ? ' text-success' : ' text-muted'#">#clubFeatureEnabled ? "Ativa" : "Inativa"#</td></cfloop>
                                    </tr>
                                </cfloop></tbody>
                            </table>
                        </div>
                    <cfelse><p class="text-muted small mb-0">Nenhum clube encontrado.</p></cfif>
                </section>
            <cfelse><p class="alert alert-warning" role="alert">Não foi possível consultar as mecânicas de clubes.</p></cfif>
            </cfoutput>
        </div>
    </main>
    <cfinclude template="../../includes/estrutura/footer.cfm"/>
</body>
</html>
