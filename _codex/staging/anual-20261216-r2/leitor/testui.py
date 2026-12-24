from pathlib import Path
import os,re,time,secrets,signal,json,mimetypes,socket,subprocess as sp,http.server,threading,urllib.parse
D=Path(__file__).resolve().parent
B=D.parents[3]
W=D.parent
session='r2bqc'+secrets.token_hex(5)
dest=D/'output/playwright'/session
dest.mkdir(exist_ok=False,parents=True)
html=(B/'estudos/leitor/pagina.html').read_text()
runtime=(B/'estudo/anual/index.cfm').read_text()
for source,target in re.findall(r"^html=replace\(html,'([^']*)','([^']*)'\);",runtime,re.M):
 assert source.replace('##','#') in html
 html=html.replace(source.replace('##','#'),target.replace('##','#'),1)
for key in ('estudo.css','parcial.js','estudo.js'):
 html=html.replace('"'+key+'"','"'+key+'?v=anual-20261216-r2"')
for key in ('estudo.css','dados.js','graficos.js','parcial.js','estudo.js','navegacao.js','assets/'):
 html=html.replace('"'+key,'"/estudos/leitor/'+key)
assets={}
for path in [B/'estudo/anual/idades.js',*(B/'estudos/leitor').glob('*.js'),B/'estudos/leitor/estudo.css',*(B/'estudos/leitor/assets').iterdir()]:
 if path.suffix in {'.woff2','.png','.js','.css'}:
  assets['/'+str(path.relative_to(B))]=(path.read_bytes(),mimetypes.guess_type(path.name)[0])
payload=(D/'mixed.json' if os.getenv('BQC_MIXED') else D/'fixture.json' if os.getenv('BQC_FIXTURE') else W/'candidate.json').read_bytes()
assert json.loads(payload)['meta']['anual_r2']['corte']=='2026-12-16'
assets['/estudo/anual/dados.cfm']=payload,'application/json; charset=utf-8'
assets['/estudo/anual/']=html.encode(),'text/html; charset=utf-8'
token=secrets.token_hex(24)
cookie='r2local='+token
class Handler(http.server.BaseHTTPRequestHandler):
 def log_message(self,*a):pass
 def do_GET(self):
  path=urllib.parse.urlparse(self.path).path
  init=path=='/estudo/anual/' and urllib.parse.parse_qs(urllib.parse.urlparse(self.path).query).get('preview')==[token]
  if path not in assets or (not init and self.headers.get('Cookie')!=cookie):
   self.send_response(204);self.end_headers();return
  body,kind=assets[path];self.send_response(200)
  if init:self.send_header('Set-Cookie',cookie+'; HttpOnly; SameSite=Strict; Path=/')
  self.send_header('Cache-Control','no-store')
  self.send_header('Content-Type',kind);self.send_header('Content-Length',str(len(body)));self.end_headers();self.wfile.write(body)
def cli(*args):
 r=sp.run(['playwright-cli','-s='+session,*args],cwd=dest,capture_output=True,text=True,timeout=65)
 if r.returncode or '### Error' in r.stdout:raise RuntimeError((r.stdout+' '+r.stderr).replace(token,'{local}')[:350])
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
 for i in range(6):owned.update(p for p,(parent,_,_) in allp.items() if parent in owned)
 return {p:(allp[p][0],allp[p][1],allp[p][2].split(' --')[0][:120]) for p in owned}
def stop(*args):raise KeyboardInterrupt()
signal.signal(signal.SIGTERM,stop)
signal.signal(signal.SIGINT,stop)
owned={}
start=time.time()
assert not proc()
http.server.ThreadingHTTPServer.request_queue_size=64
server=http.server.ThreadingHTTPServer(('127.0.0.1',0),Handler)
thread=threading.Thread(target=server.serve_forever,daemon=True)
opened=False
try:
 thread.start()
 print('test server',os.getpid(),server.server_address,start,session,flush=True)
 opened=True
 cli('open','http://127.0.0.1:'+str(server.server_port)+'/estudo/anual/?ano=2026&preview='+token)
 owned.update(proc())
 print('pids',list(owned),flush=True)
 def snap():
  cli('snapshot','--filename=check.yml')
  return (dest/'check.yml').read_text()
 def find(label,kind='link'):
  text=snap()
  line=next((x for x in text.splitlines() if kind+' "'+label in x and 'ref=' in x),None)
  if not line:raise ValueError(label+' missing')
  return re.search(r'ref=(e\d+)',line)[1]
 def evaluate(expr):
  txt=cli('eval','()=>('+expr+')')
  return json.loads(txt.split('### Result')[1].split('### Ran')[0].strip())
 def screen(name,selector):
  cli('eval',"()=>document.querySelector("+json.dumps(selector)+").scrollIntoView({behavior:'instant',block:'start'})")
  cli('screenshot','--filename='+name+'.png')
 def check(width,height):
  cli('resize',str(width),str(height))
  cli('eval','()=>document.fonts.ready.then(()=>new Promise(resolve=>requestAnimationFrame(()=>requestAnimationFrame(()=>resolve(true)))))')
  result=evaluate("""{width:innerWidth,overflow:document.documentElement.scrollWidth-innerWidth,pages:document.querySelectorAll('#content > section').length,charts:document.querySelectorAll('canvas').length,rendered:document.querySelectorAll('canvas[data-chart-rendered]').length,fallback:document.querySelectorAll('.chart-fallback').length,badAnchors:[...document.querySelectorAll('.chapter-nav a')].filter(a=>!document.getElementById(a.hash.slice(1))).length,heading:document.querySelector('#source-description').textContent,paired:document.querySelector('.paired-highlight strong')?.innerText,rows:document.querySelectorAll('.monthly-table tbody tr').length}""")
  print(result,flush=True)
  if result['overflow']>0:
   print('overflow',evaluate("""[...document.querySelectorAll('body *')].filter(e=>!e.closest('nav,.table-scroll')&&e.getBoundingClientRect().right>innerWidth).map(e=>[e.closest('section')?.id,e.nodeName,e.className,e.getBoundingClientRect().right,e.innerText?.slice(0,40)]).slice(0,14)"""),flush=True)
  assert result['overflow']==0 and result['pages']>30 and result['charts']>30 and result['charts']==result['rendered'] and not result['fallback'] and result['badAnchors']==0
  assert result['paired']=='+1,28%' and result['rows']==(9 if os.getenv('BQC_FIXTURE') else 12) and '16/12/2026' in result['heading']
  return result
 snap()
 check(1366,980)
 screen('panorama','#panorama')
 if not os.getenv('BQC_FIXTURE'):
  screen('maratonas','#maratonas')
  screen('mensal','#calendario-2')
  screen('geracoes','#geracoes')
  info=evaluate(r"""{
    nyrr:document.body.innerText.includes('61.146'),
    date:document.body.innerText.includes('16/12/2026'),
    hasCoverage:document.querySelector('#panorama').textContent.includes('12.412 provas ativas com UF reconhecida'),
    cards:document.querySelectorAll('#maratonas-revisao .review-card').length,
    stale:document.body.innerText.match(/.{0,20}(?:Jan–Set|30\/09\/2026|26\/09\/2026|janeiro a setembro|undefined|NaN).{0,30}/gi)?.slice(0,5)||[],
    missing:document.body.innerText.match(/.{0,30}\?\?.{0,50}/g)?.slice(0,8)||[]
  }""")
  print('checks',info,flush=True)
  assert not info['stale'] and info['date'] and info['nyrr'] and info['hasCoverage'] and info['cards']==20
 cli('click',find('Calendário'))
 screen('pares','#comparativo-pareado')
 cli('click',re.search(r'ref=(e\d+)',next(line for line in snap().splitlines() if 'Comparar os pares por vínculo' in line and 'ref=' in line))[1])
 assert 'Mesmas distâncias' in snap()
 screen('tabela','#calendario details[open]')
 check(390,844)
 screen('celular','#comparativo-pareado')
 cli('click',find('Idades'))
 cli('click',find('Feminino','button'))
 assert 'COBERTURA POR IDADE' in snap()
 screen('idades','#idades')
 cli('click',find('Exportar dados','button'))
 csvs=[(x.name,len(x.read_text().splitlines())) for x in dest.rglob('*.csv')]
 print('export',csvs,flush=True)
 if not os.getenv('BQC_FIXTURE'):
  import csv
  assert len(csvs)==1
  with next(dest.rglob('*.csv')).open(encoding='utf-8-sig',newline='') as stream:
   rows=list(csv.reader(stream,delimiter=';'))
  assert all(len(row)==12 for row in rows)
  print('CSV',len(rows)-1,'rows',len(rows[0]),'columns',flush=True)
  assert any(row[0]=='maratonas_destaques' and row[1]=='New York' and row[2]=='61146' for row in rows)
  assert any(row[0]=='comparativo_pareadas_amostra' and row[2]=='982' for row in rows)
 print('console',[(x.name,len(re.findall(r'ERROR',x.read_text()))) for x in (dest/'.playwright-cli').glob('console*.log')],flush=True)
finally:
 signal.signal(signal.SIGINT,signal.SIG_IGN);signal.signal(signal.SIGTERM,signal.SIG_IGN)
 if thread.is_alive():server.shutdown();thread.join()
 server.server_close()
 owned.update(proc())
 if opened:
  try:print(cli('close').strip()[:130],flush=True)
  except Exception as e:print('close failure',str(e)[:150],flush=True)
 for i in range(18):
  after=proc()
  ids=sp.check_output(['ps','-axo','pid,lstart'],text=True)
  live=[pid for pid,(_,start,_) in owned.items() if any(row.split()[:1]==[str(pid)] and ' '.join(row.split()[1:])==start for row in ids.splitlines())]
  if not after and not live:break
  time.sleep(.3)
 print('still running',list(after),live,server.fileno(),thread.is_alive(),flush=True)
 (dest/'processes.json').write_text(json.dumps(dict(session=session,owned=owned,live=live,remaining=after,server_closed=server.fileno()==-1,thread_closed=not thread.is_alive())))
 assert server.fileno()==-1 and not thread.is_alive() and not after and not live
