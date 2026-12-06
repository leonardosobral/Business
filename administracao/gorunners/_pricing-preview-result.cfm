<cfif getBaseTemplatePath() EQ getCurrentTemplatePath()><cfheader statuscode="404"/><cfabort/></cfif>
<cfset pricingReport = pricingColumn.data/>
<cfoutput>
<article class="business-panel h-100">
    <h3 class="h6 mb-2">#encodeForHTML(pricingColumn.label)#</h3>
    <cfif pricingReport.status NEQ "ready">
        <p class="alert alert-warning mb-0" role="alert">#encodeForHTML(pricingReport.message ?: "Não foi possível consultar o motor de preços do GoRunners. Tente novamente.")#</p>
    <cfelse>
        <cfset pricingQuote = pricingReport.quote/>
        <p class="fs-3 fw-bold mb-0">#previewBRL(pricingQuote.total_brl)#</p>
        <p class="small text-muted mb-3">
            #previewBRL(pricingQuote.total_brl / max(1,pricingQuote.days))# por dia
            · tabela versão #previewNumber(pricingQuote.pricing_version)#
        </p>
        <dl class="row g-1 mb-3 small">
            <dt class="col-7 fw-normal text-muted">Duração</dt>
            <dd class="col-5 text-end mb-0">#previewNumber(pricingQuote.days)# dias</dd>
            <cfif pricingQuote.product NEQ "sponsored_competition">
                <dt class="col-7 fw-normal text-muted">Áreas</dt>
                <dd class="col-5 text-end mb-0">#previewNumber(pricingQuote.hex_count)#</dd>
            </cfif>
            <dt class="col-7 fw-normal text-muted">Subtotal bruto</dt>
            <dd class="col-5 text-end mb-0">#previewBRL(pricingQuote.gross_brl)#</dd>
            <cfif pricingQuote.duration_discount_pct GT 0>
                <dt class="col-7 fw-normal text-muted">Desconto por duração</dt>
                <dd class="col-5 text-end mb-0">−#previewNumber(pricingQuote.duration_discount_pct,"0.00")#%</dd>
            </cfif>
            <cfif pricingQuote.city_multiplier NEQ 1>
                <dt class="col-7 fw-normal text-muted">Multiplicador por cidade</dt>
                <dd class="col-5 text-end mb-0">×#previewNumber(pricingQuote.city_multiplier,"0.0000")#</dd>
            </cfif>
            <cfif pricingQuote.seller_discount_pct GT 0>
                <dt class="col-7 fw-normal text-muted">Desconto do vendedor</dt>
                <dd class="col-5 text-end mb-0">−#previewNumber(pricingQuote.seller_discount_pct,"0.00")#%</dd>
            </cfif>
            <cfif structKeyExists(pricingQuote,"override_brl") AND NOT isNull(pricingQuote.override_brl)>
                <dt class="col-7 fw-normal text-muted">Preço negociado</dt>
                <dd class="col-5 text-end mb-0">#previewBRL(pricingQuote.override_brl)#</dd>
            </cfif>
        </dl>
        <cfif arrayLen(pricingReport.tiers) AND pricingQuote.product NEQ "sponsored_challenge">
            <h4 class="h6">Faixas de preço</h4>
            <div class="table-responsive" role="region" aria-label="Faixas de preço" tabindex="0">
                <table class="table table-sm business-table mb-3">
                    <thead><tr><th scope="col">Faixa</th><th scope="col" class="text-end">Áreas</th><th scope="col" class="text-end">Subtotal diário</th></tr></thead>
                    <tbody><cfloop array="#pricingReport.tiers#" item="pricingTier">
                        <tr>
                            <th scope="row">#encodeForHTML(pricingTier.label)#</th>
                            <td class="text-end">#previewNumber(pricingTier.count)#</td>
                            <td class="text-end">#previewBRL(pricingTier.daily)#</td>
                        </tr>
                    </cfloop></tbody>
                </table>
            </div>
            <details class="mb-3">
                <summary>Preços por área</summary>
                <div class="table-responsive" role="region" aria-label="Preços por área" tabindex="0">
                    <table class="table table-sm business-table mt-2 mb-0">
                        <thead><tr><th scope="col">ID H3</th><th scope="col">Faixa</th><th scope="col" class="text-end">Tráfego</th><th scope="col" class="text-end">Preço diário</th></tr></thead>
                        <tbody><cfloop array="#pricingQuote.lines#" item="pricingLine">
                            <tr>
                                <th scope="row"><code>#encodeForHTML(pricingLine.hex_id)#</code></th>
                                <td>#encodeForHTML(pricingLine.tier_label)#</td>
                                <td class="text-end">#previewNumber(pricingLine.traffic)#</td>
                                <td class="text-end">#previewBRL(pricingLine.daily_brl)#</td>
                            </tr>
                        </cfloop></tbody>
                    </table>
                </div>
            </details>
        </cfif>
        <cfif pricingQuote.product EQ "sponsor_zone" OR pricingQuote.product EQ "naming_right">
            <cfif arrayLen(pricingQuote.conflicts)>
                <cfset pricingConflictLabels = {sponsor_zone:"Zona patrocinada",naming_right:"Direito de nome",hold:"Reserva temporária"}/>
                <div class="alert alert-warning mb-0">
                    <h4 class="h6">Conflitos de disponibilidade (#previewNumber(arrayLen(pricingQuote.conflicts))#)</h4>
                    <ul class="mb-0">
                        <cfloop array="#pricingQuote.conflicts#" item="pricingConflict">
                            <li><code>#encodeForHTML(pricingConflict.hex_id)#</code>
                                · #encodeForHTML(pricingConflictLabels[pricingConflict.reason] ?: "Área indisponível")#
                                <cfif len(pricingConflict.until ?: "")>· até #previewConflictDay(pricingConflict.until)#</cfif>
                            </li>
                        </cfloop>
                    </ul>
                </div>
            <cfelse>
                <p class="small text-muted mb-0">Nenhum conflito no período consultado.</p>
            </cfif>
        </cfif>
    </cfif>
</article>
</cfoutput>
