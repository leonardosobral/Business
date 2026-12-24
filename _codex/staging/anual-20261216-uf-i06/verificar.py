from lote2 import *
ns=ler('fontes')+ler('fontes2')
mud={i['id']:i for i in ns if i.get('confirma',True)}
assert len(mud)==171
def confer():
 base=','.join(map(str,mud))
 v=get('fim',"""SELECT jsonb_build_object('novos',(SELECT jsonb_agg(jsonb_build_array(e.id_evento,e.cidade,e.estado,e.pais,e.cod_cidade,e.id_localidade,e.xmin::text,e.ativo)) FROM public.tb_evento_corridas e WHERE e.id_evento IN ("""+base+""")), 'lista',(SELECT jsonb_agg(jsonb_build_object('k',t->>'codigo','dados',v)) FROM estudo.notebook_runs a CROSS JOIN jsonb_array_elements(a.result->'rows') t CROSS JOIN jsonb_array_elements(t->'itens')v WHERE a.id=452 AND a.frozen AND t->>'codigo' in ('g01','g02','g03','g07')), 'inicio',(select jsonb_agg(jsonb_build_array(w->>'codigo',w->>'total',w->>'impacto')) FROM estudo.notebook_runs a CROSS JOIN jsonb_array_elements(a.result->'rows') w WHERE a.id=396 AND a.frozen AND w->>'lote'='1'))::text AS payload""")
 for k,cid,uf,pais,ib,loc,rev,ativo in v['novos']:
  t=mud[k]
  assert (t['cidade'],t['uf'],t['pais'],True,ler(('exec03' if k in pro else 'exec04')+'-geo')['rev'])==(cid,uf,pais,ativo,rev)
  assert (bool(ib) and bool(loc))==(k not in (42139,47565,49630))
  if ib:assert [cid,uf,ib,loc,cid,uf] in ler('cadastros')['cidades']
 assert len(v['novos'])==171
 print(v['inicio'])
 print('volumes',sum(x['n'] for x in mud.values()),sum(x['n'] for x in mud.values() if x['pais']!='BR'))
 print('sobraram',[x['dados']['id_evento'] for x in v['lista'] if x['dados']['id_evento'] in mud])
 print('g03 UF',Counter(x['dados']['uf'] for x in v['lista'] if x['k']=='g03'))
if __name__=='__main__':confer()
