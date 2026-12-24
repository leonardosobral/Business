-- 17/12 · pendências depois da revisão dos 49 pares · controles 663 e 665
-- Manter as duas pendências do corte e as filas das outras datas.
WITH revisao AS MATERIALIZED (
 SELECT (x->>'a')::int AS a,(x->>'b')::int AS b,x->>'decisao' AS decisao,x->>'criterio' AS criterio
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') x
 WHERE r.id=665 AND c.id=572 AND c.version=1 AND r.cell_version=c.version AND NOT c.archived
 AND r.frozen AND NOT r.truncated AND r.status='ok' AND r.sql_text=trim(c.content) AND x->>'confere'='true'
), fila AS MATERIALIZED (
 SELECT x AS d,(x->>'id_evento')::int AS a,(x->>'id_b')::int AS b
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') x
 WHERE r.id=663 AND c.id=571 AND c.version=1 AND r.cell_version=c.version AND NOT c.archived
 AND r.frozen AND NOT r.truncated AND r.status='ok' AND r.sql_text=trim(c.content) AND r.row_count=199
)
SELECT (d->>'prioridade')::int AS prioridade,d->>'data_final' AS data_final,a AS id_evento,d->>'prova_a' AS prova_a,
 d->>'cidade_a' AS cidade_a,d->>'uf_a' AS uf_a,(d->>'concluintes_a')::int AS concluintes_a,d->>'percursos_a' AS percursos_a,
 b AS id_b,d->>'prova_b' AS prova_b,d->>'cidade_b' AS cidade_b,d->>'uf_b' AS uf_b,(d->>'concluintes_b')::int AS concluintes_b,
 d->>'percursos_b' AS percursos_b,d->>'diagnostico' AS diagnostico,coalesce(r.criterio,d->>'conferir') AS conferir,
 (d->>'marcas_iguais')::int AS marcas_iguais,(d->>'duas_na_carga_2026')::boolean AS duas_na_carga_2026,
 (d->>'checkins_a')::int AS checkins_a,(d->>'checkins_b')::int AS checkins_b,(d->>'desvinculacoes')::int AS desvinculacoes,
 (d->>'vinculos_resultados')::boolean AS vinculos_resultados,(d->>'url_inscricao_igual')::boolean AS url_inscricao_igual,
 (d->>'url_resultado_igual')::boolean AS url_resultado_igual
FROM fila LEFT JOIN revisao r USING(a,b) WHERE (SELECT count(*) FROM revisao)=49 AND (r.decisao IS NULL OR r.decisao='Pendente')
ORDER BY prioridade,data_final DESC,id_evento,id_b
