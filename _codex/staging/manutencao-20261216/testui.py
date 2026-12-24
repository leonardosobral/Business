import subprocess as sp, pathlib, re, time, signal, os, secrets, json
dest=pathlib.Path(__file__).resolve().parent/'output/playwright'
dest.mkdir(exist_ok=True,parents=True)
session='mntbqc1216'+secrets.token_hex(4)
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
start=time.time()
import http.server,threading,urllib.parse
html=(dest/'test.html').read_text()
assets={}
for i,value in enumerate(re.findall(r'file://[^"]+',html)):
 ref=pathlib.Path(urllib.parse.unquote(urllib.parse.urlparse(value).path))
 assert ref.suffix in ('.css','.js')
 path='/test-'+str(i)+ref.suffix
 html=html.replace(value,path);assets[path]=(ref.read_bytes(),'text/css' if ref.suffix=='.css' else 'text/javascript')
assets['/']=(html.encode(),'text/html; charset=utf-8')
class Handler(http.server.BaseHTTPRequestHandler):
 def log_message(self,*a):pass
 def do_GET(self):
  path=urllib.parse.urlparse(self.path).path
  if path not in assets:self.send_response(204);self.end_headers();return
  body,kind=assets[path];self.send_response(200);self.send_header('Content-Type',kind);self.send_header('Content-Length',str(len(body)));self.end_headers();self.wfile.write(body)
http.server.ThreadingHTTPServer.request_queue_size=64
server=http.server.ThreadingHTTPServer(('127.0.0.1',0),Handler)
thread=threading.Thread(target=server.serve_forever,daemon=True);thread.start()
print('test server',os.getpid(),server.server_address,time.time())
try:
 print('session',session,flush=True)
 assert not proc()
 cli('open','http://127.0.0.1:'+str(server.server_port)+'/?caderno=6&secao=70')
 owned=proc()
 print('pids',list(owned),flush=True)
 def snap():
  cli('snapshot','--filename=check.yml')
  return (dest/'check.yml').read_text()
 def find(label,kind='button'):
  text=snap()
  line=next((x for x in text.splitlines() if kind+' "'+label in x and 'ref=' in x),None)
  if not line:raise ValueError(label+' missing '+text[:1700])
  return re.search(r'ref=(e\d+)',line)[1]
 def screen(name):
  cli('screenshot','--filename='+name+'.png')
  print(name,cli('eval',"""()=>({overflow:document.documentElement.scrollWidth-innerWidth,panelOverflow:document.querySelector('#study-maintenance').scrollWidth-document.querySelector('#study-maintenance').clientWidth,ready:document.querySelector('#study-maintenance h3').innerText})""").split('### Ran')[0],flush=True)
 cli('resize','1340','900')
 cli('eval',"()=>document.querySelector('#study-maintenance').scrollIntoView()")
 screen('desktop')
 cli('click',find('Prioridades e fontes','link'))
 assert '47.219' in snap()
 cli('click',find('Idade em faixas de 10 anos'))
 assert 'Regras relacionadas' in snap()
 cli('click',find('Bloqueios · 11'))
 cli('click',find('Detalhes de Localidade sem correspondência'))
 cli('fill',find('Buscar nos detalhes de Localidade','searchbox'),'brasilia')
 assert '1–25 de 210 linhas' in snap()
 cli('click',find('Exportar lista completa'))
 cli('resize','390','844')
 cli('click',find('Bloqueios · 11'))
 cli('eval',"()=>document.querySelector('#study-maintenance').scrollIntoView()")
 screen('mobile')
 cli('click',find('Ver SQL de Localidade sem correspondência'))
 assert 'Executar' in snap()
 owned.update(proc())
 print('Checks CSV',[(f.name,len(f.read_text().splitlines())) for f in dest.rglob('*.csv')])
 for log in (dest/'.playwright-cli').glob('console*.log'):
  if log.stat().st_mtime<start:continue
  for line in log.read_text().splitlines():
   if 'ERROR' in line:print(line.split(' @ ')[0][:110])
finally:
 signal.signal(signal.SIGINT,signal.SIG_IGN);signal.signal(signal.SIGTERM,signal.SIG_IGN)
 server.shutdown();server.server_close();thread.join();assert not thread.is_alive() and server.fileno()==-1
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
