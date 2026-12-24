from lote import *
out=W1/'revisao33'
out.mkdir(exist_ok=True)
def save33(n,obj): (out/(n+'.json')).write_text(json.dumps(obj,ensure_ascii=False,indent=2))
def read33(n):return json.loads((out/(n+'.json')).read_text())
D={r['dados']['id_evento']:r['dados'] for r in ler('final')['lista'] if r['k']=='g03' and r['dados']['id_candidato'] and r['dados']['id_candidato']==r['dados']['localidade']}
assert len(D)==33 and sum(x['conclusoes'] for x in D.values())==23258
ids=','.join(str(i) for i in sorted(D))
sql_pre=f"""SELECT jsonb_build_object('casos',(SELECT jsonb_agg(jsonb_build_object('id',e.id_evento, 'xmin',e.xmin::text, 'nome',e.nome_evento,'uf',e.estado,'pais',e.pais,'cid',e.cidade,'idd',e.id_localidade,'cod',e.cod_cidade,'ativo',e.ativo,'coord',e.latitude is not null or e.longitude is not null or nullif(trim(e.coordenadas),'') IS NOT NULL,'ufref',c.uf,'no',c.nome_cidade,'local',c.id_localidade,'ibge',c.cod_cidade,'status',g.status,'gid',g.id,'lease',g.lease_until is not null,'ret',g.next_retry_at is not null,'rev',g.proposal_revision,'analise',g.decision->>'analysis_complete','targets',(SELECT jsonb_agg(jsonb_build_array(t->>'status',t->>'key')) FROM jsonb_array_elements(g.decision->'targets') t),'fields',(SELECT jsonb_agg(jsonb_build_array(t->>'status',t->>'key')) FROM jsonb_array_elements(g.decision->'enrichment'->'fields') t WHERE t->>'status'='needs_review'),'loc',md5(e.localizacoes::text)) order by e.id_evento) FROM public.tb_evento_corridas e LEFT JOIN public.tb_cidades c ON c.id_localidade=e.id_localidade LEFT JOIN LATERAL (SELECT * FROM public.tb_evento_geocoding g WHERE g.id_evento=e.id_evento ORDER BY g.id DESC LIMIT 1) g ON true WHERE e.id_evento IN ({ids})), 'cells',(SELECT jsonb_agg(jsonb_build_object('id',c.id,'v',c.version,'md',md5(c.content),'key',c.source_key,'s',c.content,'run',r.id,'frozen',r.frozen) order by c.id) FROM estudo.notebook_cells c LEFT JOIN LATERAL(SELECT id,frozen FROM estudo.notebook_runs r WHERE r.cell_id=c.id ORDER BY id DESC LIMIT 1) r ON true WHERE c.notebook_id=70 AND NOT c.archived AND (c.id BETWEEN 469 AND 478 OR c.id in (480,481,482,508))),
 'hist',(SELECT jsonb_agg(jsonb_build_array(e.id_evento,e.nome_evento,e.data_final,e.estado,e.cidade,e.ativo,e.resultado_completo,e.data_processamento,e.data_inclusao,e.data_ultima_alteracao,left(e.cronometragem,55), split_part(e.url_resultado,'&',1),left(e.url_wiclax,95))) FROM public.tb_evento_corridas e WHERE e.id_evento in (33084,37644,46229) OR e.url_resultado ilike '%idCorrida=CONSCIENCIA%'),
 'cols',(select jsonb_object_agg(t,c) from (SELECT table_name t,jsonb_agg(column_name) c FROM information_schema.columns WHERE table_schema='public' and table_name in ('tb_resultados','tb_resultados_processa','tb_resultados_arquivos','tb_evento_corridas_log') group by 1) z),
 'tabs',(select jsonb_agg(table_name) from information_schema.tables where table_schema='public' AND table_name ~ '(resultado|evento.*(histor|log|audit)|coleta.*arquiv)'))::text AS payload"""
if __name__=='__main__':
 r=query(sql_pre)
 save33('info',r)
 print('células',[(x['id'],x['v'],x['run'])for x in r['cells']])
 print(r['hist'])
 print('estados',Counter(x['status']for x in r['casos']))
 print([(x['id'],x['status'],x['targets'],x['fields'],x['lease'],x['ret']) for x in r['casos'] if x['fields'] or x['status'] not in ('city_suggestion','insufficient_data') or x['lease'] or x['ret']])
 print(r['tabs'])
