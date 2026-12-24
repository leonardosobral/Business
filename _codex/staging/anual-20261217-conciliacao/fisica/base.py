from recibo import *
import inspect
audit=read17('audit')
assert read17('tipos')['divergencias']==0 and read17('painel')['estado']=='matched'
assert audit['snapshot_id']=='358537186:358537186:'
allids=[464,465,467,479,343,351,353,357,364,354,347,355,359,378,363,366,367,368,384,466,380,405]
def old(i):return prev['fontes'][str(keymap[i])]
for i in keymap:
 t=run(i)
 assert prev['fontes'][t['cell']]['ok'] and digest17(prev['fontes'][t['cell']]['s'].strip())==t['hash']
 assert old(i)['ok'] and (i==418 or old(i)['s'].strip()==src(i))
def new(i):return read17(f'run-{i}') if (D/f'run-{i}.json').exists() else run(i)
def report(i):return int(new(i)['cell']),int(new(i)['id'])
def ver(o):
 assert o['status']=='ok' and not o['trunc'] and o['rows']>0 and o['hash']==digest17((D/f"{o['key']}.sql").read_text().strip()),o['key']
def emit(i,q):
 q=q.strip()
 f=D/f'{i}.sql'
 if f.exists():assert q==f.read_text().strip()
 else:f.write_text(q+'\n')
def apply17(i,q):
 assert i in allids+[418]
 q=q.strip().rstrip(';')
 emit(i,q)
 if (D/f'run-{i}.json').exists():ver(new(i));return
 x=old(i)
 arg=dict(ident=x['id'],sql=q,sec=x['n'],existing=True,before=dict(id=x['id'],hash=x['md'],version=x['v'],n=x['n'],run=x['run']),actor=139)
 cmd=lib.execute.split("if(r.status==")[0].replace('"key":cfg.ident','"key":'+str(i))
 if i not in [418,467]:cmd+='if(r.status=="ok" && !r.truncated)report["data"]=deserializeJSON(r.result_json).rows;'
 res=cf(cfg(arg)+preamble+lib.register+cmd)
 store17(f'run-{i}',res)
 print(i, res['cell'],res['version'],res['id'],res['rows'],res['ms'],res['status'],res['err'][:270],flush=True)
 ver(res)
def lock17(ids):
 for i in ids:ver(new(i))
 if (D/f'frozen-{ids[0]}.json').exists():assert read17(f'frozen-{ids[0]}')==[new(i)['id'] for i in ids];return
 lib.W=D;lib.read=lambda f:read17(f[:-5]);lib.save=lambda f,v:store17(f[:-5],v)
 lib.freeze(ids)
def prefix():
 return filtro().replace("audit.status='ready_for_review'",f"audit.snapshot_id='{audit['snapshot_id']}' AND audit.status='ready_for_review'")
def template(i):
 assert i in allids and i not in [466,380]
 txt=old(i)['s'].strip()
 if i==405:
  r=new(364);assert r['id']!='519'
  txt=re.sub(r'\b426\b',r['id'],txt).replace("cell_id=496 AND cell_version=1",f"cell_id=496 AND cell_version={r['version']}").replace("'verificado_em','2026-12-16'","'verificado_em','2026-12-17'").replace('Triagem em 16/12/2026','Triagem em 17/12/2026')
 sql=adaptar(txt).replace(filtro(),prefix()).replace('-- R2 ·','-- Versão de 17/12 ·')
 assert '_r2' not in sql and 'fato_pr_audit' not in sql and fact in sql
 return f'-- Anual 2026 · {lib.titles[i]} · carga física de 17/12 · corte em 16/12\n'+sql
def vals(i):
 q=new(i);return q['data']
def pay(i):return vals(i)[0]['payload']
def batch(ids):
 for i in ids:
  try:apply17(i,template(i))
  except Exception as e:print('Falhou',i,str(e)[-280:],flush=True)
if __name__=='__main__':batch(allids[:-3])
