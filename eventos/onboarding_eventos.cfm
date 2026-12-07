<section class="events-onboarding-card" id="primeiro-evento" aria-labelledby="rp-first-title">
  <div class="events-onboarding-search">
    <span class="events-onboarding-kicker">Primeiro evento</span>
    <h2 id="rp-first-title">Vincule uma prova à sua conta</h2>
    <p id="rp-first-help">Busque pelo nome, link do RoadRunners, tag ou ID.</p>
    <form method="get" action="/eventos/">
      <cfif isDefined("qEventoSolicitacaoContas") AND qEventoSolicitacaoContas.recordcount GT 1>
        <label for="rp-first-account">Conta</label>
        <select id="rp-first-account" class="form-select mb-2" name="id_conta_solicitacao">
          <cfoutput query="qEventoSolicitacaoContas">
            <option value="#qEventoSolicitacaoContas.id_conta#" <cfif VARIABLES.eventoSolicitacaoSelectedAccountId EQ qEventoSolicitacaoContas.id_conta>selected</cfif>>#encodeForHTML(qEventoSolicitacaoContas.nome_conta)#</option>
          </cfoutput>
        </select>
      <cfelseif len(trim(VARIABLES.eventoSolicitacaoSelectedAccountId))>
        <cfoutput><input type="hidden" name="id_conta_solicitacao" value="#encodeForHTMLAttribute(VARIABLES.eventoSolicitacaoSelectedAccountId)#"/></cfoutput>
      </cfif>
      <label for="rp-first-event">Prova</label>
      <div class="events-onboarding-fields">
        <input id="rp-first-event" class="form-control" type="text" name="evento_referencia" aria-describedby="rp-first-help" placeholder="Nome ou link da prova"/>
        <button class="btn btn-warning" type="submit">Buscar</button>
      </div>
    </form>
  </div>
  <div class="events-onboarding-guide">
    <h3>Como funciona</h3>
    <ol>
      <li>Encontre a prova pela busca.</li>
      <li>Confira o local e a data e selecione <strong>Solicitar</strong>.</li>
      <li>Após a aprovação da equipe RunnerHub, a prova aparece na lista da conta.</li>
    </ol>
    <cfif VARIABLES.eventosShowRequestPanel AND (qEventoMinhasSolicitacoes.recordcount OR len(trim(VARIABLES.eventoSolicitacaoReferencia)))>
      <a href="#event-request-panel">
        <cfif VARIABLES.eventoMinhasSolicitacoesPendentes GT 0>
          Acompanhar pedidos (<cfoutput>#VARIABLES.eventoMinhasSolicitacoesPendentes#</cfoutput> em análise)
        <cfelseif len(trim(VARIABLES.eventoSolicitacaoReferencia))>
          Voltar à busca
        <cfelse>
          Ver solicitações
        </cfif>
        <span aria-hidden="true">→</span>
      </a>
    </cfif>
  </div>
</section>
