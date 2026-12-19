<cfprocessingdirective pageencoding="utf-8"/>
<cfif NOT structKeyExists(VARIABLES,"contributorData") OR NOT VARIABLES.requireAdminAllowed><cfheader statuscode="403"/><cfabort/></cfif>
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
<form class="business-panel verified-filters verified-filter-main" action="/portal/verificados/" method="get" role="search">
    <input type="hidden" name="aba" value="colaboradores"/>
    <div>
        <label for="contributor-search">Buscar em todos os atletas</label>
        <input class="form-control" id="contributor-search" type="search" name="user_busca" maxlength="120" placeholder="Nome, @usuário ou ID do perfil" value="#encodeForHTMLAttribute(contributorSearch)#"/>
    </div>
    <button class="btn btn-warning" type="submit">Buscar</button>
    <cfif len(contributorSearch)><a class="btn btn-outline-secondary" href="/portal/verificados/?aba=colaboradores">Ver colaboradores</a></cfif>
</form>
<section class="business-panel contributor-list" aria-labelledby="contributor-list-title">
    <div class="verified-list-heading">
        <h2 id="contributor-list-title"><cfif len(contributorSearch)>Resultado da busca<cfelse>Colaboradores com selo ativo</cfif></h2>
    </div>
    <cfloop array="#contributorData.rows#" index="athlete">
        <cfset hasBadge=athlete.badge_id GT 0/>
        <cfset actionLabel=hasBadge ? "Revogar selo" : "Conceder selo"/>
        <article class="contributor-row">
            <div>
                <a class="verified-person" href="#encodeForHTMLAttribute(verifiedProfileUrl(athlete))#" target="_blank" rel="noopener">#encodeForHTML(athlete.name)# ↗</a>
                <small class="verified-email"><cfif len(athlete.tag)>@#encodeForHTML(athlete.tag)# · </cfif>Perfil #athlete.profile_id#</small>
            </div>
            <div>
                <cfif hasBadge><span class="verified-pill is-attention">Atleta Colaborador</span><small class="verified-email">Desde #athlete.granted_on#</small>
                <cfelse><span class="verified-pill is-muted">Sem selo de colaborador</span></cfif>
            </div>
            <details class="contributor-action">
                <summary class="btn btn-sm #hasBadge ? 'btn-outline-secondary' : 'btn-warning'#"><span>#actionLabel#</span><span>Cancelar</span><span class="visually-hidden"> · #encodeForHTML(athlete.name)#</span></summary>
                <form method="post" action="#encodeForHTMLAttribute(contributorUrl & contributorPage)#">
                    <input type="hidden" name="verified_csrf" value="#encodeForHTMLAttribute(verifiedCsrf)#"/>
                    <input type="hidden" name="contributor_action" value="#hasBadge ? 'revogar' : 'conceder'#"/>
                    <input type="hidden" name="profile_id" value="#athlete.profile_id#"/>
                    <input type="hidden" name="user_id" value="#athlete.user_id#"/>
                    <input type="hidden" name="badge_id" value="#athlete.badge_id#"/>
                    <input type="hidden" name="revision" value="#athlete.revision#"/>
                    <p class="mb-2"><cfif hasBadge>Revogar o selo de<cfelse>Conceder o selo a</cfif> <strong>#encodeForHTML(athlete.name)#</strong>?</p>
                    <label for="reason-#athlete.profile_id#">Motivo (opcional, uso interno)</label>
                    <textarea class="form-control mb-3" name="note" id="reason-#athlete.profile_id#" rows="2" maxlength="500"></textarea>
                    <button type="submit" class="btn btn-sm #hasBadge ? 'btn-danger' : 'btn-warning'#">Confirmar #hasBadge ? 'revogação' : 'concessão'#</button>
                </form>
            </details>
        </article>
    </cfloop>
    <cfif NOT arrayLen(contributorData.rows)>
        <p class="verified-empty mb-0"><cfif contributorPage GT 1>Não há mais perfis nesta página.<cfelseif len(contributorSearch)>Nenhum atleta encontrado. Confira o nome, o @usuário ou o ID do perfil.<cfelse>Nenhum colaborador com selo ativo. Busque um atleta acima para conceder o primeiro selo.</cfif></p>
    </cfif>
</section>
<cfif contributorPage GT 1 OR contributorData.hasNext>
    <nav class="verified-pagination" aria-label="Páginas de atletas"><span>Página #contributorPage#</span><div>
        <cfif contributorPage GT 1><a class="btn btn-outline-secondary btn-sm" href="#encodeForHTMLAttribute(contributorUrl & (contributorPage-1))#">Anterior</a></cfif>
        <cfif contributorData.hasNext><a class="btn btn-outline-secondary btn-sm" href="#encodeForHTMLAttribute(contributorUrl & (contributorPage+1))#">Próxima</a></cfif>
    </div></nav>
</cfif>
</cfoutput>
