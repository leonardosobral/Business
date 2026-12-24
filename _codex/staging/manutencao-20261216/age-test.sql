WITH fonte AS (
 SELECT f.idade_range AS faixa,
  count(*) AS n,
  count(*) FILTER(WHERE r.data_nascimento<=f.data_evento AND 2026-extract(year FROM r.data_nascimento) BETWEEN 0 AND 120) AS nasc
 FROM estudo.fat_perfil_br_2026_20261216 f
 LEFT JOIN public.tb_resultados r USING(id_resultado)
 GROUP BY 1
), limites AS (
 SELECT *,n-nasc AS sem,lower(faixa) AS li,upper(faixa)-1 AS ls,
 coalesce(NOT isempty(faixa) AND lower(faixa) BETWEEN 0 AND 120 AND (upper(faixa) IS NULL OR upper(faixa)<=121),false) AS ok FROM fonte
), grupos AS (
 SELECT *,ok AND (li>=70 OR ls<14 OR (li>=14 AND ls<20) OR (li>=20 AND ls<70 AND li/5=ls/5)) AS cinco,
 ok AND (li>=70 OR ls<20 OR (li>=20 AND ls<70 AND li/10=ls/10)) AS dez,
 ok AND (li>=70 OR ls<30 OR (li>=30 AND ls<70 AND li/10=ls/10)) AS trinta
 FROM limites
)
SELECT jsonb_build_object('total',sum(n),'nasc',sum(nasc),'sem',sum(sem) FILTER(WHERE faixa IS NULL),'inv',sum(sem) FILTER(WHERE NOT ok AND faixa IS NOT NULL),'cinco',sum(sem) FILTER(WHERE cinco),'dez',sum(sem) FILTER(WHERE dez),'ate29',sum(sem) FILTER(WHERE trinta),
'largas',(SELECT jsonb_object_agg(faixa::text,sem) FROM (SELECT * FROM grupos WHERE ok AND dez IS NOT TRUE ORDER BY sem DESC LIMIT 18) t))::text AS payload FROM grupos
