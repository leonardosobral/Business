<cfparam name="VARIABLES.resultImportLinkFilter" default=""/>
<cfparam name="VARIABLES.resultImportRunReport" default="#[]#"/>
<cfscript>
function resultImportProcessingMeta(required string statusValue) {
    var normalized = lCase(trim(arguments.statusValue));
    var statuses = {
        pendente = { label = "Pendente", className = "warning" },
        nao_importar = { label = "Não importar", className = "danger" },
        aguardando_dados = { label = "Aguardando dados", className = "secondary" },
        testes = { label = "Testes", className = "secondary" },
        processando = { label = "Processando", className = "info" },
        processado = { label = "Processado", className = "success" },
        falhou = { label = "Falhou", className = "danger" },
        cancelado = { label = "Cancelado", className = "secondary" },
        arquivado = { label = "Arquivado", className = "secondary" }
    };

    return structKeyExists(statuses, normalized)
        ? statuses[normalized]
        : { label = len(normalized) ? normalized : "Desconhecido", className = "secondary" };
}

function resultImportPublicationMeta(required string statusValue) {
    var normalized = lCase(trim(arguments.statusValue));
    var statuses = {
        extraoficial = { label = "Extraoficial", className = "warning" },
        final = { label = "Final", className = "success" },
        atualizacao = { label = "Atualização", className = "info" }
    };

    return structKeyExists(statuses, normalized)
        ? statuses[normalized]
        : { label = len(normalized) ? normalized : "Desconhecido", className = "secondary" };
}

function resultImportOpenResultsMeta(required boolean enabled) {
    return arguments.enabled
        ? { label = "Importar", className = "success" }
        : { label = "Não importar", className = "danger" };
}

function resultImportHoldMeta(required string reason) {
    switch (arguments.reason) {
        case "provider_denied":
            return { label = "Pelo provedor", detail = "Na última checagem, o event.json do provedor desautorizou o envio." };
        case "payload_disabled":
            return { label = "Intenção registrada", detail = "A intenção registrada foi não importar. O cron confere a autorização no event.json atual." };
        default:
            return { label = "", detail = "O cron exige autorização explícita no event.json atual." };
    }
}

function resultImportReviewMeta(required string reason) {
    var reasons = {
        no_link = { label = "Sem vínculo", help = "Escolha a prova no catálogo ou encaminhe o cadastro.", action = "Revisar vínculo" },
        ambiguous_link = { label = "Vínculo ambíguo", help = "Compare nome, data e cidade antes de escolher a prova.", action = "Revisar vínculo" },
        inactive_event = { label = "Cadastro inativo", help = "Confira o cadastro ou selecione uma prova ativa.", action = "Revisar vínculo" },
        unsupported_timer = { label = "Sem importador automático", help = "Confira a origem e encaminhe ao cronometrador.", action = "" },
        source_conflict = { label = "Fontes concorrentes", help = "Compare as chamadas e confirme qual fonte pertence à prova.", action = "Revisar origem" },
        split_distances = { label = "Distâncias em fontes distintas", help = "A prova tem resultados divididos. Confira os percursos antes de substituir os resultados do evento.", action = "Revisar origem" },
        origin_pending = { label = "Aguardando validação da origem", help = "O cron precisa confirmar que os dois domínios pertencem à mesma prova antes de importar.", action = "Conferir origem" },
        origin_mismatch = { label = "Revisar origens", help = "Confira o código da prova, o cloudId e os percursos em cada origem.", action = "Revisar origem" },
        invalid_source = { label = "Origem fora do automático", help = "Confira se o envio aponta para o event.json da prova.", action = "Revisar origem" },
        invalid_event = { label = "Arquivo do evento inválido", help = "Confira o motivo da falha no detalhe da submissão.", action = "Revisar origem" },
        invalid_public_url = { label = "URL pública inválida", help = "Confira o endereço HTTPS que será exibido para os corredores.", action = "Revisar origem" },
        authorization_denied = { label = "Envio não autorizado", help = "Na última checagem, o provedor não autorizou. Confira novamente com ele.", action = "Conferir autorização" },
        authorization_unconfirmed = { label = "Autorização não confirmada", help = "Na última checagem, a autorização explícita não foi encontrada no event.json.", action = "Conferir autorização" },
        deferred_check = { label = "Aguardando nova checagem", help = "A última checagem não pôde ser concluída. Aguarde o cron ou confira no importador detalhado.", action = "Revisar origem" }
    };
    return structKeyExists(reasons, arguments.reason)
        ? reasons[arguments.reason]
        : { label = "", help = "", action = "" };
}

function resultImportSuggestionMeta(required string suggestionStatus) {
    var states = {
        probable = { label = "Provável vínculo", color = "success" },
        review = { label = "Conferir candidatos", color = "warning" },
        no_match = { label = "Sem correspondência forte", color = "secondary" },
        insufficient = { label = "Dados insuficientes", color = "secondary" },
        unavailable = { label = "Origem indisponível", color = "secondary" },
        unsupported = { label = "Origem sem análise automática", color = "secondary" }
    };
    return structKeyExists(states, arguments.suggestionStatus) ? states[arguments.suggestionStatus]
        : { label = "Ainda não analisada", color = "secondary" };
}

function resultImportQueueUrl(struct changes = {}) {
    var values = {
        busca = VARIABLES.resultImportSearch,
        status = VARIABLES.resultImportStatus,
        publicacao = VARIABLES.resultImportPublicationStatus,
        timer = VARIABLES.resultImportTimer,
        cliente = VARIABLES.resultImportClient,
        periodo = VARIABLES.resultImportPeriodDays,
        pagina = VARIABLES.resultImportPage,
        grupo = VARIABLES.resultImportGroup,
        vinculo = VARIABLES.resultImportLinkFilter,
        id = VARIABLES.resultImportSelectedId
    };
    var orderedKeys = ["busca", "status", "publicacao", "timer", "cliente", "periodo", "pagina", "id", "grupo", "vinculo"];
    var keyValue = "";
    var pairs = [];

    structAppend(values, arguments.changes, true);
    if (values.status NEQ "pendente" OR len(values.grupo)) {
        values.vinculo = "";
    }

    for (keyValue in orderedKeys) {
        // Empty status explicitly means All; omitting it selects pending by default.
        if (keyValue EQ "status" OR len(trim(values[keyValue] & ""))) {
            arrayAppend(pairs, keyValue & "=" & encodeForURL(values[keyValue] & ""));
        }
    }

    return "./?" & arrayToList(pairs, "&");
}

function resultImportDateTime(any value = "") {
    if (isNull(arguments.value) || !isDate(arguments.value)) {
        return "-";
    }

    return lsDateFormat(arguments.value, "dd/mm/yyyy") & " " & lsTimeFormat(arguments.value, "HH:mm:ss");
}

resultImportPeriodLabel = VARIABLES.resultImportPeriodDays GT 0
    ? "Últimos " & VARIABLES.resultImportPeriodDays & " dias"
    : "Todo o período";
</cfscript>

<style>
  .result-import-page .business-page-body {
    container: result-import-layout / inline-size;
  }

  .result-import-page .result-import-summary {
    grid-template-columns: repeat(3, minmax(0, 1fr)) repeat(2, minmax(0, 1.25fr));
  }

  .result-import-page .result-import-summary .business-kpi {
    display: flex;
    flex-direction: column;
    justify-content: center;
    gap: .3rem;
    min-width: 0;
    padding: .65rem .75rem;
  }

  .result-import-page .result-import-kpi-heading {
    display: flex;
    align-items: baseline;
    gap: .5rem;
    font-size: .8rem;
    font-weight: 600;
  }

  .result-import-page .result-import-summary .business-meta {
    font-size: .75rem;
    line-height: 1.3;
  }

  .result-import-page .result-import-kpi-pair {
    display: flex;
    flex-wrap: wrap;
    align-items: baseline;
    gap: .35rem .85rem;
  }

  .result-import-page .result-import-kpi-pair a {
    color: inherit;
    font-size: .75rem;
    white-space: nowrap;
  }

  .result-import-page .result-import-kpi-pair a:hover {
    text-decoration: underline;
  }

  .result-import-page .result-import-kpi-pair strong {
    font-size: 1.05rem;
    margin-right: .2rem;
  }

  .result-import-page .result-import-summary a:focus-visible {
    outline: 2px solid var(--business-light-focus, var(--mdb-warning));
    outline-offset: 3px;
  }

  .result-import-page .result-import-filter-grid {
    display: grid;
    grid-template-columns: minmax(160px, 2fr) minmax(112px, 1.15fr) minmax(106px, 1fr) minmax(82px, .8fr) minmax(105px, 1fr) minmax(80px, .65fr) auto;
    gap: .5rem;
    align-items: end;
  }

  .result-import-page .result-import-filter-grid > div {
    min-width: 0;
  }

  .result-import-page .result-import-filter-actions {
    display: flex;
    gap: .4rem;
    white-space: nowrap;
  }

  .result-import-page .result-import-filter-actions .btn {
    padding-inline: .7rem;
  }

  @container result-import-layout (max-width: 959px) {
    .result-import-page .result-import-filter-grid {
      grid-template-columns: repeat(3, minmax(0, 1fr));
    }
    .result-import-page .result-import-filter-search {
      grid-column: span 2;
    }
  }

  @container result-import-layout (max-width: 759px) {
    .result-import-page .result-import-summary {
      grid-template-columns: repeat(3, minmax(0, 1fr));
    }
  }

  @container result-import-layout (max-width: 479px) {
    .result-import-page .result-import-summary,
    .result-import-page .result-import-filter-grid {
      grid-template-columns: repeat(2, minmax(0, 1fr));
    }
    .result-import-page .result-import-summary > :last-child,
    .result-import-page .result-import-filter-actions {
      grid-column: span 2;
    }
  }

  .result-import-page .result-import-id,
  .result-import-page .result-import-url {
    overflow-wrap: anywhere;
    word-break: break-word;
  }

  .result-import-page .result-import-detail-grid {
    display: grid;
    grid-template-columns: repeat(auto-fit, minmax(190px, 1fr));
    gap: .75rem 1rem;
  }

  .result-import-page .result-import-detail-item {
    min-width: 0;
  }

  .result-import-page .result-import-detail-label {
    color: var(--business-ui-muted);
    display: block;
    font-size: .72rem;
    font-weight: 700;
    margin-bottom: .15rem;
    text-transform: uppercase;
  }

  .result-import-page .result-import-table {
    table-layout: fixed;
    width: 100%;
    line-height: 1.3;
  }

  .result-import-page .result-import-table td,
  .result-import-page .result-import-table th {
    padding: .48rem .55rem;
    min-width: 0;
  }

  .result-import-page .result-import-table th:nth-child(2) { width: 9.5rem; }
  .result-import-page .result-import-table th:nth-child(3) { width: 12rem; }
  .result-import-page .result-import-table th:nth-child(4) { width: clamp(11rem, 26cqi, 17rem); }

  .result-import-page .result-import-event-title,
  .result-import-page .result-import-event-candidate {
    display: -webkit-box;
    -webkit-box-orient: vertical;
    -webkit-line-clamp: 2;
    overflow: hidden;
    overflow-wrap: anywhere;
  }

  .result-import-page .result-import-event-candidate:empty { display: none; }

  .result-import-page .result-import-row-meta,
  .result-import-page .result-import-row-tags,
  .result-import-page .result-import-actions {
    display: flex;
    flex-wrap: wrap;
    align-items: center;
    gap: .25rem .4rem;
  }

  .result-import-page .result-import-row-meta {
    margin-top: .25rem;
  }

  .result-import-page .result-import-row-tags .badge {
    max-width: 100%;
    white-space: normal;
    text-align: left;
  }

  .result-import-page .result-import-send-cell time { white-space: nowrap; }

  .result-import-page .result-import-actions {
    justify-content: flex-end;
    gap: .25rem;
  }

  .result-import-page .result-import-actions .btn {
    min-width: 2rem;
    margin: 0;
    padding: .35rem .5rem;
    white-space: normal;
  }

  @container result-import-layout (max-width: 650px) {
    .result-import-page .result-import-table,
    .result-import-page .result-import-table tbody { display: block; }

    .result-import-page .result-import-table thead {
      position: absolute;
      width: 1px;
      height: 1px;
      overflow: hidden;
      clip-path: inset(50%);
      white-space: nowrap;
    }

    .result-import-page .result-import-table tbody tr {
      display: grid;
      grid-template-columns: minmax(0, 1fr) minmax(0, 1.25fr);
      grid-template-areas: "event event" "send state" "actions actions";
      border-bottom: 1px solid var(--business-ui-border);
    }

    .result-import-page .result-import-table tbody tr[hidden] { display: none; }
    .result-import-page .result-import-table td { display: block; border: 0; padding-block: .35rem; }
    .result-import-page .result-import-event-cell { grid-area: event; }
    .result-import-page .result-import-send-cell { grid-area: send; }
    .result-import-page .result-import-state-cell { grid-area: state; }
    .result-import-page .result-import-actions-cell { grid-area: actions; }
    .result-import-page .result-import-actions { justify-content: flex-start; }
  }

  .result-import-page .result-import-error {
    border-left: 3px solid var(--mdb-danger);
    background: rgba(220, 76, 100, .08);
    padding: .75rem;
  }

  .result-import-page .result-import-run-dialog,
  .result-import-page .result-import-link-dialog {
    width: min(36rem, 94vw);
    max-height: 88vh;
    padding: clamp(1rem, 4vw, 1.5rem);
    border: 1px solid var(--mdb-border-color, #555);
    border-radius: .75rem;
    background: var(--mdb-body-bg, #252525);
    color: var(--mdb-body-color, #eee);
  }

  .result-import-page .result-import-run-dialog::backdrop,
  .result-import-page .result-import-link-dialog::backdrop {
    background: rgba(0, 0, 0, .66);
  }

  .result-import-page .result-import-source-details {
    border: 1px solid var(--business-ui-border);
    border-radius: .5rem;
    padding: .65rem .75rem;
  }

  .result-import-page .result-import-source-details > summary { cursor: pointer; }

  .result-import-page .result-import-source-json {
    max-block-size: min(16rem, 42vh);
    overflow: auto;
    white-space: pre-wrap;
    overflow-wrap: anywhere;
    background: var(--business-ui-surface);
    border: 1px solid var(--business-ui-border);
    border-radius: .375rem;
    padding: .625rem;
    color: inherit;
    font-size: .8125rem;
  }

  .result-import-page .result-import-run-dialog [hidden],
  .result-import-page .result-import-link-dialog [hidden],
  .result-import-page [data-result-import-link-open][hidden],
  .result-import-page [data-result-import-resume-data][hidden],
  .result-import-page [data-result-import-suggestions-page][hidden],
  .result-import-page [data-review-open][hidden],
  .result-import-page [data-probable-open][hidden],
  .result-import-page [data-express-batch-open][hidden],
  .result-import-page [data-result-import-link-feedback][hidden] {
    display: none !important;
  }

  @media (max-width: 767.98px) {
    .result-import-page .business-page-body {
      padding: .75rem;
    }

    .result-import-page .result-import-detail-grid {
      grid-template-columns: 1fr;
    }
  }
</style>

<section class="business-page result-import-page py-5"
         data-result-import-queue
         data-selected-status="<cfoutput>#encodeForHTMLAttribute(VARIABLES.resultImportStatus)#</cfoutput>"
         data-history="<cfoutput>#len(VARIABLES.resultImportGroup) GT 0 ? 'true' : 'false'#</cfoutput>">
  <div class="card shadow-0 business-page-card">
    <div class="card-body business-page-body">
      <div class="business-page-header d-flex flex-column flex-lg-row justify-content-between gap-3 mb-3">
        <div>
          <div class="text-warning text-uppercase small fw-bold">Resultados</div>
          <h1 class="business-page-title mb-1">Fila de importações</h1>
          <p class="text-muted mb-0">Uma linha por evento, com a chamada mais recente e o histórico preservado.</p>
        </div>
        <div class="business-page-actions">
          <cfoutput>
            <a class="btn btn-outline-warning btn-sm" href="#resultImportQueueUrl({ pagina = 1, id = '' })#" data-result-import-refresh>
              <i class="fa-solid fa-rotate me-1"></i>Atualizar
            </a>
          </cfoutput>
        </div>
      </div>

      <cfif VARIABLES.resultImportCanSaveLink>
        <div class="alert alert-success py-2 small" role="status" data-result-import-link-feedback hidden></div>
      </cfif>

      <cfif listFindNoCase("ok,grupo", VARIABLES.resultImportDiscardOutcome)>
        <div class="alert alert-success py-2 small">
          <i class="fa-solid fa-circle-check me-1"></i>
          <cfif VARIABLES.resultImportDiscardOutcome EQ "grupo">
            Chamadas descartadas até o envio selecionado. O histórico foi preservado.
          <cfelse>
            Submissão descartada da fila de processamento.
          </cfif>
        </div>
      <cfelseif VARIABLES.resultImportDiscardOutcome EQ "erro">
        <div class="alert alert-danger py-2 small">
          <i class="fa-solid fa-triangle-exclamation me-1"></i>
          Não foi possível descartar a submissão. Ela pode já ter sido processada, estar fora do seu escopo ou a sessão pode ter expirado.
        </div>
      </cfif>

      <cfif arrayLen(VARIABLES.resultImportRunReport)>
        <cfset resultImportRunCounts = {processado=0, ignorado=0, falhou=0}/>
        <cfloop array="#VARIABLES.resultImportRunReport#" item="resultImportRunItem">
          <cfset resultImportRunCounts[resultImportRunItem.status] = resultImportRunCounts[resultImportRunItem.status] + 1/>
        </cfloop>
        <div class="alert alert-<cfif resultImportRunCounts.falhou GT 0>warning<cfelse>info</cfif> py-2 small" role="status">
          <cfoutput>
            <strong>Resultado do processamento</strong>
            <div>#resultImportRunCounts.processado# processado(s) · #resultImportRunCounts.ignorado# ignorado(s) · #resultImportRunCounts.falhou# com falha</div>
          </cfoutput>
          <details class="mt-1" <cfif arrayLen(VARIABLES.resultImportRunReport) EQ 1>open</cfif>>
            <summary>Ver retorno por evento</summary>
            <ul class="mb-0 ps-3">
              <cfloop array="#VARIABLES.resultImportRunReport#" item="resultImportRunItem">
                <cfoutput>
                  <li class="result-import-id">
                    <cfif len(resultImportRunItem.label)><strong>#encodeForHTML(resultImportRunItem.label)#</strong> · </cfif>
                    #encodeForHTML(resultImportRunItem.message)#
                  </li>
                </cfoutput>
              </cfloop>
            </ul>
          </details>
        </div>
      </cfif>

      <cfif NOT VARIABLES.resultImportUnscopedAccess>
        <cfif isDefined("qBusinessResultImportIntegrations") AND qBusinessResultImportIntegrations.recordcount>
          <div class="alert alert-info py-2 small">
            <i class="fa-solid fa-shield-halved me-1"></i>
            <cfoutput>
              Exibindo somente submissões das integrações ativas da conta
              <strong>#encodeForHTML(VARIABLES.businessActiveAccountName)#</strong>.
            </cfoutput>
          </div>
        <cfelse>
          <div class="alert alert-warning py-2 small">
            <i class="fa-solid fa-plug-circle-xmark me-1"></i>
            Esta conta ainda não possui uma integração de resultados ativa. A fila permanecerá vazia até a configuração do escopo.
          </div>
        </cfif>
      </cfif>

      <cfif len(VARIABLES.resultImportError)>
        <div class="alert alert-warning mb-0">
          <strong>Fila indisponível.</strong>
          <cfoutput>#encodeForHTML(VARIABLES.resultImportError)#</cfoutput>
        </div>
      <cfelse>
        <nav class="business-kpi-grid result-import-summary mb-3" aria-label="Resumo da fila">
          <cfoutput>
            <a class="business-kpi" href="#resultImportQueueUrl({ status = '', pagina = 1, id = '' })#">
              <span class="result-import-kpi-heading">
                <strong class="business-kpi-value">#LSNumberFormat(qResultImportSummary.total, "9,999")#</strong>
                <span>Eventos</span>
              </span>
              <span class="business-meta">#encodeForHTML(resultImportPeriodLabel)#</span>
            </a>
            <a class="business-kpi" href="#resultImportQueueUrl({ status = 'pendente', pagina = 1, id = '' })#">
              <span class="result-import-kpi-heading">
                <strong class="business-kpi-value text-warning">#LSNumberFormat(qResultImportSummary.pendentes, "9,999")#</strong>
                <span>Pendentes</span>
              </span>
              <span class="business-meta">#LSNumberFormat(qResultImportSummary.pendentes_atrasadas, "9,999")# aguardando há +15 min</span>
            </a>
            <a class="business-kpi" href="#resultImportQueueUrl({ status = 'processado', pagina = 1, id = '' })#">
              <span class="result-import-kpi-heading">
                <strong class="business-kpi-value text-success">#LSNumberFormat(qResultImportSummary.processados, "9,999")#</strong>
                <span>Processados</span>
              </span>
              <span class="business-meta">#LSNumberFormat(qResultImportSummary.total_resultados, "9,999")# resultados</span>
            </a>
            <div class="business-kpi">
              <small>Operação</small>
              <div class="result-import-kpi-pair">
                <a href="#resultImportQueueUrl({ status = 'processando', pagina = 1, id = '' })#"><strong class="text-info">#LSNumberFormat(qResultImportSummary.processando, "9,999")#</strong> processando</a>
                <a href="#resultImportQueueUrl({ status = 'falhou', pagina = 1, id = '' })#"><strong class="text-danger">#LSNumberFormat(qResultImportSummary.falhas, "9,999")#</strong> falhas</a>
              </div>
            </div>
            <div class="business-kpi">
              <small>Histórico · chamadas</small>
              <div class="result-import-kpi-pair">
                <a href="#resultImportQueueUrl({ status = 'cancelado', pagina = 1, id = '' })#"><strong>#LSNumberFormat(qResultImportSummary.cancelados, "9,999")#</strong> canceladas</a>
                <a href="#resultImportQueueUrl({ status = 'arquivado', pagina = 1, id = '' })#"><strong>#LSNumberFormat(qResultImportSummary.arquivados, "9,999")#</strong> arquivadas</a>
              </div>
            </div>
          </cfoutput>
        </nav>

        <form class="business-filterbar mb-3" method="get" action="./">
          <cfif len(VARIABLES.resultImportGroup)><input type="hidden" name="grupo" value="<cfoutput>#encodeForHTMLAttribute(VARIABLES.resultImportGroup)#</cfoutput>"/></cfif>
          <cfif len(VARIABLES.resultImportLinkFilter)><input type="hidden" name="vinculo" value="<cfoutput>#encodeForHTMLAttribute(VARIABLES.resultImportLinkFilter)#</cfoutput>"/></cfif>
          <div class="result-import-filter-grid">
            <div class="result-import-filter-search">
              <label class="form-label small mb-1" for="result-import-search">Busca</label>
              <input class="form-control form-control-sm"
                     id="result-import-search"
                     name="busca"
                     type="search"
                     maxlength="160"
                     value="<cfoutput>#encodeForHTMLAttribute(VARIABLES.resultImportSearch)#</cfoutput>"
                     placeholder="Nome, ID, tag, URL ou código da prova"/>
            </div>
            <div class="result-import-filter-field">
              <label class="form-label small mb-1" for="result-import-status">Processamento</label>
              <select class="form-select form-select-sm" id="result-import-status" name="status">
                <option value="">Todos</option>
                <cfloop list="pendente,nao_importar,aguardando_dados,testes,processando,processado,falhou,cancelado,arquivado" index="resultImportStatusOption">
                  <cfset resultImportStatusMeta = resultImportProcessingMeta(resultImportStatusOption)/>
                  <cfoutput><option value="#resultImportStatusOption#" <cfif VARIABLES.resultImportStatus EQ resultImportStatusOption>selected</cfif>>#resultImportStatusMeta.label#</option></cfoutput>
                </cfloop>
              </select>
            </div>
            <div class="result-import-filter-field">
              <label class="form-label small mb-1" for="result-import-publication">Publicação</label>
              <select class="form-select form-select-sm" id="result-import-publication" name="publicacao">
                <option value="">Todos</option>
                <cfloop list="extraoficial,final,atualizacao" index="resultImportPublicationOption">
                  <cfset resultImportPublicationMetaValue = resultImportPublicationMeta(resultImportPublicationOption)/>
                  <cfoutput><option value="#resultImportPublicationOption#" <cfif VARIABLES.resultImportPublicationStatus EQ resultImportPublicationOption>selected</cfif>>#resultImportPublicationMetaValue.label#</option></cfoutput>
                </cfloop>
              </select>
            </div>
            <div class="result-import-filter-field">
              <label class="form-label small mb-1" for="result-import-timer">Timer</label>
              <select class="form-select form-select-sm" id="result-import-timer" name="timer">
                <option value="">Todos</option>
                <cfoutput query="qResultImportTimers">
                  <option value="#encodeForHTMLAttribute(cod_timer)#" <cfif VARIABLES.resultImportTimer EQ lCase(cod_timer)>selected</cfif>>#encodeForHTML(cod_timer)#</option>
                </cfoutput>
              </select>
            </div>
            <div class="result-import-filter-field">
              <label class="form-label small mb-1" for="result-import-client">Cliente</label>
              <select class="form-select form-select-sm" id="result-import-client" name="cliente">
                <option value="">Todos</option>
                <cfoutput query="qResultImportClients">
                  <option value="#encodeForHTMLAttribute(client_id)#" <cfif VARIABLES.resultImportClient EQ lCase(client_id)>selected</cfif>>#encodeForHTML(client_id)#</option>
                </cfoutput>
              </select>
            </div>
            <div class="result-import-filter-field">
              <label class="form-label small mb-1" for="result-import-period">Período</label>
              <select class="form-select form-select-sm" id="result-import-period" name="periodo">
                <option value="1" <cfif VARIABLES.resultImportPeriodDays EQ 1>selected</cfif>>24h</option>
                <option value="7" <cfif VARIABLES.resultImportPeriodDays EQ 7>selected</cfif>>7 dias</option>
                <option value="30" <cfif VARIABLES.resultImportPeriodDays EQ 30>selected</cfif>>30 dias</option>
                <option value="90" <cfif VARIABLES.resultImportPeriodDays EQ 90>selected</cfif>>90 dias</option>
                <option value="0" <cfif VARIABLES.resultImportPeriodDays EQ 0>selected</cfif>>Tudo</option>
              </select>
            </div>
            <div class="result-import-filter-actions">
              <button class="btn btn-warning btn-sm" type="submit">
                <i class="fa-solid fa-filter me-1"></i>Filtrar
              </button>
              <a class="btn btn-outline-light btn-sm" href="./" title="Limpar filtros" aria-label="Limpar filtros">
                <i class="fa-solid fa-xmark"></i>
              </a>
            </div>
          </div>
        </form>

        <cfset resultImportAwaitingView = VARIABLES.resultImportStatus EQ "aguardando_dados" AND NOT len(VARIABLES.resultImportGroup)/>
        <cfset resultImportNoImportView = VARIABLES.resultImportStatus EQ "nao_importar" AND NOT len(VARIABLES.resultImportGroup)/>
        <cfset resultImportPendingView = VARIABLES.resultImportStatus EQ "pendente" AND NOT len(VARIABLES.resultImportGroup)/>
        <cfset resultImportTestView = VARIABLES.resultImportStatus EQ "testes" AND NOT len(VARIABLES.resultImportGroup)/>
        <cfif resultImportPendingView OR resultImportAwaitingView OR resultImportNoImportView OR resultImportTestView>
          <cfset resultImportPendingTabs = [
              {key="", label="Todas pendentes", total=qResultImportSummary.pendentes},
              {key="com", label="Com vínculo", total=qResultImportSummary.pendentes_para_lote},
              {key="sem", label="Sem vínculo", total=qResultImportSummary.pendentes - qResultImportSummary.pendentes_com_vinculo},
              {key="bloqueios", label="Bloqueios", total=qResultImportSummary.pendentes_bloqueados}
          ]/>
          <nav class="d-flex flex-wrap gap-2 mb-3" aria-label="Filtros da fila de importação">
            <cfloop array="#resultImportPendingTabs#" item="resultImportPendingTab">
              <cfset resultImportTabCurrent = resultImportPendingView AND resultImportPendingTab.key EQ VARIABLES.resultImportLinkFilter/>
              <cfoutput>
                <a class="btn btn-sm #resultImportTabCurrent ? 'btn-warning' : 'btn-outline-warning'#"
                   href="#encodeForHTMLAttribute(resultImportQueueUrl({status='pendente',vinculo=resultImportPendingTab.key,pagina=1,id=''}))#"
                   <cfif resultImportTabCurrent>aria-current="page"</cfif>>
                  #resultImportPendingTab.label# <cfif resultImportPendingView><span class="ms-1 fw-bold">#LSNumberFormat(resultImportPendingTab.total, "9,999")#</span></cfif>
                </a>
              </cfoutput>
            </cfloop>
            <cfoutput>
              <cfif listFindNoCase(qResultImportSummary.columnList, "nao_importar")>
                <a class="btn btn-sm #resultImportNoImportView ? 'btn-warning' : 'btn-outline-warning'#"
                   href="#encodeForHTMLAttribute(resultImportQueueUrl({status='nao_importar',vinculo='',pagina=1,id=''}))#"
                   <cfif resultImportNoImportView>aria-current="page"</cfif>>
                  Não importar <span class="ms-1 fw-bold">#LSNumberFormat(qResultImportSummary.nao_importar, "9,999")#</span>
                </a>
              </cfif>
              <a class="btn btn-sm #resultImportAwaitingView ? 'btn-warning' : 'btn-outline-warning'#"
                 href="#encodeForHTMLAttribute(resultImportQueueUrl({status='aguardando_dados',vinculo='',pagina=1,id=''}))#"
                 <cfif resultImportAwaitingView>aria-current="page"</cfif>>
                Aguardando dados <span class="ms-1 fw-bold">#LSNumberFormat(qResultImportSummary.aguardando_dados, "9,999")#</span>
              </a>
              <cfif listFindNoCase(qResultImportSummary.columnList, "testes")>
                <a class="btn btn-sm #resultImportTestView ? 'btn-warning' : 'btn-outline-warning'#"
                   href="#encodeForHTMLAttribute(resultImportQueueUrl({status='testes',vinculo='',pagina=1,id=''}))#"
                   <cfif resultImportTestView>aria-current="page"</cfif>>
                  Testes <span class="ms-1 fw-bold">#LSNumberFormat(qResultImportSummary.testes, "9,999")#</span>
                </a>
              </cfif>
            </cfoutput>
          </nav>
          <cfif resultImportAwaitingView>
            <p class="small text-muted mb-3">Os envios ficam preservados fora das pendências enquanto a prova aguarda pesquisa ou retorno do cronometrador.<cfif VARIABLES.resultImportCanSaveLink> Quando tiver os dados, use <strong>Voltar para pendências</strong>.</cfif></p>
          <cfelseif resultImportTestView>
            <p class="small text-muted mb-3">Fontes de teste ficam fora do processamento automático. Os envios e o histórico foram preservados.</p>
          <cfelseif resultImportNoImportView>
            <p class="small text-muted mb-3">Estes envios ficam fora das pendências e do lote. O cron pode voltar a conferir as fontes elegíveis e só importa se o <code>event.json</code> atual informar <code>openResultsEnabled: true</code>.</p>
          </cfif>
        </cfif>

        <cfset resultImportRetryBatch = VARIABLES.resultImportStatus EQ "falhou" AND NOT len(VARIABLES.resultImportGroup)
            AND qResultImportSummary.falhas_reprocessaveis GT 0/>
        <cfset resultImportLinkedView = VARIABLES.resultImportStatus EQ "pendente" AND VARIABLES.resultImportLinkFilter EQ "com"
            AND NOT len(VARIABLES.resultImportGroup)/>
        <cfset resultImportPendingBatch = resultImportLinkedView AND qResultImportSummary.pendentes_para_lote GT 0/>
        <cfif VARIABLES.resultImportCanProcess AND (resultImportPendingBatch OR resultImportRetryBatch)>
          <cfset resultImportBatchLabel = resultImportRetryBatch ? "Tentar novamente em lote" : "Processar em lote"/>
          <cfoutput>
            <form class="mb-3" method="post"
                  action="#encodeForHTMLAttribute(resultImportQueueUrl({ id = '' }))#"
                  data-result-import-run data-result-import-batch
                  data-batch-label="#encodeForHTMLAttribute(resultImportBatchLabel)#">
              <input type="hidden" name="result_import_queue_action" value="processar_lote"/>
              <input type="hidden" name="result_import_queue_csrf" value="#encodeForHTMLAttribute(VARIABLES.resultImportQueueCsrf)#"/>
              <div class="d-flex flex-wrap align-items-center gap-2">
                <button class="btn btn-warning btn-sm" type="submit" aria-haspopup="dialog" disabled><i class="fa-solid fa-layer-group me-1" aria-hidden="true"></i>#resultImportBatchLabel#</button>
                <span class="small text-muted"><cfif resultImportRetryBatch>#LSNumberFormat(qResultImportSummary.falhas_reprocessaveis, "9,999")# falha(s) elegível(is) · </cfif>Até 10 por rodada. A autorização é verificada em cada prova.</span>
                <cfif resultImportPendingBatch AND qResultImportSummary.pendentes_bloqueados GT 0>
                  <a class="small" href="#encodeForHTMLAttribute(resultImportQueueUrl({vinculo='bloqueios',pagina=1,id=''}))#">Ver bloqueios (#LSNumberFormat(qResultImportSummary.pendentes_bloqueados, "9,999")#)</a>
                </cfif>
              </div>
              <noscript><p class="small text-muted mt-2 mb-0">Ative o JavaScript para processar em lote. O processamento individual está disponível na lista.</p></noscript>
            </form>
          </cfoutput>
        <cfelseif resultImportLinkedView AND NOT resultImportPendingBatch AND qResultImportSummary.pendentes_bloqueados GT 0>
          <div class="mb-3 small text-muted">Nenhuma prova disponível para o lote neste recorte.
            <cfoutput><a href="#encodeForHTMLAttribute(resultImportQueueUrl({vinculo='bloqueios',pagina=1,id=''}))#">Ver bloqueios (#LSNumberFormat(qResultImportSummary.pendentes_bloqueados, "9,999")#)</a></cfoutput>
          </div>
        </cfif>

        <cfif len(VARIABLES.resultImportDetailError)>
          <div class="alert alert-warning">
            <cfoutput>#encodeForHTML(VARIABLES.resultImportDetailError)#</cfoutput>
          </div>
        </cfif>

        <cfif qResultImportDetail.recordcount>
          <cfset resultImportDetailStatus = listFindNoCase(qResultImportDetail.columnList, "triage_status") ? qResultImportDetail.triage_status : qResultImportDetail.queue_status/>
          <cfset resultImportDetailHold = resultImportDetailStatus EQ "nao_importar"/>
          <cfset resultImportDetailProcessing = resultImportProcessingMeta(resultImportDetailStatus)/>
          <cfset resultImportDetailPublication = resultImportPublicationMeta(qResultImportDetail.status_publicacao)/>
          <cfset resultImportDetailIntent = resultImportOpenResultsMeta(qResultImportDetail.open_results_enabled)/>
          <div class="business-panel mb-3">
            <div class="d-flex flex-column flex-lg-row justify-content-between gap-3 mb-3">
              <div>
                <div class="d-flex flex-wrap align-items-center gap-2 mb-1">
                  <h2 class="h5 mb-0">Detalhes da submissão</h2>
                  <cfoutput>
                    <span class="badge badge-#resultImportDetailProcessing.className#">#resultImportDetailProcessing.label#</span>
                    <span class="badge badge-#resultImportDetailPublication.className#">#resultImportDetailPublication.label#</span>
                    <cfif NOT resultImportDetailHold AND NOT qResultImportDetail.catalogue_discovery><span class="badge badge-#resultImportDetailIntent.className#">#resultImportDetailIntent.label#</span></cfif>
                  </cfoutput>
                </div>
                <code class="result-import-id"><cfoutput>###qResultImportDetail.id_resultado_importacao# · #encodeForHTML(qResultImportDetail.submission_id)#</cfoutput></code>
              </div>
              <cfoutput>
                <a class="btn btn-outline-light btn-sm align-self-start" href="#resultImportQueueUrl({ id = '' })#" title="Fechar detalhes">
                  <i class="fa-solid fa-xmark"></i>
                </a>
              </cfoutput>
            </div>

            <div class="result-import-detail-grid mb-3">
              <div class="result-import-detail-item">
                <span class="result-import-detail-label">Recebida em</span>
                <cfoutput>#resultImportDateTime(qResultImportDetail.data_recebimento)#</cfoutput>
              </div>
              <div class="result-import-detail-item">
                <span class="result-import-detail-label">Atualizada em</span>
                <cfoutput>#resultImportDateTime(qResultImportDetail.data_atualizacao)#</cfoutput>
              </div>
              <div class="result-import-detail-item">
                <span class="result-import-detail-label">Início do processamento</span>
                <cfoutput>#resultImportDateTime(qResultImportDetail.data_inicio)#</cfoutput>
              </div>
              <div class="result-import-detail-item">
                <span class="result-import-detail-label">Processada em</span>
                <cfoutput>#resultImportDateTime(qResultImportDetail.data_processamento)#</cfoutput>
              </div>
              <cfif resultImportDetailHold>
                <cfset resultImportDetailHoldMeta = resultImportHoldMeta(listFindNoCase(qResultImportDetail.columnList, "import_hold_reason") ? qResultImportDetail.import_hold_reason : "")/>
                <div class="result-import-detail-item">
                  <span class="result-import-detail-label">Por que não importar?</span>
                  <cfoutput>#encodeForHTML(resultImportDetailHoldMeta.detail)#</cfoutput>
                </div>
              </cfif>
              <cfif qResultImportDetail.queue_status EQ "arquivado" AND qResultImportDetail.ignored_test>
                <div class="result-import-detail-item">
                  <span class="result-import-detail-label">Motivo do arquivamento</span>
                  Envio de teste ignorado: existe uma fonte oficial com o mesmo código de prova.
                </div>
              <cfelseif qResultImportDetail.queue_status EQ "arquivado" AND qResultImportDetail.has_newer_event_import>
                <div class="result-import-detail-item">
                  <span class="result-import-detail-label">Motivo do arquivamento</span>
                  Já existe importação posterior para este evento<cfif val(qResultImportDetail.newer_event_import_id)> <cfoutput>(###qResultImportDetail.newer_event_import_id#)</cfoutput></cfif>.
                </div>
              <cfelseif isDate(qResultImportDetail.last_processed_at) AND val(qResultImportDetail.superseding_id) NEQ val(qResultImportDetail.id_resultado_importacao)>
                <div class="result-import-detail-item">
                  <span class="result-import-detail-label">Última importação da origem</span>
                  <cfoutput>#resultImportDateTime(qResultImportDetail.last_processed_at)#<cfif val(qResultImportDetail.superseding_id)> · ###qResultImportDetail.superseding_id#</cfif></cfoutput>
                </div>
              </cfif>
              <div class="result-import-detail-item">
                <span class="result-import-detail-label">Cronometrador</span>
                <code><cfoutput>#encodeForHTML(qResultImportDetail.cod_timer)#</cfoutput></code>
              </div>
              <div class="result-import-detail-item">
                <span class="result-import-detail-label"><cfif qResultImportDetail.catalogue_discovery>Integração de origem<cfelse>Cliente da API</cfif></span>
                <code><cfoutput>#encodeForHTML(qResultImportDetail.client_id)#</cfoutput></code>
              </div>
              <div class="result-import-detail-item">
                <span class="result-import-detail-label">Tentativas</span>
                <cfoutput>#LSNumberFormat(qResultImportDetail.tentativas, "9,999")#</cfoutput>
              </div>
              <div class="result-import-detail-item">
                <span class="result-import-detail-label">Resultados carregados</span>
                <cfif len(trim(qResultImportDetail.total_resultados & ""))>
                  <cfoutput>#LSNumberFormat(qResultImportDetail.total_resultados, "9,999")#</cfoutput>
                <cfelse>
                  -
                </cfif>
              </div>
              <div class="result-import-detail-item">
                <cfif qResultImportDetail.catalogue_discovery>
                  <span class="result-import-detail-label">Origem da submissão</span>
                  <span class="badge badge-info">Descoberta no catálogo RaceTag</span>
                  <small class="text-muted d-block">Não houve webhook. O processamento exige autorização explícita no <code>event.json</code> atual.</small>
                <cfelse>
                  <span class="result-import-detail-label">Intenção recebida</span>
                  <cfoutput><span class="badge badge-#resultImportDetailIntent.className#">#resultImportDetailIntent.label#</span></cfoutput>
                  <small class="text-muted d-block">
                    Valor de <code>open_results_enabled</code> recebido pela API. O processador revalida o campo <code>openResultsEnabled</code> do <code>event.json</code>.
                  </small>
                </cfif>
              </div>
            </div>

            <div class="row g-3 mb-3">
              <div class="col-12 col-xl-6">
                <span class="result-import-detail-label">Evento associado</span>
                <cfif val(qResultImportDetail.suggested_event_id) GT 0>
                  <strong class="d-block"><cfoutput>#encodeForHTML(qResultImportDetail.nome_evento)#</cfoutput></strong>
                  <span class="text-muted small">
                    <cfoutput>
                      ID #qResultImportDetail.suggested_event_id#
                      <cfif NOT val(qResultImportDetail.id_evento)> · Pré-selecionado; confirme no importador</cfif>
                      <cfif len(trim(qResultImportDetail.event_tag & ""))> · #encodeForHTML(qResultImportDetail.event_tag)#</cfif>
                      <cfif isDate(qResultImportDetail.event_date)> · #lsDateFormat(qResultImportDetail.event_date, "dd/mm/yyyy")#</cfif>
                      <cfif len(trim(qResultImportDetail.event_city & ""))> · #encodeForHTML(qResultImportDetail.event_city)#/#encodeForHTML(qResultImportDetail.event_state)#</cfif>
                    </cfoutput>
                  </span>
                <cfelse>
                  <strong class="d-block text-warning">Ainda sem vínculo</strong>
                  <span class="text-muted small">
                    <cfoutput>
                      <cfif len(trim(qResultImportDetail.id_evento_informado & ""))>ID informado: #qResultImportDetail.id_evento_informado#</cfif>
                      <cfif len(trim(qResultImportDetail.tag_evento_informada & ""))> Tag informada: #encodeForHTML(qResultImportDetail.tag_evento_informada)#</cfif>
                      <cfif NOT len(trim(qResultImportDetail.id_evento_informado & "")) AND NOT len(trim(qResultImportDetail.tag_evento_informada & ""))>Nenhuma referência interna foi enviada.</cfif>
                    </cfoutput>
                  </span>
                </cfif>
              </div>
              <div class="col-12 col-xl-3">
                <span class="result-import-detail-label">Conta externa</span>
                <cfoutput>#len(trim(qResultImportDetail.external_account_id & "")) ? encodeForHTML(qResultImportDetail.external_account_id) : "-"#</cfoutput>
              </div>
              <div class="col-12 col-xl-3">
                <span class="result-import-detail-label">Evento externo</span>
                <cfoutput>#len(trim(qResultImportDetail.external_event_id & "")) ? encodeForHTML(qResultImportDetail.external_event_id) : "-"#</cfoutput>
              </div>
            </div>

            <div class="mb-3">
              <span class="result-import-detail-label">URL dos dados</span>
              <a class="result-import-url d-block" href="<cfoutput>#encodeForHTMLAttribute(qResultImportDetail.url_resultado)#</cfoutput>" target="_blank" rel="noopener noreferrer">
                <cfoutput>#encodeForHTML(qResultImportDetail.url_resultado)#</cfoutput>
              </a>
            </div>
            <div class="mb-3">
              <span class="result-import-detail-label">URL pública do resultado</span>
              <a class="result-import-url d-block" href="<cfoutput>#encodeForHTMLAttribute(qResultImportDetail.url_resultado_publica)#</cfoutput>" target="_blank" rel="noopener noreferrer">
                <cfoutput>#encodeForHTML(qResultImportDetail.url_resultado_publica)#</cfoutput>
              </a>
            </div>

            <div class="result-import-detail-grid">
              <div class="result-import-detail-item">
                <span class="result-import-detail-label">Idempotency-Key</span>
                <code class="result-import-id"><cfoutput>#encodeForHTML(qResultImportDetail.idempotency_key)#</cfoutput></code>
              </div>
              <cfif len(trim(qResultImportDetail.erro_codigo & "")) OR len(trim(qResultImportDetail.erro_detalhe & ""))>
                <div class="result-import-detail-item result-import-error">
                  <span class="result-import-detail-label"><cfif resultImportDetailHold>Última checagem<cfelse>Erro do processamento</cfif></span>
                  <strong class="d-block"><cfoutput>#encodeForHTML(qResultImportDetail.erro_codigo)#</cfoutput></strong>
                  <span><cfoutput>#encodeForHTML(qResultImportDetail.erro_detalhe)#</cfoutput></span>
                </div>
              </cfif>
            </div>
          </div>
        </cfif>

        <cfif len(VARIABLES.resultImportGroup)>
          <div class="alert alert-info d-flex flex-wrap justify-content-between gap-2">
            <span>Histórico do evento externo — inclui processadas, canceladas e arquivadas.</span>
            <a href="<cfoutput>#resultImportQueueUrl({grupo='',status='',pagina=1,id=''})#</cfoutput>">Voltar aos eventos</a>
          </div>
        </cfif>
        <div class="d-flex flex-column flex-md-row justify-content-between align-items-md-end gap-2 mb-2">
          <div>
            <h2 class="h5 mb-1"><cfif len(VARIABLES.resultImportGroup)>Histórico de submissões<cfelseif resultImportAwaitingView>Provas aguardando dados<cfelseif resultImportNoImportView>Envios marcados para não importar<cfelseif VARIABLES.resultImportLinkFilter EQ "sem">Provas para vincular<cfelseif VARIABLES.resultImportLinkFilter EQ "bloqueios">Bloqueios de importação<cfelseif resultImportLinkedView>Provas para conferir em lote<cfelse>Eventos / última chamada</cfif></h2>
            <div class="text-muted small">
              <cfoutput>#LSNumberFormat(VARIABLES.resultImportTotal, "9,999")# <cfif len(VARIABLES.resultImportGroup) OR listFindNoCase("cancelado,arquivado",VARIABLES.resultImportStatus)>chamada(s)<cfelse>evento(s)</cfif> · página #VARIABLES.resultImportPage# de #VARIABLES.resultImportTotalPages#</cfoutput>
            </div>
          </div>
          <cfif VARIABLES.resultImportCanSaveLink AND resultImportPendingView AND VARIABLES.resultImportLinkFilter NEQ "bloqueios">
            <div class="d-flex flex-wrap align-items-center gap-2">
              <cfif NOT len(VARIABLES.resultImportLinkFilter) OR VARIABLES.resultImportLinkFilter EQ "sem">
                <button class="btn btn-outline-warning btn-sm" type="button" data-probable-open aria-haspopup="dialog" aria-controls="result-import-review" hidden
                        title="Revisar as sugestões da simulação, independentemente da página e dos filtros">
                  <i class="fa-solid fa-link me-1" aria-hidden="true"></i>Vínculos prováveis
                </button>
                <button class="btn btn-outline-warning btn-sm" type="button" data-express-batch-open aria-haspopup="dialog" aria-controls="result-import-express-batch" hidden
                        title="Revisar os novos eventos da simulação, independentemente da página e dos filtros">
                  <i class="fa-solid fa-plus me-1" aria-hidden="true"></i>Cadastro expresso em lote
                </button>
              </cfif>
              <span class="text-muted small" role="status" data-result-import-suggestions-progress></span>
              <button class="btn btn-outline-warning btn-sm" type="button" data-result-import-suggestions-page hidden>
                <i class="fa-solid fa-magnifying-glass me-1" aria-hidden="true"></i>Analisar sugestões desta página
              </button>
              <button class="btn btn-warning btn-sm" type="button" data-review-open aria-haspopup="dialog" aria-controls="result-import-review" hidden>
                <i class="fa-solid fa-list-check me-1" aria-hidden="true"></i>Revisar vínculos em lote
              </button>
              <cfif VARIABLES.resultImportLinkFilter EQ "sem">
                <cfoutput><a class="btn btn-outline-light btn-sm" href="#encodeForHTMLAttribute(resultImportQueueUrl({pagina=1,id=''}))#"
                    title="Atualizar a ordem da fila usando as sugestões já analisadas">Atualizar ordem</a></cfoutput>
              </cfif>
            </div>
          </cfif>
        </div>

        <cfif qResultImports.recordcount>
          <cfif VARIABLES.resultImportCanSaveLink AND NOT len(VARIABLES.resultImportGroup)>
            <cfset resultImportSuggestionService = new services.RaceTagReviewSuggestionService()/>
          </cfif>
          <div class="table-responsive">
            <table class="table table-sm align-middle business-table result-import-table mb-2" role="table" aria-label="Fila de importações de resultados">
              <thead role="rowgroup">
                <tr role="row">
                  <th scope="col" role="columnheader">Evento</th>
                  <th scope="col" role="columnheader">Envio</th>
                  <th scope="col" role="columnheader">Situação</th>
                  <th scope="col" role="columnheader" class="text-end">Ações</th>
                </tr>
              </thead>
              <tbody role="rowgroup">
                <cfset resultImportHasTriageStatus = listFindNoCase(qResultImports.columnList, "triage_status") GT 0/>
                <cfset resultImportHasHoldReason = listFindNoCase(qResultImports.columnList, "import_hold_reason") GT 0/>
                <cfoutput query="qResultImports">
                  <cfset resultImportRowStatus = resultImportHasTriageStatus ? triage_status : queue_status/>
                  <cfset resultImportRowHold = resultImportRowStatus EQ "nao_importar"/>
                  <cfset resultImportRowProcessing = resultImportProcessingMeta(resultImportRowStatus)/>
                  <cfset resultImportRowPublication = resultImportPublicationMeta(status_publicacao)/>
                  <cfset resultImportInvalidEvent = queue_status EQ "falhou" AND (erro_codigo ?: "") EQ "invalid_event" />
                  <cfset resultImportRowReview = resultImportReviewMeta(resultImportInvalidEvent ? "invalid_event" : (manual_review_reason ?: "")) />
                  <cfset resultImportLinkAvailable = VARIABLES.resultImportCanSaveLink AND NOT len(VARIABLES.resultImportGroup)
                      AND resultImportRowStatus EQ "pendente" AND compareNoCase(trim(cod_timer), "racezone") EQ 0/>
                  <cfset resultImportLinkPrimary = resultImportLinkAvailable AND NOT event_active/>
                  <cfset resultImportSuggestionState = "not_checked"/>
                  <cfif resultImportLinkPrimary>
                    <cfset resultImportCachedSuggestion = resultImportSuggestionService.cachedFor(event_group)/>
                    <cfset resultImportSuggestionState = resultImportCachedSuggestion.status ?: "not_checked"/>
                    <cfset resultImportSuggestionView = resultImportSuggestionMeta(resultImportSuggestionState)/>
                  </cfif>
                  <tr role="row" data-result-import-row data-status="#encodeForHTMLAttribute(resultImportRowStatus)#">
                    <td role="cell" class="result-import-event-cell">
                      <cfif val(suggested_event_id) GT 0>
                        <strong class="result-import-event-title" title="#encodeForHTMLAttribute(nome_evento)#">#encodeForHTML(nome_evento)#</strong>
                      <cfelse>
                        <strong class="result-import-event-title"
                               data-result-import-event-hint
                               data-hint-style="title"
                               data-submitted-tag="#encodeForHTMLAttribute(tag_evento_informada & '')#"
                               data-external-event-id="#encodeForHTMLAttribute(external_event_id & '')#"
                               data-public-url="#encodeForHTMLAttribute(url_resultado_publica & '')#"
                               data-data-url="#encodeForHTMLAttribute(url_resultado & '')#">
                          <cfif len(trim(tag_evento_informada & ""))>
                            #encodeForHTML(reReplace(tag_evento_informada, "[-_]+", " ", "all"))#
                          <cfelseif len(trim(external_event_id & ""))>
                            #encodeForHTML(external_event_id)#
                          <cfelse>
                            Evento externo
                          </cfif>
                        </strong>
                      </cfif>
                      <div class="result-import-row-meta">
                        <cfif val(suggested_event_id) GT 0><small class="text-muted">ID #suggested_event_id#</small></cfif>
                        <cfif resultImportLinkPrimary>
                          <span data-result-import-link-suggestion>
                          <span class="badge badge-#resultImportSuggestionView.color#" data-result-import-link-suggestion-badge>#resultImportSuggestionView.label#</span>
                          </span>
                        </cfif>
                        <cfif NOT len(VARIABLES.resultImportGroup) AND len(paired_members ?: "")>
                          <cfset mirrorRows=deserializeJSON(paired_members)/>
                          <span class="badge badge-info" title="Mesmo código, cloudId e percursos. Um vínculo vale para todo o grupo.">#arrayLen(mirrorRows)# origens</span>
                          <cfloop array="#mirrorRows#" item="mirrorRow">
                            <a class="small" href="#encodeForHTMLAttribute(resultImportQueueUrl({grupo=mirrorRow.g,status='',publicacao='',busca='',periodo=0,pagina=1,id=''}))#"
                               title="Histórico desta origem">###val(mirrorRow.n)#</a>
                          </cfloop>
                        <cfelseif NOT len(VARIABLES.resultImportGroup) AND val(group_total) GT 1>
                          <a class="small" href="#encodeForHTMLAttribute(resultImportQueueUrl({grupo=event_group,status='',publicacao='',busca='',periodo=0,pagina=1,id=''}))#"
                             aria-label="Histórico de #group_total# chamadas">Histórico · #group_total#</a>
                        </cfif>
                      </div>
                      <cfif resultImportLinkPrimary>
                        <small class="text-muted result-import-event-candidate" data-result-import-link-suggestion-candidate><cfif resultImportSuggestionState EQ "probable" AND arrayLen(resultImportCachedSuggestion.events ?: [])>#encodeForHTML(resultImportCachedSuggestion.events[1].label)#</cfif></small>
                      </cfif>
                    </td>
                    <td role="cell" class="result-import-send-cell">
                      <time datetime="#dateTimeFormat(data_recebimento, "yyyy-mm-dd'T'HH:nn:ss")#" title="#encodeForHTMLAttribute(resultImportDateTime(data_recebimento))#">#lsDateFormat(data_recebimento, "dd/mm/yy")# #lsTimeFormat(data_recebimento, "HH:mm")#</time>
                      <small class="text-muted d-block">###id_resultado_importacao#<cfif catalogue_discovery> · Catálogo RaceTag<cfelseif len(trim(cod_timer & ""))> · #encodeForHTML(cod_timer)#</cfif></small>
                    </td>
                    <td role="cell" class="result-import-state-cell">
                      <div class="result-import-row-tags">
                        <span class="badge badge-#resultImportRowProcessing.className#">#resultImportRowProcessing.label#</span>
                        <span class="badge badge-#resultImportRowPublication.className#">#resultImportRowPublication.label#</span>
                        <cfif queue_status EQ "arquivado" AND ignored_test><span class="badge badge-secondary">Teste · há fonte oficial</span></cfif>
                        <cfif len(resultImportRowReview.label)>
                          <span class="badge badge-warning" title="#encodeForHTMLAttribute((resultImportInvalidEvent OR manual_review_reason EQ 'deferred_check') AND len(erro_detalhe ?: '') ? erro_detalhe : resultImportRowReview.help)#">#encodeForHTML(resultImportRowReview.label)#</span>
                        <cfelseif listFindNoCase("pendente,falhou",queue_status) AND NOT val(suggested_event_id)>
                          <span class="badge badge-warning"><cfif link_source EQ "ambiguous">Vínculo ambíguo<cfelse>Sem vínculo</cfif></span>
                        </cfif>
                        <cfif resultImportRowHold>
                          <cfset resultImportRowHoldMeta = resultImportHoldMeta(resultImportHasHoldReason ? import_hold_reason : "")/>
                          <cfif len(resultImportRowHoldMeta.label)><small class="text-muted" title="#encodeForHTMLAttribute(resultImportRowHoldMeta.detail)#">#encodeForHTML(resultImportRowHoldMeta.label)#</small></cfif>
                        <cfelseif NOT resultImportHasTriageStatus AND NOT catalogue_discovery AND listFindNoCase("pendente,falhou,processando",queue_status) AND NOT open_results_enabled AND manual_review_reason NEQ "authorization_denied">
                          <span class="badge badge-danger" title="Intenção recebida no envio; a fonte é conferida antes de importar.">Intenção: não importar</span>
                        </cfif>
                        <cfif val(total_resultados) GT 0><small class="text-muted">#LSNumberFormat(total_resultados, "9,999")# resultados</small></cfif>
                      </div>
                    </td>
                    <td role="cell" class="result-import-actions-cell">
                      <div class="result-import-actions">
                      <cfif resultImportLinkAvailable AND val(paired_number ?: 0)>
                        <button type="button" class="btn btn-warning btn-sm" hidden
                                data-review-pair="#encodeForHTMLAttribute(submission_id)#" data-submission-number="#id_resultado_importacao#"
                                aria-haspopup="dialog" aria-controls="result-import-review">
                          <i class="fa-solid fa-link me-1" aria-hidden="true"></i>Revisar par
                        </button>
                      <cfelseif resultImportLinkAvailable>
                        <cfset resultImportSavedLink = val(saved_link_event_id ?: 0)/>
                        <button type="button" class="btn <cfif resultImportLinkPrimary>btn-warning<cfelse>btn-outline-warning</cfif> btn-sm"
                                data-result-import-link-open="#encodeForHTMLAttribute(submission_id)#"
                                data-result-import-express-allowed="#(resultImportLinkPrimary AND NOT resultImportSavedLink) ? 'true' : 'false'#"
                                data-result-import-awaiting-allowed="#(resultImportLinkPrimary AND NOT resultImportSavedLink AND NOT val(suggested_event_id ?: 0)) ? 'true' : 'false'#"
                                data-previous-event-id="#resultImportSavedLink#"
                                <cfif resultImportLinkPrimary AND NOT resultImportSavedLink AND NOT val(suggested_event_id ?: 0) AND link_source NEQ "ambiguous">data-review-eligible</cfif>
                                data-current-event-id="#event_active ? val(suggested_event_id) : 0#"
                                data-current-event-name="#encodeForHTMLAttribute(nome_evento ?: '')#"
                                <cfif resultImportLinkPrimary>data-link-suggestion="#encodeForHTMLAttribute(serializeJSON(resultImportCachedSuggestion))#"</cfif>
                                data-submission-number="#id_resultado_importacao#"
                                aria-haspopup="dialog" aria-controls="result-import-link-dialog" hidden>
                          <i class="fa-solid fa-link me-1" aria-hidden="true"></i><span data-result-import-link-label><cfif resultImportSavedLink>Alterar vínculo<cfelseif resultImportLinkPrimary AND resultImportSuggestionState EQ "probable">Confirmar vínculo<cfelse>Vincular</cfif></span>
                        </button>
                      </cfif>
                      <cfif VARIABLES.resultImportCanSaveLink AND NOT len(VARIABLES.resultImportGroup) AND queue_status EQ "aguardando_dados">
                        <button type="button" class="btn btn-outline-warning btn-sm" data-result-import-resume-data="#encodeForHTMLAttribute(submission_id)#" hidden>
                          <i class="fa-solid fa-rotate-left me-1" aria-hidden="true"></i>Voltar para pendências
                        </button>
                      </cfif>
                      <cfif VARIABLES.resultImportCanProcess AND listFindNoCase("pendente,falhou", queue_status)>
                        <cfset resultImportDiscardGrouped = NOT len(VARIABLES.resultImportGroup)/>
                        <cfset resultImportDiscardLabel = resultImportDiscardGrouped ? "Descartar o evento da fila" : "Descartar apenas esta submissão"/>
                        <form class="d-inline"
                              method="post"
                              action="#resultImportQueueUrl({ id = '' })#"
                              data-result-import-discard
                              data-can-process="true"
                              data-status="#encodeForHTMLAttribute(queue_status)#"
                              onsubmit="return confirm('<cfif resultImportDiscardGrouped>Descartar a prova da fila? Esta chamada e as anteriores pendentes ou com falha da mesma origem serão canceladas. O histórico e os envios mais novos serão preservados.<cfelse>Descartar apenas esta submissão? O histórico será preservado.</cfif>');">
                          <input type="hidden" name="result_import_queue_action" value="#resultImportDiscardGrouped ? 'descartar_grupo' : 'descartar'#"/>
                          <input type="hidden" name="submission_id" value="#encodeForHTMLAttribute(submission_id)#"/>
                          <input type="hidden" name="result_import_queue_csrf" value="#encodeForHTMLAttribute(VARIABLES.resultImportQueueCsrf)#"/>
                          <button class="btn btn-outline-danger btn-sm"
                                  type="submit"
                                  title="#resultImportDiscardLabel#"
                                  aria-label="#resultImportDiscardLabel#">
                            <i class="fa-solid fa-trash-can"></i>
                          </button>
                        </form>
                      </cfif>
                      <cfif VARIABLES.resultImportCanProcess AND compareNoCase(cod_timer, "racezone") EQ 0 AND listFindNoCase("pendente,falhou", queue_status)>
                        <cfset resultImportDirectAvailable = resultImportRowStatus NEQ "testes" AND NOT resultImportRowHold AND NOT len(VARIABLES.resultImportGroup) AND NOT len(resultImportRowReview.label)
                            AND ((queue_status EQ "pendente" AND event_active) OR can_retry_procedure_error)/>
                        <cfif resultImportDirectAvailable>
                          <cfset resultImportDirectLabel = can_retry_procedure_error ? "Tentar novamente"
                              : ((has_event_results OR isDate(last_processed_at)) ? "Reprocessar" : "Processar")/>
                          <form class="d-inline" method="post"
                                action="#encodeForHTMLAttribute(resultImportQueueUrl({ id = '' }))#"
                                data-result-import-run
                                data-event-label="#encodeForHTMLAttribute(nome_evento)#">
                            <input type="hidden" name="result_import_queue_action" value="processar_vinculada"/>
                            <input type="hidden" name="submission_id" value="#encodeForHTMLAttribute(submission_id)#"/>
                            <input type="hidden" name="result_import_queue_csrf" value="#encodeForHTMLAttribute(VARIABLES.resultImportQueueCsrf)#"/>
                            <button class="btn btn-warning btn-sm" type="submit"
                                    title="#resultImportDirectLabel# após conferir a autorização atual do provedor"
                                    aria-label="#resultImportDirectLabel# #encodeForHTMLAttribute(nome_evento)#">
                              #resultImportDirectLabel#
                            </button>
                          </form>
                        </cfif>
                        <cfset resultImportReviewAction = resultImportRowHold ? "Conferir autorização no importador RaceTag Pro"
                            : (len(resultImportRowReview.action) AND NOT resultImportLinkPrimary
                                ? resultImportRowReview.action : "Abrir importador detalhado RaceTag Pro")/>
                        <cfset resultImportDetailReturnUrl = "/administracao/importacoes-resultados/" & removeChars(resultImportQueueUrl({ id = '' }), 1, 2)/>
                        <a class="btn <cfif resultImportDirectAvailable OR resultImportLinkPrimary>btn-outline-warning<cfelse>btn-warning</cfif> btn-sm"
                           href="/racetag/?submission_id=#encodeForURL(submission_id)#&amp;return_url=#encodeForURL(resultImportDetailReturnUrl)#"
                           title="#encodeForHTMLAttribute(resultImportReviewAction)#"
                           aria-label="#encodeForHTMLAttribute(resultImportReviewAction)#">
                          <i class="fa-solid fa-gears" aria-hidden="true"></i>
                        </a>
                      </cfif>
                      <a class="btn btn-outline-warning btn-sm"
                         href="#resultImportQueueUrl({ id = submission_id })#"
                         title="Ver detalhes da submissão"
                         aria-label="Ver detalhes da submissão">
                        <i class="fa-solid fa-eye"></i>
                      </a>
                      </div>
                    </td>
                  </tr>
                </cfoutput>
              </tbody>
            </table>
          </div>

          <nav class="d-flex justify-content-between align-items-center gap-2" aria-label="Paginação da fila">
            <cfoutput>
              <a class="btn btn-outline-light btn-sm <cfif VARIABLES.resultImportPage LTE 1>disabled</cfif>"
                 href="#resultImportQueueUrl({ pagina = max(1, VARIABLES.resultImportPage - 1), id = '' })#"
                 <cfif VARIABLES.resultImportPage LTE 1>aria-disabled="true" tabindex="-1"</cfif>>
                <i class="fa-solid fa-chevron-left me-1"></i>Anterior
              </a>
              <span class="small text-muted">#VARIABLES.resultImportPage# / #VARIABLES.resultImportTotalPages#</span>
              <a class="btn btn-outline-light btn-sm <cfif VARIABLES.resultImportPage GTE VARIABLES.resultImportTotalPages>disabled</cfif>"
                 href="#resultImportQueueUrl({ pagina = min(VARIABLES.resultImportTotalPages, VARIABLES.resultImportPage + 1), id = '' })#"
                 <cfif VARIABLES.resultImportPage GTE VARIABLES.resultImportTotalPages>aria-disabled="true" tabindex="-1"</cfif>>
                Próxima<i class="fa-solid fa-chevron-right ms-1"></i>
              </a>
            </cfoutput>
          </nav>
        <cfelse>
          <div class="business-empty-state">
            <cfif resultImportAwaitingView>
              <strong>Nenhuma prova aguardando dados neste recorte.</strong>
            <cfelseif resultImportNoImportView>
              <strong>Nenhum envio marcado para não importar neste recorte.</strong>
            <cfelseif VARIABLES.resultImportLinkFilter EQ "sem">
              <strong>Nenhuma prova pendente de vínculo neste recorte.</strong>
            <cfelseif VARIABLES.resultImportLinkFilter EQ "bloqueios">
              <strong>Nenhuma prova vinculada com bloqueio neste recorte.</strong>
            <cfelse>
              <strong>Nenhuma submissão encontrada.</strong>
              <span class="text-muted">Ajuste os filtros ou aguarde uma nova chamada do cronometrador.</span>
            </cfif>
          </div>
        </cfif>
      </cfif>
    </div>
  </div>
  <cfif VARIABLES.resultImportCanProcess AND NOT len(VARIABLES.resultImportError)>
    <dialog class="result-import-run-dialog" data-result-import-run-dialog aria-labelledby="result-import-run-title">
      <h2 id="result-import-run-title" class="h5 mb-3" data-result-import-run-title tabindex="-1">Processamento de resultados</h2>
      <div class="d-flex align-items-center gap-2 mb-2">
        <span class="spinner-border spinner-border-sm text-warning flex-shrink-0" aria-hidden="true" data-result-import-run-spinner hidden></span>
        <p class="mb-0 result-import-id" role="status" data-result-import-run-status></p>
      </div>
      <ul class="list-unstyled mb-0" data-result-import-run-items aria-label="Resultado por prova" tabindex="0"></ul>
      <div class="d-flex flex-wrap justify-content-end gap-2 mt-3 pt-3 border-top">
        <button class="btn btn-outline-light btn-sm" type="button" data-result-import-run-close>Fechar</button>
        <cfoutput><a class="btn btn-warning btn-sm" href="#encodeForHTMLAttribute(resultImportQueueUrl({ id = '' }))#" data-result-import-run-refresh hidden>Atualizar fila</a></cfoutput>
      </div>
    </dialog>
  </cfif>
  <cfif VARIABLES.resultImportCanSaveLink AND NOT len(VARIABLES.resultImportError)>
    <cfinclude template="includes/express-batch.cfm"/>
    <dialog class="ri-review" id="result-import-review" aria-labelledby="review-title">
      <header class="ri-review-top">
        <div class="ri-review-line">
          <h2 id="review-title" class="h5 m-0">Revisar vínculos em lote</h2>
          <div class="ri-review-legend">
            <span>✓ Coincide</span><span>≈ Parcial</span><span>× Diverge</span><span>– Sem dados</span>
          </div>
          <button type="button" class="btn btn-sm btn-outline-light" data-review-close>Fechar</button>
        </div>
        <div class="ri-review-line">
          <div class="ri-review-tools">
            <label for="review-filter" class="small">Exibir</label>
            <select id="review-filter" class="form-select form-select-sm" autofocus>
              <option value="matches">Com sugestão</option>
              <option value="strong">Mais seguras</option>
              <option value="review">Conferir</option>
              <option value="none">Sem sugestão</option>
              <option value="all">Todas desta página</option>
            </select>
            <button type="button" class="btn btn-sm btn-outline-warning" data-review-strong disabled>Marcar mais seguras</button>
            <button type="button" class="btn btn-sm btn-link text-muted" data-review-clear disabled>Limpar seleção</button>
          </div>
          <span class="small text-muted" role="status" data-review-progress></span>
        </div>
      </header>
      <div class="ri-review-scroll" tabindex="0" role="region" aria-label="Comparação das provas">
        <div class="ri-review-head" aria-hidden="true">
          <span>Origem · RaceTag</span><span>Catálogo · Road Runners</span><span>Conferência</span>
        </div>
        <div data-review-list></div>
        <p class="p-4 text-center text-muted" data-review-empty></p>
      </div>
      <footer class="ri-review-line">
        <div class="small">
          <strong role="status" data-review-summary></strong>
          <div class="text-muted">Só salva os vínculos. O cron confere a autorização antes de importar.</div>
        </div>
        <button type="button" class="btn btn-warning btn-sm" data-review-save disabled>Confirmar vínculos</button>
      </footer>
    </dialog>
    <dialog class="result-import-link-dialog" id="result-import-link-dialog" data-result-import-link-dialog aria-labelledby="result-import-link-title">
      <h2 id="result-import-link-title" class="h5 mb-1" data-result-import-link-title>Vincular prova</h2>
      <p class="small text-muted mb-3" data-result-import-link-source></p>
      <cfoutput>
        <form method="post" action="#encodeForHTMLAttribute(resultImportQueueUrl())#" data-result-import-link-form>
          <input type="hidden" name="result_import_queue_csrf" value="#encodeForHTMLAttribute(VARIABLES.resultImportQueueCsrf)#"/>
      </cfoutput>
        <div data-result-import-link-picker>
          <label for="result-import-link-search" class="form-label small mb-1">Nome ou ID da prova</label>
          <input type="search" class="form-control form-control-sm" id="result-import-link-search" maxlength="100" autocomplete="off" data-result-import-link-search autofocus/>
          <label for="result-import-link-choice" class="form-label small mb-1 mt-3" data-result-import-link-choice-label hidden>Evento Road Runners</label>
          <select class="form-select form-select-sm" id="result-import-link-choice" size="4" aria-describedby="result-import-link-status" data-result-import-link-choice hidden></select>
          <button class="btn btn-outline-warning btn-sm mt-2" type="button" data-result-import-link-create
                  title="Criar a prova se as opções não corresponderem" hidden>
            <i class="fa-solid fa-plus me-1" aria-hidden="true"></i>Cadastro expresso
          </button>
          <button class="btn btn-outline-light btn-sm mt-2" type="button" data-result-import-awaiting-data
                  title="Separar esta prova para pesquisa sem descartar os envios" hidden>
            <i class="fa-solid fa-clock me-1" aria-hidden="true"></i>Aguardar dados
          </button>
        </div>
        <fieldset data-result-import-express-fields hidden disabled>
          <legend class="visually-hidden">Dados da nova prova</legend>
          <div class="mb-2">
            <label for="result-import-express-name" class="form-label small mb-1">Nome da prova</label>
            <input type="text" class="form-control form-control-sm" id="result-import-express-name" minlength="3" maxlength="180" required data-result-import-express-name/>
          </div>
          <div class="row g-2 mb-2">
            <div class="col-6">
              <label for="result-import-express-start" class="form-label small mb-1">Data de início</label>
              <input type="date" class="form-control form-control-sm" id="result-import-express-start" required data-result-import-express-start/>
            </div>
            <div class="col-6">
              <label for="result-import-express-end" class="form-label small mb-1">Data final</label>
              <input type="date" class="form-control form-control-sm" id="result-import-express-end" data-result-import-express-end/>
            </div>
          </div>
          <div class="row g-2 mb-2">
            <div class="col-4 col-sm-3">
              <label for="result-import-express-uf" class="form-label small mb-1">UF</label>
              <select class="form-select form-select-sm" id="result-import-express-uf" required data-result-import-express-uf>
                <option value="">Selecione</option>
                <cfloop list="AC,AL,AP,AM,BA,CE,DF,ES,GO,MA,MT,MS,MG,PA,PB,PR,PE,PI,RJ,RN,RS,RO,RR,SC,SP,SE,TO" index="resultImportExpressUf">
                  <cfoutput><option value="#resultImportExpressUf#">#resultImportExpressUf#</option></cfoutput>
                </cfloop>
              </select>
            </div>
            <div class="col-8 col-sm-9">
              <label for="result-import-express-city-search" class="form-label small mb-1">Buscar município</label>
              <input type="search" class="form-control form-control-sm" id="result-import-express-city-search" maxlength="100" autocomplete="off" aria-describedby="result-import-express-city-status" data-result-import-express-city-search/>
            </div>
            <div class="col-12">
              <label for="result-import-express-city" class="form-label small mb-1">Município no catálogo</label>
              <select class="form-select form-select-sm" id="result-import-express-city" aria-describedby="result-import-express-city-status" required data-result-import-express-city></select>
              <div class="form-text" id="result-import-express-city-status" role="status" data-result-import-express-city-status></div>
            </div>
          </div>
          <div class="mb-2">
            <label for="result-import-express-type" class="form-label small mb-1">Tipo de prova</label>
            <select class="form-select form-select-sm" id="result-import-express-type" required data-result-import-express-type>
              <option value="rua">Rua</option>
              <option value="trail">Trail</option>
              <option value="treino">Treino</option>
            </select>
          </div>
          <details class="small text-muted mb-2" data-result-import-express-reference hidden>
            <summary>Referências da origem</summary>
            <div class="mt-1" data-result-import-express-organizer></div>
            <div class="text-break" data-result-import-express-routes></div>
            <a href="" target="_blank" rel="noopener noreferrer" data-result-import-express-url hidden>Abrir página de resultados do provedor</a>
            <p class="mb-1">As URLs válidas são salvas no evento. Organizador e percursos são apenas para conferência.</p>
          </details>
        </fieldset>
        <p class="small text-muted mb-2 mt-1" id="result-import-link-status" data-result-import-link-status role="status" aria-live="polite"></p>
        <p class="small mb-0" data-result-import-link-help>O vínculo vale para novos envios da mesma prova. O cron só importa quando o provedor autorizar.</p>
        <p class="small mb-0" data-result-import-express-help hidden>Cria uma prova ativa e salva o vínculo e as URLs da origem, sem importar resultados.</p>
        <details class="result-import-source-details small mt-3" data-result-import-source-details>
          <summary class="fw-semibold">Ver dados da origem (JSON)</summary>
          <p class="text-muted mt-2 mb-1" data-result-import-source-status role="status"></p>
          <div data-result-import-source-content hidden>
            <h3 class="small fw-bold mt-2 mb-1" id="result-import-source-event-title">event.json — arquivo da prova</h3>
            <p class="text-muted mb-1" data-result-import-source-event-status hidden></p>
            <pre class="result-import-source-json mb-2" tabindex="0" aria-labelledby="result-import-source-event-title" data-result-import-source-event-text hidden></pre>
            <h3 class="small fw-bold mt-2 mb-1" id="result-import-source-catalogue-title">events.json — registro desta prova no catálogo</h3>
            <p class="text-muted mb-1" data-result-import-source-catalogue-status hidden></p>
            <pre class="result-import-source-json mb-2" tabindex="0" aria-labelledby="result-import-source-catalogue-title" data-result-import-source-catalogue-text hidden></pre>
          </div>
          <button type="button" class="btn btn-outline-light btn-sm mt-2" data-result-import-source-retry hidden>Tentar ler novamente</button>
        </details>
        <div class="d-flex flex-wrap justify-content-end gap-2 mt-3 pt-3 border-top">
          <button type="button" class="btn btn-outline-light btn-sm" data-result-import-link-close>Cancelar</button>
          <button type="submit" class="btn btn-warning btn-sm" data-result-import-link-save disabled>Salvar vínculo sem importar</button>
          <button type="button" class="btn btn-outline-light btn-sm" data-result-import-express-back hidden>Voltar à busca</button>
          <button type="submit" class="btn btn-warning btn-sm" data-result-import-express-submit hidden disabled>Criar e vincular</button>
        </div>
      </form>
    </dialog>
  </cfif>
</section>

<script src="/assets/js/result-import-queue.js?v=20261128-lote-elegivel"></script>
<script>
  if (window.ResultImportQueue) {
    window.ResultImportQueue.initialize(document);
  }
</script>
<cfif VARIABLES.resultImportCanSaveLink>
  <link rel="stylesheet" href="/assets/css/result-import-review.css?v=20261229-1"/>
  <link rel="stylesheet" href="/assets/css/result-import-express-batch.css?v=20261231-3"/>
  <script src="/assets/js/result-import-review.js?v=20261231-5" defer></script>
  <script src="/assets/js/result-import-express-batch.js?v=20261231-3" defer></script>
  <script src="/assets/js/result-import-link.js?v=20261231-3" defer></script>
</cfif>
