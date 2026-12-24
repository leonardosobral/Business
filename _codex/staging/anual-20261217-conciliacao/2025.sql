-- Conciliação em 17/12 · calendário de 2025 por evento. Mesmas regras da carga 515, com a dedução adicional 502.
-- Campos de cada item, na ordem: id_evento, nome_evento, data_final, ano, cidade, estado, tipo_corrida, id_agrega_evento, tipo_agregacao, resultado_completo, ativo, ranking, cod_cidade, na_janela, registros_coletados, concluintes, feminino, origem_oficial, percursos, processamentos_com_erro. Lotes de 100 provas, sem dados de atletas.
WITH exclusoes17 AS MATERIALIZED (
 SELECT (v->>'reserva')::int AS reserva
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') v
 WHERE c.version=r.cell_version AND r.sql_text=trim(c.content) AND r.frozen AND NOT r.truncated AND NOT c.archived AND r.status='ok'
 AND ((r.id=495 AND c.id=511 AND v->>'decisao'='contar_uma_vez') OR (r.id=502 AND c.id=519 AND v->>'confere'='true'))
), fonte17 AS (
WITH eventos AS MATERIALIZED (
 SELECT e.id_evento,e.nome_evento,e.data_final,extract(year FROM e.data_final)::int AS ano,
   e.cidade,e.estado,e.tipo_corrida,e.id_agrega_evento,a.tipo_agregacao,e.resultado_completo,
   e.ativo,e.ranking,e.cod_cidade,
   CASE WHEN e.data_final<DATE '2026-01-01' THEN e.data_final<=DATE '2025-12-16'
        ELSE e.data_final<=DATE '2026-12-16' END AS na_janela
 FROM public.tb_evento_corridas e LEFT JOIN public.tb_agrega_eventos a USING(id_agrega_evento)
 WHERE e.pais='BR' AND e.data_final>=DATE '2025-01-01' AND e.data_final<DATE '2027-01-01'
   AND e.ativo IS TRUE
   AND e.data_final BETWEEN DATE '2025-01-01' AND DATE '2025-12-31'
   AND (SELECT count(DISTINCT reserva) FROM exclusoes17)=23 AND NOT EXISTS(SELECT FROM exclusoes17 d WHERE d.reserva=e.id_evento)
), distancias AS (
 SELECT r.id_evento,r.percurso,count(*) AS registros_coletados,
   count(*) FILTER (WHERE r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE) AS concluintes,
   count(*) FILTER (WHERE r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE AND r.sexo='F') AS feminino,
   count(*) FILTER (WHERE r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE AND r.origem_resultado='oficial') AS origem_oficial
 FROM public.tb_resultados r JOIN eventos e USING(id_evento)
 WHERE e.ano=2025 OR e.na_janela
 GROUP BY r.id_evento,r.percurso
), totais AS (
 SELECT id_evento,sum(registros_coletados)::bigint AS registros_coletados,
   sum(concluintes)::bigint AS concluintes,sum(feminino)::bigint AS feminino,
   sum(origem_oficial)::bigint AS origem_oficial,
   jsonb_agg(jsonb_build_object('percurso',percurso,'concluintes',concluintes) ORDER BY percurso)
     FILTER (WHERE concluintes>0) AS percursos
 FROM distancias GROUP BY id_evento
), processamento AS (
 SELECT p.id_evento,count(*) FILTER (WHERE p.erro_execucao IS TRUE) AS processamentos_com_erro
 FROM public.tb_resultados_processa p JOIN eventos e USING(id_evento)
 WHERE e.ano=2025 OR e.na_janela
 GROUP BY p.id_evento
)
SELECT e.*,
  CASE WHEN e.ano=2025 OR e.na_janela THEN coalesce(t.registros_coletados,0) END AS registros_coletados,
  nullif(t.concluintes,0) AS concluintes,
  CASE WHEN t.concluintes>0 THEN t.feminino END AS feminino,
  CASE WHEN t.concluintes>0 THEN t.origem_oficial END AS origem_oficial,
  t.percursos,p.processamentos_com_erro
FROM eventos e LEFT JOIN totais t USING(id_evento) LEFT JOIN processamento p USING(id_evento)
), t17 AS(SELECT *,row_number() OVER(ORDER BY id_evento) AS pos FROM fonte17)
SELECT (pos-1)/100 AS lote,jsonb_agg(jsonb_build_array(id_evento,nome_evento,data_final,ano,cidade,estado,tipo_corrida,id_agrega_evento,tipo_agregacao,resultado_completo,ativo,ranking,cod_cidade,na_janela,registros_coletados,concluintes,feminino,origem_oficial,percursos,processamentos_com_erro) ORDER BY pos) AS itens FROM t17 GROUP BY 1 ORDER BY 1
