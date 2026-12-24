const fs=require("node:fs"),path=require("node:path"),assert=require("node:assert/strict"),proc=require("node:child_process");
const {chromium}=require(path.resolve(path.dirname(process.execPath),"../lib/node_modules/@playwright/cli/node_modules/playwright"));
if(!process.argv[2])throw Error("Informe a pasta de montagem");
const t=path.resolve(process.argv[2]);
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
 
const local=(f)=>require('url').pathToFileURL(t+'/'+f).href;
const pg=await browser.newPage({viewport:{width:816,height:1056},acceptDownloads:true});
pg.setDefaultTimeout(8000);
pg.on('pageerror',e=>errors.push(e.message));pg.on('console',msg=>{if(msg.type()==='error')errors.push(msg.text().slice(0,90))});
async function navigate(file){await pg.goto(local(file));await pg.evaluate(()=>document.fonts.ready)}
async function measure(label){let report=await pg.evaluate(()=>{
const rr=el=>el.getBoundingClientRect();
return Array.from(document.querySelectorAll('section.tela'),s=>{
 let a=s.querySelector('article'),f=s.querySelector('footer'),b=rr(s)
 let horizontal=Array.from(s.querySelectorAll('article *,footer *,a.hook')).filter(el=>el instanceof HTMLElement&&el.clientWidth&&el.scrollWidth>el.clientWidth+3).map(el=>el.tagName+'.'+el.className+'+'+(el.scrollWidth-el.clientWidth))
 return [s.id,Math.round(b.height),Math.round(rr(f).bottom-b.bottom),horizontal.join(',')]
})});let over=report.filter(r=>r[2]>1||r[3]);console.log(label,'overflow',JSON.stringify(over),'height',report.map(r=>r[1]).join(' '));if(over.length)errors.push(label+JSON.stringify(over));}
if(!process.argv.includes('offline')){
 await pg.emulateMedia({media:'print'});await navigate('print.html');sample();await measure('print');
 await pg.pdf({path:t+'/resumo.pdf',printBackground:true,preferCSSPageSize:true,outline:true,tagged:true,timeout:90000});console.log('PDF MB',fs.statSync(t+'/resumo.pdf').size/1e6)
 await pg.emulateMedia({media:'screen'});await pg.setViewportSize({width:1440,height:900});await navigate('index.html');assert.equal(await pg.locator('.tela').count(),9);
 assert.equal(await pg.locator('#p8 .amostras img').count(),4);
 assert(await pg.evaluate(()=>Array.from(document.querySelectorAll('.amostras img')).every(img=>img.complete&&img.naturalHeight===300&&img.naturalWidth<=233)));
 assert.equal(await pg.locator('#rr-dl').getAttribute('href'),'pdf.cfm?ano=2026');
 await pg.locator('.start').click();assert(pg.url().endsWith('#p2'));
 await pg.locator('#rr-mode input').check();
 for(const [w,h] of [[1440,900],[1280,720],[1024,768],[820,1100],[390,844],[320,700]]){
  await pg.setViewportSize({width:w,height:h});await pg.evaluate(()=>document.fonts.ready);await measure('web'+w)
  assert(await pg.evaluate(()=>document.body.scrollWidth<=innerWidth+2))
 }
 await pg.locator('#rr-open').click();await pg.locator('#rr-index input').uncheck();
 for(const [w,h] of [[1440,900],[390,844]]){
  await pg.setViewportSize({width:w,height:h});
  await pg.keyboard.press('Home');
  for(let i=1;i<=9;i++){
    await pg.locator('#p'+i).waitFor({state:'visible'});
    await pg.screenshot({path:t+'/web'+w+'-'+i+'.jpg',quality:84,fullPage:true})
    if(i>1&&i<8){
      await pg.locator('#p'+i+' .hook').click();assert(pg.url().endsWith('#p8'));
      await pg.locator('#p8 footer a:first-of-type').click();assert(pg.url().endsWith('#p'+i))
    }
    if(i===8)await pg.locator('#p8 footer a[href="#p9"]').click()
    else if(i!==9)await pg.locator('#rr-next').click()
  }
  assert.equal(await pg.locator('#p9 .livros a').count(),4);
  await pg.keyboard.press('ArrowLeft');
  await pg.locator('#p8 .amostras button').first().click();
  assert(await pg.locator('#amostra').isVisible());
  await pg.keyboard.press('ArrowRight');assert((await pg.locator('#amostra-nome').textContent()).includes('33'));
  await pg.locator('#amostra .antes').click();assert((await pg.locator('#amostra-nome').textContent()).includes('18'));
  await pg.keyboard.press('Escape');assert(!await pg.locator('#amostra').isVisible());assert(pg.url().endsWith('#p8'));
  await pg.locator('#rr-open').click();await pg.locator('#rr-index nav a[href="#p4"]').last().click();assert(pg.url().endsWith('#p4'));
 }
 await pg.setViewportSize({width:1280,height:850});await pg.locator('#rr-mode input').check();
 await pg.locator('#p6').evaluate(e=>e.scrollIntoView());await pg.waitForTimeout(150);assert(pg.url().endsWith('#p6'));await pg.locator('#rr-mode input').uncheck();assert.equal(await pg.locator('.tela:visible').count(),1);
}else{
 await pg.goto(require('url').pathToFileURL(path.resolve('output/pdf/Brasil-que-Corre-Provas-2026-Resumo-Gratuito.html')).href+'#p4');
 await pg.locator('#p4 .hook').click();assert(pg.url().endsWith('#p8'));
 const [dl]=await Promise.all([pg.waitForEvent('download'),pg.locator('#rr-dl').click()]);
 await dl.saveAs(t+'/download.pdf');assert(fs.readFileSync(t+'/download.pdf').equals(fs.readFileSync(t+'/resumo.pdf')));
 console.log('Download offline confere.');
const base='https://business.roadrunners.run',entry=base+'/estudo/anual/?ano=2026';
const html=fs.readFileSync('estudo/anual/index.cfm','utf8').replace(/^[\s\S]*?<!doctype/i,'<!doctype').replace(/<script[\s\S]*?<\/script>/gi,'');
await pg.route('**/*',async r=>{
 const u=new URL(r.request().url());if(u.href===entry)return r.fulfill({body:html,contentType:'text/html; charset=utf-8'});
 const src=u.pathname.slice(1);
 if(u.origin===base&&/\.(css|woff2|webp|png|svg)$/.test(src)&&fs.existsSync(src))return r.fulfill({path:path.resolve(src)});
 return r.abort()
})
await pg.goto(entry);
for(let [w,h] of [[1440,900],[390,844],[320,670]]){
 await pg.setViewportSize({width:w,height:h});await pg.evaluate(()=>document.fonts.ready);
 await pg.locator('.team summary').click();let a=await pg.locator('.team a').evaluateAll(as=>as.map(a=>{let {left,top,right,bottom}=a.getBoundingClientRect();return [left,top,right,bottom,document.elementFromPoint((right+left)/2,(top+bottom)/2)?.closest('a')===a]}));console.log('menu',w,a.slice(2,4));assert(a.slice(2,4).every(([l,t,r,b,ok])=>l>=0&&r<=w&&t>0&&b<=h&&ok));
 await pg.locator('.team summary').click();
}

}
await pg.close();console.log('Browser errors',errors)

 assert.equal(errors.length,0);
}finally{await stop()}})().catch(e=>{console.error(e);process.exitCode=1})
