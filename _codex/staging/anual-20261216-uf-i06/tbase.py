from transf import *
p='/var/backups/business-estudo-20261216-37644-33084'
info=loadt('info')
assert info['func']==md(new)
tables={
 'tb_evento_corridas':('id_evento',2,['url_resultado','obs_resultado','resultado_completo']),
 'tb_evento_corridas_percursos':('id_evento_percurso',2,[]),
 'tb_resultados':('id_resultado',1559,['id_evento']),
 'tb_resultados_temp':('id_resultado',1559,['id_evento']),
 'tb_resultados_processa':('chave_processamento',1,['id_evento','cod_evento']),
 'tb_resultados_resumo':('id_resultado_resumo',4,['id_evento','tipo_corrida']),
 'tb_resultados_resumo_2025':('id_resultado_resumo',11,['id_evento','tipo_corrida']),
 'tb_evento_corridas_audits':('id_evento_corrida_audit',1,['id_evento'])}
def where(t):return "id_evento in ('33084','37644')"+(" OR cod_evento in ('33084','37644')" if t=='tb_resultados_processa' else "")
def sqlData():
 return ' UNION ALL '.join("SELECT '"+t+"'::text as tabela,row_number()over(order by "+k+") as n,to_jsonb(a) AS r FROM public."+t+" a WHERE "+where(t)for t,(k,_,cols)in tables.items())
def sigsql():
 return """WITH d AS MATERIALIZED ("""+sqlData()+""") SELECT jsonb_build_object('hashes',(select jsonb_object_agg(tabela,v)from(select tabela,jsonb_build_array(count(*),encode(sha256(convert_to(string_agg(r::text,'|' order by n),'UTF8')),'hex'),encode(sha256(convert_to(string_agg((CASE tabela """+' '.join("WHEN '"+t+"' THEN r-ARRAY["+','.join(lit(v)for v in cols)+"]"for t,(k,_,cols)in tables.items()if cols)+""" ELSE r END)::text,'|' order by n),'UTF8')),'hex'),count(*) filter(where r->>'id_evento'='33084')) AS v from d group by 1)s),
 'desvinc',(SELECT count(*) FROM public.tb_resultados_desvincular v JOIN public.tb_resultados r USING(id_resultado) WHERE id_evento IN (33084,37644)),
 'vinc',(SELECT count(*) FROM public.tb_resultados_vinculo v JOIN public.tb_resultados r USING(id_resultado) WHERE id_evento IN (33084,37644)),
 'crm',(SELECT count(*) FROM crm.tb_crm_participacoes c JOIN public.tb_resultados r USING(id_resultado) WHERE r.id_evento IN (33084,37644)),
 'aut',(SELECT count(*) FROM public.tb_usuarios WHERE id=139 AND is_admin IS TRUE),
 'aud',(SELECT jsonb_agg(jsonb_build_array(id_evento,source,status,total_resultados_analisados,total_resultados_gravados,recomendacao,position('37644'in detalhes::text)>0,position('37644'in resumo_erros::text)>0,length(detalhes::text))) FROM public.tb_evento_corridas_audits WHERE id_evento IN (37644,33084)),
 'ag',(SELECT count(*) FROM public.tb_resultados r JOIN public.tb_resultados_temp t ON t.id_evento=r.id_evento::text AND t.chave_processamento=r.chave_processamento AND t.num_peito= r.num_peito::text AND t.sexo=r.sexo JOIN public.tb_resultados_processa p ON p.id_evento=r.id_evento AND p.cod_evento=t.id_evento AND p.chave_processamento=r.chave_processamento WHERE r.id_evento IN (37644,33084) AND r.id_resultado BETWEEN 32568528 AND 32570086 AND p.erro_execucao IS FALSE AND r.id_usuario IS NULL AND t.id_usuario IS NULL AND r.status_final=0 AND r.concluinte AND r.homologado),
 'v',(SELECT jsonb_agg(jsonb_build_array(id_evento,url_resultado IS NULL,obs_resultado IS NULL,resultado_completo,split_part(url_resultado,'&',1),ativo,estado,data_final)order by id_evento)FROM public.tb_evento_corridas WHERE id_evento IN (33084,37644)),
 'n',(SELECT jsonb_agg(jsonb_build_array(percurso,count,sexo)order by percurso,sexo)FROM (select percurso,sexo,count(*) from public.tb_resultados where id_evento IN (33084,37644)group by 1,2)s),
 'res',(SELECT jsonb_agg(jsonb_build_array(id_evento,coalesce(tipo_corrida,'?'),s)order by id_evento) FROM (SELECT id_evento,tipo_corrida,sum(concluintes) s FROM public.tb_resultados_resumo where id_evento IN(33084,37644)GROUP BY 1,2 UNION ALL SELECT id_evento,tipo_corrida,sum(concluintes) s FROM public.tb_resultados_resumo_2025 where id_evento IN(33084,37644) AND sexo IS NULL GROUP BY 1,2 UNION ALL SELECT id_evento,tipo_corrida,sum(concluintes) s FROM public.tb_resultados_resumo_2025 where id_evento IN(33084,37644) AND sexo IS NOT NULL GROUP BY 1,2)u),
 'p',(SELECT count(*) FROM public.tb_evento_corridas_percursos WHERE id_evento=33084 AND percurso_evento IN(5,10) and tipo_corrida='rua' and unidade_de_medida='km' and data_percurso=date '2025-11-20')
 )::text AS payload"""
def validate(r,post=False):
 base=loadt('pre')
 for t,(k,n,cols) in tables.items():
  row=r['hashes'][t];assert row[0]==n and row[2]==base['hashes'][t][2], t
  assert row[3]==(1 if t=='tb_evento_corridas' else 2 if t=='tb_evento_corridas_percursos' else n if post else 0)
  if not post:assert row==base['hashes'][t]
 assert r['ag']==1559 and r['aut']==1 and r['p']==2 and r['desvinc']==3 and r['vinc']==r['crm']==0
 assert r['v'][0]==[33084,False,False,True,'https://cloudngui.z15.web.core.windows.net/?idCorrida=CONSCIENCIA',True,'SP','2025-11-20']
 assert r['v'][1]==[37644,post,post,not post,None if post else r['v'][0][4],True,'BA','2026-02-08']
 assert r['n']==[[5,572,'F'],[5,381,'M'],[10,245,'F'],[10,361,'M']]
 assert r['res']==[[33084,'rua',1559] if post else [37644,'?',1559]]*3
 assert r['aud'][0][1:5]==['temp','PENDENTE',0,0] and not any(r['aud'][0][6:8])
if __name__=='__main__':
 r=go('pre',sigsql());print({k:x for k,x in r.items()if k!='hashes'});validate(r)
