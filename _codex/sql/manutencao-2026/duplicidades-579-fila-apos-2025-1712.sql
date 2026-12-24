-- Fila após a revisão de 2025. As recoletas e conflitos permanecem documentados na 578.
WITH revisao AS MATERIALIZED (
 SELECT (d->>'a')::int AS a,(d->>'b')::int AS b FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') d
 WHERE r.id=689 AND c.id=578 AND c.version=1 AND r.cell_version=c.version AND NOT c.archived AND r.frozen
 AND r.status='ok' AND NOT r.truncated AND r.sql_text=trim(c.content) AND r.row_count=139 AND d->>'confere'='true'
), fila AS MATERIALIZED (
 SELECT x AS d,(x->>'id_evento')::int AS a,(x->>'id_b')::int AS b
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') x
 WHERE r.id=672 AND c.id=577 AND c.version=1 AND r.cell_version=c.version AND NOT c.archived
 AND r.frozen AND NOT r.truncated AND r.status='ok' AND r.sql_text=trim(c.content) AND r.row_count=152
)
SELECT (d->>'prioridade')::int AS prioridade,d->>'data_final' AS data_final,a AS id_evento,d->>'prova_a' AS prova_a,
 d->>'cidade_a' AS cidade_a,d->>'uf_a' AS uf_a,(d->>'concluintes_a')::int AS concluintes_a,d->>'percursos_a' AS percursos_a,
 b AS id_b,d->>'prova_b' AS prova_b,d->>'cidade_b' AS cidade_b,d->>'uf_b' AS uf_b,(d->>'concluintes_b')::int AS concluintes_b,
 d->>'percursos_b' AS percursos_b,d->>'diagnostico' AS diagnostico,d->>'conferir' AS conferir,
 (d->>'marcas_iguais')::int AS marcas_iguais,(d->>'duas_na_carga_2026')::boolean AS duas_na_carga_2026,
 (d->>'checkins_a')::int AS checkins_a,(d->>'checkins_b')::int AS checkins_b,(d->>'desvinculacoes')::int AS desvinculacoes,
 (d->>'vinculos_resultados')::boolean AS vinculos_resultados,(d->>'url_inscricao_igual')::boolean AS url_inscricao_igual,
 (d->>'url_resultado_igual')::boolean AS url_resultado_igual
FROM fila LEFT JOIN revisao r USING(a,b) WHERE (SELECT count(*) FROM revisao)=139 AND r.a IS NULL ORDER BY prioridade,data_final DESC,id_evento,id_b
