-- Anual 2026 · Resultados mapeados · carga física de 17/12 · corte em 16/12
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
, -- Anual 2026 em revisão até 16/12. Derivada da célula 363.
calendario AS MATERIALIZED(
 SELECT d.id_evento,d.ano,d.registros_coletados,
 coalesce(nullif(btrim(e.url_resultado),''),nullif(btrim(e.url_wiclax),'')) IS NOT NULL AS link,
 lower(btrim(coalesce(e.obs_resultado,''))) IN('sem resultado','kids','treino','cancelado','adiado','repetido','adiado/cancelado') AS conhecida,
 nullif(btrim(e.obs_resultado),'') IS NOT NULL AS com_observacao
 FROM calendario_pr d LEFT JOIN public.tb_evento_corridas e USING(id_evento)
 WHERE d.ativo IS TRUE AND d.na_janela AND EXISTS(SELECT 1 FROM public.tb_uf uf WHERE uf.uf=d.estado)
), classes AS(
 SELECT c.*,CASE WHEN c.registros_coletados>0 THEN 'Com resultado coletado'
 WHEN c.link THEN 'Sem coleta, com link'
 WHEN c.conhecida THEN 'Sem coleta/link, situação conhecida'
 ELSE 'Sem resultado, link ou situação conhecida' END AS categoria
 FROM calendario c
), contagens AS(
 SELECT ano,categoria,count(*)::bigint AS n FROM classes GROUP BY ano,categoria
), totais AS(SELECT ano,count(*)::bigint AS base,count(*)FILTER(WHERE categoria<>'Sem resultado, link ou situação conhecida')::bigint AS mapeados FROM classes GROUP BY ano),
 categorias AS(SELECT column1 AS categoria FROM(VALUES('Com resultado coletado'),('Sem coleta, com link'),('Sem coleta/link, situação conhecida'),('Sem resultado, link ou situação conhecida'))t),
 linhas AS(
 SELECT t.ano,k.categoria,coalesce(c.n,0) AS contagem,t.base AS denominador,(coalesce(c.n,0)*100.0/t.base)::text AS valor
 FROM totais t CROSS JOIN categorias k LEFT JOIN contagens c ON c.ano=t.ano AND c.categoria=k.categoria
 UNION ALL SELECT ano,'Provas mapeadas',mapeados,base,(mapeados*100.0/base)::text FROM totais
), pendencias AS(SELECT ano,com_observacao,count(*)::bigint AS provas FROM classes WHERE categoria='Sem resultado, link ou situação conhecida' GROUP BY ano,com_observacao)
SELECT jsonb_build_object('coletado_em',current_timestamp,'corte_2026','2026-12-16','regra','Cada ID uma vez. Resultado bruto; url_resultado/url_wiclax com trim; situação conhecida normalizada: Sem Resultado, Kids, Treino, Cancelado, Adiado, Repetido, Adiado/Cancelado. Não encontrado e códigos não interpretados continuam pendentes.',
'linhas',(SELECT jsonb_agg(to_jsonb(l) ORDER BY ano,categoria) FROM linhas l),
'pendencias',(SELECT jsonb_agg(to_jsonb(p) ORDER BY ano,provas DESC,com_observacao) FROM pendencias p)) AS payload
