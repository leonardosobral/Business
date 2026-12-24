from contexto import *
from baseline import code
import base64
files=['estudo/includes/StudyMaintenance.cfc','estudo/assets/maintenance.js','estudo/index.cfm']
def etapa(mode):
 p=dict(mode=mode,stage='/var/backups/bqc-geo-20261217-cobertura-1',site='business',roots=dict(business='/var/www/business.roadrunners.run'))
 if mode=='baseline':
  p.update(files={'business':files})
  for n in files:
   dest=P/(Path(n).name+'.antes')
   if not dest.exists():dest.write_bytes((root/n).read_bytes())
   assert dest.read_bytes()==(root/n).read_bytes()
 elif mode=='prepare':
  p.update(before=read('deploy-baseline'),files={'business':{n:base64.b64encode((root/n).read_bytes()).decode() for n in files}})
 elif mode=='publish':
  assert read('deploy-prepare')['compiled']==['business']
  p['hashes']={n:hashlib.sha256((root/n).read_bytes()).hexdigest() for n in files}
 else:assert mode=='verify'
 out=remote(code.replace("reference=(root/'index.cfm').stat()", "assert m['candidate']==payload['hashes'];reference=(root/'index.cfm').stat()"),p)
 print(out,flush=True)
 if mode=='baseline':
  for n in files:assert hashlib.sha256((root/n).read_bytes()).hexdigest()==out['business'][n],n
 save('deploy-'+mode,out)
if __name__=='__main__':
 for a in sys.argv[1:]:etapa(a)
