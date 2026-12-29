<cfinclude template="../includes/content_backend.cfm"/>

<style>
  .content-table {
    min-width: 1220px;
  }

  .content-table td,
  .content-table th {
    vertical-align: middle;
  }

  .content-cell {
    max-width: 360px;
    overflow-wrap: anywhere;
    word-break: break-word;
  }

  .content-actions-cell {
    min-width: 340px;
  }

  .content-thumb-cell {
    width: 116px;
    min-width: 116px;
  }

  .content-thumb {
    width: 96px;
    height: 54px;
    display: flex;
    align-items: center;
    justify-content: center;
    border-radius: 0.5rem;
    overflow: hidden;
    background: var(--mdb-secondary-bg);
  }

  .content-thumb img {
    width: 100%;
    height: 100%;
    object-fit: cover;
    display: block;
  }

  .content-preview-trigger {
    padding: 0;
    border: 0;
    color: inherit;
    text-align: left;
    background: transparent;
    cursor: pointer;
  }

  .content-preview-trigger:hover .content-preview-title,
  .content-preview-trigger:focus .content-preview-title {
    color: var(--business-light-link, var(--mdb-warning));
    text-decoration: underline;
  }

  .content-preview-trigger:hover .content-thumb,
  .content-preview-trigger:focus .content-thumb {
    outline: 2px solid rgba(245, 196, 81, 0.75);
    outline-offset: 2px;
  }

  .content-preview-modal .modal-dialog {
    max-width: min(96vw, 1600px);
  }

  .content-preview-frame {
    width: 100%;
    height: min(80vh, 1000px);
    border: 0;
    background: #fff;
  }

  .content-preview-header {
    display: flex;
    flex-wrap: nowrap;
    align-items: center;
    justify-content: space-between;
    gap: 16px;
  }

  .content-preview-header-title {
    min-width: 0;
    margin: 0;
    overflow: hidden;
    text-overflow: ellipsis;
    white-space: nowrap;
  }

  .content-preview-header-actions {
    display: flex;
    flex: 0 0 auto;
    align-items: center;
    gap: 8px;
    margin-left: auto;
  }

  @media (max-width: 575.98px) {
    .content-preview-header {
      flex-wrap: wrap;
      align-items: flex-start;
    }

    .content-preview-header-title {
      width: 100%;
      white-space: normal;
    }

    .content-preview-header-actions {
      width: 100%;
      justify-content: flex-end;
    }
  }

  .content-toolbar {
    display: flex;
    flex-wrap: wrap;
    gap: 1rem;
    align-items: end;
  }

  .content-summary-batch {
    border: 1px solid rgba(255, 193, 7, 0.35);
    background: rgba(255, 193, 7, 0.06);
  }

</style>

<section>
  <div class="row gx-xl-5">
    <div class="col-lg-12 mb-4 mb-lg-0 h-100">
      <div class="card shadow-0">
        <div class="card-body">

          <div class="d-flex flex-column flex-lg-row justify-content-between gap-3">
            <div>
              <h3 class="mb-1">Portal - Conteúdos</h3>
              <p class="text-muted mb-0">Liste os conteúdos editoriais do repositório News, controle a visibilidade no site e acesse os importadores remotos dos parceiros.</p>
            </div>
            <div class="text-lg-end d-flex flex-wrap gap-4">
              <div>
                <div class="small text-muted">Total</div>
                <div class="h4 mb-0"><cfoutput>#LSNumberFormat(qContentStats.total)#</cfoutput></div>
              </div>
              <div>
                <div class="small text-muted">Publicados</div>
                <div class="h4 mb-0"><cfoutput>#LSNumberFormat(qContentStats.total_publicados)#</cfoutput></div>
              </div>
              <div>
                <div class="small text-muted">Não publicados</div>
                <div class="h4 mb-0"><cfoutput>#LSNumberFormat(qContentStats.total_ocultos)#</cfoutput></div>
              </div>
              <div>
                <a href="./?status=pendentes" class="text-warning" title="Ver conteúdos aguardando decisão da curadoria">
                  <div class="small">Pendentes de curadoria</div>
                  <div class="h4 mb-0"><cfoutput>#LSNumberFormat(qContentStats.total_pendentes)#</cfoutput></div>
                </a>
              </div>
              <div>
                <div class="small text-muted">Destaques</div>
                <div class="h4 mb-0 text-warning"><cfoutput>#LSNumberFormat(qContentStats.total_destaques)#</cfoutput></div>
              </div>
            </div>
          </div>

          <hr/>

          <cfif len(trim(URL.summary_notice))>
            <div class="alert <cfif URL.summary_result EQ 'success'>alert-success<cfelse>alert-warning</cfif>" role="status">
              <cfoutput>#encodeForHTML(left(URL.summary_notice, 600))#</cfoutput>
            </div>
          </cfif>
          <cfif len(trim(URL.reimport_notice))>
            <div class="alert <cfif URL.reimport_result EQ 'success'>alert-success<cfelse>alert-warning</cfif>" role="status">
              <cfoutput>#encodeForHTML(left(URL.reimport_notice, 600))#</cfoutput>
            </div>
          </cfif>

          <cfif NOT isDefined("qPerfil") OR NOT qPerfil.recordcount OR NOT qPerfil.is_admin>
            <div class="alert alert-warning mb-0">
              Voce nao tem permissao para acessar o controle de conteudos do Portal.
            </div>
          <cfelseif NOT qContentColumns.recordcount>
            <div class="alert alert-danger mb-0">
              Nao foi possivel localizar a tabela <strong>news.tb_content</strong>.
            </div>
          <cfelse>
            <form method="get" action="./" class="content-toolbar mb-4">
              <input type="hidden" name="pagina" value="1"/>

              <div>
                <label class="form-label">Busca</label>
                <input class="form-control" type="text" name="busca" value="<cfoutput>#encodeForHTMLAttribute(URL.busca)#</cfoutput>" placeholder="Titulo, slug ou resumo"/>
              </div>

              <div>
                <label class="form-label">Canal</label>
                <select class="form-select" name="canal">
                  <option value="">Todos os canais</option>
                  <cfoutput query="qContentTypes">
                    <option value="#encodeForHTMLAttribute(qContentTypes.slug)#" <cfif lCase(trim(URL.canal)) EQ lCase(trim(qContentTypes.slug))>selected</cfif>>#encodeForHTML(qContentTypes.name)#</option>
                  </cfoutput>
                </select>
              </div>

              <div>
                <label class="form-label">Status</label>
                <select class="form-select" name="status">
                  <option value="todos" <cfif VARIABLES.contentStatusFilter EQ "todos">selected</cfif>>Todos</option>
                  <option value="pendentes" <cfif VARIABLES.contentStatusFilter EQ "pendentes">selected</cfif>>Pendentes de curadoria</option>
                  <option value="rejeitados" <cfif VARIABLES.contentStatusFilter EQ "rejeitados">selected</cfif>>Rejeitados</option>
                  <option value="publicados" <cfif VARIABLES.contentStatusFilter EQ "publicados">selected</cfif>>Publicados</option>
                  <option value="ocultos" <cfif VARIABLES.contentStatusFilter EQ "ocultos">selected</cfif>>Não publicados (todos)</option>
                </select>
              </div>

              <div>
                <label class="form-label">Destaque na home</label>
                <select class="form-select" name="destaque">
                  <option value="todos" <cfif VARIABLES.contentFeaturedFilter EQ "todos">selected</cfif>>Todos</option>
                  <option value="sim" <cfif VARIABLES.contentFeaturedFilter EQ "sim">selected</cfif>>Em destaque</option>
                  <option value="nao" <cfif VARIABLES.contentFeaturedFilter EQ "nao">selected</cfif>>Sem destaque</option>
                </select>
              </div>

              <div>
                <button class="btn btn-outline-warning" type="submit">Filtrar</button>
              </div>

              <div>
                <a class="btn btn-outline-secondary" href="<cfoutput>#encodeForHTMLAttribute(VARIABLES.contentAdminBaseUrl)#/admin/importers</cfoutput>" target="_blank" rel="noopener">
                  <i class="fa-solid fa-arrows-rotate me-1"></i>Central de importadores
                </a>
              </div>
            </form>

            <cfif VARIABLES.contentSummaryReady AND qContentSummaryStats.recordcount>
              <cfset VARIABLES.contentSummaryFailed = val(qContentSummaryStats.total_failed[1]) />
              <cfset VARIABLES.contentSummaryRecoverableFailed = val(qContentSummaryStats.total_recoverable_failed[1]) />
              <cfset VARIABLES.contentSummaryPending = val(qContentSummaryStats.total_pending[1]) />
              <cfset VARIABLES.contentSummaryDeferred = val(qContentSummaryStats.total_deferred[1]) />
              <cfset VARIABLES.contentSummaryProcessing = val(qContentSummaryStats.total_processing[1]) />
              <div class="content-summary-batch rounded-3 p-3 mb-4 d-flex flex-column flex-lg-row align-items-lg-center justify-content-between gap-3">
                <div class="d-flex align-items-start gap-3">
                  <div class="text-warning fs-4"><i class="fa-solid fa-wand-magic-sparkles"></i></div>
                  <div>
                    <div class="fw-semibold">Fila de resumos por IA</div>
                    <div class="small text-muted">
                      <cfoutput>
                        #LSNumberFormat(VARIABLES.contentSummaryFailed)# com falha
                        · #LSNumberFormat(VARIABLES.contentSummaryPending)# aguardando
                        <cfif VARIABLES.contentSummaryDeferred GT 0>· #LSNumberFormat(VARIABLES.contentSummaryDeferred)# em espera pela IA</cfif>
                        · #LSNumberFormat(VARIABLES.contentSummaryProcessing)# em processamento
                      </cfoutput>
                    </div>
                    <div class="small text-muted mt-1">O processamento ocorre gradualmente pelo monitor automático, sem bloquear esta página.</div>
                  </div>
                </div>
                <form method="post" action="./?pagina=<cfoutput>#VARIABLES.contentPage#&busca=#urlEncodedFormat(URL.busca)#&canal=#urlEncodedFormat(URL.canal)#&status=#urlEncodedFormat(VARIABLES.contentStatusFilter)#&destaque=#urlEncodedFormat(VARIABLES.contentFeaturedFilter)#</cfoutput>" data-summary-batch-form data-failed-count="<cfoutput>#VARIABLES.contentSummaryRecoverableFailed#</cfoutput>">
                  <input type="hidden" name="content_summary_csrf" value="<cfoutput>#encodeForHTMLAttribute(VARIABLES.contentSummaryCsrf)#</cfoutput>"/>
                  <button class="btn btn-warning text-nowrap" type="submit" name="requeue_failed_summaries" value="1" data-summary-batch-action <cfif VARIABLES.contentSummaryRecoverableFailed LTE 0>disabled</cfif>>
                    <i class="fa-solid fa-rotate me-1"></i>Reprocessar falhas recuperáveis
                  </button>
                </form>
              </div>
            </cfif>

            <form method="post" action="./?pagina=<cfoutput>#VARIABLES.contentPage#&busca=#urlEncodedFormat(URL.busca)#&canal=#urlEncodedFormat(URL.canal)#&status=#urlEncodedFormat(VARIABLES.contentStatusFilter)#&destaque=#urlEncodedFormat(VARIABLES.contentFeaturedFilter)#</cfoutput>" id="contentBulkForm">
              <input type="hidden" name="content_bulk_action" value="apply_status"/>
              <input type="hidden" name="content_summary_csrf" value="<cfoutput>#encodeForHTMLAttribute(VARIABLES.contentSummaryCsrf)#</cfoutput>"/>
              <div class="d-flex flex-wrap align-items-end gap-2 mb-3">
                <div>
                  <label class="form-label mb-1" for="contentBulkStatus">Alterar status dos selecionados</label>
                  <select class="form-select" id="contentBulkStatus" name="bulk_status" required>
                    <option value="">Selecione o novo status</option>
                    <option value="published">Publicado</option>
                    <option value="review">Pendente de curadoria</option>
                    <option value="rejected">Rejeitado</option>
                    <option value="draft">Oculto / Rascunho</option>
                  </select>
                </div>
                <button class="btn btn-warning" type="submit" id="contentBulkSubmit" disabled>Aplicar</button>
                <span class="small text-muted pb-2" id="contentBulkCount">Nenhum conteúdo selecionado</span>
              </div>

              <div class="table-responsive">
              <table class="table table-sm table-striped table-hover content-table">
                <thead>
                  <tr>
                    <th>
                      <input class="form-check-input" type="checkbox" id="contentSelectAll" aria-label="Selecionar todos os conteúdos desta página"/>
                    </th>
                    <th class="content-thumb-cell">Capa</th>
                    <th>ID</th>
                    <th>Titulo</th>
                    <th>Publicacao</th>
                    <th>Status</th>
                    <th class="content-actions-cell">Acoes</th>
                  </tr>
                </thead>
                <tbody>
                  <cfif qContents.recordcount>
                    <cfoutput query="qContents">
                      <cfset VARIABLES.contentPublished = IsBoolean(qContents.published) ? qContents.published : ListFindNoCase("true,1,yes,sim", trim(qContents.published & "")) GT 0/>
                      <cfset VARIABLES.contentEditorialStatus = lCase(trim(qContents.editorial_status & ""))/>
                      <cfset VARIABLES.contentFeatured = IsBoolean(qContents.is_featured) ? qContents.is_featured : ListFindNoCase("true,1,yes,sim", trim(qContents.is_featured & "")) GT 0/>
                      <cfset VARIABLES.contentFeaturedMediaUrl = trim(qContents.featured_media_url & "")/>
                      <cfset VARIABLES.contentCanReimport = VARIABLES.contentImportsReady AND listFindNoCase(VARIABLES.contentReimportSupportedKeys, trim(qContents.importer_key & "")) GT 0/>
                      <cfif len(VARIABLES.contentFeaturedMediaUrl)
                          AND NOT reFindNoCase("^(https?:)?//", VARIABLES.contentFeaturedMediaUrl)
                          AND left(VARIABLES.contentFeaturedMediaUrl, 5) NEQ "data:">
                        <cfif left(VARIABLES.contentFeaturedMediaUrl, 1) EQ "/">
                          <cfset VARIABLES.contentFeaturedMediaUrl = VARIABLES.contentAdminBaseUrl & VARIABLES.contentFeaturedMediaUrl/>
                        <cfelse>
                          <cfset VARIABLES.contentFeaturedMediaUrl = VARIABLES.contentAdminBaseUrl & "/" & VARIABLES.contentFeaturedMediaUrl/>
                        </cfif>
                      </cfif>
                      <tr>
                        <td>
                          <cfif NOT qContents.is_weekly>
                            <input class="form-check-input content-bulk-checkbox" type="checkbox" name="content_ids" value="#qContents.id#" aria-label="Selecionar #encodeForHTMLAttribute(qContents.title)#"/>
                          </cfif>
                        </td>
                        <td class="content-thumb-cell">
                          <button type="button" class="content-preview-trigger"
                            data-preview-url="./preview.cfm?content_id=#urlEncodedFormat(qContents.id)#"
                            data-preview-title="#encodeForHTMLAttribute(qContents.title)#"
                            aria-label="Visualizar notícia #encodeForHTMLAttribute(qContents.title)#">
                            <div class="content-thumb">
                              <cfif len(VARIABLES.contentFeaturedMediaUrl)>
                                <img src="#encodeForHTMLAttribute(VARIABLES.contentFeaturedMediaUrl)#" alt="Capa do conteúdo"/>
                              <cfelse>
                                <i class="fa-regular fa-newspaper text-muted"></i>
                              </cfif>
                            </div>
                          </button>
                        </td>
                        <td>#qContents.id#</td>
                        <td class="content-cell">
                          <button type="button" class="content-preview-trigger"
                            data-preview-url="./preview.cfm?content_id=#urlEncodedFormat(qContents.id)#"
                            data-preview-title="#encodeForHTMLAttribute(qContents.title)#">
                            <div class="fw-semibold content-preview-title">#encodeForHTML(qContents.title)#</div>
                          </button>
                          <div class="small text-muted">
                            <cfif len(trim(qContents.autor_nome))>#encodeForHTML(qContents.autor_nome)#<cfelse>-</cfif> - #encodeForHTML(qContents.canal_nome)#
                          </div>
                        </td>
                        <td class="content-cell">
                          <cfif isDate(qContents.published_at)>
                            #LSDateFormat(qContents.published_at, "dd/mm/yyyy")# às #LSTimeFormat(qContents.published_at, "HH:mm")#
                          <cfelse>
                            <span class="text-muted">-</span>
                          </cfif>
                        </td>
                        <td class="content-cell">
                          <div class="mb-1">
                            <span class="badge <cfif VARIABLES.contentPublished>badge-success<cfelseif VARIABLES.contentEditorialStatus EQ "review">badge-warning text-dark<cfelseif VARIABLES.contentEditorialStatus EQ "rejected">badge-secondary<cfelse>badge-danger</cfif>">
                              <cfif VARIABLES.contentPublished>Exibido<cfelseif VARIABLES.contentEditorialStatus EQ "rejected">Rejeitado<cfelseif qContents.weekly_late>Aguardando aprovação tardia<cfelseif qContents.is_weekly AND NOT qContents.weekly_open>Prazo encerrado<cfelseif qContents.is_weekly AND VARIABLES.contentEditorialStatus EQ "approved"><cfif qContents.weekly_valid>Aprovado e agendado<cfelse>Revisar novamente</cfif><cfelseif VARIABLES.contentEditorialStatus EQ "review">Pendente de curadoria<cfelse>Oculto</cfif>
                            </span>
                            <cfif qContents.is_weekly AND NOT VARIABLES.contentPublished>
                              <div class="small"><cfif qContents.weekly_late>Data editorial<cfelseif qContents.weekly_retro>Edição retroativa<cfelse>Fechamento semanal</cfif> · #encodeForHTML(qContents.weekly_due)# (Brasília)</div>
                            </cfif>
                          </div>
                          <cfif VARIABLES.contentFeatured>
                            <div><span class="badge badge-warning text-dark"><i class="fa-solid fa-star me-1"></i>Destaque na home</span></div>
                          </cfif>
                          <cfif VARIABLES.contentSummaryReady AND qContents.summary_policy EQ "summary_link">
                            <div class="small mt-2">
                              <cfif qContents.summary_status EQ "done">
                                <span class="text-success"><i class="fa-solid fa-wand-magic-sparkles me-1"></i>Resumo por IA concluído</span>
                              <cfelseif qContents.summary_status EQ "processing">
                                <span class="text-info"><i class="fa-solid fa-spinner me-1"></i>Resumo em processamento</span>
                              <cfelseif qContents.summary_status EQ "pending">
                                <cfif findNoCase("OpenAI",qContents.summary_error) AND findNoCase("HTTP",qContents.summary_error)>
                                  <span class="text-warning" title="#encodeForHTMLAttribute(left(qContents.summary_error, 500))#"><i class="fa-solid fa-pause me-1"></i>IA temporariamente indisponível; tentativa preservada</span>
                                <cfelse>
                                  <span class="text-warning"><i class="fa-regular fa-clock me-1"></i>Resumo aguardando processamento</span>
                                </cfif>
                              <cfelseif qContents.summary_status EQ "failed">
                                <span class="text-danger" title="#encodeForHTMLAttribute(left(qContents.summary_error, 500))#"><i class="fa-solid fa-triangle-exclamation me-1"></i>Falha no resumo</span>
                              <cfelse>
                                <span class="text-muted"><i class="fa-solid fa-wand-magic-sparkles me-1"></i>Resumo ainda não processado</span>
                              </cfif>
                            </div>
                          </cfif>
                        </td>
                        <td class="content-actions-cell">
                          <div class="d-flex flex-wrap gap-2">
                            <button class="btn btn-sm btn-outline-primary" type="submit"
                              name="reimport_content_id" value="#qContents.id#"
                              formnovalidate
                              data-reimport-action
                              <cfif NOT VARIABLES.contentCanReimport>disabled</cfif>
                              title="<cfif VARIABLES.contentCanReimport>Buscar novamente este item no importador #encodeForHTMLAttribute(qContents.importer_key)# e atualizar os dados importados, preservando o estado editorial.<cfelseif len(trim(qContents.importer_key & ''))>O importador #encodeForHTMLAttribute(qContents.importer_key)# não oferece reimportação individual.<cfelse>Este conteúdo não possui vínculo com um importador.</cfif>">
                              <i class="fa-solid fa-rotate me-1"></i>Reimportar
                            </button>
                            <cfif VARIABLES.contentSummaryReady AND qContents.summary_policy EQ "summary_link">
                              <button class="btn btn-sm btn-outline-info" type="submit"
                                name="process_summary_id" value="#qContents.id#"
                                formnovalidate
                                data-summary-action
                                data-summary-reprocess="#(len(trim(qContents.excerpt & '')) GT 0 OR qContents.summary_status EQ 'done') ? 'true' : 'false'#"
                                <cfif qContents.summary_status EQ "processing">disabled</cfif>
                                title="<cfif NOT qContents.summary_source_available>A fonte disponível será validada pelo processador antes da execução.<cfelseif len(trim(qContents.excerpt & ''))>Gerar novamente o resumo deste conteúdo.<cfelse>Gerar o resumo deste conteúdo.</cfif>">
                                <i class="fa-solid fa-wand-magic-sparkles me-1"></i><cfif len(trim(qContents.excerpt & "")) GT 0 OR qContents.summary_status EQ "done">Reprocessar resumo<cfelse>Processar resumo</cfif>
                              </button>
                            </cfif>
                            <cfif qContents.is_weekly AND NOT VARIABLES.contentPublished>
                              <cfif qContents.weekly_open AND VARIABLES.contentEditorialStatus EQ "review">
                                <cfif qContents.weekly_late>
                                <button class="btn btn-sm btn-success" type="submit" formnovalidate
                                  data-weekly-late="#encodeForHTMLAttribute(qContents.weekly_due)#"
                                  name="weekly_late_approval" value="#qContents.id#:#qContents.weekly_revision#">Aprovar e publicar agora</button>
                                <cfelseif qContents.weekly_retro>
                                <button class="btn btn-sm btn-success" type="submit" formnovalidate data-weekly-retro
                                  name="weekly_retro_approval" value="#qContents.id#:#qContents.weekly_revision#">Aprovar e publicar com data de #encodeForHTML(qContents.weekly_due)#</button>
                                <cfelse>
                                <button class="btn btn-sm btn-success" type="submit" formnovalidate data-weekly-approve
                                  name="weekly_approval" value="#qContents.id#:#qContents.weekly_revision#">Aprovar para #encodeForHTML(qContents.weekly_due)#</button>
                                <button class="btn btn-sm btn-outline-secondary" type="submit" formnovalidate data-weekly-cover
                                  name="weekly_cover" value="#qContents.id#:#qContents.weekly_revision#">Gerar outra capa</button>
                                </cfif>
                              </cfif>
                            <cfelse>
                            <a class="btn btn-sm <cfif VARIABLES.contentPublished>btn-outline-danger<cfelse>btn-outline-success</cfif>" href="./?acao=pub_status&content_id=#qContents.id#&published=#NOT VARIABLES.contentPublished#&pagina=#VARIABLES.contentPage#&busca=#urlEncodedFormat(URL.busca)#&canal=#urlEncodedFormat(URL.canal)#&status=#urlEncodedFormat(VARIABLES.contentStatusFilter)#&destaque=#urlEncodedFormat(VARIABLES.contentFeaturedFilter)#">
                              <cfif VARIABLES.contentPublished>Ocultar<cfelse>Exibir</cfif>
                            </a>
                            </cfif>
                            <cfif VARIABLES.contentEditorialStatus EQ "review">
                              <a class="btn btn-sm btn-outline-danger" href="./?acao=editorial_status&content_id=#qContents.id#&editorial_status=rejected&pagina=#VARIABLES.contentPage#&busca=#urlEncodedFormat(URL.busca)#&canal=#urlEncodedFormat(URL.canal)#&status=#urlEncodedFormat(VARIABLES.contentStatusFilter)#&destaque=#urlEncodedFormat(VARIABLES.contentFeaturedFilter)#" onclick="return confirm('Rejeitar este conteúdo e mantê-lo oculto?');">
                                Rejeitar
                              </a>
                            <cfelseif NOT VARIABLES.contentPublished AND (listFindNoCase("rejected,draft", VARIABLES.contentEditorialStatus) OR (qContents.is_weekly AND VARIABLES.contentEditorialStatus EQ "approved"))>
                              <a class="btn btn-sm btn-outline-warning" href="./?acao=editorial_status&content_id=#qContents.id#&editorial_status=review&pagina=#VARIABLES.contentPage#&busca=#urlEncodedFormat(URL.busca)#&canal=#urlEncodedFormat(URL.canal)#&status=#urlEncodedFormat(VARIABLES.contentStatusFilter)#&destaque=#urlEncodedFormat(VARIABLES.contentFeaturedFilter)#">
                                Retornar à curadoria
                              </a>
                            </cfif>
                            <cfif VARIABLES.contentHasIsFeatured>
                              <cfif VARIABLES.contentPublished OR VARIABLES.contentFeatured>
                                <a class="btn btn-sm <cfif VARIABLES.contentFeatured>btn-warning<cfelse>btn-outline-warning</cfif>" href="./?acao=destaque&content_id=#qContents.id#&featured=#NOT VARIABLES.contentFeatured#&pagina=#VARIABLES.contentPage#&busca=#urlEncodedFormat(URL.busca)#&canal=#urlEncodedFormat(URL.canal)#&status=#urlEncodedFormat(VARIABLES.contentStatusFilter)#&destaque=#urlEncodedFormat(VARIABLES.contentFeaturedFilter)#" title="<cfif VARIABLES.contentFeatured>Remover da home<cfelse>Destacar na home</cfif>">
                                  <i class="fa-<cfif VARIABLES.contentFeatured>solid<cfelse>regular</cfif> fa-star me-1"></i><cfif VARIABLES.contentFeatured>Remover destaque<cfelse>Destacar</cfif>
                                </a>
                              </cfif>
                            </cfif>
                            <a class="btn btn-sm btn-outline-secondary" href="#encodeForHTMLAttribute(reReplace(VARIABLES.contentAdminBaseUrl, "/+$", "") & "/admin/content_edit?id=" & qContents.id)#" target="_blank" rel="noopener">
                              Editar
                            </a>
                          </div>
                        </td>
                      </tr>
                    </cfoutput>
                  <cfelse>
                    <tr>
                      <td colspan="7" class="text-center text-muted py-4">Nenhum conteudo encontrado para este recorte.</td>
                    </tr>
                  </cfif>
                </tbody>
              </table>
              </div>
            </form>

            <cfif VARIABLES.contentTotalPages GT 1>
              <nav aria-label="Paginacao de conteudos">
                <ul class="pagination pagination-sm justify-content-center flex-wrap mt-3 mb-0">
                  <cfoutput>
                    <li class="page-item <cfif VARIABLES.contentPage LTE 1>disabled</cfif>">
                      <a class="page-link" href="./?pagina=#max(1, VARIABLES.contentPage - 1)#&busca=#urlEncodedFormat(URL.busca)#&canal=#urlEncodedFormat(URL.canal)#&status=#urlEncodedFormat(VARIABLES.contentStatusFilter)#&destaque=#urlEncodedFormat(VARIABLES.contentFeaturedFilter)#">Anterior</a>
                    </li>
                  </cfoutput>

                  <cfloop from="#max(1, VARIABLES.contentPage - 3)#" to="#min(VARIABLES.contentTotalPages, VARIABLES.contentPage + 3)#" index="contentPageIndex">
                    <cfoutput>
                      <li class="page-item <cfif contentPageIndex EQ VARIABLES.contentPage>active</cfif>">
                        <a class="page-link" href="./?pagina=#contentPageIndex#&busca=#urlEncodedFormat(URL.busca)#&canal=#urlEncodedFormat(URL.canal)#&status=#urlEncodedFormat(VARIABLES.contentStatusFilter)#&destaque=#urlEncodedFormat(VARIABLES.contentFeaturedFilter)#">#contentPageIndex#</a>
                      </li>
                    </cfoutput>
                  </cfloop>

                  <cfoutput>
                    <li class="page-item <cfif VARIABLES.contentPage GTE VARIABLES.contentTotalPages>disabled</cfif>">
                      <a class="page-link" href="./?pagina=#min(VARIABLES.contentTotalPages, VARIABLES.contentPage + 1)#&busca=#urlEncodedFormat(URL.busca)#&canal=#urlEncodedFormat(URL.canal)#&status=#urlEncodedFormat(VARIABLES.contentStatusFilter)#&destaque=#urlEncodedFormat(VARIABLES.contentFeaturedFilter)#">Proxima</a>
                    </li>
                  </cfoutput>
                </ul>
              </nav>
            </cfif>

          </cfif>
        </div>
      </div>
    </div>
  </div>
</section>

<div class="modal fade content-preview-modal" id="contentPreviewModal" tabindex="-1" aria-labelledby="contentPreviewModalLabel" aria-hidden="true">
  <div class="modal-dialog modal-xl modal-dialog-centered modal-dialog-scrollable">
    <div class="modal-content">
      <div class="modal-header content-preview-header">
        <h5 class="modal-title content-preview-header-title" id="contentPreviewModalLabel">Prévia da notícia</h5>
        <div class="content-preview-header-actions">
          <a class="btn btn-sm btn-outline-warning" id="contentPreviewOpenLink" href="#" target="_blank" rel="noopener noreferrer">
            Abrir em nova aba
          </a>
          <button type="button" class="btn-close" data-mdb-dismiss="modal" aria-label="Fechar"></button>
        </div>
      </div>
      <div class="modal-body p-0">
        <iframe class="content-preview-frame" id="contentPreviewFrame" title="Prévia da notícia" loading="lazy" sandbox=""></iframe>
      </div>
    </div>
  </div>
</div>

<script>
  document.addEventListener('DOMContentLoaded', function () {
    const modalElement = document.getElementById('contentPreviewModal');
    const modalTitle = document.getElementById('contentPreviewModalLabel');
    const modalLink = document.getElementById('contentPreviewOpenLink');
    const previewFrame = document.getElementById('contentPreviewFrame');
    const closeButton = modalElement ? modalElement.querySelector('[data-mdb-dismiss="modal"]') : null;
    const bulkForm = document.getElementById('contentBulkForm');
    const selectAll = document.getElementById('contentSelectAll');
    const bulkCheckboxes = Array.from(document.querySelectorAll('.content-bulk-checkbox'));
    const bulkSubmit = document.getElementById('contentBulkSubmit');
    const bulkCount = document.getElementById('contentBulkCount');
    const summaryBatchForm = document.querySelector('[data-summary-batch-form]');

    if (summaryBatchForm) {
      summaryBatchForm.addEventListener('submit', function () {
        const batchButton = summaryBatchForm.querySelector('[data-summary-batch-action]');
        if (batchButton) {
          batchButton.setAttribute('aria-disabled', 'true');
          batchButton.classList.add('disabled');
          batchButton.innerHTML = '<i class="fa-solid fa-spinner fa-spin me-1"></i>Enfileirando…';
        }
      });
    }

    function updateBulkSelection() {
      const selectedCount = bulkCheckboxes.filter(function (checkbox) {
        return checkbox.checked;
      }).length;

      if (bulkSubmit) {
        bulkSubmit.disabled = selectedCount === 0;
      }
      if (bulkCount) {
        bulkCount.textContent = selectedCount === 0
          ? 'Nenhum conteúdo selecionado'
          : selectedCount + (selectedCount === 1 ? ' conteúdo selecionado' : ' conteúdos selecionados');
      }
      if (selectAll) {
        selectAll.checked = bulkCheckboxes.length > 0 && selectedCount === bulkCheckboxes.length;
        selectAll.indeterminate = selectedCount > 0 && selectedCount < bulkCheckboxes.length;
      }
    }

    if (selectAll) {
      selectAll.addEventListener('change', function () {
        bulkCheckboxes.forEach(function (checkbox) {
          checkbox.checked = selectAll.checked;
        });
        updateBulkSelection();
      });
    }

    bulkCheckboxes.forEach(function (checkbox) {
      checkbox.addEventListener('change', updateBulkSelection);
    });

    if (bulkForm) {
      bulkForm.addEventListener('submit', function (event) {
        if (event.submitter && event.submitter.matches('[data-weekly-cover]')) {
          if (bulkForm.dataset.rendering || !window.confirm('Substituir a capa por uma nova imagem? A IA terá novo custo. O texto não será alterado.')) {
            event.preventDefault();
            return;
          }
          bulkForm.dataset.rendering = 'true';
          event.submitter.textContent = 'Gerando capa…';
          return;
        }
        if (event.submitter && event.submitter.matches('[data-weekly-late]')) {
          const due = event.submitter.dataset.weeklyLate;
          if (!window.confirm('Aprovar esta versão e publicar agora? A data editorial será ' + due + ' (horário de Brasília).')) event.preventDefault();
          return;
        }
        if (event.submitter && event.submitter.matches('[data-weekly-retro]')) {
          if (!window.confirm(event.submitter.textContent.trim() + ' (horário de Brasília)?')) event.preventDefault();
          return;
        }
        if (event.submitter && event.submitter.matches('[data-weekly-approve]')) {
          if (!window.confirm(event.submitter.textContent.trim() + ' (horário de Brasília)?')) event.preventDefault();
          return;
        }
        const summaryButton = event.submitter && event.submitter.matches('[data-summary-action]')
          ? event.submitter
          : null;
        const reimportButton = event.submitter && event.submitter.matches('[data-reimport-action]')
          ? event.submitter
          : null;
        if (reimportButton) {
          if (!window.confirm('Reimportar este conteúdo a partir da fonte original? Os dados importados serão atualizados, mas o status editorial, a publicação e o destaque serão preservados.')) {
            event.preventDefault();
            return;
          }
          reimportButton.setAttribute('aria-disabled', 'true');
          reimportButton.classList.add('disabled');
          reimportButton.innerHTML = '<i class="fa-solid fa-spinner fa-spin me-1"></i>Reimportando…';
          return;
        }
        if (summaryButton) {
          if (summaryButton.dataset.summaryReprocess === 'true'
              && !window.confirm('Gerar novamente o resumo por IA deste conteúdo? O resumo atual só será substituído se a nova versão for validada.')) {
            event.preventDefault();
            return;
          }
          summaryButton.setAttribute('aria-disabled', 'true');
          summaryButton.classList.add('disabled');
          summaryButton.innerHTML = '<i class="fa-solid fa-spinner fa-spin me-1"></i>Processando…';
          return;
        }

        const selectedCount = bulkCheckboxes.filter(function (checkbox) {
          return checkbox.checked;
        }).length;
        const selectedStatus = document.getElementById('contentBulkStatus');

        if (selectedCount === 0 || !selectedStatus || !selectedStatus.value) {
          event.preventDefault();
          window.alert('Selecione ao menos um conteúdo e o novo status.');
          return;
        }

        if (!window.confirm('Aplicar o novo status a ' + selectedCount + (selectedCount === 1 ? ' conteúdo?' : ' conteúdos?'))) {
          event.preventDefault();
        }
      });
    }

    if (!modalElement || !previewFrame) {
      return;
    }

    const ModalConstructor = window.mdb && window.mdb.Modal
      ? window.mdb.Modal
      : (window.bootstrap && window.bootstrap.Modal ? window.bootstrap.Modal : null);
    const previewModal = ModalConstructor ? new ModalConstructor(modalElement) : null;

    document.querySelectorAll('.content-preview-trigger').forEach(function (trigger) {
      trigger.addEventListener('click', function (event) {
        event.preventDefault();

        const previewUrl = trigger.dataset.previewUrl || '';
        const previewTitle = trigger.dataset.previewTitle || 'Prévia da notícia';

        modalTitle.textContent = previewTitle;
        modalLink.href = previewUrl;
        previewFrame.src = previewUrl;

        if (previewModal) {
          previewModal.show();
        }
      });
    });

    if (closeButton && previewModal) {
      closeButton.addEventListener('click', function () {
        previewModal.hide();
      });
    }

    function clearPreview() {
      previewFrame.removeAttribute('src');
    }

    modalElement.addEventListener('hidden.mdb.modal', clearPreview);
    modalElement.addEventListener('hidden.bs.modal', clearPreview);
  });
</script>
