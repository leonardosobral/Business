<cfif NOT structKeyExists(VARIABLES,"businessPendingWorkspace") OR NOT VARIABLES.businessPendingWorkspace>
    <cflocation url="/" addtoken="false"/>
</cfif>
<cfset VARIABLES.businessPendingEventRequests = 0/>
<cfset VARIABLES.businessPendingEventLinked = false/>
<cfset VARIABLES.businessPendingWorkspaceTargetAccountId = ""/>
<cfset VARIABLES.businessPendingVoucherStatus = ""/>
<cfset VARIABLES.businessPendingVoucherAmount = 0/>
<cfset VARIABLES.businessPendingCampaignCount = 0/>
<cfset VARIABLES.businessPendingCampaignReviewStatus = ""/>
<cfset VARIABLES.businessPendingCampaignReviewReason = ""/>
<cfset VARIABLES.businessPendingIsExistingAccountRequest = isDefined("VARIABLES.businessPendingExistingAccountRequest")
    AND VARIABLES.businessPendingExistingAccountRequest/>
<cfif isDefined("VARIABLES.businessPendingAccountId")
    AND len(trim(VARIABLES.businessPendingAccountId))
    AND isNumeric(VARIABLES.businessPendingAccountId)>
    <cfset VARIABLES.businessPendingWorkspaceTargetAccountId = VARIABLES.businessPendingAccountId/>
</cfif>

<cfif len(VARIABLES.businessPendingWorkspaceTargetAccountId)
    AND NOT VARIABLES.businessPendingIsExistingAccountRequest>
  <cftry>
    <cfquery name="qBusinessPendingVoucherProgress" datasource="runnerhub">
        SELECT reservation.status,
               coalesce(voucher.credito_disponivel, voucher.credito, 0)::numeric(14, 2) AS credito
        FROM ads.voucher_reservations reservation
        INNER JOIN ads.tb_ad_vouchers voucher
          ON voucher.id_ad_voucher = reservation.id_ad_voucher
        WHERE reservation.id_conta = <cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.businessPendingWorkspaceTargetAccountId#"/>
          AND reservation.id_solicitacao_cadastro = <cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.businessPendingRegistrationId#"/>
        ORDER BY reservation.voucher_reservation_id DESC
        LIMIT 1
    </cfquery>

    <cfif qBusinessPendingVoucherProgress.recordcount>
        <cfset VARIABLES.businessPendingVoucherStatus = uCase(trim(qBusinessPendingVoucherProgress.status & ""))/>
        <cfset VARIABLES.businessPendingVoucherAmount = val(qBusinessPendingVoucherProgress.credito)/>
    </cfif>
    <cfcatch type="any"></cfcatch>
  </cftry>

  <cftry>
    <cfquery name="qBusinessPendingCampaignProgress" datasource="runnerhub">
        SELECT totals.campaign_count,
               latest_review.status AS review_status,
               latest_review.review_reason
        FROM (
            SELECT count(*)::integer AS campaign_count
            FROM ads.campaigns campaign
            WHERE campaign.account_id = <cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.businessPendingWorkspaceTargetAccountId#"/>
        ) totals
        LEFT JOIN LATERAL (
            SELECT review.status,
                   review.review_reason
            FROM ads.campaign_review_requests review
            WHERE review.account_id = <cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.businessPendingWorkspaceTargetAccountId#"/>
            ORDER BY review.updated_at DESC,
                     review.campaign_review_request_id DESC
            LIMIT 1
        ) latest_review ON true
    </cfquery>

    <cfif qBusinessPendingCampaignProgress.recordcount>
        <cfset VARIABLES.businessPendingCampaignCount = val(qBusinessPendingCampaignProgress.campaign_count)/>
        <cfset VARIABLES.businessPendingCampaignReviewStatus = uCase(trim(qBusinessPendingCampaignProgress.review_status & ""))/>
        <cfset VARIABLES.businessPendingCampaignReviewReason = trim(qBusinessPendingCampaignProgress.review_reason & "")/>
    </cfif>
    <cfcatch type="any"></cfcatch>
  </cftry>
</cfif>

<cfif len(VARIABLES.businessPendingWorkspaceTargetAccountId)>
  <cftry>
    <cfquery name="qBusinessPendingWorkspaceProgress">
        SELECT count(DISTINCT req.id_solicitacao) FILTER (
                   WHERE req.status = 'PENDENTE'
               )::integer AS solicitacoes_evento_pendentes
        FROM tb_contas cont
        LEFT JOIN tb_conta_evento_solicitacoes req ON req.id_conta = cont.id_conta
            AND req.id_usuario_solicitante = <cfqueryparam cfsqltype="cf_sql_bigint" value="#qPerfil.id#"/>
        WHERE cont.id_conta = <cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.businessPendingWorkspaceTargetAccountId#"/>
    </cfquery>

    <cfif qBusinessPendingWorkspaceProgress.recordcount>
        <cfset VARIABLES.businessPendingEventRequests = val(qBusinessPendingWorkspaceProgress.solicitacoes_evento_pendentes)/>
    </cfif>
    <cfcatch type="any"></cfcatch>
  </cftry>
</cfif>

<!--- Pending workspace view --->
<cfset VARIABLES.pendingCanPrepare = NOT VARIABLES.businessPendingIsExistingAccountRequest
    AND val(VARIABLES.businessPendingWorkspaceTargetAccountId) GT 0/>
<link rel="stylesheet" href="/assets/css/runpro-pending.css?v=20261206-3"/>
<section class="pending-workspace" aria-labelledby="pending-workspace-title">
    <header class="pending-workspace-header">
        <div>
            <span class="pending-workspace-status"><cfif VARIABLES.pendingCanPrepare>Acesso provisório<cfelse>Solicitação de acesso</cfif></span>
            <h1 class="pending-workspace-title" id="pending-workspace-title"><cfif VARIABLES.businessPendingIsExistingAccountRequest>Acesso<cfelse>Conta</cfif> <em>em análise.</em></h1>
            <p class="pending-workspace-lead">
                <cfif VARIABLES.businessPendingIsExistingAccountRequest>
                    O titular da conta <strong><cfoutput>#encodeForHTML(VARIABLES.businessPendingAccountName)#</cfoutput></strong> ou a equipe RunnerHub precisa aprovar seu acesso.
                <cfelseif VARIABLES.pendingCanPrepare>
                    A equipe RunnerHub está analisando o cadastro de <strong><cfoutput>#encodeForHTML(VARIABLES.businessPendingAccountName)#</cfoutput></strong>. Você já pode preparar a divulgação da sua prova.
                <cfelse>
                    A equipe RunnerHub está conferindo sua solicitação. Aguarde a liberação para usar as ferramentas da conta.
                </cfif>
            </p>
        </div>
        <div class="pending-receipt">
            <span class="pending-received"><span aria-hidden="true">✓</span> Solicitação recebida</span>
            <cfif len(trim(VARIABLES.businessPendingRegistrationId & ""))>
                <strong>Protocolo <cfoutput>###encodeForHTML(VARIABLES.businessPendingRegistrationId)#</cfoutput></strong>
            </cfif>
            <cfif structKeyExists(VARIABLES, "qBusinessPendingRegistration") AND VARIABLES.qBusinessPendingRegistration.recordcount>
                <details>
                    <summary>Dados da solicitação</summary>
                    <dl>
                        <cfoutput>
                            <dt>Conta solicitada</dt><dd>#encodeForHTML(qBusinessPendingRegistration.nome_empresa)#</dd>
                            <dt>Responsável</dt><dd>#encodeForHTML(qBusinessPendingRegistration.nome_responsavel)#</dd>
                            <dt>E-mail Google confirmado</dt><dd>#encodeForHTML(qBusinessPendingRegistration.email_responsavel)#</dd>
                            <dt>Tipo de atuação</dt><dd><cfif structKeyExists(VARIABLES, "pendingRegistrationType")>#encodeForHTML(VARIABLES.pendingRegistrationType)#<cfelse>#encodeForHTML(qBusinessPendingRegistration.tipo_prestador)#</cfif></dd>
                            <dt>Enviado em</dt><dd>#dateTimeFormat(qBusinessPendingRegistration.data_criacao,"dd/mm/yyyy HH:nn")#</dd>
                        </cfoutput>
                    </dl>
                    <cfif VARIABLES.pendingCanPrepare><a href="/cadastro/">Enviar outra solicitação</a></cfif>
                </details>
            </cfif>
            <a class="pending-refresh" href="/">Atualizar status <span aria-hidden="true">↻</span></a>
        </div>
    </header>

    <cfif VARIABLES.pendingCanPrepare>
        <div class="pending-workspace-grid">
            <article class="pending-workspace-step">
                <svg class="pending-icon" aria-hidden="true" viewBox="0 0 24 24"><path d="M5 21V4m0 1c4-4 10 4 15 0v11c-5 4-11-4-15 0"/></svg>
                <div>
                    <div class="pending-step-heading">
                        <h2>Vínculo da prova</h2>
                        <cfif VARIABLES.businessPendingEventRequests GT 0>
                            <span class="pending-state">Solicitado</span>
                        <cfelse>
                            <span class="pending-state is-next">Primeiro passo</span>
                        </cfif>
                    </div>
                    <cfif VARIABLES.businessPendingEventRequests GT 0>
                        <p>O pedido de vínculo está em análise. Você já pode preparar a campanha.</p>
                    <cfelse>
                        <p>Encontre sua prova no Road Runners e solicite o vínculo com a conta.</p>
                    </cfif>
                </div>
                <a class="pending-action<cfif VARIABLES.businessPendingEventRequests LTE 0> is-primary</cfif>" href="/eventos/#primeiro-evento">
                    <cfif VARIABLES.businessPendingEventRequests GT 0>Ver solicitação<cfelse>Vincular evento</cfif> <span aria-hidden="true">↗</span>
                </a>
            </article>

            <article class="pending-workspace-step<cfif VARIABLES.businessPendingEventRequests LTE 0> is-locked</cfif>">
                <svg class="pending-icon" aria-hidden="true" viewBox="0 0 24 24"><path d="M4 9h5l11-5v16L9 15H4zm5 0v6m-4 0 2 5h4l-2-5"/></svg>
                <div>
                    <div class="pending-step-heading">
                        <h2>Campanha</h2>
                        <cfif VARIABLES.businessPendingEventRequests LTE 0>
                            <span class="pending-state">Aguardando pedido de vínculo</span>
                        <cfelseif VARIABLES.businessPendingCampaignReviewStatus EQ "WAITING_PREREQUISITES">
                            <span class="pending-state">Aguardando pré-requisitos</span>
                        <cfelseif VARIABLES.businessPendingCampaignReviewStatus EQ "PENDING_REVIEW">
                            <span class="pending-state">Em análise</span>
                        <cfelseif VARIABLES.businessPendingCampaignReviewStatus EQ "CHANGES_REQUESTED">
                            <span class="pending-state is-next">Ajustes solicitados</span>
                        <cfelseif VARIABLES.businessPendingCampaignReviewStatus EQ "APPROVED">
                            <span class="pending-state is-approved">Aprovada</span>
                        <cfelseif VARIABLES.businessPendingCampaignCount GT 0>
                            <span class="pending-state">Rascunho salvo</span>
                        <cfelse>
                            <span class="pending-state is-next">Próximo passo</span>
                        </cfif>
                    </div>
                    <p>
                        <cfif VARIABLES.businessPendingEventRequests LTE 0>
                            Após solicitar o vínculo, você pode salvar uma campanha em rascunho.
                        <cfelseif VARIABLES.businessPendingCampaignReviewStatus EQ "CHANGES_REQUESTED">
                            Revise o anúncio conforme a orientação da equipe RunnerHub.
                            <cfif len(VARIABLES.businessPendingCampaignReviewReason)>
                                <span class="pending-review-reason"><cfoutput>#encodeForHTML(VARIABLES.businessPendingCampaignReviewReason)#</cfoutput></span>
                            </cfif>
                        <cfelseif VARIABLES.businessPendingCampaignReviewStatus EQ "PENDING_REVIEW">
                            A equipe RunnerHub está analisando o anúncio.
                        <cfelseif VARIABLES.businessPendingCampaignReviewStatus EQ "WAITING_PREREQUISITES">
                            A análise do anúncio depende da aprovação da conta e do vínculo da prova.
                        <cfelseif VARIABLES.businessPendingCampaignReviewStatus EQ "APPROVED">
                            Consulte o período e o status de veiculação no painel de campanhas.
                        <cfelse>
                            Escolha onde anunciar, defina o período e o orçamento e salve o rascunho.
                        </cfif>
                    </p>
                </div>
                <cfif VARIABLES.businessPendingEventRequests GT 0>
                    <cfif VARIABLES.businessPendingCampaignCount GT 0>
                        <a class="pending-action is-primary" href="/ads/?view=campaigns"><cfif VARIABLES.businessPendingCampaignReviewStatus EQ "CHANGES_REQUESTED">Corrigir campanha<cfelse>Acompanhar campanha</cfif> <span aria-hidden="true">↗</span></a>
                    <cfelse>
                        <a class="pending-action is-primary" href="/ads/?view=campaigns&amp;mode=new#campaign-form">Preparar campanha <span aria-hidden="true">↗</span></a>
                    </cfif>
                </cfif>
            </article>

            <article class="pending-workspace-step">
                <svg class="pending-icon" aria-hidden="true" viewBox="0 0 24 24"><path d="M2 5h20v5a2 2 0 0 0 0 4v5H2v-5a2 2 0 0 0 0-4zm13 0v2m0 3v4m0 3v2"/></svg>
                <div>
                    <div class="pending-step-heading">
                        <h2>Voucher de mídia</h2>
                        <cfif VARIABLES.businessPendingVoucherStatus EQ "RESERVED">
                            <span class="pending-state">Reservado</span>
                        <cfelseif VARIABLES.businessPendingVoucherStatus EQ "APPLIED">
                            <span class="pending-state is-approved">Aplicado</span>
                        <cfelse>
                            <span class="pending-state">Opcional</span>
                        </cfif>
                    </div>
                    <p>
                        <cfif VARIABLES.businessPendingVoucherStatus EQ "RESERVED">
                            O crédito de <cfoutput>#lsCurrencyFormat(VARIABLES.businessPendingVoucherAmount,"local","pt_BR")#</cfoutput> será aplicado após a aprovação da conta.
                        <cfelseif VARIABLES.businessPendingVoucherStatus EQ "APPLIED">
                            O crédito do voucher já foi aplicado à conta.
                        <cfelse>
                            Se tiver um código, reserve o crédito agora. Ele entra no saldo após a aprovação da conta.
                        </cfif>
                    </p>
                </div>
                <a class="pending-action" href="/ads/?view=payments#ads-voucher-form">
                    <cfif VARIABLES.businessPendingVoucherStatus EQ "RESERVED">Ver voucher reservado<cfelseif VARIABLES.businessPendingVoucherStatus EQ "APPLIED">Ver crédito aplicado<cfelse>Reservar voucher</cfif> <span aria-hidden="true">↗</span>
                </a>
            </article>
        </div>
        <p class="pending-workspace-footnote">A veiculação é paga e depende da aprovação da conta, do vínculo da prova e do anúncio pela equipe RunnerHub.</p>
    <cfelse>
        <div class="pending-wait">
            <h2>Aguardando liberação</h2>
            <p>Após a aprovação, você poderá acessar eventos, campanhas e vouchers conforme as permissões do seu perfil. Acompanhe o pedido com a mesma conta Google.</p>
        </div>
    </cfif>
</section>
