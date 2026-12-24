-- Fila de revisão após as nove contagens únicas de 17/12 · pares ativos de 2025 a 2027
-- Triagens 609, 618, 619 e 620. Exclui descartes e as decisões de 495, 502, 589 e 621.
-- Reexecutar as fontes e versionar os números de execução ao fazer outra rodada.
WITH fotos AS (
 SELECT n.id,n.result->'rows' AS dados
 FROM estudo.notebook_runs n JOIN estudo.notebook_cells c ON c.id=n.cell_id
 WHERE n.frozen AND NOT n.truncated AND n.status='ok' AND n.cell_version=1 AND NOT c.archived AND n.sql_text=trim(c.content)
 AND c.version=n.cell_version AND (n.id,n.cell_id,n.row_count) IN ((609,560,15),(618,561,221),(619,562,73),(620,563,16),(621,564,7))
), casos AS (
 SELECT (x->>'id_a')::int AS a,(x->>'id_b')::int AS b, x AS v, left(p->>'prioridade',1) AS grupo
 FROM fotos f CROSS JOIN jsonb_array_elements(f.dados) p CROSS JOIN jsonb_array_elements(p->'itens') x
 WHERE f.id=609 AND left(p->>'prioridade',1) IN ('0','1','2','3','4','7')
), confirmados AS (
 SELECT (x->>'principal')::int AS principal,(x->>'reserva')::int AS reserva FROM fotos f
 CROSS JOIN jsonb_array_elements(f.dados) x WHERE f.id=621 AND x->>'confere'='true'
), marcas AS (
 SELECT (x->>'a')::int AS a,(x->>'b')::int AS b,x AS m FROM fotos f
 CROSS JOIN jsonb_array_elements(f.dados) x WHERE f.id=618
), anual AS (
 SELECT (x->>'a')::int AS a,(x->>'b')::int AS b,(x->>'ambas_na_edicao')::boolean AS ambas FROM fotos f
 CROSS JOIN jsonb_array_elements(f.dados) x WHERE f.id=619
), atributos AS (
 SELECT (x->>'a')::int AS a,(x->>'b')::int AS b,x AS detalhe FROM fotos f
 CROSS JOIN jsonb_array_elements(f.dados) x WHERE f.id=620
)
SELECT CASE WHEN u.ambas AND (m->>'iguais')::int>0 THEN 1 WHEN u.ambas THEN 2 WHEN v->>'dia' LIKE '2027-%' THEN 3
 WHEN v->>'dia' LIKE '2026-%' THEN 4 ELSE 5 END AS prioridade,
 (v->>'dia')::date AS data_final,u.ambas AS duas_na_carga_2026,a AS id_evento,v->'a'->>'nome' AS prova_a,v->'a'->>'cidade' AS cidade_a,v->'a'->>'uf' AS uf_a,
 b AS id_b,v->'b'->>'nome' AS prova_b,v->'b'->>'cidade' AS cidade_b,v->'b'->>'uf' AS uf_b,
 m->>'diagnostico' AS diagnostico,(m->>'iguais')::int AS marcas_iguais,
 (m->>'positivos_a')::int AS positivos_a,(m->>'positivos_b')::int AS positivos_b,
 (m->>'concluintes_a')::int AS concluintes_a,(m->>'concluintes_b')::int AS concluintes_b,
 (v->>'proteger_contas')::boolean AS vinculos_resultados,(m->>'checkins_a')::int AS checkins_a,(m->>'checkins_b')::int AS checkins_b,(m->>'recusas')::int AS desvinculacoes,
 (detalhe->>'nascimento')::int AS nascimentos_diferentes,(detalhe->>'faixa')::int AS faixas_diferentes,
 v->>'rever' AS conferir,(v->>'resultado_igual')::boolean AS url_resultado_igual,(v->>'inscricao_igual')::boolean AS url_inscricao_igual,
 v->'a'->>'distancias' AS percursos_a,v->'b'->>'distancias' AS percursos_b
FROM casos JOIN marcas USING(a,b) LEFT JOIN anual u USING(a,b) LEFT JOIN atributos d USING(a,b)
WHERE (SELECT count(*) FROM fotos)=5 AND (SELECT count(*) FROM confirmados)=7
AND NOT EXISTS(SELECT 1 FROM confirmados k WHERE least(k.principal,k.reserva)=a AND greatest(k.principal,k.reserva)=b)
ORDER BY prioridade,marcas_iguais DESC,data_final DESC,id_evento,id_b
