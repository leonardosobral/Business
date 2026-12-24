from confere01 import *
def prep(grupo):
 key='id_resultado' if grupo=='faixas' else 'id_evento'
 base=(W/(grupo+'-01.sql')).read_text()
 if grupo=='faixas': det="SELECT id_evento,count(*) n,count(distinct nova) faixas FROM lote GROUP BY 1"
 else:det="SELECT count(*) AS n,count(distinct novo) AS nomes,sum(n) AS impacto, count(fornecedor) as com_fornecedor FROM lote"
 sql=base+""" SELECT jsonb_build_object('n',count(*),'unicos',count(distinct """+key+"""),'sha',encode(sha256(convert_to(string_agg(to_jsonb(l)::text,'|' ORDER BY """+key+"""),'UTF8')),'hex'),'grupos',(SELECT jsonb_agg(t) FROM ("""+det+""") t))::text AS payload FROM lote l"""
 res=query(sql)
 print(grupo,res,flush=True)
 (W/('antes02-'+grupo+'.json')).write_text(json.dumps(res))
if __name__=='__main__':
 for k in sys.argv[1:]:prep(k)
