<cfprocessingdirective pageencoding="utf-8"/>
<cfif NOT structKeyExists(VARIABLES,"contributorData") OR NOT VARIABLES.requireAdminAllowed><cfheader statuscode="403"/><cfabort/></cfif>
<link rel="stylesheet" href="/assets/css/contributor-actions.css?v=20261229-1"/>
<cfset contributorSearchSuffix=len(contributorSearch) ? "&user_busca=" & urlEncodedFormat(contributorSearch) : ""/>
<cfoutput>
<header class="verified-heading">
    <div>
        <p class="verified-eyebrow">PORTAL · ROAD RUNNERS</p>
        <h1 id="verified-title" class="contributor-title"><img src="https://roadrunners.run/assets/icons/atleta-colaborador.svg?v=2" alt="" width="32" height="32"/>Atletas Colaboradores</h1>
        <p class="text-muted">Reconheça quem envia informações de provas, compartilha resultados ou relata erros pelo Help Desk. O selo é gratuito e independente do Atleta Verificado.</p>
    </div>
</header>
<cfif len(contributorError)><div class="alert alert-danger" role="alert">#encodeForHTML(contributorError)#</div></cfif>
<cfif len(contributorNotice)><div class="alert alert-success" role="status">#encodeForHTML(contributorNotice)# O perfil pode levar até 30 segundos para atualizar.</div></cfif>
<nav class="verified-tabs" aria-label="Gestão do selo de colaborador">
    <a <cfif NOT contributorHistoryOnly>aria-current="page"</cfif> href="/portal/verificados/?aba=colaboradores#encodeForHTMLAttribute(contributorSearchSuffix)#">Gerenciar selos</a>
    <a <cfif contributorHistoryOnly>aria-current="page"</cfif> href="/portal/verificados/?aba=colaboradores&amp;historico=1#encodeForHTMLAttribute(contributorSearchSuffix)#">Histórico</a>
</nav>
<form class="business-panel verified-filters verified-filter-main" action="/portal/verificados/" method="get" role="search">
    <input type="hidden" name="aba" value="colaboradores"/>
    <cfif contributorHistoryOnly><input type="hidden" name="historico" value="1"/></cfif>
    <div>
        <label for="contributor-search">#contributorHistoryOnly ? 'Buscar no histórico' : 'Buscar em todos os atletas'#</label>
        <input class="form-control" id="contributor-search" type="search" name="user_busca" maxlength="120" placeholder="Nome, @usuário ou ID do perfil" value="#encodeForHTMLAttribute(contributorSearch)#"/>
    </div>
    <button class="btn btn-warning" type="submit">Buscar</button>
    <cfif len(contributorSearch)><a class="btn btn-outline-secondary" href="/portal/verificados/?aba=colaboradores<cfif contributorHistoryOnly>&amp;historico=1</cfif>">Limpar busca</a></cfif>
</form>
<section class="business-panel contributor-list" aria-labelledby="contributor-list-title">
    <div class="verified-list-heading">
        <h2 id="contributor-list-title"><cfif contributorHistoryOnly>Histórico de concessões e revogações<cfelseif len(contributorSearch)>Resultado da busca<cfelse>Colaboradores com selo ativo</cfif></h2>
    </div>
    </cfoutput>
    <cfloop array="#contributorData.rows#" index="athlete">
        <article class="rr-contributor">
            <cfoutput>
            <div>
                <a class="verified-person" href="#encodeForHTMLAttribute(verifiedProfileUrl(athlete))#" target="_blank" rel="noopener">#encodeForHTML(athlete.name)# ↗</a>
                <small class="verified-email"><cfif len(athlete.tag)>@#encodeForHTML(athlete.tag)# · </cfif>Perfil #athlete.profile_id#</small>
            </div>
            </cfoutput>
            <cfset contributorPanel={athlete=athlete,token=verifiedCsrf,linkedUserId=0,url=contributorUrl & contributorPage,
                canChange=true,showHistory=contributorHistoryOnly}/>
            <cfinclude template="../../includes/estrutura/contributor_actions.cfm"/>
        </article>
    </cfloop>
    <cfoutput>
    <cfif NOT arrayLen(contributorData.rows)>
        <p class="verified-empty mb-0"><cfif contributorPage GT 1>Não há mais perfis nesta página.<cfelseif contributorHistoryOnly>Nenhuma concessão ou revogação encontrada.<cfelseif len(contributorSearch)>Nenhum atleta encontrado. Confira o nome, o @usuário ou o ID do perfil.<cfelse>Nenhum colaborador com selo ativo. Busque um atleta acima para conceder o primeiro selo.</cfif></p>
    </cfif>
</section>
<cfif contributorPage GT 1 OR contributorData.hasNext>
    <nav class="verified-pagination" aria-label="Páginas de atletas"><span>Página #contributorPage#</span><div>
        <cfif contributorPage GT 1><a class="btn btn-outline-secondary btn-sm" href="#encodeForHTMLAttribute(contributorUrl & (contributorPage-1))#">Anterior</a></cfif>
        <cfif contributorData.hasNext><a class="btn btn-outline-secondary btn-sm" href="#encodeForHTMLAttribute(contributorUrl & (contributorPage+1))#">Próxima</a></cfif>
    </div></nav>
</cfif>
</cfoutput>
