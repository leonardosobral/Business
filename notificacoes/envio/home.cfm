<cfinclude template="../includes/send_backend.cfm"/>
<cfset VARIABLES.notificationSendView = lCase(trim(isDefined("URL.view") ? URL.view : "compose"))/>
<cfif VARIABLES.notificationSendView EQ "recipients">
  <cfset VARIABLES.notificationSendView = "compose"/>
<cfelseif NOT listFindNoCase("compose,push", VARIABLES.notificationSendView)>
  <cfset VARIABLES.notificationSendView = "compose"/>
</cfif>

<style>
  .notification-nav {
    display: flex;
    flex-wrap: wrap;
    gap: 0.75rem;
  }

  .notification-send-grid {
    row-gap: 1rem;
  }

  .notification-send-card,
  .notification-send-template-card,
  .notification-send-preview-card {
    border: 1px solid var(--business-light-line, rgba(255,255,255,0.08));
    border-radius: 1rem;
    background: var(--business-light-tint, rgba(255,255,255,0.025));
  }

  .notification-send-field-card {
    background: var(--business-light-tint, rgba(255,255,255,0.025));
    border: 1px solid var(--business-light-control, rgba(255,255,255,0.06));
    border-radius: 1rem;
    padding: 1rem;
    height: 100%;
  }

  .notification-send-field-card .form-label {
    font-size: 0.82rem;
    font-weight: 700;
    letter-spacing: 0.02em;
    text-transform: uppercase;
    color: var(--business-light-muted, rgba(255,255,255,0.7));
  }

  .notification-send-template-preview {
    display: grid;
    gap: 0.9rem;
  }

  .notification-send-template-badge {
    display: inline-flex;
    align-items: center;
    gap: 0.6rem;
    padding: 0.9rem 1rem;
    border-radius: 1rem;
    border: 1px dashed rgba(245, 196, 81, 0.25);
    background: rgba(245, 196, 81, 0.08);
    color: var(--business-light-link, #f5c451);
  }

  .notification-send-template-badge i {
    font-size: 1.35rem;
  }

  .notification-send-template-content {
    padding: 1rem 1.1rem;
    border-radius: 1rem;
    background: var(--business-light-tint, rgba(255,255,255,0.04));
    border: 1px solid var(--business-light-line, rgba(255,255,255,0.08));
    line-height: 1.45;
  }

  .notification-send-template-content p:last-child {
    margin-bottom: 0;
  }

  .notification-send-recipient-table td,
  .notification-send-recipient-table th {
    vertical-align: middle;
  }

  .notification-send-recipient-cell {
    max-width: 320px;
    overflow-wrap: anywhere;
    word-break: break-word;
  }

  .notification-send-filter-chip {
    display: inline-flex;
    align-items: center;
    gap: 0.4rem;
    padding: 0.45rem 0.7rem;
    border-radius: 999px;
    background: var(--business-light-tint, rgba(255,255,255,0.06));
    border: 1px solid var(--business-light-line, rgba(255,255,255,0.08));
    font-size: 0.82rem;
  }

  .notification-send-workspace-nav {
    display: flex;
    flex-wrap: wrap;
    gap: 0.5rem;
    padding: 0.4rem;
    border: 1px solid var(--business-light-line, rgba(255,255,255,0.08));
    border-radius: 1rem;
    background: var(--business-light-tint, rgba(255,255,255,0.025));
  }

  .notification-send-workspace-nav .btn {
    flex: 1 1 190px;
  }

  .notification-user-search {
    position: relative;
  }

  .notification-user-search-results {
    position: absolute;
    z-index: 1050;
    top: calc(100% + 0.35rem);
    right: 0;
    left: 0;
    max-height: 280px;
    overflow-y: auto;
    border: 1px solid var(--business-light-line, rgba(255,255,255,0.12));
    border-radius: 0.75rem;
    background: var(--business-light-panel, #242424);
    box-shadow: 0 1rem 2rem rgba(0,0,0,0.35);
  }

  .notification-user-search-result {
    width: 100%;
    padding: 0.7rem 0.85rem;
    border: 0;
    border-bottom: 1px solid var(--business-light-line, rgba(255,255,255,0.07));
    color: inherit;
    text-align: left;
    background: transparent;
  }

  .notification-user-search-result:hover,
  .notification-user-search-result:focus {
    background: rgba(245,196,81,0.12);
  }
</style>

<cfset VARIABLES.notificationTemplateCurrentCampaign = ""/>
<cfset VARIABLES.notificationTemplateCurrentContent = ""/>
<cfset VARIABLES.notificationTemplateCurrentIcon = ""/>
<cfset VARIABLES.notificationTemplateCurrentLink = ""/>

<cfif qNotificationSendTemplateCurrent.recordcount>
  <cfif len(trim(VARIABLES.notificationSendTemplateCampaignColumn))>
    <cfset VARIABLES.notificationTemplateCurrentCampaign = qNotificationSendTemplateCurrent[VARIABLES.notificationSendTemplateCampaignColumn][1]/>
  </cfif>
  <cfif len(trim(VARIABLES.notificationSendTemplateContentColumn))>
    <cfset VARIABLES.notificationTemplateCurrentContent = qNotificationSendTemplateCurrent[VARIABLES.notificationSendTemplateContentColumn][1]/>
  </cfif>
  <cfif len(trim(VARIABLES.notificationSendTemplateIconColumn))>
    <cfset VARIABLES.notificationTemplateCurrentIcon = qNotificationSendTemplateCurrent[VARIABLES.notificationSendTemplateIconColumn][1]/>
  </cfif>
  <cfif len(trim(VARIABLES.notificationSendTemplateLinkColumn))>
    <cfset VARIABLES.notificationTemplateCurrentLink = qNotificationSendTemplateCurrent[VARIABLES.notificationSendTemplateLinkColumn][1]/>
  </cfif>
</cfif>

<section>
  <div class="row gx-xl-5">
    <div class="col-lg-12 mb-4 mb-lg-0 h-100">
      <div class="card shadow-0">
        <div class="card-body">

          <div class="d-flex flex-column flex-lg-row justify-content-between gap-3">
            <div>
              <h3 class="mb-1">Notificações - Envio</h3>
              <p class="text-muted mb-0">Selecione um template existente, filtre os destinatários reais do portal e publique o dispatch na API central de notificações do Road Runners.</p>
            </div>
            <div class="text-lg-end">
              <div class="small text-muted">Destinatários encontrados</div>
              <div class="h4 mb-0"><cfoutput>#LSNumberFormat(qNotificationSendRecipientsCount.total)#</cfoutput></div>
            </div>
          </div>

          <hr/>

          <div class="notification-nav mb-4">
            <a class="btn btn-outline-secondary <cfif VARIABLES.template EQ "/notificacoes/">active</cfif>" href="/notificacoes/">Histórico de Notificações</a>
            <a class="btn btn-outline-secondary <cfif VARIABLES.template EQ "/notificacoes/templates/">active</cfif>" href="/notificacoes/templates/">Templates</a>
            <a class="btn btn-warning <cfif VARIABLES.template EQ "/notificacoes/envio/">active</cfif>" href="/notificacoes/envio/">Envio</a>
          </div>

          <div class="notification-send-workspace-nav mb-4">
            <cfoutput>
              <a class="btn <cfif VARIABLES.notificationSendView EQ 'compose'>btn-warning<cfelse>btn-outline-secondary</cfif>" href="#VARIABLES.notificationSendRedirectUrl#&view=compose">
                <i class="fa-solid fa-paper-plane me-2"></i>Novo envio
              </a>
              <a class="btn <cfif VARIABLES.notificationSendView EQ 'push'>btn-warning<cfelse>btn-outline-secondary</cfif>" href="#VARIABLES.notificationSendRedirectUrl#&view=push">
                <i class="fa-solid fa-chart-line me-2"></i>Monitoramento Push
                <cfif VARIABLES.notificationPushRetryNow GT 0 OR VARIABLES.notificationPushProcessingNow GT 0>
                  <span class="badge text-bg-danger ms-1">#LSNumberFormat(VARIABLES.notificationPushRetryNow + VARIABLES.notificationPushProcessingNow)#</span>
                </cfif>
              </a>
            </cfoutput>
          </div>

          <cfif VARIABLES.notificationSendView EQ "push">
          <cfif VARIABLES.notificationPushMetricsAvailable>
            <div class="row g-3 mb-4">
              <div class="col-6 col-lg"><div class="notification-send-field-card"><div class="small text-muted">Dispositivos ativos</div><div class="h4 mb-0"><cfoutput>#LSNumberFormat(VARIABLES.notificationPushActiveDevices)#</cfoutput></div></div></div>
              <div class="col-6 col-lg"><div class="notification-send-field-card"><div class="small text-muted">Usuários alcançáveis</div><div class="h4 mb-0"><cfoutput>#LSNumberFormat(VARIABLES.notificationPushEligibleUsers)#</cfoutput></div></div></div>
              <div class="col-6 col-lg"><div class="notification-send-field-card"><div class="small text-muted">Fila em 7 dias</div><div class="h4 mb-0"><cfoutput>#LSNumberFormat(VARIABLES.notificationPushQueued7d)#</cfoutput></div></div></div>
              <div class="col-6 col-lg"><div class="notification-send-field-card"><div class="small text-muted">Aceitas em 7 dias</div><div class="h4 mb-0"><cfoutput>#LSNumberFormat(VARIABLES.notificationPushAccepted7d)#</cfoutput></div></div></div>
              <div class="col-6 col-lg"><div class="notification-send-field-card"><div class="small text-muted">Exibidas / cliques</div><div class="h4 mb-0"><cfoutput>#LSNumberFormat(VARIABLES.notificationPushDisplayed7d)# / #LSNumberFormat(VARIABLES.notificationPushClicked7d)#</cfoutput></div><div class="small text-muted"><cfoutput>#LSNumberFormat(VARIABLES.notificationPushFailed7d)# falhas definitivas</cfoutput></div></div></div>
            </div>
            <cfif VARIABLES.notificationPushPendingNow GT 0 OR VARIABLES.notificationPushRetryNow GT 0 OR VARIABLES.notificationPushProcessingNow GT 0>
              <div class="alert alert-warning py-2">
                <cfoutput>
                  Fila atual: #LSNumberFormat(VARIABLES.notificationPushPendingNow)# pendente(s),
                  #LSNumberFormat(VARIABLES.notificationPushRetryNow)# aguardando nova tentativa e
                  #LSNumberFormat(VARIABLES.notificationPushProcessingNow)# em processamento.
                </cfoutput>
              </div>
            </cfif>
            <cfif qNotificationPushPlatformMetrics.recordcount>
              <div class="table-responsive mb-4">
                <table class="table table-sm align-middle mb-0">
                  <thead><tr><th>Plataforma</th><th>Dispositivos</th><th>Fila 7d</th><th>Aceitas</th><th>Exibidas</th><th>Cliques</th><th>Tempo médio até clique</th></tr></thead>
                  <tbody>
                    <cfoutput query="qNotificationPushPlatformMetrics">
                      <tr>
                        <td class="text-capitalize">#encodeForHTML(platform)#</td>
                        <td>#LSNumberFormat(active_devices)#</td>
                        <td>#LSNumberFormat(queued_7d)#</td>
                        <td>#LSNumberFormat(accepted_7d)#</td>
                        <td>#LSNumberFormat(displayed_7d)#</td>
                        <td>#LSNumberFormat(clicked_7d)#</td>
                        <td><cfif val(avg_click_seconds) GT 0>#LSNumberFormat(avg_click_seconds / 60, "9.9")# min<cfelse>—</cfif></td>
                      </tr>
                    </cfoutput>
                  </tbody>
                </table>
              </div>
            </cfif>
            <cfif qNotificationPushRecentFailures.recordcount>
              <div class="table-responsive mb-4">
                <table class="table table-sm align-middle mb-0">
                  <thead><tr><th>Entrega</th><th>Status</th><th>Dispositivo</th><th>HTTP</th><th>Tentativas</th><th>Último erro</th><th>Atualização</th></tr></thead>
                  <tbody>
                    <cfoutput query="qNotificationPushRecentFailures">
                      <tr>
                        <td>##<span>#LSNumberFormat(id_push_delivery)#</span></td>
                        <td><span class="badge text-bg-#status EQ 'retry' ? 'warning' : 'danger'#">#encodeForHTML(status)#</span></td>
                        <td>#encodeForHTML(platform)# / #encodeForHTML(browser)#</td>
                        <td><cfif val(last_http_status) GT 0>#int(last_http_status)#<cfelse>—</cfif></td>
                        <td>#LSNumberFormat(attempts)#</td>
                        <td class="small">#encodeForHTML(left(last_error & "", 300))#</td>
                        <td class="small">#dateTimeFormat(updated_at, "dd/mm/yyyy HH:nn:ss")#</td>
                      </tr>
                    </cfoutput>
                  </tbody>
                </table>
              </div>
            </cfif>
          <cfelse>
            <div class="alert alert-secondary">As métricas de Push ainda não estão disponíveis neste ambiente.</div>
          </cfif>
          </cfif>

          <cfif VARIABLES.notificationSendStatus EQ "enviado">
            <div class="alert alert-success">
              <cfoutput>#LSNumberFormat(VARIABLES.notificationSendTotalSent)#</cfoutput> notificações foram materializadas com sucesso pela API central.
            </div>
            <cfif VARIABLES.notificationSendPushStatus EQ "dispatch_requested">
              <div class="alert alert-info">
                As notificações web foram materializadas com sucesso e o push foi encaminhado para processamento pelo Road Runners.
              </div>
            </cfif>
            <cfif VARIABLES.notificationSendPushStatus EQ "sent">
              <div class="alert alert-info">
                <cfoutput>
                  Push aceito para #LSNumberFormat(VARIABLES.notificationSendPushNotifications)# notificações, com #LSNumberFormat(VARIABLES.notificationSendPushDeliveries)# entrega(s) aceita(s) em #LSNumberFormat(VARIABLES.notificationSendPushSubscriptions)# subscription(s).
                </cfoutput>
              </div>
            <cfelseif VARIABLES.notificationSendPushStatus EQ "queued">
              <div class="alert alert-info">
                <cfoutput>
                  #LSNumberFormat(VARIABLES.notificationSendPushDeliveries)# entrega(s) Push foram enfileiradas para processamento assíncrono em #LSNumberFormat(VARIABLES.notificationSendPushSubscriptions)# dispositivo(s).
                </cfoutput>
                <cfif len(trim(VARIABLES.notificationSendPushMessage))>
                  <span class="d-block small mt-1"><cfoutput>#encodeForHTML(VARIABLES.notificationSendPushMessage)#</cfoutput></span>
                </cfif>
                <cfif len(trim(VARIABLES.notificationSendPushDetail))>
                  <span class="d-block small mt-1"><cfoutput>#encodeForHTML(VARIABLES.notificationSendPushDetail)#</cfoutput></span>
                </cfif>
              </div>
            <cfelseif VARIABLES.notificationSendPushStatus EQ "delivery_retry">
              <div class="alert alert-warning">
                O serviço Push não aceitou a entrega nesta tentativa. Ela permanece na fila para uma nova tentativa.
                <cfif len(trim(VARIABLES.notificationSendPushMessage))>
                  <span class="d-block small mt-1"><cfoutput>#encodeForHTML(VARIABLES.notificationSendPushMessage)#</cfoutput></span>
                </cfif>
              </div>
            <cfelseif VARIABLES.notificationSendPushStatus EQ "delivery_failed">
              <div class="alert alert-danger">
                O worker processou a fila, mas nenhuma entrega foi aceita pelo serviço Push.
                <cfif len(trim(VARIABLES.notificationSendPushMessage))>
                  <span class="d-block small mt-1"><cfoutput>#encodeForHTML(VARIABLES.notificationSendPushMessage)#</cfoutput></span>
                </cfif>
                <cfif len(trim(VARIABLES.notificationSendPushDetail))>
                  <span class="d-block small mt-1"><cfoutput>#encodeForHTML(VARIABLES.notificationSendPushDetail)#</cfoutput></span>
                </cfif>
              </div>
            <cfelseif VARIABLES.notificationSendPushStatus EQ "worker_failed">
              <div class="alert alert-danger">
                A entrega foi enfileirada, mas o worker de Push falhou antes de confirmar o envio.
                <cfif len(trim(VARIABLES.notificationSendPushMessage))>
                  <span class="d-block small mt-1"><cfoutput>#encodeForHTML(VARIABLES.notificationSendPushMessage)#</cfoutput></span>
                </cfif>
                <cfif len(trim(VARIABLES.notificationSendPushDetail))>
                  <span class="d-block small mt-1"><cfoutput>#encodeForHTML(VARIABLES.notificationSendPushDetail)#</cfoutput></span>
                </cfif>
              </div>
            <cfelseif VARIABLES.notificationSendPushStatus EQ "no_active_subscriptions">
              <div class="alert alert-secondary">
                As notificações foram materializadas, mas nenhum destinatário deste recorte tinha Push ativo no PWA neste ambiente.
              </div>
            <cfelseif VARIABLES.notificationSendPushStatus EQ "push_disabled">
              <div class="alert alert-secondary">
                As notificações foram materializadas, mas o Push do PWA não está habilitado neste ambiente do Road Runners.
              </div>
            <cfelseif VARIABLES.notificationSendPushStatus EQ "dispatch_failed">
              <div class="alert alert-warning">
                As notificações foram materializadas, mas o Road Runners não conseguiu confirmar nenhuma entrega Push.
                <cfif len(trim(VARIABLES.notificationSendPushMessage))>
                  <span class="d-block small mt-1"><cfoutput>#encodeForHTML(VARIABLES.notificationSendPushMessage)#</cfoutput></span>
                </cfif>
              </div>
            <cfelseif VARIABLES.notificationSendPushStatus EQ "scheduled">
              <div class="alert alert-secondary">
                As notificações foram agendadas com sucesso. O Push não foi disparado agora porque a publicação está programada para uma data futura.
              </div>
            <cfelseif VARIABLES.notificationSendPushStatus EQ "invalid_signature">
              <div class="alert alert-warning">
                A API central do Road Runners recusou a autenticação do dispatch.
              </div>
            <cfelseif VARIABLES.notificationSendPushStatus EQ "expired_signature">
              <div class="alert alert-warning">
                A assinatura usada no dispatch expirou antes da validação.
              </div>
            <cfelseif VARIABLES.notificationSendPushStatus EQ "invalid_payload">
              <div class="alert alert-warning">
                O payload enviado à API central do Road Runners foi recusado.
              </div>
            <cfelseif VARIABLES.notificationSendPushStatus EQ "internal_error">
              <div class="alert alert-warning">
                A API central do Road Runners retornou erro interno ao processar o dispatch.
                <cfif len(trim(VARIABLES.notificationSendPushMessage))>
                  <span class="d-block small mt-1"><cfoutput>#encodeForHTML(VARIABLES.notificationSendPushMessage)#</cfoutput></span>
                </cfif>
                <cfif len(trim(VARIABLES.notificationSendPushDetail))>
                  <span class="d-block small mt-1"><cfoutput>#encodeForHTML(VARIABLES.notificationSendPushDetail)#</cfoutput></span>
                </cfif>
              </div>
            </cfif>
          <cfelseif VARIABLES.notificationSendStatus EQ "sem_destinatarios">
            <div class="alert alert-warning">Nenhum destinatário foi encontrado com os filtros atuais.</div>
          <cfelseif VARIABLES.notificationSendStatus EQ "template_invalido">
            <div class="alert alert-danger">Selecione um template válido antes de enviar.</div>
          <cfelseif VARIABLES.notificationSendStatus EQ "publicacao_invalida">
            <div class="alert alert-danger">A data de publicação informada é inválida.</div>
          <cfelseif VARIABLES.notificationSendStatus EQ "expiracao_invalida">
            <div class="alert alert-danger">A data de expiração informada é inválida.</div>
          <cfelseif VARIABLES.notificationSendStatus EQ "api_http_401">
            <div class="alert alert-danger">A API central de notificações respondeu HTTP 401 ao receber o dispatch.</div>
          <cfelseif VARIABLES.notificationSendStatus EQ "api_http_404">
            <div class="alert alert-danger">O endpoint de dispatch da API central não foi encontrado no Road Runners.</div>
          <cfelseif VARIABLES.notificationSendStatus EQ "api_http_500">
            <div class="alert alert-danger">A API central de notificações retornou HTTP 500 ao processar o dispatch.</div>
          <cfelseif VARIABLES.notificationSendStatus EQ "api_timeout">
            <div class="alert alert-danger">A API central de notificações não respondeu dentro do limite. Verifique o histórico antes de tentar novamente.</div>
          <cfelseif VARIABLES.notificationSendStatus EQ "api_falhou">
            <div class="alert alert-danger">
              O dispatch não foi aceito pela API central do Road Runners.
              <cfif len(trim(VARIABLES.notificationSendPushStatus))>
                <span class="d-block small mt-1">Status retornado: <cfoutput>#encodeForHTML(VARIABLES.notificationSendPushStatus)#</cfoutput></span>
              </cfif>
              <cfif len(trim(VARIABLES.notificationSendPushMessage))>
                <span class="d-block small mt-1"><cfoutput>#encodeForHTML(VARIABLES.notificationSendPushMessage)#</cfoutput></span>
              </cfif>
              <cfif len(trim(VARIABLES.notificationSendPushDetail))>
                <span class="d-block small mt-1"><cfoutput>#encodeForHTML(VARIABLES.notificationSendPushDetail)#</cfoutput></span>
              </cfif>
            </div>
          </cfif>

          <cfif VARIABLES.notificationSendView EQ "compose">
          <div class="notification-send-card p-4 mb-4">
            <form method="get" action="./">
              <input type="hidden" name="pagina" value="<cfoutput>#VARIABLES.notificationSendPage#</cfoutput>"/>
              <input type="hidden" name="view" value="<cfoutput>#encodeForHTMLAttribute(VARIABLES.notificationSendView)#</cfoutput>"/>

              <div class="row notification-send-grid">
                <div class="col-12 col-xl-4">
                  <div class="notification-send-field-card">
                    <label class="form-label">Template</label>
                    <select class="form-select" name="template_id">
                      <option value="">Selecione um template</option>
                      <cfoutput query="qNotificationSendTemplates">
                        <cfset VARIABLES.notificationTemplateOptionLabel = "Template ##" & qNotificationSendTemplates[VARIABLES.notificationSendTemplatePk][qNotificationSendTemplates.currentRow]/>
                        <cfif len(trim(VARIABLES.notificationSendTemplateCampaignColumn)) AND len(trim(qNotificationSendTemplates[VARIABLES.notificationSendTemplateCampaignColumn][qNotificationSendTemplates.currentRow]))>
                          <cfset VARIABLES.notificationTemplateOptionLabel = qNotificationSendTemplates[VARIABLES.notificationSendTemplateCampaignColumn][qNotificationSendTemplates.currentRow]/>
                        </cfif>
                        <option value="#encodeForHTMLAttribute(qNotificationSendTemplates[VARIABLES.notificationSendTemplatePk][qNotificationSendTemplates.currentRow])#" <cfif VARIABLES.notificationSendTemplateId EQ qNotificationSendTemplates[VARIABLES.notificationSendTemplatePk][qNotificationSendTemplates.currentRow]>selected</cfif>>#encodeForHTML(VARIABLES.notificationTemplateOptionLabel)#</option>
                      </cfoutput>
                    </select>
                  </div>
                </div>

                <div class="col-12">
                  <div class="notification-send-field-card">
                    <label class="form-label">Usuário específico</label>
                    <div class="notification-user-search">
                      <input class="form-control" type="search" id="notification_user_search"
                        value="<cfif len(trim(VARIABLES.notificationSendUserId))><cfoutput>ID #encodeForHTMLAttribute(VARIABLES.notificationSendUserId)#</cfoutput></cfif>"
                        placeholder="Nome, ID ou e-mail" autocomplete="off"/>
                      <input type="hidden" id="notification_user_id" name="user_id" value="<cfoutput>#encodeForHTMLAttribute(VARIABLES.notificationSendUserId)#</cfoutput>"/>
                      <div class="notification-user-search-results d-none" id="notification_user_search_results"></div>
                    </div>
                    <div class="form-text">Selecione um resultado para limitar o envio.</div>
                  </div>
                </div>

                <div class="col-12 col-md-6 col-xl-3">
                  <div class="notification-send-field-card">
                    <label class="form-label" for="notification_event_id">Inscritos no evento</label>
                    <input class="form-control" type="number" id="notification_event_id" name="id_evento"
                      value="<cfoutput>#encodeForHTMLAttribute(VARIABLES.notificationSendEventId)#</cfoutput>"
                      min="1" step="1" inputmode="numeric" placeholder="ID do evento"/>
                    <div class="form-text">Limita aos usuários presentes na <code>tb_inscricoes</code> para esse <code>id_evento</code>.</div>
                  </div>
                </div>

                <div class="col-12 col-md-6 col-xl-3">
                  <div class="notification-send-field-card">
                    <label class="form-label">Data de Publicação</label>
                    <input class="form-control" type="datetime-local" name="data_publicacao" value="<cfoutput>#encodeForHTMLAttribute(VARIABLES.notificationSendPublicacao)#</cfoutput>" step="60"/>
                  </div>
                </div>

                <div class="col-12 col-md-6 col-xl-3">
                  <div class="notification-send-field-card">
                    <label class="form-label">Expiração em Dias</label>
                    <input class="form-control" type="number" name="dias_expiracao" value="<cfoutput>#encodeForHTMLAttribute(VARIABLES.notificationSendDiasExpiracao)#</cfoutput>" step="1" min="0" inputmode="numeric"/>
                    <div class="small text-muted mt-2">
                      <cfif VARIABLES.notificationSendPublicationIsValid AND VARIABLES.notificationSendExpirationIsValid>
                        <cfoutput>Expira em #LSDateTimeFormat(VARIABLES.notificationSendExpirationDate, "dd/mm/yyyy HH:nn")#</cfoutput>
                      <cfelse>
                        Informe um número de dias válido.
                      </cfif>
                    </div>
                  </div>
                </div>

                <div class="col-12 col-md-6 col-xl-3">
                  <div class="notification-send-field-card">
                    <label class="form-label">Administrador</label>
                    <select class="form-select" name="admin">
                      <option value="" <cfif VARIABLES.notificationSendAdmin EQ "">selected</cfif>>Todos</option>
                      <option value="true" <cfif VARIABLES.notificationSendAdmin EQ "true">selected</cfif>>Sim</option>
                      <option value="false" <cfif VARIABLES.notificationSendAdmin EQ "false">selected</cfif>>Não</option>
                    </select>
                  </div>
                </div>

                <div class="col-12 col-md-6 col-xl-3">
                  <div class="notification-send-field-card">
                    <label class="form-label">Conta vinculada no Strava</label>
                    <select class="form-select" name="strava">
                      <option value="" <cfif VARIABLES.notificationSendStrava EQ "">selected</cfif>>Todos</option>
                      <option value="true" <cfif VARIABLES.notificationSendStrava EQ "true">selected</cfif>>Sim</option>
                      <option value="false" <cfif VARIABLES.notificationSendStrava EQ "false">selected</cfif>>Não</option>
                    </select>
                  </div>
                </div>

                <div class="col-12 col-md-6 col-xl-3">
                  <div class="notification-send-field-card">
                    <label class="form-label">Inscrito em desafio</label>
                    <select class="form-select" name="desafio">
                      <option value="" <cfif VARIABLES.notificationSendDesafio EQ "">selected</cfif>>Todos</option>
                      <cfoutput query="qNotificationSendChallenges">
                        <option value="#encodeForHTMLAttribute(desafio)#" <cfif VARIABLES.notificationSendDesafio EQ desafio>selected</cfif>>#encodeForHTML(desafio)# (#LSNumberFormat(total_usuarios)#)</option>
                      </cfoutput>
                    </select>
                  </div>
                </div>

                <div class="col-12 col-md-6 col-xl-3">
                  <div class="notification-send-field-card">
                    <label class="form-label">Informou assessoria</label>
                    <select class="form-select" name="assessoria">
                      <option value="" <cfif VARIABLES.notificationSendAssessoria EQ "">selected</cfif>>Todos</option>
                      <option value="true" <cfif VARIABLES.notificationSendAssessoria EQ "true">selected</cfif>>Sim</option>
                      <option value="false" <cfif VARIABLES.notificationSendAssessoria EQ "false">selected</cfif>>Não</option>
                    </select>
                  </div>
                </div>

                <div class="col-12 col-md-6 col-xl-3">
                  <div class="notification-send-field-card">
                    <label class="form-label">Desenvolvedor</label>
                    <select class="form-select" name="dev">
                      <option value="" <cfif VARIABLES.notificationSendDev EQ "">selected</cfif>>Todos</option>
                      <option value="true" <cfif VARIABLES.notificationSendDev EQ "true">selected</cfif>>Sim</option>
                      <option value="false" <cfif VARIABLES.notificationSendDev EQ "false">selected</cfif>>Não</option>
                    </select>
                  </div>
                </div>

                <div class="col-12 col-md-6 col-xl-3">
                  <div class="notification-send-field-card">
                    <label class="form-label">Parceiro</label>
                    <select class="form-select" name="partner">
                      <option value="" <cfif VARIABLES.notificationSendPartner EQ "">selected</cfif>>Todos</option>
                      <option value="true" <cfif VARIABLES.notificationSendPartner EQ "true">selected</cfif>>Sim</option>
                      <option value="false" <cfif VARIABLES.notificationSendPartner EQ "false">selected</cfif>>Não</option>
                    </select>
                  </div>
                </div>

                <div class="col-12 col-md-6 col-xl-3">
                  <div class="notification-send-field-card">
                    <label class="form-label">Gênero</label>
                    <select class="form-select" name="genero">
                      <option value="" <cfif VARIABLES.notificationSendGenero EQ "">selected</cfif>>Todos</option>
                      <option value="M" <cfif VARIABLES.notificationSendGenero EQ "M">selected</cfif>>Homem</option>
                      <option value="F" <cfif VARIABLES.notificationSendGenero EQ "F">selected</cfif>>Mulher</option>
                    </select>
                  </div>
                </div>

                <div class="col-12 col-md-6 col-xl-3">
                  <div class="notification-send-field-card">
                    <label class="form-label">Registro na CBAT</label>
                    <select class="form-select" name="cbat">
                      <option value="" <cfif VARIABLES.notificationSendCBAT EQ "">selected</cfif>>Todos</option>
                      <option value="true" <cfif VARIABLES.notificationSendCBAT EQ "true">selected</cfif>>Sim</option>
                      <option value="false" <cfif VARIABLES.notificationSendCBAT EQ "false">selected</cfif>>Não</option>
                    </select>
                  </div>
                </div>

                <div class="col-12 col-md-6 col-xl-3">
                  <div class="notification-send-field-card">
                    <label class="form-label">País</label>
                    <select class="form-select" name="pais">
                      <option value="" <cfif VARIABLES.notificationSendPais EQ "">selected</cfif>>Todos</option>
                      <cfoutput query="qNotificationSendCountries">
                        <option value="#encodeForHTMLAttribute(qNotificationSendCountries.pais)#" <cfif VARIABLES.notificationSendPais EQ qNotificationSendCountries.pais>selected</cfif>>#encodeForHTML(qNotificationSendCountries.nome_pais)#</option>
                      </cfoutput>
                    </select>
                  </div>
                </div>

                <div class="col-12 col-md-6 col-xl-3">
                  <div class="notification-send-field-card">
                    <label class="form-label">Estado</label>
                    <select class="form-select" name="estado">
                      <option value="" <cfif VARIABLES.notificationSendEstado EQ "">selected</cfif>>Todos</option>
                      <cfoutput query="qNotificationSendStates">
                        <option value="#encodeForHTMLAttribute(qNotificationSendStates.estado)#" <cfif VARIABLES.notificationSendEstado EQ qNotificationSendStates.estado>selected</cfif>>#encodeForHTML(qNotificationSendStates.estado)#</option>
                      </cfoutput>
                    </select>
                  </div>
                </div>

                <div class="col-12 col-md-6 col-xl-3">
                  <div class="notification-send-field-card">
                    <label class="form-label">Página verificada</label>
                    <select class="form-select" name="verificado">
                      <option value="" <cfif VARIABLES.notificationSendVerificado EQ "">selected</cfif>>Todos</option>
                      <option value="true" <cfif VARIABLES.notificationSendVerificado EQ "true">selected</cfif>>Sim</option>
                      <option value="false" <cfif VARIABLES.notificationSendVerificado EQ "false">selected</cfif>>Não</option>
                    </select>
                  </div>
                </div>
              </div>

              <div class="d-flex flex-wrap gap-2 justify-content-end mt-4">
                <a class="btn btn-outline-secondary" href="/notificacoes/envio/?view=<cfoutput>#urlEncodedFormat(VARIABLES.notificationSendView)#</cfoutput>">Limpar filtros</a>
                <button type="submit" class="btn btn-warning">Atualizar lista</button>
              </div>
            </form>
          </div>
          </cfif>

          <cfif VARIABLES.notificationSendView EQ "compose">
          <cfif len(trim(VARIABLES.notificationSendTemplateId)) OR len(trim(VARIABLES.notificationSendUserId)) OR len(VARIABLES.notificationSendEventId) OR len(trim(VARIABLES.notificationSendAdmin)) OR len(trim(VARIABLES.notificationSendStrava)) OR len(trim(VARIABLES.notificationSendDesafio)) OR len(trim(VARIABLES.notificationSendAssessoria)) OR len(trim(VARIABLES.notificationSendDev)) OR len(trim(VARIABLES.notificationSendPartner)) OR len(trim(VARIABLES.notificationSendGenero)) OR len(trim(VARIABLES.notificationSendCBAT)) OR len(trim(VARIABLES.notificationSendPais)) OR len(trim(VARIABLES.notificationSendEstado)) OR len(trim(VARIABLES.notificationSendVerificado))>
            <div class="d-flex flex-wrap gap-2 mb-4">
              <cfif len(trim(VARIABLES.notificationSendTemplateId))><span class="notification-send-filter-chip">Template: <cfoutput>#encodeForHTML(VARIABLES.notificationSendTemplateId)#</cfoutput></span></cfif>
              <cfif len(trim(VARIABLES.notificationSendUserId))><span class="notification-send-filter-chip">Usuário: <cfoutput>#encodeForHTML(VARIABLES.notificationSendUserId)#</cfoutput></span></cfif>
              <cfif len(VARIABLES.notificationSendEventId)><span class="notification-send-filter-chip">Evento: <cfoutput>###int(VARIABLES.notificationSendEventId)#</cfoutput></span></cfif>
              <cfif len(trim(VARIABLES.notificationSendAdmin))><span class="notification-send-filter-chip">Admin: <cfoutput>#encodeForHTML(VARIABLES.notificationSendAdmin)#</cfoutput></span></cfif>
              <cfif len(trim(VARIABLES.notificationSendStrava))><span class="notification-send-filter-chip">Strava: <cfoutput>#encodeForHTML(VARIABLES.notificationSendStrava)#</cfoutput></span></cfif>
              <cfif len(trim(VARIABLES.notificationSendDesafio))><span class="notification-send-filter-chip">Desafio: <cfoutput>#encodeForHTML(VARIABLES.notificationSendDesafio)#</cfoutput></span></cfif>
              <cfif len(trim(VARIABLES.notificationSendAssessoria))><span class="notification-send-filter-chip">Assessoria: <cfoutput>#encodeForHTML(VARIABLES.notificationSendAssessoria)#</cfoutput></span></cfif>
              <cfif len(trim(VARIABLES.notificationSendDev))><span class="notification-send-filter-chip">Dev: <cfoutput>#encodeForHTML(VARIABLES.notificationSendDev)#</cfoutput></span></cfif>
              <cfif len(trim(VARIABLES.notificationSendPartner))><span class="notification-send-filter-chip">Parceiro: <cfoutput>#encodeForHTML(VARIABLES.notificationSendPartner)#</cfoutput></span></cfif>
              <cfif len(trim(VARIABLES.notificationSendGenero))><span class="notification-send-filter-chip">Gênero: <cfoutput>#encodeForHTML(VARIABLES.notificationSendGenero)#</cfoutput></span></cfif>
              <cfif len(trim(VARIABLES.notificationSendCBAT))><span class="notification-send-filter-chip">CBAT: <cfoutput>#encodeForHTML(VARIABLES.notificationSendCBAT)#</cfoutput></span></cfif>
              <cfif len(trim(VARIABLES.notificationSendPais))><span class="notification-send-filter-chip">País: <cfoutput>#encodeForHTML(VARIABLES.notificationSendPais)#</cfoutput></span></cfif>
              <cfif len(trim(VARIABLES.notificationSendEstado))><span class="notification-send-filter-chip">Estado: <cfoutput>#encodeForHTML(VARIABLES.notificationSendEstado)#</cfoutput></span></cfif>
              <cfif len(trim(VARIABLES.notificationSendVerificado))><span class="notification-send-filter-chip">Verificado: <cfoutput>#encodeForHTML(VARIABLES.notificationSendVerificado)#</cfoutput></span></cfif>
            </div>
          </cfif>
          </cfif>

          <cfif VARIABLES.notificationSendView EQ "compose">
          <div class="row g-4">
            <cfif VARIABLES.notificationSendView EQ "compose">
            <div class="col-12 col-xl-4">
              <div class="notification-send-template-card p-4 h-100">
                <div class="d-flex justify-content-between align-items-start gap-3 mb-3">
                  <div>
                    <h5 class="mb-1">Template selecionado</h5>
                    <p class="text-muted small mb-0">A notificação enviada herda o template escolhido e é gravada na fila interna da `tb_notifica`.</p>
                  </div>
                </div>

                <cfif qNotificationSendTemplateCurrent.recordcount>
                  <div class="notification-send-template-preview">
                    <div class="notification-send-template-badge">
                      <i class="<cfif len(trim(VARIABLES.notificationTemplateCurrentIcon))>#encodeForHTMLAttribute(VARIABLES.notificationTemplateCurrentIcon)#<cfelse>fa-solid fa-bell</cfif>"></i>
                      <div>
                        <div class="fw-semibold"><cfoutput>#encodeForHTML(len(trim(VARIABLES.notificationTemplateCurrentCampaign)) ? VARIABLES.notificationTemplateCurrentCampaign : ("Template ##" & VARIABLES.notificationSendTemplateId))#</cfoutput></div>
                        <cfif len(trim(VARIABLES.notificationTemplateCurrentLink))>
                          <div class="small opacity-75"><cfoutput>#encodeForHTML(VARIABLES.notificationTemplateCurrentLink)#</cfoutput></div>
                        </cfif>
                      </div>
                    </div>

                    <cfif len(trim(VARIABLES.notificationTemplateCurrentContent))>
                      <div class="notification-send-template-content"><cfoutput>#VARIABLES.notificationTemplateCurrentContent#</cfoutput></div>
                    <cfelse>
                      <div class="notification-send-template-content text-muted">Este template não possui conteúdo textual identificado automaticamente.</div>
                    </cfif>

                    <form method="post" action="./?pagina=<cfoutput>#VARIABLES.notificationSendPage#</cfoutput>">
                      <input type="hidden" name="notification_send_action" value="enviar"/>
                      <input type="hidden" name="notification_send_template_id" value="<cfoutput>#encodeForHTMLAttribute(VARIABLES.notificationSendTemplateId)#</cfoutput>"/>
                      <input type="hidden" name="notification_send_user_id" value="<cfoutput>#encodeForHTMLAttribute(VARIABLES.notificationSendUserId)#</cfoutput>"/>
                      <input type="hidden" name="notification_send_id_evento" value="<cfoutput>#encodeForHTMLAttribute(VARIABLES.notificationSendEventId)#</cfoutput>"/>
                      <input type="hidden" name="notification_send_admin" value="<cfoutput>#encodeForHTMLAttribute(VARIABLES.notificationSendAdmin)#</cfoutput>"/>
                      <input type="hidden" name="notification_send_strava" value="<cfoutput>#encodeForHTMLAttribute(VARIABLES.notificationSendStrava)#</cfoutput>"/>
                      <input type="hidden" name="notification_send_desafio" value="<cfoutput>#encodeForHTMLAttribute(VARIABLES.notificationSendDesafio)#</cfoutput>"/>
                      <input type="hidden" name="notification_send_assessoria" value="<cfoutput>#encodeForHTMLAttribute(VARIABLES.notificationSendAssessoria)#</cfoutput>"/>
                      <input type="hidden" name="notification_send_dev" value="<cfoutput>#encodeForHTMLAttribute(VARIABLES.notificationSendDev)#</cfoutput>"/>
                      <input type="hidden" name="notification_send_partner" value="<cfoutput>#encodeForHTMLAttribute(VARIABLES.notificationSendPartner)#</cfoutput>"/>
                      <input type="hidden" name="notification_send_genero" value="<cfoutput>#encodeForHTMLAttribute(VARIABLES.notificationSendGenero)#</cfoutput>"/>
                      <input type="hidden" name="notification_send_cbat" value="<cfoutput>#encodeForHTMLAttribute(VARIABLES.notificationSendCBAT)#</cfoutput>"/>
                      <input type="hidden" name="notification_send_pais" value="<cfoutput>#encodeForHTMLAttribute(VARIABLES.notificationSendPais)#</cfoutput>"/>
                      <input type="hidden" name="notification_send_estado" value="<cfoutput>#encodeForHTMLAttribute(VARIABLES.notificationSendEstado)#</cfoutput>"/>
                      <input type="hidden" name="notification_send_verificado" value="<cfoutput>#encodeForHTMLAttribute(VARIABLES.notificationSendVerificado)#</cfoutput>"/>
                      <input type="hidden" name="notification_send_data_publicacao" value="<cfoutput>#encodeForHTMLAttribute(VARIABLES.notificationSendPublicacao)#</cfoutput>"/>
                      <input type="hidden" name="notification_send_dias_expiracao" value="<cfoutput>#encodeForHTMLAttribute(VARIABLES.notificationSendDiasExpiracao)#</cfoutput>"/>

                      <div class="small text-muted mb-3">Destinatários atuais: <cfoutput>#LSNumberFormat(qNotificationSendRecipientsCount.total)#</cfoutput></div>
                      <button type="submit" class="btn btn-warning w-100"
                        <cfif val(qNotificationSendRecipientsCount.total) LTE 0>disabled</cfif>
                        onclick="return confirm('Confirma o envio do template <cfoutput>#jsStringFormat(VARIABLES.notificationSendTemplateId)#</cfoutput> para <cfoutput>#int(qNotificationSendRecipientsCount.total)#</cfoutput> destinatário(s)? Esta ação materializará as notificações imediatamente.');">
                        <i class="fa-solid fa-paper-plane me-2"></i>Enviar para <cfoutput>#LSNumberFormat(qNotificationSendRecipientsCount.total)#</cfoutput> destinatário(s)
                      </button>
                    </form>
                  </div>
                <cfelse>
                  <div class="alert alert-secondary mb-0">Selecione um template para visualizar a prévia e liberar o envio.</div>
                </cfif>
              </div>
            </div>
            </cfif>

            <cfif VARIABLES.notificationSendView EQ "compose">
            <div class="col-12 col-xl-8">
              <div class="notification-send-preview-card p-4 h-100">
                <div class="d-flex flex-column flex-lg-row justify-content-between gap-3 mb-3">
                  <div>
                    <h5 class="mb-1">Prévia de destinatários</h5>
                    <p class="text-muted small mb-0">A tabela abaixo mostra uma amostra dos primeiros 100 usuários alcançados pelos filtros atuais.</p>
                  </div>
                  <div class="text-lg-end">
                    <div class="small text-muted">Amostra carregada</div>
                    <div class="h5 mb-0"><cfoutput>#LSNumberFormat(qNotificationSendRecipientsPreview.recordcount)#</cfoutput></div>
                  </div>
                </div>

                <div class="table-responsive">
                  <table class="table table-sm table-striped table-hover notification-send-recipient-table mb-0">
                    <thead>
                      <tr>
                        <th>ID</th>
                        <th>Usuário</th>
                        <th>Perfil</th>
                        <th>Local</th>
                        <th>Página</th>
                      </tr>
                    </thead>
                    <tbody>
                      <cfif qNotificationSendRecipientsPreview.recordcount>
                        <cfoutput query="qNotificationSendRecipientsPreview">
                          <tr>
                            <td>#id#</td>
                            <td class="notification-send-recipient-cell">
                              <div class="fw-semibold">#encodeForHTML(name)#</div>
                              <div class="small text-muted">#encodeForHTML(email)#</div>
                            </td>
                            <td class="notification-send-recipient-cell">
                              <div class="d-flex flex-wrap gap-1">
                                <cfif is_admin><span class="badge badge-warning text-dark">Admin</span></cfif>
                                <cfif is_dev><span class="badge badge-info">Dev</span></cfif>
                                <cfif is_partner><span class="badge badge-success">Parceiro</span></cfif>
                                <cfif len(trim(strava_code)) OR isNumeric(strava_id)><span class="badge bg-strava">Strava</span></cfif>
                                <cfif inscrito_desafio><span class="badge badge-primary">Desafio</span></cfif>
                                <cfif len(trim(assessoria))><span class="badge badge-secondary">Assessoria</span></cfif>
                                <cfif len(trim(cbat))><span class="badge badge-light text-dark">CBAT</span></cfif>
                                <cfif genero EQ "M"><span class="badge badge-dark">Homem</span></cfif>
                                <cfif genero EQ "F"><span class="badge badge-dark">Mulher</span></cfif>
                              </div>
                            </td>
                            <td>
                              <div>#encodeForHTML(pais)#</div>
                              <div class="small text-muted">#encodeForHTML(estado)#</div>
                            </td>
                            <td class="notification-send-recipient-cell">
                              <cfif len(trim(tag))>
                                <a class="link-warning" href="https://roadrunners.run/atleta/#encodeForHTMLAttribute(tag)#/" target="_blank" rel="noopener noreferrer">#encodeForHTML(pagina_nome)#</a>
                              <cfelse>
                                #encodeForHTML(pagina_nome)#
                              </cfif>
                              <div class="small text-muted">
                                <cfif len(trim(id_pagina))>ID #id_pagina#</cfif>
                                <cfif len(trim(tag))> | #encodeForHTML(tag)#</cfif>
                              </div>
                              <cfif verificado><div class="small text-success">Verificada</div></cfif>
                            </td>
                          </tr>
                        </cfoutput>
                      <cfelse>
                        <tr>
                          <td colspan="5" class="text-center text-muted py-4">Nenhum usuário encontrado com os filtros atuais.</td>
                        </tr>
                      </cfif>
                    </tbody>
                  </table>
                </div>
              </div>
            </div>
            </cfif>
          </div>
          </cfif>

        </div>
      </div>
    </div>
  </div>
</section>

<script>
  document.addEventListener('DOMContentLoaded', function () {
    const searchInput = document.getElementById('notification_user_search');
    const userIdInput = document.getElementById('notification_user_id');
    const resultsBox = document.getElementById('notification_user_search_results');

    if (!searchInput || !userIdInput || !resultsBox) {
      return;
    }

    let searchTimer = null;
    let searchController = null;

    function closeResults() {
      resultsBox.classList.add('d-none');
      resultsBox.replaceChildren();
    }

    function selectUser(user) {
      userIdInput.value = String(user.id);
      searchInput.value = `${user.name || 'Usuário'} — ID ${user.id}${user.email ? ` — ${user.email}` : ''}`;
      searchInput.dataset.selectedLabel = searchInput.value;
      closeResults();
    }

    function renderResults(users) {
      resultsBox.replaceChildren();

      if (!users.length) {
        const emptyState = document.createElement('div');
        emptyState.className = 'small text-muted p-3';
        emptyState.textContent = 'Nenhum usuário encontrado.';
        resultsBox.appendChild(emptyState);
      } else {
        users.forEach(function (user) {
          const button = document.createElement('button');
          const name = document.createElement('span');
          const detail = document.createElement('span');

          button.type = 'button';
          button.className = 'notification-user-search-result';
          name.className = 'd-block fw-semibold';
          detail.className = 'd-block small text-muted';
          name.textContent = user.name || 'Usuário sem nome';
          detail.textContent = `ID ${user.id}${user.email ? ` — ${user.email}` : ''}`;
          button.append(name, detail);
          button.addEventListener('click', function () {
            selectUser(user);
          });
          resultsBox.appendChild(button);
        });
      }

      resultsBox.classList.remove('d-none');
    }

    function renderSearchMessage(message, isError) {
      const state = document.createElement('div');
      resultsBox.replaceChildren();
      state.className = `small p-3 ${isError ? 'text-danger' : 'text-muted'}`;
      state.textContent = message;
      resultsBox.appendChild(state);
      resultsBox.classList.remove('d-none');
    }

    searchInput.addEventListener('input', function () {
      const term = searchInput.value.trim();

      if (searchInput.dataset.selectedLabel !== searchInput.value) {
        userIdInput.value = '';
      }

      window.clearTimeout(searchTimer);
      if (searchController) {
        searchController.abort();
      }

      if (!term) {
        delete searchInput.dataset.selectedLabel;
        closeResults();
        return;
      }

      if (term.length < 2 && !/^\d+$/.test(term)) {
        closeResults();
        return;
      }

      searchTimer = window.setTimeout(async function () {
        searchController = new AbortController();
        renderSearchMessage('Buscando usuários…', false);
        try {
          const response = await fetch(`/notificacoes/envio/user-search.cfm?q=${encodeURIComponent(term)}`, {
            headers: {'Accept': 'application/json'},
            credentials: 'same-origin',
            signal: searchController.signal
          });
          const responseText = await response.text();
          if (!response.ok) {
            throw new Error(`A busca respondeu HTTP ${response.status}.`);
          }

          let payload;
          try {
            payload = JSON.parse(responseText);
          } catch (parseError) {
            throw new Error('A busca não retornou uma resposta JSON válida.');
          }

          const requestSucceeded = payload && (payload.success === true || payload.SUCCESS === true);
          if (!requestSucceeded) {
            throw new Error(
              payload && (payload.message || payload.MESSAGE)
                ? (payload.message || payload.MESSAGE)
                : 'Não foi possível pesquisar usuários.'
            );
          }

          const rawResults = Array.isArray(payload.results)
            ? payload.results
            : (Array.isArray(payload.RESULTS) ? payload.RESULTS : []);
          const normalizedResults = rawResults.map(function (user) {
            return {
              id: user.id ?? user.ID,
              name: user.name ?? user.NAME ?? '',
              email: user.email ?? user.EMAIL ?? ''
            };
          }).filter(function (user) {
            return user.id !== undefined && user.id !== null;
          });

          renderResults(normalizedResults);
        } catch (error) {
          if (error.name !== 'AbortError') {
            renderSearchMessage(error.message || 'Não foi possível pesquisar usuários.', true);
          }
        }
      }, 250);
    });

    searchInput.closest('form').addEventListener('submit', function (event) {
      if (searchInput.value.trim() && !userIdInput.value) {
        event.preventDefault();
        window.alert('Selecione um usuário na lista de resultados ou limpe o campo de busca.');
        searchInput.focus();
      }
    });

    document.addEventListener('click', function (event) {
      if (!event.target.closest('.notification-user-search')) {
        closeResults();
      }
    });
  });
</script>
