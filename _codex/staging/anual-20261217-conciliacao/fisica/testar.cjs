const fs=require('node:fs'),p=require('node:path'),assert=require('node:assert/strict'),{chromium}=require(p.join(process.env.PLAYWRIGHT_ROOT,'playwright'));
const src=p.resolve('../../../..'),base=p.join(src,'estudos/leitor'),out=__dirname,web='https://business.roadrunners.run',data=require(process.argv.includes('live')?'./tela-live.json':'./tela.json');
let server,browser,remotePid;
async function cleanup(){
 if(browser) await browser.close();
 if(server) await server.close();
 if(remotePid){let gone=false;try{process.kill(remotePid,0)}catch(e){gone=e.code==='ESRCH'}assert(gone,'verificar encerramento do navegador');console.log('Navegador encerrado',remotePid)}
}
for(const signal of ['SIGINT','SIGTERM'])process.once(signal,()=>cleanup().finally(()=>process.exit(1)));
(async()=>{ try{
 server=await chromium.launchServer({executablePath:'/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',headless:true,port:0,host:'127.0.0.1'});
 remotePid=server.process().pid;
 console.log('Sessão bases-1712-verificacao',process.pid,remotePid,new Date().toISOString(),new URL(server.wsEndpoint()).port);
 browser=await chromium.connect(server.wsEndpoint());
 const css=['assets/css/mdb.min.css','assets/css/business-ui.css','estudo/bases/bases.css'].map(n=>fs.readFileSync(p.join(src,n),'utf8')).join('\n');
 const html='<!DOCTYPE html><html lang="pt-br"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><style>'+css+'</style></head><body data-mdb-theme="dark" class="bg-dark-subtle">'+data.page+'</body></html>';
 const page=await browser.newPage({viewport:{width:1440,height:920},acceptDownloads:true});
 const errors=[];page.on('pageerror',e=>errors.push(e.message));
 await page.route('**/*',route=>{
   const url=new URL(route.request().url()),s=url.pathname;
   if(url.origin!==web)return route.abort();
   if(s==='/estudo/bases/')return route.fulfill({contentType:'text/html; charset=utf-8',body:html});
   if(s==='/estudo/bases/roteiro.cfm'){
    const key=url.searchParams.get('versao');
    return route.fulfill({contentType:'text/plain; charset=utf-8',headers:{'Content-Disposition':'attachment; filename="estudo-dba-'+key+'.txt"'},body:data.files[key]});
   }
   return route.abort();
 });
 await page.goto(web+'/estudo/bases/');
 page.setDefaultTimeout(4500);
 const cards=page.locator('details');assert.equal(await cards.count(),4);
 const output=p.join(out,'output/playwright');
 const measure=async()=>assert.deepEqual(await page.evaluate(()=>Array.from(document.querySelectorAll('html, .space-version, .space-version[open] .space-body, .space-action, .space-totals')).filter(el=>el.scrollWidth>el.clientWidth+1).map(el=>[el.className,el.scrollWidth,el.clientWidth])),[]);
 for(const width of [1440,1024,768,390,320]){
  await page.setViewportSize({width,height:920});await measure();await page.evaluate(()=>window.scrollTo(0,0));
  if(width===1440 || width===390)await page.screenshot({path:p.join(output,'tela-'+width+'.png')});
  for(const [i,v] of data.data.versions.entries()){
   const block=cards.nth(i),a=block.locator('.space-action a');
   await block.locator('summary').click();
   assert(await a.isVisible());await measure();
   assert.equal(await block.locator('.space-refs a').count(),v.cells.length);
   if(width===1440||width===390){
    const [d]=await Promise.all([page.waitForEvent('download'),a.click()]);
    assert.equal(d.suggestedFilename(),'estudo-dba-'+v.key+'.txt');
    const filename=p.join(output,d.suggestedFilename());
    await d.saveAs(filename);
    assert.equal(fs.readFileSync(filename,'utf8'),data.files[v.key]);
    if(i===2)await block.screenshot({path:p.join(output,'detalhe-'+width+'.png')});
   }
   await block.locator('summary').click();
  }
  console.log('OK',width);
 }
 assert.deepEqual(errors,[]);
 }finally{await cleanup()}
})().catch(e=>{console.error(e);process.exitCode=1});
