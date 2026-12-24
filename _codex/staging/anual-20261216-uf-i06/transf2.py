from transf import *
sql="""SELECT jsonb_build_object(
 'rotinas',(SELECT jsonb_object_agg(proname,pg_get_functiondef(oid)) FROM pg_proc WHERE pronamespace='public'::regnamespace AND proname IN ('atualiza_resultados_resumo','atualiza_resultados_resumo_2025','grava_evento_corridas_percursos','trg_atualiza_nome_full_text','rh_conciliacao_consolidar_resultados','gera_resultados','nova_gera_resultados')),
 'obs',(SELECT jsonb_agg(jsonb_build_array(id_evento,obs_resultado,tipo_corrida,ranking,resultado_completo)) FROM public.tb_evento_corridas where id_evento in(33084,37644)),
 'procs',(select jsonb_agg(jsonb_build_array(id_evento,cod_evento,erro_execucao,data_processamento_inicial,data_processamento_final,md5(chave_processamento::text),chave_verificacao is not null)) from public.tb_resultados_processa where id_evento in(33084,37644) or cod_evento in ('33084','37644') or chave_processamento in(select chave_processamento from tb_resultados where id_evento=37644)),
 'temps',(SELECT jsonb_agg(to_jsonb(t)) FROM (select id_evento,md5(chave_processamento::text),count(*) n,count(id_usuario) vinc,count(distinct num_peito) bibs,count(auditoria)aud,count(data_auditoria) auditada from public.tb_resultados_temp where id_evento in('33084','37644')group by 1,2)t),
 'lote',(SELECT jsonb_agg(jsonb_build_array(md5(chave_processamento::text),count,coincide)) FROM (SELECT chave_processamento,count(*),count(*)filter(where t.id_resultado is not null) coincide from public.tb_resultados r LEFT JOIN public.tb_resultados_temp t USING(chave_processamento) where r.id_evento=37644 and t.id_evento='37644' and r.num_peito::text=trim(t.num_peito) and t.sexo=r.sexo group by 1)x),
 'p',(SELECT jsonb_agg(to_jsonb(p)) FROM public.tb_evento_corridas_percursos p where id_evento in(37644,33084)),
 'res',(SELECT jsonb_agg(to_jsonb(r)) FROM public.tb_resultados_resumo r WHERE id_evento in (33084,37644)),
 'res25',(SELECT jsonb_agg(jsonb_build_array(id_resultado_resumo,id_evento,sexo,percurso,tipo_corrida,modalidade,concluintes)) FROM public.tb_resultados_resumo_2025 r WHERE id_evento in (33084,37644)),
 'limites',(SELECT jsonb_agg(to_jsonb(r)) FROM public.tb_resultados_resumo_limites r WHERE id_evento in (33084,37644)),
 'refs',(SELECT jsonb_object_agg(n,c) FROM (SELECT table_schema||'.'||table_name n,jsonb_agg(column_name)c FROM information_schema.columns WHERE table_schema IN ('public','crm') and (column_name in ('id_resultado','cod_evento') OR (column_name='id_evento' AND table_name ~ '(event.*corrida|import_fonte|resul|cronomet|rank|crm_partici)')) group by 1)w),
 'crm',(SELECT count(*) FROM crm.tb_crm_participacoes c join public.tb_resultados r using (id_resultado) WHERE r.id_evento IN (37644,33084)),
 'check',(SELECT jsonb_agg(jsonb_build_array(id,cell_id,status,row_count,frozen,truncated)) FROM estudo.notebook_runs WHERE id in (454,461,442)),
 'null',(SELECT jsonb_agg(jsonb_build_array(column_name,is_nullable,column_default)) FROM information_schema.columns WHERE table_schema='public' AND table_name='tb_evento_corridas' and column_name in('url_resultado','obs_resultado','resultado_completo'))
 )::text AS payload"""
if __name__=='__main__':
 v=go('deps',sql)
 for k,t in v.items():
  if k!='rotinas':print(k,str(t)[:1300])
