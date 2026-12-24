from saida import csvfile,url,outdir
from nota477 import *
from collections import Counter
import csv
def prioridades():
 d={}
 for row in le('itens483')['rows']:
  for t in row['itens']:
   k=t['id_evento']
   rec=d.setdefault(k,dict(prova=t['prova'],uf=t['uf'],data=t['data'],motivos=Counter(),cats=Counter(),sem=0,n=0,topo=0,cod=0))
   rec['motivos'][row['motivo']]+=t['afetados']
   rec['cats'][t['categoria']]+=t['afetados']
   rec['sem']+=t['sem_nascimento'];rec['n']+=t['afetados'];rec['topo']+=t['no_teto'];rec['cod']+=t['afetados'] if t['categoria'] in ('M0015','F0015')else 0
 fichas=dict(le('referencias0015')['fichas'])
 toda={x[0] for x in le('referencias0015')['grupos']}
 fontes={46804,40541}
 assert all(d[k]['sem']==d[k]['n']==d[k]['cod'] for k in toda)
 assert sum(d[k]['n']for k in fontes)==1510 and sum(d[k]['n']for k in toda-fontes)==598
 rows=[]
 for k in sorted(d,key=lambda key:(-d[key]['sem'],-d[key]['n'],key)):
  t=d[k]
  if k in fontes:acao='Idade zero em toda a classificação. Solicitar nova fonte e manter a idade desconhecida até confirmação.'
  elif k in toda:acao='Prova inteira com M0015 e F0015 sem nascimento. Conferir se os códigos são genéricos.'
  elif t['motivos']['Outra faixa começa no teto']:acao='Verificar sobreposição de categorias no regulamento por distância e sexo.'
  elif t['motivos']['Código ambíguo']:acao='Confirmar o significado do código com a cronometragem.'
  elif t['cod']:acao='Conferir se há categorias juvenis válidas e se a idade veio zerada.'
  else:acao='Verificar o limite final no regulamento e na classificação por distância e sexo.'
  rows.append([k,t['prova'],t['uf'],t['data'],t['n'],t['sem'],t['topo'],t['cod'],', '.join(f'{x} ({n})' for x,n in t['cats'].most_common()),' | '.join(f'{x} ({n})' for x,n in t['motivos'].most_common()),acao,url(k),fichas.get(k,'')])
 out=csvfile('prioridades-por-prova-483.csv',['Evento','Prova','UF','Data','Conclusões em alerta','Sem nascimento válido','Idade no teto em 31/12','M0015 ou F0015 em alerta','Categorias e quantidades','Motivos e quantidades','Próxima ação','Ficha no Business','Classificação de referência'],rows)
 assert len(out)==len({r[0] for r in out})==557 and [sum(int(r[i])for r in out)for i in range(4,8)]==[7669,6088,198,3455]
 assert all(not any(y.startswith(('=','+','-','@')) for y in x)for x in out)
 print([(x[0],x[4])for x in out[:5]])
if __name__=='__main__':prioridades()
