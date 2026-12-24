-- Fila do calendário anual · impacto de possíveis duplicidades na execução 617
-- A fila de 609 já separa 495, 502 e 589. Somente pares com as duas fichas na foto e na janela de coleta.
-- Uma dupla pode integrar um grupo maior. Coincidências não equivalem a descontos.
WITH fila AS MATERIALIZED (
 SELECT (x->>'a')::int AS a, (x->>'b')::int AS b,(x->>'dia')::date AS dia, x->>'diagnostico' AS diagnostico,
 (x->>'iguais')::int AS iguais,(x->>'concluintes_a')::int AS orig_a,(x->>'concluintes_b')::int AS orig_b
 FROM estudo.notebook_runs n JOIN estudo.notebook_cells c ON c.id=n.cell_id CROSS JOIN jsonb_array_elements(n.result->'rows') x
 WHERE n.id=618 AND n.cell_id=561 AND c.version=1 AND n.cell_version=c.version AND n.frozen AND NOT n.truncated
 AND NOT c.archived AND n.sql_text=trim(c.content) AND n.status='ok' AND n.row_count=221 AND x->>'dia' LIKE '2026-%'
), refs AS (
 SELECT f.*,a.na_janela IS TRUE AND a.ativo IS TRUE AND a.ano=2026 AND a.id_evento NOT IN (48389,50140,50138,42896,44367,59916) AS entra_a,
 b.na_janela IS TRUE AND b.ativo IS TRUE AND b.ano=2026 AND b.id_evento NOT IN (48389,50140,50138,42896,44367,59916) AS entra_b,
 coalesce(a.concluintes,0) AS total_a,coalesce(b.concluintes,0) AS total_b,a.feminino AS fem_a,b.feminino AS fem_b,
 a.tipo_corrida AS tipo_a,b.tipo_corrida AS tipo_b,a.estado AS estado_a,b.estado AS estado_b,
 a.id_agrega_evento AS agregador_a,b.id_agrega_evento AS agregador_b,a.percursos AS percurso_a,b.percursos AS percurso_b
 FROM fila f LEFT JOIN estudo.edicoes_2025_2026_20261217 a ON a.id_evento=f.a LEFT JOIN estudo.edicoes_2025_2026_20261217 b ON b.id_evento=f.b
)
SELECT *,entra_a AND entra_b AS ambas_na_edicao,orig_a=total_a AND orig_b=total_b AS volumes_conferem
FROM refs ORDER BY iguais DESC,dia DESC,a,b
