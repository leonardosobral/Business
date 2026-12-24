-- Anual 2026 · Ritmo e faixas Corrida no Ar · carga física de 17/12 · corte em 16/12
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
, -- Versão de 17/12 · somente ativos no Brasil. Cortes por data final de 01/01 a 16/12. Status 0, homologado e concluinte.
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
