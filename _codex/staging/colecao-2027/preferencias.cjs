const fs=require("node:fs"),path=require("node:path"),assert=require("node:assert/strict"),proc=require("node:child_process");
const {chromium}=require(path.resolve(path.dirname(process.execPath),"../lib/node_modules/@playwright/cli/node_modules/playwright"));
if(!process.argv[2])throw Error("Indique a pasta de montagem");
const root=process.cwd(),t=path.resolve(process.argv[2]),site="https://business.roadrunners.run";
const stamp=path.basename(t)+'-'+process.pid;
let server,browser,cleaning,pid;const errors=[],desc=new Map();
function sample(){
 const ps=proc.execFileSync('ps',['-axo','pid=,ppid=,lstart='],{encoding:'utf8'}).trim().split('\n').map(l=>l.trim().split(/\s+/));
 const owned=new Set([String(pid)]);for(let k=0;k<6;k++)for(const [id,parent,...start] of ps)if(owned.has(parent)||id===String(pid)){owned.add(id);desc.set(id,start.join(' '))}
 return ps;
}
async function stop(){
 if(!cleaning)cleaning=(async()=>{try{if(pid)sample();await browser?.close()}finally{await server?.close()}
 if(pid){await new Promise(r=>setTimeout(r,400));let left=sample().filter(([i,,...a])=>desc.get(i)===a.join(' '));if(left.length){await new Promise(r=>setTimeout(r,1200));left=sample().filter(([i,,...a])=>desc.get(i)===a.join(' '))}
 console.log('Encerramento',stamp,pid,'rastreados',desc.size,'restantes',left);assert(!left.length)}})();
 return cleaning
}
for(const sig of ['SIGINT','SIGTERM','SIGHUP'])process.once(sig,()=>stop().finally(()=>process.exit(1)));
(async()=>{try{
 server=await chromium.launchServer({executablePath:'/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',headless:true,port:0,host:'127.0.0.1',args:['--disable-background-networking']});
 pid=server.process().pid;console.log(stamp,pid,new URL(server.wsEndpoint()).port,new Date().toISOString());sample()
 browser=await chromium.connect(server.wsEndpoint());
 // Sem login ou chamadas reais. A biblioteca recebe um dashboard simulado do StudyAccess.
const account=fs.readFileSync('estudos/index.cfm','utf8');
const extract=(left,right)=>account.split(left)[1].split(right)[0];
const auth='<!doctype html>'+extract('<!doctype html>','<cfif NOT studyActor>').replace('<cfif avisosEspeciais>','').replace('</cfif>','')+
 '<input id="csrf" type="hidden" value="simulado">'+extract('SESSION.businessStudyCsrf)#</cfoutput>">','</cfif>')+account.slice(account.indexOf('  <aside class="card partner"')).replace(/<\/?cfif[^>]*>/g,'');
const pg=await browser.newPage({viewport:{width:390,height:844}}),calls=[];
pg.setDefaultTimeout(6000);
pg.on('pageerror',e=>errors.push(e.message));
await pg.route('**/*',async r=>{
 const u=new URL(r.request().url());if(u.origin!==site)return r.abort();
 if(u.pathname==='/estudos/')return r.fulfill({body:auth,contentType:'text/html; charset=utf-8'});
 if(u.pathname==='/estudos/api.cfm'){
  const form=new URLSearchParams(r.request().postData()),action=form.get('action');
  assert.equal(form.get('csrf'),'simulado');
  if(action==='interest')calls.push([form.get('kind'),form.get('enabled')]);
  else assert.equal(action,'dashboard');
  return r.fulfill({json:{ok:true,data:{user:{name:'Exemplo',email:'teste@example.org'},interests:[{kind:'ANUAL',status:'ACTIVE'}],products:[{codigo:'previa-2026-q3',status:'ACTIVE',can_read:true}],benefits:[{status:'ELIGIBLE',produto_codigo:'anual-2026',percentual:50}]}}})
 }
 const src=u.pathname.slice(1);if(fs.existsSync(src)&&/\.(css|js|png|jpg|woff2)$/.test(src))return r.fulfill({path:path.resolve(src)});return r.abort()
});
await pg.goto(site+'/estudos/?interesse=editorial');
await pg.locator('#especiais').waitFor();
assert(!await pg.locator('#editorial-interest input').isChecked());assert(await pg.locator('#interest input').isChecked());
for(const w of [390,320,1440]){
 await pg.setViewportSize({width:w,height:850});await pg.evaluate(()=>document.fonts.ready);
 assert(await pg.evaluate(()=>document.body.scrollWidth<=innerWidth+1));
}
await pg.locator('#editorial-interest input').check();await pg.locator('#editorial-interest button').click();await pg.waitForFunction(()=>document.querySelector('#status').textContent.includes('especiais'));
await pg.locator('#editorial-interest input').uncheck();await pg.locator('#editorial-interest button').click();await pg.waitForFunction(()=>document.querySelector('#status').textContent.includes('atualizada'));
await pg.locator('#annual-link').click();assert(await pg.locator('#interest input').isChecked());assert((await pg.locator('#benefits').innerText()).includes('50%'));
await pg.locator('#interest input').uncheck();await pg.locator('#interest button').click();await pg.waitForFunction(()=>!document.querySelector('#interest button').disabled);
assert.deepEqual(calls,[['EDITORIAL','true'],['EDITORIAL','false'],['ANUAL','false']]);
await pg.locator('#archive-link').click();assert(await pg.locator('#read-link').isVisible());assert(!await pg.locator('#admin-link').isVisible());
console.log('Preferências independentes, benefício anual e arquivo OK. Falhas:',errors);
await pg.close()
 assert.equal(errors.length,0);
}finally{await stop()}})().catch(e=>{console.error(e);process.exitCode=1})
