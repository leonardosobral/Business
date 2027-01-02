<cfset VARIABLES.businessHomeAccountIds = "0"/>
<cfif isDefined("VARIABLES.businessEffectiveAccountIds")
    AND len(trim(VARIABLES.businessEffectiveAccountIds))
    AND VARIABLES.businessEffectiveAccountIds NEQ "0">
    <cfset VARIABLES.businessHomeAccountIds = VARIABLES.businessEffectiveAccountIds/>
</cfif>

<cfset VARIABLES.businessHomeDashboardReady = VARIABLES.businessHomeAccountIds NEQ "0"/>
<cfset VARIABLES.businessHomeDashboardError = ""/>
<cfset VARIABLES.businessHomeAccountTitle = "Conta Business"/>
<cfset VARIABLES.businessHomeAccountSubtitle = "Resumo da operação da conta"/>
<cfset VARIABLES.businessHomeSaldoAds = 0/>
<cfset VARIABLES.businessHomeVouchersResgatados = 0/>
<cfset VARIABLES.businessHomeAdsAtivos = 0/>
<cfset VARIABLES.businessHomeAdsTotal = 0/>
<cfset VARIABLES.businessHomeAdsBudgetTotal = 0/>
<cfset VARIABLES.businessHomeAdsDailyLimit = 0/>
<cfset VARIABLES.businessHomeVoucherColumnsReady = false/>

<cfset qBusinessHomeAccounts = QueryNew("id_conta,nome_conta,status")/>
<cfset qBusinessHomeSummary = QueryNew("eventos_ativos,eventos_proximos,eventos_pendentes,usuarios_ativos,solicitacoes_pendentes")/>
<cfset qBusinessHomeUpcomingEvents = QueryNew("id_evento,nome_evento,tag,data_inicial,data_final,cidade,estado,status_vinculo,missing_count")/>
<cfset qBusinessHomeContentAttention = QueryNew("id_evento,nome_evento,tag,data_inicial,data_final,cidade,estado,has_descricao,has_inscricao,has_categorias,has_organizador,has_local,has_imagem,missing_count")/>
<cfset qBusinessHomeAdCampaigns = QueryNew("id_ad_evento,nome_evento,tag,status,cpc_max,limite_diario,limite_ad,inicio_ad,final_ad")/>

<cfif VARIABLES.businessHomeDashboardReady>
    <cftry>
        <cfquery name="qBusinessHomeAccounts">
            SELECT id_conta,
                   nome_conta,
                   status::text AS status
            FROM public.tb_contas
            WHERE id_conta IN (<cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.businessHomeAccountIds#" list="true"/>)
            ORDER BY nome_conta
        </cfquery>

        <cfif qBusinessHomeAccounts.recordcount EQ 1>
            <cfset VARIABLES.businessHomeAccountTitle = qBusinessHomeAccounts.nome_conta/>
            <cfset VARIABLES.businessHomeAccountSubtitle = "Conta " & lCase(qBusinessHomeAccounts.status)/>
        <cfelseif qBusinessHomeAccounts.recordcount GT 1>
            <cfset VARIABLES.businessHomeAccountTitle = qBusinessHomeAccounts.recordcount & " contas Business"/>
            <cfset VARIABLES.businessHomeAccountSubtitle = "Resumo consolidado das contas vinculadas"/>
        </cfif>

        <cfquery name="qBusinessHomeSummary">
            WITH event_summary AS (
                SELECT count(DISTINCT ce.id_evento) FILTER (WHERE ce.status::text = 'ATIVO') AS eventos_ativos,
                       count(DISTINCT ce.id_evento) FILTER (WHERE ce.status::text = 'ATIVO' AND evt.data_final >= current_date) AS eventos_proximos,
                       count(DISTINCT ce.id_evento) FILTER (WHERE ce.status::text <> 'ATIVO') AS eventos_pendentes
                FROM public.tb_conta_eventos ce
                INNER JOIN public.tb_evento_corridas evt ON evt.id_evento = ce.id_evento
                WHERE ce.id_conta IN (<cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.businessHomeAccountIds#" list="true"/>)
            ),
            user_summary AS (
                SELECT count(DISTINCT cu.id_usuario) FILTER (WHERE cu.status::text = 'ATIVO') AS usuarios_ativos
                FROM tb_conta_usuarios cu
                WHERE cu.id_conta IN (<cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.businessHomeAccountIds#" list="true"/>)
            ),
            request_summary AS (
                SELECT count(*) AS solicitacoes_pendentes
                FROM tb_conta_evento_solicitacoes
                WHERE id_conta IN (<cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.businessHomeAccountIds#" list="true"/>)
                  AND status::text = 'PENDENTE'
            )
            SELECT coalesce(event_summary.eventos_ativos, 0) AS eventos_ativos,
                   coalesce(event_summary.eventos_proximos, 0) AS eventos_proximos,
                   coalesce(event_summary.eventos_pendentes, 0) AS eventos_pendentes,
                   coalesce(user_summary.usuarios_ativos, 0) AS usuarios_ativos,
                   coalesce(request_summary.solicitacoes_pendentes, 0) AS solicitacoes_pendentes
            FROM event_summary, user_summary, request_summary
        </cfquery>

        <cfquery name="qBusinessHomeUpcomingEvents">
            WITH linked_events AS (
                SELECT DISTINCT id_evento
                FROM public.tb_conta_eventos
                WHERE id_conta IN (<cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.businessHomeAccountIds#" list="true"/>)
                  AND status::text = 'ATIVO'
            )
            SELECT evt.id_evento,
                   evt.nome_evento,
                   evt.tag,
                   evt.data_inicial,
                   evt.data_final,
                   evt.cidade,
                   evt.estado,
                   'ATIVO' AS status_vinculo,
                   (
                       CASE WHEN length(trim(coalesce(evt.descricao, ''))) > 0 THEN 0 ELSE 1 END +
                       CASE WHEN length(trim(coalesce(evt.url_inscricao, evt.url_hotsite, ''))) > 0 THEN 0 ELSE 1 END +
                       CASE WHEN length(trim(coalesce(evt.categorias, ''))) > 0 THEN 0 ELSE 1 END +
                       CASE WHEN length(trim(coalesce(evt.organizador, evt.realizacao, ''))) > 0 THEN 0 ELSE 1 END +
                       CASE WHEN length(trim(coalesce(evt.cidade, ''))) > 0 AND length(trim(coalesce(evt.estado, ''))) > 0 THEN 0 ELSE 1 END +
                       CASE WHEN length(trim(coalesce(evt.imagem, evt.url_imagem, evt.url_imagem_listagem, ''))) > 0 THEN 0 ELSE 1 END
                   ) AS missing_count
            FROM linked_events ce
            INNER JOIN public.tb_evento_corridas evt ON evt.id_evento = ce.id_evento
            WHERE evt.ativo = true
              AND evt.data_final >= current_date
            ORDER BY evt.data_inicial ASC, evt.nome_evento
            LIMIT 8
        </cfquery>

        <cfquery name="qBusinessHomeContentAttention">
            WITH linked_events AS (
                SELECT DISTINCT id_evento
                FROM public.tb_conta_eventos
                WHERE id_conta IN (<cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.businessHomeAccountIds#" list="true"/>)
                  AND status::text = 'ATIVO'
            ),
            base AS (
                SELECT evt.id_evento,
                       evt.nome_evento,
                       evt.tag,
                       evt.data_inicial,
                       evt.data_final,
                       evt.cidade,
                       evt.estado,
                       CASE WHEN length(trim(coalesce(evt.descricao, ''))) > 0 THEN 1 ELSE 0 END AS has_descricao,
                       CASE WHEN length(trim(coalesce(evt.url_inscricao, evt.url_hotsite, ''))) > 0 THEN 1 ELSE 0 END AS has_inscricao,
                       CASE WHEN length(trim(coalesce(evt.categorias, ''))) > 0 THEN 1 ELSE 0 END AS has_categorias,
                       CASE WHEN length(trim(coalesce(evt.organizador, evt.realizacao, ''))) > 0 THEN 1 ELSE 0 END AS has_organizador,
                       CASE WHEN length(trim(coalesce(evt.cidade, ''))) > 0 AND length(trim(coalesce(evt.estado, ''))) > 0 THEN 1 ELSE 0 END AS has_local,
                       CASE WHEN length(trim(coalesce(evt.imagem, evt.url_imagem, evt.url_imagem_listagem, ''))) > 0 THEN 1 ELSE 0 END AS has_imagem
                FROM linked_events ce
                INNER JOIN public.tb_evento_corridas evt ON evt.id_evento = ce.id_evento
                WHERE evt.ativo = true
                  AND evt.data_final >= current_date
            ),
            scored AS (
                SELECT *,
                       (6 - (has_descricao + has_inscricao + has_categorias + has_organizador + has_local + has_imagem)) AS missing_count
                FROM base
            )
            SELECT *
            FROM scored
            WHERE missing_count > 0
            ORDER BY data_inicial ASC, missing_count DESC, nome_evento
            LIMIT 8
        </cfquery>

        <cfcatch type="any">
            <cfset VARIABLES.businessHomeDashboardReady = false/>
            <cfset VARIABLES.businessHomeDashboardError = cfcatch.message/>
        </cfcatch>
    </cftry>

    <cftry>
        <cfquery name="qBusinessHomeMarketingSummary" datasource="runnerhub">
            WITH wallet AS (
                SELECT coalesce(sum(available_balance), 0) AS saldo_ads
                FROM ads.account_balances
                WHERE account_id IN (<cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.businessHomeAccountIds#" list="true"/>)
            ), vouchers AS (
                SELECT count(*) AS vouchers_resgatados
                FROM ads.credit_ledger
                WHERE account_id IN (<cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.businessHomeAccountIds#" list="true"/>)
                  AND source_type='VOUCHER' AND entry_type='CREDIT'
            ), campaigns AS (
                SELECT count(*) AS ads_total,
                       count(*) FILTER (WHERE status='ACTIVE') AS ads_ativos,
                       coalesce(sum(budget_total) FILTER (WHERE status IN ('ACTIVE','PAUSED','DRAFT')),0) AS ads_budget_total,
                       coalesce(sum(budget_daily) FILTER (WHERE status='ACTIVE'),0) AS ads_daily_limit
                FROM ads.campaigns c
                WHERE account_id IN (<cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.businessHomeAccountIds#" list="true"/>)
                  AND billing_model='CPC'
                  AND EXISTS(SELECT 1 FROM ads.advertisements a WHERE a.campaign_id=c.campaign_id AND a.ad_type='EVENT')
            )
            SELECT wallet.saldo_ads,vouchers.vouchers_resgatados,campaigns.*
            FROM wallet,vouchers,campaigns
        </cfquery>

        <cfif qBusinessHomeMarketingSummary.recordcount>
            <cfset VARIABLES.businessHomeSaldoAds = val(qBusinessHomeMarketingSummary.saldo_ads)/>
            <cfset VARIABLES.businessHomeVouchersResgatados = val(qBusinessHomeMarketingSummary.vouchers_resgatados)/>
            <cfset VARIABLES.businessHomeAdsTotal = val(qBusinessHomeMarketingSummary.ads_total)/>
            <cfset VARIABLES.businessHomeAdsAtivos = val(qBusinessHomeMarketingSummary.ads_ativos)/>
            <cfset VARIABLES.businessHomeAdsBudgetTotal = val(qBusinessHomeMarketingSummary.ads_budget_total)/>
            <cfset VARIABLES.businessHomeAdsDailyLimit = val(qBusinessHomeMarketingSummary.ads_daily_limit)/>
        </cfif>

        <cfquery name="qBusinessHomeAdCampaigns" datasource="runnerhub">
            SELECT campaign.campaign_id AS id_ad_evento,campaign.name AS nome_evento,
                   campaign.status,campaign.cpc_bid AS cpc_max,campaign.budget_daily AS limite_diario,
                   campaign.budget_total AS limite_ad,campaign.starts_at AS inicio_ad,campaign.ends_at AS final_ad,
                   (campaign.status IN ('ACTIVE','PAUSED') AND coalesce(budget.spent_total,0)+campaign.cpc_bid > campaign.budget_total) AS budget_exhausted
            FROM ads.campaigns campaign
            LEFT JOIN ads.campaign_budget_state budget ON budget.campaign_id=campaign.campaign_id
            WHERE campaign.account_id IN (<cfqueryparam cfsqltype="cf_sql_bigint" value="#VARIABLES.businessHomeAccountIds#" list="true"/>)
              AND campaign.billing_model='CPC'
              AND EXISTS(SELECT 1 FROM ads.advertisements a WHERE a.campaign_id=campaign.campaign_id AND a.ad_type='EVENT')
            ORDER BY CASE campaign.status WHEN 'ACTIVE' THEN 0 WHEN 'PAUSED' THEN 1 WHEN 'DRAFT' THEN 2 ELSE 3 END,
                     campaign.updated_at DESC
            LIMIT 5
        </cfquery>

        <cfcatch type="any">
            <cfset VARIABLES.businessHomeSaldoAds = 0/>
            <cfset VARIABLES.businessHomeVouchersResgatados = 0/>
            <cfset VARIABLES.businessHomeAdsTotal = 0/>
            <cfset VARIABLES.businessHomeAdsAtivos = 0/>
            <cfset VARIABLES.businessHomeAdsBudgetTotal = 0/>
            <cfset VARIABLES.businessHomeAdsDailyLimit = 0/>
            <cfset qBusinessHomeAdCampaigns = QueryNew("id_ad_evento,nome_evento,tag,status,cpc_max,limite_diario,limite_ad,inicio_ad,final_ad")/>
        </cfcatch>
    </cftry>
</cfif>

<cfif VARIABLES.businessHomeDashboardReady>
    <cfset VARIABLES.businessHomeActiveEvents = 0/>
    <cfset VARIABLES.businessHomeUpcomingEventsCount = 0/>
    <cfset VARIABLES.businessHomePendingItems = 0/>
    <cfif qBusinessHomeSummary.recordcount>
        <cfset VARIABLES.businessHomeActiveEvents = val(qBusinessHomeSummary.eventos_ativos)/>
        <cfset VARIABLES.businessHomeUpcomingEventsCount = val(qBusinessHomeSummary.eventos_proximos)/>
        <cfset VARIABLES.businessHomePendingItems = val(qBusinessHomeSummary.solicitacoes_pendentes) + val(qBusinessHomeSummary.eventos_pendentes)/>
    </cfif>
    <cfset VARIABLES.businessHomeHasActiveEvents = VARIABLES.businessHomeActiveEvents GT 0/>
    <cfset VARIABLES.businessHomeHasPendingEvents = VARIABLES.businessHomePendingItems GT 0/>
    <cfset VARIABLES.businessHomeHasContentPending = qBusinessHomeContentAttention.recordcount GT 0/>
    <cfset VARIABLES.businessHomeContentReady = VARIABLES.businessHomeHasActiveEvents AND NOT VARIABLES.businessHomeHasContentPending/>
    <cfset VARIABLES.businessHomeMarketingStarted = VARIABLES.businessHomeAdsTotal GT 0 OR VARIABLES.businessHomeVouchersResgatados GT 0/>
    <cfset VARIABLES.businessHomeActivationScore = 0/>
    <cfif VARIABLES.businessHomeHasActiveEvents>
        <cfset VARIABLES.businessHomeActivationScore = VARIABLES.businessHomeActivationScore + 1/>
    </cfif>
    <cfif VARIABLES.businessHomeContentReady>
        <cfset VARIABLES.businessHomeActivationScore = VARIABLES.businessHomeActivationScore + 1/>
    </cfif>
    <cfif VARIABLES.businessHomeMarketingStarted>
        <cfset VARIABLES.businessHomeActivationScore = VARIABLES.businessHomeActivationScore + 1/>
    </cfif>
    <cfset VARIABLES.businessHomeFirstEventId = ""/>
    <cfif qBusinessHomeUpcomingEvents.recordcount>
        <cfset VARIABLES.businessHomeFirstEventId = qBusinessHomeUpcomingEvents.id_evento/>
    </cfif>
    <cfset VARIABLES.businessHomeFirstContentEventId = VARIABLES.businessHomeFirstEventId/>
    <cfif qBusinessHomeContentAttention.recordcount>
        <cfset VARIABLES.businessHomeFirstContentEventId = qBusinessHomeContentAttention.id_evento/>
    </cfif>

    <cfset VARIABLES.businessHomeRole = structKeyExists(VARIABLES, "businessCurrentAccountRole") ? uCase(trim(VARIABLES.businessCurrentAccountRole & "")) : ""/>
    <cfset VARIABLES.businessHomeRoleLabels = {OWNER="Titular", ADMIN="Administrador", OPERADOR="Operador", VISUALIZADOR="Visualizador"}/>
    <cfset VARIABLES.businessHomeViewer = VARIABLES.businessHomeRole EQ "VISUALIZADOR"/>
    <link rel="stylesheet" href="/assets/css/runpro-home-account.css?v=20261206-3"/>
    <section class="business-account-dashboard business-page" aria-labelledby="account-title">
        <header class="account-hero">
            <div>
                <span class="account-kicker">Business <b aria-hidden="true">/</b>
                    <cfif structKeyExists(VARIABLES,"businessAccountSimulationActive") AND VARIABLES.businessAccountSimulationActive>Simulação de conta<cfelse>Painel da conta</cfif>
                </span>
                <cfoutput>
                    <h1 id="account-title">#encodeForHTML(VARIABLES.businessHomeAccountTitle)#</h1>
                    <p>#encodeForHTML(VARIABLES.businessHomeAccountSubtitle)#<cfif structKeyExists(VARIABLES.businessHomeRoleLabels,VARIABLES.businessHomeRole)> · #VARIABLES.businessHomeRoleLabels[VARIABLES.businessHomeRole]#</cfif></p>
                </cfoutput>
            </div>
            <nav class="account-shortcuts" aria-label="Atalhos da conta">
                <a href="/eventos/">Eventos <span aria-hidden="true">↗</span></a>
                <cfif VARIABLES.businessHomeHasActiveEvents>
                    <a href="/ads/">Publicidade <span aria-hidden="true">↗</span></a>
                    <a href="/inscricoes/">Inscrições <span aria-hidden="true">↗</span></a>
                </cfif>
            </nav>
        </header>
        <cfif NOT VARIABLES.businessHomeHasActiveEvents>
            <section class="account-section dashboard-first-action">
                <div>
                    <h2><cfif VARIABLES.businessHomeHasPendingEvents>Vínculo em análise<cfelseif VARIABLES.businessHomeViewer>Nenhuma prova vinculada<cfelse>Vincule a primeira prova</cfif></h2>
                    <p><cfif VARIABLES.businessHomeHasPendingEvents>Acompanhe o pedido em Eventos. Os indicadores aparecerão aqui após a aprovação do vínculo.<cfelseif VARIABLES.businessHomeViewer>Os indicadores aparecerão aqui quando uma prova estiver vinculada à conta.<cfelse>Encontre a prova no Road Runners e solicite o vínculo com esta conta.</cfif></p>
                </div>
                <a class="account-action is-primary" href="/eventos/#primeiro-evento">
                    <cfif VARIABLES.businessHomeHasPendingEvents>Acompanhar pedido<cfelseif VARIABLES.businessHomeViewer>Consultar eventos<cfelse>Solicitar vínculo</cfif> <span aria-hidden="true">↗</span>
                </a>
            </section>
            <section class="account-section">
                <h2>Após a aprovação do vínculo</h2>
                <ul class="account-next">
                    <li><strong>Página da prova</strong>Descrição, local, imagens e link de inscrição.</li>
                    <li><strong>Divulgação</strong>Campanhas e cupons para os eventos da conta.</li>
                    <li><strong>Inscrições</strong>Acompanhamento das vendas e dos indicadores.</li>
                </ul>
            </section>
        <cfelse>
            <div class="account-tabs" role="tablist" aria-label="Painel da conta" hidden>
                <button type="button" role="tab" aria-selected="true" id="tab-resumo" aria-controls="resumo">Visão geral</button>
                <button type="button" role="tab" aria-selected="false" id="tab-provas" aria-controls="provas" tabindex="-1">Provas</button>
                <button type="button" role="tab" aria-selected="false" id="tab-campanhas" aria-controls="campanhas" tabindex="-1">Campanhas</button>
            </div>

            <section role="tabpanel" id="resumo" aria-labelledby="tab-resumo" tabindex="0">
                <dl class="account-stats" aria-label="Indicadores da conta">
                    <cfoutput>
                        <div><dt>Eventos ativos</dt><dd>#lsNumberFormat(VARIABLES.businessHomeActiveEvents,"9,999","pt_BR")#</dd><dd>#lsNumberFormat(VARIABLES.businessHomeUpcomingEventsCount,"9,999","pt_BR")# próximos</dd></div>
                        <div><dt>Usuários</dt><dd>#lsNumberFormat(val(qBusinessHomeSummary.usuarios_ativos),"9,999","pt_BR")#</dd><dd>Ativos na conta</dd></div>
                        <div><dt>Pendências</dt><dd>#lsNumberFormat(VARIABLES.businessHomePendingItems,"9,999","pt_BR")#</dd><dd>Vínculos e pedidos</dd></div>
                        <div><dt>Campanhas ativas</dt><dd>#lsNumberFormat(VARIABLES.businessHomeAdsAtivos,"9,999","pt_BR")#</dd><dd>#lsCurrencyFormat(VARIABLES.businessHomeAdsBudgetTotal,"local","pt_BR")# planejados</dd></div>
                        <div class="account-balance"><dt>Saldo de publicidade</dt><dd>#lsCurrencyFormat(VARIABLES.businessHomeSaldoAds,"local","pt_BR")#</dd><dd>#lsNumberFormat(VARIABLES.businessHomeVouchersResgatados,"9,999","pt_BR")# vouchers resgatados</dd></div>
                    </cfoutput>
                </dl>
                <div class="account-section">
                    <div class="account-heading">
                        <h2>Operação da conta</h2>
                        <span class="account-progress"><cfoutput>#VARIABLES.businessHomeActivationScore#</cfoutput> de 3 etapas concluídas</span>
                    </div>
                    <ol class="account-steps">
                        <li class="is-complete">
                            <span aria-hidden="true">✓</span>
                            <div><h3>Eventos vinculados</h3><p>Consulte as provas ativas da conta.</p></div>
                            <a class="account-action" href="/eventos/">Ver eventos</a>
                        </li>
                        <li<cfif VARIABLES.businessHomeContentReady> class="is-complete"</cfif>>
                            <span aria-hidden="true"><cfif VARIABLES.businessHomeContentReady>✓<cfelse>2</cfif></span>
                            <div>
                                <h3>Conteúdo das provas</h3>
                                <p><cfif VARIABLES.businessHomeContentReady>Nenhum campo pendente nas próximas provas.<cfelse>Há informações a completar nas páginas das próximas provas.</cfif></p>
                            </div>
                            <cfif len(trim(VARIABLES.businessHomeFirstContentEventId))>
                                <a class="account-action<cfif NOT VARIABLES.businessHomeContentReady> is-primary</cfif>" href="/eventos/?id_evento=<cfoutput>#VARIABLES.businessHomeFirstContentEventId#</cfoutput>">
                                    <cfif VARIABLES.businessHomeViewer>Ver conteúdo<cfelseif VARIABLES.businessHomeContentReady>Revisar conteúdo<cfelse>Completar agora</cfif>
                                </a>
                            <cfelse>
                                <a class="account-action" href="/eventos/">Ver eventos</a>
                            </cfif>
                        </li>
                        <li<cfif VARIABLES.businessHomeMarketingStarted> class="is-complete"</cfif>>
                            <span aria-hidden="true"><cfif VARIABLES.businessHomeMarketingStarted>✓<cfelse>3</cfif></span>
                            <div><h3>Divulgação e vendas</h3>
                                <p><cfif VARIABLES.businessHomeMarketingStarted>A conta já tem campanhas ou vouchers resgatados.<cfelse>Consulte as opções de publicidade e acompanhe as inscrições.</cfif></p>
                            </div>
                            <div class="dashboard-actions">
                                <a class="account-action<cfif VARIABLES.businessHomeContentReady AND NOT VARIABLES.businessHomeMarketingStarted> is-primary</cfif>" href="/ads/">Publicidade</a>
                                <a class="account-action" href="/inscricoes/">Inscrições</a>
                            </div>
                        </li>
                    </ol>
                </div>
            </section>

            <section role="tabpanel" id="provas" aria-labelledby="tab-provas" tabindex="0" class="account-provas">
                <div class="account-section">
                    <div class="account-heading"><h2>Próximas provas</h2><a href="/eventos/">Ver eventos ↗</a></div>
                    <cfif qBusinessHomeUpcomingEvents.recordcount>
                        <ul class="dashboard-list" id="businessHomeUpcomingList">
                            <cfoutput query="qBusinessHomeUpcomingEvents">
                                <li class="dashboard-list-item">
                                    <span class="account-label is-success">#encodeForHTML(qBusinessHomeUpcomingEvents.status_vinculo)#</span>
                                    <h3>#encodeForHTML(qBusinessHomeUpcomingEvents.nome_evento)#</h3>
                                    <p>#dateFormat(qBusinessHomeUpcomingEvents.data_inicial, "dd/mm/yyyy")#
                                        <cfif len(trim(qBusinessHomeUpcomingEvents.cidade)) OR len(trim(qBusinessHomeUpcomingEvents.estado))>
                                            · #encodeForHTML(qBusinessHomeUpcomingEvents.cidade)#<cfif len(trim(qBusinessHomeUpcomingEvents.estado))>/#encodeForHTML(qBusinessHomeUpcomingEvents.estado)#</cfif>
                                        </cfif>
                                    </p>
                                    <div class="dashboard-actions">
                                        <a class="account-action" href="/eventos/?id_evento=#qBusinessHomeUpcomingEvents.id_evento#"><cfif VARIABLES.businessHomeViewer>Ver prova<cfelse>Editar prova</cfif></a>
                                        <a class="account-action" href="/ads/"><cfif VARIABLES.businessHomeViewer>Publicidade<cfelse>Nova campanha</cfif></a>
                                    </div>
                                </li>
                            </cfoutput>
                        </ul>
                        <cfif qBusinessHomeUpcomingEvents.recordcount GT 2>
                            <button class="dashboard-list-toggle" type="button" data-business-list-toggle="businessHomeUpcomingList" aria-controls="businessHomeUpcomingList" aria-expanded="false" hidden>Ver mais</button>
                        </cfif>
                    <cfelse>
                        <p>Nenhuma prova futura vinculada a esta conta.</p>
                    </cfif>
                </div>
                <div class="account-section">
                    <div class="account-heading"><h2>Conteúdo pendente</h2><a href="/portal/conteudo/">Ver conteúdo ↗</a></div>
                    <cfif qBusinessHomeContentAttention.recordcount>
                        <ul class="dashboard-list" id="businessHomeContentList">
                            <cfoutput query="qBusinessHomeContentAttention">
                                <li class="dashboard-list-item">
                                    <span class="account-label is-warning">#numberFormat(qBusinessHomeContentAttention.missing_count, "9")# <cfif qBusinessHomeContentAttention.missing_count EQ 1>campo pendente<cfelse>campos pendentes</cfif></span>
                                    <h3>#encodeForHTML(qBusinessHomeContentAttention.nome_evento)#</h3>
                                    <ul class="account-missing">
                                        <cfif NOT val(qBusinessHomeContentAttention.has_descricao)><li>Descrição</li></cfif>
                                        <cfif NOT val(qBusinessHomeContentAttention.has_inscricao)><li>Inscrição</li></cfif>
                                        <cfif NOT val(qBusinessHomeContentAttention.has_categorias)><li>Categorias</li></cfif>
                                        <cfif NOT val(qBusinessHomeContentAttention.has_organizador)><li>Organizador</li></cfif>
                                        <cfif NOT val(qBusinessHomeContentAttention.has_local)><li>Local</li></cfif>
                                        <cfif NOT val(qBusinessHomeContentAttention.has_imagem)><li>Imagem</li></cfif>
                                    </ul>
                                    <div class="dashboard-actions">
                                        <a class="account-action" href="/eventos/?id_evento=#qBusinessHomeContentAttention.id_evento#"><cfif VARIABLES.businessHomeViewer>Ver prova<cfelse>Atualizar prova</cfif></a>
                                    </div>
                                </li>
                            </cfoutput>
                        </ul>
                        <cfif qBusinessHomeContentAttention.recordcount GT 2>
                            <button class="dashboard-list-toggle" type="button" data-business-list-toggle="businessHomeContentList" aria-controls="businessHomeContentList" aria-expanded="false" hidden>Ver mais</button>
                        </cfif>
                    <cfelse>
                        <p>Nenhuma pendência de conteúdo nas próximas provas.</p>
                    </cfif>
                </div>
            </section>

            <section role="tabpanel" id="campanhas" aria-labelledby="tab-campanhas" tabindex="0" class="account-section">
                <div class="account-heading">
                    <h2>Campanhas de eventos</h2>
                    <div class="dashboard-actions">
                        <a class="account-action is-primary" href="/ads/"><cfif VARIABLES.businessHomeViewer>Publicidade<cfelse>Nova campanha</cfif></a>
                        <a class="account-action" href="/cupons-rr/">Cupons</a>
                    </div>
                </div>
                <p>Eventos e banners compartilham o saldo da conta. Cada campanha tem seu próprio limite de investimento.</p>
                <dl class="account-budgets">
                    <cfoutput>
                        <div><dt>Crédito disponível</dt><dd>#lsCurrencyFormat(VARIABLES.businessHomeSaldoAds,"local","pt_BR")#</dd></div>
                        <div><dt>Orçamento planejado</dt><dd>#lsCurrencyFormat(VARIABLES.businessHomeAdsBudgetTotal,"local","pt_BR")#</dd></div>
                        <div><dt>Limite diário ativo</dt><dd><cfif VARIABLES.businessHomeAdsAtivos EQ 0>Sem campanhas ativas<cfelseif VARIABLES.businessHomeAdsDailyLimit EQ 0>Sem limite diário<cfelse>#lsCurrencyFormat(VARIABLES.businessHomeAdsDailyLimit,"local","pt_BR")#</cfif></dd></div>
                    </cfoutput>
                </dl>
                <cfif qBusinessHomeAdCampaigns.recordcount>
                    <table class="account-campaigns" role="table" aria-label="Resumo das campanhas de eventos">
                        <thead role="rowgroup">
                            <tr role="row">
                                <th scope="col">Campanha</th><th scope="col">Status</th><th scope="col">Período</th>
                                <th scope="col"><abbr title="Custo por clique">CPC</abbr></th>
                                <th scope="col">Limite diário</th><th scope="col">Orçamento total</th><th scope="col">Ações</th>
                            </tr>
                        </thead>
                        <tbody role="rowgroup">
                            <cfoutput query="qBusinessHomeAdCampaigns">
                                <cfset VARIABLES.businessHomeAdStatusClass = ""/>
                                <cfset VARIABLES.businessHomeAdStatusLabel = "Status " & qBusinessHomeAdCampaigns.status/>
                                <cfif qBusinessHomeAdCampaigns.status EQ "ACTIVE">
                                    <cfset VARIABLES.businessHomeAdStatusClass = "is-success"/>
                                    <cfset VARIABLES.businessHomeAdStatusLabel = "Ativa"/>
                                <cfelseif qBusinessHomeAdCampaigns.status EQ "PAUSED">
                                    <cfset VARIABLES.businessHomeAdStatusLabel = "Pausada"/>
                                <cfelseif qBusinessHomeAdCampaigns.status EQ "ENDED">
                                    <cfset VARIABLES.businessHomeAdStatusLabel = "Finalizada"/>
                                </cfif>
                                <cfif qBusinessHomeAdCampaigns.status EQ "DRAFT"><cfset VARIABLES.businessHomeAdStatusLabel = "Rascunho"/></cfif>
                                <cfif qBusinessHomeAdCampaigns.status EQ "ACTIVE" AND qBusinessHomeAdCampaigns.budget_exhausted><cfset VARIABLES.businessHomeAdStatusClass = "is-warning"/><cfset VARIABLES.businessHomeAdStatusLabel = "Orçamento esgotado"/></cfif>
                                <cfset VARIABLES.businessHomeAdPeriod = "Sem período"/>
                                <cfif isDate(qBusinessHomeAdCampaigns.inicio_ad) AND isDate(qBusinessHomeAdCampaigns.final_ad)>
                                    <cfset VARIABLES.businessHomeAdPeriod = dateFormat(qBusinessHomeAdCampaigns.inicio_ad, "dd/mm/yyyy") & " a " & dateFormat(qBusinessHomeAdCampaigns.final_ad, "dd/mm/yyyy")/>
                                <cfelseif isDate(qBusinessHomeAdCampaigns.inicio_ad)>
                                    <cfset VARIABLES.businessHomeAdPeriod = "Desde " & dateFormat(qBusinessHomeAdCampaigns.inicio_ad, "dd/mm/yyyy")/>
                                <cfelseif isDate(qBusinessHomeAdCampaigns.final_ad)>
                                    <cfset VARIABLES.businessHomeAdPeriod = "Até " & dateFormat(qBusinessHomeAdCampaigns.final_ad, "dd/mm/yyyy")/>
                                </cfif>
                                <cfset VARIABLES.businessHomeAdManageUrl = "/ads/?view=campaigns&amp;status=" & (qBusinessHomeAdCampaigns.status EQ "ENDED" ? "ended" : (qBusinessHomeAdCampaigns.status EQ "DRAFT" ? "draft" : "ongoing")) & "&amp;manage=" & urlEncodedFormat(qBusinessHomeAdCampaigns.id_ad_evento) & "##campaign-" & qBusinessHomeAdCampaigns.id_ad_evento/>
                                <tr role="row">
                                    <td role="cell"><a href="#VARIABLES.businessHomeAdManageUrl#">#encodeForHTML(qBusinessHomeAdCampaigns.nome_evento)#</a></td>
                                    <td role="cell"><span class="account-label #VARIABLES.businessHomeAdStatusClass#">#encodeForHTML(VARIABLES.businessHomeAdStatusLabel)#</span></td>
                                    <td role="cell" data-label="Período">#encodeForHTML(VARIABLES.businessHomeAdPeriod)#</td>
                                    <td role="cell" data-label="CPC">#lsCurrencyFormat(val(qBusinessHomeAdCampaigns.cpc_max),"local","pt_BR")#</td>
                                    <td role="cell" data-label="Limite diário"><cfif isNumeric(qBusinessHomeAdCampaigns.limite_diario)>#lsCurrencyFormat(qBusinessHomeAdCampaigns.limite_diario,"local","pt_BR")#<cfelse>Sem limite diário</cfif></td>
                                    <td role="cell" data-label="Orçamento total">#lsCurrencyFormat(val(qBusinessHomeAdCampaigns.limite_ad),"local","pt_BR")#</td>
                                    <td role="cell"><a class="account-action" href="#VARIABLES.businessHomeAdManageUrl#"><cfif VARIABLES.businessHomeViewer>Consultar<cfelse>Gerenciar</cfif></a></td>
                                </tr>
                            </cfoutput>
                        </tbody>
                    </table>
                <cfelse>
                    <p>Nenhuma campanha encontrada para os eventos vinculados.</p>
                </cfif>
            </section>
            <script src="/assets/js/runpro-home-account.js?v=20261206" defer></script>
        </cfif>
    </section>
<cfelseif len(VARIABLES.businessHomeDashboardError)>
    <div class="alert alert-warning" role="alert">
        Não foi possível carregar o resumo da conta agora. Atualize a página para tentar novamente.
    </div>
</cfif>
