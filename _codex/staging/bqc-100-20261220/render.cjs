const fs=require("node:fs"),path=require("node:path"),assert=require("node:assert/strict"),proc=require("node:child_process");
const {chromium}=require(path.resolve(path.dirname(process.execPath),"../lib/node_modules/@playwright/cli/node_modules/playwright"));
if(!process.argv[2])throw Error("Informe a pasta temporária usada em build.py")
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
const pg=await browser.newPage({viewport:{width:816,height:1056}});
pg.setDefaultTimeout(6000);pg.on('pageerror',e=>errors.push(e.message));pg.on('console',msg=>{if(msg.type()==='error')errors.push(msg.text().slice(0,110))});
async function openFile(file){await pg.goto(local(file));await pg.evaluate(()=>document.fonts.ready)}
async function measure(label){let report=await pg.evaluate(()=>{
const rr=el=>el.getBoundingClientRect()
return Array.from(document.querySelectorAll('section.tela'),s=>{
 let a=s.querySelector('article'),f=s.querySelector('footer'),bounds=rr(s)
 let horizontal=Array.from(s.querySelectorAll('article *, .to-collection, .to-collection *, footer, footer *')).filter(el=>el instanceof HTMLElement&&el.clientWidth&&el.scrollWidth>el.clientWidth+5).map(el=>el.tagName+'.'+el.className+'+'+(el.scrollWidth-el.clientWidth))
 let photo=s.querySelector('.crop')
 let dy=photo?Math.round((rr(photo).bottom-rr(a.firstElementChild).top)/bounds.height*100):null
 return [s.id,Math.round(bounds.height),Math.round(rr(f).bottom-bounds.bottom),horizontal.join(','),dy]
})});const overflow=report.filter(r=>r[2]>2||r[3]);fs.writeFileSync(t+'/'+label+'.json',JSON.stringify(report));console.log(label,'overflow',overflow.slice(0,22),'max',Math.max(...report.map(r=>r[1])));if(overflow.length)errors.push(label+' '+JSON.stringify(overflow));}
if(!process.argv.includes('screen')){
await pg.emulateMedia({media:'print'});await openFile('print.html');sample();await measure('print');
await pg.pdf({path:t+'/livro.pdf',printBackground:true,preferCSSPageSize:true,outline:true,tagged:true,timeout:90000});console.log('PDF MB',fs.statSync(t+'/livro.pdf').size/1e6)
}
if(!process.argv.includes('print')){
await pg.emulateMedia({media:'screen'});await pg.setViewportSize({width:1440,height:900});await openFile('index.html');assert.equal(await pg.locator('.tela').count(),101);
await pg.locator('#rr-next').click();assert(pg.url().endsWith('#p2'));await pg.locator('#p2 a[href="#p85"]').first().click();await pg.locator('#p85 a[href="#p100"]').click();assert(pg.url().endsWith('#p100'));
await pg.locator('#p100 footer a[href="#p101"]').click();assert.equal(await pg.locator('#rr-pages span').textContent(),'101 / 101');
await pg.locator('#p101 .return').click();assert(pg.url().endsWith('#p100'));
await pg.keyboard.press('Home');
await pg.locator('#rr-mode input').check();
for(const [w,h] of [[1440,900],[1280,720],[1024,768],[820,1100],[390,844],[320,700]]){
 await pg.setViewportSize({width:w,height:h});await pg.evaluate(()=>document.fonts.ready);await measure('web'+w)
 assert(await pg.evaluate(()=>document.body.scrollWidth<=innerWidth+2))
}
await pg.locator('#rr-open').click();await pg.locator('#rr-index input').uncheck();await pg.locator('#rr-open').click();await pg.locator('#rr-index nav a[href="#p13"]').last().click();await pg.locator('#p13 footer a[href="#p86"]').click();await pg.locator('#p86 .backs a[href="#p13"]').click();assert(pg.url().endsWith('#p13'))
for(const [w,h] of [[1440,900],[390,844],[320,700]]){
 await pg.setViewportSize({width:w,height:h});
 for(const i of [...(w===320?[]:[1,7,13,19,28,48,85,95,18,25,37,39,53,70,84]),2,32,46,56,78,100,101]){
  await pg.evaluate(x=>location.hash='#p'+x,i);await pg.locator('#p'+i).waitFor({state:'visible'});await pg.screenshot({path:t+'/web'+w+'-'+i+'.jpg',quality:80,fullPage:true})
  if([2,32,46,56,78].includes(i)){
    await pg.locator('#p'+i+' a[href="#p101"]').click();assert(pg.url().endsWith('#p101'));
    assert.equal(await pg.locator('#p101 .specials a').count(),4);
    assert.equal(await pg.locator('#rr-next').getAttribute('aria-disabled'),'true');
    await pg.locator('#p101 .return').click();assert(pg.url().endsWith('#p'+i))
  }
 }
 await pg.locator('#rr-open').click();await pg.locator('#rr-index nav a[href="#p101"]').last().click();assert(pg.url().endsWith('#p101'));
}
await pg.setViewportSize({width:1280,height:850});
await pg.locator('#rr-mode input').check();await pg.waitForTimeout(80);await pg.locator('#p60').evaluate(e=>e.scrollIntoView());await pg.waitForTimeout(150);assert(pg.url().endsWith('#p60'));await pg.locator('#rr-mode input').uncheck();assert.equal(await pg.locator('.tela:visible').count(),1);
if(process.argv.includes('offline')){
 await pg.goto(require('url').pathToFileURL(path.resolve('output/pdf/Brasil-que-Corre-Provas-2026-Completo.html')).href+'#p101');
 assert.equal(await pg.locator('#rr-pages span').textContent(),'101 / 101');
 const [dl]=await Promise.all([pg.waitForEvent('download'),pg.locator('#rr-dl').click()]);
 await dl.saveAs(t+'/download.pdf');assert(fs.readFileSync(t+'/download.pdf').equals(fs.readFileSync(t+'/livro.pdf')));
 console.log('Download offline da edição de 101 páginas confere.')
}
}
await pg.close();

 assert.deepEqual(errors,[]);
}finally{await stop()}})().catch(e=>{console.error(e);process.exitCode=1})
