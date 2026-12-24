import sys, json, hashlib, os, re
from pathlib import Path
W=Path(__file__).resolve().parent
B=W.parents[2]
H=W.parent/'refresh-completo-20261109'
M=W.parent/'manutencao-20261216'
D=W.parent/'anual-20261216-equipe'
sys.path.insert(0,str(M))
from install import cfg
from comum import cf,query,remote,digest
def save(file,data):
 (W/file).write_text(json.dumps(data,ensure_ascii=False,indent=2))
def read(file):return json.loads((W/file).read_text())
def src(id):return (W/'src'/f'{id}.txt').read_text().strip()
def write(id,data): (W/f'{id}.sql').write_text(data.strip().rstrip(';')+'\n')
if __name__=='__main__':
 assert not (W/'before.json').exists()
 s=query("""SELECT jsonb_build_object('cells',(SELECT jsonb_agg(jsonb_build_object('id',c.id,'version',c.version,'hash',md5(c.content),'n',notebook_id,'content',c.content,'run',(SELECT max(id) FROM estudo.notebook_runs WHERE cell_id=c.id)) ORDER BY c.id) FROM estudo.notebook_cells c WHERE NOT archived AND (id=251 OR id between 343 and 369 OR id IN(376,377,378,379,380,384,387,404,405,406,407,408,409,410,411,412,413,414,415,417,418,419,420,453,458,459,460,462,463,464,465,466,467,479,481,484))),
 'receipt',(SELECT to_jsonb(a) FROM estudo.fat_perfil_br_2026_20261216_r2_audit a),
 'columns',(SELECT jsonb_object_agg(t,n) FROM (SELECT table_name AS t,jsonb_agg(column_name ORDER BY ordinal_position) AS n FROM information_schema.columns WHERE table_schema='estudo' AND table_name like '%20261216_r2' GROUP BY 1)q),
 'products',(SELECT jsonb_agg(jsonb_build_array(p.codigo,p.publicacao_id,p.status,w.run_id)) FROM estudo.produtos p LEFT JOIN estudo.web_publicacoes w ON w.id=p.publicacao_id),
 'annual',(SELECT result->'rows'->0->'payload' FROM estudo.notebook_runs WHERE id=412 AND frozen),
 'base',(SELECT result->'rows'->0->'payload' FROM estudo.notebook_runs WHERE id=351 AND frozen))::text AS payload""")
 for c in s.pop('cells'):
  raw=c.pop('content')
  assert hashlib.md5(raw.encode()).hexdigest()==c['hash'],c['id']
  (W/'src'/f"{c['id']}.txt").write_text(raw)
  s.setdefault('cells_meta',{})[str(c['id'])]=c
 for key in ('annual','base'):save(key+'.json',s.pop(key))
 save('before.json',s)
 print(s['columns'],s['products'])
