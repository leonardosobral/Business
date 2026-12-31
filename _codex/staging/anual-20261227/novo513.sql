-- 27/12/2026 · Corte anual até 26/12 · Revisão Rotação · Volumes na origem por mês
-- 27/12 · Auditoria da nova carga · 01/01 a 26/12 nos dois anos. Somente provas ativas.
-- Reservas de 2026 descontadas após o filtro de atividade. Coleta exige ao menos uma linha.
WITH reservas AS MATERIALIZED (
 SELECT (x->>'principal')::int AS principal,(x->>'reserva')::int AS id_evento,(x->>'retirar')::int AS retirar,
        (x->>'data_final')::date AS dia
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') x
 WHERE r.id=851 AND r.cell_id=614 AND r.cell_version=1 AND c.version=r.cell_version AND r.sql_text=trim(c.content)
   AND NOT c.archived AND r.frozen AND r.status='ok' AND NOT r.truncated AND r.row_count=57 AND x->>'decisao'='contar_uma_vez'
), cadastro AS MATERIALIZED (
 SELECT id_evento,data_final,extract(year FROM data_final)::int AS ano,extract(month FROM data_final)::int AS mes
 FROM public.tb_evento_corridas
 WHERE ativo IS TRUE AND pais='BR' AND ((data_final >= DATE '2025-01-01' AND data_final < DATE '2025-12-27')
                   OR (data_final >= DATE '2026-01-01' AND data_final < DATE '2026-12-27'))
), calendario AS MATERIALIZED (
 SELECT e.* FROM cadastro e WHERE (SELECT count(*)=20 AND sum(retirar)=14899 FROM reservas)
 AND NOT EXISTS (SELECT 1 FROM reservas d WHERE d.id_evento=e.id_evento AND e.ano=2026)
), por_evento AS (
 SELECT e.ano,e.mes,e.id_evento,e.data_final,count(r.id_resultado) AS brutos,
        count(r.id_resultado) FILTER(WHERE r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE) AS conclusoes,
        count(r.id_resultado) FILTER(WHERE r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE AND r.sexo='F') AS femininas
 FROM calendario e LEFT JOIN public.tb_resultados r ON r.id_evento=e.id_evento
 GROUP BY e.ano,e.mes,e.id_evento,e.data_final
)
SELECT ano,mes,make_date(ano,12,26) AS corte,count(*) AS cadastradas,
 count(*) FILTER(WHERE brutos>0) AS coletadas,count(*) FILTER(WHERE conclusoes>0) AS com_conclusoes,
 sum(conclusoes) AS participacoes,sum(femininas) AS femininas,
 max(data_final) FILTER(WHERE conclusoes>0) AS ultima_prova
FROM por_evento GROUP BY ano,mes ORDER BY ano,mes