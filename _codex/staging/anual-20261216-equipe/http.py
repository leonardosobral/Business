from comum import *
body=r'''
import re
host=payload['host']
out=[]
def get(path,method='GET',team=False):
 url='https://'+host+path
 cmd=['curl','-sS','--max-time','20','--resolve',host+':443:127.0.0.1','-X',method,'-w','\n%{http_code} %{redirect_url}',url]
 p=subprocess.run(cmd,capture_output=True,timeout=24)
 if p.returncode:raise RuntimeError(p.stderr[:250])
 raw,meta=p.stdout.rsplit(b'\n',1)
 status,redirect=meta.decode().split(' ',1)
 text=raw.decode(errors='replace')
 info=[method,path,int(status),len(raw),redirect.split('?')[0]]
 out.append(info)
 if team:assert status=='404',info
 return int(status),text,info
if host=='business.roadrunners.run':
 for path in ['/estudos/?interesse=anual','/estudos/primeiro-acesso/','/estudos/previa-anual/','/estudos/lancamento/','/estudo/anual/carga.cfm','/estudos/leitor/dados.cfm?ano=2026','/estudos/lancamento/arquivo.cfm?doc=execucao-v7','/estudos/lancamento/checklist.cfm','/estudos/api.cfm','/estudos/primeiro-acesso/api.cfm']:
  code,t,row=get(path,'POST' if 'api.cfm' in path or 'checklist' in path else 'GET')
  if code==200:row.append({'annual':'janeiro de 2027' in t.lower(),'first':'Resgates ainda não disponíveis' in t and '50% de desconto' in t,'no_q3':'janeiro a setembro' not in t.lower()})
else:
 for path in ['/teams/','/teams/meu-team/','/teams/entrar/','/teams/convidar/','/api/profile/teams.cfm']:
  for method in ['GET','POST']:get(path,method,True)
 for path in ['/atleta/leonardo-sobral/','/configuracoes/perfil/','/']:
  code,t,row=get(path)
  row.append(not re.search(r'/teams/|profile[_-]teams|profile_team_|profileTeams|Road Runners Teams|Meu Team',t,re.I))
  assert row[-1],row
 for path in ['2026/','2026/dados.cfm','2026/public-preview.json','2026/pagina.html','2026/kit/','2026/kit/index.html','2026/kit/panorama-publico-jan-set-2026.pdf','2026/kit/release-imprensa-2026.txt','2026/kit/participacao-feminina-1080x1350.png','imprensa/','imprensa/principal/?ano=2026','imprensa/principal/dados.cfm?ano=2026','imprensa/maratonas/?ano=2026','web/?ano=2026','web/dados.cfm?ano=2026','web/?ano=2025','web/dados.cfm?ano=2025','imprensa/principal/?ano=2025','imprensa/principal/dados.cfm?ano=2025','imprensa/maratonas/?ano=2025']:
  code,t,row=get('/brasilquecorreprovas/'+path)
  if code!=200:continue
  if path=='2026/':row.append('Em preparação' in t and 'interesse=anual' in t and 'setembro' not in t.lower())
  if path=='imprensa/':row.append('ano=2026' not in t and 'ano=2025' in t)
  if path=='imprensa/maratonas/?ano=2025':
   data=json.loads(t.split('<script id="study-data"')[1].split('>',1)[1].split('</script>')[0]);row.append(list(data['years']))
  if 'dados.cfm?ano=2025' in path:row.append(len(json.loads(t).get('series',[])))
print(json.dumps(out))
'''
for site in sys.argv[1:]:
 host={'dev':'dev.roadrunners.run','portal':'roadrunners.run','business':'business.roadrunners.run'}[site]
 q=remote(body,{'host':host});write('http-'+site,q)
 print(site,len(q),'checks')
 for line in q:
  if 'teams' not in line[1]:print(*line)
