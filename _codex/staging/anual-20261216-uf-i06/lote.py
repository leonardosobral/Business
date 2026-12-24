from obter import *
from collections import Counter
Q=W.parents[1]/'sql'/'manutencao-2026'
a=ler('origem')
pro={e['id_evento']:e for e in a['provas']}
nt={e['id_evento']:e['conclusoes'] for e in a['totais'] if 'uf' in e}
flags={v[0]:v for v in ler('cadastros')['flags']}
def lit(v):
 if v is None:return 'NULL'
 return "'"+str(v).replace("'","''")+"'"
def pick():
 evidence=[i for j in range(1,5) for i in ler('ufs'+str(j))]
 assert len(evidence)==len(pro)==83 and set(x['id'] for x in evidence)==set(pro)
 for i in evidence:
  if i['id']==42139:
   i.update(confirma=True,cidade='Cocoa Beach',uf='XX',pais='US',evidencia='A cronometragem registra a prova de 18/01 em Cocoa Beach, Estados Unidos. A Federação Paulista também confirma o país.')
  if i['id']==47565:i.update(evidencia=i['evidencia']+' IBGE 5101837. Município ausente no cadastro local e BI. Manter ambos os identificadores nulos até inclusão da referência.')
  i.setdefault('pais','BR')
  i['n']=nt[i['id']]
  i['dia']=pro[i['id']]['data_final']
  i['nome']=pro[i['id']]['nome_evento']
 if (W1/'extras.json').exists():
  for add in ler('extras'):
   i=next(t for t in evidence if t['id']==add['id'])
   assert not i['confirma']
   i.update(add)
 return sorted(evidence,key=lambda x:x['id'])
def build():
 evidence=pick()
 assert not (W1/'lote-antes.json').exists()
 rows=[]
 for e in evidence:
  if not e['confirma']:continue
  k=e['id'];t=pro[k]
  assert e['url'].startswith('http') and len(e['evidencia'])>25
  assert not t['cod_cidade'] and not t['id_localidade'] and t['ativo'] and t['pais']=='BR'
  c=[r for r in ler('cadastros')['cidades'] if r[0:2]==[e['cidade'],e['uf']] and r[0:2]==r[4:]]
  if k in [42139,47565]:
   assert not c
   code=loc=None
  else:
   assert len(c)==1 and e['pais']=='BR',(k,c)
   code,loc=c[0][2:4]
  rows.append('('+','.join(map(lit,[k,flags[k][1],e['dia'],t['nome_evento'],t['cidade'],t['estado'],e['cidade'],e['uf'],e['pais'],code,loc,e['n']]))+')')
 sql="""WITH entrada AS (SELECT * FROM (VALUES
 """+',\n '.join(rows)+"""
 ) AS dados(chave,rev,dia,titulo,cidade_ant,uf_ant,destino,uf,pais,ibge,local_novo,n)),
 anteriores AS (SELECT (v->>'id_evento')::int AS id_evento, (v->>'conclusoes')::int AS n
 FROM estudo.notebook_runs r JOIN estudo.notebook_cells c ON c.id=r.cell_id
 CROSS JOIN jsonb_array_elements(r.result->'rows') w CROSS JOIN jsonb_array_elements(w->'itens')v
 WHERE r.id=396 AND r.cell_id=470 AND c.version=r.cell_version AND c.version=3 AND r.frozen AND NOT c.archived
 AND md5(c.content)='dd56a33b3fbbda3640b9bbbfee6d62cc' AND w->>'codigo'='g02'
 AND r.id=(SELECT max(id) FROM estudo.notebook_runs WHERE cell_id=470)),
 """+(M/'municipios02.sql').read_text().split('), mun AS MATERIALIZED (',1)[1].split('), lote AS MATERIALIZED (',1)[0]
 sql=sql.replace('cell_id=470)),\n \n','cell_id=470)),\n mun AS MATERIALIZED (\n')
 assert 'mun AS MATERIALIZED (' in sql
 sql+="""),
 lote AS MATERIALIZED (
 SELECT e.id_evento,e.xmin::text AS rev,e.cidade,e.estado,e.pais,e.id_localidade,e.cod_cidade,e.nome_evento,e.data_final,
  d.destino AS nova_cidade,d.uf AS nova_uf,d.pais AS novo_pais,d.ibge::int AS codigo,d.local_novo::int AS local_novo,a.n AS conclusoes
 FROM entrada d JOIN public.tb_evento_corridas e ON e.id_evento=d.chave::int AND e.xmin::text=d.rev
 JOIN anteriores a ON a.id_evento=e.id_evento AND a.n=d.n::int
 LEFT JOIN depara c ON c.cod_cidade=d.ibge::int AND c.id_localidade=d.local_novo::int AND c.uf=d.uf AND c.nome_cidade=d.destino AND c.unico
 WHERE e.ativo IS TRUE AND e.pais='BR' AND e.id_localidade IS NULL AND e.cod_cidade IS NULL
 AND e.nome_evento=d.titulo AND e.data_final=d.dia::date AND e.cidade IS NOT DISTINCT FROM d.cidade_ant AND e.estado IS NOT DISTINCT FROM d.uf_ant
 AND (coalesce(e.localizacoes,'{}'::jsonb)='{}'::jsonb OR (e.id_evento=49552 AND e.localizacoes->'enriquecimento'->'fields'='{}'::jsonb))
 AND e.latitude IS NULL AND e.longitude IS NULL AND coalesce(trim(e.coordenadas::text),'')=''
 AND NOT EXISTS (SELECT FROM public.tb_evento_geocoding g WHERE g.id_evento=e.id_evento AND (g.status IS DISTINCT FROM 'insufficient_data' OR g.lease_until IS NOT NULL))
 AND ((c.id_localidade IS NOT NULL AND d.pais='BR') OR (e.id_evento=47565 AND d.uf='MT' AND d.destino='Boa Esperança do Norte' AND d.pais='BR' AND d.ibge IS NULL AND d.local_novo IS NULL AND NOT EXISTS (SELECT FROM public.tb_cidades WHERE cod_cidade=5101837))
 OR (e.id_evento=42139 AND d.pais='US' AND d.uf='XX' AND d.destino=e.cidade AND e.cidade='Cocoa Beach' AND e.estado='XX' AND d.ibge IS NULL AND d.local_novo IS NULL AND EXISTS(SELECT 1 FROM public.tb_paises_iso3166 WHERE cod_alpha2='US')))
 AND EXISTS (SELECT 1 FROM public.tb_usuarios WHERE id=139 AND is_admin IS TRUE)
 )"""
 (W1/'lote.sql').write_text(sql)
 salvar('fontes',evidence)
 print(len(rows),len(sql),sum(i['n'] for i in evidence if i['confirma']))
def pre():
 sql=(W1/'lote.sql').read_text()
 res=get('previa',sql+""" SELECT jsonb_build_object('n',count(*),'ids',jsonb_agg(id_evento ORDER BY id_evento),'soma',sum(conclusoes),'sha',encode(sha256(convert_to(string_agg(to_jsonb(l)::text,'|' ORDER BY id_evento),'UTF8')),'hex'))::text AS payload FROM lote l""")
 missing=[x['id'] for x in ler('fontes') if x['confirma'] and x['id'] not in res['ids']]
 print('prévia',res['n'],res['soma'],missing)
 assert not missing and res['soma']==4698 and res['n']==len(set(res['ids']))
 salvar('lote-antes',res)
if __name__=='__main__':
 if 'build' in sys.argv:build()
 if 'pre' in sys.argv:pre()
