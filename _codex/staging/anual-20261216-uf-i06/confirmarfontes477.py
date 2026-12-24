from confirmar0015 import *
import hashlib,time,math
def conferir(arg):
 evt,sexo,total=arg
 n=0;gr=Counter(); vistos=set()
 for i in range(1,math.ceil(total/50)+1):
  u='https://esportecorrida.com.br/v3/ver_resultado.php?evt='+str(evt)+'&descricao='+sexo+'&tipo_busca=nome&busca=&faixa_etaria=&page='+str(i)
  for ii in range(2):
   try:
    d=fetch((evt,sexo,u))
    break
   except RuntimeError:
    if ii:raise
    time.sleep(1)
  assert d[2]==min(50,total-n) and d[4]==[str(total)],d[:5]
  assert not vistos.intersection(d[5])
  vistos.update(d[5])
  for a,b,v in d[3]:gr[a,b]+=v
  n+=d[2]
  time.sleep(0.18)
 assert len(vistos)==total
 return [evt,sexo,n,[[a,b,v] for (a,b),v in gr.items()]]
if __name__=='__main__':
 with concurrent.futures.ThreadPoolExecutor(max_workers=2) as pool:
  d=list(pool.map(conferir,[(e,s,int(n[0]))for e,s,_,_,n in json.loads(Path('transf37644/apos477/esporte.json').read_text())]))
 print(d)
 Path('transf37644/apos477/esporte_total.json').write_text(json.dumps(d))
