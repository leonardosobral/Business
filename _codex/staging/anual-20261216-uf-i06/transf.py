from revisar33 import *
from faixa33 import md,new
z=W1/'transf37644'
z.mkdir(exist_ok=True)
def loadt(n):return json.loads((z/(n+'.json')).read_text())
def savet(n,v):
 with (z/(n+'.json')).open('x') as f:json.dump(v,f,ensure_ascii=False,indent=2)
def go(n,s):
 if (z/(n+'.json')).exists():return loadt(n)
 v=query(s);savet(n,v);return v
sql="""SELECT jsonb_build_object(
'func',md5(replace(pg_get_functiondef(to_regprocedure('public.extrair_faixa_etaria(text)')),chr(13),'')),
'date',(now() at time zone 'America/Sao_Paulo')::date,
'cols',(select jsonb_object_agg(t,c) from (select table_name as t,jsonb_agg(column_name||':'||udt_name order by ordinal_position)c from information_schema.columns where table_schema='public' and (table_name like 'tb_resultados%' OR table_name IN ('tb_evento_percursos','tb_resultado_link_confirmado','tb_resultado_identidade_portal','tbbi_fat_resultado')) group by 1)w),
'tipos',(SELECT jsonb_agg(jsonb_build_array(relname,relkind,relispartition,relrowsecurity)) FROM pg_class WHERE relnamespace='public'::regnamespace AND (relname like '%resultado%' or relname like '%percurso%') and relkind IN ('r','p','m','v')),
'triggers',(SELECT jsonb_agg(jsonb_build_array(c.relname,t.tgenabled,pg_get_triggerdef(t.oid),t.tgfoid::regprocedure::text)) FROM pg_trigger t JOIN pg_class c ON c.oid=t.tgrelid WHERE NOT t.tgisinternal and c.relnamespace='public'::regnamespace AND (c.relname like 'tb_resultados%' OR c.relname='tb_evento_corridas')),
'ind',(SELECT jsonb_agg(indexdef) FROM pg_indexes WHERE schemaname='public' AND tablename in ('tb_resultados','tb_resultados_temp','tb_resultados_processa')),
'fk',(SELECT jsonb_agg(jsonb_build_array(conrelid::regclass::text,pg_get_constraintdef(oid))) FROM pg_constraint WHERE contype='f' and (confrelid IN ('public.tb_resultados'::regclass,'public.tb_resultados_temp'::regclass,'public.tb_resultados_processa'::regclass) or conrelid IN ('public.tb_resultados'::regclass,'public.tb_resultados_temp'::regclass,'public.tb_resultados_processa'::regclass))),
'procs',(SELECT jsonb_agg(oid::regprocedure::text) FROM pg_proc WHERE pronamespace='public'::regnamespace AND prokind IN ('f','p') AND (proname ~ '(resultad|resumo|transfer|mover)' OR prosrc ilike '%tb_resultados_resumo%')),
'ev',(SELECT jsonb_agg(jsonb_build_object('id',id_evento,'dia',data_final,'nome',nome_evento,'uf',estado,'cidade',cidade,'pais',pais,'url',url_resultado,'ativo',ativo,'proc',data_processamento,'completo',resultado_completo,'hom',homologado,'status',status_evento,'crono',cronometragem,'obs',length(obs_resultado),'tag',tag,'rev',e.xmin::text,'coord',id_localidade,'cob',cobertura)) FROM public.tb_evento_corridas e WHERE id_evento IN(37644,33084)),
'cel',(SELECT jsonb_agg(jsonb_build_object('id',c.id,'v',c.version,'md',md5(c.content),'key',c.source_key,'s',c.content,'run',r.id,'frozen',r.frozen) order by c.id) FROM estudo.notebook_cells c LEFT JOIN LATERAL(SELECT id,frozen FROM estudo.notebook_runs r WHERE r.cell_id=c.id ORDER BY id DESC LIMIT 1) r ON true WHERE c.notebook_id=70 AND NOT c.archived AND (c.id BETWEEN 469 AND 478 OR c.id=508)),
'result',(SELECT jsonb_agg(to_jsonb(d)) FROM (select id_evento,percurso,sexo,count(*) n,count(id_usuario) vinc,count(distinct id_categoria) cats,count(idade_range) faixas,count(*)filter(where status_final=0 and homologado and concluinte) conf,count(data_nascimento) nasc,count(distinct chave_processamento) keys,count(distinct chave_verificacao) chaves,min(id_resultado),max(id_resultado) from public.tb_resultados where id_evento in (33084,37644)group by 1,2,3)d)
)::text as payload"""
if __name__=='__main__':
 r=go('info',sql)
 print('funcao',r['func']==md(new),r['date'])
 print('fichas',r['ev'],r['result'])
 print('versoes',[(c['id'],c['v'],c['run'],c['frozen']) for c in r['cel']])
 print(r['triggers']);print(r['fk']);print(r['procs'])
 print([x[:3]for x in r['tipos']if x[0].startswith('tb_resultados') or 'percurso' in x[0]])
