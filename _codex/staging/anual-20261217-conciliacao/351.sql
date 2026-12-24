-- Conciliação 17/12 · Ritmo e faixas Corrida no Ar · derivada da célula 489, revisão 1.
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
exclusoes17 AS MATERIALIZED (
 SELECT (v->>'reserva')::int AS reserva
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') v
 WHERE c.version=r.cell_version AND r.sql_text=trim(c.content) AND r.frozen AND NOT r.truncated AND NOT c.archived AND r.status='ok'
 AND ((r.id=495 AND c.id=511 AND v->>'decisao'='contar_uma_vez') OR (r.id=502 AND c.id=519 AND v->>'confere'='true'))
), fato_pr AS NOT MATERIALIZED (
 SELECT r.id_resultado,r.id_evento,r.percurso,r.sexo,r.tempo_total,r.pcd,r.homologado AS resultado_homologado,
 r.modalidade,r.data_nascimento,e.data_final AS data_evento
 FROM public.tb_resultados r JOIN public.tb_evento_corridas e USING(id_evento)
 WHERE r.status_final=0 AND r.concluinte IS TRUE AND r.homologado IS TRUE
 AND e.data_final BETWEEN DATE '2026-01-01' AND DATE '2026-12-16' AND e.ativo IS TRUE AND e.pais='BR'
 AND (SELECT count(DISTINCT reserva) FROM exclusoes17)=23
 AND NOT EXISTS (SELECT 1 FROM exclusoes17 d WHERE d.reserva=e.id_evento)
),
-- 17/12 · somente ativos no Brasil. Cortes por data final de 01/01 a 16/12. Status 0, homologado e concluinte.
base AS MATERIALIZED (
 SELECT r.sexo,r.percurso,extract(epoch FROM r.tempo_total) AS segundos,r.pcd,
        e.tipo_corrida,e.ranking
 FROM fato_pr r JOIN calendario_pr e USING(id_evento)
 WHERE r.resultado_homologado IS TRUE
   AND r.tempo_total>TIME '00:00:00' AND e.ano=2026 AND e.na_janela
   AND e.data_final>=DATE '2026-01-01' AND e.data_final<DATE '2026-12-17'
   AND (r.percurso IN(5,10) OR r.percurso>=21 AND r.percurso<22 OR r.percurso>=42 AND r.percurso<43)
), desempenho AS (
 SELECT sexo,
   CASE WHEN percurso=5 THEN '5k' WHEN percurso=10 THEN '10k' WHEN percurso<22 THEN '21k' ELSE '42k' END AS distancia,
   CASE WHEN percurso=5 THEN CASE WHEN segundos<=1200 THEN 1 WHEN segundos<=1500 THEN 2 WHEN segundos<=1800 THEN 3 ELSE 4 END
        WHEN percurso=10 THEN CASE WHEN segundos<=2400 THEN 1 WHEN segundos<=3000 THEN 2 WHEN segundos<=3600 THEN 3 ELSE 4 END
        WHEN percurso<22 THEN CASE WHEN segundos<=5400 THEN 1 WHEN segundos<=7200 THEN 2 WHEN segundos<=9000 THEN 3 ELSE 4 END
        ELSE CASE WHEN segundos<=10800 THEN 1 WHEN segundos<=12600 THEN 2 WHEN segundos<=14400 THEN 3 WHEN segundos<=16200 THEN 4 ELSE 5 END
   END AS faixa_ordem
 FROM base WHERE tipo_corrida='rua'
), cna AS (
 SELECT sexo,
   CASE WHEN percurso=5 THEN '5k' WHEN percurso=10 THEN '10k' WHEN percurso<22 THEN '21k' ELSE '42k' END AS distancia,
   CASE WHEN percurso=5 THEN CASE WHEN segundos<900 THEN 8 WHEN segundos<1020 THEN 7 WHEN segundos<1200 THEN 6 WHEN segundos<1320 THEN 5 WHEN segundos<1500 THEN 4 WHEN segundos<1620 THEN 3 WHEN segundos<1800 THEN 2 ELSE 1 END
        WHEN percurso=10 THEN CASE WHEN segundos<2100 THEN 8 WHEN segundos<2400 THEN 7 WHEN segundos<2520 THEN 6 WHEN segundos<2700 THEN 5 WHEN segundos<3000 THEN 4 WHEN segundos<3300 THEN 3 WHEN segundos<3600 THEN 2 ELSE 1 END
        WHEN percurso<22 THEN CASE WHEN segundos<4800 THEN 8 WHEN segundos<5100 THEN 7 WHEN segundos<5400 THEN 6 WHEN segundos<6000 THEN 5 WHEN segundos<6300 THEN 4 WHEN segundos<6600 THEN 3 WHEN segundos<7200 THEN 2 ELSE 1 END
        ELSE CASE WHEN segundos<9000 THEN 8 WHEN segundos<9900 THEN 7 WHEN segundos<10800 THEN 6 WHEN segundos<11700 THEN 5 WHEN segundos<12600 THEN 4 WHEN segundos<13500 THEN 3 WHEN segundos<14400 THEN 2 ELSE 1 END
   END AS faixa_ordem
 FROM base WHERE pcd IS FALSE AND (ranking IS NULL OR ranking<>'false')
   AND (percurso IN(5,10) OR percurso BETWEEN 21 AND 21.1 OR percurso BETWEEN 42 AND 42.2)
), todos AS (
 SELECT 'performance' AS indicador,* FROM desempenho
 UNION ALL SELECT 'cna',* FROM cna
), contagens AS (
 SELECT indicador,distancia,faixa_ordem,
   CASE WHEN grouping(sexo)=1 THEN 'geral' ELSE coalesce(sexo,'N/A') END AS segmento,
   count(*) AS total
 FROM todos GROUP BY GROUPING SETS((indicador,distancia,faixa_ordem,sexo),(indicador,distancia,faixa_ordem))
), percentuais AS (
 SELECT *,sum(total) OVER(PARTITION BY indicador,distancia,segmento) AS denominador,
 round(total*100.0/nullif(sum(total) OVER(PARTITION BY indicador,distancia,segmento),0),4) AS percentual
 FROM contagens
)
SELECT jsonb_build_object(
 'coletado_em',transaction_timestamp(),'read_only',current_setting('transaction_read_only'),
 'status','parcial_2026_concluintes_com_tempo_positivo',
 'cna_faixas',jsonb_build_array('Branca','Laranja','Amarela','Azul','Vermelha','Marrom','Preta','Mestre'),
 'recortes',(SELECT jsonb_agg(to_jsonb(p) ORDER BY indicador,distancia,segmento,faixa_ordem) FROM percentuais p)
) AS payload
