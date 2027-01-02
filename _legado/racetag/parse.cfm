
        <!--- The shared importer supplies this ID explicitly; keep the original legacy form entry point. --->
        <cfif NOT isDefined("raceTagParserEventId")>
            <cfset raceTagParserEventId = FORM.id_evento/>
        </cfif>
        <cfparam name="raceTagParserDetailed" default="true"/>

        <hr/>

        <cfquery name="qEvento">
            SELECT * FROM tb_evento_corridas
            WHERE id_evento = <cfqueryparam cfsqltype="cf_sql_integer" value="#raceTagParserEventId#"/>
        </cfquery>

        <cfscript>
            raceTagRowsToQuery = function(data) {
                return data.reduce(function(accumulator, element) {
                    element.each(function(key) {
                        if (!accumulator.keyExists(key)) {
                            accumulator.addColumn(key, []);
                        }
                    });
                    accumulator.addRow(element);
                    return accumulator;
                }, QueryNew(""));
            };
        </cfscript>

        <cfif isDefined("eventoJSON.categories") and arraylen(eventoJSON.categories)>
            <cfset VARIABLES.qCategorias = raceTagRowsToQuery(eventoJSON.categories)/>
        <cfelse>
            <cfset VARIABLES.qCategorias = queryNew("g,h,i,n", "varchar, varchar, varchar, varchar",[{g=""},{h=""},{i="",n=""}])/>
        </cfif>
        <cfif isDefined("eventoJSON.teams") and arraylen(eventoJSON.teams)>
            <cfset VARIABLES.qEquipes = raceTagRowsToQuery(eventoJSON.teams)/>
        <cfelse>
            <cfset VARIABLES.qEquipes = queryNew("i,n")/>
        </cfif>


        <cfset VARIABLES.arrModalidades = eventoJSON.routes/>
        <cfset VARIABLES.raceTagReferenceYear = Year(now())/>
        <cfif isDefined("VARIABLES.evento.endDate") AND isDate(VARIABLES.evento.endDate)>
            <cfset VARIABLES.raceTagReferenceYear = Year(VARIABLES.evento.endDate)/>
        <cfelseif qEvento.recordCount AND isDate(qEvento.data_final)>
            <cfset VARIABLES.raceTagReferenceYear = Year(qEvento.data_final)/>
        </cfif>

        <!---cfdump var="#VARIABLES.qCategorias#"/--->


        <!--- PASSO 3: validar a publicação antes de substituir o lote anterior. --->
        <cfif isDefined("raceTagResultsPreflight")
            AND isStruct(raceTagResultsPreflight)
            AND isDefined("raceTagResultsPreflight.fileContent")>
            <cfset resultado = raceTagResultsPreflight/>
        <cfelse>
            <cfhttp result="resultado"
                    url="#FORM.url_racetag#data/#VARIABLES.evento.id#/results.json"
                    timeout="60"
                    redirect="false"
                    throwonerror="false"></cfhttp>
        </cfif>

        <cfif resultado.statuscode CONTAINS "200" and len(trim(resultado.filecontent))>

            <cfset mydoc = deserializeJSON(resultado.filecontent)>

            <cfif NOT isArray(mydoc)>
                <cfthrow type="RaceTag.InvalidResults" message="O results.json precisa conter uma lista de atletas."/>
            </cfif>

            <cfif arrayLen(mydoc) GT 100000>
                <cfthrow type="RaceTag.ResultsLimit" message="O results.json ultrapassa o limite manual de 100.000 atletas."/>
            </cfif>

            <!--- A lista de largada também é publicada em results.json. Chips (tl) e inscrições não são chegadas. --->
            <cfset raceTagHasResult = false/>
            <cfloop array="#mydoc#" item="raceTagEntry">
                <cfif isStruct(raceTagEntry) AND (
                    (isDefined("raceTagEntry.tn") AND isSimpleValue(raceTagEntry.tn) AND reFind("[1-9]", raceTagEntry.tn & ""))
                    OR (isDefined("raceTagEntry.s") AND isSimpleValue(raceTagEntry.s) AND listFindNoCase("DSQ,DQ,DNF", trim(raceTagEntry.s & ""))))>
                    <cfset raceTagHasResult = true/>
                    <cfbreak/>
                </cfif>
            </cfloop>
            <cfif NOT raceTagHasResult>
                <cfthrow type="RaceTag.NoFinishData" message="A fonte não publicou tempos líquidos nem resultados de prova. A lista de inscritos não foi importada. Confira a publicação da cronometragem antes de tentar novamente."/>
            </cfif>

            <cfquery>
                DELETE FROM tb_resultados_temp
                WHERE id_evento = <cfqueryparam cfsqltype="cf_sql_varchar" value="#raceTagParserEventId#"/>
            </cfquery>
            <p><icon class="fa fa-circle-check text-success"></icon> Passo 3: Removidos os dados da tabela de resultados temporários.</p>

            <!--- PASSO 4 --->
            <cfloop array="#VARIABLES.arrModalidades#" item="modalidade">
                <cfset raceTagRouteDistance = ""/>
                <cfif isDefined("modalidade.d") AND isNumeric(modalidade.d)>
                    <!--- Keep the metric distance; reuse the legacy integer only when the modality already uses it consistently. --->
                    <cfquery name="qRaceTagRouteDistance">
                        WITH source AS (
                            SELECT CAST(<cfqueryparam cfsqltype="cf_sql_varchar" value="#modalidade.d#"/> AS numeric) / 1000 AS km
                        ), published AS (
                            SELECT count(DISTINCT percurso) AS distinct_distances, min(percurso) AS km
                            FROM tb_resultados
                            WHERE id_evento = <cfqueryparam cfsqltype="cf_sql_integer" value="#raceTagParserEventId#"/>
                              AND lower(btrim(modalidade)) = lower(btrim(<cfqueryparam cfsqltype="cf_sql_varchar" value="#modalidade.n#"/>))
                        )
                        SELECT CAST(trim_scale(CASE
                            WHEN published.distinct_distances = 1 AND published.km = round(source.km) THEN published.km
                            ELSE source.km
                        END) AS text) AS km
                        FROM source CROSS JOIN published
                    </cfquery>
                    <cfset raceTagRouteDistance = qRaceTagRouteDistance.km/>
                </cfif>

                <!---cftry--->

                    <cfloop array="#mydoc#" index="item">
                        <cfif len(raceTagRouteDistance) AND isDefined("item.r") AND modalidade.i EQ item.r>
                            <cfset VARIABLES.raceTagBirthDate = ""/>
                            <cfset VARIABLES.raceTagStartTime = ""/>
                            <cfset VARIABLES.raceTagGrossTime = isDefined("item.tg") ? left(item.tg & "", 12) : ""/>
                            <cfset VARIABLES.raceTagStatus = isDefined("item.s") ? trim(item.s & "") : ""/>
                            <cfset VARIABLES.raceTagNetTime = len(VARIABLES.raceTagStatus) ? VARIABLES.raceTagStatus : (isDefined("item.tn") ? left(item.tn & "", 12) : "")/>
                            <!--- The database distinguishes non-finish statuses from elapsed times. --->
                            <cfif listFindNoCase("DSQ,DQ", VARIABLES.raceTagStatus)>
                                <cfset VARIABLES.raceTagNetTime = "DESCLASSIFICADO"/>
                            <cfelseif compareNoCase(VARIABLES.raceTagStatus, "DNF") EQ 0>
                                <cfset VARIABLES.raceTagNetTime = "NÃO TERMINOU"/>
                            <cfelseif compareNoCase(VARIABLES.raceTagStatus, "DNS") EQ 0>
                                <cfset VARIABLES.raceTagNetTime = ""/>
                            </cfif>

                            <cfif isDefined("item.a") AND isNumeric(item.a) AND val(item.a) GTE 0 AND val(item.a) LTE 120>
                                <cfset VARIABLES.raceTagBirthDate = (VARIABLES.raceTagReferenceYear - val(item.a)) & "-12-31"/>
                            </cfif>
                            <cfif isDefined("item.start") AND len(trim(item.start & ""))>
                                <cfset VARIABLES.raceTagStartTime = left(item.start & "", 12)/>
                            <cfelseif isDefined("item.st") AND find("T", item.st & "")>
                                <cfset VARIABLES.raceTagStartTime = left(listLast(item.st & "", "T"), 12)/>
                            </cfif>

                            <cfif isDefined('item.c') and len(trim(item.c))>
                                <cfquery name="qCategoria" dbtype="query">
                                    SELECT * from VARIABLES.qCategorias
                                    WHERE i = <cfqueryparam cfsqltype="cf_sql_varchar" value="#item.c#"/>
                                </cfquery>
                            </cfif>
                            <cfif isDefined('item.t') and len(trim(item.t))>
                                <cfquery name="qEquipe" dbtype="query">
                                    SELECT * from VARIABLES.qEquipes
                                    WHERE i = <cfqueryparam cfsqltype="cf_sql_varchar" value="#item.t#"/>
                                </cfquery>
                            </cfif>
                            <cfquery>
                                insert into tb_resultados_temp
                                (
                                num_peito, nome, categoria, id_evento, modalidade, percurso, sexo, equipe, data_nascimento, nacionalidade, hora_largada, pace, tempo_bruto, tempo_total, status_final
                                )
                                values
                                (
                                <cfqueryparam cfsqltype="cf_sql_integer" value="#isDefined('item.n') ? item.n : 0#"/>,
                                <cfqueryparam cfsqltype="cf_sql_varchar" value="#isDefined('item.nm') ? item.nm : ''#"/>,
                                <cfqueryparam cfsqltype="cf_sql_varchar" value="#isDefined('item.c') ? qCategoria.n : ''#"/>,
                                <cfqueryparam cfsqltype="cf_sql_varchar" value="#raceTagParserEventId#"/>,
                                <cfqueryparam cfsqltype="cf_sql_varchar" value="#isDefined('item.c') ? modalidade.n : ''#"/>,
                                <cfqueryparam cfsqltype="cf_sql_varchar" value="#isDefined('item.c') ? raceTagRouteDistance : ''#"/>,
                                <cfqueryparam cfsqltype="cf_sql_varchar" value="#isDefined('item.g') ? item.g : ''#"/>,
                                <cfqueryparam cfsqltype="cf_sql_varchar" value="#(isDefined('item.t') and isDefined('qEquipe')) ? qEquipe.n : ''#"/>,
                                <cfqueryparam cfsqltype="cf_sql_date" value="#VARIABLES.raceTagBirthDate#" null="#NOT len(VARIABLES.raceTagBirthDate)#"/>,
                                <cfqueryparam cfsqltype="cf_sql_varchar" value="#isDefined('item.na') ? item.na : ''#"/>,
                                <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.raceTagStartTime#"/>,
                                <cfqueryparam cfsqltype="cf_sql_varchar" value="#isDefined('item.pace') ? item.pace : ''#" null="#NOT isDefined('item.pace')#"/>,
                                <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.raceTagGrossTime#" null="#NOT len(VARIABLES.raceTagGrossTime)#"/>,
                                <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.raceTagNetTime#" null="#NOT len(trim(VARIABLES.raceTagNetTime))#"/>,
                                <cfqueryparam cfsqltype="cf_sql_varchar" value="#VARIABLES.raceTagStatus#"/>
                                );
                            </cfquery>
                        </cfif>
                    </cfloop>

                    <cfquery name="qMax">
                        select count(num_peito) as total
                        from tb_resultados_temp
                        WHERE modalidade = <cfqueryparam cfsqltype="cf_sql_varchar" value="#modalidade.n#"/>
                        and id_evento = <cfqueryparam cfsqltype="cf_sql_varchar" value="#raceTagParserEventId#"/>
                    </cfquery>

                    <cfif qMax.recordcount>
                        <p>
                            <cfoutput>Carregando #modalidade.n#...</cfoutput>
                            <br/>Total de atletas: <cfoutput>#lsNumberFormat(qMax.total)#</cfoutput>
                        </p>
                    </cfif>

                <!---cfcatch type="any">
                    <p class="text-danger">ERRO:</p>
                    <cfdump var="#resultado.filecontent#"/>
                </cfcatch>

                </cftry--->

            </cfloop>

        <cfelse>

            <cfthrow type="RaceTag.ResultsUnavailable" message="Não foi possível carregar o results.json do evento selecionado."/>

        </cfif>

        <p>
            <icon class="fa fa-circle-check text-success"></icon> Passo 4: Modalidades criadas e dados gravados na tabela de resultados temporários.
        </p>

        <cfquery name="qMax">
            select max(num_peito) as max, count(num_peito) as total
            from tb_resultados_temp
            WHERE modalidade is not null
            and id_evento = <cfqueryparam cfsqltype="cf_sql_varchar" value="#raceTagParserEventId#"/>
        </cfquery>

        <cfif qMax.recordcount>
            <p>
                <icon class="fa fa-circle-check text-success"></icon> Passo 5: Criada a grade de modalidades na tabela de resultados temporários.
            </p>
        </cfif>

        <div class="row">

            <div class="col-md-6">

                <h4>Grade Pré Tratamento</h4>

                <cfquery name="qPanorama">
                    select modalidade, sexo, count(distinct num_peito) as concluintes, max(classificacao_sexo) as classificacao_sexo
                    from tb_resultados_temp
                    WHERE modalidade is not null and id_evento = <cfqueryparam cfsqltype="cf_sql_varchar" value="#raceTagParserEventId#"/>
                    group by modalidade, sexo;
                </cfquery>

                <cfif qPanorama.recordcount>
                    <table class="table table-sm table-bordered table-striped" style="font-size: small;">
                        <tr>
                            <th>Modalidade</th>
                            <th>Gênero</th>
                            <th>Inscritos</th>
                        </tr>
                    <cfoutput query="qPanorama">
                        <tr>
                            <td <cfif qPanorama.CLASSIFICACAO_SEXO EQ qPanorama.concluintes>style="background-color: lightgreen;"</cfif> >#encodeForHTML(qPanorama.MODALIDADE)#</td>
                            <td>#encodeForHTML(qPanorama.SEXO)#</td>
                            <td>#qPanorama.concluintes#</td>
                        </tr>
                    </cfoutput>
                    </table>
                </cfif>

            </div>

        </div>


        <!--- PASSO 6 --->

        <cfif qPanorama.recordcount>
            <cfquery>
                delete from tb_resultados_temp where percurso = '' and id_evento = <cfqueryparam cfsqltype="cf_sql_varchar" value="#raceTagParserEventId#"/>
            </cfquery>
            <p><icon class="fa fa-circle-check text-success"></icon> Passo 6: Removidos os resultados sem identificação de percurso.</p>
        </cfif>

        <div class="row">

            <div class="col-md-6">

                <h4>Grade Atualizada</h4>

                <cfquery name="qPanorama">
                    select modalidade, sexo, count(distinct num_peito) as concluintes, max(classificacao_sexo) as classificacao_sexo
                    from tb_resultados_temp
                    WHERE modalidade is not null and id_evento = <cfqueryparam cfsqltype="cf_sql_varchar" value="#raceTagParserEventId#"/>
                    group by modalidade, sexo;
                </cfquery>

                <cfif qPanorama.recordcount>
                    <table class="table table-sm table-bordered table-striped" style="font-size: small;">
                        <tr>
                            <th>Modalidade</th>
                            <th>Gênero</th>
                            <th>Inscritos</th>
                        </tr>
                    <cfoutput query="qPanorama">
                        <tr>
                            <td <cfif qPanorama.CLASSIFICACAO_SEXO EQ qPanorama.concluintes>style="background-color: lightgreen;"</cfif> >#encodeForHTML(qPanorama.MODALIDADE)#</td>
                            <td>#encodeForHTML(qPanorama.SEXO)#</td>
                            <td>#qPanorama.concluintes#</td>
                        </tr>
                    </cfoutput>
                    </table>
                </cfif>

            </div>

        </div>


        <hr/>

        <!--- PASSO 7 --->

        <cfif qPanorama.recordcount>

            <cfquery>
                call gera_resultados(<cfqueryparam cfsqltype="cf_sql_varchar" value="#raceTagParserEventId#"/>);
            </cfquery>

            <p><icon class="fa fa-circle-check text-success"></icon> Passo 7: Chamada a procedure que gera os resultados em produção.</p>

            <div class="row">

                <div class="col-md-6">

                    <h4>Grade em Produção</h4>

                    <cfquery name="qPanorama">
                        select modalidade, sexo, count(distinct num_peito) as inscritos,
                               count(distinct num_peito) filter (where homologado and concluinte and status_final = 0) as concluintes,
                               max(classificacao_sexo) as classificacao_sexo
                        from tb_resultados
                        WHERE modalidade is not null and id_evento = <cfqueryparam cfsqltype="cf_sql_integer" value="#raceTagParserEventId#"/>
                        group by modalidade, sexo;
                    </cfquery>

                    <cfif qPanorama.recordcount>

                        <table class="table table-sm table-bordered table-striped" style="font-size: small;">
                            <tr>
                                <th>Modalidade</th>
                                <th>Gênero</th>
                                <th>Inscritos</th>
                                <th>Concluintes</th>
                            </tr>
                        <cfoutput query="qPanorama">
                            <tr>
                                <td <cfif qPanorama.CLASSIFICACAO_SEXO EQ qPanorama.concluintes>style="background-color: lightgreen;"</cfif> >#encodeForHTML(qPanorama.MODALIDADE)#</td>
                                <td>#encodeForHTML(qPanorama.SEXO)#</td>
                                <td>#qPanorama.inscritos#</td>
                                <td>#qPanorama.concluintes#</td>
                            </tr>
                        </cfoutput>
                        </table>

                    <cfelse>

                        <p>Sem resultados ou dados inconsistentes, veja o log.</p>

                    </cfif>

                    <cfif raceTagParserDetailed>
                    <cfquery name="qCountResult">
                        select count(id_resultado) as total
                        from tb_resultados
                        where id_evento = <cfqueryparam cfsqltype="cf_sql_integer" value="#qEvento.id_evento#"/>
                    </cfquery>

                    <cfquery name="qCountTemp">
                        select count(id_resultado) as total
                        from tb_resultados_temp
                        where id_evento = <cfqueryparam cfsqltype="cf_sql_varchar" value="#qEvento.id_evento#"/>
                    </cfquery>

                    <cfquery name="qProcessamentos">
                        select * from tb_resultados_processa
                        where id_evento = <cfqueryparam cfsqltype="cf_sql_integer" value="#qEvento.id_evento#"/>
                        ORDER BY data_processamento_final desc
                    </cfquery>

                    <p>Registros na importação: <cfoutput>#qCountTemp.total#</cfoutput></p>

                    <p>Registros finais: <cfoutput>#qCountResult.total#</cfoutput></p>

                    <div class="accordion accordion-flush" id="accordionFlushExample">

                        <cfloop query="qProcessamentos" endrow="1">

                          <div class="accordion-item">
                            <h2 class="accordion-header" id="flush-heading<cfoutput>#qProcessamentos.chave_processamento#</cfoutput>">
                              <button
                                data-mdb-collapse-init
                                class="accordion-button collapsed"
                                type="button"
                                data-mdb-toggle="collapse"
                                data-mdb-target="#flush-collapse<cfoutput>#qProcessamentos.chave_processamento#</cfoutput>"
                                aria-expanded="false"
                                aria-controls="flush-collapse<cfoutput>#qProcessamentos.chave_processamento#</cfoutput>">
                                <cfoutput><cfif qProcessamentos.erro_execucao><icon class="fa fa-warning"></icon></cfif> &nbsp; #LsDateFormat(qProcessamentos.data_processamento_final, "yyyy-mm-dd")# <!--- - #LsTimeFormat(qProcessamentos.data_processamento_inicial, "hh:mm:ss")# ---> às #LsTimeFormat(qProcessamentos.data_processamento_final, "HH:mm:ss")#</cfoutput>
                              </button>
                            </h2>
                            <div
                              id="flush-collapse<cfoutput>#qProcessamentos.chave_processamento#</cfoutput>"
                              class="accordion-collapse collapse"
                              aria-labelledby="flush-heading<cfoutput>#qProcessamentos.chave_processamento#</cfoutput>"
                              data-mdb-parent="#accordionFlushExample">
                              <div class="accordion-body p-0">

                                <p class="px-2 pt-3">chave_processamento: <cfoutput>#qProcessamentos.chave_processamento#</cfoutput></p>
                                <p class="px-2">chave_verificacao: <cfoutput>#qProcessamentos.chave_verificacao#</cfoutput></p>
                                <p class="px-2 pt-3"><a target="_blank" href="/api/log/?chave_processamento=<cfoutput>#qProcessamentos.chave_processamento#</cfoutput>">Ver log da importação </a></p>

                              </div>
                            </div>
                          </div>

                        </cfloop>

                    </div>
                    </cfif>

                </div>

            </div>

        </cfif>



        <!--- PASSO 8 --->

        <cfif qPanorama.recordcount>
            <cfquery>
                call atualiza_classific_f1(<cfqueryparam cfsqltype="cf_sql_integer" value="#raceTagParserEventId#"/>);
            </cfquery>
            <p><icon class="fa fa-circle-check text-success"></icon> Passo 8: Atualizada a classificação.</p>
        </cfif>


        <!--- RESULTADOS --->

        <cfif qPanorama.recordcount>

            <hr/>

            <h4>Resultados em: <cfoutput><a href="https://openresults.run/evento/#encodeForURL(qEvento.tag)#/" target="_blank">https://openresults.run/evento/#encodeForURL(qEvento.tag)#/</a></cfoutput></h4>

        </cfif>


        <!--- RESULTADOS --->

        <hr/>

        <cfif raceTagParserDetailed AND isDefined("qProcessamentos")>
        <h4>Log Completo</h4>


        <div class="accordion accordion-flush" id="accordionFlushExample">

            <cfloop query="qProcessamentos">

              <div class="accordion-item">
                <h2 class="accordion-header" id="flush-completo-heading<cfoutput>#qProcessamentos.chave_processamento#</cfoutput>">
                  <button
                    data-mdb-collapse-init
                    class="accordion-button collapsed"
                    type="button"
                    data-mdb-toggle="collapse"
                    data-mdb-target="#flush-completo-collapse<cfoutput>#qProcessamentos.chave_processamento#</cfoutput>"
                    aria-expanded="false"
                    aria-controls="flush-completo-collapse<cfoutput>#qProcessamentos.chave_processamento#</cfoutput>">
                    <cfoutput><cfif qProcessamentos.erro_execucao><icon class="fa fa-warning"></icon></cfif> &nbsp; #LsDateFormat(qProcessamentos.data_processamento_final, "yyyy-mm-dd")# <!--- - #LsTimeFormat(qProcessamentos.data_processamento_inicial, "hh:mm:ss")# ---> às #LsTimeFormat(qProcessamentos.data_processamento_final, "HH:mm:ss")#</cfoutput>
                  </button>
                </h2>
                <div
                  id="flush-completo-collapse<cfoutput>#qProcessamentos.chave_processamento#</cfoutput>"
                  class="accordion-collapse collapse"
                  aria-labelledby="flush-completo-heading<cfoutput>#qProcessamentos.chave_processamento#</cfoutput>"
                  data-mdb-parent="#accordionFlushExample">
                  <div class="accordion-body p-0">

                    <p class="px-2 pt-3">chave_processamento: <cfoutput>#qProcessamentos.chave_processamento#</cfoutput></p>
                    <p class="px-2">chave_verificacao: <cfoutput>#qProcessamentos.chave_verificacao#</cfoutput></p>
                    <p class="px-2 pt-3"><a target="_blank" href="/api/log/?chave_processamento=<cfoutput>#qProcessamentos.chave_processamento#</cfoutput>">Ver log da importação </a></p>

                  </div>
                </div>
              </div>

            </cfloop>

        </div>
        </cfif>
