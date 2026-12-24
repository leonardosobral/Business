from base import *
from validar_fontes import compare
import montar,validar17,types
def montar17():
 assert montar.montar(run).strip()==old(418)['s'].strip()
 assert load('candidate')['meta']['versao']==5
 s=montar.montar(new,audit)
 assert s.count('"versao":5')==1
 return s.replace('"versao":5','"versao":6').replace('conciliação de 17/12. Somente','carga física de 17/12. Somente').replace('Carga de 17/12 com desconto das cópias confirmadas do Paraná nas consultas do notebook.', 'Carga física de 17/12 com 6.859.404 conclusões até 16/12. A execução 502 identifica 973 cópias do Paraná, descontadas uma única vez. Os complementos de cadastro, nascimento, modalidade e as consultas de 2025 refletem as respectivas datas de coleta.')
def check_state(step):
 v=current()
 assert v['produtos']==prev['produtos'] and v['leitor']==(report(418)[1] if step=='live' else 536)
 remaining=allids+([418] if step!='test' else [])
 keys=[str(keymap[i]) for i in remaining]
 diff=[k for k,h in prev['fontes'].items() if k not in keys and v['fontes'].get(k)!=h]
 assert not diff,diff
 for i in remaining:
  t=new(i); x=v['fontes'][t['cell']]
  assert x['v']==t['version']==old(i)['v']+1 and x['run']==int(t['id']) and digest17(x['s'].strip())==t['hash'] and (x['ok'] or (i==418 and step=='launch')),i
 assert v['recibo'] and not v['executando']
 print('Versões e produtos conferidos',step,flush=True)
def qa17(doc):
 verif=validar17
 for m in (verif.qa,verif.rows,verif.p,verif.gerar_check):
  m.__globals__.update(run=new,ref=report)
 verif.qa(doc)
 assert doc['meta']['bi_fonte_versionada']['relacao']==fact and doc['meta']['versao']==6
 def valores(d):
  return {(x['serie'],x['categoria']):[x['atual'].get(k) for k in ['valor','contagem','numerador','denominador','unidade']] for x in d['comparacoes']}
 before=valores(load('candidate'));after=valores(doc)
 assert before==after,[k for k in before if before[k]!=after.get(k)][:4]
 assert len(before)==835
 print('835/835 valores iguais e 29 fontes. Fato',doc['meta']['bi_fonte_versionada']['relacao'],flush=True)
def simulate():
 compare(allids)
 check_state('test')
 args={**validar17.candidate.__globals__,'check':lambda:None,'assembly':montar17,'write':emit,'save':store17}
 types.FunctionType(validar17.candidate.__code__,args)()
 qa17(read17('candidate'))
def conf(final):
 env={**validar17.conferir_live.__globals__,'run':new,'ref':report,'load':read17,'save':store17,'qa':qa17}
 types.FunctionType(validar17.conferir_live.__code__,env)(final)
def launch17():
 qa17(read17('candidate'));check_state('test')
 apply17(418,montar17());conf(False)
def activate():
 check_state('launch');conf(False);lock17([418]);conf(True);check_state('live')
if __name__=='__main__':
 for cmd in sys.argv[1:]:{'test':simulate,'run':launch17,'activate':activate}[cmd]()
