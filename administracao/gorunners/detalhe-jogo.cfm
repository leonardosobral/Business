<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfheader name="Referrer-Policy" value="no-referrer"/>
<cfset VARIABLES.theme="dark"/>
<cfset VARIABLES.template="/administracao/gorunners/"/>
<cfset VARIABLES.goRunnersAdminTab="jogos"/>
<cfif NOT listFindNoCase("GET,HEAD",CGI.request_method)>
    <cfheader name="Allow" value="GET, HEAD"/><cfheader statuscode="405"/><cfabort/>
</cfif>
<cfinclude template="../../includes/backend/backend_login.cfm"/>
<cfinclude template="../../includes/backend/require_admin.cfm"/>
<cfinclude template="../../includes/backend/gorunners_admin_access.cfm"/>
<cfif NOT VARIABLES.goRunnersAdminAllowed>
    <cfheader statuscode="403"/><cfcontent reset="true" type="text/plain; charset=utf-8"/>A administração do GoRunners está disponível no contexto global do Business.<cfabort/>
</cfif>
<cfscript>
gameCatalog=new administracao.gorunners.GameAdminCatalog(new ads.gorunners.CommerceClient());
gameDetails=gameCatalog.detail(url);
detailSection=gameDetails.section ?: "competicoes";
competitionReady=detailSection EQ "competicoes" && gameDetails.status EQ "ready";
showPrizes=competitionReady && isSimpleValue(url.aba ?: "") && compare(url.aba ?: "","premios") EQ 0;
if (listFind("invalid,not_found",gameDetails.status)) cfheader(statuscode=404);
if (competitionReady) {
    detailPath="/administracao/gorunners/detalhe-jogo.cfm?secao=competicoes&id=" & gameDetails.id;
    prizesPath=detailPath & "&aba=premios";
}
if (showPrizes) {
    actor={};
    try {
        actor=new administracao.gorunners.BusinessActorProof().verifiedActor(SESSION,REQUEST.businessIdentity);
    } catch (any unavailable) {}
    gamePrizes=gameCatalog.competitionPrizes(gameDetails.id,actor);
    if (gamePrizes.status EQ "forbidden") cfheader(statuscode=403);
    if (gamePrizes.status EQ "not_found") cfheader(statuscode=404);
    if (gamePrizes.status EQ "unavailable") cfheader(statuscode=503);
}
</cfscript>
<!doctype html>
<html lang="pt-BR">
<cfinclude template="../../includes/estrutura/head.cfm"/>
<body data-mdb-theme="dark" class="bg-dark-subtle">
    <cfinclude template="../../includes/estrutura/header.cfm"/>
    <main style="margin-top: -55px;">
        <div class="business-page container-fluid px-3 px-md-4">
            <cfoutput>
                <header class="business-page-header d-flex flex-wrap justify-content-between align-items-start gap-2 mb-3">
                    <div>
                        <p class="small text-muted mb-1">#detailSection EQ "desafios" ? "Desafio" : "Competição"#</p>
                        <h1 class="business-page-title mb-0">#encodeForHTML(gameDetails.title ?: "Detalhes do jogo")#</h1>
                    </div>
                    <div class="d-flex flex-wrap gap-2">
                        <a class="btn btn-sm btn-outline-light" href="/administracao/gorunners/jogos.cfm?secao=#encodeForURL(detailSection)#">Voltar à lista</a>
                        <a class="btn btn-sm btn-outline-light" href="https://gorunners.roadrunners.run/admin/#detailSection EQ 'desafios' ? 'challenges' : 'competitions'#"
                            target="_blank" rel="noopener noreferrer">Abrir gestão no GoRunners</a>
                    </div>
                </header>
                <cfif competitionReady>
                    <nav class="nav business-tabs mb-3" aria-label="Detalhes da competição">
                        <a href="#encodeForHTMLAttribute(detailPath)#" class="nav-link<cfif NOT showPrizes> active</cfif>"
                            <cfif NOT showPrizes>aria-current="page"</cfif>>Visão geral</a>
                        <a href="#encodeForHTMLAttribute(prizesPath)#" class="nav-link<cfif showPrizes> active</cfif>"
                            <cfif showPrizes>aria-current="page"</cfif>>Prêmios</a>
                    </nav>
                </cfif>
                <cfif gameDetails.status EQ "invalid">
                    <p class="alert alert-warning" role="alert">Abra a competição ou o desafio pela lista.</p>
                <cfelseif gameDetails.status EQ "not_found">
                    <p class="alert alert-warning" role="alert">A competição ou o desafio não foi encontrado.</p>
                <cfelseif gameDetails.status NEQ "ready">
                    <p class="alert alert-warning" role="alert">Não foi possível consultar os detalhes no GoRunners.</p>
                <cfelseif showPrizes>
                    <section class="business-panel mb-3" aria-labelledby="gr-game-prizes-heading">
                        <h2 class="h5" id="gr-game-prizes-heading">Prêmios cadastrados</h2>
                        <cfif gamePrizes.status EQ "forbidden">
                            <p class="alert alert-warning mb-0" role="alert">As premiações de clubes ou em rascunho exigem administrador ativo no GoRunners.</p>
                        <cfelseif gamePrizes.status EQ "not_found">
                            <p class="alert alert-warning mb-0" role="alert">A competição não foi encontrada.</p>
                        <cfelseif gamePrizes.status NEQ "ready">
                            <p class="alert alert-warning mb-0" role="alert">Não foi possível consultar os prêmios no GoRunners.
                                <a class="alert-link" href="#encodeForHTMLAttribute(prizesPath)#">Tentar novamente</a></p>
                        <cfelseif NOT arrayLen(gamePrizes.rows)>
                            <p class="small text-muted mb-0">Nenhum prêmio cadastrado nesta competição.</p>
                        <cfelse>
                            <div class="table-responsive" role="region" aria-labelledby="gr-game-prizes-heading" tabindex="0">
                                <table class="table table-sm business-table align-middle mb-0">
                                    <thead><tr><th scope="col">Colocação</th><th scope="col">Prêmio</th><th scope="col" class="text-end">Fotos</th></tr></thead>
                                    <tbody><cfloop array="#gamePrizes.rows#" item="gamePrize">
                                        <tr>
                                            <td class="text-nowrap">#gamePrize.rank GT 0 ? lsNumberFormat(gamePrize.rank, ",0", "pt_BR") & "º" : "—"#</td>
                                            <th scope="row">
                                                #encodeForHTML(gamePrize.title)#
                                                <cfif len(gamePrize.description)><span class="d-block small fw-normal text-muted text-break" style="white-space: pre-line;">#encodeForHTML(gamePrize.description)#</span></cfif>
                                            </th>
                                            <td class="text-end">
                                                #lsNumberFormat(gamePrize.photos, ",0", "pt_BR")#
                                                <cfif arrayLen(gamePrize.photoIds)>
                                                    <ul class="list-unstyled mb-0 small">
                                                        <cfloop from="1" to="#arrayLen(gamePrize.photoIds)#" index="gamePhotoIndex">
                                                            <li><a href="https://gorunners.roadrunners.run/api/competitions/prizes/photos/#numberFormat(gamePrize.photoIds[gamePhotoIndex],'0')#/img"
                                                                target="_blank" rel="noopener noreferrer">Foto #gamePhotoIndex#</a></li>
                                                        </cfloop>
                                                    </ul>
                                                </cfif>
                                            </td>
                                        </tr>
                                    </cfloop></tbody>
                                </table>
                            </div>
                        </cfif>
                    </section>
                <cfelse>
                    <section class="business-panel mb-3" aria-labelledby="gr-game-detail-heading">
                        <h2 class="h5" id="gr-game-detail-heading">Regras e participação</h2>
                        <dl class="row mb-0">
                            <dt class="col-12 col-sm-5 col-lg-4">Início (Brasília)</dt><dd class="col-12 col-sm-7 col-lg-8">#encodeForHTML(gameDetails.starts ?: "—")#</dd>
                            <dt class="col-12 col-sm-5 col-lg-4">Fim (Brasília)</dt><dd class="col-12 col-sm-7 col-lg-8">#encodeForHTML(gameDetails.ends ?: "—")#</dd>
                            <cfloop array="#gameDetails.fields#" item="gameField">
                                <dt class="col-12 col-sm-5 col-lg-4">#encodeForHTML(gameField.label)#</dt><dd class="col-12 col-sm-7 col-lg-8">#encodeForHTML(gameField.value)#</dd>
                            </cfloop>
                        </dl>
                    </section>
                </cfif>
            </cfoutput>
        </div>
    </main>
    <cfinclude template="../../includes/estrutura/footer.cfm"/>
</body>
</html>
