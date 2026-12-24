-- Anual 2026 · Revisão de percursos de maratona · carga física de 17/12 · corte em 16/12
-- 17/12 · Conferência após carga 515 e dedução da execução 502. Fechar contra 503 e 504.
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
), calendario_pr AS NOT MATERIALIZED (
 SELECT e.* FROM estudo.edicoes_2025_2026_20261217 e WHERE (SELECT ok FROM valida_pr)
 AND NOT EXISTS (SELECT 1 FROM adicionais_pr p WHERE p.reserva=e.id_evento)
), fato_pr AS NOT MATERIALIZED (
 SELECT f.* FROM estudo.fat_perfil_br_2026_20261217 f WHERE (SELECT ok FROM valida_pr)
 AND NOT EXISTS (SELECT 1 FROM adicionais_pr p WHERE p.reserva=f.id_evento)
)
, -- Anual 2026 até 16/12. A fila de revisão vem da célula 496, execução 547.
-- A execução 213 da célula 405 conserva a análise de 06/10. Reutilizar evidência
-- somente se o ID, o nome e a data da prova coincidirem. Nenhuma nova pesquisa externa.
atual AS (
 SELECT result->'rows'->0->'payload' AS p FROM estudo.notebook_runs
 WHERE id=547 AND cell_id=496 AND cell_version=2 AND status='ok'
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
 'corte','2026-12-16','verificado_em','2026-12-17','fonte_auditoria',547,'celula_auditoria',496,
 'fonte_evidencias',213,'celula_evidencias',405,'data_evidencias','2026-10-06',
 'regra','Triagem em 17/12/2026 de provas com resultados de 42 a 42,2 km sem percurso de rua correspondente. As evidências de 06/10/2026 são históricas e exigem revisão. As contagens atuais vêm da execução 547. Distância informada não certifica terreno, esporte, prova individual ou captura completa. Esta lista não altera os indicadores.',
 'total',c.esperadas,'com_elegiveis',c.com_elegiveis,
 'com_historico',(SELECT count(*) FROM linhas WHERE r->>'verificado_em' IS NOT NULL),
 'sem_historico',(SELECT count(*) FROM linhas WHERE r->>'verificado_em' IS NULL),
 'linhas_por_regra',(SELECT sum((r->>'elegiveis')::bigint) FROM linhas),
 'linhas_brutas',(SELECT sum((r->>'linhas_brutas')::bigint) FROM linhas),
 'resumo',(SELECT jsonb_agg(to_jsonb(s) ORDER BY grupo) FROM resumo s),
 'casos',(SELECT jsonb_agg(r ORDER BY r->'prioridade',r->'data_final',id_evento) FROM linhas)
) AS payload
FROM controle c CROSS JOIN anterior a
WHERE a.p->>'verificado_em'='2026-10-06'
 AND c.esperadas=(SELECT count(*) FROM linhas)
 AND c.esperadas=(SELECT count(DISTINCT id_evento) FROM linhas)
 AND c.com_elegiveis=(SELECT count(*) FROM linhas WHERE (r->>'elegiveis')::int>0)
