-- Edição 733. Consulta de conferência só de leitura. Saída agregada para maratonas-733.cfm.
-- A CTE perfil_42 segue a seleção da execução 676 com a classificação etária da célula 479.
-- Conferir o resultado integral antes de incorporar uma nova revisão de modalidades ou idades.
WITH perfil_42 AS (
-- Anual 2026 · 49 pares de cadastro · controle 665 · corte de 16/12 · origem 490
WITH adicionais_pr AS MATERIALIZED (
 SELECT (x->>'manter')::int AS principal, (x->>'reserva')::int AS reserva,
        (x->>'iguais')::int AS n, (x->>'femininas')::int AS mulheres
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') x
 WHERE r.id=502 AND r.cell_id=519 AND c.version=1 AND r.cell_version=c.version AND NOT c.archived
 AND r.sql_text=trim(c.content) AND r.frozen AND NOT r.truncated AND r.status='ok' AND r.row_count=3
 AND x->>'confere'='true' AND x->>'cenario_conclusoes'='6858431'
), valida_pr AS (
 SELECT count(*)=3 AND count(DISTINCT p.principal)=3 AND count(DISTINCT p.reserva)=3
   AND sum(p.n)=973 AND sum(p.mulheres)=547
   AND bool_and((p.principal=43452 AND p.reserva=48389 AND p.n=438)
       OR (p.principal=44174 AND p.reserva=50140 AND p.n=300)
       OR (p.principal=38726 AND p.reserva=50138 AND p.n=235)) AS ok
 FROM adicionais_pr p JOIN estudo.edicoes_2025_2026_20261217 a ON a.id_evento=p.principal
 JOIN estudo.edicoes_2025_2026_20261217 b ON b.id_evento=p.reserva
 WHERE a.na_janela AND b.na_janela AND a.ano=2026 AND b.ano=2026 AND a.ativo AND b.ativo
 AND a.data_final=b.data_final AND a.estado='PR' AND b.estado='PR'
 AND a.concluintes=p.n AND b.concluintes=p.n AND a.feminino=p.mulheres AND b.feminino=p.mulheres
 AND EXISTS (SELECT 1 FROM estudo.fat_perfil_br_2026_20261217_audit audit WHERE audit.snapshot_id='358537186:358537186:' AND audit.status='ready_for_review' AND audit.cutoff=DATE '2026-12-16'
      AND audit.quality->'duplicidades'->>'execucao'='495' AND audit.quality->>'eligible'='6859404')
), duplas_rj_go AS MATERIALIZED (
 SELECT (x->>'reserva')::int AS reserva
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') x
 JOIN estudo.edicoes_2025_2026_20261217 a ON a.id_evento=(x->>'principal')::int
 JOIN estudo.edicoes_2025_2026_20261217 b ON b.id_evento=(x->>'reserva')::int
 WHERE r.id=589 AND r.cell_id=554 AND c.version=1 AND r.cell_version=c.version AND NOT c.archived
 AND r.sql_text=trim(c.content) AND r.frozen AND NOT r.truncated AND r.status='ok' AND r.row_count=2
 AND x->>'confere'='true' AND a.na_janela AND b.na_janela AND a.ano=2026 AND b.ano=2026 AND a.ativo AND b.ativo
 AND a.data_final=b.data_final AND a.concluintes=(x->>'principal_n')::int AND b.concluintes=(x->>'retirar')::int
 AND b.feminino=(x->>'femininas')::int AND
 ((a.id_evento=38689 AND b.id_evento=42896 AND b.concluintes=6694) OR
  (a.id_evento=44956 AND b.id_evento=44367 AND b.concluintes=164))
), sete_adicionais AS MATERIALIZED (
 SELECT (x->>'reserva')::int AS reserva
 FROM estudo.notebook_runs n JOIN estudo.notebook_cells c ON c.id=n.cell_id
 CROSS JOIN jsonb_array_elements(n.result->'rows') x
 WHERE n.id=621 AND n.cell_id=564 AND n.row_count=7 AND n.cell_version=1 AND c.version=1 AND NOT c.archived
 AND n.frozen AND n.status='ok' AND NOT n.truncated AND n.sql_text=trim(c.content)
 AND x->>'confere'='true' AND (x->>'reserva')::int IN (47337,38910,59635,46747,44593,52233,42369)
), quinze AS MATERIALIZED (
 SELECT (x->>'principal')::int AS principal,(x->>'reserva')::int AS reserva,
        (x->>'retirar')::int AS retirar,(x->>'femininas')::int AS femininas
 FROM estudo.notebook_runs n JOIN estudo.notebook_cells c ON c.id=n.cell_id
 CROSS JOIN jsonb_array_elements(n.result->'rows') x
 WHERE n.id=642 AND n.cell_id=566 AND c.version=1 AND c.version=n.cell_version AND NOT c.archived
 AND n.frozen AND n.status='ok' AND NOT n.truncated AND n.row_count=15 AND n.sql_text=trim(c.content)
 AND x->>'confere'='true' AND (x->>'reserva')::int IN (37822,48761,45257,42016,59929,43077,38242,45048,48358,59039,43754,41756,37816,59639,59638)
), valida_quinze AS (
 SELECT count(DISTINCT reserva)=15 AND count(DISTINCT principal)=15 AND sum(retirar)=30588 AND sum(femininas)=16825 AS ok FROM quinze
), decisoes49 AS MATERIALIZED (
 SELECT (x->>'pos')::int AS pos,(x->>'cadastros')::int AS cadastros,(x->>'retirar')::int AS retirar,(x->>'femininas')::int AS femininas
 FROM estudo.notebook_runs n JOIN estudo.notebook_cells c ON c.id=n.cell_id
 CROSS JOIN jsonb_array_elements(n.result->'rows') x
 WHERE n.id=665 AND n.cell_id=572 AND c.version=1 AND c.version=n.cell_version AND NOT c.archived
 AND n.frozen AND n.status='ok' AND NOT n.truncated AND n.row_count=49 AND n.sql_text=trim(c.content)
 AND x->>'confere'='true'
), valida49 AS (
 SELECT count(DISTINCT pos)=49 AND sum(cadastros)=41 AND sum(retirar)=2534 AND sum(femininas)=1198 AS ok FROM decisoes49
), calendario_pr AS NOT MATERIALIZED (
 SELECT e.id_evento,
 CASE WHEN e.id_evento=42036 THEN 'Circuito das Estações 2026 - Inverno - João Pessoa' WHEN e.id_evento=41602 THEN '41ª Corrida Otaviano Ferreira'
 WHEN e.id_evento=46526 THEN '2ª Edição Corrida Farmelhor' ELSE e.nome_evento END AS nome_evento,
 e.data_final,
 e.ano,
 e.cidade,
 e.estado,
 e.tipo_corrida,
 CASE WHEN e.id_evento=40167 THEN 718 WHEN e.id_evento=42036 THEN 1751 ELSE e.id_agrega_evento END AS id_agrega_evento,
 CASE WHEN e.id_evento IN (42036,40167) THEN 'corrida' ELSE e.tipo_agregacao END AS tipo_agregacao,
 CASE WHEN e.id_evento IN (41597,41602) THEN false ELSE e.resultado_completo END AS resultado_completo,
 e.ativo,
 e.ranking,
 e.cod_cidade,
 e.na_janela,
 CASE e.id_evento WHEN 41597 THEN 222 WHEN 41602 THEN 3958 ELSE e.registros_coletados END AS registros_coletados,
 CASE e.id_evento WHEN 59022 THEN 5587 WHEN 41711 THEN 232 WHEN 42036 THEN 2585 WHEN 39334 THEN 732 WHEN 41602 THEN 1307 WHEN 41597 THEN 222 ELSE e.concluintes END AS concluintes,
 CASE e.id_evento WHEN 59022 THEN 3097 WHEN 41711 THEN 130 WHEN 42036 THEN 1369 WHEN 39334 THEN 394 WHEN 41602 THEN 727 WHEN 41597 THEN 99 ELSE e.feminino END AS feminino,
 CASE e.id_evento WHEN 59022 THEN 5587 WHEN 41711 THEN 232 WHEN 42036 THEN 2585 WHEN 39334 THEN 732 WHEN 41602 THEN 1307 WHEN 41597 THEN 222 ELSE e.origem_oficial END AS origem_oficial,
 CASE e.id_evento WHEN 59022 THEN '[{"percurso":5,"concluintes":4171},{"percurso":10,"concluintes":927},{"percurso":21.097,"concluintes":489}]'::jsonb WHEN 41711 THEN '[{"percurso":3,"concluintes":80},{"percurso":6,"concluintes":152}]'::jsonb WHEN 42036 THEN '[{"percurso":5,"concluintes":2020},{"percurso":10,"concluintes":565}]'::jsonb WHEN 39334 THEN '[{"percurso":3,"concluintes":16},{"percurso":5,"concluintes":716}]'::jsonb WHEN 41602 THEN '[{"percurso":1,"concluintes":5},{"percurso":1.5,"concluintes":2},{"percurso":3,"concluintes":212},{"percurso":5,"concluintes":723},{"percurso":10,"concluintes":365}]'::jsonb WHEN 41597 THEN '[{"percurso":5,"concluintes":222}]'::jsonb ELSE e.percursos END AS percursos,
 CASE WHEN e.id_evento=41602 THEN 2 WHEN e.id_evento=41597 THEN 0 ELSE e.processamentos_com_erro END AS processamentos_com_erro FROM estudo.edicoes_2025_2026_20261217 e WHERE (SELECT ok FROM valida_pr)
 AND EXISTS (
  SELECT 1 FROM estudo.notebook_runs n JOIN estudo.notebook_cells c ON c.id=n.cell_id
  CROSS JOIN jsonb_array_elements(n.result->'rows') x
  WHERE n.id=608 AND n.cell_id=559 AND n.cell_version=1 AND c.version=n.cell_version
  AND NOT c.archived AND n.frozen AND n.status='ok' AND NOT n.truncated AND n.sql_text=trim(c.content)
  AND x->>'manter'='50576' AND x->>'reserva'='59916' AND x->>'confere'='true' AND x->>'retirar_calendario'='1'
  AND EXISTS (SELECT 1 FROM estudo.edicoes_2025_2026_20261217 z WHERE z.id_evento=59916 AND z.registros_coletados=0 AND z.ano=2026 AND z.na_janela)
 )
 AND (SELECT ok FROM valida49) AND e.id_evento NOT IN (47964,52000,59917,49491,59652,46971,59153,59211,59267,47444,40624,59068,50915,46030,46061,47451,51616,49243,50749,48499,42611,59649,43811,39551,47534,42565,47078,45601,43958,44726,39431,42119,41601,39096,41752,41582,36765,39487,29332,37328,37020)
 AND e.id_evento<>59916
 AND (SELECT count(DISTINCT reserva) FROM duplas_rj_go)=2
 AND NOT EXISTS (SELECT 1 FROM duplas_rj_go d WHERE d.reserva=e.id_evento)
 AND (SELECT count(DISTINCT reserva) FROM sete_adicionais)=7
 AND NOT EXISTS (SELECT 1 FROM sete_adicionais d WHERE d.reserva=e.id_evento)
 AND (SELECT ok FROM valida_quinze) AND e.id_evento NOT IN (37822,48761,45257,42016,59929,43077,38242,45048,48358,59039,43754,41756,37816,59639,59638)
 AND NOT EXISTS (SELECT 1 FROM adicionais_pr p WHERE p.reserva=e.id_evento)
), fato_pr AS NOT MATERIALIZED (
 SELECT f.id_evento AS evento_origem,CASE f.id_evento WHEN 41601 THEN 41602 WHEN 39096 THEN 41597 ELSE f.id_evento END AS id_evento,
 CASE WHEN f.id_evento=39096 THEN 3049 ELSE f.id_localidade END AS id_localidade,
 f.id_resultado,f.data_evento,f.percurso,f.sexo,f.tempo_total,f.idade_range,f.id_usuario,f.pcd,f.resultado_homologado,f.evento_homologado
 FROM estudo.fat_perfil_br_2026_20261217 f WHERE (SELECT ok FROM valida_pr) AND (SELECT ok FROM valida49)
 AND f.id_evento NOT IN (46030,42119,41752,36765,37020)
 AND (f.id_evento<>41601 OR (f.percurso=10 AND f.tempo_total<TIME '05:00'))
 AND (f.id_evento<>41602 OR (f.percurso<>10 AND f.tempo_total<TIME '05:00'))
 AND (SELECT count(DISTINCT reserva) FROM duplas_rj_go)=2
 AND NOT EXISTS (SELECT 1 FROM duplas_rj_go d WHERE d.reserva=f.id_evento)
 AND (SELECT count(DISTINCT reserva) FROM sete_adicionais)=7
 AND NOT EXISTS (SELECT 1 FROM sete_adicionais d WHERE d.reserva=f.id_evento)
 AND (SELECT ok FROM valida_quinze) AND f.id_evento NOT IN (37822,48761,45257,42016,59929,43077,38242,45048,48358,59039,43754,41756,37816,59639,59638)
 AND f.id_resultado NOT IN (34360467,30011134,30011143,30011145,30011174,30011178,30011186,30011219,30011221,30011225,30011245,30011253,30011270,30011278,30011287,31185818,31185881,31185888,31186095,31186121,31186145,31186199,31186277,31186353,31186354,31186436,31186479,31186493,31186559,31186596,31186602,31186662,31186709,31186711,31186723,31186726,31186727,31186813,31186836,31186842,31186863,31186950,31186969,31186999,31187003,31187017,31187145,31187157,31187226,31187288,31187323,31187324,31187339,31187386,31187393,31187406,31187417,31187502,31187526,31187539,31187602,31187788,31187870,28147746)
 AND NOT EXISTS (SELECT 1 FROM adicionais_pr p WHERE p.reserva=f.id_evento)
)
, -- Versão de 17/12 · somente ativos no Brasil. Cortes por data final de 01/01 a 16/12. Status 0, homologado e concluinte.
-- Modalidade complementada pelo ID do resultado. Floripa recebe a revisão oficial somente na montagem do estudo.
candidatos AS (
 SELECT e.id_evento,e.nome_evento,e.data_final,r.id_resultado,r.sexo,r.tempo_total,r.pcd,x.modalidade,r.data_evento,r.idade_range,x.data_nascimento
 FROM fato_pr r JOIN calendario_pr e USING(id_evento) LEFT JOIN public.tb_resultados x ON x.id_resultado=r.id_resultado AND x.id_evento=r.evento_origem
 WHERE e.ano=2026 AND e.na_janela AND e.tipo_corrida='rua' AND (e.ranking IS NULL OR e.ranking<>'false')
 AND e.data_final>=DATE '2026-01-01' AND e.data_final<DATE '2026-12-17'
 AND r.resultado_homologado IS TRUE
 AND r.percurso BETWEEN 42 AND 42.2 AND r.tempo_total>TIME '00:00:00'
), classificados AS (
 SELECT *,coalesce(modalidade,'') ~* '(CADEIR|DEFICI|ANDANTE|HAND|BIKE|GUIA|(^|[^A-Z0-9])(PCD|ACD|DI|DV|DA|DMAI|DMS|CAD)([^A-Z0-9]|$))' AS modalidade_especial
 FROM candidatos
), base AS (
 SELECT * FROM classificados WHERE pcd IS FALSE AND NOT modalidade_especial
), referencia AS (
 SELECT (x->>'id_evento')::int AS id_evento, (x->>'elegiveis')::bigint AS n
 FROM estudo.notebook_runs r CROSS JOIN jsonb_array_elements(r.result->'rows'->0->'payload'->'auditoria') x
 WHERE r.id=676 AND r.cell_id=490 AND r.cell_version=4 AND r.frozen
 AND r.status='ok' AND NOT r.truncated AND r.row_count=1 AND (x->>'elegiveis')::int>0
), provas AS (
 SELECT id_evento,count(*) AS n FROM base GROUP BY id_evento
), oficial AS (
 SELECT (t->>'concluintes')::int AS total, (t->>'feminino')::int AS f, (t->>'masculino')::int AS m
 FROM estudo.notebook_runs r
 CROSS JOIN LATERAL (SELECT r.result->'rows'->0->'payload' AS p) recorte
 CROSS JOIN LATERAL (SELECT p->'classificados_geral_elite' AS t) grupo
 WHERE r.id=210 AND r.cell_id=402 AND r.cell_version=1 AND r.frozen AND r.status='ok'
 AND NOT r.truncated AND r.row_count=1 AND p->>'id_evento'='34529' AND p->>'ano'='2026'
), bruto AS (
 -- Regra da 479. A faixa está congelada na fato de 17/12. Nascimento e
 -- modalidade vêm do complemento operacional no momento da consulta.
 SELECT CASE WHEN sexo IN ('F','M') THEN sexo ELSE 'ignorado' END AS sexo, idade_range AS faixa,
   CASE WHEN data_nascimento<=data_evento AND 2026-extract(year FROM data_nascimento) BETWEEN 0 AND 120
        THEN 2026-extract(year FROM data_nascimento)::integer END AS idade, count(*) AS n
 FROM base WHERE id_evento<>34529 GROUP BY 1,2,3
), normal AS (
 SELECT *, CASE WHEN idade IS NOT NULL THEN int4range(idade,idade+1,'[)')
   WHEN NOT isempty(faixa) AND lower(faixa) BETWEEN 0 AND 120 AND (upper(faixa) IS NULL OR upper(faixa)<=121)
   THEN faixa END AS intervalo
 FROM bruto
), decadas(ordem,rotulo,limite) AS (
 VALUES (1,'Até 19',int4range(0,20)), (2,'20–29',int4range(20,30)), (3,'30–39',int4range(30,40)),
 (4,'40–49',int4range(40,50)), (5,'50–59',int4range(50,60)), (6,'60–69',int4range(60,70)),
 (7,'70+',int4range(70,NULL)), (8,'Sem idade definida',NULL::int4range)
), perfil AS (
 SELECT coalesce(d.ordem,8) AS ordem,n.sexo,n.n,n.idade IS NOT NULL AS nascimento
 FROM normal n LEFT JOIN decadas d ON n.intervalo <@ d.limite
 UNION ALL
 -- A 210 substitui todos os resultados de Floripa. As idades de Boston
 -- não correspondem à idade em 31/12. Só o sexo oficial é aproveitado.
 SELECT 8,x.sexo,x.n,false FROM oficial
 CROSS JOIN LATERAL (VALUES ('F',f),('M',m),('ignorado',total-f-m)) x(sexo,n)
), faixas AS (
 SELECT d.ordem,d.rotulo,coalesce(sum(n),0)::int AS total,
   coalesce(sum(n) FILTER (WHERE sexo='F'),0)::int AS "F",
   coalesce(sum(n) FILTER (WHERE sexo='M'),0)::int AS "M",
   coalesce(sum(n) FILTER (WHERE sexo='ignorado'),0)::int AS ignorado
 FROM decadas d LEFT JOIN perfil USING (ordem) GROUP BY d.ordem,d.rotulo
)
SELECT jsonb_build_object(
 'confere', sum(total)=79090 AND sum("F"+"M"+ignorado)=79090
   AND (SELECT count(*)=96 AND sum(n)=79106 FROM provas)
   AND NOT EXISTS (SELECT 1 FROM provas a FULL JOIN referencia b USING (id_evento) WHERE a.n IS DISTINCT FROM b.n)
   AND EXISTS (SELECT 1 FROM provas WHERE id_evento=34529 AND n=3608)
   AND EXISTS (SELECT 1 FROM oficial WHERE total=3592 AND f=1127 AND m=2465),
 'total',sum(total),'F',sum("F"),'M',sum("M"),'ignorado',sum(ignorado),
 'idade_conhecida',sum(total) FILTER (WHERE ordem<8),
 'idade_ignorada',sum(total) FILTER (WHERE ordem=8),
 'por_nascimento',(SELECT coalesce(sum(n),0) FROM perfil WHERE nascimento),
 'por_categoria',(SELECT coalesce(sum(n),0) FROM perfil WHERE NOT nascimento AND ordem<8),
 'floripa',(SELECT jsonb_build_object('total',total,'F',f,'M',m,'idade_ignorada',total,'execucao',210) FROM oficial),
 'faixas',jsonb_agg(to_jsonb(t) ORDER BY ordem)
)::text AS payload FROM faixas t
), anual AS (
 SELECT r.result->'rows'->0->'payload' AS doc
 FROM estudo.notebook_runs r
 WHERE r.id=733 AND r.cell_id=418 AND r.cell_version=16 AND r.frozen AND r.status='ok'
 AND NOT r.truncated AND r.row_count=1
), eventos AS (
 SELECT e.id_evento,e.ano,e.cidade,e.estado,
        CASE WHEN e.id_evento=34529 THEN (doc->'meta'->'maratonas'->'floripa'->>'concluintes')::int
             ELSE (a->>'elegiveis')::int END AS n
 FROM anual CROSS JOIN jsonb_array_elements(doc->'meta'->'maratonas_cadastro'->'auditoria') a
 JOIN estudo.edicoes_2025_2026_20261217 e ON e.id_evento=(a->>'id_evento')::int
  AND e.ano=(a->>'ano')::int AND e.data_final=(a->>'data_final')::date
 WHERE (a->>'elegiveis')::int>0 AND e.cidade IS NOT NULL AND e.estado IS NOT NULL
), mapa AS (
 -- O mapa de pares fica no texto congelado da execução 729. Extrair só a matriz de IDs.
 SELECT substring(split_part(r.sql_text,'mapa AS (',2) FROM '(\[\[[0-9,[:space:]\[\]]+\]\])')::jsonb AS pares
 FROM estudo.notebook_runs r WHERE r.id=729 AND r.cell_id=590 AND r.status='ok'
 AND NOT r.truncated AND r.frozen
), pares AS (
 SELECT a.id_evento AS x,b.id_evento AS y,a.n AS n25,b.n AS n26
 FROM mapa CROSS JOIN jsonb_array_elements(mapa.pares) v
 JOIN eventos a ON a.id_evento=(v->>0)::int AND a.ano=2025
 JOIN eventos b ON b.id_evento=(v->>1)::int AND b.ano=2026
 WHERE jsonb_array_length(mapa.pares)=991 AND a.estado=b.estado AND lower(a.cidade)=lower(b.cidade)
)
SELECT jsonb_build_object('edicao',733,'perfil',perfil_42.payload::jsonb,
 'sedes',(SELECT jsonb_object_agg(id_evento::text,jsonb_build_array(cidade,estado)) FROM eventos),
 'pares',(SELECT jsonb_agg(jsonb_build_array(x,y) ORDER BY x) FROM pares))::text AS payload
FROM perfil_42
WHERE (perfil_42.payload::jsonb->>'confere')::boolean
AND (SELECT count(DISTINCT id_evento)=167 AND sum(n) FILTER(WHERE ano=2025)=58832
 AND sum(n) FILTER(WHERE ano=2026)=79090 FROM eventos)
AND (SELECT count(*)=33 AND count(DISTINCT x)=33 AND count(DISTINCT y)=33
 AND sum(n25)=52077 AND sum(n26)=57906 FROM pares)
