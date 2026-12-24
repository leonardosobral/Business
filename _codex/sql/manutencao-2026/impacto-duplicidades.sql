-- Complemento · Impacto mensal de inativos e duplicidades em 2026. Mês zero = total até 16/12.
-- A triagem lê inclusive as fichas inativas para identificar sobreposição. Só os ativos entram no estudo.
-- Para a primeira base de 16/12, exigimos que todos os IDs da janela ainda existam na mesma data.
-- Base de referência congelada em 16/12, conferida com o cadastro na execução.
-- O status precisa estar ativo no congelamento e na origem, antes de aplicar o mapa de duplicidades.
WITH reservas AS MATERIALIZED (
 SELECT (x->>'principal')::int AS principal,(x->>'reserva')::int AS id_evento,(x->>'retirar')::int AS retirar,
        (x->>'data_final')::date AS dia
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') x
 WHERE r.id=393 AND r.cell_id=481 AND r.cell_version=1 AND c.version=r.cell_version AND r.sql_text=trim(c.content)
   AND NOT c.archived AND r.frozen AND r.status='ok' AND NOT r.truncated AND r.row_count=49 AND x->>'decisao'='contar_uma_vez'
), validas AS MATERIALIZED (
 SELECT e.* FROM estudo.edicoes_2025_2026_20261216 e
 JOIN public.tb_evento_corridas v ON v.id_evento=e.id_evento AND v.ativo IS TRUE AND v.pais='BR' AND v.data_final=e.data_final
 WHERE e.ativo IS TRUE
), controle_ativo AS (
 SELECT count(*)=18 AND count(DISTINCT r.id_evento)=18 AND count(DISTINCT r.principal)=18
 AND sum(r.retirar)=14144 AND count(*) FILTER(WHERE p.concluintes=r.retirar AND c.concluintes=r.retirar
   AND p.data_final=r.dia AND c.data_final=r.dia AND p.ano=2026 AND c.ano=2026)=18 AS ok
 FROM reservas r LEFT JOIN validas p ON p.id_evento=r.principal
 LEFT JOIN estudo.edicoes_2025_2026_20261216 c ON c.id_evento=r.id_evento
), escopo AS MATERIALIZED (
 SELECT e.* FROM validas e
 WHERE (SELECT ok FROM controle_ativo)
 AND NOT EXISTS (SELECT 1 FROM reservas d WHERE d.id_evento=e.id_evento AND e.ano=2026)
)
, linhas AS (
 SELECT extract(month FROM b.data_final)::int AS mes,b.id_evento,b.concluintes,b.registros_coletados,
        b.feminino,r.id_evento AS reserva, a.id_evento IS NOT NULL AS ativa,e.id_evento IS NOT NULL AS entra
 FROM estudo.edicoes_2025_2026_20261216 b
 LEFT JOIN validas a USING(id_evento) LEFT JOIN escopo e USING(id_evento) LEFT JOIN reservas r USING(id_evento)
 WHERE b.ano=2026 AND b.na_janela AND (SELECT ok FROM controle_ativo)
 AND NOT EXISTS (SELECT 1 FROM estudo.edicoes_2025_2026_20261216 t LEFT JOIN public.tb_evento_corridas v
    ON t.id_evento=v.id_evento AND v.pais='BR' AND t.data_final=v.data_final
    WHERE t.ano=2026 AND t.na_janela AND (v.id_evento IS NULL OR t.ativo IS DISTINCT FROM v.ativo))
), painel AS (
 SELECT coalesce(mes,0) AS mes,count(*) AS fichas,count(*) FILTER(WHERE NOT ativa) AS inativas,
   count(*) FILTER(WHERE ativa) AS ativas,count(reserva) FILTER(WHERE ativa) AS copias_ativas,
   count(*) FILTER(WHERE entra) AS provas_revisadas,
   count(*) FILTER(WHERE registros_coletados>0 AND entra) AS com_coleta_revisadas,
   count(*) FILTER(WHERE concluintes>0 AND entra) AS com_conclusoes_revisadas,
   sum(concluintes) AS conclusoes,coalesce(sum(concluintes) FILTER(WHERE NOT ativa),0) AS por_inatividade,
   coalesce(sum(concluintes) FILTER(WHERE reserva IS NOT NULL AND NOT ativa),0) AS copias_ja_inativas,
   coalesce(sum(concluintes) FILTER(WHERE reserva IS NOT NULL AND ativa),0) AS por_duplicidade_adicional,
   sum(concluintes) FILTER(WHERE entra) AS conclusoes_revisadas,
   sum(feminino) FILTER(WHERE entra) AS femininas_revisadas
 FROM linhas GROUP BY GROUPING SETS (mes,())
)
SELECT mes,fichas,inativas,ativas,copias_ativas,provas_revisadas,com_coleta_revisadas,com_conclusoes_revisadas,
       conclusoes,por_inatividade,copias_ja_inativas,por_duplicidade_adicional,conclusoes_revisadas,
       femininas_revisadas,round(100.0*femininas_revisadas/nullif(conclusoes_revisadas,0),2) AS percentual_feminino
FROM painel WHERE fichas>0 AND conclusoes=por_inatividade+por_duplicidade_adicional+conclusoes_revisadas ORDER BY mes
