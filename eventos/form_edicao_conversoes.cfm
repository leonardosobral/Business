<cfif (URL.sessao ?: "") EQ "conversoes" AND structKeyExists(VARIABLES,"conversionUrl")>
<link rel="stylesheet" href="/eventos/assets/conversoes.css?v=20261204-1">
<div class="tab-pane fade show active event-conversions" id="evento-conversoes" role="tabpanel" aria-labelledby="evento-conversoes-tab" tabindex="0">
<cfoutput>
    <cfif len(conversionError)><p class="alert alert-warning" role="alert">#encodeForHTML(conversionError)#</p></cfif>
    <cfif NOT conversionPlatforms.ticketSports AND NOT conversionPlatforms.movNow>
        <section class="business-panel border rounded-3 p-3">
            <h2 class="h5">Nenhuma plataforma compatível nos links de inscrição</h2>
            <p class="mb-0">Cadastre um link da Ticket Sports ou da MovNow na aba <a href="#encodeForHTMLAttribute(replace(conversionUrl,'sessao=conversoes','sessao=dados','one'))#">Dados</a>.</p>
        </section>
    </cfif>

    <cfif conversionPlatforms.ticketSports>
    <section class="business-panel border rounded-3 p-3 mb-3" aria-labelledby="conversion-settings-title">
        <h2 id="conversion-settings-title" class="h5 mb-1">Ticket Sports</h2>
        <p class="text-muted small mb-3">Webhook de pedidos</p>
        <cfif len(conversionUnavailable)>
            <p class="mb-0">#encodeForHTML(conversionUnavailable)#</p>
        <cfelseif NOT conversionConfig.recordCount>
            <cfif conversionCanManage>
                <p>Vincule esta edição pelo código do evento na Ticket Sports para obter a URL de integração.</p>
                <form action="#encodeForHTMLAttribute(conversionUrl)#" method="post">
                    <input type="hidden" name="conversion_csrf" value="#encodeForHTMLAttribute(conversionCsrf)#">
                    <label class="form-label" for="ts-event-id">Código do evento na Ticket Sports</label>
                    <input class="form-control mb-3" id="ts-event-id" name="ts_event_id" inputmode="numeric"
                        pattern="[1-9][0-9]{0,19}" maxlength="20" required value="#encodeForHTMLAttribute(conversionSuggestedId)#">
                    <button class="btn btn-warning" type="submit" name="conversion_action" value="generate">Gerar pixel</button>
                </form>
            <cfelse>
                <p class="mb-0">O administrador da conta pode ativar a medição para este evento.</p>
            </cfif>
        <cfelse>
            <div class="d-flex gap-2 flex-wrap align-items-center mb-2">
                <strong>#encodeForHTML(conversionAccountName)#</strong>
                <span class="badge border text-body"><cfif NOT conversionConfig.enabled>Pausado
                    <cfelseif conversionConfig.testing>Teste aberto
                    <cfelseif NOT len(conversionConfig.verified_at)>Aguardando teste
                    <cfelseif NOT len(conversionConfig.last_delivery_at)>Conectado · aguardando pedidos
                    <cfelse>Recebendo pedidos</cfif></span>
            </div>
            <p class="small text-muted mb-3">Código externo #encodeForHTML(conversionConfig.external_event_id)#.
                <cfif len(conversionConfig.last_delivery_at)>Último pedido recebido em #dateTimeFormat(conversionConfig.last_delivery_at,"dd/mm/yyyy HH:nn","America/Sao_Paulo")#.</cfif>
            </p>
            <cfif conversionCanManage>
                <label class="form-label" for="conversion-pixel-url">URL do webhook</label>
                <div class="input-group mb-2">
                    <input class="form-control" id="conversion-pixel-url" readonly
                        value="https://business.roadrunners.run/api/eventos/ticket-sports.cfm?pixel=#encodeForHTMLAttribute(conversionConfig.webhook_token)#">
                    <button class="btn btn-outline-warning" type="button" data-conversion-copy hidden>Copiar URL</button>
                </div>
                <span class="small text-muted" role="status" data-conversion-copy-status></span>
                <p class="small text-muted">A URL é privada e atende aos eventos vinculados desta conta.</p>
                <cfif NOT len(conversionConfig.last_delivery_at)>
                    <details class="mb-3">
                        <summary>Corrigir código do evento</summary>
                        <form action="#encodeForHTMLAttribute(conversionUrl)#" method="post" class="mt-2">
                            <input type="hidden" name="conversion_csrf" value="#encodeForHTMLAttribute(conversionCsrf)#">
                            <label class="form-label" for="ts-event-edit">Código do evento na Ticket Sports</label>
                            <input class="form-control mb-2" id="ts-event-edit" name="ts_event_id" inputmode="numeric"
                                pattern="[1-9][0-9]{0,19}" maxlength="20" required value="#encodeForHTMLAttribute(conversionConfig.external_event_id)#">
                            <button class="btn btn-outline-warning btn-sm" type="submit" name="conversion_action" value="edit">Salvar código</button>
                        </form>
                    </details>
                </cfif>
                <form action="#encodeForHTMLAttribute(conversionUrl)#" method="post">
                    <input type="hidden" name="conversion_csrf" value="#encodeForHTMLAttribute(conversionCsrf)#">
                    <details class="mb-3" <cfif NOT len(conversionConfig.verified_at) OR conversionConfig.testing OR len(conversionError)>open</cfif>>
                        <summary class="fw-semibold mb-2">Testar conexão</summary>
                        <p class="small mb-2"><cfif conversionConfig.testing>Solicite a validação na Ticket Sports dentro de 20 minutos e consulte o estado abaixo.
                            <cfelse>Informe a chave gerada pela Ticket Sports e abra o teste. Depois, solicite a validação na plataforma.</cfif></p>
                        <cfif len(conversionConfig.verified_at)>
                            <p class="small mb-2">Última validação concluída em #dateTimeFormat(conversionConfig.verified_at,"dd/mm/yyyy HH:nn","America/Sao_Paulo")#.</p>
                        </cfif>
                        <label class="form-label" for="ts-validation-key">Chave de validação da Ticket Sports</label>
                        <input class="form-control mb-2" id="ts-validation-key" name="ts_validation_key" type="password" autocomplete="off" maxlength="200"
                            <cfif NOT conversionConfig.has_validation_key>required<cfelse>placeholder="Usar a chave já salva"</cfif>>
                        <div class="d-flex gap-2 flex-wrap">
                            <button class="btn btn-warning" type="submit" name="conversion_action" value="test">Abrir teste</button>
                            <a class="btn btn-outline-secondary" href="#encodeForHTMLAttribute(conversionUrl)#">Consultar estado</a>
                        </div>
                    </details>
                    <cfif conversionConfig.enabled>
                        <button class="btn btn-outline-secondary btn-sm" type="submit" name="conversion_action" value="pause" formnovalidate>Pausar coleta deste evento</button>
                    <cfelse>
                        <button class="btn btn-outline-warning btn-sm" type="submit" name="conversion_action" value="resume" formnovalidate>Retomar coleta deste evento</button>
                    </cfif>
                </form>
            </cfif>
        </cfif>
    </section>
    </cfif>

    <cfif conversionPlatforms.movNow>
        <section class="business-panel border rounded-3 p-3 mb-3" aria-labelledby="conversion-movnow-title">
            <div class="d-flex justify-content-between align-items-center gap-2 flex-wrap mb-2">
                <h2 id="conversion-movnow-title" class="h5 mb-0">MovNow</h2>
                <span class="badge border">Integração em validação</span>
            </div>
            <p class="text-muted small mb-0">A edição tem um link da MovNow. A opção de copiar o pixel ficará disponível após a validação da integração.</p>
        </section>
    </cfif>

    <cfif conversionPlatforms.ticketSports AND conversionResults.recordCount>
        <section class="business-panel border rounded-3 p-3" aria-labelledby="conversion-results-title">
            <div class="d-flex justify-content-between gap-2 flex-wrap">
                <h2 id="conversion-results-title" class="h5">Resultados da Ticket Sports</h2>
                <nav class="d-flex flex-wrap gap-1" aria-label="Período dos resultados">
                    <cfloop array="#[7,30,90,0]#" item="conversionRange">
                        <a class="btn btn-sm <cfif conversionDays EQ conversionRange>btn-warning<cfelse>btn-outline-secondary</cfif>"
                            href="#encodeForHTMLAttribute(conversionUrl & '&conversion_period=' & conversionRange)###conversion-results-title"
                            <cfif conversionDays EQ conversionRange>aria-current="page"</cfif>>#conversionRange ? conversionRange & ' dias' : 'Desde o início'#</a>
                    </cfloop>
                </nav>
            </div>
            <p class="text-muted small mt-2">Pedidos recebidos pelo webhook, agrupados pela data em que o Business registrou o status atual.</p>
            <cfif NOT len(conversionConfig.last_delivery_at)>
                <p class="mb-0">Aguardando o primeiro pedido deste evento.</p>
            <cfelse>
                <dl class="event-conversion-metrics">
                    <div><dt>Pedidos pagos</dt><dd>#lsNumberFormat(conversionResults.paid,"9,999","pt_BR")#</dd></div>
                    <div><dt>Valor dos pedidos pagos</dt><dd>#lsCurrencyFormat(conversionResults.paid_amount/100,"local","pt_BR")#</dd></div>
                    <div><dt>Inscrições em pedidos pagos</dt><dd>#lsNumberFormat(conversionResults.paid_participants,"9,999","pt_BR")#</dd></div>
                    <div><dt>Cortesias ou pedidos sem valor</dt><dd>#lsNumberFormat(conversionResults.courtesy,"9,999","pt_BR")#</dd></div>
                    <div><dt>Pedidos cancelados</dt><dd>#lsNumberFormat(conversionResults.cancelled,"9,999","pt_BR")#</dd></div>
                </dl>
            </cfif>
        </section>
    </cfif>
</cfoutput>
</div>
<cfif conversionPlatforms.ticketSports><script src="/eventos/assets/conversoes.js?v=20261204-1" defer></script></cfif>
</cfif>
