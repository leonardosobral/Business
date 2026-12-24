from verificar import *
import subprocess,re,html,concurrent.futures
def verificar(arg):
 host,t=arg
 url='https://'+host+'/evento/'+t['tag']+'/'
 r=subprocess.run(['curl','-sSL','--max-time','18','-w','\n%{http_code}',url],capture_output=True)
 s=html.unescape(r.stdout.decode('utf-8','replace'))
 body=re.sub(r'\s+',' ',re.sub('<[^>]*>',' ',s))
 city={59878:'Brasília',46854:'Canguaretama',59220:'Paço do Lumiar',49634:'GOIANIA'}[t['id']]
 print(host,t['id'],s[-3:],city in body,'titulo:',re.sub(r'\s+',' ',(re.findall(r'<title>([^<]+)</title>',s,re.I)+[''])[0])[:96],'baterias:',[a for a in ('11.4KM SOLO','11,4','300M','900M','5KM','5km','Resultados parciais','Classificação individual','121','25 concluintes','94 concluintes') if a in body],flush=True)
with concurrent.futures.ThreadPoolExecutor(3) as ex:list(ex.map(verificar,[(h,e) for h in ['openresults.run','roadrunners.run'] for e in get('situacao')['eventos']]))
