-- Calendário 2025 a 2027 · triagem de possíveis fichas duplicadas no Brasil
-- Somente ativos no mesmo dia final. Repetição de um nome em anos diferentes não produz um par.
-- A primeira faixa de prioridade inclui pares indicados para conferência. Não há fusão automática.
-- Comparar anos escritos, ordinais de edição, etapa, modalidade e distâncias separadamente.
-- Links só entram como indícios. Preservar parâmetros funcionais e fragmentos, sem exibir as URLs.
-- Descartes do RunnerHub ficam separados. Contagens de pares não são quantidades de eventos a excluir.
-- Decisões anteriores entram como sinal independente quando as duas fichas ainda estão ativas no mesmo dia.
-- Execução 495 só conta decisões expressas. A 502 e a 589 exigem validação da auditoria correspondente.
-- Nunca considerar uma decisão do estudo como descarte no RunnerHub. Conferir novos volumes e vínculos.
WITH decisoes AS MATERIALIZED (
 SELECT r.id AS execucao,
        coalesce(x->>'principal',x->>'manter')::integer AS principal,
        (x->>'reserva')::integer AS reserva,
        CASE WHEN r.id=495 THEN CASE WHEN x->>'principal'=x->>'evento_a' THEN (x->>'total_a')::integer ELSE (x->>'total_b')::integer END
             WHEN r.id=502 THEN (x->>'iguais')::integer ELSE (x->>'principal_n')::integer END AS principal_n,
        CASE WHEN r.id=502 THEN (x->>'iguais')::integer ELSE (x->>'retirar')::integer END AS reserva_n
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') x
 WHERE r.id IN (495,502,589) AND r.frozen AND NOT r.truncated AND r.status='ok'
   AND r.cell_version=1 AND c.version=r.cell_version AND NOT c.archived AND r.sql_text=trim(c.content)
   AND ((r.id=495 AND r.cell_id=511 AND r.row_count=51 AND x->>'decisao'='contar_uma_vez')
     OR (r.id=502 AND r.cell_id=519 AND r.row_count=3 AND x->>'confere'='true' AND x->>'cenario_conclusoes'='6858431')
     OR (r.id=589 AND r.cell_id=554 AND r.row_count=2 AND x->>'confere'='true'))
), historico AS MATERIALIZED (
 SELECT least(principal,reserva) AS id_a,greatest(principal,reserva) AS id_b,execucao,principal,reserva,principal_n,reserva_n
 FROM decisoes WHERE principal IS NOT NULL AND reserva IS NOT NULL AND principal<>reserva
), janela AS (
 SELECT DATE '2025-01-01' AS inicio, DATE '2028-01-01' AS fim
), origem AS MATERIALIZED (
 SELECT e.id_evento AS id,e.data_inicial AS inicio,e.data_final AS dia,
        extract(year FROM e.data_final)::integer AS ano,e.nome_evento AS nome,
        e.cidade,upper(trim(e.estado)) AS uf, nullif(e.cod_cidade,0) AS ibge,nullif(e.id_localidade,0) AS local_bi,
        nullif(e.id_agrega_evento,0) AS grupo,lower(trim(e.tipo_corrida)) AS tipo,
        lower(trim(coalesce(e.status_evento,''))) AS situacao,
        translate(upper(e.nome_evento),'ÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇÑ','AAAAAEEEEIIIIOOOOOUUUUCN') AS texto,
        trim(regexp_replace(translate(upper(e.cidade),'ÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇÑ','AAAAAEEEEIIIIOOOOOUUUUCN'),'[^A-Z0-9]+',' ','g')) AS municipio,
        nullif(upper(trim(e.organizador)),'') AS organizador,
        nullif(trim(e.url_inscricao),'') AS insc, nullif(trim(e.url_hotsite),'') AS site,
        coalesce(nullif(trim(e.url_resultado),''),nullif(trim(e.url_wiclax),'')) AS resultado
 FROM public.tb_evento_corridas e CROSS JOIN janela j
 WHERE e.ativo IS TRUE AND e.pais='BR' AND e.data_final>=j.inicio AND e.data_final<j.fim
), sem_ano AS MATERIALIZED (
 SELECT o.*,substring(texto FROM '\m20[0-9]{2}\M') AS ano_escrito,
        trim(regexp_replace(texto,'\m20[0-9]{2}\M',' ','g')) AS titulo,
        trim(regexp_replace(texto,'[^A-Z0-9]+',' ','g')) AS inteiro
 FROM origem o
), rotulos AS MATERIALIZED (
 SELECT a.*,
  substring(titulo FROM '^[ ]*([0-9]{1,3})[ ]*[ªº°](?![ ]*(ETAPA|FASE|PROVA DO CIRCUITO)\M)') AS edicao,
  trim(regexp_replace(regexp_replace(regexp_replace(titulo,'\m[0-9]{1,3}[ ]*[ªº°]?[ ]*EDICAO\M',' ','g'),'^[ ]*[0-9]{1,3}[ ]*[ªº°](?![ ]*(ETAPA|FASE|PROVA DO CIRCUITO)\M)',' '),'[^A-Z0-9]+',' ','g')) AS nome_limpo
 FROM sem_ano a
), normalizados AS MATERIALIZED (
 SELECT r.*,
  CASE WHEN length(municipio)>0 AND right(nome_limpo,length(municipio)+1)=' '||municipio THEN left(nome_limpo,-length(municipio)-1)
       WHEN length(municipio)>0 AND right(nome_limpo,length(municipio)+4)=' '||municipio||' '||uf THEN left(nome_limpo,-length(municipio)-4)
       ELSE nome_limpo END AS sem_local,
  substring(nome_limpo FROM '\m((?:[0-9]{1,3} )?(?:ETAPA|FASE|STAGE)(?: [A-Z0-9]+){0,3})\M') AS etapa,
  substring(nome_limpo FROM '\m(KIDS|INFANTIL|CAMINHADA|TRAIL|REVEZAMENTO|BIKE|MTB|VIRTUAL|CANICROSS|CICLISMO|AQUATHLON|TRIATHLON|DUATHLON|MOUNTAIN BIKE)\M') AS variante,
  substring(nome_limpo FROM '\m([0-9]{1,3} ?(?:KM|K|MILHAS?|METROS?))\M') AS distancia_nome
 FROM rotulos r
), eventos AS MATERIALIZED (
 SELECT n.*,nullif(replace(sem_local,' ',''),'') AS compacto,
  nullif(trim(regexp_replace(sem_local,'\m(?:[0-9]{1,3} )?(ETAPA|FASE|STAGE)\M.*$','')),'') AS circuito,
  nullif(trim(regexp_replace(regexp_replace(sem_local,'\m(?:[0-9]{1,3} ?(?:KM|K|MILHAS?|METROS?)|KIDS|INFANTIL|CAMINHADA|TRAIL|REVEZAMENTO|BIKE|MTB|VIRTUAL|CANICROSS|CICLISMO)\M',' ','g'),' +',' ','g')),'') AS familia
 FROM normalizados n
), urls AS (
 SELECT id,dia,'inscricao' AS sinal,insc AS url FROM eventos WHERE insc IS NOT NULL
 UNION ALL SELECT id,dia,'site',site FROM eventos WHERE site IS NOT NULL
 UNION ALL SELECT id,dia,'resultado',resultado FROM eventos WHERE resultado IS NOT NULL
), links AS MATERIALIZED (
 SELECT id,dia,sinal,regexp_replace(regexp_replace(regexp_replace(url,'^https?://(www\.)?','','i'),'[?&](utm_[a-z_]+|fbclid|gclid)=.*$','','i'),'/+$','') AS chave
 FROM urls WHERE url ~* '^https?://[^/[:space:]]+/[^[:space:]]+'
), chaves AS MATERIALIZED (
 SELECT id,dia,'nome' AS sinal,compacto AS chave FROM eventos WHERE length(compacto)>=5
 UNION ALL SELECT id,dia,'nome_completo',nome_limpo FROM eventos WHERE length(nome_limpo)>=5
 UNION ALL SELECT id,dia,'etapa',circuito FROM eventos WHERE length(circuito)>=12
 UNION ALL SELECT id,dia,'variante',familia FROM eventos WHERE length(familia)>=12
 UNION ALL SELECT id,dia,'agregador',grupo::text FROM eventos WHERE grupo>0
 UNION ALL SELECT id,dia,sinal,chave FROM links WHERE chave LIKE '%/_%'
), combinacoes AS (
 SELECT a.id AS id_a,b.id AS id_b,a.sinal
 FROM chaves a JOIN chaves b ON a.dia=b.dia AND a.sinal=b.sinal AND a.chave=b.chave AND a.id<b.id
 UNION ALL
 SELECT a.id,b.id,'estudo'
 FROM historico h JOIN eventos a ON a.id=h.id_a JOIN eventos b ON b.id=h.id_b AND b.dia=a.dia
 UNION ALL
 SELECT a.id,b.id,'indicado'
 FROM eventos a JOIN eventos b ON a.dia=b.dia
 WHERE (a.id=45203 AND b.id=59627) OR (a.id=50576 AND b.id=59916)
), sinais AS MATERIALIZED (
 SELECT id_a,id_b,
  bool_or(sinal='estudo') AS no_estudo,bool_or(sinal='indicado') AS indicado,bool_or(sinal IN ('nome','nome_completo')) AS nome_igual,
  bool_or(sinal='etapa') AS mesmo_circuito,bool_or(sinal='variante') AS mesma_familia,
  bool_or(sinal='inscricao') AS inscricao_igual,bool_or(sinal='site') AS site_igual,
  bool_or(sinal='resultado') AS resultado_igual,bool_or(sinal='agregador') AS grupo_igual
 FROM combinacoes GROUP BY id_a,id_b
), comparacao AS (
 SELECT s.*,a.dia,a.ano,
  coalesce(a.uf=b.uf AND a.uf<>'' AND a.municipio=b.municipio AND a.municipio<>'',false) AS cidade_igual,
  coalesce(a.ibge=b.ibge AND a.ibge>0,false) AS ibge_igual,
  coalesce(a.local_bi=b.local_bi AND a.local_bi>0,false) AS bi_igual,
  coalesce(a.uf=b.uf AND a.uf<>'',false) AS uf_igual,
  nullif(a.municipio,'') IS NULL OR nullif(b.municipio,'') IS NULL AS cidade_ausente,
  a.etapa IS DISTINCT FROM b.etapa AS etapa_difere, a.variante IS DISTINCT FROM b.variante AS variante_difere
 FROM sinais s JOIN eventos a ON a.id=s.id_a JOIN eventos b ON b.id=s.id_b
), candidatos AS MATERIALIZED (
 SELECT c.*,EXISTS(SELECT 1 FROM public.tb_evento_duplicidade_descartes d WHERE (d.id_evento_a=c.id_a AND d.id_evento_b=c.id_b) OR (d.id_evento_a=c.id_b AND d.id_evento_b=c.id_a)) AS descartado
 FROM comparacao c
 WHERE no_estudo OR indicado OR ((cidade_igual OR ibge_igual OR bi_igual) AND
  (nome_igual OR inscricao_igual OR resultado_igual OR grupo_igual OR site_igual OR (mesmo_circuito AND etapa_difere) OR (mesma_familia AND variante_difere)))
 OR (uf_igual AND (inscricao_igual OR resultado_igual) AND (nome_igual OR grupo_igual OR cidade_ausente))
 OR (uf_igual AND cidade_ausente AND nome_igual)
 OR (nome_igual AND (inscricao_igual OR resultado_igual))
), ids AS MATERIALIZED (
 SELECT id_a AS id FROM candidatos UNION SELECT id_b FROM candidatos
), distancias AS (
 SELECT p.id_evento AS id,
        string_agg(DISTINCT concat(p.percurso_evento,' ',lower(trim(p.unidade_de_medida))),', ' ORDER BY concat(p.percurso_evento,' ',lower(trim(p.unidade_de_medida)))) AS dist,
        string_agg(DISTINCT lower(trim(p.tipo_corrida)),', ' ORDER BY lower(trim(p.tipo_corrida))) AS modalidades
 FROM ids i JOIN public.tb_evento_corridas_percursos p ON p.id_evento=i.id GROUP BY p.id_evento
), vinculados AS (
 SELECT DISTINCT id_resultado FROM public.tb_resultados_vinculo
), volumes AS (
 SELECT r.id_evento AS id,count(*) AS brutos,
  count(*) FILTER (WHERE r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE) AS concluintes,
  count(*) FILTER (WHERE r.id_usuario>0) AS contas_diretas,
  count(v.id_resultado) AS com_vinculos
 FROM ids i JOIN public.tb_resultados r ON r.id_evento=i.id
 LEFT JOIN vinculados v ON v.id_resultado=r.id_resultado
 GROUP BY r.id_evento
), detalhes AS MATERIALIZED (
 SELECT e.*,d.dist,d.modalidades,coalesce(v.brutos,0) AS brutos,coalesce(v.concluintes,0) AS concluintes,
  coalesce(v.contas_diretas,0) AS contas_diretas,coalesce(v.com_vinculos,0) AS com_vinculos,
  jsonb_build_object('nome',e.nome,'uf',e.uf,'cidade',e.cidade,'ibge',e.ibge,'bi',e.local_bi,'inicio',e.inicio,'ano_nome',e.ano_escrito,
   'edicao',e.edicao,'etapa',e.etapa,'tipo',e.tipo,'modalidades',d.modalidades,'distancias',d.dist,'status',e.situacao,
   'inscricao',e.insc IS NOT NULL,'link_resultado',e.resultado IS NOT NULL,'agregador',e.grupo,
   'brutos',coalesce(v.brutos,0),'concluintes',coalesce(v.concluintes,0),'diretos',coalesce(v.contas_diretas,0),'vinculos',coalesce(v.com_vinculos,0)) AS ficha
 FROM ids i JOIN eventos e ON e.id=i.id LEFT JOIN distancias d ON d.id=i.id LEFT JOIN volumes v ON v.id=i.id
), conferencias AS (
 SELECT c.*,h.execucao,h.principal,h.reserva,
  CASE WHEN h.execucao IS NOT NULL THEN
   c.ano<>2026 OR h.principal_n IS DISTINCT FROM (CASE WHEN h.principal=a.id THEN a.concluintes ELSE b.concluintes END)
              OR h.reserva_n IS DISTINCT FROM (CASE WHEN h.reserva=b.id THEN b.concluintes ELSE a.concluintes END)
  ELSE false END AS volume_mudou,
  a.ficha AS ficha_a,b.ficha AS ficha_b,
  a.inteiro=b.inteiro AS literal_igual,
  a.ano_escrito IS DISTINCT FROM b.ano_escrito AS ano_difere,
  coalesce(a.ano_escrito<>c.ano::text,false) OR coalesce(b.ano_escrito<>c.ano::text,false) AS ano_fora_data,
  a.inicio IS DISTINCT FROM b.inicio AS inicio_difere,
  coalesce(a.edicao<>b.edicao,false) AS conflito_edicao,
  coalesce(a.uf<>b.uf,false) OR coalesce(a.ibge<>b.ibge,false) OR coalesce(a.local_bi<>b.local_bi,false)
     OR (NOT c.cidade_igual AND NOT c.cidade_ausente) AS conflito_local,
  a.tipo IS DISTINCT FROM b.tipo OR coalesce(a.modalidades<>b.modalidades,false) AS conflito_tipo,
  coalesce(a.dist<>b.dist,false) OR coalesce(a.distancia_nome<>b.distancia_nome,false) AS conflito_distancia,
  a.dist IS NULL OR b.dist IS NULL AS falta_percurso,
  coalesce(a.grupo<>b.grupo,false) AS conflito_grupo,
  coalesce(a.organizador=b.organizador,false) AS organizador_igual,
  a.brutos>0 OR b.brutos>0 AS tem_resultados,
  a.brutos>0 AND b.brutos>0 AS ambos_resultados,
  a.contas_diretas+b.contas_diretas+a.com_vinculos+b.com_vinculos>0 AS proteger_contas
 FROM candidatos c JOIN detalhes a ON a.id=c.id_a JOIN detalhes b ON b.id=c.id_b
 LEFT JOIN historico h ON h.id_a=c.id_a AND h.id_b=c.id_b
), fila AS (
 SELECT f.*,
 CASE WHEN descartado THEN '9 · Descartados no RunnerHub'
      WHEN no_estudo AND volume_mudou THEN '7 · Rever volume da decisão anterior'
      WHEN no_estudo THEN '8 · Contagem única registrada no estudo'
      WHEN indicado THEN '0 · Casos indicados'
      WHEN conflito_local OR cidade_ausente OR conflito_tipo OR conflito_edicao OR etapa_difere OR variante_difere
        OR conflito_distancia OR inicio_difere OR conflito_grupo THEN '3 · Avaliar diferenças'
      WHEN nome_igual AND (inscricao_igual OR resultado_igual OR grupo_igual OR literal_igual) THEN '1 · Mesmo nome e outro sinal'
      WHEN nome_igual THEN '2 · Mesmo nome normalizado'
      ELSE '4 · Link ou agregador compartilhado' END AS prioridade
 FROM conferencias f
), itens AS (
 SELECT ano,prioridade,dia,id_a,id_b,proteger_contas,ambos_resultados,
  jsonb_build_object('dia',dia,'id_a',id_a,'id_b',id_b,'a',ficha_a,'b',ficha_b,'indicado',indicado,'descartado',descartado,
    'contagem_unica_estudo',no_estudo,'execucao_estudo',execucao,'principal',principal,'reserva',reserva,'volume_mudou',volume_mudou,
    'nome_igual',nome_igual,'literal_igual',literal_igual,'ano_difere',ano_difere,'ano_fora_data',ano_fora_data,
    'cidade_igual',cidade_igual,'ibge_igual',ibge_igual,'bi_igual',bi_igual,'inscricao_igual',inscricao_igual,'site_igual',site_igual,
    'resultado_igual',resultado_igual,'agregador_igual',grupo_igual,'organizador_igual',organizador_igual,
    'tem_resultados',tem_resultados,'ambos_resultados',ambos_resultados,'proteger_contas',proteger_contas,
    'rever',concat_ws(', ',CASE WHEN volume_mudou THEN 'volume alterado' END,CASE WHEN cidade_ausente THEN 'sem cidade' END,CASE WHEN conflito_local THEN 'local' END,
      CASE WHEN ano_fora_data THEN 'ano no nome' END,CASE WHEN inicio_difere THEN 'início' END,CASE WHEN conflito_edicao THEN 'edição' END,
      CASE WHEN etapa_difere THEN 'etapa' END,CASE WHEN variante_difere OR conflito_tipo THEN 'modalidade' END,
      CASE WHEN conflito_distancia THEN 'distâncias' END,CASE WHEN falta_percurso THEN 'percurso ausente' END,
      CASE WHEN conflito_grupo THEN 'agregador' END,CASE WHEN proteger_contas THEN 'vínculos' END)) AS item,
  1+(row_number() OVER(PARTITION BY ano,prioridade ORDER BY dia DESC,id_a,id_b)-1)/40 AS lote
 FROM fila
), lotes AS (
 SELECT ano,prioridade,lote,count(*) AS pares_lote,
        count(*) FILTER (WHERE proteger_contas) AS pares_com_conta_lote,
        count(*) FILTER (WHERE ambos_resultados) AS ambos_com_resultados_lote,
        jsonb_agg(item ORDER BY dia DESC,id_a,id_b) AS itens
 FROM itens GROUP BY 1,2,3
)
SELECT ano,prioridade,lote,pares_lote,sum(pares_lote) OVER(PARTITION BY ano,prioridade)::integer AS pares_grupo,
       pares_com_conta_lote,ambos_com_resultados_lote,itens
FROM lotes ORDER BY prioridade,ano DESC,lote
