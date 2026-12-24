-- Anual 2026. Atividades de 01/01 a 16/12. Somar volumes antes de descontar exclusões e obter percentuais.
WITH fontes AS (
 SELECT column1 AS id,column2 AS inicio,column3 AS fim_exclusivo FROM (VALUES
 (431::bigint,'2026-01-01','2026-05-01'),
 (432::bigint,'2026-05-01','2026-09-01'),
 (433::bigint,'2026-09-01','2026-12-17')) t
), blocos AS MATERIALIZED (
 SELECT r.id,r.result->'rows' AS linhas FROM fontes f JOIN estudo.notebook_runs r USING(id)
 WHERE r.frozen AND r.status='ok' AND NOT r.truncated AND r.row_count>0
   AND jsonb_array_length(r.result->'rows')=r.row_count
   AND NOT EXISTS (
    SELECT 1 FROM jsonb_array_elements(r.result->'rows') x
    WHERE x->>'inicio' IS DISTINCT FROM f.inicio OR x->>'fim_exclusivo' IS DISTINCT FROM f.fim_exclusivo
      OR x->>'brutos' IS NULL OR x->>'com_indicacao_delete' IS NULL
      OR (x->>'com_indicacao_delete')::bigint NOT BETWEEN 0 AND (x->>'brutos')::bigint
   )
), a AS (
 SELECT x->>'type' AS type,sum((x->>'brutos')::bigint)::bigint AS brutos,
        sum((x->>'com_indicacao_delete')::bigint)::bigint AS com_indicacao_delete
 FROM blocos CROSS JOIN jsonb_array_elements(linhas) x
 WHERE (SELECT count(*) FROM blocos)=3 GROUP BY 1
), b AS (
 SELECT sum(brutos) AS registros_no_periodo,
        coalesce(sum(brutos) FILTER(WHERE type IS NULL),0) AS tipo_nulo,
        sum(brutos-com_indicacao_delete) FILTER(WHERE type IS NOT NULL) AS denominador
 FROM a
)
SELECT a.type,a.brutos-a.com_indicacao_delete AS total,a.com_indicacao_delete,b.*,
       (a.brutos-a.com_indicacao_delete)*100.0/nullif(b.denominador,0) AS percentual
FROM a CROSS JOIN b WHERE a.type IS NOT NULL ORDER BY total DESC,a.type
