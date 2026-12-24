-- Anual 2026 · Perfil das conclusões, calendário e distâncias · carga física de 17/12 · corte em 16/12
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
