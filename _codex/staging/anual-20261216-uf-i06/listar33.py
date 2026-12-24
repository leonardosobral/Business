import csv
from saida import outdir,csvfile,url
from revisar33 import *
v=read33('valid')
def montar():
 rows=[]
 for k,city,uf,loc,ib,pais,ativo,hs,coord,rev,bi,dim in v['fichas']:
  a=D[k]
  assert a['uf']==uf and a['localidade']==loc and a['ibge_por_id']==ib and city==a['sugestao'] and bi==dim==1 and ativo and pais=='BR'
  rows.append([k,a['prova'],a['data'],uf,a['cidade'],city,ib,loc,a['conclusoes'],url(k)])
 assert len(rows)==33 and sum(x[8]for x in rows)==23258
 csvfile('municipios-33.csv',['Evento','Prova','Data','UF mantida','Cidade anterior','Cidade corrigida','IBGE preenchido','ID de localidade mantido','Conclusões','Cadastro'],sorted(rows,key=lambda x:-x[8]))
 with (outdir/'pendencias-geograficas.csv').open(encoding='utf-8-sig') as f:h,*t=csv.reader(f,delimiter=';')
 pending=[r for r in t if int(r[0]) not in D]
 assert len(pending)==78 and set(int(r[0])for r in pending)=={x['dados']['id_evento']for x in v['fila']}
 for r in pending:
  k=int(r[0])
  sel=[x for x in v['fila']if x['dados']['id_evento']==k]
  assert int(r[5])==sel[0]['dados']['conclusoes']
  assert set(x['k']for x in sel)=={j for i,j in enumerate(['g02','g01','g03','g07']) if r[6+i]=='Sim'}
  if k==37644:r[11]='Resultados de São Paulo em 20/11/2025 (ficha 33084). Corrigir o vínculo do lote de 1.559 antes de atribuir a cidade de Caém. Aguardando a classificação própria da prova baiana.'
 assert sum(int(r[5]) for r in pending if r[8]=='Sim')==9188
 csvfile('pendencias-geograficas-466.csv',h,pending)
 dd=read33('diferencas')
 aa=[x for x in ler('i06')['faixas']if x[0]!=42139]
 rot=Counter()
 for x in aa:rot[x[1]]+=x[5]
 assert len(rot)==1025 and sum(rot.values())==187280
 ag=[(c,rot[c],a,b or 'Sem faixa','Rever distância e categoria' if not b else 'Inclui a última idade escrita') for c,n,a,b in dd if c in rot]
 assert len(ag)==1025 and sum(x[1]for x in ag if x[3]=='Sem faixa')==13
 csvfile('simulacao-i06-1025.csv',['Categoria','Alertas i06 na execução 461','Intervalo atual','Intervalo proposto','Simulação para revisão'],sorted(ag,key=lambda x:(x[3]!='Sem faixa',-x[1],x[0])))
 print('alertas',len(ag),len([x for x in ag if x[3]=='Sem faixa']))
 print('somas',sum(x[5]for x in aa if x[0]!=42139),len(set(x[0]for x in aa)))
if __name__=='__main__':montar()
