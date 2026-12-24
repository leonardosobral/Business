"""Browser smoke test with synthetic data and a disposable, session-scoped Playwright CLI."""
import json,os,signal,subprocess,threading,re,time
from datetime import datetime, timedelta
from pathlib import Path
from http.server import BaseHTTPRequestHandler, HTTPServer
from urllib.parse import urlsplit,parse_qs
root=Path(__file__).resolve().parents[3]
area=root/'administracao/fila-strava'
session='sq'+os.urandom(4).hex()
out=root/'output/playwright'/session
out.mkdir(parents=True)
url='/administracao/fila-strava/'
# The server sends 24 TSD, six GoRunners and 22 Foco athletes. The oldest is on page two.
fixture_time=datetime(2026,12,24,14,22,31)
rows=[]
for i in range(1,53):
    minutes=26-i if i<=24 else 120-(i-25) if i<=30 else 320-5*(i-31)
    rows.append(dict(user=10000+i,athlete=50000+i,name='João Treino' if i==1 else 'Atleta de Teste '+str(i),
                     go=i==1 or 25<=i<=30,tsd=i<=24,foco=i==1 or (i>=31 and i%3!=0),legacy=i>=31 and i%3==0,
                     wait=minutes*60,streams=i==25,oldest=(fixture_time-timedelta(minutes=minutes)).isoformat(' '),
                     pending=i%3+1))
runs=[
    dict(at='24/12 14:21:02',finished='24/12 14:21:48',age=43,status='success',http='200',duration=46588,
         window=543,daily=28299,processed='50 de 50',limited=False,timeLimited=False),
    dict(at='24/12 14:15:01',finished='24/12 14:15:52',age=399,status='success',http='200',duration=51000,
         window=591,daily=28350,processed='43 de 50',limited=False,timeLimited=True),
    dict(at='24/12 14:09:02',finished='24/12 14:09:30',age=781,status='success',http='200',duration=28000,
         window=-1,daily=-1,processed='29 de 50',limited=True,timeLimited=False),
    dict(at='24/12 14:03:02',finished='24/12 14:03:15',age=1156,status='success',http='200',duration=13000,
         window=25,daily=28400,processed='12 de 50',limited=True,timeLimited=False)
]
posts=[]
class Fixture(BaseHTTPRequestHandler):
    def log_message(self,*args): pass
    def reply(self,body,mime):
        self.send_response(200)
        self.send_header("Content-Type",mime+"; charset=utf-8")
        self.end_headers()
        self.wfile.write(body.encode())
    def do_GET(self):
        path=urlsplit(self.path).path
        if path==url:
            template=(area/'home.cfm').read_text().split('\n',1)[1]
            template=re.sub(r'<cfoutput>.*?</cfoutput>','fixture',template)
            self.reply('<!doctype html><html lang="pt-br"><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><link rel="icon" href="data:,"><link rel="stylesheet" href="/assets/css/mdb.min.css"><link rel="stylesheet" href="/assets/css/business-ui.css"><body data-mdb-theme="dark" style="background:#222;margin:0;padding:2.5%">'+template+'</body></html>','text/html')
        elif path==url+'dados.cfm':
            self.reply(json.dumps(dict(ok=True,rows=rows,runs=runs,days=2,next='24/12 14:26',updated='14:22:31',active=True)),'application/json')
        elif path in ['/assets/css/mdb.min.css','/assets/css/business-ui.css',url+'fila.css',url+'fila.js']:
            self.reply((root/path[1:]).read_text(),'text/css' if path.endswith('.css') else 'text/javascript')
        else:self.send_error(404)
    def do_POST(self):
        params=parse_qs(self.rfile.read(int(self.headers['Content-Length'])).decode())
        assert self.path==url+'dados.cfm' and params==dict(userId=['10001'],athleteId=['50001'],action=['retry'],csrf=['fixture'])
        posts.append(1)
        rows.pop(0)
        self.reply('{"ok":true,"outcome":"processado"}','application/json')

def run(*args):
    result=subprocess.run(['playwright-cli','-s='+session,*args],text=True,capture_output=True,cwd=out,timeout=45)
    if result.returncode or '### Error' in result.stdout:raise RuntimeError(result.stderr[-350:]+result.stdout[-500:])
    return result.stdout
def action(code):
    return run('run-code','async page => {'+code+'}')
def stop(*args): raise KeyboardInterrupt
signal.signal(signal.SIGTERM,stop)
with HTTPServer(('127.0.0.1',0),Fixture) as server:
    thread=threading.Thread(target=server.serve_forever,daemon=True)
    thread.start()
    print('session',session,'pid',os.getpid(),'port',server.server_port,'start',time.time(),flush=True)
    try:
        run('open','http://127.0.0.1:'+str(server.server_port)+url)
        run('resize','1390','900')
        run('snapshot')
        action("""await page.locator('#sq-athletes button').first().waitFor();
if(await page.locator('#sq-athletes tr').count()!==25)throw Error('pagination');
if(await page.locator('#sq-total').textContent()!=='52')throw Error('total');
if(await page.locator('#sq-athletes tr a').first().textContent()!=='João Treino')throw Error('server order');
if(await page.locator('#sq-athletes tr a').last().textContent()!=='Atleta de Teste 25')throw Error('GoRunners priority');
if(await page.locator('#sq-max').textContent()!=='5h 20min' || await page.locator('#sq-oldest').textContent()!=='Desde 24/12 às 09:02')throw Error('global maximum');
if(await page.evaluate(()=>document.documentElement.scrollWidth>innerWidth))throw Error('desktop overflow');""")
        run('screenshot','--filename=desktop.png')
        action("""await page.locator('#sq-next').click();
if(!(await page.locator('#sq-page').textContent()).includes('2 de 3'))throw Error('page 2');
await page.locator('#sq-challenge').selectOption('go');
const ranks=await page.locator('#sq-athletes tr td:first-child').allTextContents();
if(ranks.join(',')!=='1º,25º,26º,27º,28º,29º,30º')throw Error('filtered global positions');
if(await page.locator('#sq-max').textContent()!=='5h 20min')throw Error('maximum after filtering');
await page.locator('#sq-challenge').selectOption('tsd');
await page.locator('#sq-q').fill('joao');
if(await page.locator('#sq-athletes tr').count()!==1)throw Error('filter');
await page.locator('#sq-athletes button').click();
await page.locator('#sq-confirm button[value=cancel]').click();""")
        assert not posts
        run('snapshot')
        action("""await page.locator('#sq-athletes button').click();
await page.locator('#sq-confirm button[value=retry]').click();
await page.waitForFunction(()=>document.querySelector('#sq-total').textContent==='51');
await page.locator('#sq-reset').click();
await page.locator('#sq-runs-tab').click();
await page.locator('#sq-history tr').first().waitFor();
if(await page.locator('#sq-history tr td').nth(2).textContent()!=='50 de 50')throw Error('batch size');
if(await page.locator('#sq-history tr').nth(1).locator('td').nth(1).textContent()!=='Limite de tempo · 200')throw Error('time budget');
if(await page.locator('#sq-history tr').nth(2).locator('td').nth(1).textContent()!=='Pausa sem saldo confirmado · 200')throw Error('unknown quota');
if(await page.locator('#sq-history tr').nth(3).locator('td').nth(1).textContent()!=='Cota limitada · 200')throw Error('quota reserve');
await page.locator('#sq-queue-tab').click();
await page.evaluate(()=>scrollTo(0,0));""")
        assert len(posts)==1
        run('resize','390','844')
        run('snapshot')
        run('screenshot','--filename=mobile.png')
        action("""if(await page.evaluate(()=>document.documentElement.scrollWidth>innerWidth))throw Error('mobile overflow');
await page.locator('#sq-queue').scrollIntoViewIfNeeded();
await page.evaluate(()=>document.querySelector('#sq-queue').scrollIntoView());
await page.locator('#sq-q').fill('50002');
if(await page.locator('#sq-athletes tr').count()!==1)throw Error('id');""")
        run('screenshot','--filename=mobile-row.png')
        action("""await page.locator('#sq-q').fill('ausente');
await page.locator('#sq-empty').waitFor();
await page.route('**/dados.cfm',route=>route.fulfill({status:503,json:{ok:false}}));
await page.locator('#sq-refresh').click();
await page.locator('#sq-alert').waitFor();
await page.locator('#sq-reset').click();
if(await page.locator('#sq-athletes button:enabled').count())throw Error('stale retry');
await page.unroute('**/dados.cfm');
await page.route('**/dados.cfm',route=>route.fulfill({json:{ok:true,rows:[],runs:[],days:2,active:true,updated:'14:21:00'}}));
await page.locator('#sq-refresh').click();
await page.waitForFunction(()=>document.querySelector('#sq-total').textContent==='0');
if(await page.locator('#sq-max').textContent()!=='—' || await page.locator('#sq-oldest').textContent()!=='Fila vazia')throw Error('empty maximum');
if(!(await page.locator('#sq-empty').isVisible()))throw Error('empty backlog');""")
        print('PASS',out,flush=True)
    finally:
        try:run('close')
        finally:
            server.shutdown()
            thread.join(4)
            assert not thread.is_alive()
            print('Test server stopped',flush=True)
