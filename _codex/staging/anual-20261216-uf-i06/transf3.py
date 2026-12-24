from transf import *
names=['tb_resultados_obs','tb_resultados_autodeclarados','tb_resultado_link_confirmado','tb_resultados_importacoes','tb_resultados_importacoes_vinculos','tb_resultados_processa_logs','tb_resultados_resumo_limites','tb_resultado_alias_confirmado','tb_evento_corridas_audits','tbbi_fat_resultado','tb_historico_privado_resultado','tb_resultado_pistas_historicas','tb_resultados_resumo_backup','pimenta_tb_rs','pimenta_tb_rs_temp','pimenta_tb_rs_versao','tb_resultados_usuario_142x']
sql="""select jsonb_build_object(
'cols',(select jsonb_object_agg(t,c) from (select table_name as t,jsonb_agg(column_name||':'||udt_name order by ordinal_position)c from information_schema.columns where table_schema='public' and table_name in ("""+','.join(map(lit,names))+""") AND column_name in ('id_evento','id_resultado','chave_processamento','cod_evento') group by 1)w),
'f',(SELECT pg_get_functiondef('public.grava_evento_corridas_percursos()'::regprocedure)),
'event',(SELECT jsonb_agg(jsonb_build_array(id_evento,categorias,coalesce(url_wiclax,'')='',data_inicial)) FROM public.tb_evento_corridas where id_evento in(37644,33084)),
'verify',(select (md5(concat(sum(num_peito)::varchar,sum(tempo_bruto)::varchar))::uuid=(select chave_verificacao from public.tb_resultados_processa where id_evento=37644)) from public.tb_resultados where id_evento=37644),
'cr',(SELECT jsonb_agg(jsonb_build_array(id_evento,nome_categoria,n)) FROM (select id_evento,nome_categoria,count(*) n FROM public.tb_resultados WHERE id_evento=37644 group by 1,2 order by 3 desc limit 5)s),
'org',(SELECT jsonb_agg(jsonb_build_array(id_evento, id_localidade,estado,cidade, md5(to_jsonb(e)::text))) from public.tb_evento_corridas e where id_evento IN (37644,33084)),
'joins',(SELECT jsonb_agg(jsonb_build_array(n.nspname,c.relname,c.relkind)) FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace where c.relkind in ('r','m','p') and n.nspname not in ('estudo','pg_catalog','information_schema') and c.relname like '%resultad%' and n.nspname <> 'public' limit 90),
'r',(SELECT jsonb_agg(jsonb_build_array(cell_id,id,tot,p)) FROM (select cell_id,id,t->>'codigo' tot,(t->>'total')::bigint p from estudo.notebook_runs r CROSS JOIN LATERAL jsonb_array_elements(r.result->'rows')t where id in (454,455,456,458,460,466,467,468,469) and t->>'lote'='1')q)
)::text AS payload"""
if __name__=='__main__':
 r=go('extra',sql)
 print(r['cols'],r['event'],r['verify'],r['cr'],r['joins'])
 print(r['f'][:1180])
