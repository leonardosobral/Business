<cfinclude template="../../includes/backend/require_admin.cfm"/>
<link rel="stylesheet" href="/assets/css/audience-dashboard.css?v=rr-neutral-20261026"/>
<script defer src="/assets/js/audience-dashboard.js?v=20261213-pages1"></script>
<cfset audPaged = structKeyExists(VARIABLES,"audiencePaged") AND VARIABLES.audiencePaged/>
<cfset audSection = audPaged ? VARIABLES.audienceSection : "all"/>
<div class="audience-page">
    <div class="d-flex justify-content-between align-items-start flex-wrap gap-2 mb-3">
        <div><div class="audience-eyebrow">ROADRUNNERS / BUSINESS</div>
            <h1 class="audience-title mb-2">Audiência e inventário</h1>
            <p class="text-muted mb-0">Audiência medida, exposição das posições e cenários de capacidade por região.</p>
        </div>
        <div class="d-flex gap-2 flex-wrap"><a href="?dias=30&amp;uf=SC&amp;regiao=market" class="btn btn-outline-warning btn-sm">Ver piloto SC</a><a href="/ads/" class="btn btn-outline-secondary btn-sm">Campanhas Ads</a></div>
    </div>

    <form method="get" <cfif audPaged>action="#audience-<cfoutput>#audSection#</cfoutput>"</cfif> class="audience-panel" aria-label="Filtros de audiência">
        <cfif audPaged><input type="hidden" name="aba" value="<cfoutput>#audSection#</cfoutput>"/></cfif>
        <cfset audRegionLabels = {"market"="Contexto comercial","visitor"="UF do acesso","profile"="UF do perfil","context"="UF da página / busca"}/>
        <details class="audience-filter-details" <cfif VARIABLES.audienceEnvironment NEQ "prod" OR VARIABLES.audienceIncludeInternal>open</cfif>>
        <summary><span class="audience-filter-heading">Filtros <span class="audience-filter-edit">· editar recorte</span></span><span class="audience-filter-scope"><cfoutput>#VARIABLES.audienceDays# dias · #encodeForHtml(audRegionLabels[VARIABLES.audienceDimension])# · <cfif NOT len(VARIABLES.audienceUf)>Todas as UFs<cfelseif VARIABLES.audienceUf EQ "--">UF desconhecida<cfelse>#encodeForHtml(VARIABLES.audienceUf)#</cfif> · <cfif len(VARIABLES.audienceFamily)>#encodeForHtml(audienceLabel(VARIABLES.audienceFamily))#<cfelse>Todas as páginas</cfif> · <cfif len(VARIABLES.audienceDevice)>#encodeForHtml(audienceLabel(VARIABLES.audienceDevice))#<cfelse>Todos os dispositivos</cfif> · #encodeForHtml(VARIABLES.audienceEnvironment)#<cfif VARIABLES.audienceIncludeInternal> · inclui internos</cfif></cfoutput></span></summary>
        <cfif structKeyExists(VARIABLES,"audienceLiveSource")><cfoutput>
            <input type="hidden" name="live_origem" value="#encodeForHtmlAttribute(VARIABLES.audienceLiveSource)#"/>
            <input type="hidden" name="live_campanha" value="#encodeForHtmlAttribute(VARIABLES.audienceLiveCampaign)#"/>
            <input type="hidden" name="live_cidade" value="#encodeForHtmlAttribute(VARIABLES.audienceLiveCity)#"/>
            <input type="hidden" name="live_prova" value="#encodeForHtmlAttribute(VARIABLES.audienceLiveEvent)#"/>
        </cfoutput></cfif>
        <div class="row g-3 align-items-end">
            <div class="col-6 col-md-2"><label for="aud-days" class="form-label small">Período</label>
                <select id="aud-days" name="dias" class="form-select form-select-sm"><cfoutput><cfloop list="7,30,90" index="audOption"><option value="#audOption#" <cfif val(audOption) EQ VARIABLES.audienceDays>selected</cfif>>#audOption# dias</option></cfloop></cfoutput></select></div>
            <div class="col-6 col-md-3"><label for="aud-region" class="form-label small">Interpretar região por</label>
                <select id="aud-region" name="regiao" class="form-select form-select-sm">
                    <option value="market" <cfif VARIABLES.audienceDimension EQ "market">selected</cfif>>Contexto comercial</option>
                    <option value="visitor" <cfif VARIABLES.audienceDimension EQ "visitor">selected</cfif>>UF do acesso</option>
                    <option value="profile" <cfif VARIABLES.audienceDimension EQ "profile">selected</cfif>>UF do perfil</option>
                    <option value="context" <cfif VARIABLES.audienceDimension EQ "context">selected</cfif>>UF da página / busca</option>
                </select></div>
            <div class="col-6 col-md-2"><label for="aud-uf" class="form-label small">UF</label>
                <select id="aud-uf" name="uf" class="form-select form-select-sm"><option value="">Todas</option><cfoutput><cfloop list="#VARIABLES.audienceUfList#" index="audOption"><option value="#audOption#" <cfif audOption EQ VARIABLES.audienceUf>selected</cfif>><cfif audOption EQ "--">Desconhecida<cfelse>#audOption#</cfif></option></cfloop></cfoutput></select></div>
            <div class="col-6 col-md-3"><label for="aud-family" class="form-label small">Página</label>
                <select id="aud-family" name="pagina" class="form-select form-select-sm"><option value="">Todas</option><cfoutput><cfloop list="#VARIABLES.audienceFamilies#" index="audOption"><option value="#audOption#" <cfif audOption EQ VARIABLES.audienceFamily>selected</cfif>>#encodeForHtml(audienceLabel(audOption))#</option></cfloop></cfoutput></select></div>
            <div class="col-6 col-md-2"><label for="aud-device" class="form-label small">Dispositivo</label>
                <select id="aud-device" name="dispositivo" class="form-select form-select-sm"><option value="">Todos</option><cfoutput><cfloop list="MOBILE,TABLET,DESKTOP,UNKNOWN" index="audOption"><option value="#audOption#" <cfif audOption EQ VARIABLES.audienceDevice>selected</cfif>>#audienceLabel(audOption)#</option></cfloop></cfoutput></select></div>
            <div class="col-6 col-md-2"><button type="submit" class="btn btn-warning btn-sm w-100">Aplicar filtros</button></div>
            <div class="col-6 col-md-2"><a href="/portal/audiencia/" class="btn btn-link btn-sm">Limpar filtros</a></div>
        </div>
        <details class="audience-advanced" <cfif VARIABLES.audienceEnvironment NEQ "prod" OR VARIABLES.audienceIncludeInternal>open</cfif>><summary>Ambiente e acessos internos</summary><div class="row g-3 align-items-end">
            <div class="col-6 col-md-2"><label for="aud-env" class="form-label small">Ambiente</label>
                <select id="aud-env" name="ambiente" class="form-select form-select-sm"><cfoutput><cfloop list="prod,beta,dev" index="audOption"><option value="#audOption#" <cfif audOption EQ VARIABLES.audienceEnvironment>selected</cfif>>#audOption#</option></cfloop></cfoutput></select></div>
            <div class="col-6 col-md-3"><label class="form-check-label small"><input type="checkbox" name="internos" value="1" class="form-check-input me-1" <cfif VARIABLES.audienceIncludeInternal>checked</cfif>> Incluir acessos internos</label></div>
        </div></details>
        </details>
        <p class="audience-meta mt-3 mb-0"><strong>Contexto comercial:</strong> buscar provas em SC conta para SC, mesmo com acesso de SP. As UFs de origem, perfil e contexto permanecem separadas.</p>
    </form>

    <cfif audPaged>
        <cfscript>
            // Build ordinary GET links from normalized filters. Keep links usable on data failures.
            audNavItems = [["overview","Visão geral"],["regions","Regiões"],["capacity","Capacidade"],
                ["positions","Posições"],["content","Conteúdo"],["acquisition","Origem"],
                ["campaigns","Campanha"],["advertisers","Retorno aos anunciantes"],["coverage","Cobertura"]];
            audNavQuery = "?dias=" & VARIABLES.audienceDays;
            for (audParam in [["regiao",VARIABLES.audienceDimension],["uf",VARIABLES.audienceUf],
                    ["pagina",VARIABLES.audienceFamily],["dispositivo",VARIABLES.audienceDevice],
                    ["ambiente",VARIABLES.audienceEnvironment],["internos",VARIABLES.audienceIncludeInternal ? "1" : ""],
                    ["live_origem",VARIABLES.audienceLiveSource],["live_campanha",VARIABLES.audienceLiveCampaign],
                    ["live_cidade",VARIABLES.audienceLiveCity],["live_prova",VARIABLES.audienceLiveEvent]]) {
                if (len(audParam[2])) audNavQuery &= "&" & audParam[1] & "=" & encodeForURL(audParam[2]);
            }
            audNavQuery &= "&aba=";
        </cfscript>
        <nav class="audience-nav" id="audience-pages" data-audience-pages aria-label="Seções do relatório">
            <cfoutput><cfloop array="#audNavItems#" index="audTab">
                <a href="#encodeForHtmlAttribute(audNavQuery & audTab[1])###audience-pages" data-section="#audTab[1]#"<cfif audSection EQ audTab[1]> aria-current="page" class="text-warning border-warning fw-bold"</cfif>>#audTab[2]#</a>
            </cfloop></cfoutput>
        </nav>
        <p class="audience-meta">Cada seção carrega separadamente e mantém os filtros. Os totais e a ocupação estão na Visão geral.</p>
    </cfif>

    <cfif VARIABLES.audienceUnavailable>
        <div class="alert alert-warning" role="status">Não foi possível consultar a medição agora. Os dados estão indisponíveis; isso não significa ausência de acessos. Tente novamente após verificar a coleta.</div>
    <cfelseif NOT VARIABLES.audienceReady>
        <div class="audience-panel py-5 text-center"><i class="fa-solid fa-chart-simple fa-2x text-warning mb-3" aria-hidden="true"></i><h2 class="h5">Medição aguardando instalação</h2><p class="text-muted mb-0">A base de audiência ainda não está disponível. Após a instalação e ativação da coleta no RoadRunners, os acessos e as posições aparecerão aqui.</p></div>
    <cfelse>
        <cfif NOT audPaged OR audSection EQ "overview" OR audSection EQ "coverage">
            <cfset audStats = VARIABLES.audienceSummary/>
        </cfif>
        <cfif NOT audPaged OR audSection EQ "overview">
        <cfset audDaily = VARIABLES.audienceQueries.daily/>
        <cfset audRegions = VARIABLES.audienceQueries.regions/>
        <cfscript>
            audChartData = {"daily"=[],"regions"=[]};
            for (audChartRow in audDaily) {
                arrayAppend(audChartData.daily,{"day"=dateFormat(audChartRow.day,"yyyy-mm-dd"),
                    "pageviews"=val(audChartRow.pageviews),"opportunities"=val(audChartRow.opportunities),
                    "slot_views"=val(audChartRow.slot_views),"ad_views"=val(audChartRow.ad_views)});
            }
            for (audChartRow in audRegions) arrayAppend(audChartData.regions,{
                "audience_uf"=audChartRow.audience_uf,"active_pages"=val(audChartRow.active_pages),
                "visitors"=val(audChartRow.visitors),"opportunities"=val(audChartRow.opportunities),
                "slot_views"=val(audChartRow.slot_views),"ad_views"=val(audChartRow.ad_views)});
            audChartJson = replace(replace(replace(serializeJSON(audChartData),"<","\u003c","all"),">","\u003e","all"),"&","\u0026","all");
        </cfscript>
        <script type="application/json" id="audience-chart-data"><cfoutput>#audChartJson#</cfoutput></script>
        <cfif NOT val(audStats.active_pages)>
            <div class="alert alert-info" role="status">Nenhum acesso confirmado para estes filtros. A coleta pode estar recém-ativada ou ainda sem tráfego; não há histórico de visibilidade anterior à instrumentação.</div>
        </cfif>
        <cfinclude template="occupancy.cfm"/>
        <div class="audience-health"><cfoutput><span class="audience-pill">#encodeForHtml(VARIABLES.audienceEnvironment)# · #VARIABLES.audienceDays# dias<cfif len(VARIABLES.audienceUf)> · #encodeForHtml(VARIABLES.audienceUf)#</cfif></span><span class="audience-meta">Última recepção: #audienceDate(audStats.last_received)# · Brasília · cache de até 1 minuto</span></cfoutput></div>
        <p class="audience-reading-guide audience-meta"><strong>Cenários futuros:</strong> estimativas na aba Capacidade, condicionadas ao histórico; não são garantia de entrega.</p>
        <cfif NOT audPaged>
        <nav class="audience-nav" data-audience-tabs aria-label="Seções do relatório">
            <a href="#audience-overview">Visão geral</a><a href="#audience-regions">Regiões</a><a href="#audience-capacity">Capacidade</a><a href="#audience-positions">Posições</a><a href="#audience-content">Conteúdo</a><a href="#audience-acquisition">Origem</a><a href="#audience-campaigns">Campanha</a><a href="#audience-advertisers">Retorno aos anunciantes</a><a href="#audience-coverage">Cobertura</a>
        </nav>
        </cfif>

        <div class="audience-tab-panel" data-audience-panel id="audience-overview">
        <div class="audience-chart-grid">
            <section class="audience-panel" aria-labelledby="audience-daily-title"><h2 id="audience-daily-title" class="audience-section-title">Acessos e posições visíveis por dia</h2><p class="audience-meta">Contagens nos dias observados · horário de Brasília. Dias sem medição não são preenchidos com zeros.</p>
                <div class="audience-chart-frame" data-audience-chart hidden><canvas id="audience-daily-chart" role="img" aria-label="Evolução diária de aberturas de página e posições visíveis; valores na tabela abaixo"></canvas></div>
                <details <cfif audDaily.recordcount LT 2>open</cfif>><summary>Ver valores por dia</summary><div class="table-responsive audience-table-scroll"><table class="table table-sm"><thead><tr><th scope="col">Dia</th><th scope="col">Aberturas</th><th scope="col">Posições</th><th scope="col">Visíveis</th></tr></thead><tbody>
                    <cfoutput query="audDaily"><tr><td>#dateFormat(day,"dd/mm")#</td><td>#audienceCount(pageviews)#</td><td>#audienceCount(opportunities)#</td><td>#audienceCount(slot_views)#</td></tr></cfoutput><cfif NOT audDaily.recordcount><tr><td colspan="4">Aguardando os primeiros eventos.</td></tr></cfif>
                </tbody></table></div></details>
            </section>
            <section class="audience-panel" aria-labelledby="audience-region-title"><h2 id="audience-region-title" class="audience-section-title">Posições visíveis por UF</h2><p class="audience-meta">Até 6 UFs com mais exposições · dimensão regional selecionada no filtro.</p>
                <div class="audience-chart-frame" data-audience-chart hidden><canvas id="audience-region-chart" role="img" aria-label="Posições visíveis por UF; valores completos em Regiões"></canvas></div>
                <cfif NOT val(audStats.slot_views)><p class="audience-meta py-4">Ainda sem exposições visíveis confirmadas neste recorte.</p></cfif>
                <cfif audPaged><cfoutput><a href="#encodeForHtmlAttribute(audNavQuery & 'regions')###regioes" class="audience-meta">Ver ocupação e audiência em Regiões →</a></cfoutput>
                <cfelse><a href="#regioes" class="audience-meta">Ver ocupação e audiência em Regiões →</a></cfif>
            </section>
        </div>

        <details class="audience-panel"><summary>Como interpretar o potencial comercial</summary><div class="audience-definition-grid audience-meta">
            <p><strong>Registrada → montada → visível</strong><br>Registrar uma posição ou pedir um anúncio não prova exposição. “Visível” exige 50% da área por 1 segundo contínuo, aba ativa e imagem carregada.</p>
            <p><strong>Espaço não é anúncio</strong><br>Uma posição vazia pode ser montada e vista. Isso ajuda a medir inventário, mas não cobra créditos e não garante a entrega de uma campanha.</p>
            <p><strong>UF comercial não é origem</strong><br>A busca por SC conta para SC. Uma mesma página pode ter atividade em mais de uma UF; visitantes, sessões e páginas regionais não devem ser somados.</p>
        </div></details>
        </div>
        </cfif>

        <cfif NOT audPaged OR audSection EQ "regions">
        <div class="audience-tab-panel" data-audience-panel id="audience-regions">
            <cfinclude template="regions.cfm"/>
        </div>
        </cfif>

        <cfif NOT audPaged OR audSection EQ "capacity">
        <div class="audience-tab-panel" data-audience-panel id="audience-capacity">
            <cfif structKeyExists(VARIABLES,"audienceCapacityStatus")><cfinclude template="capacity.cfm"/>
            <cfelse><section class="audience-panel" id="capacidade"><h2 class="h5">Capacidade em exposições</h2><p class="audience-meta mb-0" role="status">A capacidade está indisponível nesta consulta; isso não significa audiência zero.</p></section></cfif>
        </div>
        </cfif>

        <cfif NOT audPaged OR audSection EQ "positions">
        <div class="audience-tab-panel" data-audience-panel id="audience-positions">
        <section class="audience-panel" id="inventario"><h2 class="h5">Inventário por posição e página</h2><p class="audience-meta">Uma posição vazia ou colapsada pode ser registrada sem renderização nem exposição. “A confirmar” indica carregamento assíncrono sem estado final recebido, não espaço comprovadamente vazio. Entrega do servidor não comprova que o anúncio apareceu na tela.</p>
            <div class="table-responsive audience-table-scroll" tabindex="0" role="region" aria-label="Inventário por posição; detalhes de entrega em cada linha"><table class="table table-sm mb-0 audience-inventory-table"><thead><tr><th scope="col">Posição / página</th><th scope="col">Registradas</th><th scope="col">Montadas</th><th scope="col">Visíveis</th><th scope="col">Anúncios</th><th scope="col">Entrega e estados</th></tr></thead><tbody>
            <cfset audInventory = VARIABLES.audienceQueries.inventory/>
            <cfoutput query="audInventory" maxrows="200"><tr>
                <td class="audience-text">#encodeForHtml(slot_key)#<div class="audience-meta">#encodeForHtml(audienceLabel(page_family))# · #encodeForHtml(audienceLabel(device_class))#</div><div class="audience-meta">#encodeForHtml(placement_key)#</div></td>
                <td>#audienceCount(opportunities)#</td><td>#audienceCount(renders)#</td><td class="text-warning">#audienceCount(slot_views)#</td>
                <td><span>#audienceCount(ad_views)# visíveis</span><div class="audience-meta">#audienceCount(ad_renders)# renderizados</div></td>
                <td><details class="audience-row-details"><summary aria-label="Ver detalhes de #encodeForHtmlAttribute(slot_key)#, #encodeForHtmlAttribute(audienceLabel(page_family))#, #encodeForHtmlAttribute(audienceLabel(device_class))#<cfif val(errors)> · #audienceCount(errors)# erros</cfif>">Ver detalhes<cfif val(errors)> · #audienceCount(errors)# erros</cfif></summary><dl class="audience-delivery-details">
                    <dt>Pedidos</dt><dd>#audienceCount(requests)#</dd><dt>Entregas</dt><dd>#audienceCount(served)#</dd><dt>Pagas</dt><dd>#audienceCount(filled_slots)#</dd><dt>Institucionais</dt><dd>#audienceCount(house_slots)#</dd><dt>Vazias</dt><dd>#audienceCount(empty_slots)#</dd><dt>A confirmar</dt><dd>#audienceCount(pending_slots)#</dd><dt>Indisponíveis</dt><dd>#audienceCount(unavailable_slots)#</dd><dt>Erros</dt><dd>#audienceCount(errors)#</dd>
                </dl></details></td>
            </tr></cfoutput>
            <cfif NOT audInventory.recordcount><tr><td colspan="6" class="text-muted">Ainda sem posições registradas neste recorte.</td></tr></cfif>
            </tbody></table></div><cfif audInventory.recordcount GT 200><p class="audience-meta mt-2 mb-0">Exibindo as 200 combinações com mais registros.<cfif NOT audPaged> Os indicadores superiores usam o período inteiro.</cfif></p></cfif>
        </section>
        </div>
        </cfif>

        <cfif NOT audPaged OR audSection EQ "content">
        <div class="audience-tab-panel" data-audience-panel id="audience-content">
        <section class="audience-panel" id="conteudo">
            <h2 class="h5">Conteúdo individual</h2>
            <p class="audience-meta">Cartão exposto exige ao menos 50% visível por 1 segundo contínuo e conta páginas distintas por conteúdo; alcance exposto conta navegadores distintos. Profundidade é o trecho da notícia alcançado na tela, não leitura comprovada. Quando a instrumentação for ativada, esses sinais editoriais começarão naquele momento, sem histórico retroativo; “—” indica ausência do novo sinal ou métrica não aplicável.</p>
            <p class="audience-meta">Abrir um vídeo não significa reproduzi-lo. A reprodução só aparece quando há evento confirmado do player. Identificadores referem-se ao conteúdo visitado, não ao anunciante.</p>
            <div class="table-responsive audience-table-scroll" tabindex="0" role="region" aria-label="Conteúdo detalhado, role horizontalmente para todas as métricas"><table class="table table-sm mb-0 audience-content-table"><thead><tr><th scope="col">Conteúdo / tipo</th><th scope="col">Cartões expostos / alcance</th><th scope="col">Aberturas / público</th><th scope="col">Vídeo</th><th scope="col">Profundidade da notícia</th><th scope="col">Uso ativo</th></tr></thead><tbody>
            <cfset audContent = VARIABLES.audienceQueries.content/>
            <cfset audContentLabels = {"news"="Notícia","video"="Vídeo","event"="Evento","profile"="Perfil"}/>
            <cfoutput query="audContent" maxrows="100"><tr>
                <td class="audience-text">#encodeForHtml(content_id)#<div class="audience-meta"><cfif structKeyExists(audContentLabels,content_type)>#encodeForHtml(audContentLabels[content_type])#<cfelse>#encodeForHtml(content_type)#</cfif></div><div class="audience-meta"><cfif len(trim(page_path))>#encodeForHtml(page_path)#<cfelse>—</cfif></div></td>
                <td><cfif val(card_views)>#audienceCount(card_views)# <cfif val(card_views) EQ 1>cartão<cfelse>cartões</cfif><div class="audience-meta">#audienceCount(exposed_visitors)# <cfif val(exposed_visitors) EQ 1>navegador<cfelse>navegadores</cfif><br>Alcance exposto</div><cfelse><span class="text-muted" title="Sinal editorial ainda ausente">—</span><div class="audience-meta">Exposição sem sinal</div></cfif></td>
                <td>#audienceCount(opens)# <cfif val(opens) EQ 1>abertura<cfelse>aberturas</cfif><div class="audience-meta">#audienceCount(pageviews)# <cfif val(pageviews) EQ 1>página<cfelse>páginas</cfif> · #audienceCount(visitors)# <cfif val(visitors) EQ 1>visitante<cfelse>visitantes</cfif> da abertura</div></td>
                <td>#audienceCount(video_starts)# <cfif val(video_starts) EQ 1>início<cfelse>inícios</cfif><div class="audience-meta">#audienceCount(video_completions)# <cfif val(video_completions) EQ 1>conclusão<cfelse>conclusões</cfif></div></td>
                <td><cfif content_type NEQ "news"><span class="text-muted" title="Não se aplica a vídeo, evento ou perfil">—</span><cfelseif val(depth_25)><div class="d-flex flex-wrap gap-2 audience-meta" aria-label="Páginas distintas que alcançaram cada trecho"><span class="text-nowrap"><strong>25%</strong> #audienceCount(depth_25)#</span><span class="text-nowrap"><strong>50%</strong> #audienceCount(depth_50)#</span><span class="text-nowrap"><strong>75%</strong> #audienceCount(depth_75)#</span><span class="text-nowrap"><strong>100%</strong> #audienceCount(depth_100)#</span></div><cfelse><span class="text-muted" title="Profundidade indisponível: ainda sem sinal editorial de progresso">—</span></cfif></td>
                <td>#audienceCount(int(val(active_ms)/60000))# min</td>
            </tr></cfoutput><cfif NOT audContent.recordcount><tr><td colspan="6" class="text-muted">Ainda sem consumo de conteúdo identificado neste recorte.</td></tr></cfif></tbody></table></div>
            <cfif audContent.recordcount GT 100><p class="audience-meta mt-2 mb-0">Exibindo os 100 conteúdos com mais páginas, aberturas ou exposições qualificadas, incluindo itens apenas expostos.</p></cfif>
        </section>
        </div>
        </cfif>

        <cfif NOT audPaged OR audSection EQ "acquisition">
        <div class="audience-tab-panel" data-audience-panel id="audience-acquisition">
        <cfif VARIABLES.audienceFamily EQ "verified">
        <section class="audience-panel" aria-labelledby="verified-entries-title">
            <h2 class="h5" id="verified-entries-title">Por onde os atletas chegaram à oferta?</h2>
            <cfif VARIABLES.audienceEnvironment EQ "prod"><p><cfoutput><a href="/portal/funil/?publico=athletes&amp;produto=selo&amp;de=#dateTimeFormat(dateAdd('d',1-VARIABLES.audienceDays,now()),'yyyy-mm-dd','America/Sao_Paulo')#&amp;ate=#dateTimeFormat(now(),'yyyy-mm-dd','America/Sao_Paulo')###journey">Ver visitas, cliques e vendas por canal no funil</a></cfoutput></p></cfif>
            <p class="audience-meta">Cada abertura de /verificado/ conta uma vez. Um navegador pode voltar por outra entrada. Aberturas sem referência registrada ficam em “Sem identificação”. A tabela abaixo deste quadro mostra o canal pelo qual a sessão começou. A aba <a href="#audience-campaigns">Campanha</a> detalha os links marcados com UTM.</p>
            <cfif structKeyExists(VARIABLES.audienceQueries,"verifiedEntries")>
                <cfset audEntries = VARIABLES.audienceQueries.verifiedEntries/>
                <div class="table-responsive"><table class="table table-sm mb-0">
                    <thead><tr><th scope="col">Entrada da oferta</th><th scope="col">Aberturas</th><th scope="col">Navegadores</th><th scope="col">Sessões</th></tr></thead>
                    <tbody><cfoutput query="audEntries"><cfif audEntries.breakdown EQ "entry"><tr><td>#encodeForHtml(entry_label)#</td><td>#audienceCount(pageviews)#</td><td>#audienceCount(visitors)#</td><td>#audienceCount(sessions)#</td></tr></cfif></cfoutput>
                    <cfif NOT audEntries.recordcount><tr><td colspan="4">Nenhuma abertura registrada no período selecionado.</td></tr></cfif></tbody>
                </table></div>
                <cfif listFind(valueList(audEntries.breakdown),"host")>
                    <h3 class="h6 mt-4">Sites de origem da sessão</h3>
                    <p class="audience-meta">Até 25 domínios informados pelo navegador, ordenados pelas aberturas da oferta.</p>
                    <div class="table-responsive"><table class="table table-sm mb-0">
                        <thead><tr><th scope="col">Domínio</th><th scope="col">Aberturas</th><th scope="col">Navegadores</th><th scope="col">Sessões</th></tr></thead>
                        <tbody><cfoutput query="audEntries"><cfif audEntries.breakdown EQ "host"><tr><td>#encodeForHtml(entry_label)#</td><td>#audienceCount(pageviews)#</td><td>#audienceCount(visitors)#</td><td>#audienceCount(sessions)#</td></tr></cfif></cfoutput></tbody>
                    </table></div>
                </cfif>
            <cfelse><p class="audience-meta" role="status">Não foi possível consultar as entradas da oferta agora.</p></cfif>
        </section>
        </cfif>
        <section class="audience-panel" id="aquisicao"><h2 class="h5">De onde vem o público?</h2>
            <p class="audience-meta">Uma linha por origem, reunindo todos os meios, campanhas e links. Visitantes e sessões são contados uma vez por origem no recorte. Sessão qualificada: 30 segundos ativos ou duas páginas distintas. Um visitante pode aparecer em origens diferentes.</p>
            <div class="table-responsive audience-table-scroll" tabindex="0" role="region" aria-label="Audiência consolidada por origem"><table class="table table-sm"><thead><tr><th scope="col">Origem</th><th scope="col">Público</th><th scope="col">Sessões / qualificadas</th><th scope="col">Uso ativo</th></tr></thead><tbody>
            <cfset audOrigins = VARIABLES.audienceQueries.origins/>
            <cfoutput query="audOrigins" maxrows="100"><tr><td class="audience-text">#encodeForHtml(source)#</td><td>#audienceCount(visitors)# visitantes<div class="audience-meta">#audienceCount(active_pages)# páginas com atividade</div></td><td>#audienceCount(sessions)# sessões<div class="audience-meta">#audienceCount(engaged_sessions)# qualificadas · #audienceRate(engaged_sessions,sessions)#</div></td><td>#audienceCount(int(val(active_ms)/60000))# min</td></tr></cfoutput>
            <cfif NOT audOrigins.recordcount><tr><td colspan="4" class="text-muted">Ainda sem origens identificadas neste recorte.</td></tr></cfif>
            </tbody></table></div>
            <cfif audOrigins.recordcount GT 100><p class="audience-meta">Exibindo as 100 origens com mais páginas.</p></cfif>
        </section>
        </div>
        </cfif>

        <cfif NOT audPaged OR audSection EQ "campaigns">
        <div class="audience-tab-panel" data-audience-panel id="audience-campaigns">
        <section class="audience-panel" id="campanhas"><h2 class="h5">Campanhas e links</h2><p class="audience-meta">Compare “Ache sua corrida” e “Monte seu histórico” por campanha e variante UTM. Sessão qualificada: 30 segundos ativos ou duas páginas distintas neste recorte. Sem gasto importado, não há custo de aquisição calculado.</p><div class="table-responsive audience-table-scroll" tabindex="0" role="region" aria-label="Aquisição por origem e campanha"><table class="table table-sm"><thead><tr><th scope="col">Origem / meio</th><th scope="col">Campanha / variante</th><th scope="col">Público</th><th scope="col">Sessões / qualificadas</th><th scope="col">Uso ativo</th></tr></thead><tbody>
            <cfset audAcquisition = VARIABLES.audienceQueries.acquisition/><cfoutput query="audAcquisition" maxrows="100"><tr><td class="audience-text">#encodeForHtml(source)#<div class="audience-meta">#encodeForHtml(medium)#</div></td><td class="audience-text"><cfif len(trim(campaign))>#encodeForHtml(campaign)#<cfelse>Sem campanha</cfif><div class="audience-meta">Criativo / variante: <cfif len(trim(creative))>#encodeForHtml(creative)#<cfelse>—</cfif></div></td><td>#audienceCount(visitors)# visitantes<div class="audience-meta">#audienceCount(active_pages)# páginas com atividade</div></td><td>#audienceCount(sessions)# sessões<div class="audience-meta">#audienceCount(engaged_sessions)# qualificadas · #audienceRate(engaged_sessions,sessions)#</div></td><td>#audienceCount(int(val(active_ms)/60000))# min</td></tr></cfoutput><cfif NOT audAcquisition.recordcount><tr><td colspan="5" class="text-muted">Ainda sem sessões identificadas neste recorte.</td></tr></cfif></tbody></table></div><cfif audAcquisition.recordcount GT 100><p class="audience-meta">Exibindo as 100 combinações com mais páginas.</p></cfif></section>

        <cfif structKeyExists(VARIABLES,"audienceLiveUnavailable")><cfinclude template="live_journey.cfm"/></cfif>
        </div>
        </cfif>

        <cfif NOT audPaged OR audSection EQ "advertisers">
        <div class="audience-tab-panel" data-audience-panel id="audience-advertisers">
            <cfinclude template="advertiser_acquisition.cfm"/>
        </div>
        </cfif>

        <cfif NOT audPaged OR audSection EQ "coverage">
        <div class="audience-tab-panel" data-audience-panel id="audience-coverage">
        <section class="audience-panel" id="cobertura"><h2 class="h5">Cobertura observada</h2><p class="audience-meta">Mostra somente as famílias que enviaram eventos. A ausência de uma família pode indicar falta de acesso ou instrumentação; não comprova audiência zero. Totais sem amostragem de linhas.</p><div class="table-responsive"><table class="table table-sm"><thead><tr><th>Página</th><th>Páginas vistas</th><th>Páginas com posições</th><th>Posições</th><th>Visíveis</th><th>Última recepção</th></tr></thead><tbody>
            <cfset audCoverage = VARIABLES.audienceQueries.coverage/><cfoutput query="audCoverage"><tr><td>#encodeForHtml(audienceLabel(page_family))#</td><td>#audienceCount(pageviews)#</td><td>#audienceCount(pages_with_slots)#</td><td>#audienceCount(opportunities)#</td><td>#audienceCount(slot_views)#</td><td>#audienceDate(last_received)#</td></tr></cfoutput><cfif NOT audCoverage.recordcount><tr><td colspan="6" class="text-muted">Sem cobertura observada no recorte.</td></tr></cfif></tbody></table></div>
            <cfinclude template="coverage_paths.cfm"/>
            <p class="audience-meta mb-0">Visitantes são estimados por navegador. Sessões com uso qualificado atingem 30 segundos ativos ou duas páginas distintas no recorte. Bloqueios, opt-out e falhas de coleta limitam a cobertura. Cliques faturáveis e consumo de créditos permanecem no painel de campanhas.</p>
            <p class="audience-meta mt-2 mb-0"><cfoutput>Primeiro evento no recorte: #audienceDate(audStats.first_event)# · #audienceCount(audStats.unknown_location)# aberturas sem UF de acesso; #audienceCount(audStats.unknown_market)# sem UF comercial. Política para eventos detalhados: 90 dias; o cumprimento depende da rotina e do estado operacional abaixo. Não há reconstrução de exposições anteriores à ativação.</cfoutput></p>
            <div class="audience-note audience-meta mt-3" role="status">
                <strong>Política de retenção: 90 dias · operação da base inteira</strong><br>
                <cfswitch expression="#VARIABLES.audienceRetention.state#">
                    <cfcase value="not_installed">Retenção ainda não instalada. É necessário instalar e agendar a rotina antes da coleta pública.</cfcase>
                    <cfcase value="never">Rotina instalada, ainda sem execução confirmada.</cfcase>
                    <cfcase value="ok">Em dia: última execução concluída. A agenda horária prevê tolerância de até 1 hora, sem fila.</cfcase>
                    <cfcase value="stale">Atenção: última execução bem-sucedida há mais de 2 horas. Verifique a agenda.</cfcase>
                    <cfcase value="backlog">Atenção: ainda há eventos vencidos aguardando os próximos lotes de exclusão.</cfcase>
                    <cfcase value="error">A rotina informou erro. A retenção exige intervenção operacional.</cfcase>
                    <cfdefaultcase>Não foi possível verificar a retenção agora; isso não indica execução bem-sucedida.</cfdefaultcase>
                </cfswitch>
                <cfif isDate(VARIABLES.audienceRetention.lastSuccess)><cfoutput> Último sucesso: #audienceDate(VARIABLES.audienceRetention.lastSuccess)# · Brasília.</cfoutput></cfif>
            </div>
        </section>
        </div>
        </cfif>
    </cfif>
</div>
