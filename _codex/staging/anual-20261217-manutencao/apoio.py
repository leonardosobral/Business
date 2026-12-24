from pathlib import Path
import json,sys,hashlib,datetime
P=Path(__file__).resolve().parent
R=P.parent/'anual-20261216-r2'
C=P.parent/'anual-20261216-carga'
Q=P.parents[1]/'sql'/'manutencao-2026'
sys.path.insert(0,str(R))
from common import query,cf,cfg
def store(k,v):
 with (P/(k+'.json')).open('x') as f:json.dump(v,f,indent=2,ensure_ascii=False)
def read(k):return json.loads((P/(k+'.json')).read_text())
def md(s):return hashlib.md5(s.encode()).hexdigest()
def sha(s):return hashlib.sha256(s.encode()).hexdigest()
def state():
 return query("""SELECT jsonb_build_object('cells',(select jsonb_agg(jsonb_build_object('id',c.id,'v',c.version,'s',c.content,'md',md5(c.content),'n',c.notebook_id,'run',r.id,'frozen',r.frozen,'slug',c.source_key) order by c.id) from estudo.notebook_cells c LEFT JOIN LATERAL(SELECT id,frozen FROM estudo.notebook_runs s where s.cell_id=c.id order by s.id desc limit 1)r on true where not c.archived and (c.notebook_id=70 or c.id in (418,458,460,484,479,464,465,357,463))),
 'fichas',(select jsonb_agg(to_jsonb(a))from (select e.id_evento,e.data_final,e.url_resultado,r.sexo,r.percurso,r.nome_categoria,r.idade_range,count(*) n,count(r.data_nascimento) nasc,count(*)filter(where r.tempo_total is null or r.tempo_total=time '00:00:00') sem_tempo,count(*)filter(where r.pcd) pcd,count(*)filter(where r.homologado and r.concluinte and r.status_final=0) ok from public.tb_resultados r join public.tb_evento_corridas e using(id_evento)where r.id_evento in(46804,40541,43491,41495,47602,59171) group by 1,2,3,4,5,6,7 order by 1,4,5,6)a),
 'funcoes',(SELECT jsonb_object_agg(p.oid::regprocedure::text,md5(pg_get_functiondef(p.oid))) FROM pg_proc p WHERE p.pronamespace='public'::regnamespace AND p.proname IN ('get_id_geracao','get_id_dim_faixa','get_id_categoria_cbat','extrair_faixa_etaria')),
 'vazios',jsonb_build_array(public.get_id_geracao(NULL::int4range,2026,NULL::date,date '2026-09-13'),public.get_id_categoria_cbat(NULL::int4range)),
 'views',(select jsonb_object_agg(relname,md5(pg_get_viewdef(oid,true))) from pg_class where (relname in ('vwbi_perfil_br_2026','vw_resultados_2026','vw_resultados_comparativo_2025_2026') and relnamespace='estudo'::regnamespace) or (relname='vwbi_fat_perfil_br_2026' and relnamespace='public'::regnamespace)),
 'nova',to_regclass('estudo.fat_perfil_br_2026_20261217')::text,
 'r2',(select quality->'eligible' from estudo.fat_perfil_br_2026_20261216_r2_audit))::text AS payload""")
def cells():return {i['id']:i for i in read('inicio')['cells']}
if __name__=='__main__':
 v=state();assert all(md(i['s'])==i['md'] for i in v['cells']);store('inicio',v)
 print({k:d for k,d in v.items() if k not in('cells','fichas')})
 print([(t['id_evento'],t['percurso'],t['nome_categoria'],t['n'],t['ok'],t['nasc'],t['sem_tempo'],t['pcd'])for t in v['fichas']])
