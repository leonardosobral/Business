-- Anual 2026 · 49 pares de cadastro · controle 665 · corte de 16/12 · origem 507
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
, -- Anual 2026 até 16/12. A fila de revisão vem da célula 496, execução 774.
-- A execução 213 da célula 405 conserva a análise de 06/10. Reutilizar evidência
-- somente se o ID, o nome e a data da prova coincidirem. Nenhuma nova pesquisa externa.
atual AS (
 SELECT result->'rows'->0->'payload' AS p FROM estudo.notebook_runs
 WHERE id=774 AND cell_id=496 AND cell_version=5 AND status='ok'
   AND frozen AND NOT truncated AND row_count=1
), anterior AS (
 SELECT result->'rows'->0->'payload' AS p FROM estudo.notebook_runs
 WHERE id=213 AND cell_id=405 AND cell_version=1 AND status='ok'
   AND frozen AND NOT truncated AND row_count=1
), controle AS (
 SELECT (v->>'coletadas_sem_cadastro')::int AS esperadas,
        (v->>'elegiveis_sem_cadastro')::int AS com_elegiveis
 FROM atual CROSS JOIN jsonb_array_elements(p->'linhas') v
 WHERE v->>'ano'='2026' AND v->>'corte'='2026-12-16'
), fila AS (
 SELECT v,e.id_evento,e.cidade,e.estado
 FROM atual CROSS JOIN jsonb_array_elements(p->'auditoria') v
 JOIN calendario_pr e ON e.id_evento=(v->>'id_evento')::int
    AND e.data_final=(v->>'data_final')::date AND e.nome_evento=v->>'nome_evento'
 WHERE e.ano=2026 AND e.ativo IS TRUE AND e.na_janela AND e.tipo_corrida='rua'
   AND v->>'ano'='2026' AND v->>'cadastrado'='false' AND (v->>'linhas_brutas')::int>0
), historico AS (
 SELECT h FROM anterior CROSS JOIN jsonb_array_elements(p->'casos') h
 WHERE h->>'verificado_em'='2026-10-06'
), linhas AS (
 SELECT f.id_evento,f.v||jsonb_build_object(
    'cidade',coalesce(f.cidade,'Cidade a conferir'),'estado',coalesce(f.estado,'UF a conferir'),
    'grupo',coalesce(h->>'grupo','sem_triagem_anterior'),
    'situacao',coalesce(h->>'situacao','Aguardando primeira revisão'),
    'prioridade',coalesce((h->>'prioridade')::int,6),
    'evidencia',CASE WHEN h IS NULL THEN
       'Sem evidência anterior para esta edição. Os registros de 42 a 42,2 km ainda precisam de conferência.'
       ELSE 'Evidência de 06/10/2026, sujeita a nova conferência. '||(h->>'evidencia') END,
    'proximo_passo',CASE WHEN h IS NULL THEN
       'Conferir o regulamento e os resultados originais. Validar o vínculo com a edição, a distância, o terreno, o esporte e a modalidade individual.'
       ELSE 'Revalidar a fonte e o cadastro atual. '||(h->>'proximo_passo') END,
    'referencias',coalesce(h->'referencias','[]'::jsonb),'tag',NULL,
    'verificado_em',h->>'verificado_em','rever',true,
    'volume_alterado',CASE WHEN h IS NOT NULL THEN
      h->'linhas_brutas' IS DISTINCT FROM f.v->'linhas_brutas' OR h->'elegiveis' IS DISTINCT FROM f.v->'elegiveis' END
 ) AS r
 FROM fila f LEFT JOIN historico ON (h->>'id_evento')::int=f.id_evento
   AND h->>'nome_evento'=f.v->>'nome_evento' AND h->>'data_final'=f.v->>'data_final'
), resumo AS (
 SELECT r->>'grupo' AS grupo,r->>'situacao' AS situacao,
        count(*) AS eventos,sum((r->>'elegiveis')::bigint) AS linhas_por_regra
 FROM linhas GROUP BY r->>'grupo',r->>'situacao'
)
SELECT jsonb_build_object(
 'corte','2026-12-16','verificado_em','2026-12-18','fonte_auditoria',774,'celula_auditoria',496,
 'fonte_evidencias',213,'celula_evidencias',405,'data_evidencias','2026-10-06',
 'regra','Triagem em 18/12/2026 de provas com resultados de 42 a 42,2 km sem percurso de rua correspondente. As evidências de 06/10/2026 são históricas e exigem revisão. As contagens atuais vêm da execução 774. A contagem elegível exclui revezamentos. A fila usa o calendário de 17/12, anterior à correção dos percursos. Distância informada não certifica terreno, esporte, prova individual ou captura completa. Esta lista não altera os indicadores.',
 'total',c.esperadas,'com_elegiveis',c.com_elegiveis,
 'com_historico',(SELECT count(*) FROM linhas WHERE r->>'verificado_em' IS NOT NULL),
 'sem_historico',(SELECT count(*) FROM linhas WHERE r->>'verificado_em' IS NULL),
 'linhas_por_regra',coalesce((SELECT sum((r->>'elegiveis')::bigint) FROM linhas),0),
 'linhas_brutas',coalesce((SELECT sum((r->>'linhas_brutas')::bigint) FROM linhas),0),
 'resumo',coalesce((SELECT jsonb_agg(to_jsonb(s) ORDER BY grupo) FROM resumo s),'[]'::jsonb),
 'casos',coalesce((SELECT jsonb_agg(r ORDER BY r->'prioridade',r->'data_final',id_evento) FROM linhas),'[]'::jsonb)
) AS payload
FROM controle c CROSS JOIN anterior a
WHERE a.p->>'verificado_em'='2026-10-06'
 AND c.esperadas=(SELECT count(*) FROM linhas)
 AND c.esperadas=(SELECT count(DISTINCT id_evento) FROM linhas)
 AND c.com_elegiveis=(SELECT count(*) FROM linhas WHERE (r->>'elegiveis')::int>0)
