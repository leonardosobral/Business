<cfif NOT structKeyExists(REQUEST,"goRunnersAudiencePage") OR (VARIABLES.audienceTab ?: "") NEQ "pedidos">
    <cfheader statuscode="403"/><cfabort/>
</cfif>
<cfoutput>
    <section class="business-panel" aria-labelledby="gr-orders-heading">
        <h2 id="gr-orders-heading" class="h5 mb-3">Pedidos comerciais</h2>
        <cfset ordersQuery = "?aba=pedidos"
            & (len(ordersPage.statusFilter) ? "&situacao=" & encodeForURL(ordersPage.statusFilter) : "")
            & (len(ordersPage.productFilter) ? "&produto=" & encodeForURL(ordersPage.productFilter) : "")/>
        <cfif ordersPage.state NEQ "ready">
            <div class="alert alert-warning mb-0" role="alert">
                Não foi possível consultar os pedidos do GoRunners.
                <a class="alert-link" href="#encodeForHTMLAttribute(ordersQuery & '&pagina=' & ordersPage.page)#">Tentar novamente</a>
            </div>
        <cfelse>
            <form method="get" action="/administracao/gorunners/" class="d-flex flex-wrap align-items-end gap-2 mb-3">
                <input type="hidden" name="aba" value="pedidos"/>
                <div>
                    <label for="gr-order-status" class="form-label mb-1">Situação</label>
                    <select class="form-select" id="gr-order-status" name="situacao">
                        <option value="">Todas</option>
                        <cfloop array="#ordersPage.statusOptions#" item="orderStatus">
                            <option value="#encodeForHTMLAttribute(orderStatus.id)#"<cfif ordersPage.statusFilter EQ orderStatus.id> selected</cfif>>#encodeForHTML(orderStatus.label)#</option>
                        </cfloop>
                    </select>
                </div>
                <div>
                    <label for="gr-order-product" class="form-label mb-1">Produto</label>
                    <select class="form-select" id="gr-order-product" name="produto">
                        <option value="">Todos</option>
                        <cfloop array="#ordersPage.productOptions#" item="orderProduct">
                            <option value="#encodeForHTMLAttribute(orderProduct.id)#"<cfif ordersPage.productFilter EQ orderProduct.id> selected</cfif>>#encodeForHTML(orderProduct.label)#</option>
                        </cfloop>
                    </select>
                </div>
                <button type="submit" class="btn btn-sm btn-warning mb-1">Filtrar</button>
            </form>
            <cfif arrayLen(ordersPage.rows)>
                <div class="table-responsive" role="region" aria-label="Lista de pedidos comerciais" tabindex="0">
                    <table class="table table-sm business-table align-middle mb-0">
                        <thead>
                            <tr>
                                <th scope="col">Pedido</th>
                                <th scope="col">Produto</th>
                                <th scope="col">Origem</th>
                                <th scope="col">Situação</th>
                                <th scope="col">Período</th>
                                <th scope="col" class="text-end">Valor</th>
                            </tr>
                        </thead>
                        <tbody>
                            <cfloop array="#ordersPage.rows#" item="orderRow">
                                <tr>
                                    <th scope="row">
                                        <cfset orderDisplayId = numberFormat(orderRow.id,"0")/>
                                        <a href="https://gorunners.roadrunners.run/admin/comercial/pedidos?order=#encodeForURL(orderDisplayId)#"
                                           target="_blank" rel="noopener noreferrer"
                                           aria-label="Abrir pedido #encodeForHTMLAttribute(orderDisplayId)# no GoRunners">#encodeForHTML(orderDisplayId)#</a>
                                        <span class="d-block small fw-normal text-muted">#encodeForHTML(orderRow.created)#</span>
                                        <a class="d-block small fw-normal" href="?aba=relatorio-pedido&amp;pedido=#encodeForURL(orderDisplayId)#"
                                           aria-label="Relatório do pedido #encodeForHTMLAttribute(orderDisplayId)#">Relatório</a>
                                    </th>
                                    <td>#encodeForHTML(orderRow.product)#</td>
                                    <td>#encodeForHTML(orderRow.source)#</td>
                                    <td>#encodeForHTML(orderRow.status)#</td>
                                    <td class="text-nowrap">
                                        <cfif len(orderRow.starts) AND len(orderRow.ends)>
                                            #encodeForHTML(orderRow.starts)# a #encodeForHTML(orderRow.ends)#
                                        <cfelseif len(orderRow.starts)>
                                            Desde #encodeForHTML(orderRow.starts)#
                                        <cfelseif len(orderRow.ends)>
                                            Até #encodeForHTML(orderRow.ends)#
                                        <cfelse>
                                            &mdash;
                                        </cfif>
                                    </td>
                                    <td class="text-end text-nowrap">#encodeForHTML(lsCurrencyFormat(orderRow.total,"local","pt_BR"))#</td>
                                </tr>
                            </cfloop>
                        </tbody>
                    </table>
                </div>
            <cfelse>
                <p class="text-muted mb-0">Nenhum pedido encontrado nesta página.</p>
            </cfif>
            <cfif ordersPage.page GT 1 OR ordersPage.hasNext>
                <nav class="d-flex flex-wrap align-items-center gap-2 mt-3" aria-label="Páginas de pedidos comerciais">
                    <cfif ordersPage.page GT 1>
                        <a class="btn btn-sm btn-outline-light" href="#encodeForHTMLAttribute(ordersQuery & '&pagina=' & (ordersPage.page-1))#">Anterior</a>
                    </cfif>
                    <span class="small text-muted">Página #ordersPage.page#</span>
                    <cfif ordersPage.hasNext>
                        <a class="btn btn-sm btn-outline-light" href="#encodeForHTMLAttribute(ordersQuery & '&pagina=' & (ordersPage.page+1))#">Próxima</a>
                    </cfif>
                </nav>
            </cfif>
        </cfif>
    </section>
</cfoutput>
