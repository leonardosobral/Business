from lote2 import *
ns=ler('fontes')+ler('fontes2')
mud={i['id']:i for i in ns if i.get('confirma',True)}
assert len(mud)==171
def confer():
 base=','.join(map(str,mud))
 v=get('final',"""SELECT jsonb_build_object('novos',(SELECT jsonb_agg(jsonb_build_array(e.id_evento,e.cidade,e.estado,e.pais,e.cod_cidade,e.id_localidade,e.xmin::text,e.ativo)) FROM public.tb_evento_corridas e WHERE e.id_evento IN ("""+base+""")), 'lista',(SELECT jsonb_agg(jsonb_build_object('k',t->>'codigo','dados',v)) FROM estudo.notebook_runs a CROSS JOIN jsonb_array_elements(a.result->'rows') t CROSS JOIN jsonb_array_elements(t->'itens')v WHERE a.id=462 AND a.frozen AND t->>'codigo' in ('g01','g02','g03','g07')), 'inicio',(select jsonb_agg(jsonb_build_array(w->>'codigo',w->>'total',w->>'impacto')) FROM estudo.notebook_runs a CROSS JOIN jsonb_array_elements(a.result->'rows') w WHERE a.id=396 AND a.frozen AND w->>'lote'='1'))::text AS payload""")
 for k,cid,uf,pais,ib,loc,rev,ativo in v['novos']:
  t=mud[k]
  if k==37644:
   assert (cid,uf,pais,ib,loc,ativo)==('','BA','BR',None,None,True)
   continue
  assert (t['cidade'],t['uf'],t['pais'],True)==(cid,uf,pais,ativo)
  assert (bool(ib) and bool(loc))==(k not in (42139,47565,49630))
  if ib:assert [cid,uf,ib,loc,cid,uf] in ler('cadastros')['cidades']
 assert len(v['novos'])==171
 print(v['inicio'])
 print('volumes',sum(x['n'] for x in mud.values()),sum(x['n'] for x in mud.values() if x['pais']!='BR'))
 print('sobraram',[x['dados']['id_evento'] for x in v['lista'] if x['dados']['id_evento'] in mud])
 print('g03 UF',Counter(x['dados']['uf'] for x in v['lista'] if x['k']=='g03'))
if __name__=='__main__':
 confer()
 v=get("statusfinal","""SELECT jsonb_build_object('r', (SELECT jsonb_agg(jsonb_build_array(v->>'id_evento',v->>'afetados')) FROM estudo.notebook_runs a CROSS JOIN jsonb_array_elements(a.result->'rows') t CROSS JOIN jsonb_array_elements(t->'itens')v WHERE a.id=454 AND a.frozen AND t->>'codigo'='i06'), 'faixas',(SELECT jsonb_agg(jsonb_build_array((v->>'id_evento')::int, v->>'categoria',(v->>'total')::int,(v->>'nascimento_valido')::int,(v->>'na_ultima_idade')::int,(v->>'outras_divergencias')::int)) FROM estudo.notebook_runs a CROSS JOIN jsonb_array_elements(a.result->'rows') t CROSS JOIN jsonb_array_elements(t->'itens') v WHERE a.id=461 AND a.cell_id=508 AND a.frozen AND a.status='ok' AND NOT a.truncated), 'br',(SELECT jsonb_agg(jsonb_build_array(id_evento,concluintes)) FROM estudo.edicoes_2025_2026_20261216_r2 WHERE id_evento IN (42139,49630) AND na_janela), 'runs',(SELECT jsonb_agg(jsonb_build_array(c.id,c.version,md5(c.content),r.id,r.frozen)) FROM estudo.notebook_cells c CROSS JOIN LATERAL (SELECT id,frozen FROM estudo.notebook_runs r WHERE r.cell_id=c.id ORDER BY r.id DESC LIMIT 1)r WHERE c.id BETWEEN 469 AND 477 AND NOT c.archived))::text AS payload""")
 print(v['br'],len(v['faixas']),len(v['r']),[(x[0],x[3]) for x in v['runs']])
