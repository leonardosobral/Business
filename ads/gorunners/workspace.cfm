<cfif NOT structKeyExists(VARIABLES,"pilot") OR NOT VARIABLES.pilot><cfheader statuscode="404"/><cfabort/></cfif>
<cfparam name="zoneWorkspacePath" default="/ads/gorunners/">
<cfparam name="zoneWorkspaceQuery" default="?">
<cfparam name="zoneDraftScope" default="#zoneAccountId#-#adsAccessActorId#">
<cfparam name="zoneAdminWorkspace" default="false">
<cfparam name="canChangeZoneSale" default="#canBuy#">
<cfset zoneWorkspacePrefix=zoneWorkspacePath & zoneWorkspaceQuery>
<cfif !structIsEmpty(row)>
    <cfset detailUrl=zoneWorkspacePrefix & "ref=" & encodeForURL(row.reference)>
    <cfset closeKind=canChangeZoneSale ? sales.closeAction(row) : "">
    <cfset confirmUrl=detailUrl & "&confirmar=" & encodeForURL(closeKind)>
    <cfset confirming=len(closeKind) AND (url.confirmar ?: "") EQ closeKind>
    <cfset saleStatus=row.game_status ?: "">
    <cfset hasOrder=val(row.order_id ?: 0) GT 0>
    <cfset livePayment=api.isLivePayment(row)>
    <cfset checkoutReady=api.paymentsReady(row)>
    <cfset canReserve=canChangeZoneSale AND !hasOrder AND (saleStatus EQ "reserving" OR (!len(saleStatus) AND !expiredQuote(row)))>
    <cfset canOrder=canChangeZoneSale AND !hasOrder AND (saleStatus EQ "ordering" OR (saleStatus EQ "held" AND !expiredQuote(row)))>
    <cfoutput>
    <section class="card p-3 p-md-4 mb-3">
        <div class="d-flex flex-wrap justify-content-between align-items-start gap-2 mb-2">
            <div>
                <h2 class="h5 mb-1">#esc(saleTitle(row))#</h2>
                <span class="small text-muted">#esc(gameLabel(row))#<cfif hasOrder AND len(row.sponsor_name ?: "")> · Pedido #esc(row.order_id)#</cfif></span>
            </div>
            <strong class="h4 mb-0 text-nowrap">#esc(money(row.amount_cents))#</strong>
        </div>
        <p class="mb-1">#esc(row.hex_count)# #val(row.hex_count)==1 ? "hexágono" : "hexágonos"# · #dateFormat(row.starts_on,"dd/mm/yyyy")# a #dateFormat(row.ends_on,"dd/mm/yyyy")# (término exclusivo)</p>
        <cfif hasOrder>
            <p class="mb-1"><strong>#livePayment ? "Cobrança real" : "Cobrança de teste"#</strong> · #esc(paymentLabel(row))#</p>
            <cfif !checkoutReady AND listFind("draft,pending_payment",saleStatus)><p class="small text-muted mb-0">O checkout #livePayment ? "real deste pedido" : "de teste"# aguarda configuração.</p></cfif>
        <cfelseif saleStatus NEQ "closed">
            <p class="mb-1"><strong>#livePayment ? "Valor da compra real" : "Cotação de teste"#</strong></p>
            <p class="small text-muted mb-0">#listFind("held,releasing,ordering",saleStatus) ? "Reserva" : "Cotação"# válida até #dateTimeFormat(row.expires_at,"dd/mm/yyyy HH:nn","America/Sao_Paulo")# (Brasília).</p>
        </cfif>
        <cfif len(closeKind) AND !confirming><p class="mt-3 mb-0"><a class="btn btn-sm btn-outline-light" href="#encodeForHTMLAttribute(confirmUrl)###zone-confirm">#closeOptions[closeKind].label#</a></p></cfif>
    </section>
    <cfif confirming>
        <section id="zone-confirm" class="card border border-warning p-3 p-md-4 mb-3">
            <h2 class="h5">#closeOptions[closeKind].question#</h2>
            <p>#closeOptions[closeKind].effect#</p>
            <form method="post" action="#encodeForHTMLAttribute(confirmUrl)#" class="d-flex flex-wrap gap-2">
                <input type="hidden" name="zone_ref" value="#encodeForHTMLAttribute(row.reference)#"><input type="hidden" name="zone_csrf" value="#encodeForHTMLAttribute(csrf)#">
                <cfif closeKind EQ "end">
                    <input type="hidden" name="zone_end_confirmation" value="#encodeForHTMLAttribute(csrfGenerateToken(tokenName & '-end-' & row.reference))#">
                </cfif>
                <button class="btn btn-warning" name="zone_action" value="#closeKind#">#closeKind EQ "end" ? "Confirmar encerramento" : "Confirmar"#</button>
                <a class="btn btn-outline-light" href="#encodeForHTMLAttribute(detailUrl)#">#closeOptions[closeKind].keep#</a>
            </form>
        </section>
    <cfelseif canReserve OR canOrder OR (hasOrder AND canChangeZoneSale AND checkoutReady AND !listFind("cancelling,ending",saleStatus))>
    <form method="post" action="#encodeForHTMLAttribute(detailUrl)#" class="card p-3 p-md-4 mb-3">
        <input type="hidden" name="zone_ref" value="#encodeForHTMLAttribute(row.reference)#"><input type="hidden" name="zone_csrf" value="#encodeForHTMLAttribute(csrf)#">
        <cfif canReserve>
            <div class="d-flex flex-wrap gap-2">
                <button class="btn btn-warning" name="zone_action" value="reserve">#saleStatus=="reserving" ? "Confirmar reserva" : "Reservar a área"#</button>
                <cfif !len(saleStatus)><a class="btn btn-outline-light" id="zone-return" data-scope="#encodeForHTMLAttribute(zoneDraftScope)#" data-ref="#encodeForHTMLAttribute(row.reference)#" href="#encodeForHTMLAttribute(zoneWorkspacePrefix & 'view=nova&editar=' & encodeForURL(row.reference))#" hidden>Editar no mapa</a></cfif>
            </div>
            <script defer src="/ads/gorunners/map.js?v=h3-9"></script>
        <cfelseif canOrder>
            <cfset zoneOrderDefaults={zone_brand:left(zoneAccountName,80),zone_logo:new services.BusinessAccountBranding().logo(zoneAccountId),zone_name:"",zone_color:"##7C5CFF",zone_customer:"",zone_email:"",zone_document:""}>
            <cfset zoneSocialLabels={website:"Site",instagram:"Instagram",facebook:"Facebook",twitter:"X (Twitter)",tiktok:"TikTok",youtube:"YouTube"}>
            <cfset zoneSocialPlatforms="website,instagram,facebook,twitter,tiktok,youtube">
            <cfset zoneOrderValues=duplicate(zoneOrderDefaults)>
            <cfset zoneRestoreOrder=CGI.request_method EQ "POST" AND (form.zone_action ?: "") EQ "order"
                AND (form.zone_ref ?: "") EQ row.reference AND csrfVerifyToken(form.zone_csrf ?: "",tokenName)>
            <cfif zoneRestoreOrder>
                <cfloop collection="#zoneOrderValues#" item="zoneOrderField">
                    <cfif structKeyExists(form,zoneOrderField) AND isSimpleValue(form[zoneOrderField])>
                        <cfset zoneOrderValues[zoneOrderField]=trim(form[zoneOrderField])>
                    </cfif>
                </cfloop>
            </cfif>
            <cfset zoneOrderColor=reFindNoCase("^##[0-9a-f]{6}$",zoneOrderValues.zone_color) ? uCase(zoneOrderValues.zone_color) : zoneOrderDefaults.zone_color>
            <cfset zoneOrderPreviewLogo=!zoneRestoreOrder ? zoneOrderDefaults.zone_logo : "">
            <cfset zoneOptionalLinksOpen=false>
            <cfloop list="#zoneSocialPlatforms#" index="zonePlatform">
                <cfset zoneSocialField="zone_" & zonePlatform>
                <cfset zoneOrderValues[zoneSocialField]=zoneRestoreOrder AND isSimpleValue(form[zoneSocialField] ?: "") ? trim(form[zoneSocialField] ?: "") : "">
                <cfif len(zoneOrderValues[zoneSocialField])><cfset zoneOptionalLinksOpen=true></cfif>
            </cfloop>
            <link rel="stylesheet" href="/ads/gorunners/zone-purchase.css?v=20261229-1">
            <script defer src="/ads/gorunners/zone-purchase.js?v=1"></script>
            <h2 class="h5">Dados da compra</h2>
            <cfif livePayment>
                <p class="small"><strong>Pagamento real de #esc(money(row.amount_cents))#.</strong> O valor é o da cotação. Ao criar o pedido, você poderá pagá-lo no Pagar.me.</p>
            <cfelseif checkoutReady>
                <p class="small">O pagamento é de teste. <cfif api.usesLiveInventory()>Após a confirmação, a marca pode aparecer no mapa público durante o período escolhido.</cfif></p>
            <cfelse>
                <p class="small">Você pode registrar o pedido. O pagamento de teste estará disponível quando a chave de teste do Pagar.me estiver configurada.</p>
            </cfif>
            <fieldset class="zone-purchase-section mb-3" data-zone-purchase>
                <legend class="h6 mb-2">Aparência no mapa</legend>
                <div class="row g-3">
                    <div class="col-lg-8">
                        <div class="row g-3">
                            <label class="col-md-6">Marca exibida no mapa
                                <input class="form-control" name="zone_brand" required maxlength="80" minlength="2" value="#encodeForHTMLAttribute(zoneOrderValues.zone_brand)#">
                            </label>
                            <label class="col-md-6">Nome da zona <span class="text-muted small">(opcional)</span>
                                <input class="form-control" name="zone_name" maxlength="120" value="#encodeForHTMLAttribute(zoneOrderValues.zone_name)#" placeholder="Mesmo nome da marca">
                            </label>
                            <div class="col-md-8">
                                <label for="zone-order-logo">Link do logo <span class="text-muted small">(opcional)</span></label>
                                <input class="form-control" type="url" inputmode="url" id="zone-order-logo" name="zone_logo" maxlength="1000" placeholder="https://" pattern="[Hh][Tt][Tt][Pp][Ss]://.+" title="Use um link HTTPS." value="#encodeForHTMLAttribute(zoneOrderValues.zone_logo)#" aria-describedby="zone-logo-help">
                                <span class="form-text" id="zone-logo-help"><cfif len(zoneOrderDefaults.zone_logo)>O logo cadastrado vem preenchido. Você pode substituir o link ou limpar o campo.<cfelse>Use um link público de imagem que comece com HTTPS.</cfif></span>
                            </div>
                            <div class="col-md-4">
                                <label for="zone-order-color">Cor de preenchimento</label>
                                <div class="d-flex align-items-center gap-2">
                                    <input class="form-control form-control-color" type="color" id="zone-order-color" name="zone_color" value="#encodeForHTMLAttribute(zoneOrderColor)#" aria-describedby="zone-color-help">
                                    <output for="zone-order-color" class="small text-muted font-monospace" data-zone-color-code>#esc(zoneOrderColor)#</output>
                                </div>
                                <span class="form-text" id="zone-color-help">O GoRunners reserva as cores ##FAB120 e ##222222.</span>
                            </div>
                        </div>
                    </div>
                    <div class="col-lg-4">
                        <figure class="zone-purchase-preview m-0" data-zone-preview style="--zone-preview-color:#encodeForHTMLAttribute(zoneOrderColor)#">
                            <figcaption class="small text-muted">Prévia no mapa</figcaption>
                            <div class="zone-preview-hex" aria-hidden="true">
                                <img data-zone-preview-logo alt="" referrerpolicy="no-referrer"<cfif len(zoneOrderPreviewLogo)> src="#encodeForHTMLAttribute(zoneOrderPreviewLogo)#"<cfelse> hidden</cfif>>
                            </div>
                            <div class="fw-semibold text-break" data-zone-preview-brand>#esc(zoneOrderValues.zone_brand)#</div>
                            <div class="small text-muted text-break" data-zone-preview-name<cfif !len(zoneOrderValues.zone_name) OR zoneOrderValues.zone_name EQ zoneOrderValues.zone_brand> hidden</cfif>>#esc(zoneOrderValues.zone_name)#</div>
                            <div class="small text-muted" role="status" data-zone-preview-error hidden>Não foi possível carregar o logo.</div>
                        </figure>
                    </div>
                </div>
                <details class="mt-3 zone-purchase-links"<cfif zoneOptionalLinksOpen> open</cfif>>
                    <summary>Site e redes sociais <span class="text-muted small">(opcional)</span></summary>
                    <div class="row g-3 mt-0">
                        <cfloop list="#zoneSocialPlatforms#" index="zonePlatform">
                            <cfset zoneSocialField="zone_" & zonePlatform>
                            <label class="col-md-6 col-lg-4">#esc(zoneSocialLabels[zonePlatform])#
                                <input class="form-control" type="url" inputmode="url" name="#zoneSocialField#" maxlength="500" placeholder="https://" pattern="[Hh][Tt][Tt][Pp][Ss]://.+" title="Use um link HTTPS." value="#encodeForHTMLAttribute(zoneOrderValues[zoneSocialField])#">
                            </label>
                        </cfloop>
                    </div>
                </details>
            </fieldset>
            <fieldset class="zone-purchase-section mb-3">
                <legend class="h6 mb-2">Responsável pela compra</legend>
                <div class="row g-3">
                    <label class="col-md-4">Nome do cliente<input class="form-control" name="zone_customer" required maxlength="200" value="#encodeForHTMLAttribute(zoneOrderValues.zone_customer)#"></label>
                    <label class="col-md-4">E-mail do cliente<input class="form-control" type="email" name="zone_email" required maxlength="200" value="#encodeForHTMLAttribute(zoneOrderValues.zone_email)#"></label>
                    <label class="col-md-4">CPF ou CNPJ <span class="text-muted small">(opcional)</span><input class="form-control" name="zone_document" maxlength="20" value="#encodeForHTMLAttribute(zoneOrderValues.zone_document)#"></label>
                </div>
            </fieldset>
            <button class="btn btn-warning align-self-start" name="zone_action" value="order">#saleStatus=="ordering" ? "Confirmar criação do pedido" : "Criar pedido"#</button>
        <cfelse>
            <div class="d-flex flex-wrap gap-2">
            <cfif listFind("pending_payment,draft",saleStatus) && !len(row.received_at ?: "")>
                <cfif sales.paymentWindowMinutes(row) LT 5>
                    <p class="mb-0">O período desta campanha está terminando. Consulte a situação da cobrança abaixo.</p>
                <cfelse>
                <cfif row.checkout_state=="new">
                    <cfif livePayment>
                        <p class="mb-0 w-100">O link permitirá pagar <strong>#esc(money(row.amount_cents))# em dinheiro real</strong> no Pagar.me.</p>
                        <button class="btn btn-warning" name="zone_action" value="checkout_live">Gerar cobrança real de #esc(money(row.amount_cents))#</button>
                    <cfelse><button class="btn btn-warning" name="zone_action" value="checkout">Gerar cobrança de teste</button></cfif>
                </cfif>
                <cfif row.checkout_state=="ready" && api.payments(row).isCheckoutUrlAllowed(row.checkout_url ?: "")><a class="btn btn-warning" rel="noopener noreferrer" target="_blank" href="#encodeForHTMLAttribute(row.checkout_url)#">#livePayment ? "Pagar " & esc(money(row.amount_cents)) & " no Pagar.me" : "Abrir pagamento de teste"#</a></cfif>
                </cfif>
            </cfif>
            <button class="btn btn-outline-light" name="zone_action" value="sync">Conferir pagamento</button></div>
        </cfif>
    </form></cfif>
    <cfif val(row.order_id ?: 0) && api.reportsReady()>
        <cfif structIsEmpty(stats)><a href="#encodeForHTMLAttribute(detailUrl & '&report=1')#">Ver relatório da zona</a>
        <cfelse><section class="card p-4"><h2 class="h5">Desempenho da zona</h2>
        <p class="mb-0">Visualizações da logo · #esc(stats.logo_views)#<br>Alcance · #esc(stats.reach)#<br>Passagens · #esc(stats.passes)#<br>Corredores únicos · #esc(stats.unique_runners)#</p></section></cfif>
    </cfif></cfoutput>
<cfelseif view=="nova" AND canBuy>
    <cfset zoneMapDemo=false>
    <cfoutput><form method="post" action="#encodeForHTMLAttribute(reReplace(zoneWorkspacePrefix, '[?&]$', ''))#" id="zone-sale" data-scope="#encodeForHTMLAttribute(zoneDraftScope)#" data-initial-ids="#encodeForHTMLAttribute(serializeJSON(zoneDraft.hex_ids))#">
        <input type="hidden" name="zone_csrf" value="#encodeForHTMLAttribute(csrf)#"></cfoutput>
        <cfinclude template="zone_map.cfm"/>
        <noscript><p>Ative o JavaScript para selecionar os hexágonos no mapa.</p></noscript>
    </form>
<cfelse>
    <cfif rows.recordCount>
    <ul class="list-group" aria-label="Cotações e pedidos da conta">
        <cfloop query="rows">
            <cfset listedSale=queryGetRow(rows,rows.currentRow)>
            <cfset canChangeListedSale=canBuy AND (!zoneAdminWorkspace OR (listedSale.actor_id ?: 0) EQ adsAccessActorId)>
            <cfset closeKind=canChangeListedSale ? sales.closeAction(listedSale) : "">
            <cfset detailUrl=zoneWorkspacePrefix & "ref=" & encodeForURL(listedSale.reference)>
            <cfset openLabel=val(listedSale.order_id ?: 0) GT 0 ? "Ver pedido" : "Ver detalhes">
            <cfif canChangeListedSale>
                <cfswitch expression="#listedSale.game_status ?: ''#">
                    <cfcase value="held,ordering"><cfset openLabel="Continuar compra"></cfcase>
                    <cfcase value="reserving"><cfset openLabel="Confirmar reserva"></cfcase>
                    <cfdefaultcase><cfif !len(listedSale.game_status ?: "")><cfset openLabel="Abrir cotação"></cfif></cfdefaultcase>
                </cfswitch>
            </cfif>
            <cfoutput><li class="list-group-item d-flex flex-wrap justify-content-between align-items-center gap-3 py-3">
                <div>
                    <h2 class="h6 mb-1"><a href="#encodeForHTMLAttribute(detailUrl)#" class="text-body">#esc(saleTitle(listedSale))#</a> · <span class="text-nowrap">#esc(money(listedSale.amount_cents))#</span></h2>
                    <p class="small mb-1">#esc(listedSale.hex_count)# #val(listedSale.hex_count)==1 ? "hexágono" : "hexágonos"# · #dateFormat(listedSale.starts_on,"dd/mm/yyyy")# a #dateFormat(listedSale.ends_on,"dd/mm/yyyy")#</p>
                    <span class="badge bg-dark text-light">#esc(gameLabel(listedSale))#</span>
                    <cfif val(listedSale.order_id ?: 0)><span class="small text-muted">· #api.isLivePayment(listedSale) ? "Cobrança real" : "Cobrança de teste"#</span></cfif>
                </div>
                <div class="d-flex flex-wrap gap-2">
                    <a class="btn btn-sm btn-outline-warning" href="#encodeForHTMLAttribute(detailUrl)#">#openLabel#</a>
                    <cfif len(closeKind)><a class="btn btn-sm btn-outline-light" href="#encodeForHTMLAttribute(detailUrl)#&amp;confirmar=#closeKind###zone-confirm">#closeOptions[closeKind].label#</a></cfif>
                </div>
            </li></cfoutput>
        </cfloop>
    </ul>
    <cfelse><p class="card p-3">Nenhuma cotação ou pedido para acompanhar nesta conta.</p></cfif>
</cfif>
