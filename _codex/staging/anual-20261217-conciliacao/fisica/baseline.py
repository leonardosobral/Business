from base import *
from deploy import code
from pathlib import Path
import base64
root=A.parents[2]
files=['estudo/includes/StudyStorage.cfc','estudo/bases/bases.css','estudo/bases/roteiro.cfm','estudo/bases/index.cfm','estudo/anual/carga.cfm','estudo/home.cfm']
def launchRelease(mode):
 assert mode in ['baseline','prepare','publish','verify']
 p=dict(mode=mode,stage='/var/backups/bqc-bases-20261217-fisica-1',site='business',roots=dict(business='/var/www/business.roadrunners.run'))
 if mode=='baseline':
  p.update(files={'business':files})
  for n in files[-2:]:
   dest=D/(Path(n).name+'.antes')
   if not dest.exists():dest.write_bytes((root/n).read_bytes())
   assert dest.read_bytes()==(root/n).read_bytes()
 elif mode=='prepare':
  p.update(before=read17('deploy-baseline'),files={'business':{n:base64.b64encode((root/n).read_bytes()).decode() for n in files}})
 elif mode=='publish':
  assert read17('deploy-prepare')['compiled']==['business']
  p['hashes']={n:hashlib.sha256((root/n).read_bytes()).hexdigest() for n in files}
 out=remote(code.replace("reference=(root/'index.cfm').stat()", "assert m['candidate']==payload['hashes'];reference=(root/'index.cfm').stat()"),p)
 print(out,flush=True)
 if mode=='baseline':
  assert all(out['business'][n]==None for n in files[:4])
  for n in files[-2:]:assert hashlib.sha256((root/n).read_bytes()).hexdigest()==out['business'][n],n
 store17('deploy-'+mode,out)
if __name__=='__main__':
 for s in sys.argv[1:]:launchRelease(s)
