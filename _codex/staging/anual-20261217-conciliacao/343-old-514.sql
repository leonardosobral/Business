-- Conciliação 17/12 · Perfil das conclusões, calendário e distâncias · derivada da célula 486, revisão 1.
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
parametros AS (
 SELECT DATE '2026-01-01' AS inicio, DATE '2026-12-17' AS fim_exclusivo
), base AS MATERIALIZED (
 SELECT r.sexo,r.percurso,e.tipo_corrida,e.estado,e.cidade,e.data_final
 FROM fato_pr r JOIN calendario_pr e USING(id_evento)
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
