from executar import *
import base64
from deploy import code
from painel17 import SOURCE,TARGET,BASE
def act(mode):
 assert mode in ('baseline','prepare','publish','verify')
 name='estudo/anual/carga.cfm'
 if mode!='verify':assert not (A/f'release-{mode}.json').exists()
 v=dict(mode=mode,stage='/var/backups/bqc-anual-20261217-conciliacao-1',site='business',roots=dict(business='/var/www/business.roadrunners.run'))
 assert load('painel-validado')['analise'] and '99000' not in TARGET.read_text()
 sha=digest17(TARGET.read_text())
 if mode=='baseline':
  assert digest17(SOURCE.read_text())==BASE
  v.update(files={'business':[name]})
 elif mode=='prepare':
  assert load('release-baseline')['business'][name]==BASE==digest17(SOURCE.read_text())
  save('anterior-carga',{'content':SOURCE.read_text()})
  v.update(files={'business':{name:base64.b64encode(TARGET.read_bytes()).decode()}},before=load('release-baseline'))
 elif mode=='publish':
  assert load('release-prepare')['compiled']==['business'] and digest17(SOURCE.read_text())==BASE
  assert (A/'conferido.json').exists()
  v.update(hashes={name:sha})
 out=remote(code.replace("reference=(root/'index.cfm').stat()", "assert m['candidate']==payload['hashes'];reference=(root/'index.cfm').stat()"),v)
 print(out,flush=True)
 if mode=='baseline':assert out['business']=={name:BASE}
 if mode=='publish':SOURCE.write_bytes(TARGET.read_bytes())
 if mode in ['publish','verify']:assert digest17(SOURCE.read_text())==sha
 save('release-'+mode,out)
if __name__=='__main__':
 for mode in sys.argv[1:]:act(mode)
