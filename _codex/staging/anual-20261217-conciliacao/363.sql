-- Conciliação 17/12 · Resultados mapeados · derivada da célula 495, revisão 1.
-- Corte em 16/12. Calendário 505/506 e deduções 495 + 502. Complementos operacionais observados na execução.
WITH calendario_pr AS MATERIALIZED (
 SELECT (z->>0)::int AS id_evento,
 (z->>1)::text AS nome_evento,
 (z->>2)::date AS data_final,
 (z->>3)::int AS ano,
 (z->>4)::text AS cidade,
 (z->>5)::text AS estado,
 (z->>6)::text AS tipo_corrida,
 (z->>7)::int AS id_agrega_evento,
 (z->>8)::text AS tipo_agregacao,
 (z->>9)::boolean AS resultado_completo,
 (z->>10)::boolean AS ativo,
 (z->>11)::text AS ranking,
 (z->>12)::text AS cod_cidade,
 (z->>13)::boolean AS na_janela,
 (z->>14)::bigint AS registros_coletados,
 (z->>15)::bigint AS concluintes,
 (z->>16)::bigint AS feminino,
 (z->>17)::bigint AS origem_oficial,
 nullif(z->18,'null'::jsonb) AS percursos,
 (z->>19)::bigint AS processamentos_com_erro
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') b CROSS JOIN jsonb_array_elements(b->'itens') z
 WHERE ((r.id=505 AND r.cell_id=522 AND r.row_count=95) OR (r.id=506 AND r.cell_id=523 AND r.row_count=129)) AND c.version=r.cell_version AND r.sql_text=trim(c.content)
 AND NOT c.archived AND r.status='ok' AND NOT r.truncated AND r.frozen
),
-- Anual 2026 em revisão até 16/12. Derivada da célula 363.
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
