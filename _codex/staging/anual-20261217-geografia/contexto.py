import sys,json,pathlib
from pathlib import Path
P=Path(__file__).resolve().parent
sys.path.insert(0,str(P.parent/'anual-20261217-conciliacao/fisica'))
from baseline import query,remote,cf,root,Q,cfg,preamble,hashlib
def read(k):return json.loads((P/(k+'.json')).read_text())
def save(k,x):
 f=P/(k+'.json')
 if f.exists():assert read(k)==x,k
 else:
  with f.open('x') as out:json.dump(x,out,ensure_ascii=False,indent=1)
F={x['id']:x for x in read('fila')}
ids=','.join(map(str,F))
def fetch():
 t=query("""SELECT jsonb_build_object('cols',(select jsonb_object_agg(table_name,cols) from (select table_name,jsonb_agg(column_name ORDER BY ordinal_position) cols FROM information_schema.columns WHERE table_schema='public' AND table_name in ('tb_cidades','tbbi_dim_localidade','tb_evento_corridas','tb_evento_geocoding') GROUP BY 1) a),
 'triggers',(select jsonb_agg(pg_get_triggerdef(oid)) from pg_trigger where tgrelid='public.tb_evento_corridas'::regclass and not tgisinternal),
 'cells',(SELECT jsonb_agg(jsonb_build_object('id',id,'v',version,'src',source_key,'n',notebook_id,'tipo',cell_type,'s',content,'md',md5(content),'origem',origem) order by cell_order) from estudo.notebook_cells where notebook_id=70 and not archived),
 'pk',(SELECT jsonb_agg(jsonb_build_array(table_name,column_name,column_default,is_nullable)) FROM information_schema.columns where table_schema='public' and table_name in ('tb_cidades','tbbi_dim_localidade') and is_nullable='NO'),
 'constraints',(select jsonb_agg(pg_get_constraintdef(oid)) from pg_constraint where conrelid in ('public.tb_cidades'::regclass,'public.tbbi_dim_localidade'::regclass)),
 'geo',(select jsonb_agg(jsonb_build_array(id_evento,countg)) from (select id_evento,count(*) countg from public.tb_evento_geocoding where id_evento in ("""+ids+""") group by 1) t),
 'bi',(select jsonb_agg(to_jsonb(a)) from public.tbbi_dim_localidade a where a.id_localidade in (912,5486,1758,2834) or a.nome_cidade ilike 'Boa Esperança do Norte%'),
 'cad',(select jsonb_agg(to_jsonb(a)) from public.tb_cidades a where a.id_localidade in (912,5486,1758,2834) or a.cod_cidade=5101837 or a.nome_cidade ilike 'Boa Esperança do Norte%'))::text AS payload""")
 save('estado',t)
 for k in ['triggers','pk','constraints','geo','cad','bi']:print(k,str(t[k])[:680])
 print(t['cols']['tb_evento_corridas'])
 print([(a['id'],a['src'],a['v']) for a in t['cells'] if a['id']<=479])
if __name__=='__main__':fetch()
