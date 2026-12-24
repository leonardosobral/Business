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
SELECT ano,extract(month FROM data_final)::int AS mes,make_date(ano,12,16) AS corte,
 count(*) AS cadastradas,count(*) FILTER(WHERE registros_coletados>0) AS coletadas,
 count(*) FILTER(WHERE concluintes>0) AS com_conclusoes,
 sum(coalesce(concluintes,0)) AS participacoes,sum(coalesce(feminino,0)) AS femininas,
 max(data_final) FILTER(WHERE concluintes>0) AS ultima_prova
FROM escopo
WHERE na_janela
GROUP BY ano,extract(month FROM data_final) ORDER BY ano,mes
