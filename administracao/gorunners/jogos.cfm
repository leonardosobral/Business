<cfprocessingdirective pageencoding="utf-8"/>
<cfsetting showdebugoutput="false"/>
<cfheader name="Cache-Control" value="private, no-store"/>
<cfset VARIABLES.theme="dark"/>
<cfset VARIABLES.template="/administracao/gorunners/"/>
<cfset VARIABLES.goRunnersAdminTab="jogos"/>
<cfif NOT listFindNoCase("GET,HEAD", CGI.request_method)>
    <cfheader name="Allow" value="GET, HEAD"/><cfheader statuscode="405"/><cfabort/>
</cfif>
<cfinclude template="../../includes/backend/backend_login.cfm"/>
<cfinclude template="../../includes/backend/require_admin.cfm"/>
<cfinclude template="../../includes/backend/gorunners_admin_access.cfm"/>
<cfif NOT VARIABLES.goRunnersAdminAllowed>
    <cfheader statuscode="403"/><cfcontent reset="true" type="text/plain; charset=utf-8"/>As listas do jogo GoRunners estão disponíveis no contexto global do Business.<cfabort/>
</cfif>
<cfscript>
try {
    grGames=new administracao.gorunners.GameAdminCatalog(new ads.gorunners.CommerceClient()).load(url);
} catch (any unavailable) {
    grGames={status="unavailable",section="competicoes",page=1,selection="",scope="all"};
}
grCompetitionList=grGames.section EQ "competicoes";
grGameSections=[{key="competicoes",label="Competições"},{key="desafios",label="Desafios"}];
grGameStates={draft="Rascunho",open="Aberta",closed="Encerrada",awarded="Premiada",published="Publicado"};
grGameStatusOptions=grCompetitionList ? ["draft","open","closed","awarded"] : ["draft","published"];
grChallengeMetrics={hex_new="Novas áreas",hex_total="Áreas totais",distance_km="Distância em km",activities="Atividades",hex_visit_list="Áreas-alvo"};
grGamePath="/administracao/gorunners/jogos.cfm";
grGamePage=grGamePath & "?secao=" & grGames.section & "&situacao=" & grGames.selection & "&escopo=" & grGames.scope & "&pagina=";
grGameNative="https://gorunners.roadrunners.run/admin/" & (grCompetitionList ? "competitions" : "challenges");
</cfscript>
<!doctype html>
<html lang="pt-BR">
<cfinclude template="../../includes/estrutura/head.cfm"/>
<body data-mdb-theme="dark" class="bg-dark-subtle">
    <cfinclude template="../../includes/estrutura/header.cfm"/>
    <main style="margin-top:-55px;">
        <div class="container-fluid px-3 px-md-4 business-page">
            <cfoutput>
            <header class="business-page-header d-flex flex-wrap align-items-start justify-content-between gap-2 mb-3">
                <h1 class="business-page-title mb-0">Competições e desafios</h1>
                <div class="business-page-actions">
                    <a class="btn btn-outline-light btn-sm" href="/administracao/gorunners/campanhas.cfm">Campanhas patrocinadas</a>
                    <a class="btn btn-outline-light btn-sm" href="#encodeForHTMLAttribute(grGameNative)#" target="_blank" rel="noopener noreferrer">Abrir gestão no GoRunners</a>
                </div>
            </header>
            <nav class="nav business-tabs mb-3" aria-label="Listas do jogo">
                <cfloop array="#grGameSections#" item="grGameSection">
                    <a class="nav-link<cfif grGames.section EQ grGameSection.key> active</cfif>" href="#grGamePath#?secao=#grGameSection.key#"<cfif grGames.section EQ grGameSection.key> aria-current="page"</cfif>>#grGameSection.label#</a>
                </cfloop>
            </nav>
            <form class="business-panel p-3 d-flex flex-wrap align-items-end gap-3 mb-3" method="get" action="#grGamePath#">
                <input type="hidden" name="secao" value="#grGames.section#"/>
                <div><label for="gr-games-status" class="form-label mb-1">Situação</label>
                    <select class="form-select" id="gr-games-status" name="situacao">
                        <option value="">Todas</option>
                        <cfloop array="#grGameStatusOptions#" item="grGameState"><option value="#grGameState#"<cfif grGames.selection EQ grGameState> selected</cfif>>#grGameStates[grGameState]#</option></cfloop>
                    </select></div>
                <cfif grCompetitionList>
                    <div><label for="gr-games-scope" class="form-label mb-1">Abrangência</label>
                        <select class="form-select" id="gr-games-scope" name="escopo">
                            <option value="all"<cfif grGames.scope EQ "all"> selected</cfif>>Todas</option>
                            <option value="global"<cfif grGames.scope EQ "global"> selected</cfif>>Globais</option>
                            <option value="club"<cfif grGames.scope EQ "club"> selected</cfif>>De clubes</option>
                        </select></div>
                </cfif>
                <button class="btn btn-warning btn-sm mb-1" type="submit">Filtrar</button>
            </form>
            <cfif grGames.status EQ "ready">
                <section class="business-panel p-3" aria-labelledby="gr-games-list">
                    <h2 class="h5" id="gr-games-list">#grCompetitionList ? "Competições" : "Desafios"# <span class="small text-muted">#lsNumberFormat(grGames.total,",0","pt_BR")#</span></h2>
                    <cfif arrayLen(grGames.rows)>
                        <div class="table-responsive"><table class="table table-sm business-table align-middle mb-0">
                            <thead><tr><th scope="col">#grCompetitionList ? "Competição" : "Desafio"#</th><th scope="col">Situação</th><th scope="col">Período</th>
                                <th scope="col">#grCompetitionList ? "Clube" : "Meta"#</th><th scope="col" class="text-end">Participantes</th></tr></thead>
                            <tbody><cfloop array="#grGames.rows#" item="grGame">
                                <tr><th scope="row"><a href="/administracao/gorunners/detalhe-jogo.cfm?secao=#grGames.section#&amp;id=#numberFormat(grGame.id,'0')#">#encodeForHTML(grGame.title)#</a>
                                     <cfif grCompetitionList AND len(grGame.sponsor)><span class="d-block small text-muted">#encodeForHTML(grGame.sponsor)#</span></cfif></th>
                                    <td>#grGameStates[grGame.status] ?: "—"#</td>
                                    <td>#encodeForHTML(grGame.starts ?: "—")# a #encodeForHTML(grGame.ends ?: "—")#</td>
                                    <td><cfif grCompetitionList>#encodeForHTML(grGame.club ?: "Global")#
                                        <cfelse><cfif isNumeric(grGame.target)>#lsNumberFormat(grGame.target,fix(grGame.target) EQ grGame.target ? ",0" : ",0.00","pt_BR")# </cfif>#grChallengeMetrics[grGame.metric] ?: "—"#
                                            <cfif len(grGame.period)><span class="d-block small text-muted">#grGame.period EQ "week" ? "Semanal" : "Mensal"#</span></cfif>
                                        </cfif></td>
                                    <td class="text-end">#lsNumberFormat(grGame.participants,",0","pt_BR")#</td></tr>
                            </cfloop></tbody>
                        </table></div>
                    <cfelse><p class="small text-muted mb-0">Nenhum resultado nesta página.</p></cfif>
                    <cfif grGames.page GT 1 OR grGames.pages GT grGames.page>
                        <nav class="d-flex flex-wrap align-items-center gap-2 mt-3" aria-label="Páginas da lista do jogo">
                            <cfif grGames.page GT 1><a class="btn btn-outline-light btn-sm" href="#encodeForHTMLAttribute(grGamePage & (grGames.page-1))#">Anterior</a></cfif>
                            <span class="small text-muted">Página #grGames.page#</span>
                            <cfif grGames.page LT grGames.pages AND grGames.page LT 9999><a class="btn btn-outline-light btn-sm" href="#encodeForHTMLAttribute(grGamePage & (grGames.page+1))#">Próxima</a></cfif>
                        </nav>
                    </cfif>
                </section>
            <cfelse><p class="alert alert-warning" role="alert">Não foi possível consultar a lista do GoRunners.</p></cfif>
            </cfoutput>
        </div>
    </main>
    <cfinclude template="../../includes/estrutura/footer.cfm"/>
</body>
</html>
