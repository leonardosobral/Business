<cfprocessingdirective pageencoding="utf-8"/>
<cfif NOT (VARIABLES.inscricoesShowWebhook ?: false) OR NOT isDefined("REQUEST.businessIdentity.id")
    OR VARIABLES.cuponsTicketSportsCodEvento NEQ 88278>
    <cfheader statuscode="403"/><cfabort/>
</cfif>
<cftry>
    <cfset wh = new services.TicketSportsWebhook().snapshot()/>
    <cfcatch type="any">
        <cfset wh = {}/>
        <cflog type="error" file="ticketsports-business" text="Falha na leitura das entregas da prova 88278."/>
    </cfcatch>
</cftry>
<section class="ts-sales" aria-labelledby="ts-heading">
  <header>
    <div>
      <span class="ts-source">Ticket Sports · Webhook</span>
      <h2 id="ts-heading">Floripa 2027 <span>Vendas parciais</span></h2>
    </div>
    <a class="ts-refresh" href="/inscricoes/?cod_evento=88278">Atualizar dados</a>
  </header>
  <cfif structIsEmpty(wh)>
    <p role="alert">Não foi possível consultar os pedidos agora. Tente atualizar os dados em alguns instantes.</p>
  <cfelseif NOT wh.receipts>
    <p><cfif wh.invalid>As entregas recebidas precisam de conferência.<cfelse>Aguardando o primeiro pedido da Ticket Sports.</cfif></p>
  <cfelse>
    <cfoutput>
    <p class="ts-dates">Recebimentos desde #dateTimeFormat(wh.first,"dd/mm/yyyy","America/Sao_Paulo")# · Última entrega em #dateTimeFormat(wh.last,"dd/mm/yyyy 'às' HH:nn","America/Sao_Paulo")# (Brasília)</p>
    <p>O histórico anterior à ativação está incompleto. <cfif VARIABLES.inscricoesHasData>Os pedidos podem aparecer também na API abaixo. <strong>Não some os dois painéis.</strong><cfelse>Os cupons e o número do lote ainda não estão disponíveis.</cfif></p>
    <dl class="rp-insc-totals">
      <div><dt>Inscrições pagas</dt><dd>#lsNumberFormat(wh.registrations,"9,999,999")#</dd></div>
      <div><dt>Pedidos pagos</dt><dd>#lsNumberFormat(wh.paid,"9,999,999")#</dd></div>
      <div><dt>Valor dos pedidos</dt><dd><cfif wh.missingValues>—<cfelse>#lsCurrencyFormat(wh.cents/100)#</cfif></dd></div>
      <div><dt>Ticket por pedido</dt><dd><cfif wh.missingValues OR NOT wh.paid>—<cfelse>#lsCurrencyFormat(round(wh.cents/wh.paid)/100)#</cfif></dd></div>
    </dl>
    <cfif wh.invalid OR wh.issues OR wh.missingValues OR wh.repeated OR wh.unknown OR wh.unmapped>
      <p class="ts-warning" role="status">Dados em conferência.
        <cfif wh.invalid>Entregas inválidas excluídas (#wh.invalid#).</cfif>
        <cfif wh.issues>Registros de participantes incompletos ou repetidos (#wh.issues#).</cfif>
        <cfif wh.missingValues>Pedidos com valor inválido (#wh.missingValues#). Totais financeiros suspensos.</cfif>
        <cfif wh.repeated>Inscrições repetidas entre pedidos, contadas uma vez (#wh.repeated#).</cfif>
        <cfif wh.unknown>Pedidos com situação desconhecida (#wh.unknown#).</cfif>
        <cfif wh.unmapped>Itens sem classificação fora da lista de adicionais (#wh.unmapped#).</cfif>
      </p>
    </cfif>
    <cfif wh.paid>
      <div class="ts-breakdown">
        <cfloop array="#wh.groups#" index="whGroup">
          <section>
            <h3>#encodeForHTML(whGroup.title)#</h3>
            <cfif whGroup.title EQ "Produtos adicionais">
              <p>#wh.withProducts# de #wh.registrations# inscrições com adicionais. Exclui camisetas obrigatórias.</p>
            </cfif>
            <cfif NOT arrayLen(whGroup.rows)>
              <p>Sem registros.</p>
            <cfelse>
              <cfset whMax=max(whGroup.rows[1].n,whGroup.rows[arrayLen(whGroup.rows)].n)/>
              <ol>
                <cfloop array="#whGroup.rows#" index="whRow">
                  <li>
                    <span>#encodeForHTML(whRow.label)#</span>
                    <b>#lsNumberFormat(whRow.n,"9,999,999")#</b>
                    <small>#lsNumberFormat(100*whRow.n/wh.registrations,"9.99")#%</small>
                    <meter min="0" max="#whMax#" value="#whRow.n#" aria-label="#encodeForHTMLAttribute(whRow.label)#" aria-valuetext="#whRow.n# de #wh.registrations#"></meter>
                  </li>
                </cfloop>
              </ol>
            </cfif>
          </section>
        </cfloop>
      </div>
      <p class="ts-caption">As barras comparam volumes dentro de cada grupo. Os percentuais usam o total de inscrições pagas. Cada desafio conta como uma inscrição. Uma inscrição pode incluir vários produtos.</p>
      <section class="ts-history">
        <h3>Pagamentos por dia</h3>
        <p>A data de pagamento pode ser anterior ao recebimento do pedido.</p>
        <cfloop from="1" to="#min(8,arrayLen(wh.days))#" index="whIndex" step="7">
            <cfif whIndex EQ 8><details><summary>Ver todas as datas anteriores (#arrayLen(wh.days)-7#)</summary></cfif>
            <table>
              <thead><tr><th scope="col">Data</th><th scope="col">Pedidos</th><th scope="col">Inscrições</th><th scope="col">Valor</th></tr></thead>
              <tbody>
              <cfloop from="#whIndex#" to="#whIndex EQ 1 ? min(7,arrayLen(wh.days)) : arrayLen(wh.days)#" index="whPos">
                <cfset whDay=wh.days[whPos]/>
                <tr>
                  <th scope="row"><cfif whDay.day EQ "Sem data">Sem data<cfelse>#right(whDay.day,2)#/#mid(whDay.day,6,2)#/#left(whDay.day,4)#</cfif></th>
                  <td>#whDay.paid#<span> #whDay.paid EQ 1 ? "pedido" : "pedidos"#</span></td>
                  <td>#whDay.n#<span> #whDay.n EQ 1 ? "inscrição" : "inscrições"#</span></td>
                  <td><cfif whDay.missing>—<cfelse>#lsCurrencyFormat(whDay.cents/100)#</cfif></td>
                </tr>
              </cfloop>
              </tbody>
            </table>
            <cfif whIndex EQ 8></details></cfif>
        </cfloop>
      </section>
    </cfif>
    <details class="ts-method">
      <summary>Como os pedidos são contados</summary>
      <p>O webhook recebeu #wh.receipts# notificações válidas. Cada pedido pago entra uma vez, pelo seu valor total. O ticket médio divide esse valor pelo número de pedidos pagos. Cada inscrição paga entra uma vez pelo número de inscrição.</p>
      <p>Fora dos totais · #wh.pending# pendentes, #wh.canceled# cancelados ou estornados e #wh.courtesy# cortesias. O webhook não identifica o cupom. Valores individuais e repasses ainda precisam de conferência.</p>
    </details>
    </cfoutput>
  </cfif>
</section>
