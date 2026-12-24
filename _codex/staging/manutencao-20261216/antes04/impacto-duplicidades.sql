-- Complemento · Impacto da contagem única no rascunho anual de 16/12/2026
-- Cenário por mês e total (mês 0). Denominador = chegadas elegíveis, não atletas únicos.
-- Referências fixas. Se a conciliação dos dois lados falhar, não emitir números.
WITH mapa AS MATERIALIZED (
 SELECT (x->>'principal')::int AS principal,(x->>'reserva')::int AS reserva,
        (x->>'retirar')::int AS retirar,(x->>'feminino_reserva')::int AS feminino,
        (x->>'data_final')::date AS dia
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') x
 WHERE r.id=393 AND r.cell_id=481 AND r.cell_version=1 AND c.notebook_id=70 AND NOT c.archived
   AND c.version=r.cell_version AND r.sql_text=trim(c.content) AND r.status='ok' AND r.frozen
   AND NOT r.truncated AND r.row_count=49 AND x->>'decisao'='contar_uma_vez'
), lados AS MATERIALIZED (
 SELECT principal AS id_evento,retirar,feminino,dia FROM mapa
 UNION ALL
 SELECT reserva,retirar,feminino,dia FROM mapa
), base AS MATERIALIZED (
 SELECT id_evento,data_final,concluintes,feminino,registros_coletados
 FROM estudo.edicoes_2025_2026_20261216 WHERE ano=2026 AND na_janela
), fato AS MATERIALIZED (
 SELECT f.id_evento,f.data_evento,count(*) AS n,count(*) FILTER(WHERE f.sexo='F') AS feminino
 FROM lados l JOIN estudo.fat_perfil_br_2026_20261216 f ON f.id_evento=l.id_evento
 GROUP BY 1,2
), controle AS (
 SELECT count(*)=36 AND count(DISTINCT l.id_evento)=36 AND sum(l.retirar)=28288
    AND count(*) FILTER(WHERE l.dia=b.data_final AND l.dia=f.data_evento
    AND l.retirar=b.concluintes AND l.retirar=f.n AND l.retirar>0
    AND l.feminino=b.feminino AND l.feminino=f.feminino)=36 AS ok
 FROM lados l LEFT JOIN base b USING(id_evento) LEFT JOIN fato f USING(id_evento)
), linhas AS (
 SELECT extract(month FROM b.data_final)::int AS mes,b.id_evento,b.concluintes,b.registros_coletados,
        b.feminino,m.reserva,m.retirar
 FROM base b LEFT JOIN mapa m ON m.reserva=b.id_evento
 WHERE (SELECT ok FROM controle) AND (SELECT sum(concluintes) FROM base)=6876963
), painel AS (
 SELECT coalesce(mes,0) AS mes,count(*) AS fichas,count(reserva) AS fichas_repetidas,
   count(*) FILTER(WHERE reserva IS NULL) AS provas_revisadas,
   count(*) FILTER(WHERE registros_coletados>0 AND reserva IS NULL) AS com_coleta_revisadas,
   count(*) FILTER(WHERE concluintes>0) AS com_conclusoes,
   count(*) FILTER(WHERE concluintes>0 AND reserva IS NULL) AS com_conclusoes_revisadas,
   sum(concluintes) AS conclusoes,coalesce(sum(retirar),0) AS retiradas,
   sum(concluintes) FILTER(WHERE reserva IS NULL) AS conclusoes_revisadas,
   sum(feminino) FILTER(WHERE reserva IS NULL) AS femininas_revisadas
 FROM linhas GROUP BY GROUPING SETS (mes,())
)
SELECT mes,fichas,fichas_repetidas,provas_revisadas,com_coleta_revisadas,com_conclusoes,
       com_conclusoes_revisadas,conclusoes,retiradas,conclusoes_revisadas,
       round(100.0*retiradas/nullif(conclusoes,0),3) AS percentual_repetido,
       femininas_revisadas,round(100.0*femininas_revisadas/nullif(conclusoes_revisadas,0),2) AS percentual_feminino
FROM painel WHERE fichas>0 ORDER BY mes
