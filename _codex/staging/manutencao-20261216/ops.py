import sys,json,base64,hashlib
from pathlib import Path
W=Path(__file__).resolve().parent
B=W.parents[2]
Q=B/'_codex/sql/manutencao-2026'
sys.path.insert(0,str(W.parent/'anual-20261216-equipe'))
from comum import config,cf,remote,lib,digest
from deploy import code
files=['estudo/assets/maintenance.css','estudo/assets/maintenance.js','estudo/includes/StudyMaintenance.cfc','estudo/includes/StudyNotebook.cfc','estudo/api.cfm','estudo/assets/notebook.js','estudo/index.cfm','estudos/lancamento/index.cfm','estudos/includes/StudyAccess.cfc']
def release(mode):
 payload=dict(mode=mode,stage='/var/backups/bqc-manutencao-20261216-v1',roots={'business':'/var/www/business.roadrunners.run'},site='business')
 current={n:digest((B/n).read_bytes()) if (B/n).is_file() else None for n in files}
 if mode=='baseline':
  assert not (W/'baseline.json').exists()
  payload.update(files={'business':files})
 if mode in ('prepare','patch'):
  payload.update(files={'business':{n:base64.b64encode((B/n).read_bytes()).decode() for n in files}},before=json.loads((W/'baseline.json').read_text()))
 if mode=='publish':
  payload['hashes']=current
 out=remote(code.replace("reference=(root/'index.cfm').stat()", "assert m['candidate']==payload['hashes'];reference=(root/'index.cfm').stat()"),payload)
 if mode=='baseline':
  print('drift:',[n for n in files if current[n]!=out['business'][n]])
  assert out['business']==current
 else:print(out)
 (W/(mode+'.json')).write_text(json.dumps(out,indent=2))
if __name__=='__main__':release(sys.argv[1])
