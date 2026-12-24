from pathlib import Path
import sys
W1=Path(__file__).resolve().parent
sys.path.insert(0,str(W1.parent/'anual-20261216-r2'))
from common import *
def ler(n):return json.loads((W1/(n+'.json')).read_text())
def salvar(n,v): (W1/(n+'.json')).write_text(json.dumps(v,ensure_ascii=False,indent=2))
def get(n,s):
 v=query(s)
 salvar(n,v)
 return v
geo="""(SELECT DISTINCT (x->>'id_evento')::int AS id_evento FROM estudo.notebook_runs a CROSS JOIN LATERAL jsonb_array_elements(a.result->'rows') w CROSS JOIN LATERAL jsonb_array_elements(w->'itens') x WHERE a.id=396 AND a.cell_id=470 AND a.frozen AND w->>'codigo'='g02')"""
if __name__=='__main__':
 s=get('origem',f"""SELECT jsonb_build_object('provas',(SELECT jsonb_agg(to_jsonb(v) order by v.id_evento) FROM (SELECT e.id_evento,e.nome_evento,e.cidade,e.estado,e.pais,e.id_localidade,e.cod_cidade,e.data_final,e.status_evento,e.ativo,e.id_agrega_evento,e.tipo_corrida,e.tag,e.url_resultado,e.url_inscricao,e.url_hotsite,e.organizador FROM public.tb_evento_corridas e JOIN {geo} x USING(id_evento))v),
 'totais',(SELECT jsonb_agg(x) FROM estudo.notebook_runs r CROSS JOIN LATERAL jsonb_array_elements(r.result->'rows')t CROSS JOIN LATERAL jsonb_array_elements(t->'itens')x WHERE (r.id=399 AND t->>'codigo'='i06') OR (r.id=396 AND t->>'codigo'='g02')),
 'consultas',(SELECT jsonb_agg(jsonb_build_object('id',c.id,'n',c.notebook_id,'v',c.version,'s',c.content,'hash',md5(c.content),'integra',r.sql_text=trim(c.content),'r',r.id,'atual',(select max(xr.id) from estudo.notebook_runs xr where xr.cell_id=c.id))) FROM estudo.notebook_cells c JOIN estudo.notebook_runs r on r.cell_id=c.id WHERE r.id in (396,399) AND r.frozen AND NOT c.archived),
 'campos',(SELECT jsonb_agg(column_name) FROM information_schema.columns WHERE table_schema='public' and table_name='tb_evento_corridas'),
 'funcao',(SELECT jsonb_agg(pg_get_functiondef(oid)) FROM pg_proc WHERE proname='extrair_faixa_etaria' AND prokind='f'))::text AS payload""")
 print(len(s['provas']),len(s['totais']),[(r['id'],r['v'],r['r'],r['integra'],r['atual']) for r in s['consultas']],str(s['funcao'])[:300]);print([k for k in s['campos'] if any(x in k for x in ('cid','lat','end','long','local','cep','origem'))])
