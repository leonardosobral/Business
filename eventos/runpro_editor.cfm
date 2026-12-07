<cfprocessingdirective pageencoding="utf-8"/>
<cfif NOT structKeyExists(VARIABLES,"eventosShowOnboarding") OR NOT structKeyExists(VARIABLES,"qEvento")>
    <cfheader statuscode="403"/><cfabort/>
</cfif>
<cfset rpEventsAdmin = VARIABLES.adminIsAdmin/>
<cfset rpEditorNew = val(URL.id_evento) EQ 0/>
<cfset rpEditorReturn = "/eventos/?periodo=" & urlEncodedFormat(URL.periodo)/>
<cfloop list="preset,busca,regiao,estado,cidade,id_agrega_evento,agregador_tag,mostrar" index="rpKey">
    <cfif len(trim(URL[rpKey]))><cfset rpEditorReturn &= "&" & rpKey & "=" & urlEncodedFormat(URL[rpKey])/></cfif>
</cfloop>
<cfset rpEditorName = trim(VARIABLES.businessActiveAccountName ?: "")/>
<cfset rpEditorReadOnly = structKeyExists(REQUEST,"businessAccessContext") AND REQUEST.businessAccessContext.accessMode EQ "DELEGATED" AND NOT arrayFind(REQUEST.businessAccessContext.capabilities,"events.manage")/>
<cfset rpEditorFeedback = len(trim(VARIABLES.eventoSolicitacaoNoticeMessage)) OR len(trim(VARIABLES.eventoSolicitacaoErrorMessage))/>
<cfset rpEditorPending = VARIABLES.eventoSolicitacaoCanReview ? qEventoSolicitacoesPendentes.recordcount : VARIABLES.eventoMinhasSolicitacoesPendentes/>
<cfset VARIABLES.eventosRequestPanelCollapsed = false/>
<cfset rpEditorRow = 0/>
<cfif NOT rpEditorNew>
    <!--- Keep the switcher and its indicators scoped to the filtered result. --->
    <cfset VARIABLES.rpTotals = {insc=0, address=0, content=0, results=0, distances=0}/>
    <cfloop index="rpRow" from="1" to="#qEventos.recordcount#">
        <cfif qEventos.id_evento[rpRow] EQ URL.id_evento><cfset rpEditorRow = rpRow/></cfif>
        <cfif len(trim(qEventos.url_inscricao[rpRow]))><cfset VARIABLES.rpTotals.insc++/></cfif>
        <cfif len(trim(qEventos.endereco[rpRow]))><cfset VARIABLES.rpTotals.address++/></cfif>
        <cfif len(trim(qEventos.descricao[rpRow]))><cfset VARIABLES.rpTotals.content++/></cfif>
        <cfif len(trim(qEventos.categorias[rpRow]))><cfset VARIABLES.rpTotals.distances++/></cfif>
        <cfif URL.preset NEQ "futuros" AND val(qEventos.total[rpRow]) GT 0><cfset VARIABLES.rpTotals.results++/></cfif>
    </cfloop>
</cfif>
<link rel="stylesheet" href="/assets/css/runpro-stripes.css?v=20261206-1"/>
<link rel="stylesheet" href="/eventos/assets/runpro-events.css?v=20261206-1"/>
<link rel="stylesheet" href="/eventos/assets/runpro-events-list.css?v=20261206-1"/>
<link rel="stylesheet" href="/eventos/assets/runpro-events-panels.css?v=20261206-1"/>
<link rel="stylesheet" href="/eventos/assets/runpro-editor.css?v=20261206-1"/>

<section class="rp-events rp-editor" aria-labelledby="rp-editor-title">
    <cfoutput>
    <header class="rp-events-hero runpro-stripes">
        <div>
            <p class="rp-events-context"><cfif len(rpEditorName)>#encodeForHTML(rpEditorName)# · </cfif>Eventos<cfif qEvento.recordcount> · ID #val(URL.id_evento)#</cfif></p>
            <h1 id="rp-editor-title"><cfif qEvento.recordcount>#encodeForHTML(qEvento.nome_evento)#<cfelseif rpEditorNew>Novo evento<cfelse>Evento não encontrado</cfif></h1>
            <cfif rpEditorReadOnly><p class="mb-0 mt-2">O cadastro da prova está disponível para consulta.</p></cfif>
        </div>
        <a href="#encodeForHTMLAttribute(rpEditorReturn)#" class="rp-editor-back"><span aria-hidden="true">←</span> Voltar à lista</a>
    </header>
    <cfif rpEditorRow GT 0 AND qEventos.recordcount GT 1>
        <nav aria-label="Percorrer eventos da consulta" class="rp-editor-neighbors">
            <cfif rpEditorRow GT 1><a href="#encodeForHTMLAttribute(rpEditorReturn)#&amp;id_evento=#val(qEventos.id_evento[rpEditorRow-1])#" rel="prev"><span aria-hidden="true">← </span>Anterior</a></cfif>
            <span>#LSNumberFormat(rpEditorRow)# de #LSNumberFormat(qEventos.recordcount)#</span>
            <cfif rpEditorRow LT qEventos.recordcount><a href="#encodeForHTMLAttribute(rpEditorReturn)#&amp;id_evento=#val(qEventos.id_evento[rpEditorRow+1])#" rel="next">Próximo<span aria-hidden="true"> →</span></a></cfif>
        </nav>
    </cfif>
    </cfoutput>
    <details class="rp-editor-tool">
        <summary>Buscar outro evento</summary>
        <cfif rpEventsAdmin AND NOT rpEditorNew>
            <a class="rp-editor-new" href="<cfoutput>#encodeForHTMLAttribute(rpEditorReturn)#</cfoutput>&amp;id_evento=0">Novo evento</a>
        </cfif>
        <cfinclude template="runpro_filters.cfm"/>
        <cfif NOT rpEditorNew><cfinclude template="runpro_list.cfm"/></cfif>
    </details>
    <cfif rpEditorFeedback OR (VARIABLES.eventoSolicitacaoCanRequest AND VARIABLES.eventoSolicitacaoTablesReady)
        OR (VARIABLES.eventoSolicitacaoCanReview AND (rpEditorPending OR NOT VARIABLES.eventoSolicitacaoTablesReady))>
        <details class="rp-editor-tool" <cfif rpEditorFeedback OR len(trim(VARIABLES.eventoSolicitacaoReferencia))>open</cfif>>
            <summary>Solicitações de vínculo<cfif rpEditorPending> · <cfoutput>#LSNumberFormat(rpEditorPending)#</cfoutput> em análise</cfif></summary>
            <cfinclude template="solicitacoes_eventos.cfm"/>
        </details>
    </cfif>
    <cfif rpEditorNew OR qEvento.recordcount>
        <cfinclude template="form_edicao.cfm"/>
    </cfif>
</section>
<script src="/eventos/assets/runpro-editor.js?v=20261206-1" defer></script>
