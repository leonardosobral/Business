from verificar import *
m=query("""select jsonb_build_object('vw',pg_get_viewdef('public.vw_evento_corridas'::regclass,false),'owner',(select jsonb_agg(jsonb_build_array(relname,pg_get_userbyid(relowner),reloptions)) from pg_class where oid in ('public.vw_evento_corridas'::regclass,'public.tb_resultados_resumo'::regclass)), 't',(select jsonb_agg(jsonb_build_array(attname,format_type(atttypid,atttypmod))) from pg_attribute where attrelid='public.vw_evento_corridas'::regclass and attnum>0 and not attisdropped),
 'foreignkeys',(select jsonb_agg(pg_get_constraintdef(oid)) from pg_constraint where conrelid='public.tb_resultados_resumo'::regclass or confrelid='public.tb_resultados_resumo'::regclass),
 'conciliacao',(select jsonb_object_agg(proname,(select jsonb_agg(l) from regexp_split_to_table(p.prosrc,chr(10)) l where l ilike '%tb_resultados_resumo%' or l ilike '%percurso%')) from pg_proc p where proname like 'rh_conciliacao_%' and prosrc ilike '%tb_resultados_resumo%'),
 'steps',(SELECT jsonb_agg(jsonb_build_array(id,cell_id,frozen,row_count)) FROM estudo.notebook_runs WHERE id IN (560,571,572,576,580) and frozen and status='ok'),
 'atual',(select jsonb_build_array(version,md5(content)) from estudo.notebook_cells where id=478 and notebook_id=70),
 'ativos',(select count(*) from public.tb_resultados where id_evento IN (46854,59220,59878) and concluinte and homologado and status_final=0))::text AS payload""")
keep('vista',m)
print({k:v for k,v in m.items() if k not in ['vw','t','conciliacao']})
print([i for i in m['vw'].splitlines() if 'resumo' in i or 'percurso' in i])
