<cfprocessingdirective pageencoding="utf-8"/>
<cfif NOT structKeyExists(VARIABLES,"rpEventsAdmin")>
    <cfheader statuscode="403"/><cfabort/>
</cfif>
<cfset rpClientList = VARIABLES.adminRestrictByConta AND NOT VARIABLES.adminIsAdmin/>
<cfset rpTotal = qEventos.recordcount/>
<cfset rpLimit = rpClientList ? 80 : (VARIABLES.adminIsAdmin ? 150 : rpTotal)/>
<cfset rpShown = URL.mostrar EQ "todos" ? rpTotal : min(rpTotal, rpLimit)/>
<cfset rpHasResults = URL.preset NEQ "futuros"/>
<cfset rpQuery = "/eventos/?periodo=" & urlEncodedFormat(URL.periodo)/>
<cfloop list="preset,busca,regiao,id_agrega_evento,agregador_tag,sessao" index="rpKey">
    <cfif len(trim(URL[rpKey]))>
        <cfset rpQuery &= "&" & rpKey & "=" & urlEncodedFormat(URL[rpKey])/>
    </cfif>
</cfloop>
<cfset rpStateURL = encodeForHTMLAttribute(rpQuery & "&estado=")/>
<cfset rpListURL = encodeForHTMLAttribute(rpQuery & "&estado=" & urlEncodedFormat(URL.estado) & "&cidade=" & urlEncodedFormat(URL.cidade))/>
<cfif NOT rpTotal>
    <section class="rp-event-empty">
        <h2>Nenhum evento encontrado</h2>
        <p>Confira o nome da prova ou amplie o período da busca.</p>
        <a href="/eventos/?periodo=">Ver sem filtros</a>
    </section>
<cfelse>
    <section class="rp-event-list" aria-labelledby="rp-list-title">
        <cfif NOT rpClientList>
            <dl class="rp-event-stats" aria-label="Informações disponíveis nos eventos encontrados">
                <cfoutput>
                <div><dt>Com inscrição</dt><dd>#replace(numberFormat(VARIABLES.rpTotals.insc*100/rpTotal, "0.0"), ".", ",")#%</dd></div>
                <div><dt>Com endereço</dt><dd>#replace(numberFormat(VARIABLES.rpTotals.address*100/rpTotal, "0.0"), ".", ",")#%</dd></div>
                <div><dt>Com conteúdo</dt><dd>#replace(numberFormat(VARIABLES.rpTotals.content*100/rpTotal, "0.0"), ".", ",")#%</dd></div>
                <cfif rpHasResults>
                    <div><dt>Com resultados</dt><dd>#replace(numberFormat(VARIABLES.rpTotals.results*100/rpTotal, "0.0"), ".", ",")#%</dd></div>
                <cfelse>
                    <div><dt>Com distâncias</dt><dd>#replace(numberFormat(VARIABLES.rpTotals.distances*100/rpTotal, "0.0"), ".", ",")#%</dd></div>
                </cfif>
                </cfoutput>
            </dl>
        </cfif>
        <cfoutput>
        <div class="rp-event-count">
            <h2 id="rp-list-title">
                <cfif rpShown LT rpTotal>#lsNumberFormat(rpShown)# de </cfif>#lsNumberFormat(rpTotal)# <cfif rpTotal EQ 1>evento<cfelse>eventos</cfif>
                <cfif URL.preset EQ "2024_hoje"><small> · #lsNumberFormat(VARIABLES.rpTotals.results)# com resultados</small></cfif>
            </h2>
            <cfif rpShown LT rpTotal>
                <a href="#rpListURL#&amp;mostrar=todos">Ver todos</a>
            <cfelseif rpTotal GT rpLimit>
                <a href="#rpListURL#">Compactar lista</a>
            </cfif>
        </div>
        </cfoutput>
        <cfif rpTotal EQ 3000>
            <p>Consulta limitada a 3.000 eventos. Refine os filtros para encontrar outras provas.</p>
        </cfif>
        <div class="rp-event-scroll">
            <table id="tblEventos" class="rp-event-table" role="table" aria-label="Lista de eventos">
                <thead role="rowgroup">
                    <tr role="row">
                        <th role="columnheader" scope="col">Evento</th>
                        <th role="columnheader" scope="col">Data e local</th>
                        <th role="columnheader" scope="col">Categorias</th>
                        <cfif rpHasResults><th role="columnheader" scope="col">Concluintes</th></cfif>
                        <th role="columnheader" scope="col">Links externos</th>
                    </tr>
                </thead>
                <tbody role="rowgroup">
                    <cfoutput query="qEventos" maxrows="#rpShown#">
                        <cfset rpName = trim(qEventos.nome_evento)/>
                        <cfif NOT len(rpName)><cfset rpName = "Evento " & qEventos.id_evento/></cfif>
                        <cfset rpSignup = trim(qEventos.url_inscricao)/>
                        <tr role="row">
                            <td role="cell" class="rp-event-info">
                                <a class="rp-event-name" href="#rpListURL#<cfif URL.mostrar EQ 'todos'>&amp;mostrar=todos</cfif>&amp;id_evento=#urlEncodedFormat(qEventos.id_evento)#">#encodeForHTML(rpName)#</a>
                                <div class="rp-event-meta">
                                    <cfif len(trim(qEventos.endereco))><span><i class="fas fa-check" aria-hidden="true"></i> Endereço</span></cfif>
                                    <cfif len(trim(qEventos.descricao))><span><i class="fas fa-check" aria-hidden="true"></i> Conteúdo</span></cfif>
                                </div>
                            </td>
                            <td role="cell" class="rp-event-place">
                                <cfif isDate(qEventos.data_inicial)>
                                    <time datetime="#dateFormat(qEventos.data_inicial, 'yyyy-mm-dd')#">#dateFormat(qEventos.data_inicial, 'dd/mm/yyyy')#</time>
                                <cfelse>Sem data</cfif>
                                <span>
                                    <cfif len(trim(qEventos.cidade))>#encodeForHTML(qEventos.cidade)#</cfif>
                                    <cfif len(trim(qEventos.estado))>
                                        <a href="#rpStateURL##urlEncodedFormat(qEventos.estado)#" aria-label="Filtrar por #encodeForHTMLAttribute(qEventos.estado)#">#encodeForHTML(qEventos.estado)#</a>
                                    </cfif>
                                </span>
                            </td>
                            <td role="cell"><span class="rp-event-label" aria-hidden="true">Categorias</span>
                                <cfif len(trim(qEventos.categorias))>#encodeForHTML(qEventos.categorias)#<cfelse>—</cfif>
                            </td>
                            <cfif rpHasResults>
                                <td role="cell"><span class="rp-event-label" aria-hidden="true">Concluintes</span>
                                    <cfif isNumeric(qEventos.total)>#lsNumberFormat(qEventos.total)#<cfelse>—</cfif>
                                </td>
                            </cfif>
                            <td role="cell">
                                <div class="rp-event-links">
                                    <cfif len(trim(qEventos.tag))>
                                        <a href="https://roadrunners.run/evento/#urlEncodedFormat(qEventos.tag)#/" target="_blank" rel="noopener noreferrer" title="Página pública" aria-label="Página pública de #encodeForHTMLAttribute(rpName)# (nova aba)">
                                            <i class="fas fa-link" aria-hidden="true"></i><span>Página</span>
                                        </a>
                                    </cfif>
                                    <a href="https://google.com.br/search?q=#urlEncodedFormat(rpName)#" target="_blank" rel="noopener noreferrer" title="Buscar no Google" aria-label="Buscar #encodeForHTMLAttribute(rpName)# no Google (nova aba)">
                                        <i class="fab fa-google" aria-hidden="true"></i><span>Google</span>
                                    </a>
                                    <cfif reFindNoCase("^https?://[^\s]+$",rpSignup)>
                                        <a href="#encodeForHTMLAttribute(rpSignup)#" target="_blank" rel="noopener noreferrer" title="Inscrição" aria-label="Inscrição em #encodeForHTMLAttribute(rpName)# (nova aba)">
                                            <i class="fas fa-ticket-alt" aria-hidden="true"></i><span>Inscrição</span>
                                        </a>
                                    </cfif>
                                </div>
                            </td>
                        </tr>
                    </cfoutput>
                </tbody>
            </table>
        </div>
        <cfif rpShown LT rpTotal>
            <cfoutput><a class="rp-event-more" href="#rpListURL#&amp;mostrar=todos">Mostrar todos os #lsNumberFormat(rpTotal)# eventos</a></cfoutput>
        </cfif>
    </section>
</cfif>
