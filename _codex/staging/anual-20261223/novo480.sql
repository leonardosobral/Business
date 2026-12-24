-- 23/12/2026 · Corte anual até 22/12 · Triagem de duplicidades
-- Complemento · Resultados iguais em provas com nomes diferentes
-- Apenas triagem. Nunca descontar nem somar as coincidências sem conferir as fontes.
-- Mesmo dia final, Brasil e UF. Buscamos pelo menos três coincidências entre os
-- peitos positivos divisíveis por 19 nas duas provas. Só então comparamos a prova inteira.
-- A amostra pode perder provas pequenas, duplicações parciais, mudanças de data, UF ou numeração.
WITH provas AS MATERIALIZED (
 SELECT id_evento,nome_evento,data_final,estado,count(*) OVER(PARTITION BY estado,data_final) AS qtd
 FROM public.tb_evento_corridas
 WHERE pais='BR' AND data_final BETWEEN DATE '2026-01-01'
   AND DATE '2026-12-22'
   AND nullif(trim(estado),'') IS NOT NULL
), amostra AS MATERIALIZED (
 SELECT p.id_evento,p.estado,p.data_final,t.num_peito,t.percurso,t.tempo_total,t.sexo
 FROM provas p JOIN public.tb_resultados t USING(id_evento)
 WHERE p.qtd>1 AND t.status_final=0 AND t.concluinte AND t.homologado
   AND t.num_peito>0 AND mod(t.num_peito,19)=0 AND t.percurso>0 AND t.tempo_total>TIME '00:00:00' AND t.sexo IN ('F','M')
), pares AS MATERIALIZED (
 SELECT a.id_evento AS evento_a,b.id_evento AS evento_b
 FROM amostra a JOIN amostra b USING(estado,data_final,num_peito,percurso,tempo_total,sexo)
 WHERE a.id_evento<b.id_evento
 GROUP BY 1,2 HAVING count(DISTINCT a.num_peito)>=3
), lados AS (
 SELECT evento_a,evento_b,evento_a AS id_evento FROM pares
 UNION ALL
 SELECT evento_a,evento_b,evento_b AS id_evento FROM pares
), chaves AS (
 SELECT l.evento_a,l.evento_b,t.num_peito,t.percurso,t.tempo_total,t.sexo,
        count(*) FILTER(WHERE t.id_evento=l.evento_a) AS na,
        count(*) FILTER(WHERE t.id_evento=l.evento_b) AS nb
 FROM lados l JOIN public.tb_resultados t USING(id_evento)
 WHERE t.status_final=0 AND t.concluinte AND t.homologado
 GROUP BY 1,2,3,4,5,6
), coincidencias AS MATERIALIZED (
 SELECT evento_a,evento_b,sum(na) AS total_a,sum(nb) AS total_b,
   count(*) FILTER(WHERE na=1 AND nb=1 AND num_peito>0 AND percurso>0 AND tempo_total>TIME '00:00:00' AND sexo IN ('F','M')) AS iguais
 FROM chaves GROUP BY 1,2
)
SELECT a.data_final,a.estado,c.evento_a,a.nome_evento AS prova_a,c.total_a,
       c.evento_b,b.nome_evento AS prova_b,c.total_b,c.iguais AS coincidencias,
       round(100.0*c.iguais/least(c.total_a,c.total_b),2) AS pct_da_menor
FROM coincidencias c JOIN provas a ON a.id_evento=c.evento_a JOIN provas b ON b.id_evento=c.evento_b
WHERE c.iguais>=10 AND 2*c.iguais>=least(c.total_a,c.total_b)
ORDER BY c.iguais DESC,c.evento_a,c.evento_b