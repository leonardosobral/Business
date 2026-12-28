<cfif getBaseTemplatePath() EQ getCurrentTemplatePath()><cfheader statuscode="404"/><cfabort/></cfif>
<link rel="stylesheet" href="/administracao/usuarios/assets/strava-inativos.css?v=20261228-3"/>
<section class="business-panel si-panel" aria-labelledby="si-title">
  <div class="d-flex flex-wrap align-items-center justify-content-between gap-2 mb-2">
    <h3 class="h5 mb-0" id="si-title">Contas vinculadas ao Strava</h3>
    <a href="<cfoutput>#encodeForHTMLAttribute(VARIABLES.siCurrentHref)#</cfoutput>" class="btn btn-sm btn-outline-secondary">
      <i class="fa-solid fa-rotate me-1" aria-hidden="true"></i>Atualizar lista
    </a>
  </div>
  <nav class="d-flex flex-wrap align-items-center gap-2 mb-3" aria-label="Filtros rápidos do Strava">
    <span class="small text-muted">Atalhos</span>
    <cfoutput>
      <a href="#encodeForHTMLAttribute(VARIABLES.userManagerListHref & '&aba=strava_inativos')#" class="btn btn-sm btn-outline-warning">Prioritários</a>
      <a href="#encodeForHTMLAttribute(VARIABLES.userManagerListHref & '&aba=strava_inativos&si_desafios=sem&si_go=sem')#" class="btn btn-sm btn-outline-warning">Sem desafios e sem Go Runners</a>
    </cfoutput>
  </nav>
  <form id="si-filters" action="./" method="get" autocomplete="off" class="business-filterbar mb-2">
    <input type="hidden" name="aba" value="strava_inativos"/>
    <cfoutput>
      <input type="hidden" name="pagina" value="#VARIABLES.userManagerPage#"/>
      <input type="hidden" name="busca" value="#encodeForHTMLAttribute(VARIABLES.userManagerSearch)#"/>
      <input type="hidden" name="status" value="#encodeForHTMLAttribute(VARIABLES.userManagerStatus)#"/>
      <input type="hidden" name="papel" value="#encodeForHTMLAttribute(VARIABLES.userManagerRole)#"/>
      <input type="hidden" name="aquisicao_dias" value="#structKeyExists(URL,'aquisicao_dias') ? val(URL.aquisicao_dias) : 30#"/>
    </cfoutput>
    <fieldset id="si-fields">
      <legend class="visually-hidden">Filtros de contas vinculadas ao Strava</legend>
      <label>Desafios
        <select name="si_desafios" class="form-select">
          <option value="todos" <cfif VARIABLES.siFilters.desafios EQ "todos">selected</cfif>>Todos</option>
          <option value="sem" <cfif VARIABLES.siFilters.desafios EQ "sem">selected</cfif>>Sem inscrição</option>
          <option value="com" <cfif VARIABLES.siFilters.desafios EQ "com">selected</cfif>>Com inscrição</option>
        </select>
      </label>
      <label>Go Runners
        <select name="si_go" class="form-select">
          <option value="todos" <cfif VARIABLES.siFilters.go EQ "todos">selected</cfif>>Todos</option>
          <option value="sem" <cfif VARIABLES.siFilters.go EQ "sem">selected</cfif>>Sem cadastro</option>
          <option value="com" <cfif VARIABLES.siFilters.go EQ "com">selected</cfif>>Com cadastro</option>
        </select>
      </label>
      <label>Atividade do Strava
        <select name="si_atividade" class="form-select">
          <option value="todos" <cfif VARIABLES.siFilters.atividade EQ "todos">selected</cfif>>Todos</option>
          <option value="sem90" <cfif VARIABLES.siFilters.atividade EQ "sem90">selected</cfif>>Sem registro em 90 dias</option>
          <option value="sem6" <cfif VARIABLES.siFilters.atividade EQ "sem6">selected</cfif>>Sem registro em 6 meses</option>
          <option value="com90" <cfif VARIABLES.siFilters.atividade EQ "com90">selected</cfif>>Com registro em 90 dias</option>
          <option value="com6" <cfif VARIABLES.siFilters.atividade EQ "com6">selected</cfif>>Com registro em 6 meses</option>
        </select>
      </label>
      <label>Cadastro no Road Runners
        <select name="si_cadastro" class="form-select">
          <option value="todos" <cfif VARIABLES.siFilters.cadastro EQ "todos">selected</cfif>>Todos</option>
          <option value="antigo" <cfif VARIABLES.siFilters.cadastro EQ "antigo">selected</cfif>>Há mais de 6 meses</option>
          <option value="recente" <cfif VARIABLES.siFilters.cadastro EQ "recente">selected</cfif>>Nos últimos 6 meses</option>
        </select>
      </label>
      <label>Vínculo com o Strava
        <select name="si_vinculo" class="form-select">
          <option value="todos" <cfif VARIABLES.siFilters.vinculo EQ "todos">selected</cfif>>Todos</option>
          <option value="regular" <cfif VARIABLES.siFilters.vinculo EQ "regular">selected</cfif>>Regular e exclusivo</option>
        </select>
      </label>
      <label>Buscar em todas as páginas
        <input type="search" class="form-control" name="si_busca" maxlength="120" value="<cfoutput>#encodeForHTMLAttribute(VARIABLES.siFilters.busca)#</cfoutput>" placeholder="Nome, e-mail ou ID"/>
      </label>
      <button type="submit" class="btn btn-warning">Aplicar filtros</button>
    </fieldset>
    <p role="status" class="small text-warning mt-2 mb-0" id="si-pending" hidden>Os filtros mudaram. Aplique os filtros para atualizar os resultados e selecionar atletas.</p>
  </form>
  <p class="small text-muted mb-2">
    Os filtros consideram inscrições antigas ou pendentes e notificações de atividades recebidas pelo RR.
    O atalho <strong>Prioritários</strong> reúne contas ativas com mais de seis meses e vínculo regular e exclusivo,
    sem inscrições em desafios, sem cadastro vigente no Go Runners e sem registros do Strava nos últimos seis meses.
  </p>
  <cfif VARIABLES.stravaListError>
    <p role="alert" class="text-warning mb-0">Não foi possível verificar todos os critérios. Atualize a lista para tentar novamente.</p>
  <cfelse>
    <div class="d-flex flex-wrap align-items-center justify-content-between gap-2 my-3">
      <cfoutput>
        <div>Contas encontradas <strong>#LSNumberFormat(VARIABLES.siTotal)#</strong>
          <span class="text-muted mx-1" aria-hidden="true">·</span>
          Disponíveis para o lote <strong>#LSNumberFormat(VARIABLES.siEligibleTotal)#</strong>
        </div>
        <cfif VARIABLES.siPages GT 1>
          <nav class="d-flex align-items-center flex-wrap gap-2 small" aria-label="Páginas de contas do Strava">
            <cfif VARIABLES.siPage GT 1>
              <a rel="prev" class="btn btn-sm btn-outline-secondary" href="#encodeForHTMLAttribute(VARIABLES.siPageHref & (VARIABLES.siPage - 1))#">Anterior</a>
            </cfif>
            <span>Página #VARIABLES.siPage# de #VARIABLES.siPages#</span>
            <cfif VARIABLES.siPage LT VARIABLES.siPages>
              <a rel="next" class="btn btn-sm btn-outline-secondary" href="#encodeForHTMLAttribute(VARIABLES.siPageHref & (VARIABLES.siPage + 1))#">Próxima</a>
            </cfif>
          </nav>
        </cfif>
      </cfoutput>
    </div>
    <cfif NOT qStravaInativos.recordCount>
      <p class="business-empty-state mb-0" role="status">Nenhuma conta corresponde aos filtros desta página.</p>
    <cfelse>
      <div id="strava-inativos" data-csrf="<cfoutput>#encodeForHTMLAttribute(VARIABLES.userManagerCsrf)#</cfoutput>"
           data-context="<cfoutput>#encodeForHTMLAttribute(VARIABLES.siBatchContext)#</cfoutput>"
           data-total="<cfoutput>#VARIABLES.siEligibleTotal#</cfoutput>">
        <noscript><p role="alert" class="text-warning">Ative o JavaScript para selecionar e desvincular atletas.</p></noscript>
        <h4 class="h6 mb-2">Desvincular e liberar vaga em lote</h4>
        <div class="si-toolbar business-filterbar">
          <div>
            <label for="si-search" class="form-label mb-1">Filtrar nesta página (<cfoutput>#qStravaInativos.recordCount#</cfoutput>)</label>
            <input id="si-search" class="form-control" type="search" autocomplete="off" placeholder="Filtro rápido por nome, e-mail ou ID" aria-describedby="si-hint" disabled/>
            <small class="text-muted" id="si-hint">O filtro rápido desmarca quem ficar oculto.</small>
          </div>
          <div>
            <label class="si-check">
              <input type="checkbox" id="si-all" autocomplete="off" disabled/>
              <span>Selecionar todos os disponíveis e visíveis (<span id="si-visible">0</span>)</span>
            </label>
            <div class="d-flex align-items-center gap-2 small">
              <strong id="si-selected" role="status">Nenhum selecionado</strong>
              <button class="btn btn-sm btn-link" type="button" id="si-clear" disabled>Limpar</button>
            </div>
          </div>
          <button type="button" id="si-review" class="btn btn-outline-warning" aria-haspopup="dialog" disabled>
            Revisar seleção desta página
          </button>
        </div>
        <div class="si-global">
          <small class="text-muted" id="si-all-hint">A revisão de todas as páginas inclui todas as contas disponíveis nos filtros aplicados, mesmo sem marcação individual.</small>
          <button type="button" id="si-review-all" class="btn btn-outline-danger" aria-haspopup="dialog" aria-describedby="si-all-hint" disabled>
            Revisar todas as páginas (<cfoutput>#VARIABLES.siEligibleTotal#</cfoutput>)
          </button>
        </div>
        <p id="si-preview-message" class="text-warning small mb-1" role="status"></p>
        <div id="si-report" class="business-panel my-2" hidden>
          <div class="d-flex flex-wrap align-items-center justify-content-between gap-2">
            <strong role="status" id="si-summary"></strong>
            <button class="btn btn-sm btn-outline-warning" type="button" id="si-stop">Parar após o atleta atual</button>
          </div>
          <progress id="si-progress" class="w-100" aria-label="Progresso do lote" value="0" max="1"></progress>
          <div role="alert" id="si-alert" class="text-warning small"></div>
          <details id="si-issues" hidden>
            <summary>Contas ignoradas ou que precisam de revisão</summary>
            <ul id="si-exceptions" class="small"></ul>
          </details>
        </div>
        <div class="si-scroll mt-2" role="region" aria-label="Atletas para revisão" tabindex="0">
          <table class="table table-sm user-manager-table business-table mb-0">
            <caption class="visually-hidden">Contas com vínculo ao Strava para revisão</caption>
            <thead><tr>
              <th scope="col">ID RR</th><th scope="col">Atleta</th><th scope="col">Strava</th>
              <th scope="col">Cadastro RR</th><th scope="col">Participação</th><th scope="col">Atividade do Strava</th>
              <th scope="col">Lote</th>
            </tr></thead>
            <tbody>
              <cfoutput query="qStravaInativos">
                <tr data-id="#qStravaInativos.id#" data-revision="#encodeForHTMLAttribute(qStravaInativos.strava_revision)#" data-eligible="#userManagerBoolean(qStravaInativos.eligible) ? '1' : '0'#">
                  <td><label class="si-check">
                    <input type="checkbox" class="si-pick" autocomplete="off" disabled aria-label="Selecionar atleta RR #qStravaInativos.id#"/>
                    <span>###qStravaInativos.id#</span>
                  </label></td>
                  <td>
                    <a class="si-athlete" href="./?user_id=#qStravaInativos.id#" target="_blank" rel="noopener noreferrer">
                      <span class="si-name">#encodeForHTML(userManagerDisplayValue(qStravaInativos.name, "Sem nome"))#</span>
                      <i class="fa-solid fa-arrow-up-right-from-square ms-1 small" aria-hidden="true"></i>
                      <span class="visually-hidden"> (abrir ficha em nova aba)</span>
                    </a>
                    <div class="si-email small text-muted">#encodeForHTML(qStravaInativos.email)#</div>
                  </td>
                  <td data-label="Strava">
                    <span class="si-strava">#qStravaInativos.strava_id#</span>
                    <div class="small">#qStravaInativos.link_status EQ 'ativo' ? 'Regular' : (qStravaInativos.link_status EQ 'reconectar' ? 'Reconectar' : 'Sem permissão')#</div>
                    <div class="small text-muted">#userManagerBoolean(qStravaInativos.shared) ? 'Compartilhado' : 'Exclusivo'#</div>
                  </td>
                  <td data-label="Cadastro RR">
                    #dateFormat(qStravaInativos.data_criacao, "dd/mm/yyyy")#
                    <div class="small text-muted">#userManagerBoolean(qStravaInativos.rr_enabled) ? 'Conta ativa' : 'Conta inativa'#</div>
                  </td>
                  <td data-label="Participação" class="small">
                    <div>#userManagerBoolean(qStravaInativos.has_challenge) ? 'Com desafio' : 'Sem desafio'#</div>
                    <div>#userManagerBoolean(qStravaInativos.has_go) ? 'Com Go Runners' : 'Sem Go Runners'#</div>
                  </td>
                  <td data-label="Atividade do Strava" class="small">
                    #qStravaInativos.activity_band EQ 1 ? 'Nos últimos 90 dias' : (qStravaInativos.activity_band EQ 2 ? 'Entre 91 dias e 6 meses' : 'Sem registro em 6 meses')#
                  </td>
                  <td data-label="Lote" class="si-result small">#userManagerBoolean(qStravaInativos.eligible) ? 'Disponível' : (qStravaInativos.block_reason EQ 'shared' ? 'Vínculo compartilhado' : (qStravaInativos.block_reason EQ 'deleted' ? 'Conta excluída' : 'Sem credenciais para revogar'))#</td>
                </tr>
              </cfoutput>
            </tbody>
          </table>
          <p id="si-empty" class="p-3 mb-0 text-muted" role="status" hidden>Nenhum atleta corresponde à busca.</p>
        </div>
        <dialog id="si-dialog" aria-labelledby="si-question" aria-describedby="si-scope si-risk si-effects">
          <h4 class="h5" id="si-question">Desvincular <span id="si-count"></span> do Strava?</h4>
          <strong id="si-scope"></strong>
          <div class="small text-muted mb-2" id="si-applied"></div>
          <div id="si-risk" class="business-empty-state small"></div>
          <p class="small my-2" id="si-effects">Cada conta será verificada novamente. A revogação interrompe a sincronização e pode afetar desafios e o Go Runners. As atividades já importadas serão mantidas. A atualização das vagas pode demorar.</p>
          <ol id="si-list" class="small" tabindex="0" aria-label="Atletas selecionados"></ol>
          <label class="si-check mb-3">
            <input type="checkbox" id="si-confirm" autocomplete="off"/>
            <span>Confirmo a revogação para <strong id="si-confirm-count"></strong> desta lista. Só o atleta poderá autorizar uma nova conexão.</span>
          </label>
          <div class="d-flex flex-wrap justify-content-end gap-2">
            <button type="button" class="btn btn-outline-secondary" id="si-cancel" autofocus>Cancelar</button>
            <button type="button" class="btn btn-danger" id="si-start" disabled>Desvincular e liberar vaga</button>
          </div>
        </dialog>
        <script src="/administracao/usuarios/assets/strava-inativos.js?v=20261228-3" defer></script>
      </div>
    </cfif>
  </cfif>
</section>
