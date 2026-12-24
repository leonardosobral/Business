from mov477 import *
import subprocess,shlex
def tempo_operacao(body,payload):
 infra=remote.__globals__['HELPERS'].replace('requesttimeout="90"','requesttimeout="480"').replace("'--max-time','95'","'--max-time','490'").replace('timeout=100','timeout=500')
 assert 'requesttimeout="480"' in infra
 src=infra+'\npayload=json.load(sys.stdin)\n'+body
 resp=subprocess.run(remote.__globals__['SSH']+['python3 -c '+shlex.quote(src)],input=json.dumps(payload),capture_output=True,text=True,timeout=540)
 if resp.returncode:raise RuntimeError(resp.stderr[-1100:])
 return json.loads(resp.stdout)
if __name__=='__main__':
 assert le('test')['n']==8613 and le('test')['events']==4 and le('teste_fila')=={'n':1}
 run.__globals__['remote']=tempo_operacao
 run.__globals__['cfop']=cfop.replace('start=getTickCount();',"""if(cfg.action=='apply'){
   cfquery(name='checks',datasource='runner_dba',timeout=45){writeOutput(preserveSingleQuotes(cfg.checks));}
   if(checks.n[1]!=1)throw(message='A assinatura da seleção foi alterada.');
 }
 start=getTickCount();""")
 import inspect
 temp=inspect.getsource(run).replace('def run(op):','def executar(op):').replace('dict(action=op,gate=gate','dict(action=op,checks=sigcheck,gate=gate')
 exec(temp,run.__globals__)
 for op in sys.argv[1:]:
  assert op in ['apply','check']
  run.__globals__['executar'](op)
