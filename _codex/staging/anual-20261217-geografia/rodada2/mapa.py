from verificar import *
s="""SELECT jsonb_build_object(
'cols',(select jsonb_agg(jsonb_build_array(c.relname,a.attname,format_type(a.atttypid,a.atttypmod),a.attnotnull,pg_get_expr(d.adbin,d.adrelid))) from pg_attribute a join pg_class c on c.oid=a.attrelid left join pg_attrdef d on (d.adrelid=a.attrelid and d.adnum=a.attnum) where a.attrelid IN ('public.tb_resultados'::regclass,'public.tb_evento_corridas_percursos'::regclass,'public.tb_resultados_resumo'::regclass,'public.tb_resultados_resumo_2025'::regclass) and a.attnum>0 and not a.attisdropped and (c.relname='tb_resultados_resumo' or a.attname IN ('percurso','percurso_evento','tipo_corrida','modalidade','id_evento'))),
'deps',(SELECT jsonb_agg(distinct jsonb_build_array(d.refobjsubid,pg_describe_object(d.classid,d.objid,d.objsubid))) FROM pg_depend d WHERE d.refobjid='public.tb_resultados_resumo'::regclass and d.refclassid='pg_class'::regclass),
'routines',(select jsonb_agg(jsonb_build_array(p.oid::regprocedure::text,md5(replace(pg_get_functiondef(p.oid),chr(13),'')))) from pg_proc p join pg_namespace n on n.oid=p.pronamespace where p.prokind in ('f','p') and n.nspname not like 'pg_%' and (p.prosrc ~* '\mtb_resultados_resumo\M' or proname in ('grava_evento_corridas_percursos','atualiza_resultados_resumo_2025'))),
'idx',(select jsonb_agg(indexdef) from pg_indexes where schemaname='public' and tablename in ('tb_resultados_resumo','tb_evento_corridas_percursos')),
'size',(select jsonb_build_array(pg_size_pretty(pg_total_relation_size('public.tb_resultados_resumo')),current_setting('server_version'),count(*),count(distinct id_evento),sum(concluintes)) from public.tb_resultados_resumo),
'notebooks',(select jsonb_agg(jsonb_build_array(id,notebook_id,cell_type,version)) from estudo.notebook_cells where not archived and content ~* '\mtb_resultados_resumo\M'),
'sample',(select jsonb_agg(to_jsonb(s)) from public.tb_resultados_resumo s where id_evento IN (46854,59878)))::text AS payload"""
if __name__=='__main__':
 m=query(s);keep('mapa',m)
 for k,v in m.items():print(k,str(v)[:1250])
