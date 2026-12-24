-- R2 · somente ativos no Brasil. Cortes por data final de 01/01 a 16/12. Status 0, homologado e concluinte.
WITH parametros AS (
 SELECT DATE '2026-01-01' AS inicio, DATE '2026-12-17' AS fim_exclusivo
), base AS MATERIALIZED (
 SELECT r.sexo,r.percurso,e.tipo_corrida,e.estado,e.cidade,e.data_final
 FROM estudo.fat_perfil_br_2026_20261216_r2 r JOIN estudo.edicoes_2025_2026_20261216_r2 e USING(id_evento)
 CROSS JOIN parametros p
 WHERE r.resultado_homologado IS TRUE
   AND e.ano=2026 AND e.na_janela AND e.data_final>=p.inicio AND e.data_final<p.fim_exclusivo
), dimensoes AS (
 SELECT 'sexo'::text AS indicador,'geral'::text AS segmento,
   coalesce(nullif(btrim(sexo),''),'Não informado') AS categoria,count(*) AS total
 FROM base GROUP BY 3
 UNION ALL
 SELECT 'uf','geral',coalesce(nullif(upper(btrim(estado)),''),'Não informado'),count(*) FROM base GROUP BY 3
 UNION ALL
 SELECT 'mes','geral',extract(month FROM data_final)::int::text,count(*) FROM base GROUP BY 3
 UNION ALL
 SELECT 'trimestre','geral',extract(quarter FROM data_final)::int::text,count(*) FROM base GROUP BY 3
 UNION ALL
 SELECT 'distancia_floor','geral',floor(percurso)::text,count(*) FROM base WHERE tipo_corrida='rua' AND percurso>0 GROUP BY 3
), distancias AS MATERIALIZED (
 SELECT sexo,CASE WHEN percurso<6 THEN 'Até 5 km' WHEN percurso<11 THEN '6 a 10 km'
   WHEN percurso<30 THEN '11 a 29 km' ELSE '+30 km' END AS categoria,count(*) AS n
 FROM base WHERE tipo_corrida='rua' AND percurso>0 GROUP BY sexo,2
), uf_regiao AS (
 SELECT uf,CASE WHEN count(DISTINCT regiao)=1 THEN max(regiao) END AS regiao
 FROM public.tb_uf GROUP BY uf
), geografia AS (
 SELECT coalesce(nullif(upper(btrim(estado)),''),'Não informado') AS uf,sexo,count(*) AS n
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
 'resultados',(SELECT count(*) FROM base),
 'ultima_data_evento',(SELECT max(data_final) FROM base),
 'recortes',(SELECT jsonb_agg(to_jsonb(p) ORDER BY indicador,segmento,categoria) FROM percentuais p)
) AS payload
