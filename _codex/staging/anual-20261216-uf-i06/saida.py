from verificar import *
from contar import conf,samples,d,gera
import csv
outdir=B/'_codex/docs/2026-12-16-ufs-e-faixas'
outdir.mkdir(exist_ok=True)
def clean(v):
 if not isinstance(v,str):return v
 v=' '.join(v.split())
 return "'"+v if v.startswith(('=','+','-','@')) else v
def csvfile(name,headers,rows):
 path=outdir/name
 with path.open('w',encoding='utf-8-sig',newline='') as w:
  f=csv.writer(w,delimiter=';');f.writerow(headers)
  for row in rows:
   assert len(row)==len(headers)
   f.writerow([clean(c) for c in row])
 with path.open(encoding='utf-8-sig') as w:
  arr=list(csv.reader(w,delimiter=';'))
  assert len(arr)==len(rows)+1 and all(len(x)==len(headers) for x in arr)
 print(name,len(rows),path.stat().st_size)
 return arr[1:]
v=ler('final');f=ler('statusfinal')
for i,vers,md,run,flag in f['runs']:
 t=next(x for x in ler('contexto')['cells'] if x['id']==i)
 assert flag and (vers,md)==(t['v'],t['md'])
assert len(f['runs'])==9
active=[x for x in samples if x[0]!=42139]
assert Counter((k,c,n,b,u,z) for k,c,l,h,n,b,u,z,p,vv in active)==Counter(tuple(x) for x in f['faixas'])
assert {int(k):int(n) for k,n in f['r']}=={k:x['afetados'] for k,x in conf.items() if k!=42139}
act={x[0]:x[1:] for x in v['novos']}
def url(k):
 return 'https://business.roadrunners.run/eventos/?id_evento='+str(k)+'&sessao=dados'
def agecsv():
 headers=['Evento','Prova','Data','Categoria','Idade mínima escrita','Idade máxima escrita','Última idade gravada','Faixa gravada','Se o teto for inclusivo','Conclusões em alerta','Com nascimento plausível','Sem nascimento plausível','Na última idade em 31/12','Fora mesmo incluindo teto','Sem nascimento que perderiam a década se incluirmos o teto','Link da ficha']
 dados=[]
 for k,c,lo,hi,n,nasc,ult,fora,pen,stored in sorted(active,key=lambda x:(-x[6],-x[4],x[0],x[1])):
  assert stored=='['+str(lo)+','+str(hi)+')'
  dados.append([k,conf[k]['prova'],conf[k]['data'],c,lo,hi,hi-1,stored,f'[{lo},{hi+1})',n,nasc,n-nasc,ult,fora,n-nasc if d(lo,hi-1,10)!=d(lo,hi,10) else 0,url(k)])
 rows=csvfile('faixas-por-prova.csv',headers,dados)
 print([sum(int(x[j]) for x in rows) for j in range(9,15)])
 assert [sum(int(x[j]) for x in rows) for j in range(9,15)]==[187280,57046,130234,8539,94,44926]
def geocsv():
 headers=['Evento','Prova','Dia','País anterior','UF anterior','Cidade anterior','País atual','UF atual','Cidade atual','IBGE atual','ID localidade atual','Conclusões','Situação','Observação','Referência','Cadastro']
 dados=[]
 for t in ns:
  k=t['id'];r=pro.get(k) or a2[k]
  anterior=r['cidade'] if k in pro else r['local']
  cidade,uf,pais,ib,loc,ativo,rev=act.get(k,[anterior,r['estado'],'BR',None,None,True,None])
  e=t['evidencia']
  if k==37644:
   e='O regulamento de Caém cita 150 inscrições e 5 km. A ficha possui 953 conclusões nos 5 km e 606 nos 10 km. Cidade e IDs restaurados. Conferir a origem da classificação antes de georreferenciar.'
   st='Vínculo com resultado em revisão'
  elif not t.get('confirma',True): st='UF pendente'
  elif k==47565:st='UF corrigida, falta município no BI'
  elif pais!='BR':st='País corrigido'
  elif k in pro or uf!=r['estado']:st='UF e cidade corrigidas'
  else:st='Município normalizado'
  dados.append([k,t['nome'],t['dia'],'BR',r['estado'],anterior,pais,uf,cidade,ib,loc,t['n'],st,e,t['url'] or url(k),url(k)])
 assert sum(z[12]=='UF pendente' for z in dados)==6 and len(dados)==177
 csvfile('ufs-e-fontes.csv',headers,sorted(dados,key=lambda z:(z[12],-z[11],z[0])))
 headers=['Evento','Prova','Data','UF','Cidade','Conclusões','UF ausente ou inválida','Cidade vazia','Sem correspondência no BI com conclusões','Sem correspondência no BI sem conclusões e com cidade','Nome sugerido no BI','Revisão','Cadastro']
 regs={}
 for row in v['lista']:
  x=row['dados'];k=x['id_evento']
  opts,orig=regs.setdefault(k,(set(),x));opts.add(row['k'])
 dados=[]
 for k,(opts,x) in regs.items():
  if k==37644:obs='Conferir fonte dos resultados de 5 e 10 km antes de associar a Caém.'
  elif k==47128:obs='Santa Elena de Uairén/AC. Suspeita de prova na Venezuela. A cronometragem não confirma a largada.'
  elif k==47565:obs='Cadastrar município IBGE 5101837 nas referências locais e no BI.'
  elif k==49634:obs='GOIANIA/PE. Verificar Goiana/PE ou Goiânia/GO na fonte.'
  elif k in pro:obs=next(x['evidencia'] for x in ns if x['id']==k)
  elif x['sugestao'] and x['id_candidato']==x['localidade']:obs='ID coincide com o BI. Verificar histórico e propostas de geocodificação antes de padronizar a grafia.'
  else:obs='Confirmar município e UF com o local de largada ou regulamento.'
  dados.append([k,x['prova'],x['data'],x['uf'],x['cidade'],x['conclusoes'],*['Sim' if j in opts else '' for j in ('g02','g01','g03','g07')],x['sugestao'],obs,url(k)])
 assert [sum(z[i]=='Sim' for z in dados) for i in range(6,10)]==[6,11,60,41]
 assert sum(z[5]for z in dados)==32446
 csvfile('pendencias-geograficas.csv',headers,sorted(dados,key=lambda z:(not z[6],-z[5],z[0])))
if __name__=='__main__':agecsv();geocsv()
