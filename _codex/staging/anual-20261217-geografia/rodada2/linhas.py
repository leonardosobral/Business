from verificar import *
import runpy; s=runpy.run_path(str(W/"impacto.py"))["s"]
s2=s.split("SELECT jsonb_build_object(")[0]+"""SELECT jsonb_build_object(
 'medidas',(select jsonb_agg(to_jsonb(t)) from (
 select periodo, case when chave is null then 'sem resumo' when exato then 'confere' else 'divergência' end AS estado, count(*) as linhas,count(distinct id_evento) AS eventos,sum(ok) AS elegiveis,sum(q) resumo,
 count(*) filter(where tipo and not semtipo) AS tipo_alterado,
 count(*) filter(where mistura) AS linhas_mistas, sum(ok) filter(where mistura) AS elegiveis_mistas,
 count(*) filter(where semtipo and tipo) as perderia_tipo, sum(ok) filter(where inteiro=0) AS kmzero
 from dados cross join lateral (values ('geral',true),('2026',anual)) v(periodo,ativa)
 where frac and ativa group by 1,2) t),
 'excecoes',(select jsonb_agg(to_jsonb(t)) from (select id_evento,percurso,inteiro,ok,q,n,ins,duplas from dados where frac and anual and not exato order by ok desc)t),
 'decimal_21_42',(select jsonb_agg(to_jsonb(t)) from (select percurso,sum(ok) AS elegiveis from dados where frac and anual and inteiro in (21,42) group by 1 order by 1)t),
 'check',(select jsonb_build_array(version,md5(content)) from estudo.notebook_cells where id=478 and notebook_id=70),
 'vwmd',md5(replace(pg_get_viewdef('public.vw_evento_corridas'::regclass,false),chr(13),'')),
 'vw_checks',(select jsonb_build_array(count(*),count(*) filter(where attcollation<>t.typcollation)) from pg_attribute a join pg_type t on a.atttypid=t.oid where attrelid='public.vw_evento_corridas'::regclass and attnum>0 and not attisdropped))::text AS payload"""
m=query(s2);keep('linhas',m);print(m)
