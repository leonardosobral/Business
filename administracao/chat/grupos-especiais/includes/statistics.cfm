<cfif NOT structKeyExists(VARIABLES,"requireAdminAllowed") OR NOT VARIABLES.requireAdminAllowed OR NOT structKeyExists(VARIABLES,"specialGroups")>
    <cfheader statuscode="403"/><cfabort/>
</cfif>
<cfscript>
function sgNumber(required numeric amount) {
    return replace(numberFormat(arguments.amount,"_,___"),",",".","all");
}
function sgRate(required numeric numerator, required numeric denominator) {
    if (!arguments.denominator) return "—";
    return replace(numberFormat(100*arguments.numerator/arguments.denominator,"0.0"),".",",") & "%";
}
function sgStatisticsUrl(required numeric page) {
    return "?aba=estatisticas&grupo=" & VARIABLES.sgFilterGroup & "&periodo=" & VARIABLES.sgPeriod &
           "&origem=" & VARIABLES.sgSource & "&pagina=" & arguments.page & "##publicacoes";
}
sgGroupParam=structKeyExists(URL,"grupo") ? trim(URL.grupo & "") : "0";
sgFilterGroup=0;
for (sgCommunity in specialGroups) {
    if (!compare(sgGroupParam,sgCommunity.id_chat_grupo & "")) sgFilterGroup=val(sgCommunity.id_chat_grupo);
}
sgValidGroup=!compare(sgGroupParam,"0") OR sgFilterGroup GT 0;
sgPeriod=structKeyExists(URL,"periodo") && listFind("7,30,90,all",URL.periodo & "") ? URL.periodo : "30";
sgSource=structKeyExists(URL,"origem") && listFind("todas,medidas,estimadas",URL.origem & "") ? URL.origem : "todas";
sgPage=structKeyExists(URL,"pagina") && reFind("^[1-9][0-9]{0,6}$",URL.pagina & "") ? val(URL.pagina) : 1;
sgSize=12;
sgRows=queryNew("");
sgQueryFailed=false;
sgInstalled=false;
if (specialGroupsReady && sgValidGroup) {
    try {
        // No message text or viewer identities leave the database. Aggregate each child table
        // independently so that a post with several links and reactions is counted only once.
        sgSchema=queryExecute("
            SELECT to_regclass('public.tb_chat_grupo_mensagem_publico') IS NOT NULL
               AND to_regclass('public.tb_chat_grupo_mensagem_visualizacao') IS NOT NULL AS installed
        ",{},{datasource="runner_dba",timeout=3});
        sgInstalled=sgSchema.installed[1];
        // During a rolling deployment the administrative portal can serve the existing
        // read markers without installing schema objects or writing on a GET.
        sgRecorded="
            post_audience AS (SELECT * FROM public.tb_chat_grupo_mensagem_publico),
            post_views AS (SELECT id_chat_grupo_mensagem,primeira_em FROM public.tb_chat_grupo_mensagem_visualizacao)
        ";
        sgLegacy="
            post_audience AS (
                SELECT m.id_chat_grupo_mensagem,count(gm.id_usuario) AS participantes,localtimestamp AS capturado_em,
                       count(gm.id_usuario) FILTER (WHERE gm.ultima_mensagem_lida_id>=m.id_chat_grupo_mensagem
                                                    AND gm.ultima_leitura_em>=m.created_at) AS leituras_estimadas
                FROM public.tb_chat_grupo_mensagem m
                LEFT JOIN public.tb_chat_grupo_membro gm
                  ON gm.id_chat_grupo=m.id_chat_grupo AND gm.id_usuario<>m.id_remetente
                 AND gm.status='active' AND coalesce(gm.elegibilidade_status,'eligible')='eligible'
                 AND NOT coalesce(gm.bloqueado_moderacao,false)
                 AND coalesce(gm.aprovado_em,gm.created_at)<=m.created_at
                WHERE m.tipo='text' AND m.removida_em IS NULL
                  AND (:group_id=0 OR m.id_chat_grupo=:group_id)
                  AND (:period_days=0 OR m.created_at>=localtimestamp-:period_days * interval '1 day')
                GROUP BY m.id_chat_grupo_mensagem
            ),
            post_views AS (SELECT CAST(NULL AS bigint) AS id_chat_grupo_mensagem,localtimestamp AS primeira_em WHERE false)
        ";
        sgRows=queryExecute("WITH " & (sgInstalled ? sgRecorded : sgLegacy) & ",
            posts AS (
                SELECT m.id_chat_grupo_mensagem AS message_id,m.id_chat_grupo AS group_id,
                       g.nome AS community,g.modo AS mode,m.created_at AS sent_at,
                       p.capturado_em AS captured_at,p.participantes AS audience,
                       CASE WHEN p.leituras_estimadas IS NULL THEN 1 ELSE 0 END AS measured,
                       coalesce(p.leituras_estimadas,v.unique_views) AS reach,
                       v.v1,v.v24,v.v48,v.v168,
                       extract(epoch FROM (localtimestamp-m.created_at))/3600 AS hours_old,
                       (SELECT count(*) FROM public.tb_chat_mensagem_reacao r
                        WHERE r.id_chat_grupo_mensagem=m.id_chat_grupo_mensagem
                          AND r.id_usuario<>m.id_remetente) AS reactions,
                       l.links,l.clicks
                FROM post_audience p
                JOIN public.tb_chat_grupo_mensagem m USING (id_chat_grupo_mensagem)
                JOIN public.tb_chat_grupo g ON g.id_chat_grupo=m.id_chat_grupo
                CROSS JOIN LATERAL (
                    SELECT count(*) AS unique_views,
                           count(*) FILTER (WHERE primeira_em<=m.created_at+interval '1 hour') AS v1,
                           count(*) FILTER (WHERE primeira_em<=m.created_at+interval '24 hours') AS v24,
                           count(*) FILTER (WHERE primeira_em<=m.created_at+interval '48 hours') AS v48,
                           count(*) FILTER (WHERE primeira_em<=m.created_at+interval '7 days') AS v168
                    FROM post_views v
                    WHERE v.id_chat_grupo_mensagem=m.id_chat_grupo_mensagem AND p.leituras_estimadas IS NULL
                ) v
                CROSS JOIN LATERAL (
                    SELECT count(*) AS links,coalesce(sum(total_cliques),0) AS clicks
                    FROM public.tb_chat_grupo_mensagem_link l
                    WHERE l.id_chat_grupo_mensagem=m.id_chat_grupo_mensagem AND g.modo='channel'
                ) l
                WHERE m.tipo='text' AND m.removida_em IS NULL
                  AND (:group_id=0 OR m.id_chat_grupo=:group_id)
                  AND (:period_days=0 OR m.created_at>=localtimestamp-:period_days * interval '1 day')
                  AND (:source_type='todas' OR (:source_type='medidas')=(p.leituras_estimadas IS NULL))
            ), totals AS (
                SELECT posts.*,row_number() OVER (ORDER BY sent_at DESC,message_id DESC) AS position_num,
                       count(*) OVER () AS total_messages,
                       sum(measured) OVER () AS measured_messages,
                       sum(CASE WHEN measured=1 THEN reach ELSE 0 END) OVER () AS total_views,
                       sum(CASE WHEN measured=0 THEN reach ELSE 0 END) OVER () AS total_estimated,
                       sum(reactions) OVER () AS total_reactions,sum(clicks) OVER () AS total_clicks,
                       sum(links) OVER () AS total_links
                FROM posts
            )
            SELECT * FROM totals
            WHERE position_num>least(:page_offset,((total_messages-1)/:page_size)*:page_size)
            ORDER BY position_num LIMIT :page_size
        ",{
            group_id={value=sgFilterGroup,cfsqltype="cf_sql_bigint"},
            period_days={value=val(sgPeriod),cfsqltype="cf_sql_integer"},
            source_type={value=sgSource,cfsqltype="cf_sql_varchar"},
            page_offset={value=(sgPage-1)*sgSize,cfsqltype="cf_sql_integer"},
            page_size={value=sgSize,cfsqltype="cf_sql_integer"}
        },{datasource="runner_dba",timeout=12});
    } catch (any sgStatsError) {
        sgQueryFailed=true;
        writeLog(file="application",type="error",text="Falha nas estatísticas de comunidades (#sgStatsError.type#).");
    }
}
sgTotal=sgRows.recordCount ? val(sgRows.total_messages[1]) : 0;
sgPages=max(1,ceiling(sgTotal/sgSize));
sgPage=min(sgPage,sgPages);
</cfscript>
<section class="sg-report" aria-labelledby="sg-heading">
  <div class="sg-heading">
    <div><h2 id="sg-heading">Alcance das mensagens</h2><p>Selecione uma publicação para ver as interações e a evolução do alcance.</p></div>
    <a class="sg-info-link" href="#metodo">Como medimos</a>
  </div>
  <form class="sg-filters" action="./" method="get">
    <input type="hidden" name="aba" value="estatisticas"/>
    <label>Comunidade
      <select class="form-select" name="grupo">
        <option value="0">Todos os grupos e canais</option>
        <cfloop array="#specialGroups#" item="sgOption">
          <cfoutput><option value="#val(sgOption.id_chat_grupo)#" <cfif sgFilterGroup EQ sgOption.id_chat_grupo>selected</cfif>>#sgOption.modo EQ "channel" ? "Canal" : "Grupo"# · #encodeForHtml(sgOption.nome)#</option></cfoutput>
        </cfloop>
      </select>
    </label>
    <label>Data de envio
      <select class="form-select" name="periodo">
        <cfloop list="7,30,90,all" index="sgDays">
          <cfoutput><option value="#sgDays#" <cfif sgPeriod EQ sgDays>selected</cfif>>#sgDays EQ "all" ? "Todo o período" : "Últimos " & sgDays & " dias"#</option></cfoutput>
        </cfloop>
      </select>
    </label>
    <label>Medição
      <select class="form-select" name="origem">
        <option value="todas">Todas</option>
        <option value="medidas" <cfif sgSource EQ "medidas">selected</cfif>>Visualizações na tela</option>
        <option value="estimadas" <cfif sgSource EQ "estimadas">selected</cfif>>Estimativas históricas</option>
      </select>
    </label>
    <button type="submit" class="btn btn-warning">Aplicar filtros</button>
  </form>
  <cfif NOT sgInstalled AND NOT sgQueryFailed AND specialGroupsReady AND sgValidGroup>
    <p class="cm-note mb-3" role="status">A coleta de visualizações na tela aguarda a instalação no banco de dados. Por enquanto, as estimativas são recalculadas a cada consulta.</p>
  </cfif>
  <cfif NOT specialGroupsReady OR sgQueryFailed>
    <div class="sg-empty" role="alert">Não foi possível consultar as estatísticas. Tente novamente em alguns instantes.</div>
  <cfelseif NOT sgValidGroup>
    <div class="sg-empty" role="alert">Comunidade indisponível. <a href="?aba=estatisticas">Ver todas as comunidades</a></div>
  <cfelseif NOT sgTotal>
    <div class="sg-empty" role="status">
      <strong>Nenhuma mensagem neste recorte</strong>
      <p>Experimente outro período ou tipo de medição.</p>
      <cfoutput><a href="?aba=estatisticas&amp;grupo=#sgFilterGroup#&amp;periodo=all">Ver todo o histórico</a></cfoutput>
    </div>
  <cfelse>
    <cfset sgMeasured=val(sgRows.measured_messages[1])/>
    <cfset sgHistoric=sgTotal-sgMeasured/>
    <div class="sg-kpis">
      <cfoutput>
        <div><span>Visualizações na tela</span><strong>#sgMeasured ? sgNumber(sgRows.total_views[1]) : "—"#</strong><small>#sgMeasured ? sgNumber(sgMeasured) & (sgMeasured EQ 1 ? " mensagem medida" : " mensagens medidas") : "Sem mensagens medidas"#</small></div>
        <div><span>Leituras estimadas</span><strong>#sgHistoric ? sgNumber(sgRows.total_estimated[1]) : "—"#</strong><small>#sgHistoric ? sgNumber(sgHistoric) & (sgHistoric EQ 1 ? " mensagem anterior" : " mensagens anteriores") : "Sem mensagens anteriores"#</small></div>
        <div><span>Reações</span><strong>#sgNumber(sgRows.total_reactions[1])#</strong><small>Sem as do próprio autor</small></div>
        <div><span>Cliques em links</span><strong>#sgRows.total_links[1] ? sgNumber(sgRows.total_clicks[1]) : "—"#</strong><small>#sgRows.total_links[1] ? "Inclui cliques repetidos" : "Sem links rastreados"#</small></div>
      </cfoutput>
    </div>
    <p class="sg-note">Cada pessoa conta uma vez por mensagem. Se vir duas mensagens, soma duas visualizações.</p>
    <section class="sg-posts" id="publicacoes" aria-labelledby="sg-posts-heading">
      <div class="sg-heading"><h3 id="sg-posts-heading">Publicações <cfoutput><span>#sgNumber(sgTotal)#</span></cfoutput></h3><span>Mais recentes primeiro</span></div>
      <div class="sg-grid sg-cols" aria-hidden="true"><span>Comunidade e envio</span><span>Público</span><span>Alcance</span><span>Reações</span><span>Cliques</span></div>
      <cfoutput query="sgRows">
        <cfset sgIsMeasured=val(sgRows.measured) EQ 1/>
        <cfset sgPercent=sgRows.audience GT 0 ? min(100,round(sgRows.reach*10000/sgRows.audience)/100) : 0/>
        <details class="sg-post">
          <summary class="sg-grid">
            <span class="sg-post-name">
              <strong>#encodeForHtml(sgRows.community)#</strong>
              <small>#sgRows.mode EQ "channel" ? "Canal" : "Grupo"# · #dateTimeFormat(sgRows.sent_at,"dd/mm/yyyy HH:nn")# · ###sgRows.message_id#</small>
            </span>
            <span class="sg-count"><small>Público</small>#sgNumber(sgRows.audience)#</span>
            <span class="sg-reach <cfif sgIsMeasured>sg-measured</cfif>">
              <span><strong>#sgNumber(sgRows.reach)#</strong> #sgIsMeasured ? "na tela" : "estimado"# <b>#sgRate(sgRows.reach,sgRows.audience)#</b></span>
              <span class="sg-meter" aria-hidden="true"><span style="width:#sgPercent#%"></span></span>
            </span>
            <span class="sg-count"><small>Reações</small>#sgNumber(sgRows.reactions)#</span>
            <span class="sg-count"><small>Cliques</small>#sgRows.links ? sgNumber(sgRows.clicks) : "—"#</span>
            <i class="fa-solid fa-chevron-down" aria-hidden="true"></i>
          </summary>
          <div class="sg-detail">
            <cfif sgIsMeasured>
              <h4>Visualizações acumuladas desde o envio</h4>
              <ol class="sg-windows">
                <cfloop list="1,24,48,168" index="sgHour">
                  <cfset sgWindowCount=sgRows["v" & sgHour][sgRows.currentRow]/>
                  <li><span>#sgHour EQ "168" ? "7 dias" : sgHour & " h"#</span>
                  <cfif sgRows.hours_old GTE val(sgHour)>
                    <strong>#sgNumber(sgWindowCount)#</strong><small>#sgRate(sgWindowCount,sgRows.audience)# do público</small>
                  <cfelse>
                    <strong>—</strong><small>Em andamento</small>
                  </cfif></li>
                </cfloop>
              </ol>
            <cfelse>
              <p>Estimativa calculada em #dateTimeFormat(sgRows.captured_at,"dd/mm/yyyy")# com os marcadores de leitura. Não há registro de exibição na tela nem evolução por hora para esta mensagem.</p>
            </cfif>
            <div class="sg-breakdown">
              <span>Taxa de reação <strong>#sgRate(sgRows.reactions,sgRows.audience)#</strong></span>
              <cfif sgRows.links>
                <span>Links rastreados <strong>#sgNumber(sgRows.links)#</strong></span>
                <span>Taxa de cliques<cfif NOT sgIsMeasured> estimada</cfif> <strong>#sgRate(sgRows.clicks,sgRows.reach)#</strong></span>
              </cfif>
              <a href="https://roadrunners.run/mensagens/#sgRows.mode EQ 'channel' ? 'canais' : 'grupos'#/?grupo=#sgRows.group_id#&amp;mensagem=#sgRows.message_id#" rel="noopener" target="_blank">Abrir mensagem <i class="fa-solid fa-arrow-up-right-from-square" aria-hidden="true"></i></a>
            </div>
          </div>
        </details>
      </cfoutput>
      <cfif sgPages GT 1>
        <nav class="sg-pages" aria-label="Páginas de publicações">
          <cfoutput>
            <cfif sgPage GT 1><a rel="prev" href="#encodeForHtmlAttribute(sgStatisticsUrl(sgPage-1))#">Anterior</a><cfelse><span>Anterior</span></cfif>
            <span>Página #sgPage# de #sgPages#</span>
            <cfif sgPage LT sgPages><a rel="next" href="#encodeForHtmlAttribute(sgStatisticsUrl(sgPage+1))#">Próxima</a><cfelse><span>Próxima</span></cfif>
          </cfoutput>
        </nav>
      </cfif>
    </section>
  </cfif>
  <details class="sg-method" id="metodo">
    <summary>Como medimos o alcance</summary>
    <p><strong>Visualizações na tela.</strong> No chat web, ao menos metade da mensagem precisa ficar visível por um segundo contínuo com a aba ativa. Para mensagens mais altas que a área de conversa, usamos metade da área disponível. O total respeita as preferências de privacidade e não garante que a pessoa leu o texto.</p>
    <p><strong>Estimativas históricas.</strong> Abrir a conversa pode avançar o marcador de leitura até a mensagem mais recente. Usamos os marcadores disponíveis na data do cálculo. Saídas e reentradas podem afetar a estimativa.</p>
    <p><strong>Público e alcance.</strong> O público considera os membros ativos e elegíveis no envio, inclusive os que silenciaram a conversa. Para mensagens anteriores, reconstruímos esse público pelos vínculos disponíveis. Excluímos o autor. O percentual de alcance divide as visualizações ou leituras estimadas pelo público.</p>
    <p><strong>Interações.</strong> A taxa de reação divide as reações atuais pelo público. A taxa de cliques divide os cliques nos links rastreados de canais pelo alcance da mensagem e pode superar 100% por incluir repetições. Um traço indica que não há base para o cálculo.</p>
  </details>
</section>
