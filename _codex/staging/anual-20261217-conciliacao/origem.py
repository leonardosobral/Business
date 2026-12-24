from pathlib import Path
import sys,json,re
A=Path(__file__).resolve().parent
sys.path.insert(0,str(A.parent/'anual-20261217-manutencao'))
from filtros import *
def load(k):return json.loads((A/(str(k)+'.json')).read_text())
def save(k,v):
 f=A/(str(k)+'.json')
 if f.exists():assert load(k)==v,k
 else:
  with f.open('x')as h:json.dump(v,h,ensure_ascii=False,indent=1)
def prior(i):return json.loads((R/f'run-{i}.json').read_text())
keymap={prior(int(f.stem[4:]))['key']:int(prior(int(f.stem[4:]))['cell']) for f in R.glob('run-*.json')}
def current():
 return query("""SELECT jsonb_build_object('recibo',to_regclass('estudo.fat_perfil_br_2026_20261217_audit')::text,'executando',exists(select from pg_locks where locktype='advisory' AND classid=9282026 AND objid=1216 AND granted),
 'fontes',(SELECT jsonb_object_agg(c.id,jsonb_build_object('id',c.id,'v',c.version,'n',c.notebook_id,'md',md5(c.content),'s',c.content,'run',r.id,'ok',r.frozen AND r.status='ok' AND NOT r.truncated AND r.sql_text=trim(c.content) AND r.cell_version=c.version,'nr',r.row_count,'runmd',md5(r.result::text))) FROM estudo.notebook_cells c JOIN estudo.notebooks n USING(notebook_id) LEFT JOIN LATERAL(SELECT * FROM estudo.notebook_runs z WHERE z.cell_id=c.id ORDER BY id DESC LIMIT 1) r ON true WHERE n.caderno_id=6 AND NOT n.archived AND NOT c.archived AND (n.notebook_id in (69,70) OR c.id IN(402,405,417,418,459,515,251,458))),
 'produtos',(SELECT jsonb_agg(jsonb_build_array(p.codigo,p.publicacao_id,p.status,w.run_id) order by p.codigo) FROM estudo.produtos p LEFT JOIN estudo.web_publicacoes w ON w.id=p.publicacao_id),
 'leitor',(select max(id) from estudo.notebook_runs where cell_id=418 and frozen AND status='ok'))::text AS payload""")
def source(i):return load('antes')['fontes'][str(keymap.get(i,i))]
def src(i):return source(i)['s'].strip()
if __name__=='__main__':
 v=current();print(v['recibo'],v['executando'],v['leitor'])
 assert all(md(x['s'])==x['md'] for x in v['fontes'].values());save('antes',v)
 print('fontes',len(v['fontes']),'originais',keymap)
 for i,c in keymap.items():
  a=source(i)
  if a['run']!=int(prior(i)['id']) or not a['ok'] or src(i)!=(R/f'{i}.sql').read_text().strip():print('revisar',i,c,a['v'],a['run'],a['ok'])
 assert src(515)==emitir().strip()
