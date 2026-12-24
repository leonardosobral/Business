from extrair import *
import base64
conf=get('situacao')
orig={e['id']:e for e in conf['eventos']}
def pacote(eventos,sim):
 b=[];res={}
 for i in eventos:
  e=orig[i];city,uf,ibge,mid,ufb,cityb=next(x for x in get('local')['cidades'] if x[2]==COD[i])
  assert (uf,city)==(ufb,cityb) and e['ativo'] and not(e['v'] or e['tmp'] or e['perc'] or e['proc'] or e['cidade'] or e['u'] or e['obs'])
  rows,doc=entradas(i)
  sha,m,f,kms,nota=REF[i]
  if i==46854:nota='Resultados parciais. Somente baterias com distância e duração válidas. Sem comparações por sexo.'
  b.append(dict(id=i,rev=e['rev'],hash=e['m'],dia=e['dt'],city=city,uf=uf,ibge=ibge,mid=mid,completo=(i==59220),kms=kms,nota=nota,n=m,f=f,d=len(kms.split(',')),ano=doc['ano']))
  res[str(i)]=rows
  keep('origem-'+str(i),doc)
 funcs={k:hashlib.md5(v.encode()).hexdigest() for k,v in conf['rotinas'].items() if k in ('gera_resultados','atualiza_classific_f1')}
 return dict(actor=139,sim=sim,b=b,funcs=funcs),res
def execu(eventos,sim):
 opt,rows=pacote(eventos,sim)
 sc=(W/'processar.cfscript').read_text()
 key=hashlib.sha256((sc+json.dumps(opt['b'],sort_keys=True)+json.dumps(rows,sort_keys=True)).encode()).hexdigest()
 name=('-'.join(map(str,eventos)))
 ftest='teste-'+name
 if not sim:assert get(ftest)['digest']==key
 fname=ftest if sim else 'carga-'+name
 if (W/(fname+'.json')).exists():
  assert get(fname)['digest']==key
  print('Comprovante existente',fname);return
 # Apenas o corpo autenticado em memória transporta os dados, sem nomes na URL, no arquivo CF ou nos logs locais.
 old=remote.__globals__['HELPERS']
 start=old.index('def bridge(');end=old.index('def raw_query(')
 scoped=old[start:end].replace('def bridge(root,body):','def coletar(root,body,batch):').replace("'--data-urlencode','key='+token,","'--data-urlencode','key='+token,'--data-urlencode','batch@-',").replace("],capture_output=True,text=True,timeout=100)", "],input=batch,capture_output=True,text=True,timeout=100)")
 assert 'input=batch' in scoped and "'batch@-'" in scoped
 run=scoped+"""
try:
 res=coletar(ROOT,payload['cf'],json.dumps(payload['rows'],ensure_ascii=True))
except RuntimeError as e:
 import re
 try: info=json.loads(str(e))
 except: info={}
 msg=info.get('ERROR',info.get('error','erro'))
 detail=info.get('DETAIL',info.get('detail',''))
 hint=re.findall('(?:ERROR: |Error: |SQLState: |syntax error at |Error Executing |Parameter |Cannot |Invalid |The value of the |The element |The method |Variable |The following information |function |column |relation ).{0,110}',detail)
 print(json.dumps({'falha':msg[:160] if not any(c.isdigit() and len(msg)>180 for c in msg) else 'Falha na carga','info':[l.split('Detail:')[0] for l in hint[:1]]}))
else:print(json.dumps(res))
"""
 r=remote(run,dict(cf=cfg(opt)+preamble+sc,rows=rows))
 print(str(r)[:850],flush=True)
 if 'falha' in r:sys.exit(1)
 assert len(r['eventos'])==len(eventos) and r['teste']==sim
 keep(fname,dict(digest=key,**r))
if __name__=='__main__':
 assert sys.argv[1] in ['teste','gravar']
 execu([int(k) for k in sys.argv[2:]],sys.argv[1]=='teste')
