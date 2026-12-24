from revisar33 import *
sql=r"""WITH base AS MATERIALIZED (
 SELECT trim(r.nome_categoria) cat,count(*) n FROM public.tb_resultados r JOIN public.tb_evento_corridas e USING(id_evento)
 WHERE e.ativo IS TRUE AND e.pais='BR' AND e.data_final BETWEEN DATE '2026-01-01' AND DATE '2026-12-16'
 AND r.status_final=0 AND r.homologado IS TRUE AND r.concluinte IS TRUE
 AND r.nome_categoria ~ '[0-9]' AND length(r.nome_categoria)<=90
 GROUP BY 1
)
SELECT jsonb_build_object('rotinas',(SELECT jsonb_agg(jsonb_build_array(proname,position('idade_range' in split_part(lower(prosrc),'on conflict (id_evento,percurso,num_peito)',2)), (SELECT jsonb_agg(trim(l)) FROM regexp_split_to_table(lower(prosrc),chr(10)) l WHERE l like '%idade_range%' or l like '%nome_categoria%' or l like '%on conflict%' or l like '%extrair_faixa_etaria%'))) from pg_proc where proname in ('gera_resultados','nova_gera_resultados')),
'categorias',(SELECT jsonb_agg(jsonb_build_array(cat,n) order by n desc,cat) from base where cat !~ '[@]' and (n>=5 OR cat ~* '^(?:[MF][ -]?)?([0-9]{2})[ /-]?([0-9]{2})$')),
'total',(select count(*) from base),'md',md5(pg_get_functiondef('public.extrair_faixa_etaria(text)'::regprocedure)))::text AS payload"""
r=query(sql)
assert r['md']==read33('livefunc')['hash']
print(r['rotinas'],r['total'],len(r['categorias']))
save33('rotulos2026',r)
