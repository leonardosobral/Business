from assemble import *
def qa(a):
 check()
 meta=a['meta']; ai=meta['anual_r2']; b=a['comparativo']; w=b['mulheres']
 assert meta['parcial'] and meta['ultima_data_evento']=='2026-12-13' and ai['corte']==cut
 assert a['totais_atuais']==dict(eventos=12495,resultados=6861936)
 assert all(len(m['mensais'])==12 and [x['mes'] for x in m['mensais'] if x['parcial']]==[12] for m in [b,b['provas']])
 assert len(a['series'])==139 and len(a['comparacoes'])==843
 ordered={s['id']:[x['rotulo'] for x in s['valores']] for s in a['series']}
 lookup={(v['serie'],v['categoria']):v['atual'] for v in a['comparacoes']}
 assert len(lookup)==len(a['comparacoes'])==sum(len(v) for v in ordered.values())
 assert set(lookup)=={(s,c) for s in ordered for c in ordered[s]}
 assert all(x['valor'] is not None and x['fonte'] and x['nota'] for x in lookup.values())
 def total(s,field='contagem'):return sum(float(lookup[s,c][field]) for c in ordered[s])
 for s in ('sexo_2026','meses','trimestres','estacoes','geracoes_2026_geral','qualidade_idades_geral','regioes_2026'):
  assert total(s)==6861936 and abs(total(s,'valor')-100)<.001,s
 assert total('idades_geral')==5818682
 for year,n in [('2026',6861936),('2025',5211364)]:
  cal=ai['pares']['calendario'][year]
  assert total('comparativo_mensal_'+year,'valor')==w['denominador_'+year]==sum(m['resultados_'+year] for m in b['mensais'])==cal['participacoes']==n
  assert sum(m['femininas'] for m in rows(464) if m['ano']==int(year))==w['contagem_'+year]
  for k,name in [('coletadas','com_coleta'),('cadastradas','cadastradas'),('elegiveis','com_concluintes')]:
   assert b['provas']['meses_completos'][k+'_'+year]==cal[name]==sum(m[k+'_'+year] for m in b['provas']['mensais'])
  assert ordered['comparativo_mensal_'+year]==ordered['meses']
 co=ai['pares']['coorte_pareada']
 assert co['pares']==982==co['cresceram']+co['cairam']+co['iguais']
 assert ai['pares']['coorte_mesmos_percursos']['pares']==710
 v=lookup['comparativo_pareadas_variacao','2026 / 2025']
 assert v['numerador']==22557 and abs(float(v['valor'])-100*v['numerador']/v['denominador'])<1e-9
 assert meta['maratonas']['top10_concluintes']==total('maratonas_concluintes')==50743
 assert meta['maratonas']['concluintes']==79180
 assert total('maratonas_revisao_situacoes','valor')==20
 assert len(ordered['maratonas_revisao_eventos'])==20
 for s in ordered:
  if s.startswith('maratonas_') and len(ordered[s])==10:assert ordered[s]==ordered['maratonas_concluintes']
 assert total('maratonas_feminino')+total('maratonas_masculino')==50743
 assert '30/09' not in json.dumps(a)
 print('OK',len(ordered),len(lookup),len(meta['notebook_fontes']))
def verify_current():
 ids=set(sources.values())|{354,3621,3622,3623,467}
 keys=[int(run(k)['cell']) for k in ids]
 prev={int(c['id']):c for c in base['cells_meta'].values() if int(c['id']) not in keys+[418,417,459,463]}
 db=query("""SELECT jsonb_build_object('products',(SELECT jsonb_agg(jsonb_build_array(p.codigo,p.publicacao_id,p.status,w.run_id)) FROM estudo.produtos p LEFT JOIN estudo.web_publicacoes w ON w.id=p.publicacao_id),
 'cells',(SELECT jsonb_object_agg(id,jsonb_build_array(c.version,md5(c.content))) FROM estudo.notebook_cells c WHERE NOT c.archived AND c.id IN ("""+','.join(map(str,prev))+""")),
 'frozen',(SELECT jsonb_object_agg(c.id,r.id) FROM estudo.notebook_cells c JOIN estudo.notebook_runs r ON r.cell_id=c.id AND r.cell_version=c.version AND r.sql_text=trim(c.content) WHERE NOT c.archived AND r.frozen AND r.status='ok' AND NOT r.truncated AND r.id IN ("""+','.join(execution(k) for k in ids)+""")))::text AS payload""")
 assert sorted(db['products'])==sorted(base['products'])
 assert db['frozen']=={str(run(k)['cell']):int(execution(k)) for k in ids}
 diff=[k for k,v in prev.items() if db['cells'].get(str(k))!=[v['version'],v['hash']]]
 print('Controle de fontes',len(db['frozen']),'congelamentos atuais,',len(prev),'células originais. Mudaram',diff,'Produtos preservados.')
 assert not diff,diff
def verify_result(final=False):
 ident=execution(418)
 if final:
  code="""reader=new estudo.includes.StudyEditions().annual(); report={"id":reader.run_id,"v":reader.cell_version,"doc":reader.payload_json};"""
 else:
  code="""q=queryExecute("SELECT id,cell_version,(result->'rows'->0->'payload')::text AS doc FROM estudo.notebook_runs WHERE cell_id=418 AND id="""+ident+""" AND status='ok' AND NOT truncated AND row_count=1",{},{datasource='runner_dba'});report={"id":q.id[1],"v":q.cell_version[1],"doc":q.doc[1]};"""
 r=cf(code)
 doc=json.loads(r.pop('doc'))
 print(r)
 assert int(r['id'])==int(ident) and r['v']==run(418)['version']
 assert doc==read('candidate.json')
 qa(doc)
 if final:save('live.json',r)
if __name__=='__main__':
 qa(read('candidate.json'))
 if 'check' in sys.argv:verify_current()
 if 'launch' in sys.argv:
  assert assembly().strip()==(W/'418.sql').read_text().strip()
  launch(418)
  verify_result()
 if 'freeze' in sys.argv:
  assert read('release-publish.json')['verified_hashes']==4
  verify_result()
  freeze([418])
 if 'live' in sys.argv:verify_result(True)
