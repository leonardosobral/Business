<cfif structKeyExists(REQUEST,"businessDelegationEnabled") AND REQUEST.businessDelegationEnabled>
    <p><a href="/selecionar-conta/">Escolher conta e forma de acesso</a></p>
    <cfexit method="exittemplate"/>
</cfif>
<cfparam name="VARIABLES.businessAccountModalRequired" default="false"/>

<cfset VARIABLES.businessAccountModalIds=[]/>
<cfif (VARIABLES.businessRealIsAdmin ?: false) AND NOT VARIABLES.businessAccountModalRequired>
    <cfset VARIABLES.businessAccountModalIds=listToArray(valueList(qBusinessAccountContextOptions.id_conta))/>
<cfelseif isDefined("qBusinessAccountContextAccounts") AND qBusinessAccountContextAccounts.recordcount>
    <cfset VARIABLES.businessAccountModalIds=listToArray(valueList(qBusinessAccountContextAccounts.id_conta))/>
</cfif>
<cfset VARIABLES.businessAccountModalLogos=new services.BusinessAccountBranding().logos(VARIABLES.businessAccountModalIds)/>

<cfset VARIABLES.businessAccountModalRedirect = "/"/>
<cfif VARIABLES.businessAccountModalRequired
    AND isDefined("VARIABLES.businessAccountModalForcedRedirect")
    AND len(trim(VARIABLES.businessAccountModalForcedRedirect & ""))>
    <cfset VARIABLES.businessAccountModalRedirect = VARIABLES.businessAccountModalForcedRedirect/>
<cfelseif NOT VARIABLES.businessAccountModalRequired>
    <cfset VARIABLES.businessAccountModalRedirect = CGI.SCRIPT_NAME/>
    <cfif len(trim(CGI.QUERY_STRING))>
        <cfset VARIABLES.businessAccountModalRedirect = VARIABLES.businessAccountModalRedirect & "?" & CGI.QUERY_STRING/>
    </cfif>
</cfif>

<link rel="stylesheet" href="/assets/css/runpro-account-picker.css?v=20261207-1">
<script src="/assets/js/runpro-account-picker.js?v=20261206" defer></script>

<div data-account-picker class="modal fade business-account-modal runpro-picker" id="businessAccountContextModal" tabindex="-1" aria-labelledby="businessAccountContextModalLabel" aria-hidden="true" <cfif VARIABLES.businessAccountModalRequired>data-mdb-backdrop="static" data-mdb-keyboard="false"</cfif>>
  <div class="modal-dialog modal-dialog-centered modal-lg modal-dialog-scrollable">
    <div class="modal-content">
      <div class="modal-header picker-intro">
        <div>
          <img class="business-wordmark-compact" src="/lib/images/business-compact.svg" alt="Road Runners Business" width="100" height="14">
          <h2 class="modal-title" id="businessAccountContextModalLabel"><cfif VARIABLES.businessAccountModalRequired>Escolha uma conta<cfelse>Trocar conta</cfif></h2>
        </div>
        <cfif NOT VARIABLES.businessAccountModalRequired>
          <button type="button" class="btn-close" data-mdb-dismiss="modal" aria-label="Fechar">×</button>
        </cfif>
      </div>
      <div class="modal-body">
        <div class="picker-tools">
            <div class="picker-search" data-picker-search hidden>
                <svg aria-hidden="true" viewBox="0 0 24 24"><circle cx="10" cy="10" r="7"/><path d="m15 15 6 6"/></svg>
                <input type="search" aria-label="Buscar conta ou perfil" placeholder="Buscar conta ou perfil" autocomplete="off" spellcheck="false">
                <button type="button" data-picker-clear aria-label="Limpar busca" hidden>×</button>
            </div>
            <span data-picker-count aria-live="polite" aria-atomic="true"></span>
        </div>
        <p class="picker-message" data-picker-empty hidden>Nenhum acesso encontrado. Tente outro nome ou perfil.</p>
        <div class="business-account-modal-grid">
          <cfif isDefined("VARIABLES.businessRealIsAdmin") AND VARIABLES.businessRealIsAdmin AND NOT VARIABLES.businessAccountModalRequired>
            <form class="business-account-option" method="post" action="/selecionar-conta/">
              <input type="hidden" name="business_account_context_action" value="select"/>
              <input type="hidden" name="business_account_context_csrf" value="<cfoutput>#encodeForHTMLAttribute(VARIABLES.businessAccountContextCsrf)#</cfoutput>"/>
              <input type="hidden" name="business_account_context_id" value="all"/>
              <input type="hidden" name="business_account_context_redirect" value="<cfoutput>#encodeForHTMLAttribute(VARIABLES.businessAccountModalRedirect)#</cfoutput>"/>
              <button class="business-account-option-button <cfif NOT VARIABLES.businessAccountSimulationActive>is-active</cfif>" type="submit">
                <span class="business-account-option-icon picker-mark" aria-hidden="true"><i class="fa-solid fa-layer-group"></i></span>
                <span class="business-account-option-copy">
                  <span class="business-account-option-name">Todas as contas</span>
                  <span class="business-account-option-meta">Visão geral administrativa</span>
                  <cfif NOT VARIABLES.businessAccountSimulationActive><span class="picker-current">Em uso</span></cfif>
                </span>
              </button>
            </form>
          </cfif>

          <cfif isDefined("VARIABLES.businessRealIsAdmin") AND VARIABLES.businessRealIsAdmin AND NOT VARIABLES.businessAccountModalRequired>
            <cfoutput query="qBusinessAccountContextOptions">
              <cfset VARIABLES.businessAccountOptionLogo = VARIABLES.businessAccountModalLogos[qBusinessAccountContextOptions.id_conta] ?: ""/>
              <cfset VARIABLES.businessAccountOptionActive = len(trim(VARIABLES.businessActiveAccountId)) AND VARIABLES.businessActiveAccountId EQ qBusinessAccountContextOptions.id_conta/>
              <cfset VARIABLES.businessAccountOptionEnabled = qBusinessAccountContextOptions.status EQ "ATIVA"/>
              <form class="business-account-option" method="post" action="/selecionar-conta/">
                <input type="hidden" name="business_account_context_action" value="select"/>
                <input type="hidden" name="business_account_context_csrf" value="#encodeForHTMLAttribute(VARIABLES.businessAccountContextCsrf)#"/>
                <input type="hidden" name="business_account_context_id" value="#qBusinessAccountContextOptions.id_conta#"/>
                <input type="hidden" name="business_account_context_redirect" value="#encodeForHTMLAttribute(VARIABLES.businessAccountModalRedirect)#"/>
                <button class="business-account-option-button <cfif VARIABLES.businessAccountOptionActive>is-active</cfif>" type="submit" <cfif NOT VARIABLES.businessAccountOptionEnabled>disabled</cfif>>
                  <span class="business-account-option-icon picker-mark" aria-hidden="true">
                    <i class="fa-solid fa-building"></i>
                    <cfif len(VARIABLES.businessAccountOptionLogo)>
                      <img class="business-account-option-logo" src="#encodeForHTMLAttribute(VARIABLES.businessAccountOptionLogo)#" alt="" width="44" height="44" loading="lazy" referrerpolicy="no-referrer">
                    </cfif>
                  </span>
                  <span class="business-account-option-copy">
                    <span class="business-account-option-name">#encodeForHTML(qBusinessAccountContextOptions.nome_conta)#</span>
                    <span class="business-account-option-meta"><cfif VARIABLES.businessAccountOptionEnabled>Simulação interna<cfelse>Indisponível · #encodeForHTML(qBusinessAccountContextOptions.status)#</cfif></span>
                    <cfif VARIABLES.businessAccountOptionActive><span class="picker-current">Em uso</span></cfif>
                  </span>
                </button>
              </form>
            </cfoutput>
          <cfelseif isDefined("qBusinessAccountContextAccounts") AND qBusinessAccountContextAccounts.recordcount>
            <cfoutput query="qBusinessAccountContextAccounts">
              <cfset VARIABLES.businessAccountOptionLogo = VARIABLES.businessAccountModalLogos[qBusinessAccountContextAccounts.id_conta] ?: ""/>
              <cfset VARIABLES.businessAccountOptionActive = len(trim(VARIABLES.businessActiveAccountId)) AND VARIABLES.businessActiveAccountId EQ qBusinessAccountContextAccounts.id_conta/>
              <cfset VARIABLES.businessAccountOptionRole = qBusinessAccountContextAccounts.papel/>
              <cfswitch expression="#qBusinessAccountContextAccounts.papel#">
                <cfcase value="OWNER"><cfset VARIABLES.businessAccountOptionRole = "Titular"/></cfcase>
                <cfcase value="ADMIN"><cfset VARIABLES.businessAccountOptionRole = "Administrador"/></cfcase>
                <cfcase value="OPERADOR"><cfset VARIABLES.businessAccountOptionRole = "Operador"/></cfcase>
                <cfcase value="MEDICO"><cfset VARIABLES.businessAccountOptionRole = "Médico"/></cfcase>
                <cfcase value="VISUALIZADOR"><cfset VARIABLES.businessAccountOptionRole = "Auditor"/></cfcase>
              </cfswitch>
              <form class="business-account-option" method="post" action="/selecionar-conta/">
                <input type="hidden" name="business_account_context_action" value="select"/>
                <input type="hidden" name="business_account_context_csrf" value="#encodeForHTMLAttribute(VARIABLES.businessAccountContextCsrf)#"/>
                <input type="hidden" name="business_account_context_id" value="#qBusinessAccountContextAccounts.id_conta#"/>
                <input type="hidden" name="business_account_context_redirect" value="#encodeForHTMLAttribute(VARIABLES.businessAccountModalRedirect)#"/>
                <button class="business-account-option-button <cfif VARIABLES.businessAccountOptionActive>is-active</cfif>" type="submit">
                  <span class="business-account-option-icon picker-mark" aria-hidden="true">
                    <i class="fa-solid fa-building"></i>
                    <cfif len(VARIABLES.businessAccountOptionLogo)>
                      <img class="business-account-option-logo" src="#encodeForHTMLAttribute(VARIABLES.businessAccountOptionLogo)#" alt="" width="44" height="44" loading="lazy" referrerpolicy="no-referrer">
                    </cfif>
                  </span>
                  <span class="business-account-option-copy">
                    <span class="business-account-option-name">#encodeForHTML(qBusinessAccountContextAccounts.nome_conta)#</span>
                    <span class="business-account-option-meta">#encodeForHTML(VARIABLES.businessAccountOptionRole)#</span>
                    <cfif VARIABLES.businessAccountOptionActive><span class="picker-current">Em uso</span></cfif>
                  </span>
                </button>
              </form>
            </cfoutput>
          <cfelse>
            <p class="picker-message">Nenhuma conta está disponível para este usuário.<cfif VARIABLES.businessAccountModalRequired> <a href="/logout.cfm">Sair</a></cfif></p>
          </cfif>
        </div>
      </div>
      <cfif NOT VARIABLES.businessAccountModalRequired>
        <div class="modal-footer">
          <button type="button" class="btn btn-outline-light" data-mdb-ripple-init data-mdb-dismiss="modal">Cancelar</button>
        </div>
      </cfif>
    </div>
  </div>
</div>

<script>
  document.addEventListener('DOMContentLoaded', function () {
    var modalElement = document.getElementById('businessAccountContextModal');
    if (!modalElement || !window.mdb || !mdb.Modal) {
      return;
    }

    var modal = new mdb.Modal(modalElement, {
      backdrop: <cfif VARIABLES.businessAccountModalRequired>'static'<cfelse>true</cfif>,
      keyboard: <cfif VARIABLES.businessAccountModalRequired>false<cfelse>true</cfif>
    });

    document.querySelectorAll('[data-business-account-modal-open]').forEach(function (button) {
      button.addEventListener('click', function () {
        modalElement.addEventListener('hidden.mdb.modal', function () {
          button.focus({preventScroll: true});
        }, {once: true});
        modal.show();
      });
    });

    <cfif VARIABLES.businessAccountModalRequired>
      modal.show();
    </cfif>
  });
</script>
