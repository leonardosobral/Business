from comum import *
hold=['atleta/index.cfm','atleta/parts/configuracoes.cfm','configuracoes/perfil/index.cfm','includes/estrutura/header.cfm','includes/backend/backend_profile_settings.cfm','api/profile/teams.cfm','teams/includes/start.cfm']
def rrcheck(site,build=False):
 if site=='business':return
 c=W/'candidate'/site
 if build:
  for n in hold:
   (c/n).parent.mkdir(parents=True,exist_ok=True);shutil.copy2(RR/n,c/n)
 for args in [[],['--root',str(c)]]:
  subprocess.run(['node','_codex/scripts/check_rr_teams_release_hold.mjs',*args],cwd=RR,check=True)
def make(site):
 c=W/'candidate'/site
 root=B if site=='business' else RR
 names=sites[site];files={}
 if site!='business':
  names=sorted(names,key=lambda n:0 if n.endswith('anual.html') or n.endswith('_guard.cfm') else 1)
 for n in names:
  assert n not in hold and n.startswith(('estudo/','estudos/','services/accountDelegation/RequestBoundary.cfc','brasilquecorreprovas/','services/StudyPressAccess.cfc'))
  if n in ('brasilquecorreprovas/imprensa/maratonas/index.cfm','brasilquecorreprovas/imprensa/principal/index.cfm'):
   data=(c/n).read_bytes()
  elif n.endswith('RequestBoundary.cfc'):
   raw=(W/'before'/site/n).read_bytes()
   before=b"var studyReader=listFind('/estudos/leitor/,"
   assert raw.count(before)==1
   data=raw.replace(before,b"var studyReader=listFind('/estudos/previa-anual/,/estudos/previa-anual/index.cfm,/estudos/leitor/,")
  else:data=(root/n).read_bytes()
  (c/n).parent.mkdir(exist_ok=True,parents=True);(c/n).write_bytes(data)
  if n.endswith('.js'):subprocess.run(['node','--check',str(c/n)],check=True)
  files[n]=base64.b64encode(data).decode()
 rrcheck(site,True)
 return files
code=lib['REMOTE_RELEASE'].replace("roots={'business':Path('/var/www/business.roadrunners.run'),'portal':Path('/var/www/roadrunners.com.br')}","roots={key:Path(value) for key,value in payload['roots'].items()}").replace('/opt/ColdFusion/cfusion/bin/cfcompile.sh','/opt/coldfusion2025/cfusion/bin/cfcompile.sh').replace("'-cfruntimeuser','nobody'","'-cfruntimeuser','coldfusion'").replace("if not (stage/'migration.json').exists():raise RuntimeError('Migration first')","if not (stage/payload['site']/'compile.txt').exists():raise RuntimeError('Compile first')").replace("study-q3-","bqc-annual-")
if __name__=='__main__':
 mode=sys.argv[1]
 assert mode in ['prepare','publish','verify','patch','build']
 selected=sys.argv[2:] or list(sites)
 stage='/var/backups/bqc-anual-20261216-v1'
 payload=dict(mode=mode,stage=stage,roots={k:roots[k] for k in selected})
 if mode in ['prepare','patch','build']:
  payload.update(before=read('baseline'),files={k:make(k) for k in selected})
  if mode=='build':sys.exit(0)
 if mode=='publish':
  assert len(selected)==1
  site=selected[0];payload['site']=site;rrcheck(site)
  payload['hashes']={n:digest((W/'candidate'/site/n).read_bytes()) for n in sites[site]}
  code=code.replace("reference=(root/'index.cfm').stat()", "assert m['candidate']==payload['hashes'];reference=(root/'index.cfm').stat()")
 out=remote(code,payload);print(out);write('release-'+mode+'-'+'-'.join(selected),out)
