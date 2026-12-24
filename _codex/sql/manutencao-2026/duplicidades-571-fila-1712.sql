-- Duplicidades pendentes após a decisão 642 · fila original 626 · 17/12/2026
-- Não somar pares como deduções. Conferir fontes, inscrições, check-ins, vínculos e recusas.
WITH decididos AS MATERIALIZED (
 SELECT (d->>'principal')::int AS manter,(d->>'reserva')::int AS reserva
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') d
 WHERE r.id=642 AND c.id=566 AND c.version=1 AND r.cell_version=c.version
 AND r.status='ok' AND r.frozen AND NOT r.truncated AND NOT c.archived
 AND r.sql_text=trim(c.content) AND d->>'confere'='true'
), fila AS MATERIALIZED (
 SELECT (d->>'id_evento')::int AS a,(d->>'id_b')::int AS b,d
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') d
 WHERE r.id=626 AND c.id=565 AND c.version=1 AND r.cell_version=c.version
 AND r.status='ok' AND r.frozen AND NOT r.truncated AND NOT c.archived AND r.row_count=214 AND r.sql_text=trim(c.content)
)
SELECT (d->>'prioridade')::int AS prioridade,d->>'data_final' AS data_final,a AS id_evento,d->>'prova_a' AS prova_a,
 d->>'cidade_a' AS cidade_a,d->>'uf_a' AS uf_a,(d->>'concluintes_a')::int AS concluintes_a,d->>'percursos_a' AS percursos_a,
 b AS id_b,d->>'prova_b' AS prova_b,d->>'cidade_b' AS cidade_b,d->>'uf_b' AS uf_b,(d->>'concluintes_b')::int AS concluintes_b,
 d->>'percursos_b' AS percursos_b,d->>'diagnostico' AS diagnostico,d->>'conferir' AS conferir,
 (d->>'marcas_iguais')::int AS marcas_iguais,(d->>'duas_na_carga_2026')::boolean AS duas_na_carga_2026,
 (d->>'checkins_a')::int AS checkins_a,(d->>'checkins_b')::int AS checkins_b,(d->>'desvinculacoes')::int AS desvinculacoes,
 (d->>'vinculos_resultados')::boolean AS vinculos_resultados,(d->>'url_inscricao_igual')::boolean AS url_inscricao_igual,
 (d->>'url_resultado_igual')::boolean AS url_resultado_igual
FROM fila
WHERE (SELECT count(*) FROM decididos)=15 AND NOT EXISTS (
 SELECT 1 FROM decididos k WHERE least(k.manter,k.reserva)=a AND greatest(k.manter,k.reserva)=b
)
ORDER BY prioridade,data_final DESC,id_evento,id_b
