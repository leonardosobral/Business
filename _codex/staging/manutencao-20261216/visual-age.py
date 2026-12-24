import subprocess as sp, pathlib, re, time, signal, os, secrets, json
dest=pathlib.Path(__file__).resolve().parent/'output/playwright'
dest.mkdir(exist_ok=True,parents=True)
session='idadebqc1216'+secrets.token_hex(4)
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

import mimetypes
B=pathlib.Path(__file__).resolve().parents[3]
R=B/'estudos/leitor'
html=(R/'pagina.html').read_text().replace('<body data-endpoint="dados.cfm">','<body data-endpoint="/estudo/anual/dados.cfm" data-annual-draft="true"><aside class="annual-draft-banner"><strong>ANUAL 2026 · RASCUNHO INTERNO</strong><span>Idades com corte próprio indicado no capítulo. Os demais recortes ainda usam a base histórica até setembro.</span><a href="/estudo/anual/carga.cfm">Conferir carga anual →</a></aside>').replace('<script defer src="estudo.js"></script>', '<script defer src="/estudo/anual/idades.js"></script><script defer src="estudo.js"></script>').replace('<option value="2025">Edição 2025 · prévia</option>', '')
assets={'/estudo/anual/dados.cfm':((dest/'annual-379.json').read_bytes(),'application/json; charset=utf-8'),'/estudo/anual/idades.js':((B/'estudo/anual/idades.js').read_bytes(),'text/javascript')}
for file in list(R.glob('*.js'))+[R/'estudo.css']+list((R/'assets').glob('*')):
 if file.is_file() and file.suffix in ['.js','.css','.png','.woff2','.svg','.jpg']:
  assets['/'+str(file.relative_to(R))]=(file.read_bytes(),mimetypes.guess_type(file.name)[0])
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
 cli('open','http://127.0.0.1:'+str(server.server_port)+'/?ano=2026#idades')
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

 def chapter(anchor,name):
  cli("eval","()=>document.getElementById('"+anchor+"').scrollIntoView({block:'start',behavior:'instant'})")
  result=cli("eval","""()=>({w:innerWidth,overflow:document.documentElement.scrollWidth-innerWidth,chart:document.querySelectorAll('#idades canvas,#idades-2 canvas').length,txt:document.querySelector('#idades .editorial-aside').innerText,source:document.querySelector('#idades .card-source').innerText,sec:document.querySelector('#idades-2 .chapter-heading').innerText.slice(0,175)})""").split("### Ran")[0]
  print(name,result,flush=True)
  cli('screenshot','--filename='+name+'.png')
  assert '"chart": 3' in result and '"overflow": 0' in result and '16/12/2026' in result
  return result
 cli('resize','1340','920')
 assert '820.878' in chapter('idades','age-desktop')
 chapter('idades-2','age-sources')
 cli("eval","()=>document.querySelector('#idades [data-value=F]').click()")
 cli('resize','390','844')
 assert '3.188.377' in chapter('idades','age-mobile')
 cli('eval',"()=>document.querySelector('#idades [data-value=M]').click()")
 assert '2.642.192' in chapter('idades-2','age-mobile-sources')
 cli('eval',"()=>document.querySelector('#idades [data-export]').click()")
 owned.update(proc())
 print('Age CSV',[(f.name,len(f.read_text().splitlines())) for f in dest.rglob('brasil-que-corre-*.csv')])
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
 (dest/'processes-ages.json').write_text(json.dumps(dict(session=session,owned=owned,live=live,remaining=after)))
 assert not after and not live
