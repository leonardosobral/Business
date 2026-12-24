<cfif NOT structKeyExists(VARIABLES,"databaseReady")><cfheader statuscode="404"/><cfabort/></cfif>
<cfoutput>
<header class="d-flex flex-wrap justify-content-between align-items-start gap-2 mb-3">
    <div>
        <h1 class="h4 mb-1"><cfif section EQ "nova">Registrar venda de animação<cfelse>Animações patrocinadas</cfif></h1>
        <p class="small text-muted mb-0">GoRunners · Mapa web no desktop e no celular</p>
    </div>
    <nav aria-label="Animações patrocinadas" class="d-flex flex-wrap gap-2">
        <cfif section NEQ "lista"><a href="#path#" class="btn btn-sm btn-outline-light">Ver vendas</a></cfif>
        <cfif databaseReady AND section NEQ "nova"><a href="#path#?view=nova" class="btn btn-sm btn-warning">Registrar venda</a></cfif>
    </nav>
</header>

<cfif len(fault)><p class="alert alert-warning" role="alert">#h(fault)#</p></cfif>
<cfif len(notice) AND !len(fault)><p class="alert alert-success" role="status">#h(notice)#</p></cfif>

<cfif NOT databaseReady>
    <p class="alert alert-warning">O cadastro de vendas de animações está indisponível no momento.</p>
<cfelseif section EQ "nova">
    <section class="business-panel p-3 p-md-4">
    <cfif arrayLen(accounts) EQ 0><p class="mb-0">Nenhuma conta anunciante ativa foi encontrada.</p><cfelse>
        <form method="post" action="#path#?view=nova" class="row g-3">
            <input type="hidden" name="csrf" value="#a(csrf)#">
            <input type="hidden" name="action" value="create">
            <input type="hidden" name="reference" value="#a(creationReference)#">
            <div class="col-md-6">
                <label for="ad-account" class="form-label">Conta anunciante</label>
                <select class="form-select" id="ad-account" name="account_id" required>
                    <option value="">Selecione a conta</option>
                    <cfloop array="#accounts#" item="account"><option value="#a(account.id)#"<cfif paramText(form,"account_id") EQ account.id> selected</cfif>>#h(account.name)#</option></cfloop>
                </select>
            </div>
            <div class="col-md-6"><label for="ad-name" class="form-label">Marca exibida no mapa</label>
                <input class="form-control" id="ad-name" name="name" required maxlength="48" value="#a(paramText(form,'name'))#"></div>
            <div class="col-md-6"><label for="ad-format" class="form-label">Formato</label>
                <select class="form-select" name="format" id="ad-format" required>
                    <cfloop list="rocket,airliner,tow,fireworks" index="format"><option value="#format#"<cfif paramText(form,'format') EQ format> selected</cfif>>#h(formats[format])#</option></cfloop>
                </select></div>
            <div class="col-md-6"><label for="ad-environment" class="form-label">Ambiente</label>
                <select class="form-select" name="environment" id="ad-environment" required>
                    <option value="test">Homologação</option><option value="live"<cfif paramText(form,'environment') EQ 'live'> selected</cfif>>Veiculação</option>
                </select></div>
            <div class="col-md-6"><label for="ad-start" class="form-label">Início</label>
                <input class="form-control" type="date" id="ad-start" name="starts_on" required value="#a(paramText(form,'starts_on'))#"></div>
            <div class="col-md-6"><label for="ad-end" class="form-label">Término <span class="small text-muted">(primeiro dia fora do ar)</span></label>
                <input class="form-control" type="date" id="ad-end" name="ends_on" required value="#a(paramText(form,'ends_on'))#"></div>
            <div class="col-md-6"><label for="ad-amount" class="form-label">Valor negociado (R$)</label>
                <input class="form-control" id="ad-amount" name="amount" inputmode="decimal" placeholder="500,00" maxlength="15" required value="#a(paramText(form,'amount'))#"></div>
            <div class="col-md-6"><label for="ad-order" class="form-label">Referência da proposta ou pedido externo <span class="small text-muted">(opcional)</span></label>
                <input class="form-control" id="ad-order" name="order_reference" maxlength="120" value="#a(paramText(form,'order_reference'))#"></div>
            <div class="col-12"><button class="btn btn-warning" type="submit">Registrar venda</button></div>
        </form>
    </cfif>
    </section>
<cfelseif section EQ "lista">
    <cfif !media.configured("test") OR !media.configured("live")>
        <p class="alert alert-warning">O envio ao GoRunners depende da credencial <code>media:write</code> do ambiente. <cfif !media.configured("test")>Homologação aguarda configuração. </cfif><cfif !media.configured("live")>Veiculação aguarda configuração.</cfif></p>
    </cfif>
    <form method="get" action="#path#" class="d-flex flex-wrap align-items-end gap-2 mb-3" aria-label="Filtrar vendas">
        <div><label class="form-label" for="ad-environment-filter">Ambiente</label>
            <select id="ad-environment-filter" name="ambiente" class="form-select">
                <option value="">Todos</option>
                <cfloop list="test,live" index="envName"><option value="#envName#"<cfif environmentFilter EQ envName> selected</cfif>>#h(environments[envName])#</option></cfloop>
            </select></div>
        <button class="btn btn-outline-light" type="submit">Filtrar</button>
    </form>
    <cfif arrayLen(listing.rows)>
        <div class="table-responsive business-panel"><table class="table align-middle mb-0">
            <thead><tr><th scope="col">Anunciante</th><th scope="col">Formato</th><th scope="col">Período</th><th scope="col">Valor</th><th scope="col">Recebimento</th></tr></thead>
            <tbody><cfloop array="#listing.rows#" item="listed">
                <tr><th scope="row"><a class="link-warning" href="#path#?ref=#encodeForURL(listed.reference)#">#h(listed.name)#</a><div class="small fw-normal text-muted">#h(listed.accountName)#</div></th>
                    <td>#h(formats[listed.format])#<div class="small text-muted">#h(environments[listed.environment])#</div></td>
                    <td class="text-nowrap">#shortDate(listed.startsOn)# a #shortDate(listed.endsOn)#</td>
                    <td class="text-nowrap">#h(amountBRL(listed.amountCents))#</td>
                    <td><cfif len(listed.paidAt ?: "")><span class="text-success">Conferido</span><cfelse>Aguardando</cfif></td></tr>
            </cfloop></tbody>
        </table></div>
        <cfif listing.page GT 1 OR listing.hasNext><nav aria-label="Páginas de vendas" class="mt-3 d-flex flex-wrap gap-3 align-items-center">
            <cfif listing.page GT 1><a href="#path#?pagina=#listing.page-1#&amp;ambiente=#encodeForURL(environmentFilter)#">Anterior</a></cfif>
            <span>Página #listing.page#</span>
            <cfif listing.hasNext><a href="#path#?pagina=#listing.page+1#&amp;ambiente=#encodeForURL(environmentFilter)#">Próxima</a></cfif>
        </nav></cfif>
    <cfelse><p class="business-panel p-3">Nenhuma venda encontrada.</p></cfif>
<cfelseif NOT structIsEmpty(sale)>
    <div class="row g-3">
        <div class="col-lg-5">
            <section class="business-panel p-3 p-md-4 mb-3" aria-labelledby="sale-heading">
                <h2 class="h5" id="sale-heading">#h(sale.name)#</h2>
                <p class="small text-muted">#h(sale.accountName)# · #h(formats[sale.format])# · #h(environments[sale.environment])#</p>
                <dl class="mb-0">
                    <dt>Referência da peça</dt><dd class="text-break">#h(sale.reference)#</dd>
                    <dt>Período em São Paulo</dt><dd>#shortDate(sale.startsOn)# a #shortDate(sale.endsOn)# <span class="small text-muted">(término exclusivo)</span></dd>
                    <dt>Valor negociado</dt><dd>#h(amountBRL(sale.amountCents))#</dd>
                    <cfif len(sale.orderReference ?: "")><dt>Proposta ou pedido externo</dt><dd>#h(sale.orderReference)#</dd></cfif>
                    <dt>Recebimento</dt><dd class="mb-0"><cfif len(sale.paidAt ?: "")>
                        <span class="text-success">Conferido</span> · #h(sale.paymentReference)#<cfelse>Aguardando conferência</cfif></dd>
                </dl>
            </section>
            <cfif !len(sale.paidAt ?: "") AND sale.amountCents GT 0>
                <section class="business-panel p-3 p-md-4">
                    <h2 class="h6">Registrar recebimento</h2>
                    <form method="post" action="#path#">
                        <input type="hidden" name="action" value="payment"><input type="hidden" name="csrf" value="#a(csrf)#"><input type="hidden" name="reference" value="#a(sale.reference)#">
                        <label class="form-label" for="payment-reference">Referência do pagamento conferido</label>
                        <input class="form-control mb-3" id="payment-reference" name="payment_reference" maxlength="120" required>
                        <div class="form-check mb-3"><input class="form-check-input" type="checkbox" id="confirm-payment" name="confirm_payment" value="1" required>
                            <label class="form-check-label" for="confirm-payment">Conferi o recebimento de #h(amountBRL(sale.amountCents))#.</label></div>
                        <button class="btn btn-outline-warning" type="submit">Registrar recebimento</button>
                    </form>
                </section>
            </cfif>
        </div>
        <div class="col-lg-7">
            <section class="business-panel p-3 p-md-4" aria-labelledby="art-heading">
                <h2 class="h5" id="art-heading">Peça no GoRunners</h2>
                <cfif len(apiFault)><p class="alert alert-warning mb-0" role="alert">#h(apiFault)#</p><cfelse>
                    <cfset version = remote.version ?: 0/>
                    <cfset allowCreative = sale.environment EQ "test" OR len(sale.paidAt ?: "")/>
                    <cfif version GT 0>
                        <p>Versão #int(version)# · <cfif remote.approved>Aprovada<cfelse>Aguardando aprovação</cfif><cfif remote.paused> · Pausada</cfif></p>
                        <div class="d-flex flex-wrap gap-2 mb-3">
                            <a class="btn btn-sm btn-outline-light" href="https://gorunners.roadrunners.run/admin/comercial/animacoes" target="_blank" rel="noopener noreferrer">Prévia e aprovação no GoRunners</a>
                            <cfif !remote.paused OR allowCreative><form method="post" action="#path#">
                                <input type="hidden" name="csrf" value="#a(csrf)#"><input type="hidden" name="reference" value="#a(sale.reference)#">
                                <input type="hidden" name="version" value="#int(version)#">
                                <button class="btn btn-sm btn-outline-warning" type="submit" name="action" value="#remote.paused ? 'resume' : 'pause'#">#remote.paused ? 'Retomar peça' : 'Pausar peça'#</button>
                            </form></cfif>
                        </div>
                    <cfelse><p>Arte ainda aguardando envio.</p></cfif>
                    <cfif allowCreative>
                        <details<cfif !version> open</cfif>>
                            <summary class="fw-semibold mb-2">#version ? 'Substituir peça' : 'Preparar peça'#</summary>
                            <p class="small text-muted">PNG ou WebP, até 3 MB por arquivo e 4096 px por dimensão.</p>
                            <form method="post" enctype="multipart/form-data" action="#path#" class="row g-3">
                                <input type="hidden" name="action" value="creative"><input type="hidden" name="csrf" value="#a(csrf)#">
                                <input type="hidden" name="reference" value="#a(sale.reference)#"><input type="hidden" name="version" value="#int(version)#">
                                <cfif sale.format EQ "fireworks">
                                    <div class="col-12"><label for="ad-burst" class="form-label">Símbolo dos fogos (1024 × 1024)</label>
                                        <input type="file" class="form-control" id="ad-burst" name="burst_logo" accept="image/png,image/webp" required></div>
                                <cfelse>
                                    <div class="col-12"><label for="ad-body" class="form-label">Marca no corpo (1200 × 300)</label>
                                        <input type="file" class="form-control" id="ad-body" name="body_logo" accept="image/png,image/webp"></div>
                                    <cfif sale.format EQ "tow"><div class="col-12"><label for="ad-banner" class="form-label">Arte da faixa (1920 × 400)</label>
                                        <input type="file" class="form-control" id="ad-banner" name="banner_art" accept="image/png,image/webp"></div></cfif>
                                    <fieldset class="col-12"><legend class="h6">Pintura da animação</legend>
                                        <p class="small text-muted mb-2">Deixe em branco para usar a paleta padrão. Sem arte, aparece o nome da marca.</p>
                                        <cfset labels = {base="Corpo",secondary="Segunda cor",accent="Detalhes",banner="Faixa",text="Texto"}/>
                                        <div class="row g-2"><cfloop list="#sale.format EQ 'tow' ? 'base,secondary,accent,banner,text' : 'base,secondary,accent,text'#" index="color">
                                            <div class="col-6 col-md-4"><label for="ad-color-#color#" class="form-label">#h(labels[color])#</label>
                                                <input class="form-control" id="ad-color-#color#" name="palette_#color#" maxlength="7" placeholder="##RRGGBB" pattern="##[A-Fa-f0-9]{6}" value="#a(paramText(form,'palette_' & color))#"></div>
                                        </cfloop></div>
                                    </fieldset>
                                </cfif>
                                <cfif version GT 0><div class="col-12 form-check ms-2">
                                    <input type="checkbox" class="form-check-input" id="confirm-replace" name="confirm_replace" value="1" required>
                                    <label class="form-check-label" for="confirm-replace">Entendo que preciso reenviar todas as artes que quero manter. A peça atual sairá do ar até que a nova versão seja aprovada.</label>
                                </div></cfif>
                                <div class="col-12"><button class="btn btn-warning" type="submit">Enviar para aprovação</button></div>
                            </form>
                        </details>
                    <cfelse><p class="mb-0">Registre o recebimento antes de enviar a peça para veiculação.</p></cfif>
                </cfif>
            </section>
        </div>
    </div>
</cfif>
</cfoutput>
