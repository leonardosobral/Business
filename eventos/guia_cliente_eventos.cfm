<cfif isDefined("VARIABLES.adminRestrictByConta")
    AND VARIABLES.adminRestrictByConta
    AND NOT (isDefined("VARIABLES.eventosShowOnboarding") AND VARIABLES.eventosShowOnboarding)
    AND NOT len(trim(URL.id_evento))
    AND qEventos.recordcount GT 0>

    <cfset VARIABLES.eventosClienteTotal = qEventos.recordcount/>
    <cfset VARIABLES.eventosClienteComInscricao = VARIABLES.rpTotals.insc/>
    <cfset VARIABLES.eventosClienteComConteudo = VARIABLES.rpTotals.content/>
    <cfset VARIABLES.eventosClienteIncompletos = 0/>
    <cfset VARIABLES.eventosClientePrimeiroIncompletoId = ""/>
    <cfset VARIABLES.eventosClientePrimeiroIncompletoNome = ""/>

    <cfloop query="qEventos">
        <cfset VARIABLES.eventosClienteCamposPendentes = 0/>
        <cfset VARIABLES.eventosClienteUrlInscricao = isNull(qEventos.url_inscricao) ? "" : qEventos.url_inscricao/>
        <cfset VARIABLES.eventosClienteEndereco = isNull(qEventos.endereco) ? "" : qEventos.endereco/>
        <cfset VARIABLES.eventosClienteDescricao = isNull(qEventos.descricao) ? "" : qEventos.descricao/>
        <cfset VARIABLES.eventosClienteCategorias = isNull(qEventos.categorias) ? "" : qEventos.categorias/>
        <cfif NOT len(trim(VARIABLES.eventosClienteUrlInscricao))>
            <cfset VARIABLES.eventosClienteCamposPendentes = VARIABLES.eventosClienteCamposPendentes + 1/>
        </cfif>
        <cfif NOT len(trim(VARIABLES.eventosClienteEndereco))>
            <cfset VARIABLES.eventosClienteCamposPendentes = VARIABLES.eventosClienteCamposPendentes + 1/>
        </cfif>
        <cfif NOT len(trim(VARIABLES.eventosClienteDescricao))>
            <cfset VARIABLES.eventosClienteCamposPendentes = VARIABLES.eventosClienteCamposPendentes + 1/>
        </cfif>
        <cfif NOT len(trim(VARIABLES.eventosClienteCategorias))>
            <cfset VARIABLES.eventosClienteCamposPendentes = VARIABLES.eventosClienteCamposPendentes + 1/>
        </cfif>

        <cfif VARIABLES.eventosClienteCamposPendentes GT 0>
            <cfset VARIABLES.eventosClienteIncompletos = VARIABLES.eventosClienteIncompletos + 1/>
            <cfif NOT len(trim(VARIABLES.eventosClientePrimeiroIncompletoId))>
                <cfset VARIABLES.eventosClientePrimeiroIncompletoId = qEventos.id_evento/>
                <cfset VARIABLES.eventosClientePrimeiroIncompletoNome = qEventos.nome_evento/>
            </cfif>
        </cfif>
    </cfloop>

    <details class="rp-events-guide">
        <summary>
            <span>Dados das provas</span>
            <small>
              <cfif VARIABLES.eventosClienteIncompletos GT 0>
                <cfoutput>#LSNumberFormat(VARIABLES.eventosClienteIncompletos)#</cfoutput> com dados incompletos
              <cfelse>
                Dados básicos completos
              </cfif>
            </small>
        </summary>
        <div class="rp-events-guide-body">
            <cfoutput>
            <dl>
                <div><dt>Provas na busca</dt><dd>#LSNumberFormat(VARIABLES.eventosClienteTotal)#</dd></div>
                <div><dt>Com inscrição</dt><dd>#LSNumberFormat(VARIABLES.eventosClienteComInscricao)#</dd></div>
                <div><dt>Com conteúdo</dt><dd>#LSNumberFormat(VARIABLES.eventosClienteComConteudo)#</dd></div>
                <div><dt>Incompletas</dt><dd>#LSNumberFormat(VARIABLES.eventosClienteIncompletos)#</dd></div>
            </dl>
            <cfif len(trim(VARIABLES.eventosClientePrimeiroIncompletoId))>
                <p>Confira o link de inscrição, o endereço, a descrição e as categorias de <strong>#encodeForHTML(VARIABLES.eventosClientePrimeiroIncompletoNome)#</strong>.</p>
            </cfif>
            <div class="rp-events-guide-actions">
                <cfif len(trim(VARIABLES.eventosClientePrimeiroIncompletoId))>
                    <a class="btn btn-outline-warning" href="/eventos/?id_evento=#VARIABLES.eventosClientePrimeiroIncompletoId#">Ver prova</a>
                </cfif>
                <cfif NOT eventDelegationActive()>
                    <a class="btn btn-outline-light" href="/inscricoes/">Inscrições</a>
                </cfif>
                <cfif NOT eventDelegationActive() OR (structKeyExists(REQUEST,"businessDelegationService") AND REQUEST.businessDelegationService.has(REQUEST.businessAccessContext,"ads.campaigns.view"))>
                    <a class="btn btn-outline-light" href="/ads/">Publicidade</a>
                </cfif>
            </div>
            </cfoutput>
        </div>
    </details>
</cfif>
