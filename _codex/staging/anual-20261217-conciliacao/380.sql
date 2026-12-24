-- Conciliação 17/12 · Alfa e Z em períodos equivalentes · derivada da célula 504, revisão 1.
-- Corte em 16/12. Calendário 505/506 e deduções 495 + 502. Complementos operacionais observados na execução.
-- Alfa e Z. Idade em 31/12 de cada ano. Comparação com a mesma janela de 2025.
-- Diferença entre as parcelas no total de conclusões do gênero. Inclui idades desconhecidas no denominador.
WITH fontes AS (SELECT column1 AS id,column2 AS periodo FROM (VALUES(512,'ate_16_12'),(524,'ate_16_12'))t),
r AS(SELECT f.periodo,x.value AS v FROM fontes f JOIN estudo.notebook_runs n USING(id) CROSS JOIN LATERAL jsonb_array_elements(n.result->'rows')x WHERE n.frozen AND n.status='ok' AND NOT n.truncated),
a AS(SELECT (v->>'ano')::int AS ano,periodo,v->>'sexo' AS sexo,sum((v->>'total')::bigint) FILTER(WHERE v->>'categoria' IN('Alfa','Geração Z')) AS jovens,max((v->>'denominador')::bigint) AS total FROM r WHERE v->>'bloco'='geracao' GROUP BY 1,2,3),
b AS(SELECT *,100.0*jovens/nullif(total,0) AS percentual FROM a)
SELECT b.*,c.ano AS ano_base,c.jovens AS jovens_base,c.total AS total_base,c.percentual AS percentual_base,b.percentual-c.percentual AS diferenca_pp FROM b JOIN b c ON b.periodo=c.periodo AND b.sexo=c.sexo AND c.ano<b.ano WHERE b.ano=2026 AND c.ano=2025 ORDER BY b.sexo
