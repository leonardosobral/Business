from revisar33 import *
s=r"""WITH foco AS (
 SELECT r.id_evento,trim(r.nome_categoria) cat, r.percurso AS km,count(*) n,
 min(2026-extract(year from r.data_nascimento)) filter(where 2026-extract(year from r.data_nascimento) between 0 and 120) AS menor,
 max(2026-extract(year from r.data_nascimento)) filter(where 2026-extract(year from r.data_nascimento) between 0 and 120) AS maior
 FROM public.tb_resultados r JOIN public.tb_evento_corridas e USING(id_evento)
 WHERE e.ativo IS TRUE AND e.pais='BR' AND e.data_final BETWEEN DATE '2026-01-01' AND DATE '2026-12-16'
 AND r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE
 AND (r.id_evento in (35905,35906,43084,43376,44769,44772,47268) OR r.nome_categoria ~* '(?:AT[EÉé]|\m[MF]\d{1,2} +\d{2}\+?$)')
 GROUP BY 1,2,3
)
SELECT jsonb_build_object('exemplos',(SELECT jsonb_agg(jsonb_build_array(id_evento,cat,km,n,menor,maior) ORDER BY id_evento,cat,km) FROM foco WHERE id_evento in (35905,35906,43084,43376,44769,44772,47268) AND cat ~* '^[MF]\d+ +\d'),
 'duvidas',(SELECT jsonb_agg(jsonb_build_array(cat,km,n,lo,hi)) FROM (SELECT cat,km,sum(n)n,min(menor)lo,max(maior)hi FROM foco WHERE cat ~* '^[MF]\d+ +\d{2}\+?$' GROUP BY 1,2)v),
 'ate',(SELECT jsonb_agg(jsonb_build_array(cat,n,public.extrair_faixa_etaria(cat)::int4range::text)) FROM (SELECT cat,sum(n)n FROM foco WHERE cat ~* '\m\d+\s+AT[EÉé]\s+\d+\s+ANOS?\M' GROUP BY 1) v),
 'controle',md5(pg_get_functiondef('public.extrair_faixa_etaria(text)'::regprocedure)))::text AS payload"""
r=query(s)
assert r['controle']==read33('livefunc')['hash']
save33('expressoes',r)
print(r['duvidas'][:32]);print(len(r['ate']),sum(x[1]for x in r['ate']),r['ate'][:4])
