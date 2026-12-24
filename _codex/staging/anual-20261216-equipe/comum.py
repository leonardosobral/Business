import runpy,os,json,hashlib,base64,subprocess,sys,shutil
from pathlib import Path
W=Path(__file__).resolve().parent
B=W.parents[2]
RR=B.parent/'RoadRunners'
lib=runpy.run_path(str(RR/'_codex/scripts/deploy_estudo_q3.py'))
remote=lib['remote']
query=runpy.run_path(str(B/'_codex/staging/refresh-completo-20261109/inspect.py'))['query']
def cf(cmd):
 return remote("print(json.dumps(bridge(ROOT,payload['cf'])))",{'cf':cmd})
def config(data):
 return 'cfg=deserializeJSON(toString(binaryDecode("'+base64.b64encode(json.dumps(data,ensure_ascii=False).encode()).decode()+'","base64"),"UTF-8"));'
def write(name,v):
 (W/(name+'.json')).write_text(json.dumps(v,ensure_ascii=False,indent=2))
def read(name):
 return json.loads((W/(name+'.json')).read_text())
def digest(data):
 return hashlib.sha256(data).hexdigest()
rrfiles=['brasilquecorreprovas/'+n for n in ['2026/index.cfm','2026/.htaccess','2026/dados.cfm','2026/anual.html','2026/kit/.htaccess','web/dados.cfm','imprensa/index.cfm','imprensa/_guard.cfm','imprensa/principal/index.cfm','imprensa/maratonas/index.cfm']]+['services/StudyPressAccess.cfc']
bfiles=['estudos/'+n for n in ['includes/StudyAccess.cfc','includes/FirstAccess.cfc','primeiro-acesso/index.cfm','primeiro-acesso/primeiro-acesso.js','previa-anual/index.cfm','biblioteca.css','biblioteca.js','index.cfm','api.cfm','lancamento/checklist.js','lancamento/checklist.cfm','lancamento/lancamento.css','lancamento/index.cfm']]+['services/accountDelegation/RequestBoundary.cfc','estudo/assets/notebook.js','estudo/home.cfm','estudo/index.cfm','estudo/anual/carga.cfm','estudo/anual/index.cfm']
roots={'business':'/var/www/business.roadrunners.run','portal':'/var/www/roadrunners.com.br','dev':'/var/www/dev.roadrunners.run'}
sites={'business':bfiles,'portal':rrfiles,'dev':rrfiles}
def collect():
 code="""out={}
for site,names in payload['sites'].items():
 root=Path(payload['roots'][site]);check_paths(root,names)
 out[site]={n:base64.b64encode((root/n).read_bytes()).decode() if (root/n).is_file() else None for n in names}
print(json.dumps(out))"""
 obj=remote(code,{'sites':sites,'roots':roots})
 for site,names in obj.items():
  root=B if site=='business' else RR
  for n,x in names.items():
   p=root/n; q=W/'before'/site/n
   if x is not None:
    q.parent.mkdir(exist_ok=True,parents=True);q.write_bytes(base64.b64decode(x));obj[site][n]=digest(q.read_bytes())
   l=digest(p.read_bytes()) if p.is_file() else None
   orig=subprocess.run(['git','show','HEAD:'+n],cwd=root,capture_output=True)
   if not x or l!=obj[site][n]:print(site,n,'ausente' if not x else ('modificado na tarefa' if digest(orig.stdout)==obj[site][n] else 'divergente'))
 write('baseline',obj)
if __name__=='__main__':
 assert not (W/'baseline.json').exists()
 collect()
