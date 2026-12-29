<cfif NOT structKeyExists(VARIABLES,"zoneManagementAuthorized") OR NOT VARIABLES.zoneManagementAuthorized>
    <cfheader statuscode="404"/><cfabort/>
</cfif>
<cfscript>
stateLabels={
    running:"Em veiculação",scheduled:"Agendada",pending:"Aguardando pagamento",review:"Em conferência",
    ended:"Encerrada",cancelled:"Cancelada",refunded:"Estornada"
};
zoneSearch=isSimpleValue(url.busca ?: "") ? left(trim(url.busca ?: ""),100) : "";
stateFilter=isSimpleValue(url.situacao ?: "") ? lCase(trim(url.situacao ?: "")) : "";
if (!structKeyExists(stateLabels,stateFilter)) stateFilter="";
pageInput=url.pagina ?: "";
pageNumber=isSimpleValue(pageInput) && reFind("^[1-9][0-9]{0,6}$",pageInput) ? int(pageInput) : 1;
function portfolioPageLink(required numeric target) {
    return variables.zoneManagementPath & "?pagina=" & arguments.target & "&busca=" & encodeForURL(variables.zoneSearch)
        & "&situacao=" & encodeForURL(variables.stateFilter);
}
loadFailed=false;
try {
    if (!zoneGameMapAuthorized) {
        zonePortfolioService=new ads.gorunners.ZonePortfolio();
        portfolio=allAccounts
            ? zonePortfolioService.allOrders(zoneSearch,stateFilter,pageNumber)
            : zonePortfolioService.orders(workspaceId,zoneSearch,stateFilter,pageNumber);
    }
} catch (any err) {
    cfheader(statuscode=503);
    loadFailed=true;
    cflog(file="gorunners_zones",type="warning",text="Falha na consulta da gestão de zonas (#err.type#).");
}
</cfscript>
<!doctype html><cfinclude template="/includes/estrutura/business_html.cfm"/>
<cfinclude template="../../includes/estrutura/head.cfm"/>
<body class="business-body">
<cfinclude template="../../includes/estrutura/header.cfm"/>
<style>
@media(max-width:767px){
    .zone-sales-table,.zone-sales-table tbody,.zone-sales-table caption{display:block;width:100%}
    .zone-sales-table thead{position:absolute;width:1px;height:1px;overflow:hidden;clip-path:inset(50%)}
    .zone-sales-table tbody tr{display:grid;grid-template-columns:1fr 1fr;gap:.6rem 1rem;padding:1rem;border-top:1px solid var(--mdb-border-color)}
    .zone-sales-table tbody th,.zone-sales-table tbody td{display:block;padding:0;border:0}
    .zone-sales-table tbody th,.zone-sales-table td:first-of-type,.zone-sales-table td:last-of-type{grid-column:1/-1}
    .zone-sales-table td::before{content:attr(data-label);display:block;font-size:.8rem;color:var(--mdb-secondary-color,currentColor)}
}
</style>
<main><div class="runpro-main-content pb-5">
    <header class="d-flex flex-wrap justify-content-between align-items-start gap-2 mb-3">
        <div>
            <h1 class="h4 mb-1"><cfif allAccounts>Gestão de zonas patrocinadas<cfelse>Zonas patrocinadas da conta</cfif></h1>
            <p class="text-muted small mb-0">GoRunners · <cfif allAccounts>Administração RunnerHub<cfelse><cfoutput>#encodeForHTML(businessActiveAccountName ?: "")#</cfoutput></cfif></p>
        </div>
        <cfif allAccounts>
            <a class="btn btn-sm btn-warning" href="/administracao/gorunners/nova-zona.cfm">Nova zona</a>
        <cfelse>
            <nav class="d-flex flex-wrap gap-2" aria-label="Zonas patrocinadas">
                <cfif canStart><a class="btn btn-sm btn-warning" href="/ads/gorunners/?view=nova">Nova zona no mapa</a></cfif>
                <a class="btn btn-sm btn-outline-light" href="/ads/gorunners/?view=pedidos">Cotações e pedidos</a>
            </nav>
        </cfif>
    </header>
    <cfif allAccounts>
        <nav class="nav nav-tabs mb-3" aria-label="Origem das zonas">
            <a class="nav-link<cfif !zoneGameMapAuthorized> active</cfif>" href="/administracao/gorunners/zonas.cfm"<cfif !zoneGameMapAuthorized> aria-current="page"</cfif>>Vendas do Business</a>
            <a class="nav-link<cfif zoneGameMapAuthorized> active</cfif>" href="/administracao/gorunners/zonas.cfm?origem=jogo"<cfif zoneGameMapAuthorized> aria-current="page"</cfif>>No mapa do jogo</a>
        </nav>
    </cfif>
    <cfif zoneGameMapAuthorized>
        <cfinclude template="zonas_no_jogo.cfm"/>
    <cfelse>
    <form method="get" action="<cfoutput>#encodeForHTMLAttribute(zoneManagementPath)#</cfoutput>" class="row gx-3 gy-2 align-items-end mb-3" role="search" aria-label="Filtrar zonas patrocinadas">
        <div class="col-12 col-md-5 col-lg-4">
            <label class="form-label mb-1" for="zone-search">Patrocinador<cfif allAccounts>, conta</cfif> ou número do pedido</label>
            <input type="search" class="form-control" id="zone-search" name="busca" maxlength="100" value="<cfoutput>#encodeForHTMLAttribute(zoneSearch)#</cfoutput>">
        </div>
        <div class="col-12 col-sm-auto">
            <label class="form-label mb-1" for="zone-status">Situação</label>
            <select class="form-select" id="zone-status" name="situacao"><option value="">Todas</option>
                <cfloop list="running,scheduled,pending,review,ended,cancelled,refunded" index="stateOption">
                    <cfoutput><option value="#stateOption#"<cfif stateFilter EQ stateOption> selected</cfif>>#stateLabels[stateOption]#</option></cfoutput>
                </cfloop>
            </select>
        </div>
        <div class="col-auto d-flex align-items-center gap-3"><button class="btn btn-outline-light">Filtrar</button>
            <cfif len(zoneSearch) OR len(stateFilter)><a href="<cfoutput>#encodeForHTMLAttribute(zoneManagementPath)#</cfoutput>">Limpar filtros</a></cfif>
        </div>
    </form>
    <cfif loadFailed>
        <p class="alert alert-warning" role="alert">Não foi possível carregar as zonas patrocinadas. <a class="alert-link" href="">Tentar novamente</a></p>
    <cfelseif portfolio.recordCount>
        <cfset totalPages=ceiling(portfolio.matches[1]/25)>
        <section class="card"><div class="table-responsive"><table class="table zone-sales-table align-middle mb-0">
            <caption class="caption-top px-3"><cfoutput>#int(portfolio.matches[1])# #portfolio.matches[1]==1 ? "zona patrocinada" : "zonas patrocinadas"#</cfoutput></caption>
            <thead><tr><th scope="col">Patrocinador<cfif allAccounts> e conta</cfif></th><th scope="col">Período de veiculação</th><th scope="col">Hexágonos</th><th scope="col">Valor do pedido</th><th scope="col">Situação</th></tr></thead>
            <tbody><cfoutput query="portfolio"><tr>
                <th scope="row">
                    <strong>#encodeForHTML(len(sponsor_name) ? sponsor_name : "Zona patrocinada")#</strong>
                    <cfif allAccounts><div class="small fw-normal text-muted">#encodeForHTML(account_name)#</div></cfif>
                    <cfif len(actor_name)><div class="small fw-normal">Cotação por #encodeForHTML(actor_name)#</div></cfif>
                </th>
                <td data-label="Período de veiculação"><span class="text-nowrap">#dateFormat(starts_on,"dd/mm/yyyy")#</span> a <span class="text-nowrap">#dateFormat(last_day,"dd/mm/yyyy")#</span>
                    <div class="small text-muted">#int(duration_days)# #duration_days==1 ? "dia" : "dias"#</div>
                </td>
                <td data-label="Hexágonos">#int(hex_count)#</td>
                <td data-label="Valor do pedido" class="text-nowrap">#encodeForHTML(lsCurrencyFormat(amount_cents/100,"local","pt_BR"))#
                    <div class="small text-muted">#api.isLivePayment(queryGetRow(portfolio,portfolio.currentRow)) ? "Cobrança real" : "Cobrança de teste"#</div>
                </td>
                <td data-label="Situação"><span class="fw-semibold<cfif state_code EQ 'running'> text-success<cfelseif state_code EQ 'pending' OR state_code EQ 'review'> text-warning</cfif>">#stateLabels[state_code]#</span>
                    <div class="small">
                        <cfif allAccounts AND api.allows(account_id)>
                            <a href="/administracao/gorunners/nova-zona.cfm?conta=#encodeForURL(account_id)#&amp;ref=#encodeForURL(reference)#">Abrir pedido #int(order_id)#</a>
                        <cfelseif NOT allAccounts AND account_id EQ workspaceId>
                            <a href="/ads/gorunners/?ref=#encodeForURL(reference)#">Abrir pedido #int(order_id)#</a>
                        <cfelse>
                            Pedido #int(order_id)#
                        </cfif>
                    </div>
                </td>
            </tr></cfoutput></tbody>
        </table></div></section>
        <cfif totalPages GT 1><cfoutput><nav aria-label="Paginação de zonas" class="mt-3 d-flex align-items-center gap-3">
            <cfif pageNumber GT 1><a class="btn btn-sm btn-outline-light" href="#encodeForHTMLAttribute(portfolioPageLink(pageNumber-1))#">Anterior</a></cfif>
            <span class="small">Página #pageNumber# de #totalPages#</span>
            <cfif pageNumber LT totalPages><a class="btn btn-sm btn-outline-light" href="#encodeForHTMLAttribute(portfolioPageLink(pageNumber+1))#">Próxima</a></cfif>
        </nav></cfoutput></cfif>
    <cfelse>
        <div class="card p-4"><cfif pageNumber GT 1>
            <p class="mb-1">Esta página não contém pedidos.</p><cfoutput><a href="#encodeForHTMLAttribute(portfolioPageLink(1))#">Voltar à primeira página</a></cfoutput>
        <cfelseif len(zoneSearch) OR len(stateFilter)>
            <p class="mb-1">Nenhuma zona corresponde aos filtros.</p><a href="<cfoutput>#encodeForHTMLAttribute(zoneManagementPath)#</cfoutput>">Ver todas as zonas</a>
        <cfelse>
            <h2 class="h6 mb-1">Nenhuma zona com pedido registrado</h2>
            <p class="mb-0">A zona entra nesta lista quando o pedido é criado.<cfif canStart> Para começar, selecione os hexágonos em <a href="/ads/gorunners/?view=nova">Nova zona no mapa</a>.</cfif></p>
        </cfif></div>
    </cfif>
    </cfif>
</div></main>
<cfinclude template="../../includes/estrutura/footer.cfm"/>
</body></html>
