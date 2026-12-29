<cfprocessingdirective pageencoding="utf-8" />
<cfif !structKeyExists(variables,"agregaReviewTab")><cfheader statuscode="404" /><cfabort /></cfif>
<cffunction name="agregaReviewPanel" output="false" returntype="string">
    <cfargument name="event" type="struct" required="true" />
    <cfargument name="metrics" type="struct" required="true" />
    <cfset var e=arguments.event />
    <cfset var m=agregaReviewMetric(arguments.metrics,e.id) />
    <cfset var panel="" />
    <cfsavecontent variable="panel"><cfoutput>
        <section class="ar-edition">
            <div class="d-flex justify-content-between gap-2 small">
                <strong class="text-warning"><cfif isDate(e.day)>#dateFormat(e.day,"dd/mm/yyyy")#<cfelse>Sem data</cfif></strong>
                <span class="text-muted">ID #e.id#<cfif val(e.aggregateId)> · Agregador ###e.aggregateId#<cfelse> · Sem agregador</cfif></span>
            </div>
            <div class="fw-bold mt-1">
                <cfif len(trim(e.tag))><a class="text-reset" href="https://roadrunners.run/evento/#urlEncodedFormat(e.tag)#/" target="_blank" rel="noopener noreferrer">#encodeForHTML(e.name)# ↗</a><cfelse>#encodeForHTML(e.name)#</cfif>
            </div>
            <div class="small text-muted">#encodeForHTML(e.city)#/#encodeForHTML(e.uf)# · #encodeForHTML(e.kind)#</div>
            <cfif m.total GT 0>
                <div class="mt-2"><strong>#lsNumberFormat(m.total,",0","pt_BR")#</strong> chegadas · #lsNumberFormat(m.female,",0","pt_BR")# femininas (#lsNumberFormat(100*m.female/m.total,"0.0","pt_BR")#%)</div>
                <div class="small mt-1"><cfif structCount(m.distances)>#encodeForHTML(agregaReviewKm(m))#<cfelse>Sem quilometragem informada</cfif></div>
            <cfelse>
                <div class="mt-2 text-muted"><cfif isDate(e.day) AND dateCompare(e.day,now(),"d") GT 0>Prova futura<cfelse>Sem chegadas elegíveis registradas</cfif></div>
            </cfif>
            <cfif structCount(m.courses)><div class="small text-muted mt-1">Cadastro · #encodeForHTML(agregaReviewCourses(m))#</div></cfif>
            <cfif structKeyExists(variables.agregaDayHints,e.id)>
                <cfloop array="#variables.agregaDayHints[e.id]#" index="local.hint">
                    <div class="ar-notice small">Outra ficha no mesmo dia e município ·
                        <cfif len(local.hint.tag)><a href="https://roadrunners.run/evento/#urlEncodedFormat(local.hint.tag)#/" target="_blank" rel="noopener noreferrer" class="text-warning">ID #local.hint.id# ↗</a><cfelse>ID #local.hint.id#</cfif>
                        · #encodeForHTML(local.hint.name)# · <cfif local.hint.total>#local.hint.total# chegadas<cfelse>sem chegadas elegíveis</cfif>
                        <cfif local.hint.link> · Agregador ###local.hint.link#</cfif>
                    </div>
                </cfloop>
            </cfif>
        </section>
    </cfoutput></cfsavecontent>
    <cfreturn panel />
</cffunction>
<style>
  .agrega-review-page .ar-pair {display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:1rem}
  .agrega-review-page .ar-edition {border:1px solid var(--business-light-line, rgba(255,255,255,.13));border-radius:.5rem;padding:.85rem 1rem;overflow-wrap:anywhere;font-variant-numeric:tabular-nums}
  .agrega-review-page .ar-menu {display:flex;flex-wrap:wrap;gap:1.6rem;border-bottom:1px solid var(--business-light-strong, rgba(255,255,255,.16))}
  .agrega-review-page .ar-menu a {padding:.7rem 0;border-bottom:3px solid transparent;color:inherit}
  .agrega-review-page .ar-menu a[aria-current],.agrega-review-page .ar-menu a:hover {color:var(--business-light-link, var(--rh-yellow,#f4b120));border-color:currentColor}
  .agrega-review-page .ar-notice {border-left:3px solid var(--rh-yellow,#f4b120);padding:.25rem .8rem;margin:.8rem 0}
  .agrega-review-page .ar-search {flex:2 0 18rem}
  .agrega-review-page .ar-meta {flex:1 0 9rem}
  .agrega-review-page details summary {cursor:pointer}
  @media(max-width:720px){.agrega-review-page .ar-pair{grid-template-columns:1fr}}
</style>
<nav class="ar-menu mb-4" aria-label="Revisão de edições">
    <a href="./" <cfif agregaReviewTab EQ "fila">aria-current="page"</cfif>>Sugestões</a>
    <a href="./?aba=auditoria" <cfif agregaReviewTab EQ "auditoria">aria-current="page"</cfif>>Auditar vínculos</a>
    <a href="./?aba=pistas" <cfif agregaReviewTab EQ "pistas">aria-current="page"</cfif>>Edições a localizar</a>
</nav>
<cfif agregaReviewTab NEQ "fila">
    <cfset arAudit=agregaReviewTab EQ "auditoria" />
    <cfset arLevels={alta="Prioridade alta",atencao="Atenção",dados="Conferir dados",regular="Sem alertas"} />
    <cfset arData=agregaAnalysis />
    <cfif arAudit>
        <h2 class="h5">Vínculos existentes de 2024 a 2027</h2>
        <p class="small text-muted">Cada linha compara duas fichas ativas do mesmo agregador. Um agregador pode aparecer em várias linhas. Confira primeiro os alertas de 2025 e 2026. A auditoria é somente leitura.</p>
    <cfelse>
        <h2 class="h5">Anos sugeridos pela numeração</h2>
        <p class="small text-muted">Se a prova fosse anual, em que ano poderia ter ocorrido uma edição anterior? Estas pistas de 2024 a 2027 não têm par identificado pela busca ou pelo agregador naquele ano. Pode ter havido uma pausa, mudança de nome ou uma edição fora do cadastro.</p>
    </cfif>
    <form method="get" class="d-flex flex-wrap gap-3 align-items-end mb-3">
        <input type="hidden" name="aba" value="<cfoutput>#agregaReviewTab#</cfoutput>" />
        <label class="ar-search">Evento, cidade ou ID do evento ou agregador
            <input class="form-control mt-1" name="busca" value="<cfoutput>#encodeForHTMLAttribute(agregaReviewSearch)#</cfoutput>" />
        </label>
        <label class="ar-meta">Anos
            <select class="form-select mt-1" name="recorte">
                <option value="">Todos os anos</option>
                <cfloop list="#agregaReviewPeriods#" index="arPeriod">
                    <cfoutput><option value="#arPeriod#" <cfif arPeriod EQ agregaReviewPeriod>selected</cfif>>#replace(arPeriod,"-"," e ")#</option></cfoutput>
                </cfloop>
            </select>
        </label>
        <cfif arAudit>
            <label class="ar-meta">Prioridade
                <select name="nivel" class="form-select mt-1">
                    <option value="">Todas</option>
                    <cfloop list="alta,atencao,dados,regular" index="arLevel">
                        <cfoutput><option value="#arLevel#" <cfif arLevel EQ agregaReviewLevel>selected</cfif>>#arLevels[arLevel]# (#arData.counts[arLevel]#)</option></cfoutput>
                    </cfloop>
                </select>
            </label>
        </cfif>
        <button type="submit" class="btn btn-warning">Filtrar</button>
    </form>
    <cfoutput>
        <div class="d-flex flex-wrap gap-3 align-items-center mb-3">
            <strong>#arData.total# <cfif arAudit>pares em #arData.groups# agregadores<cfelse>pistas</cfif></strong>
            <cfif arAudit>
                <a class="text-warning" href="./?aba=auditoria&amp;recorte=2025-2026&amp;nivel=alta">Alta prioridade em 2025 e 2026</a>
            </cfif>
            <a class="text-reset" href="./?aba=#agregaReviewTab#">Limpar filtros</a>
        </div>
        <details class="small text-muted mb-3"><summary>Como ler a comparação</summary>
            <p class="mt-2 mb-1">A data usa o fim da prova ou, na falta dele, o início. Cada chegada é um resultado homologado, concluído e com status final zero. O número entre parênteses após cada distância é o total de chegadas. A linha de cadastro mostra os percursos informados na ficha.</p>
            <cfif arAudit><p class="mb-1">A prioridade combina nome, local, tipo, etapa, ano, numeração e época com mudanças de porte e de distribuição por distância. Sinalizamos variação de pelo menos duas vezes e 50 chegadas ou redistribuição de pelo menos 30% entre percursos, com tolerância de 1% nos km. Um alerta pede conferência da ficha e da coleta. Não comprova erro.</p></cfif>
            <p>Os dados operacionais podem diferir do estudo consolidado. Os resultados da auditoria e as pistas podem levar até 15 minutos para refletir atualizações.</p>
        </details>
    </cfoutput>
    <div class="d-grid gap-3">
        <cfloop array="#arData.items#" index="arPair">
            <cfset arLeft=arData.events[arPair.leftId] />
            <cfoutput>
                <article class="agrega-review-case">
                    <cfif arAudit>
                        <div class="d-flex flex-wrap justify-content-between align-items-center gap-2 mb-2">
                            <h3 class="h6 mb-0">#encodeForHTML(arLeft.aggregateName)# · ###arPair.aggregateId#</h3>
                            <strong class="<cfif arPair.level EQ 'alta'>text-danger<cfelseif arPair.level EQ 'atencao'>text-warning<cfelse>text-muted</cfif>">#arLevels[arPair.level]#</strong>
                        </div>
                        <cfif arrayLen(arPair.reasons)><div class="ar-notice small">#encodeForHTML(arrayToList(arPair.reasons," "))#</div></cfif>
                        <div class="ar-pair">
                            #agregaReviewPanel(arLeft,arData.metrics)#
                            #agregaReviewPanel(arData.events[arPair.rightId],arData.metrics)#
                        </div>
                        <div class="d-flex gap-3 mt-3 align-items-center">
                            <a class="btn btn-outline-warning btn-sm" href="/administracao/agregadores/?id=#arPair.aggregateId#" target="_blank" rel="noopener">Conferir agregador ↗</a>
                            <a class="small text-reset" href="./?aba=auditoria&amp;busca=#arPair.aggregateId#">Ver todas as comparações deste ID</a>
                        </div>
                    <cfelse>
                        <div class="ar-pair">
                            #agregaReviewPanel(arLeft,arData.metrics)#
                            <div class="ar-edition">
                                <strong class="text-warning">Investigar #arPair.missing#</strong>
                                <p class="small mt-2">A #arPair.ordinal#ª edição em #arLeft.yr# sugere procurar a #arPair.ordinal-arLeft.yr+arPair.missing#ª edição perto de #dateFormat(arLeft.day,"dd/mm")# de #arPair.missing#.</p>
                                <a class="btn btn-outline-warning btn-sm" href="./?manual_nome=#urlEncodedFormat(agregaReviewDisplayName(arLeft.name))#&amp;manual_cidade=#urlEncodedFormat(arLeft.city)#">Pesquisar no calendário</a>
                            </div>
                        </div>
                    </cfif>
                </article>
            </cfoutput>
        </cfloop>
    </div>
    <cfif !arData.total><p>Nenhuma comparação encontrada para os filtros escolhidos.</p></cfif>
    <cfif arData.pages GT 1>
        <nav aria-label="Páginas da análise" class="mt-4">
            <ul class="pagination pagination-sm">
                <cfloop from="#max(1,arData.page-3)#" to="#min(arData.pages,arData.page+3)#" index="arPage">
                    <cfoutput><li class="page-item <cfif arPage EQ arData.page>active</cfif>">
                        <a class="page-link" href="./?aba=#agregaReviewTab#&amp;busca=#urlEncodedFormat(agregaReviewSearch)#&amp;recorte=#agregaReviewPeriod#&amp;nivel=#agregaReviewLevel#&amp;pagina=#arPage#">#arPage#</a>
                    </li></cfoutput>
                </cfloop>
            </ul>
        </nav>
    </cfif>
</cfif>
