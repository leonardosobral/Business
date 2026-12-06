<cfif NOT (REQUEST.goRunnersCampaignPage ?: false)>
    <cfheader statuscode="403"/><cfabort/>
</cfif>
<cfscript>
campaignPath = "/administracao/gorunners/campanhas.cfm";
campaignSections = [
    {key="competicoes", label="Competições"},
    {key="desafios", label="Desafios"},
    {key="nova", label="Nova campanha"}
];
campaignProducts = [
    {key="sponsored_competition", label="Competição patrocinada", section="competicoes"},
    {key="sponsored_challenge", label="Desafio patrocinado", section="desafios"}
];
campaignCriteria = {
    sponsored_competition=[
        {key="total_distance_km",label="Mais quilômetros"}, {key="most_hexes_captured",label="Mais áreas conquistadas"},
        {key="most_activities",label="Mais corridas"}, {key="total_moving_time",label="Maior tempo em movimento"},
        {key="most_connected_areas",label="Maior território conectado"}
    ],
    sponsored_challenge=[
        {key="distance_km",label="Distância em quilômetros"}, {key="activities",label="Quantidade de corridas"},
        {key="hex_new",label="Novas áreas conquistadas"}, {key="hex_total",label="Total de áreas"},
        {key="hex_visit_list",label="Visitar uma lista de áreas"}
    ]
};
campaignRequestedProduct = campaignForm.produto ?: (URL.produto ?: "");
campaignType = isSimpleValue(campaignRequestedProduct) && compare(campaignRequestedProduct, "sponsored_challenge") EQ 0
    ? campaignProducts[2] : campaignProducts[1];
if (campaignSection EQ "competicoes") campaignType = campaignProducts[1];
if (campaignSection EQ "desafios") campaignType = campaignProducts[2];
campaignIsChallenge = campaignType.key EQ "sponsored_challenge";
campaignOriginal = "https://gorunners.roadrunners.run/admin/" & (campaignIsChallenge ? "challenges" : "competitions");

function grCampaignField(required string key) {
    return encodeForHTMLAttribute(campaignForm[arguments.key] ?: "");
}

function grCampaignDate(required string iso) {
    return mid(arguments.iso, 9, 2) & "/" & mid(arguments.iso, 6, 2) & "/" & left(arguments.iso, 4);
}
</cfscript>
<cfoutput>
<div class="business-page">
    <header class="business-page-header mb-3">
        <h1 class="business-page-title mb-0">Competições e desafios patrocinados</h1>
    </header>

    <nav class="nav business-tabs mb-3" aria-label="Gestão de campanhas patrocinadas">
        <cfloop array="#campaignSections#" item="campaignTab">
            <a class="nav-link<cfif campaignSection EQ campaignTab.key> active</cfif>" href="#campaignPath#?secao=#campaignTab.key#"
               <cfif campaignSection EQ campaignTab.key>aria-current="page"</cfif>>#campaignTab.label#</a>
        </cfloop>
    </nav>

    <cfif len(campaignNotice ?: "")>
        <div class="alert alert-success" role="status">
            #encodeForHTML(campaignNotice)#
            <cfif val(campaignOrderId ?: 0) GT 0>
                <a class="alert-link" href="https://gorunners.roadrunners.run/admin/comercial/pedidos?order=#encodeForURL(numberFormat(campaignOrderId,'0'))#" target="_blank" rel="noopener noreferrer">Abrir pedido no GoRunners</a>
            </cfif>
        </div>
    </cfif>
    <cfif len(campaignError ?: "")><div class="alert alert-warning" role="alert">#encodeForHTML(campaignError)#</div></cfif>

    <cfset campaignListUrl = campaignPath & "?secao=" & campaignSection
        & ((campaignOwnOnly ?: false) ? "&escopo=proprios" : "")
        & (len(campaignOrders.statusFilter ?: "") ? "&situacao=" & encodeForURL(campaignOrders.statusFilter) : "")/>
    <cfset campaignListPageUrl = campaignListUrl & ((campaignOrders.page ?: 1) GT 1 ? "&pagina=" & campaignOrders.page : "")/>
    <cfif NOT structIsEmpty(campaignCancellation ?: {})>
        <cfset cancelOrderId = numberFormat(campaignCancellation.id, "0")/>
        <section class="business-panel" aria-labelledby="gr-campaign-cancel-title">
            <h2 id="gr-campaign-cancel-title" class="h5 mb-3">Confirmar cancelamento do pedido #cancelOrderId#</h2>
            <dl class="row g-2 mb-3">
                <div class="col-12 col-md-6"><dt>Campanha</dt><dd>#encodeForHTML(campaignCancellation.title ?: campaignType.label)#</dd></div>
                <cfif len(campaignCancellation.sponsor ?: "")>
                    <div class="col-12 col-md-6"><dt>Marca</dt><dd>#encodeForHTML(campaignCancellation.sponsor)#</dd></div>
                </cfif>
                <div class="col-12 col-md-6"><dt>Situação</dt><dd>Aguardando pagamento</dd></div>
                <div class="col-12 col-md-6"><dt>Valor</dt><dd>#encodeForHTML(lsCurrencyFormat(campaignCancellation.total, "local", "pt_BR"))#</dd></div>
            </dl>
            <p>O pedido ficará cancelado no GoRunners e a campanha ficará fora do jogo. Pagamentos externos, se houver, exigem tratamento separado.</p>
            <form method="post" action="#encodeForHTMLAttribute(campaignListPageUrl)#">
                <input type="hidden" name="csrf" value="#encodeForHTMLAttribute(campaignCsrf)#"/>
                <input type="hidden" name="cancel_nonce" value="#encodeForHTMLAttribute(campaignCancellation.nonce)#"/>
                <div class="mb-3">
                    <label for="gr-campaign-cancel-reason" class="form-label">Motivo (opcional)</label>
                    <textarea class="form-control" id="gr-campaign-cancel-reason" name="motivo" rows="2" maxlength="500"></textarea>
                </div>
                <div class="d-flex flex-wrap gap-2">
                    <button type="submit" class="btn btn-danger" name="acao" value="cancelar">Confirmar cancelamento</button>
                    <a class="btn btn-outline-light" href="#encodeForHTMLAttribute(campaignListPageUrl)#">Voltar aos pedidos</a>
                </div>
            </form>
        </section>
    <cfelseif NOT structIsEmpty(campaignPayment ?: {})>
        <cfset paymentOrderId = numberFormat(campaignPayment.id, "0")/>
        <section class="business-panel" aria-labelledby="gr-campaign-payment-title">
            <h2 id="gr-campaign-payment-title" class="h5 mb-3">Confirmar pagamento do pedido #paymentOrderId#</h2>
            <dl class="row g-2 mb-3">
                <div class="col-12 col-md-6"><dt>Campanha</dt><dd>#encodeForHTML(campaignPayment.title ?: campaignType.label)#</dd></div>
                <cfif len(campaignPayment.sponsor ?: "")>
                    <div class="col-12 col-md-6"><dt>Marca</dt><dd>#encodeForHTML(campaignPayment.sponsor)#</dd></div>
                </cfif>
                <div class="col-12 col-md-6"><dt>Valor do pedido</dt><dd>#encodeForHTML(lsCurrencyFormat(campaignPayment.total, "local", "pt_BR"))#</dd></div>
            </dl>
            <p>Confirme apenas após receber o valor integral fora do GoRunners. Ao confirmar, o GoRunners registra o recebimento e #campaignIsChallenge ? "publica o desafio" : "abre a competição"#.</p>
            <form method="post" action="#encodeForHTMLAttribute(campaignListPageUrl)#">
                <input type="hidden" name="csrf" value="#encodeForHTMLAttribute(campaignCsrf)#"/>
                <input type="hidden" name="payment_nonce" value="#encodeForHTMLAttribute(campaignPayment.nonce)#"/>
                <div class="mb-3">
                    <label for="gr-campaign-payment-reference" class="form-label">Referência do pagamento (opcional)</label>
                    <input class="form-control" id="gr-campaign-payment-reference" name="referencia" maxlength="120"/>
                </div>
                <div class="d-flex flex-wrap gap-2">
                    <button type="submit" class="btn btn-warning" name="acao" value="receber">Confirmar pagamento</button>
                    <a class="btn btn-outline-light" href="#encodeForHTMLAttribute(campaignListPageUrl)#">Voltar aos pedidos</a>
                </div>
            </form>
        </section>
    <cfelseif NOT structIsEmpty(campaignEdit ?: {})>
        <cfset editOrderId = numberFormat(campaignEdit.id, "0")/>
        <section class="business-panel" aria-labelledby="gr-campaign-edit-title">
            <h2 id="gr-campaign-edit-title" class="h5 mb-3">Editar campanha do pedido #editOrderId#</h2>
            <form class="row g-3" method="post" action="#encodeForHTMLAttribute(campaignListPageUrl)#">
                <input type="hidden" name="csrf" value="#encodeForHTMLAttribute(campaignCsrf)#"/>
                <input type="hidden" name="edit_nonce" value="#encodeForHTMLAttribute(campaignEdit.nonce)#"/>
                <div class="col-12">
                    <label class="form-label" for="gr-campaign-edit-name">Título da campanha</label>
                    <input class="form-control" id="gr-campaign-edit-name" name="titulo" required minlength="3" maxlength="120"
                           value="#encodeForHTMLAttribute(campaignEdit.title ?: '')#"/>
                </div>
                <div class="col-12 col-md-6">
                    <label class="form-label" for="gr-campaign-edit-brand">Nome público da marca</label>
                    <input class="form-control" id="gr-campaign-edit-brand" name="marca" required minlength="2" maxlength="80"
                           value="#encodeForHTMLAttribute(campaignEdit.brand_name ?: '')#"/>
                </div>
                <div class="col-12 col-md-6">
                    <label class="form-label" for="gr-campaign-edit-logo">URL do logotipo</label>
                    <input class="form-control" id="gr-campaign-edit-logo" name="logo" type="url" maxlength="1000" aria-describedby="gr-campaign-edit-logo-help"
                           value="#encodeForHTMLAttribute(campaignEdit.logo_url ?: '')#"/>
                    <div class="form-text" id="gr-campaign-edit-logo-help">Deixe em branco para manter o logotipo atual. Use HTTPS para um novo endereço.</div>
                </div>
                <div class="col-12">
                    <label class="form-label" for="gr-campaign-edit-description">Descrição</label>
                    <textarea class="form-control" id="gr-campaign-edit-description" name="descricao" rows="3" maxlength="4000">#encodeForHTML(campaignEdit.description ?: "")#</textarea>
                </div>
                <cfif campaignIsChallenge>
                    <div class="col-12 col-md-6">
                        <label class="form-label" for="gr-campaign-edit-plaque">Título da placa</label>
                        <input class="form-control" id="gr-campaign-edit-plaque" name="placa"<cfif structKeyExists(campaignEdit, "plaque_required") ? campaignEdit.plaque_required : len(campaignEdit.plaque_title ?: "")> required</cfif> maxlength="60"
                               value="#encodeForHTMLAttribute(campaignEdit.plaque_title ?: '')#"/>
                    </div>
                <cfelse>
                    <cfset campaignEditRulesRequired = structKeyExists(campaignEdit, "rules_required") ? campaignEdit.rules_required
                        : len(campaignEdit.rules ?: "") AND NOT (campaignEdit.rules_document_present ?: false)/>
                    <div class="col-12">
                        <label class="form-label" for="gr-campaign-edit-rules">Texto do regulamento<cfif NOT campaignEditRulesRequired> (opcional)</cfif></label>
                        <textarea class="form-control" id="gr-campaign-edit-rules" name="regras" rows="4" maxlength="8000"<cfif campaignEditRulesRequired> required</cfif>>#encodeForHTML(campaignEdit.rules ?: "")#</textarea>
                    </div>
                </cfif>
                <div class="col-12 d-flex flex-wrap gap-2">
                    <button type="submit" class="btn btn-warning" name="acao" value="editar-pedido">Salvar alterações</button>
                    <a class="btn btn-outline-light" href="#encodeForHTMLAttribute(campaignListPageUrl)#">Voltar aos pedidos</a>
                </div>
            </form>
        </section>
    <cfelseif campaignSection NEQ "nova">
        <section class="business-panel" aria-labelledby="gr-campaign-list-title">
            <div class="d-flex flex-wrap align-items-start justify-content-between gap-2 mb-3">
                <h2 id="gr-campaign-list-title" class="h5 mb-0">#campaignIsChallenge ? "Desafios patrocinados" : "Competições patrocinadas"#</h2>
                <a class="btn btn-sm btn-outline-light" href="#campaignOriginal#" target="_blank" rel="noopener noreferrer">Abrir gestão no GoRunners</a>
            </div>
            <cfif campaignOrders.state NEQ "ready">
                <div class="alert alert-warning mb-0" role="alert">
                    Não foi possível consultar os pedidos de campanha.
                    <a class="alert-link" href="#encodeForHTMLAttribute(campaignListUrl)#">Tentar novamente</a>
                </div>
            <cfelse>
                <form class="d-flex flex-wrap align-items-end gap-2 mb-3" method="get" action="#campaignPath#">
                    <input type="hidden" name="secao" value="#campaignSection#"/>
                    <div>
                        <label class="form-label mb-1" for="gr-campaign-scope">Pedidos</label>
                        <select class="form-select" id="gr-campaign-scope" name="escopo">
                            <option value="">Todos os pedidos</option>
                            <option value="proprios"<cfif campaignOwnOnly ?: false> selected</cfif>>Pedidos desta integração</option>
                        </select>
                    </div>
                    <div>
                        <label class="form-label mb-1" for="gr-campaign-status">Situação do pedido</label>
                        <select class="form-select" id="gr-campaign-status" name="situacao">
                            <option value="">Todas</option>
                            <cfloop array="#campaignOrders.statusOptions#" item="campaignStatus">
                                <option value="#encodeForHTMLAttribute(campaignStatus.id)#"<cfif campaignOrders.statusFilter EQ campaignStatus.id> selected</cfif>>#encodeForHTML(campaignStatus.label)#</option>
                            </cfloop>
                        </select>
                    </div>
                    <button type="submit" class="btn btn-sm btn-warning mb-1">Filtrar</button>
                </form>
                <cfif NOT (campaignOwnOnly ?: false)>
                    <p class="small text-muted">Use Pedidos desta integração para editar campanhas pendentes, registrar recebimentos externos ou cancelar pedidos.</p>
                </cfif>
                <cfif arrayLen(campaignOrders.rows)>
                    <div class="table-responsive" role="region" aria-label="Pedidos de campanha" tabindex="0">
                        <table class="table table-sm business-table align-middle mb-0">
                            <thead><tr><th scope="col">Campanha</th><th scope="col">Situação</th><th scope="col">Período</th><th scope="col" class="text-end">Valor</th><th scope="col">Ações</th></tr></thead>
                            <tbody><cfloop array="#campaignOrders.rows#" item="campaignRow">
                                <cfset campaignRowId = numberFormat(campaignRow.id, "0")/>
                                <tr>
                                    <th scope="row">
                                        #encodeForHTML(campaignRow.title ?: ("Pedido " & campaignRowId))#
                                        <span class="d-block small text-muted fw-normal">#encodeForHTML(campaignRow.sponsor ?: "")#</span>
                                    </th>
                                    <td>#encodeForHTML(campaignRow.status)#</td>
                                    <td class="text-nowrap">#encodeForHTML(campaignRow.starts ?: "—")# a #encodeForHTML(campaignRow.ends ?: "—")#</td>
                                    <td class="text-end text-nowrap">#encodeForHTML(lsCurrencyFormat(campaignRow.total,"local","pt_BR"))#</td>
                                    <td>
                                        <a class="d-block" href="/administracao/gorunners/?aba=relatorio-pedido&amp;pedido=#encodeForURL(campaignRowId)#" aria-label="Relatório do pedido #campaignRowId#">Relatório</a>
                                        <a class="d-block" href="https://gorunners.roadrunners.run/admin/comercial/pedidos?order=#encodeForURL(campaignRowId)#" target="_blank" rel="noopener noreferrer" aria-label="Pedido #campaignRowId# no GoRunners">Pedido #campaignRowId#</a>
                                        <cfif (campaignOwnOnly ?: false) AND (campaignRow.statusCode ?: "") EQ "pending_payment" AND (campaignRow.unpaid ?: false)>
                                            <cfif campaignRow.editEligible ?: false>
                                                <a class="d-block mt-1"
                                                   href="#encodeForHTMLAttribute(campaignListPageUrl & '&editar_pedido=' & encodeForURL(campaignRowId))#"
                                                   aria-label="Editar campanha do pedido #campaignRowId#">Editar campanha</a>
                                            </cfif>
                                            <cfif campaignRow.paymentEligible ?: false>
                                                <a class="d-block mt-1"
                                                   href="#encodeForHTMLAttribute(campaignListPageUrl & '&pagar=' & encodeForURL(campaignRowId))#"
                                                   aria-label="Registrar pagamento do pedido #campaignRowId#">Registrar pagamento</a>
                                            </cfif>
                                            <a class="d-block text-danger mt-1"
                                               href="#encodeForHTMLAttribute(campaignListPageUrl & '&cancelar=' & encodeForURL(campaignRowId))#"
                                               aria-label="Cancelar pedido #campaignRowId#">Cancelar pedido</a>
                                        </cfif>
                                    </td>
                                </tr>
                            </cfloop></tbody>
                        </table>
                    </div>
                <cfelse>
                    <p class="text-muted mb-1">Nenhum pedido encontrado para esta seleção.</p>
                    <cfif NOT len(campaignOrders.statusFilter) AND campaignOrders.page EQ 1>
                        <a href="#campaignPath#?secao=nova&amp;produto=#campaignType.key#">Preparar #campaignIsChallenge ? "um desafio" : "uma competição"#</a>
                    </cfif>
                </cfif>
                <cfif campaignOrders.page GT 1 OR campaignOrders.hasNext>
                    <nav class="d-flex flex-wrap align-items-center gap-2 mt-3" aria-label="Páginas de pedidos de campanha">
                        <cfif campaignOrders.page GT 1><a class="btn btn-sm btn-outline-light" href="#encodeForHTMLAttribute(campaignListUrl & '&pagina=' & (campaignOrders.page-1))#">Anterior</a></cfif>
                        <span class="small text-muted">Página #campaignOrders.page#</span>
                        <cfif campaignOrders.hasNext><a class="btn btn-sm btn-outline-light" href="#encodeForHTMLAttribute(campaignListUrl & '&pagina=' & (campaignOrders.page+1))#">Próxima</a></cfif>
                    </nav>
                </cfif>
            </cfif>
        </section>
    <cfelseif NOT structIsEmpty(campaignDraft)>
        <cfset draftType = campaignDraft.product EQ "sponsored_challenge" ? campaignProducts[2] : campaignProducts[1]/>
        <section class="business-panel" aria-labelledby="gr-campaign-review-title">
            <h2 id="gr-campaign-review-title" class="h5 mb-3">Revisar pedido de campanha</h2>
            <dl class="row g-2 mb-3">
                <div class="col-12 col-md-6"><dt>Campanha</dt><dd>#encodeForHTML(campaignDraft.orderInput.campaign.title)#</dd></div>
                <div class="col-12 col-md-6"><dt>Tipo</dt><dd>#draftType.label#</dd></div>
                <div class="col-12 col-md-6"><dt>Marca</dt><dd>#encodeForHTML(campaignDraft.orderInput.brand.name)#</dd></div>
                <div class="col-12 col-md-6"><dt>Período</dt><dd>#grCampaignDate(campaignDraft.startsOn)# a #grCampaignDate(campaignDraft.endsOn)# (fim exclusivo)</dd></div>
                <div class="col-12 col-md-6"><dt>Valor</dt><dd>#encodeForHTML(lsCurrencyFormat(campaignDraft.amount,"local","pt_BR"))#</dd></div>
                <cfif campaignDraft.hexCount GT 0><div class="col-12 col-md-6"><dt>Áreas-alvo</dt><dd>#campaignDraft.hexCount#</dd></div></cfif>
            </dl>
            <p class="small text-muted">A confirmação registra um pedido aguardando pagamento. A cobrança é tratada à parte, e a moderação e a publicação são feitas pelo GoRunners.</p>
            <form class="d-flex flex-wrap align-items-center gap-2" method="post" action="#campaignPath#?secao=nova">
                <input type="hidden" name="csrf" value="#encodeForHTMLAttribute(campaignCsrf)#"/>
                <input type="hidden" name="draft_id" value="#encodeForHTMLAttribute(campaignDraft.id)#"/>
                <button type="submit" class="btn btn-warning" name="acao" value="confirmar">Criar pedido pendente</button>
                <a class="btn btn-outline-light" href="#campaignPath#?secao=nova&amp;editar=#encodeForURL(campaignDraft.id)#">Voltar à configuração</a>
            </form>
        </section>
    <cfelse>
        <section class="business-panel" aria-labelledby="gr-new-campaign-title">
            <h2 id="gr-new-campaign-title" class="h5 mb-3">Configurar campanha</h2>
            <nav class="nav business-tabs mb-3" aria-label="Tipo de campanha">
                <cfloop array="#campaignProducts#" item="campaignProduct">
                    <a class="nav-link<cfif campaignType.key EQ campaignProduct.key> active</cfif>" href="#campaignPath#?secao=nova&amp;produto=#campaignProduct.key#"
                       <cfif campaignType.key EQ campaignProduct.key>aria-current="page"</cfif>>#campaignProduct.label#</a>
                </cfloop>
            </nav>
            <form method="post" action="#campaignPath#?secao=nova" class="row g-3">
                <input type="hidden" name="csrf" value="#encodeForHTMLAttribute(campaignCsrf)#"/>
                <input type="hidden" name="produto" value="#campaignType.key#"/>
                <div class="col-12 col-md-6"><label class="form-label" for="gr-campaign-brand">Nome público da marca</label><input class="form-control" id="gr-campaign-brand" name="marca" required minlength="2" maxlength="80" value="#grCampaignField('marca')#"/></div>
                <div class="col-12 col-md-6"><label class="form-label" for="gr-campaign-logo">URL do logotipo (HTTPS)</label><input class="form-control" id="gr-campaign-logo" name="logo" type="url" required maxlength="1000" value="#grCampaignField('logo')#"/></div>
                <div class="col-12 col-md-6"><label class="form-label" for="gr-campaign-title">Título da campanha</label><input class="form-control" id="gr-campaign-title" name="titulo" required minlength="3" maxlength="120" value="#grCampaignField('titulo')#"/></div>
                <div class="col-12 col-md-6"><label class="form-label" for="gr-campaign-customer">Comprador ou empresa</label><input class="form-control" id="gr-campaign-customer" name="cliente" required maxlength="200" value="#grCampaignField('cliente')#"/></div>
                <div class="col-12 col-md-4"><label class="form-label" for="gr-campaign-start">Data inicial</label><input class="form-control" id="gr-campaign-start" name="inicio" type="date" required value="#grCampaignField('inicio')#"/></div>
                <div class="col-12 col-md-4"><label class="form-label" for="gr-campaign-end">Data em que sai do ar</label><input class="form-control" id="gr-campaign-end" name="fim" type="date" required aria-describedby="gr-campaign-end-help" value="#grCampaignField('fim')#"/><div class="form-text" id="gr-campaign-end-help">Termina no início do dia escolhido (00h em Brasília).</div></div>
                <div class="col-12 col-md-4"><label class="form-label" for="gr-campaign-amount">Valor negociado (R$)</label><input class="form-control" id="gr-campaign-amount" name="valor" inputmode="decimal" maxlength="20" aria-describedby="gr-campaign-amount-help" value="#grCampaignField('valor')#"/><div class="form-text" id="gr-campaign-amount-help">Preencha quando o produto estiver sem preço na tabela.</div></div>
                <div class="col-12"><label class="form-label" for="gr-campaign-description">Descrição</label><textarea class="form-control" id="gr-campaign-description" name="descricao" rows="3" maxlength="4000">#encodeForHTML(campaignForm.descricao ?: "")#</textarea></div>
                <div class="col-12 col-md-6">
                    <label class="form-label" for="gr-campaign-criterion">#campaignIsChallenge ? "Tipo de meta" : "Critério de classificação"#</label>
                    <select class="form-select" id="gr-campaign-criterion" name="criterio" required>
                        <cfloop array="#campaignCriteria[campaignType.key]#" item="campaignCriterion">
                            <option value="#campaignCriterion.key#"<cfif (campaignForm.criterio ?: "") EQ campaignCriterion.key> selected</cfif>>#campaignCriterion.label#</option>
                        </cfloop>
                    </select>
                </div>
                <cfif campaignIsChallenge>
                    <div class="col-12 col-md-3"><label class="form-label" for="gr-campaign-target">Meta</label><input class="form-control" id="gr-campaign-target" type="number" min="1" step="1" name="meta" aria-describedby="gr-campaign-target-help" value="#grCampaignField('meta')#"/><div class="form-text" id="gr-campaign-target-help">Para uma lista de áreas, a meta vem da quantidade de hexágonos.</div></div>
                    <div class="col-12 col-md-3"><label class="form-label" for="gr-campaign-period">Periodicidade</label><select class="form-select" id="gr-campaign-period" name="periodo"><option value="week">Semanal</option><option value="month"<cfif (campaignForm.periodo ?: "") EQ "month"> selected</cfif>>Mensal</option></select></div>
                    <div class="col-12 col-md-6"><label class="form-label" for="gr-campaign-plaque">Título da placa</label><input class="form-control" id="gr-campaign-plaque" name="placa" required maxlength="60" value="#grCampaignField('placa')#"/></div>
                    <div class="col-12 col-md-6"><label class="form-label" for="gr-campaign-areas">IDs dos hexágonos</label><textarea class="form-control" id="gr-campaign-areas" name="areas" rows="3" aria-describedby="gr-campaign-areas-help">#encodeForHTML(campaignForm.areas ?: "")#</textarea><div class="form-text" id="gr-campaign-areas-help">Para visitar uma lista de áreas, informe os IDs H3 separados por vírgula, espaço ou quebra de linha.</div></div>
                <cfelse>
                    <div class="col-12"><label class="form-label" for="gr-campaign-rules">Regulamento</label><textarea class="form-control" id="gr-campaign-rules" name="regras" required rows="4" maxlength="8000">#encodeForHTML(campaignForm.regras ?: "")#</textarea></div>
                </cfif>
                <div class="col-12"><button type="submit" class="btn btn-warning" name="acao" value="simular">Simular e revisar</button></div>
            </form>
        </section>
    </cfif>
</div>
</cfoutput>
