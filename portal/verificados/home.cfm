<cfprocessingdirective pageencoding="utf-8"/>
<cfif NOT structKeyExists(VARIABLES,"verifiedContributors") OR NOT VARIABLES.requireAdminAllowed><cfheader statuscode="403"/><cfabort/></cfif>
<link rel="stylesheet" href="/assets/css/business-ui.css?v=20261229-1"/>
<link rel="stylesheet" href="/portal/verificados/verified.css?v=20261229-1"/>
<cfif NOT verifiedContributors><link rel="stylesheet" href="/assets/css/verified-grant.css?v=20261229-1"/></cfif>
<section class="business-page verified-page" aria-labelledby="verified-title">
    <nav class="verified-tabs badge-sections" aria-label="Gerenciar selos">
        <a href="/portal/verificados/" <cfif NOT verifiedContributors>aria-current="page"</cfif>>Atletas Verificados</a>
        <a href="/portal/verificados/?aba=colaboradores" <cfif verifiedContributors>aria-current="page"</cfif>>Atletas Colaboradores</a>
    </nav>
<cfif verifiedContributors>
    <cfinclude template="colaboradores.cfm"/>
<cfelseif verifiedGrantSearch>
    <cfoutput>
    <header class="verified-heading">
        <div>
            <p class="verified-eyebrow">ATLETA VERIFICADO</p>
            <h1 id="verified-title">Conceder selo grátis</h1>
            <p class="text-muted">Encontre o perfil de atleta, inclusive se nunca teve o selo. A cortesia é permanente e exige um motivo.</p>
        </div>
        <a class="btn btn-sm btn-outline-secondary" href="/portal/verificados/">Voltar aos verificados</a>
    </header>
    <form class="business-panel verified-filters verified-filter-main rr-verified-search" method="get" action="/portal/verificados/" role="search">
        <input type="hidden" name="aba" value="conceder"/>
        <div>
            <label for="grant-athlete">Buscar em todos os atletas</label>
            <input class="form-control" id="grant-athlete" type="search" name="user_busca" required maxlength="120" value="#encodeForHTMLAttribute(grantSearch)#" placeholder="Nome, @usuário, e-mail ou ID"/>
        </div>
        <button type="submit" class="btn btn-warning">Buscar</button>
        <cfif len(grantSearch)><a href="/portal/verificados/?aba=conceder" class="btn btn-outline-secondary">Limpar</a></cfif>
    </form>
    <cfif len(grantSearch)>
        <section class="business-panel rr-verified-results" aria-label="Resultado da busca">
            <cfloop array="#grantResults.rows#" index="grantMatch">
                <article>
                    <div>
                        <a class="verified-person" href="#encodeForHTMLAttribute(verifiedProfileUrl(grantMatch))#" target="_blank" rel="noopener">#encodeForHTML(grantMatch.name)# ↗</a>
                        <small class="verified-email"><cfif len(grantMatch.tag)>@#encodeForHTML(grantMatch.tag)# · </cfif>Perfil #grantMatch.profile_id# · Usuário #grantMatch.user_id#</small>
                        <small class="verified-email">#encodeForHTML(grantMatch.email)#</small>
                    </div>
                    <span><cfif grantMatch.permanent>Verificado sem vencimento<cfelseif grantMatch.active>Verificação com prazo<cfelse>Sem selo ativo</cfif></span>
                    <a class="btn btn-sm #grantMatch.active ? 'btn-outline-secondary' : 'btn-warning'#" href="/portal/verificados/?page_id=#grantMatch.profile_id###detalhes">#grantMatch.active ? 'Ver origens' : 'Selecionar atleta'#<span class="visually-hidden"> · #encodeForHTML(grantMatch.name)#</span></a>
                </article>
            </cfloop>
            <cfif NOT arrayLen(grantResults.rows)><p class="verified-empty mb-0">Nenhum atleta encontrado. Confira o nome, @usuário, e-mail ou ID.</p></cfif>
        </section>
        <cfif grantPage GT 1 OR grantResults.hasNext>
            <nav class="verified-pagination" aria-label="Páginas de atletas"><span>Página #grantPage#</span><div>
                <cfif grantPage GT 1><a class="btn btn-outline-secondary btn-sm" href="#encodeForHTMLAttribute(grantSearchUrl & (grantPage-1))#">Anterior</a></cfif>
                <cfif grantResults.hasNext><a class="btn btn-outline-secondary btn-sm" href="#encodeForHTMLAttribute(grantSearchUrl & (grantPage+1))#">Próxima</a></cfif>
            </div></nav>
        </cfif>
    </cfif>
    </cfoutput>
<cfelse>
<cfset verifiedSelectionCategories=verifiedService.selectionCategories()/>
<cfoutput>
    <script src="/portal/verificados/verified.js?v=20261124" defer></script>
    <header class="verified-heading">
        <div><p class="verified-eyebrow">PORTAL · ROAD RUNNERS</p><h1 id="verified-title">Selos verificados</h1><p class="text-muted">Veja por que cada pessoa tem o selo, até quando ele vale e o histórico de cada origem.</p></div>
        <div class="d-flex align-items-center flex-wrap gap-2">
            <a class="btn btn-warning btn-sm rr-verified-start" href="/portal/verificados/?aba=conceder&amp;user_busca=#encodeForHTMLAttribute(urlEncodedFormat(verifiedFilters.search))#">Conceder selo grátis</a>
            <a class="btn btn-outline-secondary btn-sm" href="/portal/audiencia/?dias=7&amp;pagina=verified##audience-acquisition">Ver audiência da oferta</a>
            <span class="verified-readonly">Classificar um motivo não altera o selo</span>
        </div>
    </header>
    <cfif len(verifiedError)><div class="alert alert-danger" role="alert">#encodeForHTML(verifiedError)#</div></cfif>
    <cfif verifiedQuickCount GT 0 AND NOT len(verifiedError)><div class="alert alert-success" role="status">#verifiedQuickCount# <cfif verifiedQuickCount EQ 1>pessoa classificada<cfelse>pessoas classificadas</cfif>. Quem já tem motivo registrado saiu da fila “A classificar”.</div></cfif>
    <cfif verifiedSaved><div class="alert alert-success" role="status">Motivo registrado. A validade e os benefícios do selo foram preservados.</div></cfif>
    <section class="business-panel verified-sales-summary" aria-labelledby="direct-sales-title">
        <div>
            <h2 id="direct-sales-title">Atleta Verificado · vendas diretas</h2>
            <p>Compras e renovações do produto avulso. VIP do Todo Santo Dia e pedidos estornados ficam fora destes totais.</p>
        </div>
        <dl class="verified-sales-totals">
            <div><dt>Vendas pagas</dt><dd>#verifiedData.totals.direct_sales#</dd></div>
            <div><dt>Compradores</dt><dd>#verifiedData.totals.direct_buyers#</dd></div>
            <div><dt>Valor das vendas</dt><dd>R$ #lsNumberFormat(verifiedData.totals.direct_amount_cents / 100, ',0.00', 'pt_BR')#</dd></div>
        </dl>
        <a class="btn btn-warning btn-sm" href="/portal/verificados/?filter_origin=direct_buyer&amp;filter_status=all##lista-motivos">Ver pagantes</a>
    </section>
    <div class="business-kpi-grid verified-kpis" aria-label="Resumo geral dos selos">
        <a class="business-kpi" href="#encodeForHTMLAttribute(verifiedUrl({filter_evidence='',filter_status='active',filter_origin='',pagina=1,user_busca=''}))#"><small>Selos ativos</small><strong>#verifiedData.totals.active#</strong></a>
        <a class="business-kpi" href="#encodeForHTMLAttribute(verifiedUrl({filter_evidence='',filter_status='active',filter_origin='manual',pagina=1,user_busca=''}))#"><small>Sem vencimento</small><strong>#verifiedData.totals.permanent#</strong></a>
        <div class="business-kpi"><small>Ativos com prazo</small><strong>#verifiedData.totals.annual#</strong></div>
        <a class="business-kpi verified-kpi-attention" href="#encodeForHTMLAttribute(verifiedUrl({filter_evidence='',filter_status='unclassified',filter_origin='',pagina=1,user_busca=''}))#"><small>Motivo a classificar</small><strong>#verifiedData.totals.unclassified#</strong></a>
    </div>
    <nav class="verified-tabs" aria-label="Situação do selo">
        <cfloop array="#[{key='active',label='Ativos'},{key='unclassified',label='A classificar'},{key='divergent',label='Divergências VIP (' & verifiedData.totals.divergent & ')'},{key='reconcile',label='Conferir VIP'},{key='inactive',label='Inativos'},{key='revoked',label='Revogados'},{key='all',label='Todos / histórico'}]#" index="tabItem">
            <cfset tabFilters={filter_status=tabItem.key,filter_evidence='',pagina=1,page_id=''}/>
            <cfif tabItem.key EQ "revoked"><cfset tabFilters.filter_origin=""/></cfif>
            <a <cfif verifiedFilters.status EQ tabItem.key>aria-current="page"</cfif> href="#encodeForHTMLAttribute(verifiedUrl(tabFilters))#">#tabItem.label#</a>
        </cfloop>
    </nav>
    <cfif verifiedFilters.status EQ 'unclassified'>
        <section class="business-panel verified-evidence-overview" aria-labelledby="evidence-title">
            <h2 id="evidence-title">Informações para revisar os #verifiedData.totals.unclassified# pendentes</h2>
            <p class="text-muted">O motivo original destas concessões ainda não foi registrado. Os grupos abaixo ajudam a investigar; uma pessoa pode aparecer em vários deles.</p>
            <nav class="verified-evidence-filters" aria-label="Filtrar informações dos pendentes">
                <a <cfif NOT len(verifiedFilters.evidence)>aria-current="page"</cfif> href="#encodeForHTMLAttribute(verifiedUrl({filter_evidence='',pagina=1,page_id='',user_busca='',filter_origin='',filter_desafio='',filter_produto='',filter_admin='',filter_dev='',filter_partner=''}))#"><strong>#verifiedData.totals.unclassified#</strong> Todos os pendentes</a>
                <cfloop list="vip_unconfirmed,historic_vip,basic,none,bio,social" index="evidenceKey">
                    <a <cfif verifiedFilters.evidence EQ evidenceKey>aria-current="page"</cfif> href="#encodeForHTMLAttribute(verifiedUrl({filter_evidence=evidenceKey,pagina=1,page_id='',user_busca='',filter_origin='',filter_desafio='',filter_produto='',filter_admin='',filter_dev='',filter_partner=''}))#"><strong>#verifiedData.totals['pending_' & evidenceKey]#</strong> #encodeForHTML(verifiedEvidence[evidenceKey])#</a>
                </cfloop>
            </nav>
            <p class="small text-muted">VIP do Desafio 365 é histórico, sem comprovação de VIP vigente no Todo Santo Dia. A Básica não inclui selo. Inscrição sem confirmação não comprova pagamento.</p>
        </section>
    </cfif>
    <cfif verifiedFilters.status EQ 'reconcile'><div class="alert alert-warning" role="status">O vínculo VIP está identificado. Falta conciliar o pagamento e a validade com o histórico do selo. O status confirmado do cadastro, sozinho, não comprova pagamento vigente; pode haver estorno. Os selos atuais foram preservados.</div></cfif>
    <cfif verifiedFilters.status EQ 'divergent'><div class="alert alert-warning" role="status">Estes cadastros VIP apresentam divergência na consulta à Pagar.me. Foram separados para revisão e ficaram fora da conciliação. Seus selos e validades foram preservados.</div></cfif>
    <form method="get" action="/portal/verificados/" class="business-panel verified-filters">
        <input type="hidden" name="filter_evidence" value="#encodeForHTMLAttribute(verifiedFilters.evidence)#"/>
        <input type="hidden" name="filter_status" value="#encodeForHTMLAttribute(verifiedFilters.status)#"/>
        <div class="verified-filter-main">
            <div><label for="verified-search">Buscar pessoa</label><input class="form-control" id="verified-search" name="user_busca" value="#encodeForHTMLAttribute(verifiedFilters.search)#" placeholder="Nome, e-mail, perfil ou ID" maxlength="120"/></div>
            <div><label for="verified-origin">Origem ou motivo</label><select id="verified-origin" class="form-select" name="filter_origin"><option value="">Todas as origens</option>
                <cfloop array="#[['direct_buyer','Atleta Verificado · compra direta paga'],['manual','Concessão permanente'],['vip','Todo Santo Dia · VIP ativo'],['registered_vip','Todo Santo Dia · VIP/upgrade confirmado no cadastro'],['upgrade','Todo Santo Dia · Upgrade VIP ativo'],['annual','Atleta Verificado · vigência anual ativa'],['refunded','Com estorno no histórico'],['elite','Atleta de elite'],['influencer','Influencer / criador'],['imprensa','Imprensa'],['parceiro','Parceiro'],['equipe','Equipe'],['cortesia','Cortesia'],['outro','Outro motivo'],['nao_informado','Motivo não informado']]#" index="optionItem"><option value="#optionItem[1]#" <cfif verifiedFilters.origin EQ optionItem[1]>selected</cfif>>#optionItem[2]#</option></cfloop>
            </select></div>
            <button class="btn btn-warning" type="submit">Filtrar</button><a class="btn btn-outline-secondary" href="/portal/verificados/">Limpar</a>
        </div>
        <details class="verified-advanced" <cfif len(verifiedFilters.desafio) OR len(verifiedFilters.produto) OR verifiedFilters.admin OR verifiedFilters.dev OR verifiedFilters.partner>open</cfif>><summary>Filtros de cadastro</summary>
            <p class="text-muted small">VIP e upgrade confirmados no Todo Santo Dia identificam um vínculo com o selo. Outros cadastros e permissões de conta não comprovam esse vínculo.</p>
            <div class="verified-filter-main"><div><label for="filter-desafio">Desafio</label><input class="form-control" id="filter-desafio" name="filter_desafio" value="#encodeForHTMLAttribute(verifiedFilters.desafio)#"/></div>
                <div><label for="filter-produto">Produto no cadastro</label><select id="filter-produto" name="filter_produto" class="form-select"><option value="">Todos</option><cfloop query="qVerifiedChallengeProducts"><option value="#encodeForHTMLAttribute(qVerifiedChallengeProducts.produto)#" <cfif verifiedFilters.produto EQ qVerifiedChallengeProducts.produto>selected</cfif>>#encodeForHTML(qVerifiedChallengeProducts.desafio & ' · ' & qVerifiedChallengeProducts.nome_produto)#</option></cfloop></select></div>
                <div><label for="filter-logic">Combinação</label><select id="filter-logic" name="filter_logic" class="form-select"><option value="any" <cfif verifiedFilters.logic EQ 'any'>selected</cfif>>Qualquer regra</option><option value="all" <cfif verifiedFilters.logic EQ 'all'>selected</cfif>>Todas as regras</option></select></div>
            </div>
            <div class="verified-flags"><cfloop array="#[['admin','Administrador'],['dev','Desenvolvedor'],['partner','Parceiro no cadastro']]#" index="flagItem"><label><input type="checkbox" name="filter_#flagItem[1]#" value="true" <cfif verifiedFilters[flagItem[1]]>checked</cfif>/> #flagItem[2]#</label></cfloop></div>
        </details>
    </form>
    </cfoutput>
    <cfif structKeyExists(verifiedDetail,"profile")>
        <cfoutput>
        <cfset selectedProfile=verifiedDetail.profile/>
        <cfset revocation=verifiedDetail.revocation/>
        <article class="business-panel verified-detail" id="detalhes" aria-labelledby="verified-detail-title">
            <cfif verifiedRevoked><div class="alert alert-success" role="status">Selo de Atleta Verificado revogado. A alteração foi registrada no histórico do perfil.</div></cfif>
            <cfif verifiedGranted><div class="alert alert-success" role="status">Selo de Atleta Verificado concedido gratuitamente. A cortesia e o motivo foram registrados no histórico.</div></cfif>
            <div class="verified-detail-heading"><div><p class="verified-eyebrow">ORIGENS DO SELO · PERFIL #selectedProfile.profile_id#</p><h2 id="verified-detail-title">#encodeForHTML(selectedProfile.name)#</h2>
                <p><cfif selectedProfile.permanent><span class="verified-pill">Sem vencimento</span><cfelseif selectedProfile.active><span class="verified-pill">Ativo até #selectedProfile.valid_until#</span><cfelse><span class="verified-pill is-muted">Selo inativo</span></cfif> <a href="#encodeForHTMLAttribute(verifiedProfileUrl(selectedProfile))#" target="_blank" rel="noopener">Abrir perfil ↗</a></p></div>
                <div class="d-flex flex-wrap gap-2">
                    <a class="btn btn-outline-warning" href="/portal/verificados/?aba=colaboradores&amp;user_busca=#selectedProfile.profile_id#">Gerenciar selo de colaborador</a>
                    <a class="btn btn-outline-secondary" href="#encodeForHTMLAttribute(verifiedUrl())#">Fechar detalhes</a>
                </div></div>
            <cfif arrayLen(verifiedDetail.vipReview)><div class="alert alert-warning"><strong>Revisão VIP pendente</strong><p>#encodeForHTML(verifiedReviewReasons[verifiedDetail.vipReview[1].reason_code] ?: 'Divergência financeira a revisar')#.</p><p>Este perfil ficou fora da conciliação. O selo anterior foi preservado.</p></div></cfif>
            <cfif revocation.eligible>
                <details class="verified-revoke">
                    <summary class="btn btn-sm btn-outline-danger"><span>Revogar selo</span><span>Cancelar</span></summary>
                    <form method="post" action="#encodeForHTMLAttribute(verifiedUrl({page_id=selectedProfile.profile_id}))#">
                        <input type="hidden" name="verified_action" value="revoke_permanent"/>
                        <input type="hidden" name="verified_csrf" value="#encodeForHTMLAttribute(verifiedCsrf)#"/>
                        <input type="hidden" name="profile_id" value="#selectedProfile.profile_id#"/>
                        <input type="hidden" name="revoke_token" value="#encodeForHTMLAttribute(revocation.signature)#"/>
                        <h3>Revogar o selo de #encodeForHTML(selectedProfile.name)#?</h3>
                        <p>O perfil perderá a verificação permanente e os benefícios vinculados a ela. Os demais selos serão mantidos.</p>
                        <label for="verified-revoke-reason">Motivo da revogação</label>
                        <textarea id="verified-revoke-reason" class="form-control" name="reason" rows="3" minlength="5" maxlength="1000" required aria-describedby="verified-revoke-hint"></textarea>
                        <small id="verified-revoke-hint" class="verified-email">Use de 5 a 1.000 caracteres. O motivo e seu nome ficarão no histórico administrativo.</small>
                        <label class="verified-revoke-confirm"><input type="checkbox" name="confirm_revoke" value="1" required/>
                            <span>Confirmo a revogação para o perfil #selectedProfile.profile_id#<cfif len(selectedProfile.tag)> (@#encodeForHTML(selectedProfile.tag)#)</cfif>.</span>
                        </label>
                        <button type="submit" class="btn btn-danger btn-sm">Confirmar revogação</button>
                    </form>
                </details>
            <cfelseif selectedProfile.active>
                <p class="verified-protection"><strong>Revogação bloqueada.</strong> #encodeForHTML(revocation.blocked)#</p>
            </cfif>
            </cfoutput>
            <cfset verifiedGrantPanel={status=revocation,profileId=selectedProfile.profile_id,name=selectedProfile.name,
                tag=selectedProfile.tag,linkedUserId=0,token=verifiedCsrf,url=verifiedUrl({page_id=selectedProfile.profile_id}),
                showHistory=verifiedGranted OR verifiedRevoked OR NOT selectedProfile.active}/>
            <cfinclude template="../../includes/estrutura/verified_grant.cfm"/>
            <cfoutput>
            <div class="verified-source-grid">
                <cfloop array="#verifiedDetail.sources#" index="sourceItem">
                    <section class="verified-source"><h3>#encodeForHTML(verifiedOrigins[sourceItem.kind])#</h3>
                        <cfif sourceItem.kind EQ 'annual' AND sourceItem.direct_sale><p class="verified-direct-order">Venda direta confirmada</p></cfif>
                        <p><span class="verified-pill <cfif NOT sourceItem.active>is-muted</cfif>"><cfif sourceItem.active>Origem ativa<cfelseif sourceItem.scheduled>Vigência futura<cfelseif sourceItem.source_state EQ 'paid'>Fora do período de validade<cfelse>#encodeForHTML(verifiedStates[sourceItem.source_state] ?: sourceItem.source_state)#</cfif></span></p>
                        <cfif sourceItem.kind EQ 'manual'><cfif verifiedDetail.current.category EQ 'nao_informado' AND arrayLen(verifiedDetail.registrations)><p>Vínculo Todo Santo Dia identificado no cadastro.</p><p class="text-muted">A concessão permanente está preservada. Os registros VIP e a conciliação aparecem abaixo.</p><cfelse><p>#encodeForHTML(verifiedCategories[verifiedDetail.current.category])#</p><p class="text-muted">#encodeForHTML(len(verifiedDetail.current.reason) ? verifiedDetail.current.reason : 'A concessão existe, mas o motivo não foi registrado no histórico disponível.')#</p></cfif>
                        <cfelse><dl><cfif sourceItem.kind EQ 'annual' AND len(sourceItem.buyer_name)><dt>Comprador</dt><dd>#encodeForHTML(sourceItem.buyer_name)#</dd></cfif><dt>Pagamento</dt><dd>#encodeForHTML(len(sourceItem.paid_at) ? sourceItem.paid_at : 'Ainda não confirmado')#</dd><dt>Valor</dt><dd>R$ #replace(numberFormat(sourceItem.amount_cents/100,'0.00'),'.',',')#</dd><cfif sourceItem.kind EQ 'annual' AND len(sourceItem.starts_at)><dt>Início da vigência</dt><dd>#encodeForHTML(sourceItem.starts_at)#</dd></cfif><dt>Válido até</dt><dd>#encodeForHTML(len(sourceItem.ends_at) ? sourceItem.ends_at : 'Ainda não concedida')#</dd><dt>Pedido</dt><dd class="verified-order">#encodeForHTML(len(sourceItem.order_id) ? sourceItem.order_id : 'Ainda não criado')#</dd></dl><cfif sourceItem.source_state EQ 'refunded'><p class="text-muted small">Este pagamento foi estornado e não mantém o selo ativo.</p></cfif></cfif>
                    </section>
                </cfloop>
                <cfif NOT arrayLen(verifiedDetail.sources) AND NOT arrayLen(revocation.history)><p class="text-muted">Não há concessão ou compra de selo registrada para este perfil.</p></cfif>
            </div>
            <cfif arrayLen(verifiedDetail.registrations)>
                <section class="verified-classification" aria-label="Vínculos confirmados no cadastro"><h3>Vínculos Todo Santo Dia</h3>
                    <div class="verified-source-grid"><cfloop array="#verifiedDetail.registrations#" index="registrationItem"><section class="verified-source">
                        <h3>Todo Santo Dia · <cfif registrationItem.product_code EQ 'todosantodiaupg'>Upgrade VIP<cfelse>VIP</cfif></h3>
                        <p><span class="verified-pill">Confirmado no cadastro</span></p>
                        <p class="text-muted">Cadastro em #encodeForHTML(registrationItem.registered_at)#. Esta data não é a data do pagamento.</p>
                        <cfif registrationItem.reconciled><p>Pagamento registrado no histórico do selo. Confira a situação e a validade nas origens acima.</p><cfelse><p class="verified-pending">Conferir pagamento e validade: este vínculo ainda não foi conciliado com o histórico do selo.</p></cfif>
                        <cfif registrationItem.cancellation_note><p class="alert alert-warning">Há anotação de cancelamento ou estorno no cadastro. Revisar antes de conceder prazo.</p></cfif>
                        <cfif len(registrationItem.order_ref)><p class="verified-order">Referência no cadastro: #encodeForHTML(registrationItem.order_ref)#</p></cfif>
                    </section></cfloop></div>
                </section>
            </cfif>
            <section class="verified-classification"><h3>Informações para a revisão</h3><cfset verifiedContext=verifiedDetail.context/><cfinclude template="evidence.cfm"/></section>
            <cfif selectedProfile.permanent>
                <details class="verified-classification" <cfif (verifiedDetail.current.category EQ 'nao_informado' AND NOT arrayLen(verifiedDetail.registrations)) OR len(verifiedError)>open</cfif>><summary>Classificar a concessão permanente</summary>
                    <p class="text-muted">Registre aqui outro motivo de concessão, quando houver. Os vínculos VIP/upgrade e seus pagamentos aparecem separadamente.</p>
                    <cfif verifiedData.ready>
                        <form method="post" action="#encodeForHTMLAttribute(verifiedUrl({page_id=selectedProfile.profile_id}))#">
                            <input type="hidden" name="verified_action" value="classify"/><input type="hidden" name="verified_csrf" value="#encodeForHTMLAttribute(verifiedCsrf)#"/><input type="hidden" name="profile_id" value="#selectedProfile.profile_id#"/><input type="hidden" name="revision" value="#verifiedDetail.current.revision#"/>
                            <label for="classification-category">Motivo da concessão</label><select name="category" id="classification-category" class="form-select" required><cfloop list="nao_informado,#verifiedSelectionCategories#" index="categoryKey"><option value="#categoryKey#" <cfif verifiedDetail.current.category EQ categoryKey>selected</cfif>>#encodeForHTML(verifiedCategories[categoryKey])#</option></cfloop></select>
                            <label for="classification-reason">Detalhes e referência</label><textarea id="classification-reason" name="reason" class="form-control" rows="3" minlength="5" maxlength="2000" required placeholder="Ex.: imprensa — veículo ou contato que motivou a concessão.">#encodeForHTML(verifiedDetail.current.reason)#</textarea>
                            <p class="text-muted small">A anotação fica visível somente para administradores, com autor e data.</p><button type="submit" class="btn btn-warning">Salvar motivo</button>
                        </form>
                    <cfelse><p class="verified-pending">O cadastro de motivos aguarda a preparação do banco. A consulta de origens e validades já está disponível.</p></cfif>
                </details>
            </cfif>
            <cfif arrayLen(verifiedDetail.history)><details class="verified-classification"><summary>Histórico de classificação (#arrayLen(verifiedDetail.history)#)</summary><ol class="verified-audit"><cfloop array="#verifiedDetail.history#" index="auditItem"><li><strong>#encodeForHTML(verifiedCategories[auditItem.category])#</strong><p>#encodeForHTML(auditItem.reason)#</p><small>#encodeForHTML(auditItem.actor)# · #auditItem.recorded_at#</small></li></cfloop></ol></details></cfif>
        </article>
        </cfoutput>
    </cfif>
    <cfoutput>
    <cfif verifiedFilters.status NEQ 'unclassified' AND verifiedData.totals.unclassified GT 0><p class="verified-cleanup-link"><a href="#encodeForHTMLAttribute(verifiedUrl({filter_evidence='',filter_status='unclassified',filter_origin='',pagina=1,user_busca=''}))#">Classificar os #verifiedData.totals.unclassified# motivos pendentes →</a></p></cfif>
    <cfif verifiedData.totals.unclassified GT 0>
        <form id="verified-bulk-form" class="business-panel verified-quick-panel" method="post" action="#encodeForHTMLAttribute(verifiedUrl({page_id=''}))#" data-quick-form>
            <input type="hidden" name="verified_action" value="quick"/><input type="hidden" name="verified_csrf" value="#encodeForHTMLAttribute(verifiedCsrf)#"/>
            <div class="verified-quick-heading"><div><h2>Classificação rápida</h2><p class="text-muted">Marque as pessoas com o mesmo motivo e salve de uma vez. Apenas os perfis marcados nesta página serão classificados.</p></div><span id="verified-selected-count" role="status" aria-live="polite">0 selecionados</span></div>
            <cfif NOT verifiedData.ready><p class="verified-pending">Falta executar o SQL dos motivos no DataGrip para habilitar o salvamento.</p></cfif>
            <fieldset <cfif NOT verifiedData.ready>disabled</cfif>>
                <div class="verified-quick-fields"><div><label for="bulk-category">Motivo em comum</label><select id="bulk-category" name="category" class="form-select" required data-quick-category><option value="">Escolha o motivo</option><cfloop list="#verifiedSelectionCategories#" index="categoryKey"><option value="#categoryKey#" <cfif verifiedQuickCategory EQ categoryKey>selected</cfif>>#encodeForHTML(verifiedCategories[categoryKey])#</option></cfloop></select></div>
                <div><label for="bulk-note">Vínculo ou observação <span data-note-optional>(opcional)</span></label><input id="bulk-note" name="note" class="form-control" maxlength="1800" value="#encodeForHTMLAttribute(verifiedQuickNote)#" placeholder="Ex.: nome do veículo, canal ou parceria" data-quick-note/></div>
                <button class="btn btn-warning" type="submit" id="verified-bulk-submit">Salvar selecionados</button></div>
            </fieldset>
        </form>
    </cfif>
    <div class="verified-list-heading" id="lista-motivos"><h2><cfif verifiedFilters.origin EQ 'direct_buyer'>Pagantes do Atleta Verificado · </cfif>#verifiedData.total# <cfif verifiedData.total EQ 1>perfil encontrado<cfelse>perfis encontrados</cfif></h2><span class="text-muted small">Uma pessoa pode ter mais de uma origem ativa.</span></div>
    <div class="business-panel verified-table-wrap"><table class="table verified-table"><thead><tr><th class="verified-select-cell"><input type="checkbox" id="verified-select-all" aria-label="Selecionar todos os pendentes desta página" <cfif NOT verifiedData.ready>disabled</cfif>/></th><th>Pessoa</th><th>Origem e motivo do selo</th><th>Situação e validade</th><th><span class="visually-hidden">Detalhes</span></th></tr></thead><tbody>
        <cfloop array="#verifiedData.rows#" index="profileItem"><tr id="perfil-#profileItem.profile_id#">
            <td class="verified-select-cell"><cfif profileItem.needs_classification><label><input type="checkbox" form="verified-bulk-form" name="selection" value="#profileItem.profile_id#:#profileItem.revision#" class="verified-row-select" aria-label="Selecionar #encodeForHTMLAttribute(profileItem.name)#" <cfif NOT verifiedData.ready>disabled</cfif>/><span class="verified-mobile-label">Selecionar para classificar</span></label></cfif></td>
            <td><a class="verified-person" href="#encodeForHTMLAttribute(verifiedUrl({page_id=profileItem.profile_id}))###detalhes">#encodeForHTML(profileItem.name)#</a><small class="verified-email">#encodeForHTML(profileItem.email)#</small><small class="text-muted">Perfil #profileItem.profile_id# · Usuário #profileItem.user_id#</small>
                <cfset rowContext=verifiedData.context[profileItem.profile_id & '']/>
                <cfif len(rowContext.profile.city)><small class="verified-email">#encodeForHTML(rowContext.profile.city & ' · ' & rowContext.profile.state)#</small></cfif>
                <cfif len(rowContext.profile.bio)><p class="verified-bio-preview">#encodeForHTML(left(rowContext.profile.bio,150))#<cfif len(rowContext.profile.bio) GT 150>…</cfif><small class="verified-email text-muted">Bio informada pelo atleta</small></p></cfif>
                <cfif len(rowContext.profile.instagram)><small class="verified-email">Instagram público: #encodeForHTML(rowContext.profile.instagram)#</small></cfif>
            </td>
            <td><div class="verified-origin-list">
                <cfif NOT profileItem.active AND len(profileItem.revoked_label)>
                    <span class="verified-pill is-muted">Concessão revogada</span>
                    <small class="text-muted">#encodeForHTML(profileItem.revoked_label)#</small>
                </cfif>
                <cfif profileItem.direct_sales GT 0>
                    <div class="verified-direct-purchase">
                        <strong>Atleta Verificado · compra direta</strong>
                        <span>#profileItem.direct_sales# <cfif profileItem.direct_sales EQ 1>pedido pago<cfelse>pedidos pagos</cfif></span>
                        <span><cfif profileItem.direct_sales EQ 1>Pagamento<cfelse>Último pagamento</cfif> em #encodeForHTML(profileItem.direct_last_paid_at)# · R$ #lsNumberFormat(profileItem.direct_last_amount_cents / 100, ',0.00', 'pt_BR')#</span>
                        <cfif len(profileItem.direct_last_buyer) AND compareNoCase(profileItem.direct_last_buyer,profileItem.name) NEQ 0><span>Comprador<cfif profileItem.direct_sales GT 1> do último pedido</cfif>: #encodeForHTML(profileItem.direct_last_buyer)#</span></cfif>
                        <cfif len(profileItem.direct_valid_until)><span>Vigência <cfif profileItem.direct_sales GT 1>do último pedido<cfelse>da compra</cfif> <cfif len(profileItem.direct_starts_at)>de #encodeForHTML(profileItem.direct_starts_at)# </cfif>até #encodeForHTML(profileItem.direct_valid_until)#</span></cfif>
                    </div>
                </cfif>
                <cfif profileItem.permanent><cfif profileItem.category NEQ 'nao_informado' OR profileItem.needs_classification><span class="verified-pill <cfif profileItem.needs_classification>is-attention</cfif>">#encodeForHTML(verifiedCategories[profileItem.category])#</span></cfif><small class="text-muted">Concessão permanente</small><cfif len(profileItem.reason)><p class="verified-reason">#encodeForHTML(profileItem.reason)#</p></cfif></cfif><cfif profileItem.registered_vip AND NOT profileItem.vip><span class="verified-pill">Todo Santo Dia · VIP</span><small class="text-muted">Confirmado no cadastro</small></cfif><cfif profileItem.registered_upgrade AND NOT profileItem.upgrade><span class="verified-pill">Todo Santo Dia · Upgrade VIP</span><small class="text-muted">Confirmado no cadastro</small></cfif><cfif profileItem.vip_review><small class="verified-pending">#encodeForHTML(verifiedReviewReasons[profileItem.vip_review_reason] ?: 'Divergência financeira a revisar')#</small><cfelseif profileItem.registration_review><small class="verified-pending">Conferir pagamento e validade</small></cfif><cfif profileItem.registration_alert><small class="verified-pending">Cadastro com anotação de cancelamento/estorno</small></cfif><cfif profileItem.vip><span class="verified-pill">Todo Santo Dia · VIP</span></cfif><cfif profileItem.upgrade><span class="verified-pill">Todo Santo Dia · Upgrade VIP</span></cfif><cfif profileItem.annual AND profileItem.direct_sales EQ 0><span class="verified-pill">Vigência de pedido anual</span></cfif><cfif NOT profileItem.active><span class="text-muted">Sem origem ativa</span></cfif></div><cfif profileItem.has_refund><small class="text-muted">Possui estorno no histórico</small></cfif>
                <div class="verified-context-tags">
                    <cfloop list="historic_vip,basic,vip_unconfirmed,none" index="evidenceKey"><cfif profileItem['evidence_' & evidenceKey]><span>#encodeForHTML(verifiedEvidence[evidenceKey])#</span></cfif></cfloop>
                </div>
                <cfif structKeyExists(rowContext,'payment_scan')><p class="verified-payment-preview"><strong>API conferida</strong> · #rowContext.payment_totals.approved# aprovado(s) · R$ #replace(numberFormat(rowContext.payment_totals.approved_cents/100,'0.00'),'.',',')#<cfif rowContext.payment_totals.review GT 0><br/>Vínculo do comprador a revisar</cfif><cfif rowContext.payment_totals.unlinked_vip GT 0><br/>#rowContext.payment_totals.unlinked_vip# VIP/upgrade sem vínculo com o selo</cfif></p></cfif>
                <details class="verified-row-evidence"><summary>Cadastros e pedidos (#arrayLen(rowContext.registrations) + arrayLen(rowContext.legacy) + arrayLen(rowContext.payments)#)</summary><cfset verifiedContext=rowContext/><cfinclude template="evidence.cfm"/></details>
                <cfif profileItem.needs_classification>
                    <form method="post" action="#encodeForHTMLAttribute(verifiedUrl({page_id=''}))#" class="verified-inline-form" data-quick-form>
                        <input type="hidden" name="verified_action" value="quick"/><input type="hidden" name="verified_csrf" value="#encodeForHTMLAttribute(verifiedCsrf)#"/><input type="hidden" name="selection" value="#profileItem.profile_id#:#profileItem.revision#"/>
                        <fieldset <cfif NOT verifiedData.ready>disabled</cfif>>
                            <div class="verified-inline-controls"><select class="form-select form-select-sm" name="category" aria-label="Motivo do selo de #encodeForHTMLAttribute(profileItem.name)#" required data-quick-category><option value="">Escolha o motivo</option><cfloop list="#verifiedSelectionCategories#" index="categoryKey"><option value="#categoryKey#">#encodeForHTML(verifiedCategories[categoryKey])#</option></cfloop></select><button type="submit" class="btn btn-sm btn-warning" aria-label="Salvar motivo de #encodeForHTMLAttribute(profileItem.name)#">Salvar</button></div>
                            <input class="form-control form-control-sm" name="note" maxlength="1800" placeholder="Vínculo ou observação (opcional)" aria-label="Vínculo ou observação de #encodeForHTMLAttribute(profileItem.name)#" data-quick-note/>
                        </fieldset>
                    </form>
                </cfif>
            </td>
            <td><cfif profileItem.permanent><strong>Sem vencimento</strong><cfelseif profileItem.active><strong>Ativo</strong><small class="verified-email">Até #profileItem.valid_until#</small><cfelse><strong class="text-muted">Inativo</strong><cfif len(profileItem.valid_until)><small class="verified-email">Prazo encerrado em #profileItem.valid_until#</small></cfif></cfif></td>
            <td><a class="btn btn-sm btn-outline-warning" aria-label="Ver origens de #encodeForHTMLAttribute(profileItem.name)#" href="#encodeForHTMLAttribute(verifiedUrl({page_id=profileItem.profile_id}))###detalhes">Ver origens</a></td>
        </tr></cfloop>
        <cfif NOT arrayLen(verifiedData.rows)><tr><td colspan="5" class="verified-empty">Nenhum perfil encontrado com esses filtros.
            <a class="rr-verified-link" href="/portal/verificados/?aba=conceder&amp;user_busca=#encodeForHTMLAttribute(urlEncodedFormat(verifiedFilters.search))#">Buscar em todos os atletas para conceder o selo</a>
        </td></tr></cfif>
    </tbody></table></div>
    <a id="verified-bulk-jump" class="verified-bulk-jump" href="##verified-bulk-form" hidden>Voltar à classificação do lote ↑</a>
    <nav class="verified-pagination" aria-label="Páginas da lista"><span>Página #verifiedData.page# de #verifiedData.pages#</span><div><cfif verifiedData.page GT 1><a class="btn btn-outline-secondary" href="#encodeForHTMLAttribute(verifiedUrl({pagina=verifiedData.page-1}))#">Anterior</a></cfif><cfif verifiedData.page LT verifiedData.pages><a class="btn btn-outline-secondary" href="#encodeForHTMLAttribute(verifiedUrl({pagina=verifiedData.page+1}))#">Próxima</a></cfif></div></nav>
    <p class="text-muted small">VIP/upgrade confirmado no cadastro identifica o vínculo e sai da fila de motivos desconhecidos. Pagamento e validade dependem da conciliação financeira. Estornos ficam no histórico. Datas de pagamento no horário de Brasília.</p>
</cfoutput>
</cfif>
</section>
