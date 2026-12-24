import subprocess as sp, pathlib, re, time, signal, os, secrets, json
dest=pathlib.Path(__file__).resolve().parent/'output/playwright'
dest.mkdir(exist_ok=True,parents=True)
session='rranual1216'+secrets.token_hex(4)
def cli(*args):
 r=sp.run(['playwright-cli','-s='+session,*args],cwd=dest,capture_output=True,text=True,timeout=65)
 if r.returncode or '### Error' in r.stdout:raise RuntimeError((r.stdout+' '+r.stderr)[:1000])
 return r.stdout
def proc():
 entries=sp.check_output(['ps','-axo','pid,ppid,lstart,command'],text=True).splitlines()
 allp={}
 for l in entries:
  f=l.split(None,7)
  if len(f)!=8 or not f[0].isdigit():continue
  pid,ppid=int(f[0]),int(f[1])
  allp[pid]=(ppid,' '.join(f[2:7]),f[7])
 owned={p for p,(_,_,s) in allp.items() if session in s and ('playwright' in s.lower() or 'chrome' in s.lower())}
 for i in range(4):owned.update(p for p,(parent,_,_) in allp.items() if parent in owned)
 return {p:(allp[p][0],allp[p][1],allp[p][2].split(' --')[0][:120]) for p in owned}
def stop(*args):raise KeyboardInterrupt()
signal.signal(signal.SIGTERM,stop)
signal.signal(signal.SIGINT,stop)
owned={}
try:
 print('session',session,flush=True)
 assert not proc()
 cli('open','https://roadrunners.run/brasilquecorreprovas/2026/')
 owned=proc()
 print('pids',list(owned),flush=True)
 cli('snapshot')
 targets=[('publica','https://roadrunners.run/brasilquecorreprovas/2026/'),('abraceo','https://business.roadrunners.run/estudos/primeiro-acesso/'),('biblioteca','https://business.roadrunners.run/estudos/?interesse=anual'),('imprensa','https://roadrunners.run/brasilquecorreprovas/imprensa/'),('principal','https://roadrunners.run/brasilquecorreprovas/imprensa/principal/?ano=2025&fonte=atual'),('maratonas','https://roadrunners.run/brasilquecorreprovas/imprensa/maratonas/?ano=2025')]
 for i,(label,url) in enumerate(targets):
  if i:cli('goto',url)
  cli('snapshot')
  for width,height in [(1360,920),(390,850)]:
   cli('resize',str(width),str(height))
   state=cli('eval',"""async () => {await document.fonts.ready;return {title:document.title,heading:document.querySelector('h1')?.innerText,overflow:document.documentElement.scrollWidth-innerWidth,graphs:document.querySelectorAll('canvas').length,retired:/janeiro a setembro de 2026|jan–set de 2026/i.test(document.body.innerText),failure:/a edição está indisponível|não foi possível carregar|unexpected error/i.test(document.body.innerText)}}""")
   print(label,width,state.split('### Ran')[0].strip()[:430],flush=True)
   if i<4:cli('screenshot','--filename='+label+'-'+str(width)+'.png')
   owned.update(proc())
finally:
 signal.signal(signal.SIGINT,signal.SIG_IGN);signal.signal(signal.SIGTERM,signal.SIG_IGN)
 owned.update(proc())
 print(cli('close').strip(),flush=True)
 for i in range(15):
  after=proc()
  ids=sp.check_output(['ps','-axo','pid,lstart'],text=True)
  live=[pid for pid,(_,start,_) in owned.items() if any(row.split()[:1]==[str(pid)] and ' '.join(row.split()[1:])==start for row in ids.splitlines())]
  if not after and not live:break
  time.sleep(.3)
 print('still running',list(after),live,flush=True)
 (dest/'processes.json').write_text(json.dumps(dict(session=session,owned=owned,live=live,remaining=after)))
 assert not after and not live
