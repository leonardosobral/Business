from ops import *
from comum import query
import re
base=(W/'locais-01.sql').read_text()
audit=""" , lote AS MATERIALIZED (SELECT * FROM plan WHERE tipo IN ('grafia','fonte','pais') ORDER BY id_evento)
"""
def resumo(group):
 return """ SELECT jsonb_build_object('n',count(*),'unicos',count(distinct id_evento),'sha',encode(sha256(convert_to(string_agg(to_jsonb(l)::text,'|' ORDER BY id_evento),'UTF8')),'hex'),
 'grupos',(SELECT jsonb_agg(t) FROM (SELECT tipo,count(*) AS qtd,count(*) FILTER(WHERE cod_cidade IS NULL AND codigo IS NOT NULL) AS ibge, sum(conclusoes) AS conclusoes, count(*) FILTER(WHERE conclusoes>0) AS com FROM """+group+""" GROUP BY 1)t),
 'fontes',(SELECT jsonb_agg(jsonb_build_array(id_evento,nova_cidade,novo_pais)) FROM """+group+""" WHERE tipo IN ('fonte','pais')))::text AS payload FROM """+group+""" l"""
if __name__=='__main__':
 for key,ct in [('geo',audit),('cod',audit.replace("'grafia','fonte','pais'","'codigo'"))]:
  r=query(base+ct+resumo('lote'));print(key,r,flush=True)
  assert r['unicos']==r['n'] and len(r['sha'])==64
  (W/('antes01-'+key+'.json')).write_text(json.dumps(r))
