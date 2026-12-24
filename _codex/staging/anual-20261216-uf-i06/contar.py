from obter import *
from collections import Counter,defaultdict
from bisect import bisect_right
z=ler('i06')
a=ler('origem')
conf={x['id_evento']:x for x in a['totais'] if 'afetados' in x}
labels={(x['id_evento']):x['prova'] for x in conf.values()}
def gera(lo,hi):
 limits=[14,17,30,46,62,81]
 i,j=bisect_right(limits,lo),bisect_right(limits,hi)
 return (i if i==j else bisect_right(limits,(lo+hi)//2) if lo>=14 and j-i==1 else None)
def d(lo,hi,b):
 k=lambda x:0 if x<20 else min(x,70)//b
 return k(lo) if k(lo)==k(hi) else None
conta=Counter()
samples=[]
ag=defaultdict(Counter)
script=Path('/Users/Shared/Projects/Datagrip/queries/RH_MNT.sql').read_text()
vis=defaultdict(set)
for id,lo,hi,s,n in z['viz']:vis[id,s].add(lo)
for id,cat,lo,hi,anual,n,nasc,ult,fora,pen in z['faixas']:
 old=f'[{lo},{hi})'
 new=f'[{lo},{hi+1})'
 v=z['funcao'].get(cat)
 regra='nova' if v==new else 'igual' if v==old else 'nula' if not v else 'outra'
 conta[id]+=n
 info=Counter(n=n,nasc=nasc,ult=ult,fora=fora,pen=pen,anual=n if anual else 0,sem=n-nasc,prox=n if hi+1 in vis[id,cat[0].upper()] else 0,colide=n if hi in vis[id,cat[0].upper()] else 0,rotulo=n if "nome_categoria = '"+cat+"'" in script else 0)
 info[regra]=n
 if anual:
  if gera(lo,hi-1)!=gera(lo,hi): info['gera']=n-nasc
  if d(lo,hi-1,10)!=d(lo,hi,10):info['dec']=n-nasc
  if d(lo,hi-1,5)!=d(lo,hi,5):info['cinco']=n-nasc
 for key in ['total',(lo,hi),regra,'R2' if anual else 'foraR2',('cat',cat)]:ag[key]+=info
 samples.append((id,cat,lo,hi,n,nasc,ult,fora,pen,v))
assert conta==Counter({k:x['afetados'] for k,x in conf.items()})
if __name__=='__main__':
 for k in ['total','R2','foraR2','nova','igual','nula','outra']:print(k,dict(ag[k]))
 print('faixas',len([k for k in ag if isinstance(k,tuple) and k[0]!='cat']))
 for k,v in sorted([(k,v) for k,v in ag.items() if isinstance(k,tuple) and k[0]!='cat'],key=lambda r:-r[1]['n']):
  if v['n']>=600 or v['dec'] or v['gera']:print(k,*(v[o] for o in ('n','nasc','ult','prox','colide','gera','dec','nova')))
 for row in sorted(samples,key=lambda r:-r[6])[:6]+sorted(samples,key=lambda r:-r[4])[:4]:print(labels[row[0]][:40],row)
