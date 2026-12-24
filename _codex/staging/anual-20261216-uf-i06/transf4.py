from transf3 import *
def cnt(t):
 return "(SELECT jsonb_agg(jsonb_build_array(id_evento,n)) FROM (select id_evento,count(*)n FROM public."+t+" where id_evento IN ('33084','37644') group by 1)a)"
def status():
 return "select jsonb_build_object("+','.join(lit(t)+','+cnt(t)for t in names+['vw_resultados','vw_resultados_historico','vw_resultados_resumo_2025','tb_resultados','tb_resultados_temp','tb_resultados_processa','tb_resultados_resumo','tb_resultados_resumo_2025'])+""",'vinc',(SELECT count(*) FROM public.tb_resultados_vinculo v JOIN public.tb_resultados r USING(id_resultado) WHERE id_evento IN (33084,37644)), 'desvinc',(SELECT count(*) FROM public.tb_resultados_desvincular v JOIN public.tb_resultados r USING(id_resultado) WHERE id_evento IN (33084,37644)), 'fatos',(SELECT jsonb_agg(jsonb_build_array(c.relname,c.relkind)) FROM pg_class c where relname in ('vw_resultados_resumo_2025','vw_resultados_historico','vw_resultados')),
 'tabelas',(SELECT jsonb_agg(column_name) FROM information_schema.columns WHERE table_schema='public' AND table_name='tb_resultados_temp'),
 'sec',(SELECT jsonb_build_array(c.version,md5(c.content),c.content,(select max(id) from estudo.notebook_runs where cell_id=c.id)) FROM estudo.notebook_cells c WHERE id=460 AND not archived),
 'hora',(now() AT TIME ZONE 'America/Sao_Paulo')::timestamp)::text AS payload"""
if __name__=='__main__':
 v=go('juncao',status());print({k:x for k,x in v.items()if x and k not in ('tabelas','sec')});print(str(v['sec'])[:350])
