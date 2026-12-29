<cfprocessingdirective pageencoding="utf-8"/>
<cfinclude template="../../includes/backend/require_admin.cfm"/>
<cfif compareNoCase(getBaseTemplatePath(), getCurrentTemplatePath()) EQ 0>
  <cfheader statuscode="403"/><cfabort/>
</cfif>
<cfif structKeyExists(CGI,"request_method") AND compareNoCase(CGI.request_method,"GET") NEQ 0>
  <cfheader statuscode="405"/><cfheader name="Allow" value="GET"/><cfabort/>
</cfif>
<cfinclude template="../includes/seo_semrush_data.cfm"/>
<cfscript>
VARIABLES.srView = "auditorias";
if (structKeyExists(URL,"secao") AND isSimpleValue(URL.secao) AND listFind("auditorias,oportunidades,palavras,concorrentes",URL.secao)) VARIABLES.srView=URL.secao;
VARIABLES.srTabs=[{id="auditorias",label="Auditorias preservadas"},{id="oportunidades",label="Oportunidades históricas"},{id="palavras",label="Palavras-chave históricas"},{id="concorrentes",label="Concorrentes históricos"}];
VARIABLES.srSearch="";
if(structKeyExists(URL,"busca") AND isSimpleValue(URL.busca)) VARIABLES.srSearch=left(trim(URL.busca),100);
VARIABLES.srSearchSuffix=len(VARIABLES.srSearch) ? "&busca=" & encodeForURL(VARIABLES.srSearch) : "";
VARIABLES.srRows=[];
for(VARIABLES.srKeyword in VARIABLES.seoSemrush.keywords){
  if(!len(VARIABLES.srSearch) OR findNoCase(VARIABLES.srSearch,VARIABLES.srKeyword.keyword) OR findNoCase(VARIABLES.srSearch,VARIABLES.srKeyword.url)) arrayAppend(VARIABLES.srRows,VARIABLES.srKeyword);
}
</cfscript>
<style>
.seo-semrush { min-width:0; }
.seo-semrush .sr-metrics { display:grid; grid-template-columns:repeat(3,minmax(0,1fr)); gap:.75rem; margin:1rem 0; }
.seo-semrush .sr-audit-metrics { grid-template-columns:repeat(2,minmax(0,1fr)); }
.seo-semrush .sr-metric { border:1px solid var(--seo-border); border-radius:8px; padding:1rem; }
.seo-semrush .sr-metric dt { font-size:.8rem; color:var(--mdb-secondary-color); font-weight:400; }
.seo-semrush .sr-metric dd { margin:.3rem 0 0; font-size:1.8rem; font-weight:650; }
.seo-semrush .sr-nav { display:flex; flex-wrap:wrap; gap:.5rem; margin:1.2rem 0; }
.seo-semrush .sr-nav a { border:1px solid var(--seo-border); padding:.5rem .8rem; border-radius:5px; color:inherit; }
.seo-semrush .sr-nav a[aria-current="page"] { color:var(--business-light-link, #ffda86); background:rgba(255,193,7,.1); }
.seo-semrush .sr-table-wrap { overflow-x:auto; max-width:100%; }
.seo-semrush table { width:100%; border-collapse:collapse; font-size:.85rem; }
.seo-semrush th,.seo-semrush td { text-align:left; padding:.8rem .6rem; border-bottom:1px solid var(--seo-border); vertical-align:top; }
.seo-semrush th { color:var(--mdb-secondary-color); font-weight:500; }
.seo-semrush td a { color:var(--business-light-info, #b9d8ff); overflow-wrap:anywhere; }
.seo-semrush .sr-measure { white-space:nowrap; }
.seo-semrush .sr-keyword { min-width:155px; }
.seo-semrush .sr-url { max-width:330px; min-width:180px; }
.seo-semrush .sr-card-grid { display:grid; grid-template-columns:repeat(2,minmax(0,1fr)); gap:.8rem; }
.seo-semrush .sr-card-grid .seo-issue { margin:0; min-width:0; }
.seo-semrush .sr-card-grid h3 { font-size:1rem; line-height:1.5; margin:.6rem 0; }
.seo-semrush .sr-card-grid p { font-size:.85rem; }
.seo-semrush .sr-form { display:flex; flex-wrap:wrap; align-items:end; gap:.5rem; margin:1rem 0; }
.seo-semrush .sr-form label { font-size:.85rem; }
.seo-semrush .sr-form input { max-width:100%; }
@media(max-width:767px){.seo-semrush .sr-metrics,.seo-semrush .sr-card-grid{grid-template-columns:1fr}.seo-semrush .sr-metric dd{font-size:1.5rem}.seo-semrush .sr-metric{padding:.75rem}}
</style>
<section class="seo-semrush" aria-labelledby="sr-title">
<cfoutput><nav class="sr-nav" aria-label="Dados Semrush"><cfloop array="#VARIABLES.srTabs#" index="srArchiveNav"><a href="/portal/seo/?aba=semrush&amp;site=#encodeForHtmlAttribute(VARIABLES.seoQueueSiteFilter)#&amp;secao=#srArchiveNav.id#"<cfif VARIABLES.srView EQ srArchiveNav.id> aria-current="page"</cfif>>#srArchiveNav.label#</a></cfloop></nav></cfoutput>
<cfif VARIABLES.srView EQ "auditorias">
  <cfinclude template="seo_semrush_archive.cfm"/>
<cfelse>
<p class="seo-note">Esta seção preserva as coletas históricas. As auditorias de 20 mil páginas estão em <a href="/portal/seo/?aba=semrush&amp;secao=auditorias">Auditorias preservadas</a>.</p>
<cfif VARIABLES.seoQueueSiteFilter EQ "openresults">
  <h2 class="h5" id="sr-title">Semrush · Open Results</h2>
  <p>Nenhuma coleta do Open Results foi importada nesta etapa.</p>
  <a href="/portal/seo/?aba=semrush&amp;site=roadrunners">Ver dados do Road Runners</a>
<cfelse>
<cfoutput>
  <div class="seo-section-head">
    <h2 class="h5 mb-0" id="sr-title">Semrush · Road Runners</h2>
    <a class="small" href="https://www.semrush.com/analytics/organic/positions/?q=roadrunners.run&amp;db=br" target="_blank" rel="noopener noreferrer">Abrir no Semrush ↗</a>
  </div>
  <p class="seo-note">Brasil · desktop · coleta de #encodeForHtml(VARIABLES.seoSemrush.collectedLabel)#. As posições têm datas próprias. Dados do Semrush; não são cliques do Search Console.</p>
  <dl class="sr-metrics">
    <div class="sr-metric"><dt>Palavras-chave na base Semrush</dt><dd>#LSNumberFormat(VARIABLES.seoSemrush.overview.keywords,"9,999")#</dd></div>
    <div class="sr-metric"><dt>Palavras-chave nas posições 1–10</dt><dd>#VARIABLES.seoSemrush.overview.top10#</dd></div>
    <div class="sr-metric"><dt>Tráfego orgânico mensal estimado</dt><dd>#LSNumberFormat(VARIABLES.seoSemrush.overview.trafficEstimate,"9,999")#</dd></div>
  </dl>
  <div class="seo-search-health seo-status-warning" data-semrush-audit="#encodeForHtmlAttribute(VARIABLES.seoSemrush.audit.status)#">
    <cfif VARIABLES.seoSemrush.audit.status EQ "running">
      <h3 class="h6">! Nova auditoria em andamento na última consulta</h3>
      <p class="small mb-1"><cfif structKeyExists(VARIABLES.seoSemrush.audit,"crawled")>#VARIABLES.seoSemrush.audit.crawled# páginas rastreadas<cfelse>Progresso indisponível</cfif><cfif structKeyExists(VARIABLES.seoSemrush.audit,"limit")> · limite de #VARIABLES.seoSemrush.audit.limit# páginas</cfif>. Contadores da auditoria anterior não representam esta execução.</p>
    <cfelseif VARIABLES.seoSemrush.audit.status EQ "complete">
      <h3 class="h6">Última auditoria concluída · resultados da amostra</h3>
      <p class="small mb-1"><cfif structKeyExists(VARIABLES.seoSemrush.audit,"crawled")>#LSNumberFormat(VARIABLES.seoSemrush.audit.crawled,"9,999")# páginas rastreadas.</cfif> <cfif structKeyExists(VARIABLES.seoSemrush.audit,"errors")>#LSNumberFormat(VARIABLES.seoSemrush.audit.errors,"9,999")# ocorrências de erro.</cfif> <cfif structKeyExists(VARIABLES.seoSemrush.audit,"warnings")>#LSNumberFormat(VARIABLES.seoSemrush.audit.warnings,"9,999")# avisos.</cfif> <cfif structKeyExists(VARIABLES.seoSemrush.audit,"notices")>#LSNumberFormat(VARIABLES.seoSemrush.audit.notices,"9,999")# observações.</cfif> Uma mesma página pode gerar várias ocorrências; os totais não são páginas únicas. Os achados precisam de revisão por URL.</p>
    <cfelse>
      <h3 class="h6">! Auditoria atual ainda não confirmada</h3>
      <p class="small mb-1">O resultado disponível não confirma uma auditoria recente concluída.</p>
    </cfif>
    <cfif VARIABLES.seoSemrush.audit.status EQ "complete" AND structKeyExists(VARIABLES.seoSemrush.audit,"siteHealth") AND structKeyExists(VARIABLES.seoSemrush.audit,"aiHealth")>
      <dl class="sr-metrics sr-audit-metrics">
        <div class="sr-metric"><dt>Site Health Semrush · amostra técnica</dt><dd>#VARIABLES.seoSemrush.audit.siteHealth#%</dd></div>
        <div class="sr-metric"><dt>Estado de pesquisa IA · Semrush</dt><dd>#VARIABLES.seoSemrush.audit.aiHealth#%</dd></div>
      </dl>
      <p class="seo-note">Limite de #LSNumberFormat(VARIABLES.seoSemrush.audit.limit,"9,999")# páginas atingido · rastreador móvel · sem renderização JavaScript. Comparativo disponível com a rodada anterior de 5.000 páginas. As auditorias de 500 páginas ficam no histórico, por terem outro limite e outras configurações observadas. As notas não comprovam indexação no Google, audiência nem uso por assistentes de IA.</p>
    </cfif>
    <p class="seo-note mb-0">Estado consultado em #encodeForHtml(VARIABLES.seoSemrush.audit.checkedLabel)#. Última conclusão informada: #encodeForHtml(VARIABLES.seoSemrush.audit.lastFinishedLabel)#. Este registro não atualiza ao recarregar a página.</p>
  </div>
  <p class="seo-note"><strong>Duplicidades corrigidas em 22/10:</strong> a URL repetida da Corrida das Cores da Amazônia passou a redirecionar ao cadastro original nos três idiomas, mantendo a data de 28/03/2027 e os vínculos. Quatro provas distintas passaram a preservar o nome completo nos títulos. Descrições de eventos com aspas e a descrição do cadastro Business também foram corrigidas.</p>
  <p class="seo-note">A coleta de 29/10 às 09:32 registrou Site Health de 73% e pesquisa IA de 84%, em 5.000 páginas, com rastreador móvel e JavaScript desativado. Em relação a 24/10 às 23:40, a saúde passou de 79% para 73% e os erros de 20 para 64. Há 34 descrições duplicadas, 18 links internos quebrados, quatro títulos duplicados, quatro páginas com conteúdo duplicado, duas respostas 4xx, um conflito de hreflang e uma página lenta. A meta de Site Health acima de 80% permanece aberta.</p>
  <p class="seo-note"><strong>Correções posteriores, publicadas em 30/10:</strong> descrições distintas nas continuações dos calendários estaduais e consolidação dos pares ADC ZF Clube e Outubro Rosa de Chupinguaia, confirmados nas fontes oficiais. As 34 URLs apontadas foram conferidas: 30 descrições regionais distintas e dois cadastros duplicados com 301. Não houve alteração das datas gerais ou dos percursos. Estas entregas ainda precisam de novo rastreamento; os números acima permanecem os da coleta de 29/10.</p>
  <cfif structKeyExists(VARIABLES.seoSemrush.audit,"comparison")>
  <details class="seo-method"><summary>Comparar as duas auditorias de 5.000 páginas</summary><div class="seo-method-body">
    <p class="seo-note">#encodeForHtml(VARIABLES.seoSemrush.audit.comparison.previousLabel)# → #encodeForHtml(VARIABLES.seoSemrush.audit.comparison.currentLabel)#. #encodeForHtml(VARIABLES.seoSemrush.audit.comparison.note)#</p>
    <div class="sr-table-wrap" tabindex="0" role="region" aria-label="Comparação das auditorias Semrush"><table>
      <caption class="visually-hidden">Comparação dos dois rastreamentos indicados, com limite de 5.000 páginas.</caption>
      <thead><tr><th scope="col">Métrica ou grupo</th><th scope="col">Anterior</th><th scope="col">Atual</th><th scope="col">Variação</th><th scope="col">Corrigidos</th><th scope="col">Novos</th></tr></thead><tbody>
      <cfloop array="#VARIABLES.seoSemrush.audit.comparison.rows#" index="srCompare"><tr>
        <th scope="row">#encodeForHtml(srCompare.label)#</th><td>#LSNumberFormat(srCompare.previous,"9,999")#</td><td>#LSNumberFormat(srCompare.current,"9,999")#</td>
        <td><span class="seo-label seo-status-#encodeForHtmlAttribute(srCompare.tone)# seo-status-badge">#encodeForHtml(srCompare.deltaLabel)#</span></td>
        <td><cfif srCompare.fixedLabel EQ "—">—<cfelse>#LSNumberFormat(val(srCompare.fixedLabel),"9,999")#</cfif></td><td><cfif srCompare.newLabel EQ "—">—<cfelse>#LSNumberFormat(val(srCompare.newLabel),"9,999")#</cfif></td>
      </tr></cfloop>
      </tbody></table></div>
    <p class="seo-note">As variações comparam ocorrências das duas coletas. O conjunto efetivo de URLs pode mudar mesmo com o mesmo limite. Quando o comparativo do fornecedor não foi importado, corrigidos e novos permanecem sem medição; a diferença entre totais não substitui essas classificações.</p>
  </div></details>
  </cfif>
  <cfif structKeyExists(VARIABLES.seoSemrush.audit,"errorsByType") AND structKeyExists(VARIABLES.seoSemrush.audit,"warningsByType")>
  <details class="seo-method"><summary>Grupos de erros e principais avisos desta auditoria</summary><div class="seo-method-body">
    <div class="sr-table-wrap" tabindex="0" role="region" aria-label="Grupos da auditoria Semrush"><table>
      <caption class="visually-hidden">Erros e principais avisos da auditoria Semrush de 5.000 páginas.</caption>
      <thead><tr><th scope="col">Tipo</th><th scope="col">Grupo</th><th scope="col">Ocorrências</th></tr></thead><tbody>
      <cfloop array="#VARIABLES.seoSemrush.audit.errorsByType#" index="srAuditIssue"><tr><td><cfif srAuditIssue.count EQ 0><span class="seo-label seo-status-pass seo-status-badge">✓ Zero na amostra</span><cfelse>Erro</cfif></td><td>#encodeForHtml(srAuditIssue.label)#</td><td>#LSNumberFormat(srAuditIssue.count,"9,999")#</td></tr></cfloop>
      <cfloop array="#VARIABLES.seoSemrush.audit.warningsByType#" index="srAuditIssue"><tr><td>Aviso</td><td>#encodeForHtml(srAuditIssue.label)#</td><td>#LSNumberFormat(srAuditIssue.count,"9,999")#</td></tr></cfloop>
      </tbody></table></div>
    <p class="seo-note">Campanha #VARIABLES.seoSemrush.audit.projectId# · auditoria de #encodeForHtml(VARIABLES.seoSemrush.audit.lastFinishedLabel)#. Contadores, comparativo, notas e configurações lidos na interface autenticada do Semrush no Chrome. Horário de conclusão informado com precisão de minuto. <a href="#encodeForHtmlAttribute(VARIABLES.seoSemrush.audit.sourceUrl)#" target="_blank" rel="noopener noreferrer">Abrir esta campanha ↗</a>. Saúde técnica e prontidão para IA são métricas próprias do fornecedor.</p>
  </div></details>
  </cfif>
  <details class="seo-method"><summary>Histórico e correções publicadas antes desta auditoria</summary><div class="seo-method-body">
  <p class="seo-note"><strong>Reauditoria concluída em 08/10 às 20:20:</strong> 5.000 páginas, Site Health 75% e prontidão para IA 78%. Advertências passaram de 45.495 para 35.227; avisos de minificação caíram de 11.995 para 2.088. Os erros passaram de 27 para 39: 17 links quebrados, oito títulos duplicados, seis descrições duplicadas, quatro respostas 4xx e quatro páginas lentas. Estes são resultados históricos de 08/10.</p>
  <p class="seo-note"><strong>Correções publicadas depois dessa coleta:</strong> cinco recursos adicionais ficaram 24,0% menores em <a href="/portal/seo/?aba=fila&amp;site=roadrunners##RR-37">RR-37</a>; quatro títulos de edições e a codificação dos links de eventos foram corrigidos em <a href="/portal/seo/?aba=fila&amp;site=roadrunners##RR-38">RR-38</a>. Os destinos foram conferidos com HTTP 200 nos três idiomas. Essas entregas foram posteriores à coleta de 08/10 e não alteraram retroativamente os 39 erros medidos naquela rodada.</p>
  <p class="seo-note"><strong>Escopo daquela coleta:</strong> quatro títulos e seis descrições pertenciam à <a href="https://store.roadrunners.run/roadrunnersstore/products" target="_blank" rel="noopener noreferrer">loja externa</a>, detalhada em <a href="/portal/seo/?aba=fila&amp;site=roadrunners##RR-36">RR-36</a>. Proteção de e-mail e login foram preservados. As quatro páginas lentas daquela coleta precisavam de acompanhamento; uma resposta rápida pontual não encerra esse achado. As 47 páginas de maratonas receberam H1 em <a href="/portal/seo/?aba=fila&amp;site=roadrunners##RR-35">RR-35</a> durante o rastreamento, que pode ter lido parte da versão anterior.</p>

  <p class="seo-note"><strong>Correções após a auditoria de 05/10:</strong> links de eventos com caracteres especiais, três variantes de maiúsculas, links de cinco assessorias, canonical/alternates e títulos das etapas com o mesmo nome em datas diferentes. Conferências públicas e limites em <a href="/portal/seo/?aba=fila&amp;site=roadrunners##RR-28">RR-28</a>. Aquela rodada tinha 126 ocorrências de erro. O comparativo acima usa as datas indicadas; este trecho mantém o histórico de outubro.</p>
  <p class="seo-note"><strong>Revisão por URL em 05/10:</strong> duas rotas do circuito FCA representam o mesmo cadastro e foram consolidadas; rankings Supra 2024 e 2025 receberam títulos e descrições específicos. Entrega e controles em <a href="/portal/seo/?aba=fila&amp;site=roadrunners##RR-29">RR-29</a>. As duas corridas Farmelhor têm cidades e datas diferentes e foram preservadas. O sitemap histórico e a página lenta responderam HTTP 200 nesta checagem; isso não confirma indexação. Continuação em 06/10: rechecagem dos 62 endereços de títulos apontados pela auditoria: nove páginas ainda repetiam títulos porque o corte do nome retirava a cidade. Etapas Correr é Massa e Track&amp;Field receberam local/data nos títulos, com controles em <a href="/portal/seo/?aba=fila&amp;site=roadrunners##RR-30">RR-30</a>. A verificação direta após esse lote não encontrou títulos repetidos nessa amostra. O comparativo do fornecedor marcou os 62 casos anteriores de título duplicado como corrigidos. Indexação e ranking no Google têm acompanhamento próprio.</p>
  <p class="seo-note"><strong>Revisão seguinte em 06/10:</strong> cinco endereços antigos de assessoria em <code>/assessoria/</code> foram recuperados com 301 para destinos 200 em <code>/timer/</code>. Controles e limites em <a href="/portal/seo/?aba=fila&amp;site=roadrunners##RR-31">RR-31</a>. Eventos de datas/cidades diferentes foram preservados. O sitemap histórico e os idiomas de Costa Esmeralda responderam normalmente nesta checagem. URLs incompletas, proteção de e-mail e o 403 do atleta continuam com análise própria; estes limites foram preservados na reauditoria.</p>

    <p class="seo-note">Comparação das auditorias de 04/10/2026, 14:39 e 15:40: Site Health Semrush de 68 para 76; erros de 114 para 9. Ambas rastrearam 500 páginas, com os mesmos limites e configurações observáveis. Hreflang passou de 42 para 0, descrições duplicadas de 27 para 0, problemas de sitemap de 4 para 0 e imagens quebradas de 1 para 0. Evidências: <a href="/portal/seo/?aba=fila&amp;site=roadrunners##RR-17">RR-17</a>, <a href="/portal/seo/?aba=fila&amp;site=roadrunners##RR-18">RR-18</a> e <a href="/portal/seo/?aba=fila&amp;site=roadrunners##RR-19">RR-19</a>. Estes são resultados históricos de outra amostra.</p>
    <p class="seo-note">Entregas posteriores: ranking RR-21, metadados dos circuitos RR-22, recursos compactados RR-23, reconciliação ABAVSE RR-25, diretório experimental llms.txt RR-26, ALT e H1 RR-27. Fontes e medições continuam na fila. Disponibilidade permanece em RR-24; revisões factuais com fonte permanecem em SH-02.</p>
  </div></details>
  <cfif VARIABLES.srView EQ "oportunidades">
    <h3 class="h6">Primeiras oportunidades de melhoria</h3>
    <p class="seo-note">Seleção revisada da amostra. Prioridade considera intenção da busca e página de destino; volume alto sozinho não define valor comercial. SR-03 recebeu a melhoria de intenção dos circuitos em RR-22. Calendários SP/ES/SC têm filtro de cidades e páginas locais publicadas; Aracaju recebeu resumo factual PT/EN/ES. Traduções de LIVE Porto Alegre e SP City conferidas sem reescrever fatos históricos. Efeitos em posições, aquisição e receita ainda não medidos; estes números são os da coleta.</p>
    <div class="sr-card-grid">
      <cfloop array="#VARIABLES.seoSemrush.opportunities#" index="srItem">
        <article class="seo-issue" id="#encodeForHtmlAttribute(srItem.id)#">
          <div class="seo-meta"><span class="seo-label seo-priority-p2">#encodeForHtml(srItem.id)#</span><span class="seo-label seo-status-warning seo-status-badge">! #encodeForHtml(srItem.status)#</span></div>
          <h3>#encodeForHtml(srItem.title)#</h3>
          <p><strong>#encodeForHtml(srItem.keyword)#</strong> · posição #srItem.position# · #LSNumberFormat(srItem.volume,"9,999")# buscas/mês estimadas</p>
          <p>#encodeForHtml(srItem.action)#</p>
          <p class="seo-note">Posição observada em #encodeForHtml(srItem.observedLabel)#</p>
          <ul class="seo-urls"><li><a href="#encodeForHtmlAttribute(srItem.url)#" target="_blank" rel="noopener noreferrer">#encodeForHtml(srItem.url)# ↗</a></li></ul>
        </article>
      </cfloop>
    </div>
  <cfelseif VARIABLES.srView EQ "palavras">
    <form class="sr-form" action="/portal/seo/" method="get">
      <input type="hidden" name="aba" value="semrush"/><input type="hidden" name="secao" value="palavras"/>
      <input type="hidden" name="site" value="#encodeForHtmlAttribute(VARIABLES.seoQueueSiteFilter)#"/>
      <input type="hidden" name="prioridade" value="#encodeForHtmlAttribute(VARIABLES.seoQueuePriorityFilter)#"/>
      <input type="hidden" name="verificacao" value="#encodeForHtmlAttribute(VARIABLES.seoScoreFilter)#"/>
      <div><label for="sr-search" class="form-label">Buscar palavra-chave ou URL</label><input class="form-control" id="sr-search" name="busca" maxlength="100" value="#encodeForHtmlAttribute(VARIABLES.srSearch)#"/></div>
      <button class="btn btn-warning" type="submit">Buscar</button>
      <a class="btn btn-link text-reset" href="/portal/seo/?aba=semrush&amp;secao=palavras#encodeForHtmlAttribute(VARIABLES.seoTabFilters)#">Limpar busca</a>
    </form>
    <p class="seo-note" role="status">#arrayLen(VARIABLES.srRows)# de #arrayLen(VARIABLES.seoSemrush.keywords)# pares palavra-chave/URL da amostra. #VARIABLES.seoSemrush.uniqueKeywords# termos distintos após remover sobreposição de duas consultas de 30 linhas. Não é a lista completa das #VARIABLES.seoSemrush.overview.keywords# palavras-chave.</p>
    <cfif NOT arrayLen(VARIABLES.srRows)><p>Nenhum resultado nesta amostra para a busca informada.</p><cfelse>
    <div class="sr-table-wrap" tabindex="0" role="region" aria-label="Tabela de palavras-chave"><table>
      <caption class="visually-hidden">Amostra Semrush Brasil desktop, ordenada por volume estimado de buscas.</caption>
      <thead><tr><th scope="col">Palavra-chave</th><th scope="col">Posição</th><th scope="col">Buscas/mês estimadas</th><th scope="col">Dificuldade /100</th><th scope="col">URL</th><th scope="col">Observação</th></tr></thead><tbody>
      <cfloop array="#VARIABLES.srRows#" index="srRow"><tr>
        <td class="sr-keyword">#encodeForHtml(srRow.keyword)#</td><td>#srRow.position#</td><td class="sr-measure">#LSNumberFormat(srRow.volume,"9,999")#</td><td>#srRow.difficulty#</td>
        <td class="sr-url"><a href="#encodeForHtmlAttribute(srRow.url)#" target="_blank" rel="noopener noreferrer">#encodeForHtml(replace(srRow.url,"https://roadrunners.run",""))#</a></td><td class="sr-measure">#encodeForHtml(srRow.observedLabel)#</td>
      </tr></cfloop></tbody></table></div></cfif>
  <cfelse>
    <h3 class="h6">Domínios com palavras-chave em comum</h3>
    <p class="seo-note">Os dez domínios retornados pelo Semrush não são necessariamente concorrentes comerciais. Semelhanças com o nome da marca podem trazer resultados pouco relevantes. Tráfego estimado de cada domínio inteiro.</p>
    <div class="sr-table-wrap" tabindex="0" role="region" aria-label="Tabela de concorrentes"><table>
      <caption class="visually-hidden">Domínios retornados na pesquisa de concorrentes orgânicos, Brasil desktop.</caption>
      <thead><tr><th scope="col">Domínio</th><th scope="col">Termos em comum</th><th scope="col">Palavras-chave</th><th scope="col">Tráfego mensal estimado</th></tr></thead><tbody>
      <cfloop array="#VARIABLES.seoSemrush.competitors#" index="srCompetitor"><tr><td>#encodeForHtml(srCompetitor.domain)#</td><td>#srCompetitor.common#</td><td>#LSNumberFormat(srCompetitor.keywords,"9,999")#</td><td>#LSNumberFormat(srCompetitor.trafficEstimate,"9,999")#</td></tr></cfloop>
      </tbody></table></div>
  </cfif>
  <details class="seo-method"><summary>Fonte, limites e acompanhamento</summary><div class="seo-method-body">
    <p>Fonte: Semrush MCP, consultas de domínio, palavras-chave e concorrentes na base Brasil desktop. Tráfego e volume são estimativas do fornecedor. Posições são observações datadas; coleta recente não significa que todas as palavras foram medidas hoje.</p>
    <p>Campanha diária: <cfif VARIABLES.seoSemrush.tracking EQ "not_configured">nenhum alvo retornado na consulta inicial. Configurar palavras-chave, Brasil e dispositivo no Position Tracking.<cfelseif VARIABLES.seoSemrush.tracking EQ "configured">alvos encontrados; resultados ainda não importados.<cfelse>configuração não confirmada.</cfif></p>
    <p>Palavras-chave e tráfego estimado mantêm a coleta original de 04/10; não foram atualizados pela auditoria técnica mais recente. O histórico técnico e as evidências do Search Console continuam nas outras abas. A auditoria Semrush tem limite próprio e não comprova indexação de todas as páginas.</p>
    <p>Atualização por importação de uma nova coleta validada e publicação do painel. Abrir esta tela não consulta o fornecedor nem consome unidades.</p>
  </div></details>
</cfoutput>
</cfif>
</cfif>
</section>
