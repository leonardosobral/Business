const fs=require('node:fs'),p=require('node:path'),assert=require('node:assert/strict'),{chromium}=require(p.join(process.env.PLAYWRIGHT_ROOT,'playwright'));
const src=p.resolve('../../..'),base=p.join(src,'estudos/leitor'),out=__dirname,web='https://business.roadrunners.run',data=require('../../candidate.json');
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
 console.log('Sessão anual-1712-conciliacao',process.pid,remotePid,new Date().toISOString(),new URL(server.wsEndpoint()).port);
 browser=await chromium.connect(server.wsEndpoint());
 let html=fs.readFileSync(p.join(base,'pagina.html'),'utf8');
 const template=fs.readFileSync(p.join(src,'estudo/anual/index.cfm'),'utf8');
 for(const [,a,b] of template.matchAll(/^html=replace\(html,'([^']+)','([^']+)'\);/gm))html=html.replace(a.replaceAll('##','#'),b.replaceAll('##','#'));
 const errors=[];
 const page=await browser.newPage({viewport:{width:1440,height:900},acceptDownloads:true});
 page.on('pageerror',e=>errors.push(e.message));
 await page.route('**/*',route=>{
  const url=new URL(route.request().url()),s=url.pathname;
  if(url.origin!==web)return route.abort();
  if(s==='/estudo/anual/')return route.fulfill({contentType:'text/html; charset=utf-8',body:html});
  if(s==='/estudo/anual/dados.cfm')return route.fulfill({json:data});
  const file=s.endsWith('/idades.js')?p.join(src,'estudo/anual/idades.js'):p.join(base,s.replace(/^\/estudo\/anual\//,''));
  if(!file.startsWith(src+'/')||!fs.existsSync(file))return route.abort();
  return route.fulfill({path:file});
 });
 await page.goto(web+'/estudo/anual/?ano=2026');
 const summary=async()=>page.evaluate(()=>({paginas:document.querySelectorAll('.chapter').length,graficos:document.querySelectorAll('canvas').length,largura:document.documentElement.scrollWidth,visivel:innerWidth,erro:document.querySelector('.error-state')?.innerText,ok:['6.858.431','985','84,1%','12.487'].map(v=>document.body.innerText.includes(v)),indisponivel:document.body.innerText.split('\n').filter(x=>/NaN|undefined|indisponível|precisam de conferência|Calendário do pareamento divergente/.test(x)).slice(0,4)}));

 await page.locator('#export-all:enabled').waitFor({timeout:5000});
 const d=await summary();console.log('desktop',d,errors);
 assert.equal(d.paginas,42);assert.equal(d.graficos,58);assert(d.ok.every(Boolean));assert.equal(d.largura,d.visivel);
 const [download]=await Promise.all([page.waitForEvent('download',{timeout:5000}),page.locator('#export-all').click()]);
 await download.saveAs(p.join(out,'rascunho.csv'));
 for(const age of ['F','M','geral'])await page.locator('[data-control="age"][data-value="'+age+'"]').first().click({timeout:5000});
 const options=await page.locator('#region option').evaluateAll(os=>os.map(o=>o.value));
 for(const region of options)await page.selectOption('#region',region,{timeout:5000});
 await page.setViewportSize({width:390,height:844});
 await page.locator('#idades').scrollIntoViewIfNeeded();await page.waitForTimeout(450);
 const m=await summary();console.log('celular',m,'regiões',options);
 assert.equal(m.erro,undefined);assert.equal(m.largura,m.visivel);assert(m.ok.every(Boolean));assert(!m.indisponivel.length);assert(!errors.length);
 }finally{await cleanup()}
})().catch(e=>{console.error(e);process.exitCode=1});
