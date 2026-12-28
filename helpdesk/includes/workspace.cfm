<cfif NOT structKeyExists(VARIABLES,"helpdeskCanManage") OR NOT VARIABLES.helpdeskCanManage><cfheader statuscode="403"/><cfabort/></cfif>
<link rel="stylesheet" href="/assets/vendor/bootstrap-icons/bootstrap-icons.min.css"/>
<link rel="stylesheet" href="/helpdesk/assets/workspace.css?v=20261226-736ee891"/>
<section class="hd-workspace" aria-label="Central de atendimento">
<cfoutput>
  <cfset hdSectorsView=val(URL.gestao ?: 0) OR val(URL.setor_novo ?: 0) OR val(URL.setor_id ?: 0)/>
  <header class="hd-header">
    <h1><i class="fa-solid fa-headset" aria-hidden="true"></i> Help desk</h1>
    <nav class="hd-tools-nav" aria-label="Ferramentas do atendimento">
      <a href="#encodeForHTMLAttribute(hdUrl({ticket_id=val(URL.ticket_id ?: 0)}))#" <cfif NOT val(URL.respostas ?: 0) AND NOT hdSectorsView>aria-current="page"</cfif>>Atendimento</a>
      <a href="#encodeForHTMLAttribute(hdUrl({respostas=1,ticket_id=val(URL.ticket_id ?: 0)}))#" <cfif val(URL.respostas ?: 0)>aria-current="page"</cfif>>Respostas rápidas</a>
      <a href="#encodeForHTMLAttribute(hdUrl({gestao=1,ticket_id=val(URL.ticket_id ?: 0)}))#" <cfif hdSectorsView>aria-current="page"</cfif>>Setores</a>
    </nav>
    <a class="btn btn-outline-secondary" href="#encodeForHTMLAttribute(hdUrl({ticket_novo=1}))#">Novo chamado</a>
  </header>
  <cfif NOT VARIABLES.helpdeskTablesReady>
    <div class="alert alert-warning">A estrutura do helpdesk ainda não está disponível. Solicite a configuração à equipe técnica.</div>
  <cfelse>
    <cfif val(URL.respostas ?: 0) EQ 1>
      <cfinclude template="workspace-replies.cfm"/>
    <cfelseif hdSectorsView>
      <cfif len(hdError)><div class="alert alert-warning" role="alert">#encodeForHTML(hdError)#</div></cfif>
      <cfinclude template="workspace-sectors.cfm"/>
    <cfelse>
    <cfif len(hdError)><div class="alert alert-warning" role="alert">#encodeForHTML(hdError)#</div></cfif>
    <cfif (URL.salvo ?: '') EQ 'nota'><div class="alert alert-success" role="status">Nota interna salva. Visível somente à equipe. Nenhuma notificação foi enviada ao usuário.</div></cfif>
    <cfif (URL.salvo ?: "") EQ "resposta"><div class="alert alert-success" role="status">Resposta registrada no chamado.</div><cfelseif (URL.salvo ?: "") EQ "status"><div class="alert alert-success" role="status">Status e setor atualizados. Nenhuma mensagem foi enviada.</div></cfif>
    <cfif (URL.salvo ?: "") EQ "encaminhado"><div class="alert alert-success" role="status">Chamado encaminhado ao setor selecionado.</div></cfif>
    <cfif (URL.salvo ?: "") EQ "fechado"><div class="alert alert-success" role="status">Chamado fechado. A mensagem de encerramento foi registrada na conversa.</div><cfelseif (URL.salvo ?: "") EQ "fechado_repetido"><div class="alert alert-success" role="status">Chamado repetido encerrado. A orientação para continuar no chamado original foi registrada na conversa.</div><cfelseif (URL.salvo ?: "") EQ "resolvido"><div class="alert alert-success" role="status">Chamado marcado como resolvido. A mensagem de sistema foi registrada na conversa.</div></cfif>
    <cfset hdQueueNames={pendentes="A responder",meus="Meus setores",triagem="Triagem",sem_atualizacao="Sem atualização há 48 h"}/>
    <cfset hdOwnerFilter=hdFilters.usuario_id ?: 0/>
    <cfset hdQueueName=len(hdFilters.fila) ? hdQueueNames[hdFilters.fila] : "Todos os chamados"/>
    <cfset hdFilterCount=(len(hdFilters.status) ? 1 : 0) + (hdFilters.setor ? 1 : 0) + (hdFilters.ordem NEQ "prioridade" ? 1 : 0)/>
    <cfset hdNextId=0/>
    <cfset hdFirstOther=0/>
    <cfset hdInQueue=false/>
    <div class="hd-desk <cfif val(URL.ticket_id ?: 0) OR val(URL.ticket_novo ?: 0)>has-detail</cfif>">
      <aside class="hd-queue" aria-label="Fila de chamados" id="hd-fila">
        <div class="hd-queue-head">
          <div class="hd-row">
            <details class="hd-pop hd-queue-menu">
              <summary aria-label="Trocar fila. #hdQueueName#, #hdData.total# chamados">#hdQueueName# <span class="hd-count">#LSNumberFormat(hdData.total)#</span> <i class="fa-solid fa-chevron-down" aria-hidden="true"></i></summary>
              <nav class="hd-float" aria-label="Visões da fila">
                <cfloop array="#['','pendentes','meus','triagem','sem_atualizacao']#" item="hdKey">
                  <a <cfif hdFilters.fila EQ hdKey>aria-current="page"</cfif> href="#encodeForHTMLAttribute(hdUrl({fila=hdKey,pagina=1,status=''}))#">#len(hdKey) ? hdQueueNames[hdKey] : 'Todos os chamados'#</a>
                </cfloop>
                <small>Meus setores e Triagem usam o responsável do setor. Trocar de fila limpa o status.</small>
              </nav>
            </details>
            <a class="hd-icon" href="#encodeForHTMLAttribute(hdUrl({ticket_id=val(URL.ticket_id ?: 0)}))#" aria-label="Atualizar fila" title="Atualizar fila"><i class="fa-solid fa-arrows-rotate" aria-hidden="true"></i></a>
          </div>
          <form method="get" action="./" class="hd-row" role="search">
            <input type="hidden" name="fila" value="#encodeForHTMLAttribute(hdFilters.fila)#"/>
            <cfif hdOwnerFilter><input type="hidden" name="usuario_id" value="#hdOwnerFilter#"/></cfif>
            <div class="hd-search"><label class="visually-hidden" for="hd-search">Buscar por assunto, protocolo, nome ou e-mail</label><input type="search" class="form-control" id="hd-search" name="busca" value="#encodeForHTMLAttribute(hdFilters.busca)#" maxlength="160" placeholder="Buscar" title="Assunto, protocolo, nome ou e-mail"/><button class="hd-icon" type="submit" aria-label="Buscar"><i class="fa-solid fa-magnifying-glass" aria-hidden="true"></i></button></div>
            <details class="hd-pop">
              <summary class="btn btn-outline-secondary"><i class="fa-solid fa-sliders" aria-hidden="true"></i> Filtros<cfif hdFilterCount> (#hdFilterCount#)</cfif></summary>
              <div class="hd-float hd-filter-fields">
        <div><label for="hd-status-filter">Status</label><select class="form-select" id="hd-status-filter" name="status"><option value="">Todos os status</option><cfloop list="aberto,cliente_respondeu,em_atendimento,aguardando_cliente,resolvido,fechado" item="hdOption"><option value="#hdOption#" <cfif hdFilters.status EQ hdOption>selected</cfif>>#hdStatus(hdOption)#</option></cfloop></select></div>
        <div><label for="hd-sector-filter">Setor</label><select class="form-select" id="hd-sector-filter" name="setor"><option value="0">Todos os setores</option><cfloop query="qHelpdeskSetores"><option value="#qHelpdeskSetores.id_setor#" <cfif hdFilters.setor EQ qHelpdeskSetores.id_setor>selected</cfif>>#encodeForHTML(qHelpdeskSetores.nome_setor)#<cfif NOT qHelpdeskSetores.ativo> (inativo)</cfif></option></cfloop></select></div>
        <div><label for="hd-order">Ordenar por</label><select class="form-select" id="hd-order" name="ordem"><option value="prioridade" <cfif hdFilters.ordem EQ 'prioridade'>selected</cfif>>Precisa de atenção</option><option value="recentes" <cfif hdFilters.ordem EQ 'recentes'>selected</cfif>>Atualização recente</option><option value="antigos" <cfif hdFilters.ordem EQ 'antigos'>selected</cfif>>Abertura mais antiga</option></select></div>
                <small>“Precisa de atenção” mostra primeiro os retornos do usuário e depois os chamados abertos, do mais antigo ao mais recente pela última atualização.</small>
                <button class="btn btn-warning" type="submit">Aplicar filtros</button>
              </div>
            </details>
          </form>
          <cfif hdOwnerFilter>
            <div class="hd-owner-filter">
              <span><i class="fa-solid fa-user" aria-hidden="true"></i> <cfif qHelpdeskChamados.recordcount>#encodeForHTML(qHelpdeskChamados.nome_usuario[1])# #hdUserSeals(qHelpdeskChamados.id_usuario[1])#<cfelse>Usuário #hdOwnerFilter#</cfif></span>
              <a href="#encodeForHTMLAttribute(hdUrl({usuario_id=0,pagina=1}))#" aria-label="Remover filtro de usuário"><i class="fa-solid fa-xmark" aria-hidden="true"></i></a>
            </div>
          </cfif>
          <cfif hdFilterCount OR len(hdFilters.busca)><div class="hd-filter-summary"><span><cfif len(hdFilters.status)>#hdStatus(hdFilters.status)# </cfif><cfif hdFilters.setor><cfloop query="qHelpdeskSetores"><cfif hdFilters.setor EQ qHelpdeskSetores.id_setor>#encodeForHTML(qHelpdeskSetores.nome_setor)# </cfif></cfloop></cfif><cfif hdFilters.ordem EQ 'antigos'>Abertura mais antiga<cfelseif hdFilters.ordem EQ 'recentes'>Atualização recente</cfif></span><a href="#encodeForHTMLAttribute(hdUrl({pagina=1,status='',setor=0,usuario_id=0,busca='',ordem='prioridade'}))#">Limpar filtros</a></div></cfif>
        </div>
        <div class="hd-queue-list">
        <cfif NOT qHelpdeskChamados.recordcount><div class="hd-empty"><i class="fa-regular fa-circle-check" aria-hidden="true"></i><h3>Nenhum chamado nesta seleção</h3><p>Altere os filtros ou limpe a busca para consultar outros chamados.</p><a href="./">Ver todos os chamados</a></div></cfif>
        <cfloop query="qHelpdeskChamados">
          <cfif val(URL.ticket_id ?: 0) EQ qHelpdeskChamados.id_chamado>
            <cfset hdInQueue=true/>
          <cfelse>
            <cfif NOT hdFirstOther><cfset hdFirstOther=qHelpdeskChamados.id_chamado/></cfif>
            <cfif hdInQueue AND NOT hdNextId><cfset hdNextId=qHelpdeskChamados.id_chamado/></cfif>
          </cfif>
          <article class="hd-ticket <cfif val(URL.ticket_id ?: 0) EQ qHelpdeskChamados.id_chamado>is-active</cfif>">
            <div class="hd-row"><span class="hd-user-name"><span class="hd-truncate">#encodeForHTML(qHelpdeskChamados.nome_usuario)#</span>#hdUserSeals(qHelpdeskChamados.id_usuario)#</span>
              <time class="<cfif qHelpdeskChamados.sem_atualizacao>hd-stale</cfif>" title="Atualizado em #dateTimeFormat(qHelpdeskChamados.updated_at,'dd/mm/yyyy HH:nn')#"><cfif qHelpdeskChamados.sem_atualizacao><i class="fa-regular fa-clock" aria-hidden="true"></i> </cfif>#hdAge(qHelpdeskChamados.updated_at)#</time>
            </div>
            <h3 title="#encodeForHTMLAttribute(qHelpdeskChamados.assunto)#"><a class="hd-ticket-link" href="#encodeForHTMLAttribute(hdUrl({ticket_id=qHelpdeskChamados.id_chamado}))###hd-conversa" <cfif val(URL.ticket_id ?: 0) EQ qHelpdeskChamados.id_chamado>aria-current="page"</cfif>>#encodeForHTML(qHelpdeskChamados.assunto)#</a></h3>
            <div class="hd-row"><span class="hd-badge" data-status="#encodeForHTMLAttribute(qHelpdeskChamados.status)#">#encodeForHTML(hdStatus(qHelpdeskChamados.status))#</span>
              <small class="hd-truncate">#encodeForHTML(qHelpdeskChamados.nome_setor)#</small>
            </div>
            <small class="hd-ticket-ref">#encodeForHTML(qHelpdeskChamados.protocolo)# · #qHelpdeskChamados.mensagens# <cfif qHelpdeskChamados.mensagens EQ 1>mensagem<cfelse>mensagens</cfif></small>
          </article>
        </cfloop>
        </div>
        <cfif hdData.pages GT 1><nav class="hd-pagination" aria-label="Páginas da fila"><cfif hdData.page GT 1><a href="#encodeForHTMLAttribute(hdUrl({pagina=hdData.page-1}))#" aria-label="Página anterior"><i class="fa-solid fa-chevron-left" aria-hidden="true"></i></a><cfelse><span aria-hidden="true">—</span></cfif><span>Página #hdData.page# de #hdData.pages#</span><cfif hdData.page LT hdData.pages><a href="#encodeForHTMLAttribute(hdUrl({pagina=hdData.page+1}))#" aria-label="Próxima página"><i class="fa-solid fa-chevron-right" aria-hidden="true"></i></a><cfelse><span aria-hidden="true">—</span></cfif></nav></cfif>
        <details class="hd-pop hd-overview">
          <summary><i class="fa-solid fa-chart-simple" aria-hidden="true"></i> Indicadores gerais <i class="fa-solid fa-chevron-up" aria-hidden="true"></i></summary>
          <div class="hd-float">
            <strong>#LSNumberFormat(hdData.stats.total)# chamados</strong>
            <small>Atualizado às #timeFormat(now(),"HH:nn")# · indicadores não usam os filtros da fila.</small>
            <a href="./?fila=pendentes">A responder <b>#LSNumberFormat(hdData.stats.pendentes)#</b></a>
            <a href="./?status=em_atendimento">Em atendimento <b>#LSNumberFormat(hdData.stats.em_atendimento)#</b></a>
            <a href="./?status=aguardando_cliente">Aguardando usuário <b>#LSNumberFormat(hdData.stats.aguardando_cliente)#</b></a>
            <a href="./?fila=sem_atualizacao">Sem atualização há 48 h <b>#LSNumberFormat(hdData.stats.sem_atualizacao)#</b></a>
            <div class="hd-row">Resolvidos e fechados <b>#LSNumberFormat(hdData.stats.encerrados)#</b></div>
          </div>
        </details>
      </aside>
      <section class="hd-detail" id="hd-conversa" aria-label="Conversa e atendimento">
        <a class="hd-back" href="#encodeForHTMLAttribute(hdUrl())#"><i class="fa-solid fa-arrow-left" aria-hidden="true"></i> Voltar à fila</a>
        <cfif qHelpdeskTicketEdit.recordcount>
          <cfset hdUserManagementUrl="/administracao/usuarios/?user_id=" & val(qHelpdeskTicketEdit.id_usuario)/>
          <cfset hdPublicProfileUrl=""/>
          <cfif len(trim(qHelpdeskTicketEdit.perfil_tag)) AND len(trim(qHelpdeskTicketEdit.perfil_tag_prefix))>
            <cfset hdPublicProfileUrl="https://roadrunners.run/" & urlEncodedFormat(trim(qHelpdeskTicketEdit.perfil_tag_prefix)) & "/" & urlEncodedFormat(trim(qHelpdeskTicketEdit.perfil_tag)) & "/"/>
          </cfif>
          <header class="hd-detail-header">
            <cfif NOT hdInQueue OR len(URL.salvo ?: '')><cfset hdNextId=hdFirstOther/></cfif>
            <div class="hd-detail-top">
              <span class="hd-badge" data-status="#encodeForHTMLAttribute(qHelpdeskTicketEdit.status)#">#encodeForHTML(hdStatus(qHelpdeskTicketEdit.status))#</span>
              <span class="hd-protocol">#encodeForHTML(qHelpdeskTicketEdit.protocolo)#</span>
              <cfif hdNextId><a href="#encodeForHTMLAttribute(hdUrl({ticket_id=hdNextId}))###hd-conversa">Próximo <i class="fa-solid fa-arrow-right" aria-hidden="true"></i></a>
              <cfelseif hdData.page LT hdData.pages><a href="#encodeForHTMLAttribute(hdUrl({pagina=hdData.page+1}))#">Próxima página →</a>
              <cfelseif hdFirstOther><a href="#encodeForHTMLAttribute(hdUrl({ticket_id=hdFirstOther}))###hd-conversa">Primeiro da página ↑</a></cfif>
            </div>
            <h2>#encodeForHTML(qHelpdeskTicketEdit.assunto)#</h2>
            <div class="hd-person">
              <strong class="hd-user-name"><span>#encodeForHTML(qHelpdeskTicketEdit.nome_usuario)#</span>#hdUserSeals(qHelpdeskTicketEdit.id_usuario)#</strong>
              <cfif len(trim(qHelpdeskTicketEdit.email_usuario))><span>#encodeForHTML(qHelpdeskTicketEdit.email_usuario)#</span></cfif>
            </div>
            <div class="hd-detail-meta">
              <span>Setor <strong>#encodeForHTML(qHelpdeskTicketEdit.nome_setor)#</strong></span>
              <span>Responsável <strong class="hd-user-name"><span>#len(trim(qHelpdeskTicketEdit.nome_responsavel)) ? encodeForHTML(qHelpdeskTicketEdit.nome_responsavel) : 'Não definido'#</span>#hdUserSeals(qHelpdeskTicketEdit.responsavel_id)#</strong></span>
              <span>Aberto em <time datetime="#dateTimeFormat(qHelpdeskTicketEdit.created_at,"yyyy-mm-dd'T'HH:nn:ss")#">#dateTimeFormat(qHelpdeskTicketEdit.created_at,'dd/mm/yyyy HH:nn')#</time></span>
            </div>
            <div class="hd-contact-actions" aria-label="Atalhos do chamado">
              <a class="btn btn-sm btn-outline-secondary" href="#encodeForHTMLAttribute(hdUrl({usuario_id=qHelpdeskTicketEdit.id_usuario,pagina=1,fila='',busca='',status='',setor=0,ordem='recentes'}))###hd-fila"><i class="fa-solid fa-list" aria-hidden="true"></i> Chamados deste usuário</a>
              <a class="btn btn-sm btn-outline-secondary" href="#encodeForHTMLAttribute(hdUserManagementUrl)#" target="_blank" rel="noopener noreferrer"><i class="fa-solid fa-user-pen" aria-hidden="true"></i> Editar conta</a>
              <cfif len(hdPublicProfileUrl)>
                <a class="btn btn-sm btn-outline-secondary" href="#encodeForHTMLAttribute(hdPublicProfileUrl)#" target="_blank" rel="noopener noreferrer"><i class="fa-solid fa-arrow-up-right-from-square" aria-hidden="true"></i> Perfil público</a>
              </cfif>
              <cfif qHelpdeskTicketEdit.status NEQ "fechado">
                <cfif qHelpdeskTicketEdit.status NEQ "resolvido">
                  <form method="post" action="#encodeForHTMLAttribute(hdUrl({ticket_id=qHelpdeskTicketEdit.id_chamado}))###hd-conversa">
                    <input type="hidden" name="helpdesk_action" value="resolver_ticket"/>
                    <input type="hidden" name="helpdesk_csrf" value="#encodeForHTMLAttribute(SESSION.helpdeskCsrf)#"/>
                    <input type="hidden" name="ticket_id" value="#qHelpdeskTicketEdit.id_chamado#"/>
                    <input type="hidden" name="ticket_revision" value="#encodeForHTMLAttribute(qHelpdeskTicketEdit.revision)#"/>
                    <input type="hidden" name="ticket_last_message" value="#qHelpdeskTicketEdit.last_message_id#"/>
                    <button class="btn btn-sm btn-outline-secondary" type="submit"><i class="fa-solid fa-check" aria-hidden="true"></i> Resolvido</button>
                  </form>
                </cfif>
                <details class="hd-pop hd-header-menu hd-close-menu">
                  <summary class="btn btn-sm btn-outline-secondary"><i class="fa-solid fa-circle-check" aria-hidden="true"></i> Encerrar chamado <i class="fa-solid fa-chevron-down" aria-hidden="true"></i></summary>
                  <div class="hd-float">
                    <form method="post" action="#encodeForHTMLAttribute(hdUrl({ticket_id=qHelpdeskTicketEdit.id_chamado}))###hd-conversa">
                      <input type="hidden" name="helpdesk_action" value="fechar_ticket"/>
                      <input type="hidden" name="helpdesk_csrf" value="#encodeForHTMLAttribute(SESSION.helpdeskCsrf)#"/>
                      <input type="hidden" name="ticket_id" value="#qHelpdeskTicketEdit.id_chamado#"/>
                      <input type="hidden" name="ticket_revision" value="#encodeForHTMLAttribute(qHelpdeskTicketEdit.revision)#"/>
                      <input type="hidden" name="ticket_last_message" value="#qHelpdeskTicketEdit.last_message_id#"/>
                      <fieldset>
                        <legend>Mensagem que o usuário receberá</legend>
                        <cfloop array="#hdCloseReasons()#" item="hdReason">
                          <div class="hd-close-option">
                            <p>“#encodeForHTML(hdReason.message)#”</p>
                            <button class="btn btn-sm btn-outline-secondary" type="submit" name="ticket_close_reason" value="#hdReason.value#">Encerrar por #lCase(hdReason.label)#</button>
                          </div>
                        </cfloop>
                      </fieldset>
                    </form>
                  </div>
                </details>
              </cfif>
              <cfif (hdAppleAvailable ?: false) OR (hdAppleRevokeAvailable ?: false)>
                <cfset hdApplePosted=listFindNoCase("conferir_revogacao_apple,revogar_acesso_apple",FORM.helpdesk_action ?: "") GT 0/>
                <details class="hd-pop hd-header-menu hd-account-tools" <cfif hdApplePosted>open</cfif>>
                  <summary class="btn btn-sm btn-outline-secondary">Acesso Apple <i class="fa-solid fa-chevron-down" aria-hidden="true"></i></summary>
                  <div class="hd-float">
          <cfif hdAppleAvailable ?: false>
            <form method="post" action="#encodeForHTMLAttribute(hdUrl({ticket_id=qHelpdeskTicketEdit.id_chamado}))###hd-apple-readiness" class="hd-editor" id="hd-apple-readiness">
              <h3>Entrar com a Apple</h3>
              <p class="text-muted">Para pedidos de exclusão, confira o estado da revogação depois de validar a solicitação com o titular.</p>
              <input type="hidden" name="helpdesk_action" value="conferir_revogacao_apple"/>
              <input type="hidden" name="helpdesk_csrf" value="#encodeForHTMLAttribute(SESSION.helpdeskCsrf)#"/>
              <input type="hidden" name="ticket_id" value="#qHelpdeskTicketEdit.id_chamado#"/>
              <input type="hidden" name="ticket_revision" value="#encodeForHTMLAttribute(qHelpdeskTicketEdit.revision)#"/>
              <input type="hidden" name="ticket_last_message" value="#qHelpdeskTicketEdit.last_message_id#"/>
              <label><input type="checkbox" name="apple_request_verified" value="yes" required/> Confirmei a titularidade e o pedido de exclusão.</label>
              <div class="hd-editor-actions"><button type="submit" class="btn btn-outline-secondary">Conferir revogação Apple</button></div>
              <cfif len(hdAppleFeedback)><p role="status">#encodeForHTML(hdAppleFeedback)#</p></cfif>
            </form>
          </cfif>
          <cfif hdAppleRevokeAvailable ?: false>
            <form method="post" action="#encodeForHTMLAttribute(hdUrl({ticket_id=qHelpdeskTicketEdit.id_chamado}))###hd-apple-revocation" class="hd-editor" id="hd-apple-revocation">
              <h3>Revogar acesso Apple</h3>
              <p class="text-muted">Revogue o acesso Apple depois de confirmar o pedido. A remoção dos dados da conta segue o procedimento manual.</p>
              <input type="hidden" name="helpdesk_action" value="revogar_acesso_apple"/>
              <input type="hidden" name="helpdesk_csrf" value="#encodeForHTMLAttribute(SESSION.helpdeskCsrf)#"/>
              <input type="hidden" name="ticket_id" value="#qHelpdeskTicketEdit.id_chamado#"/>
              <input type="hidden" name="ticket_revision" value="#encodeForHTMLAttribute(qHelpdeskTicketEdit.revision)#"/>
              <input type="hidden" name="ticket_last_message" value="#qHelpdeskTicketEdit.last_message_id#"/>
              <label><input type="checkbox" name="apple_request_verified" value="yes" required/> Confirmei a titularidade e o pedido de exclusão.</label>
              <div class="hd-editor-actions"><button type="submit" class="btn btn-outline-danger">Revogar acesso Apple</button></div>
              <cfif len(hdAppleRevokeFeedback)><p role="status">#encodeForHTML(hdAppleRevokeFeedback)#</p></cfif>
            </form>
          </cfif>
                  </div>
                </details>
              </cfif>
            </div>
            <a class="visually-hidden-focusable" href="##hd-editor">Ir para a resposta</a>
          </header>
          <div class="hd-thread" role="region" tabindex="0" aria-label="Histórico da conversa">
            <cfif NOT qHelpdeskMensagens.recordcount><p class="text-muted">Nenhuma mensagem registrada.</p></cfif>
            <cfloop query="qHelpdeskMensagens">
              <article class="hd-message <cfif qHelpdeskMensagens.interno>is-internal<cfelseif qHelpdeskMensagens.is_admin>is-team</cfif>">
                <header>
                  <span class="hd-avatar" aria-hidden="true">#encodeForHTML(uCase(left(qHelpdeskMensagens.nome_usuario,1)))#</span>
                  <div>
                    <strong class="hd-user-name"><span>#encodeForHTML(qHelpdeskMensagens.nome_usuario)#</span>#hdUserSeals(qHelpdeskMensagens.id_usuario)#</strong>
                    <small><cfif qHelpdeskMensagens.interno><i class="fa-solid fa-lock" aria-hidden="true"></i> Nota interna · Somente equipe<cfelseif qHelpdeskMensagens.is_admin>Equipe de atendimento<cfelse>Solicitante</cfif></small>
                  </div>
                  <time datetime="#dateTimeFormat(qHelpdeskMensagens.created_at,"yyyy-mm-dd'T'HH:nn:ss")#">#dateTimeFormat(qHelpdeskMensagens.created_at,'dd/mm HH:nn')#</time>
                </header>
                <div class="hd-message-body">#encodeForHTML(qHelpdeskMensagens.mensagem)#</div>
              </article>
            </cfloop>
          </div>
          <form method="post" action="#encodeForHTMLAttribute(hdUrl({ticket_id=qHelpdeskTicketEdit.id_chamado}))###hd-editor" class="hd-editor" id="hd-editor" autocomplete="off" data-hd-reply
                data-recipient="#encodeForHTMLAttribute(qHelpdeskTicketEdit.nome_usuario)#" data-status="#encodeForHTMLAttribute(qHelpdeskTicketEdit.status)#" data-sector="#qHelpdeskTicketEdit.id_setor#" data-retry="#len(hdError) ? 1 : 0#">
            <input type="hidden" name="helpdesk_csrf" value="#encodeForHTMLAttribute(SESSION.helpdeskCsrf)#"/>
            <input type="hidden" name="ticket_id" value="#qHelpdeskTicketEdit.id_chamado#"/>
            <input type="hidden" name="ticket_revision" value="#encodeForHTMLAttribute(qHelpdeskTicketEdit.revision)#"/>
            <input type="hidden" name="ticket_last_message" value="#qHelpdeskTicketEdit.last_message_id#"/>
            <cfset hdKind="publica"/>
            <cfif (FORM.helpdesk_action ?: '') EQ 'nota_ticket' OR (FORM.message_kind ?: '') EQ 'nota'>
              <cfset hdKind="nota"/>
            <cfelseif (FORM.helpdesk_action ?: '') EQ 'atualizar_ticket' AND NOT len(FORM.ticket_mensagem ?: '')>
              <cfset hdKind="gestao"/>
            </cfif>
            <fieldset class="hd-message-kind">
              <legend class="visually-hidden">Ação no chamado</legend>
              <label><input class="visually-hidden" type="radio" name="message_kind" value="publica" <cfif hdKind EQ 'publica'>checked</cfif>/><span><i class="fa-solid fa-reply" aria-hidden="true"></i> Resposta pública</span></label>
              <label><input class="visually-hidden" type="radio" name="message_kind" value="nota" <cfif hdKind EQ 'nota'>checked</cfif>/><span><i class="fa-solid fa-lock" aria-hidden="true"></i> Nota interna</span></label>
              <label><input class="visually-hidden" type="radio" name="message_kind" value="gestao" <cfif hdKind EQ 'gestao'>checked</cfif>/><span><i class="fa-solid fa-sliders" aria-hidden="true"></i> Status e setor</span></label>
            </fieldset>
            <div class="hd-draft-caption">
              <span data-hd-visibility id="hd-visibility">Confira o destinatário antes de salvar.</span>
              <span data-hd-count></span>
              <button type="button" class="hd-models" data-hd-public-panel data-hd-models aria-haspopup="dialog" hidden><i class="fa-solid fa-bolt" aria-hidden="true"></i> Respostas rápidas</button>
            </div>
            <noscript>Sem JavaScript, o texto é compartilhado entre as ações. Revise o texto e o status antes de enviar.</noscript>
            <div data-hd-writing>
              <label class="visually-hidden" data-hd-editor-title for="helpdesk-reply-message">Mensagem</label>
              <textarea class="form-control" id="helpdesk-reply-message" aria-describedby="hd-visibility" name="ticket_mensagem" rows="3" maxlength="12000" placeholder="Descreva o que foi verificado e o próximo passo."><cfif len(hdError)>#encodeForHTML(FORM.ticket_mensagem ?: '')#</cfif></textarea>
            </div>
            <div class="hd-editor-actions">
              <div class="hd-routing" data-hd-route>
                <div>
                  <label for="hd-ticket-status">Novo status</label>
                  <select class="form-select" id="hd-ticket-status" name="ticket_status">
                    <cfloop list="aberto,cliente_respondeu,em_atendimento,aguardando_cliente,resolvido,fechado" item="hdOption">
                      <option value="#hdOption#" <cfif (len(hdError) ? (FORM.ticket_status ?: qHelpdeskTicketEdit.status) : qHelpdeskTicketEdit.status) EQ hdOption>selected</cfif>>#hdStatus(hdOption)#</option>
                    </cfloop>
                  </select>
                </div>
                <div>
                  <label for="hd-ticket-sector">Setor de destino</label>
                  <select class="form-select" id="hd-ticket-sector" name="ticket_setor_id">
                    <cfloop query="qHelpdeskSetores">
                      <option value="#qHelpdeskSetores.id_setor#" <cfif (len(hdError) ? val(FORM.ticket_setor_id ?: qHelpdeskTicketEdit.id_setor) : qHelpdeskTicketEdit.id_setor) EQ qHelpdeskSetores.id_setor>selected</cfif>>#encodeForHTML(qHelpdeskSetores.nome_setor)#<cfif listFind(helpdeskTriageIds,qHelpdeskSetores.id_setor)> · Triagem</cfif></option>
                    </cfloop>
                  </select>
                </div>
              </div>
              <button type="submit" name="helpdesk_action" value="responder_ticket" class="btn btn-warning" data-hd-public-panel><i class="fa-regular fa-paper-plane" aria-hidden="true"></i> Enviar resposta</button>
              <button type="submit" name="helpdesk_action" value="nota_ticket" class="btn btn-warning" data-hd-note-button><i class="fa-solid fa-lock" aria-hidden="true"></i> Salvar nota interna</button>
              <button type="submit" name="helpdesk_action" value="atualizar_ticket" class="btn btn-warning" data-hd-manage>Salvar status e setor</button>
            </div>
            <div role="status" aria-live="polite" data-hd-feedback></div>
            <dialog class="hd-model-dialog" data-hd-dialog aria-labelledby="hd-model-title">
              <header><h3 id="hd-model-title">Respostas rápidas</h3><button class="btn btn-outline-secondary" type="button" data-hd-dismiss aria-label="Fechar respostas rápidas"><i class="fa-solid fa-xmark" aria-hidden="true"></i></button></header>
              <cfif len(hdLibraryError)><p>#encodeForHTML(hdLibraryError)#</p></cfif>
              <label for="hd-quick-reply">Modelo da equipe</label>
              <select class="form-select" id="hd-quick-reply" data-hd-template>
                <option value="">Selecione uma resposta</option>
                <cfloop array="#hdReplyLibrary.items#" item="hdItem">
                  <option value="#encodeForHTMLAttribute(hdItem.id)#" data-text="#encodeForHTMLAttribute(hdItem.text)#">#encodeForHTML(hdItem.title)#</option>
                </cfloop>
              </select>
              <p data-hd-preview tabindex="0"></p>
              <div class="hd-model-actions"><a href="#encodeForHTMLAttribute(hdUrl({respostas=1,ticket_id=qHelpdeskTicketEdit.id_chamado}))###hd-replies">Gerenciar modelos</a><button class="btn btn-warning" type="button" data-hd-insert>Inserir no rascunho</button></div>
            </dialog>
          </form>
        <cfelseif val(URL.ticket_novo ?: 0) EQ 1>
          <div class="hd-new-ticket"><h2>Novo chamado manual</h2><p class="text-muted">O chamado será aberto em nome do seu usuário administrativo.</p><form method="post" action="#encodeForHTMLAttribute(hdUrl())#"><input type="hidden" name="helpdesk_action" value="novo_ticket"/><input type="hidden" name="helpdesk_csrf" value="#encodeForHTMLAttribute(SESSION.helpdeskCsrf)#"/><label for="hd-new-sector">Setor</label><select class="form-select mb-3" id="hd-new-sector" name="ticket_setor_id" required><option value="">Selecione</option><cfloop query="qHelpdeskSetores"><cfif qHelpdeskSetores.responsavel_valido><option value="#qHelpdeskSetores.id_setor#" <cfif val(FORM.ticket_setor_id ?: 0) EQ qHelpdeskSetores.id_setor>selected</cfif>>#encodeForHTML(qHelpdeskSetores.nome_setor)#</option></cfif></cfloop></select><label for="hd-new-subject">Assunto</label><input class="form-control mb-3" id="hd-new-subject" name="ticket_assunto" maxlength="180" required value="#encodeForHTMLAttribute(FORM.ticket_assunto ?: '')#"/><label for="hd-new-message">Mensagem inicial</label><textarea class="form-control mb-3" id="hd-new-message" name="ticket_mensagem" maxlength="12000" rows="7" required>#encodeForHTML(FORM.ticket_mensagem ?: '')#</textarea><button type="submit" class="btn btn-warning">Abrir chamado</button></form></div>
        <cfelse>
          <div class="hd-empty hd-empty-detail">
            <i class="fa-regular fa-comments" aria-hidden="true"></i>
            <cfif val(URL.ticket_id ?: 0)>
              <h2>Chamado indisponível</h2><p>Volte à fila para escolher outro chamado.</p>
            <cfelseif hdFirstOther>
              <p>Primeiro chamado <cfif hdData.page GT 1>da página #hdData.page#<cfelse>da fila</cfif></p>
              <h2>#encodeForHTML(qHelpdeskChamados.assunto[1])#</h2>
              <p>#encodeForHTML(qHelpdeskChamados.nome_usuario[1])# #hdUserSeals(qHelpdeskChamados.id_usuario[1])# · #encodeForHTML(hdStatus(qHelpdeskChamados.status[1]))#</p>
              <a class="btn btn-warning" href="#encodeForHTMLAttribute(hdUrl({ticket_id=hdFirstOther}))###hd-conversa">Abrir chamado <i class="fa-solid fa-arrow-right" aria-hidden="true"></i></a>
            <cfelse><h2>Nenhum chamado nesta fila</h2><a href="./">Consultar todos os chamados</a></cfif>
          </div>
        </cfif>
      </section>
    </div>
    </cfif>
  </cfif>
</cfoutput>
</section>
<script src="/helpdesk/assets/workspace.js?v=20261203-1" defer></script>
