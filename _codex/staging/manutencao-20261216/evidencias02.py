from ops import *
from comum import query
out=query((W/'evidencias02.sql').read_text())
assert len(out['itens'])==49
(W/'evidencias02.json').write_text(json.dumps(out,ensure_ascii=False,indent=2))
for t in out['itens']:
 a,b,d=t['a'],t['b'],t['d']
 if a['nv']!=b['nv'] or a['nv']!=t['total']:continue
 print(a['id_evento'],b['id_evento'],a['nv'],','.join(k+'='+str(a[k])+'/'+str(b[k]) for k in a if a[k]!=b[k] and k not in ['id_evento','a','b','cidade','data_final','oficiais']),','.join(k+str(v) for k,v in d.items() if k not in ['a','b'] and v))
