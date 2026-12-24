<cfprocessingdirective pageencoding="utf-8"/>
<!--- BACKEND --->

<cfinclude template="includes/backend.cfm"/>

<cfset VARIABLES.inscricoesTotalPedidos = 0/>
<cfset VARIABLES.inscricoesValorTotal = 0/>
<cfset VARIABLES.inscricoesTicketMedio = 0/>
<cfset VARIABLES.inscricoesInfluTotal = 0/>
<cfset VARIABLES.inscricoesAssessoriaTotal = 0/>
<cfif qAdCountViews.recordcount AND NOT isNull(qAdCountViews.total)>
    <cfset VARIABLES.inscricoesTotalPedidos = val(qAdCountViews.total)/>
</cfif>
<cfif qAdValorTotal.recordcount AND NOT isNull(qAdValorTotal.total)>
    <cfset VARIABLES.inscricoesValorTotal = val(qAdValorTotal.total)/>
</cfif>
<cfif qAdValorMedio.recordcount AND NOT isNull(qAdValorMedio.total)>
    <cfset VARIABLES.inscricoesTicketMedio = val(qAdValorMedio.total)/>
</cfif>
<cfif qCountCuponsInflu.recordcount AND NOT isNull(qCountCuponsInflu.total)>
    <cfset VARIABLES.inscricoesInfluTotal = val(qCountCuponsInflu.total)/>
</cfif>
<cfif qCountCuponsAssessoria.recordcount AND NOT isNull(qCountCuponsAssessoria.total)>
    <cfset VARIABLES.inscricoesAssessoriaTotal = val(qCountCuponsAssessoria.total)/>
</cfif>
<cfset VARIABLES.inscricoesHasLinkedEvents = NOT (VARIABLES.cuponsRestrictByConta AND VARIABLES.cuponsEventosContaIds EQ "0")/>
<cfset VARIABLES.inscricoesHasData = VARIABLES.inscricoesHasLinkedEvents AND qCuponsBase.recordcount GT 0 AND VARIABLES.inscricoesTotalPedidos GT 0/>

<!--- TicketSports and RunPro use different identifiers. Display an optional
      name only when both the external code and the linked event are in scope. --->
<cfset VARIABLES.inscricoesLabels = {}/>
<cfset VARIABLES.inscricoesLookup = ""/>
<cfloop list="#VARIABLES.inscricoesEventos#" index="inscCode">
    <cfset VARIABLES.inscricoesLabels[inscCode] = "Evento " & inscCode/>
    <cfif NOT VARIABLES.cuponsRestrictByConta OR listFind(VARIABLES.cuponsEventosContaIds,inscCode)>
        <cfset VARIABLES.inscricoesLookup = listAppend(VARIABLES.inscricoesLookup,inscCode)/>
    </cfif>
</cfloop>
<cfif len(VARIABLES.inscricoesLookup)>
    <cftry>
        <cfquery name="qInscricoesLabels" timeout="2">
            SELECT v.cod_evento_externo, coalesce(nullif(trim(v.nome_evento_externo),''),e.nome_evento) AS nome
            FROM crm.tb_crm_evento_versoes v
            LEFT JOIN public.tb_evento_corridas e ON e.id_evento = v.id_evento
            WHERE v.fonte = 'ticketsports'
              AND v.cod_evento_externo IN (<cfqueryparam cfsqltype="cf_sql_varchar" list="true" value="#VARIABLES.inscricoesLookup#"/>)
              <cfif VARIABLES.cuponsRestrictByConta>
                AND v.id_evento IN (<cfqueryparam cfsqltype="cf_sql_integer" list="true" value="#VARIABLES.cuponsEventosContaIds#"/>)
              </cfif>
        </cfquery>
        <cfloop query="qInscricoesLabels">
            <cfif len(trim(qInscricoesLabels.nome ?: ""))>
                <cfset VARIABLES.inscricoesLabels[qInscricoesLabels.cod_evento_externo] = qInscricoesLabels.cod_evento_externo & " · " & trim(qInscricoesLabels.nome)/>
            </cfif>
        </cfloop>
        <cfcatch type="database"><!--- Reports remain available without CRM. ---></cfcatch>
    </cftry>
</cfif>
<cfset VARIABLES.inscricoesAccount = trim(VARIABLES.businessActiveAccountName ?: "")/>
<cfif NOT len(VARIABLES.inscricoesAccount)>
    <cfset VARIABLES.inscricoesAccount = VARIABLES.cuponsEffectiveIsAdmin ? "Todas as contas" : "Minha conta"/>
</cfif>
<cfset VARIABLES.inscricoesShowWebhook = VARIABLES.inscricoesFloripa2027Allowed ?: false/>
<cfif VARIABLES.inscricoesShowWebhook>
    <cfset VARIABLES.inscricoesLabels["88278"] = "88278 · Maratona Internacional de Floripa 2027"/>
</cfif>
<link rel="stylesheet" href="/assets/css/runpro-stripes.css?v=20261206-1"/>
<link rel="stylesheet" href="/inscricoes/runpro-inscricoes.css?v=20261206-1"/>
<cfif VARIABLES.inscricoesShowWebhook>
    <link rel="stylesheet" href="/inscricoes/webhook.css?v=20261219-1"/>
</cfif>
<script src="/inscricoes/runpro-inscricoes.js?v=20261206-1" defer></script>

<section class="rp-insc" aria-labelledby="insc-title">
  <header class="rp-insc-header runpro-stripes">
    <div>
      <p><cfoutput>#encodeForHTML(VARIABLES.inscricoesAccount)#</cfoutput></p>
      <h1 id="insc-title">Inscrições</h1>
    </div>
    <nav aria-label="Atalhos de inscrições">
      <a href="/eventos/">Eventos</a>
      <a href="/suporte/">Suporte</a>
    </nav>
  </header>

  <form method="get" action="/inscricoes/" class="rp-insc-filter">
    <label for="inscricoes-evento">Prova no TicketSports</label>
    <select id="inscricoes-evento" name="cod_evento" aria-describedby="insc-filter-help">
      <cfloop list="#VARIABLES.inscricoesEventos#" index="inscCode">
        <cfoutput><option value="#encodeForHTMLAttribute(inscCode)#"<cfif inscCode EQ VARIABLES.cuponsTicketSportsCodEvento> selected</cfif>>#encodeForHTML(VARIABLES.inscricoesLabels[inscCode])#</option></cfoutput>
      </cfloop>
    </select>
    <button type="submit" class="rp-insc-action">Consultar</button>
    <small id="insc-filter-help" hidden>Ao trocar de prova, a página será atualizada.</small>
  </form>

  <cfif VARIABLES.inscricoesShowWebhook>
    <cfinclude template="includes/webhook.cfm"/>
  </cfif>

  <cfif NOT VARIABLES.inscricoesHasLinkedEvents>
    <section class="rp-insc-empty">
      <h2>Vincule uma prova à conta</h2>
      <p>Busque a prova em Eventos e solicite o vínculo. Após a aprovação, volte aqui para acompanhar as inscrições e vendas disponíveis.</p>
      <a class="rp-insc-action" href="/eventos/#primeiro-evento">Solicitar vínculo</a>
    </section>
  <cfelseif NOT VARIABLES.inscricoesHasData AND NOT VARIABLES.inscricoesShowWebhook>
    <section class="rp-insc-empty">
      <h2>Nenhuma inscrição disponível</h2>
      <p>Não há dados de inscrições pagas para esta conta em <strong><cfoutput>#encodeForHTML(VARIABLES.inscricoesLabels[VARIABLES.cuponsTicketSportsCodEvento])#</cfoutput></strong>. Selecione outra prova ou confira os eventos vinculados.</p>
      <a class="rp-insc-action" href="/eventos/">Conferir eventos</a>
    </section>
  <cfelseif VARIABLES.inscricoesHasData>
    <section aria-labelledby="insc-summary">
      <cfoutput>
      <h2 id="insc-summary"><cfif VARIABLES.inscricoesShowWebhook>API · </cfif>#encodeForHTML(VARIABLES.inscricoesLabels[VARIABLES.cuponsTicketSportsCodEvento])#</h2>
      <dl class="rp-insc-totals">
        <div><dt>Inscrições pagas</dt><dd>#LSNumberFormat(VARIABLES.inscricoesTotalPedidos, "9,999,999")#</dd></div>
        <div><dt>Vendas</dt><dd>#lsCurrencyFormat(VARIABLES.inscricoesValorTotal)#</dd></div>
        <div><dt>Ticket médio dos cupons</dt><dd>#lsCurrencyFormat(VARIABLES.inscricoesTicketMedio)#</dd></div>
      </dl>
      </cfoutput>
    </section>

    <cfset VARIABLES.inscricoesReports = [
        {title="Todos", rows=qCuponsBase, total=VARIABLES.inscricoesTotalPedidos},
        {title="Influenciadores", rows=qCuponsInflu, total=VARIABLES.inscricoesInfluTotal},
        {title="Assessorias", rows=qCuponsAssessoria, total=VARIABLES.inscricoesAssessoriaTotal}
    ]/>
    <section aria-labelledby="insc-reports">
      <div class="rp-insc-toolbar">
        <h2 id="insc-reports">Desempenho por cupom</h2>
        <label hidden>Buscar cupom
          <input type="search" id="rp-insc-search" placeholder="Nome do cupom"/>
        </label>
      </div>
      <nav aria-label="Grupos de cupons" id="ex1" class="rp-insc-tabs">
        <cfloop from="1" to="3" index="inscIndex">
          <cfset inscReport = VARIABLES.inscricoesReports[inscIndex]/>
          <cfoutput>
          <a id="ex1-tab-#inscIndex#" href="##ex1-pills-#inscIndex#" aria-controls="ex1-pills-#inscIndex#">
            #inscReport.title# <span>#LSNumberFormat(inscReport.rows.recordcount)#</span>
          </a>
          </cfoutput>
        </cfloop>
      </nav>
      <div id="ex1-content">
        <cfloop from="1" to="3" index="inscIndex">
          <cfset inscReport = VARIABLES.inscricoesReports[inscIndex]/>
          <cfset qInscRows = inscReport.rows/>
          <cfoutput><section id="ex1-pills-#inscIndex#" aria-labelledby="ex1-tab-#inscIndex#" class="rp-insc-report">
            <h3>#inscReport.title#</h3></cfoutput>
            <cfif NOT qInscRows.recordcount>
              <p class="rp-insc-empty">Nenhum cupom deste grupo na prova selecionada.</p>
            <cfelse>
              <p class="rp-insc-note">A participação considera todas as inscrições deste grupo.</p>
              <p role="status" class="rp-insc-matches"></p>
              <div class="rp-insc-scroll">
                <table role="table" class="rp-insc-table" aria-label="Desempenho dos cupons">
                  <thead role="rowgroup">
                    <tr role="row">
                      <th scope="col" role="columnheader">Cupom</th>
                      <th scope="col" role="columnheader">Inscrições</th>
                      <th scope="col" role="columnheader">Participação</th>
                      <th scope="col" role="columnheader">Vendas</th>
                      <th scope="col" role="columnheader">Vendas líquidas</th>
                      <th scope="col" role="columnheader">Ticket médio</th>
                      <th scope="col" role="columnheader">Ticket líquido</th>
                      <th scope="col" role="columnheader">Cashback</th>
                    </tr>
                  </thead>
                  <tbody role="rowgroup">
                    <cfoutput query="qInscRows">
                      <cfset VARIABLES.inscricoesLinhaPercentual = 0/>
                      <cfif inscReport.total GT 0>
                        <cfset VARIABLES.inscricoesLinhaPercentual = (qInscRows.pedidos * 100) / inscReport.total/>
                      </cfif>
                      <tr role="row" data-insc-coupon>
                        <th scope="row" role="rowheader">
                          <span>#encodeForHTML(qInscRows.titulocupom)#</span>
                          <cfif qInscRows.titulocupom CONTAINS "influ"><small>Influenciador</small></cfif>
                          <cfif qInscRows.titulocupom CONTAINS "cashback"><small class="rp-insc-cashback">Cashback</small></cfif>
                        </th>
                        <td role="cell" data-label="Inscrições">#lsNumberFormat(qInscRows.pedidos)#</td>
                        <td role="cell" data-label="Participação">#lsNumberFormat(VARIABLES.inscricoesLinhaPercentual, "9.9")#%</td>
                        <td role="cell" data-label="Vendas">#lsCurrencyFormat(qInscRows.vendas)#</td>
                        <td role="cell" data-label="Vendas líquidas">#lsCurrencyFormat(qInscRows.repasse)#</td>
                        <td role="cell" data-label="Ticket médio">#lsCurrencyFormat(qInscRows.ticket_medio)#</td>
                        <td role="cell" data-label="Ticket líquido">#lsCurrencyFormat(qInscRows.ticket_medio_repasse)#</td>
                        <td role="cell" data-label="Cashback"><cfif qInscRows.titulocupom CONTAINS "cashback">#lsCurrencyFormat(qInscRows.cashback)#<cfelse>—</cfif></td>
                      </tr>
                      <cfif VARIABLES.cuponsCanOperate AND isDefined("URL.acao") AND URL.acao EQ "editar" AND isDefined("URL.campanha") AND URL.campanha EQ qInscRows.titulocupom>
                        <tr role="row" class="rp-insc-edit">
                          <td role="cell" colspan="8">
                            <a href="/inscricoes/?cod_evento=#VARIABLES.cuponsTicketSportsCodEvento###ex1-pills-#inscIndex#">Fechar</a>
                            <cfif qEventosAds.recordcount AND listFindNoCase(qEventosAds.columnList,"cpc_max")>
                              <cfset VARIABLES.campanha = QueryGetRow(qEventosAds, qEventosAds.currentRow)>
                              <h3>Editar campanha</h3>
                              <cfinclude template="includes/form_campanha.cfm"/>
                            <cfelse>
                              <p>Os dados da campanha não estão disponíveis neste relatório. <a href="/ads/">Abrir Publicidade</a></p>
                            </cfif>
                          </td>
                        </tr>
                      </cfif>
                    </cfoutput>
                  </tbody>
                </table>
              </div>
            </cfif>
          </section>
        </cfloop>
      </div>
    </section>
  </cfif>
</section>
