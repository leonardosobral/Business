-- 17/12 · Mesma classificação em duas fichas com tempos diferentes · diagnóstico
-- Complemento da execução 492. Lista ativa até 16/12. Nome de arquivo repetido sozinho não comprova duplicação.
-- Comparar 1 a 1 nome, peito, distância e sexo antes de comparar tempos. Só exibir agregados.
-- 44174 e 50140 · conferir Paiçandu antes da próxima carga. Nenhum desconto automático.
WITH urls AS MATERIALIZED (
 SELECT id_evento,data_final,estado,nome_evento,cidade,
    substring(lower(url_resultado) FROM '([^/?#]+[.](clax|pdf))([?#].*)?$') AS arq,
    lower(split_part(url_resultado,'/',3)) AS dom
 FROM public.tb_evento_corridas
 WHERE ativo AND pais='BR' AND data_final BETWEEN DATE '2026-01-01' AND DATE '2026-12-16'
   AND url_resultado<>'' AND nullif(trim(estado),'') IS NOT NULL
), pares AS MATERIALIZED (
 SELECT a.id_evento AS ea,b.id_evento AS eb,a.data_final,a.estado,a.nome_evento AS prova_a,b.nome_evento AS prova_b
 FROM urls a JOIN urls b USING(estado,data_final,dom,arq)
 WHERE a.id_evento<b.id_evento AND a.dom<>'' AND NOT EXISTS (
  SELECT 1 FROM estudo.notebook_runs r CROSS JOIN jsonb_array_elements(r.result->'rows') x
  WHERE r.id=492 AND r.frozen AND r.status='ok' AND (x->>'evento_a')::int=a.id_evento AND (x->>'evento_b')::int=b.id_evento
 )
), ids AS (SELECT ea AS id_evento FROM pares UNION SELECT eb FROM pares),
chaves AS MATERIALIZED (
 SELECT r.id_evento,r.num_peito,r.percurso,r.sexo,upper(trim(r.nome)) AS pessoa,count(*) AS n,
 min(r.data_nascimento) AS nasc,min(r.tempo_total) AS liquido,min(r.tempo_bruto) AS bruto
 FROM ids JOIN public.tb_resultados r USING(id_evento)
 WHERE r.homologado AND r.concluinte AND r.status_final=0
 GROUP BY 1,2,3,4,5
), lados AS (
 SELECT ea,eb,ea AS id_evento FROM pares UNION ALL SELECT ea,eb,eb FROM pares
), conc AS (
 SELECT l.ea,l.eb,c.num_peito,c.percurso,c.sexo,c.pessoa,
  coalesce(sum(n) FILTER(WHERE c.id_evento=ea),0) AS na,coalesce(sum(n) FILTER(WHERE c.id_evento=eb),0) AS nb,
  min(nasc) FILTER(WHERE c.id_evento=ea) AS da,min(nasc) FILTER(WHERE c.id_evento=eb) AS db,
  min(liquido) FILTER(WHERE c.id_evento=ea) AS la,min(liquido) FILTER(WHERE c.id_evento=eb) AS lb,
  min(bruto) FILTER(WHERE c.id_evento=ea) AS ba,min(bruto) FILTER(WHERE c.id_evento=eb) AS bb
 FROM lados l JOIN chaves c USING(id_evento)
 GROUP BY 1,2,3,4,5,6
), conf AS (
 SELECT *,na=1 AND nb=1 AND pessoa<>'' AND num_peito>0 AND percurso>0 AND sexo IN ('M','F') AS ok FROM conc
), conferencia AS (
 SELECT ea,eb,sum(na) AS total_a,sum(nb) AS total_b,
   count(*) FILTER(WHERE ok) AS iguais,
   count(*) FILTER(WHERE ok AND da=db) AS mesmos_nascimentos,
   count(*) FILTER(WHERE ok AND la=lb AND la>time '00:00:00') AS mesmo_tempo,
   count(*) FILTER(WHERE ok AND la=bb AND la>time '00:00:00') AS liquido_a_bruto_b,
   count(*) FILTER(WHERE ok AND lb=ba AND lb>time '00:00:00') AS liquido_b_bruto_a,
   count(*) FILTER(WHERE ok AND ba<la) AS invertidos_a,count(*) FILTER(WHERE ok AND bb<lb) AS invertidos_b
 FROM conf GROUP BY 1,2
)
SELECT p.*,c.total_a,c.total_b,c.iguais,c.mesmos_nascimentos,c.mesmo_tempo,
 c.liquido_a_bruto_b,c.liquido_b_bruto_a,c.invertidos_a,c.invertidos_b
FROM conferencia c JOIN pares p USING(ea,eb)
WHERE c.iguais>=10 AND 2*c.iguais>=least(c.total_a,c.total_b)
ORDER BY c.iguais DESC,p.ea,p.eb
