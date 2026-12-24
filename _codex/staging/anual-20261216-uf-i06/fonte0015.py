from filer477 import *
sql0015="""WITH eventos(id) as (values(46804),(40541),(41495),(41064),(47201),(45955),(47353),(49526),(59171)),
origem as materialized (
 select t.id_evento::int id_evento,t.categoria, count(*) n,count(nullif(trim(t.data_nascimento),'')) nasc
 from public.tb_resultados_temp t join eventos e ON t.id_evento=e.id::text
 where EXISTS(select 1 from public.tb_resultados r where r.id_evento=e.id and r.chave_processamento=t.chave_processamento)
 group by 1,2)
select jsonb_build_object('cad',(select jsonb_agg(jsonb_build_object('id',e.id_evento,'url',split_part(e.url_resultado,'?',1),'site',split_part(e.url_hotsite,'?',1),'crono',e.cronometragem,'local',e.id_localidade,'org',nullif(trim(e.organizador),'') is not null))FROM public.tb_evento_corridas e JOIN eventos p ON p.id=e.id_evento),
 'temp',(select jsonb_agg(to_jsonb(w))from (select id_evento,count(*) cats,sum(n) n,sum(nasc) nasc, (array_agg(categoria order by n desc))[1:5] exemplos from origem group by id_evento)w),
 'vinc',(select jsonb_agg(to_jsonb(w)) from (select id_evento,sum((r.id_usuario is not null and r.id_usuario>0)::int) conta,count(v.id_resultado) vinculos,count(*) filter(where r.origem_resultado='oficial') oficiais FROM public.tb_resultados r JOIN eventos e ON e.id=r.id_evento LEFT JOIN public.tb_resultados_vinculo v USING(id_resultado) group by id_evento)w))::text AS payload"""
if __name__=='__main__':
 v=ler477('fonte0015',sql0015)
 for k in v:print(k,v[k])
