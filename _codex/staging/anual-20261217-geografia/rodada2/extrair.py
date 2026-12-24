from fontes import *
import re
from datetime import datetime
COD={59220:2107506,59878:5300108,46854:2402204}
REF={59220:('4a0317da5f36dd0a1244c4fc5ff90d946ac7a3c28baacb72280f04f019c9c554',121,85,'5km','Corrida de 5 km. Caminhada sem distância publicada, fora da classificação.'),
59878:('b9795446f78c633fad09832ea805d42fbb8b7405bd9ce8ab864c7315f063d48b',25,16,'11.4km','Classificação individual de 11,4 km. Três voltas completas. Revezamentos na fonte da cronometragem.'),
46854:('430c5ce03892c490d6799978a3c29f49096c89933df92460ea809d37d311027b',94,0,'0.3km,0.6km,0.9km,1km','Resultados parciais. Faltam tempos de largada em seis baterias e a confirmação da distância da bateria 900 PCD.')}
def tempo(strt):
 if not strt:return None
 assert re.fullmatch(r"[0-2]\dh[0-5]\d'[0-5]\d(,\d{1,3})?",strt)
 return strt.replace("h",":").replace("'",":").replace(',','.')
def entradas(i):
 sha,m,f,kms,nota=REF[i]
 assert len(nota)<=128
 raw,t,a,ins,res=ler(i)
 assert hashlib.sha256(raw).hexdigest()==sha
 assert len({e['d'] for e in ins})==len(ins)
 assert len({e['d'] for e in res})==len(res)
 en={e['d']:e for e in ins}
 saida=[]; fora=Counter()
 flags=Counter()
 sex=Counter();allp=Counter();cat=Counter()
 curso={v.get('nom'):int(v.get('distance')) for v in t.iter('Pcs')}
 for y in res:
  e=en[y['d']];p=e.get('p','');categoria=e.get('ca','')
  if i==59220:
   if p=='CAMINHADA':fora['caminhada']+=1;continue
   assert p=='5KM'
   if y['t'] in ('Não terminou','Desqualificado'):fora[y['t']]+=1;continue
   dist='5';mod='5KM'
   if categoria[:1] in ('M','F') and categoria[:1]!=e['x']:flags['sexo_categoria']+=1
  elif i==59878:
   if y['t']=='DSQ':fora['DSQ']+=1;continue
   if not p:fora['sem_modalidade']+=1;continue
   if not p.startswith('SOLO '):fora['trios']+=1;continue
   if y['to']!='3':fora['incompletas']+=1;continue
   assert y['ds']=='11400' and a.get('nbTours')=='3' and a.get('distanceTour')=='3800'
   dist='11.4';mod='11.4KM SOLO';categoria='SOLO'
  else:
   if y['t']==y['b']==y['re'] and y['t'][:2] in ['16','17']:
    fora['hora_sem_largada']+=1;continue
   if not curso.get(p):
    assert p=='900 PCD';fora['sem_distancia']+=1;continue
   assert curso[p] in (300,600,900,1000) and y['t'].startswith('00h')
   dist=str(curso[p]/1000).removesuffix('.0')
   mod=p.split(' ')[0]
   if dist=='1':mod+=' '+p.split(' ')[1]
   categoria=e['ip1']
   assert categoria in ['6-7','8-9','10-11','12-13','14-15','PCD']
  bib=int(e['d']);s=e['x']
  assert s in ('F','M') and bib>0
  tt=tempo(y['t']);tb=tempo(y['re'])
  assert '00:00:00'<tt<='03:00:00' and tt<=tb and tb<'03:00:00'
  nome=e['n'].strip()
  assert len(nome.split())>1 and not re.search(r'[0-9@/<>]',nome)
  # Somente o ano, representado em 31/12 conforme o importador Wiclax. Na escolar usar a categoria, sem data de nascimento.
  ano=e.get('a') if i==59220 else None
  if ano and not 1940<=int(ano)<=2012:ano=None;flags['ano_incompativel']+=1
  allp[mod]+=1;sex[mod,s]+=1;cat[mod,s,categoria]+=1
  saida.append(dict(bib=bib,nome=nome,km=dist,mod=mod,cat=categoria,sexo=s,liq=tt,bruto=tb,ano=ano,geral=allp[mod],possexo=sex[mod,s],poscat=cat[mod,s,categoria]))
 assert len(saida)==m and sum(y['sexo']=='F' for y in saida)==f and len(saida)+sum(fora.values())==len(res)
 assert len({(x['bib'],x['km']) for x in saida})==len(saida)
 assert all([y['liq'] for y in saida if y['mod']==k]==sorted(y['liq'] for y in saida if y['mod']==k) for k in allp)
 doc=dict(fonte=sha,recebidas=len(res),excluidas=dict(fora),alertas=dict(flags),validadas=m,f=f,provas=dict(allp),ano=sum(bool(y['ano']) for y in saida))
 print(i,doc,flush=True)
 return saida,doc
if __name__=='__main__':
 for k in COD:entradas(k)
