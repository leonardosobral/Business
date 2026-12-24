from common import *
import subprocess,base64
from deploy import code
names=['estudos/leitor/parcial.js','estudos/leitor/estudo.js','estudo/anual/idades.js','estudo/anual/carga.cfm','estudo/anual/index.cfm']
expected=['0f65dc3dbc968ace743055f8dea82317a0067d2973417008d297ce9be14aec65','265cc936f51a95a65b502d97cd7e0a0aa6b19423a8fd8945d8de58a2883e08ba','448922c145d10d03d3f932d7231b0fbb04ce16a34982e944d3d45e82146f5a94',digest((B/names[3]).read_bytes()),'1fa5e81b346388021396e7d69d508338026271f97986daaa7a931f6d55f7654f']
mode=sys.argv[1]
control=len(sys.argv)>2 and sys.argv[2]=='control'
if mode!='baseline':names=names[3:4] if control else names[:3]+names[4:]
assert mode in ('baseline','prepare','publish','verify','patch')
p=dict(mode=mode,stage='/var/backups/bqc-anual-20261216-r2-leitura-1',site='business',roots=dict(business='/var/www/business.roadrunners.run'))
if control:p['stage']=p['stage'].replace('leitura','base')
if mode=='baseline':
 assert not (W/'release-baseline.json').exists()
 p['files']={'business':names}
elif mode in ('prepare','patch'):
 for name in names:
  if name.endswith('.js'):subprocess.run(['node','--check',str(B/name)],check=True)
 p.update(files={'business':{n:base64.b64encode((B/n).read_bytes()).decode() for n in names}},before={'business':{n:read('release-baseline.json')['business'][n] for n in names}})
elif mode=='publish':
 p['hashes']={n:digest((B/n).read_bytes()) for n in names}
code=code.replace("reference=(root/'index.cfm').stat()", "assert m['candidate']==payload['hashes'];reference=(root/'index.cfm').stat()")
out=remote(code,p);print(out)
if mode=='baseline':assert out['business']==dict(zip(names,expected))
save(('release-base-' if control else 'release-')+mode+'.json',out)
