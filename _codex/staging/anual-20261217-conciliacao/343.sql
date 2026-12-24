-- Conciliação 17/12 · Perfil das conclusões, calendário e distâncias · derivada da célula 486, revisão 1.
-- Corte em 16/12. Calendário 505/506 e deduções 495 + 502. Complementos operacionais observados na execução.
WITH exclusoes17 AS MATERIALIZED (
 SELECT (v->>'reserva')::int AS reserva
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') v
 WHERE c.version=r.cell_version AND r.sql_text=trim(c.content) AND r.frozen AND NOT r.truncated AND NOT c.archived AND r.status='ok'
 AND ((r.id=495 AND c.id=511 AND v->>'decisao'='contar_uma_vez') OR (r.id=502 AND c.id=519 AND v->>'confere'='true'))
), fato_pr AS NOT MATERIALIZED (
 SELECT r.id_resultado,r.id_evento,r.percurso,r.sexo,r.tempo_total,r.pcd,r.homologado AS resultado_homologado,
 r.modalidade,r.data_nascimento,e.data_final,2026 AS ano,true AS na_janela,e.tipo_corrida,e.cidade,e.estado,e.nome_evento,e.ranking
 FROM public.tb_resultados r JOIN public.tb_evento_corridas e USING(id_evento)
 WHERE r.status_final=0 AND r.concluinte IS TRUE AND r.homologado IS TRUE
 AND e.data_final BETWEEN DATE '2026-01-01' AND DATE '2026-12-16' AND e.ativo IS TRUE AND e.pais='BR'
 AND (SELECT count(DISTINCT reserva) FROM exclusoes17)=23
 AND NOT EXISTS (SELECT 1 FROM exclusoes17 d WHERE d.reserva=e.id_evento)
),
-- 17/12 · somente ativos no Brasil. Cortes por data final de 01/01 a 16/12. Status 0, homologado e concluinte.
parametros AS (
 SELECT DATE '2026-01-01' AS inicio, DATE '2026-12-17' AS fim_exclusivo
), base AS MATERIALIZED (
 SELECT r.sexo,r.percurso,r.tipo_corrida,r.estado,r.data_final,count(*) AS peso17
 FROM fato_pr r
 CROSS JOIN parametros p
 WHERE r.resultado_homologado IS TRUE
   AND r.ano=2026 AND r.na_janela AND r.data_final>=p.inicio AND r.data_final<p.fim_exclusivo
 GROUP BY 1,2,3,4,5
), dimensoes AS (
 SELECT 'sexo'::text AS indicador,'geral'::text AS segmento,
   coalesce(nullif(btrim(sexo),''),'Não informado') AS categoria,sum(peso17)::bigint AS total
 FROM base GROUP BY 3
 UNION ALL
 SELECT 'uf','geral',coalesce(nullif(upper(btrim(estado)),''),'Não informado'),sum(peso17)::bigint FROM base GROUP BY 3
 UNION ALL
 SELECT 'mes','geral',extract(month FROM data_final)::int::text,sum(peso17)::bigint FROM base GROUP BY 3
 UNION ALL
 SELECT 'trimestre','geral',extract(quarter FROM data_final)::int::text,sum(peso17)::bigint FROM base GROUP BY 3
 UNION ALL
 SELECT 'distancia_floor','geral',floor(percurso)::text,sum(peso17)::bigint FROM base WHERE tipo_corrida='rua' AND percurso>0 GROUP BY 3
), distancias AS MATERIALIZED (
 SELECT sexo,CASE WHEN percurso<6 THEN 'Até 5 km' WHEN percurso<11 THEN '6 a 10 km'
   WHEN percurso<30 THEN '11 a 29 km' ELSE '+30 km' END AS categoria,sum(peso17)::bigint AS n
 FROM base WHERE tipo_corrida='rua' AND percurso>0 GROUP BY sexo,2
), uf_regiao AS (
 SELECT uf,CASE WHEN count(DISTINCT regiao)=1 THEN max(regiao) END AS regiao
 FROM public.tb_uf GROUP BY uf
), geografia AS (
 SELECT coalesce(nullif(upper(btrim(estado)),''),'Não informado') AS uf,sexo,sum(peso17)::bigint AS n
 FROM base GROUP BY 1,sexo
), regioes AS (
 SELECT coalesce(u.regiao,'Não informada') AS regiao,g.sexo,g.n
 FROM geografia g LEFT JOIN uf_regiao u ON u.uf=g.uf
), contagens AS (
 SELECT * FROM dimensoes
 UNION ALL SELECT 'distancia_faixas','geral',categoria,sum(n) FROM distancias GROUP BY categoria
 UNION ALL SELECT 'sexo_dentro_distancia',categoria,coalesce(nullif(btrim(sexo),''),'Não informado'),sum(n) FROM distancias GROUP BY categoria,sexo
 UNION ALL SELECT 'regiao','geral',regiao,sum(n) FROM regioes GROUP BY regiao
 UNION ALL SELECT 'sexo_por_regiao',regiao,coalesce(nullif(btrim(sexo),''),'Não informado'),sum(n) FROM regioes GROUP BY regiao,sexo
), percentuais AS (
 SELECT *,sum(total) OVER(PARTITION BY indicador,segmento) AS denominador,
   total*100.0/nullif(sum(total) OVER(PARTITION BY indicador,segmento),0) AS percentual
 FROM contagens
)
SELECT jsonb_build_object(
 'coletado_em',transaction_timestamp(),'read_only',current_setting('transaction_read_only'),
 'parametros',(SELECT to_jsonb(p) FROM parametros p),
 'populacao','BR por data_final; status_final=0, homologado=true e concluinte=true. Inclui todas as idades e modalidades; distâncias usam rua/percurso positivo.',
 'resultados',(SELECT sum(peso17)::bigint FROM base),
 'ultima_data_evento',(SELECT max(data_final) FROM base),
 'recortes',(SELECT jsonb_agg(to_jsonb(p) ORDER BY indicador,segmento,categoria) FROM percentuais p)
) AS payload
