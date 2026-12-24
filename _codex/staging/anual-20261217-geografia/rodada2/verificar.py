import sys
from pathlib import Path
W=Path(__file__).resolve().parent
sys.path.insert(0,str(W.parent))
from contexto import *
def get(k):return json.loads((W/(k+'.json')).read_text())
def keep(k,v):
 if (W/(k+'.json')).exists():assert get(k)==v
 else:
  with (W/(k+'.json')).open('x') as f:json.dump(v,f,ensure_ascii=False,indent=1)
evt='49634,59878,59220,46854'
sql="""SELECT jsonb_build_object('eventos',(SELECT jsonb_agg(jsonb_build_object('id',e.id_evento,'rev',e.xmin::text,'ativo',e.ativo,'tag',e.tag,'hom',e.homologado,'w',e.url_wiclax,'tipo',e.tipo_corrida,'r',e.url_resultado,'obs',left(e.obs_resultado,120),'u',e.estado,'cidade',e.cidade,'dt',data_final,'m',md5((to_jsonb(e)-'ativo')::text),'orient',e.cronometragem,'tmp',(select count(*) from tb_resultados_temp t where t.id_evento=e.id_evento::text),'v',(select count(*) from tb_resultados t where t.id_evento=e.id_evento),'perc',(select jsonb_agg(to_jsonb(t)) from tb_evento_corridas_percursos t where t.id_evento=e.id_evento),'proc',(select jsonb_agg(jsonb_build_array(erro_execucao,data_processamento_inicial,data_processamento_final)) from tb_resultados_processa t where t.id_evento=e.id_evento))) from tb_evento_corridas e where id_evento IN ("""+evt+""")),
'cols',(select jsonb_object_agg(table_name,fields) from (select table_name,jsonb_agg(column_name order by ordinal_position) fields from information_schema.columns where table_schema='public' and table_name in ('tb_log','tb_resultados_temp','tb_resultados','tb_evento_corridas_percursos','tb_resultados_processa','tb_resultados_resumo','tb_evento_corridas_temp') group by 1) r),
'triggers',(select jsonb_agg(pg_get_triggerdef(oid)) from pg_trigger where tgrelid in ('public.tb_resultados'::regclass,'public.tb_resultados_temp'::regclass,'public.tb_evento_corridas'::regclass) and not tgisinternal),
'rotinas',(select jsonb_object_agg(proname,pg_get_functiondef(p.oid)) from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='public' and proname in ('gera_resultados','atualiza_classific_f1','atualiza_resultados_resumo')))::text as payload"""
if __name__=='__main__':
 x=query(sql);keep('situacao',x)
 for a in x['eventos']:print(str(a)[:690])
 for k,v in x['rotinas'].items():(W/(k+'.sql')).write_text(v)
 print(x['triggers'].__len__())
