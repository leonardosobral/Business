-- Frequência do percurso exato de 5 km em provas de rua com conclusão até 16/12.
SELECT count(*) AS provas,count(*) FILTER(WHERE EXISTS (
 SELECT 1 FROM jsonb_array_elements(percursos) d WHERE (d->>'percurso')::numeric=5 AND (d->>'concluintes')::bigint>0)) AS com_5km
FROM estudo.edicoes_2025_2026_20261216_r2 WHERE ano=2026 AND na_janela AND tipo_corrida='rua' AND concluintes>0
