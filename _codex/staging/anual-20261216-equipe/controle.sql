-- BQC anual 2026 | controle de carga mensal | comparação até 16/12 de cada ano.
-- Mesmas regras da carga 458. Um registro de resultado homologado com status 0
-- e conclusão confirmada conta uma vez. Não se exige tempo positivo no total.
-- O calendário inclui inativos e cancelados. Coleta significa ao menos uma linha bruta.
WITH calendario AS MATERIALIZED (
 SELECT id_evento, data_final, extract(year FROM data_final)::int AS ano,
        extract(month FROM data_final)::int AS mes
 FROM public.tb_evento_corridas
 WHERE pais='BR' AND ((data_final >= DATE '2025-01-01' AND data_final < DATE '2025-12-17')
                   OR (data_final >= DATE '2026-01-01' AND data_final < DATE '2026-12-17'))
), por_evento AS (
 SELECT e.ano,e.mes,e.id_evento,e.data_final,count(r.id_resultado) AS brutos,
        count(r.id_resultado) FILTER(WHERE r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE) AS conclusoes,
        count(r.id_resultado) FILTER(WHERE r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE AND r.sexo='F') AS femininas
 FROM calendario e LEFT JOIN public.tb_resultados r ON r.id_evento=e.id_evento
 GROUP BY e.ano,e.mes,e.id_evento,e.data_final
)
SELECT ano,mes,make_date(ano,12,16) AS corte,count(*) AS cadastradas,
 count(*) FILTER(WHERE brutos>0) AS coletadas,count(*) FILTER(WHERE conclusoes>0) AS com_conclusoes,
 sum(conclusoes) AS participacoes,sum(femininas) AS femininas,
 max(data_final) FILTER(WHERE conclusoes>0) AS ultima_prova
FROM por_evento GROUP BY ano,mes ORDER BY ano,mes
