from verificar import *
sys.path.insert(0,str(W.parent))
import checar,collections,xml.etree.ElementTree as ET
from collections import Counter
def ler(i):
 d=checar.get(i)
 t=ET.fromstring(d)
 a=t.find('./Etapes/Etape')
 ins=[el.attrib for el in a.findall('./Engages/E')]
 ts=[el.attrib for el in a.findall('./Resultats/R')]
 return d,t,a,ins,ts
if __name__=='__main__':
 for i in [59220,59878,46854]:
  d,t,a,ins,ts=ler(i)
  print(i,hashlib.sha256(d).hexdigest(),{k:v for k,v in t.attrib.items() if k in ['ville','nom','organisateur','organisateurNom']},{k:v for k,v in a.attrib.items() if k in ['nom','distance','date']})
  print('ins',len(ins),'res',len(ts),'bibs',len(set(o.get('d') for o in ins)),len(set(o.get('d') for o in ts)),Counter(e.get('p') for e in ins),Counter(e.get('x') for e in ins))
  print('reg',[(e.get('t'),e.get('b'),e.get('re')) for e in ts[:3]],'faltantes',len(set(o.get('d') for o in ts)-set(o.get('d') for o in ins)))
  print('by cat',Counter(a.get('ca') for a in ins).most_common(8))
  ma={x['d']:x for x in ins if 'd' in x}
  print(Counter((ma.get(y.get('d'),{}).get('p'),y.get('to'),y.get('ds'),bool(y.get('b')),len(ma.get(y.get('d'),{}).get('n',''))>0) for y in ts))
  print('attrs',Counter(k for o in ins for k in o))
  print('paces',Counter((a.get('m','')[:2]) for a in ts).most_common(8),'sex',Counter((ma.get(y.get('d'),{}).get('x'),len(ma.get(y.get('d'),{}).get('n',''))>0) for y in ts))
