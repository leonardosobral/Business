const fs=require('node:fs'),p=require('node:path'),assert=require('node:assert/strict'),{chromium}=require(p.join(process.env.PLAYWRIGHT_ROOT,'playwright'));
const src=p.resolve('../../..'),base=p.join(src,'estudos/leitor'),out=__dirname,web='https://business.roadrunners.run',data=require(process.argv[2]||'./painel-sem-org.json');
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
 console.log('Sessão geo-20261217-equipe',process.pid,remotePid,new Date().toISOString(),new URL(server.wsEndpoint()).port);
 browser=await chromium.connect(server.wsEndpoint());
const page=await browser.newPage({viewport:{width:1440,height:950}});
const errors=[];page.on('pageerror',e=>errors.push(e.message));
await page.route('**/*',r=>r.abort());
await page.setContent('<!doctype html><html lang="pt-br"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><body data-mdb-theme="dark" class="bg-dark-subtle"><div id="study-maintenance"></div></body></html>');
for (const name of ['assets/css/mdb.min.css','assets/css/business-ui.css','estudo/assets/notebook.css','estudo/assets/maintenance.css']) await page.addStyleTag({path:p.join(src,name)});
await page.addScriptTag({path:p.join(src,'estudo/assets/maintenance.js')});
await page.evaluate(async(data)=>window.StudyMaintenance.mount({box:document.querySelector('#study-maintenance'),cells:data.checks.map(c=>({id:c.cell_id,version:c.version,source_key:c.source_key,lang:'sql'})),api:async()=>data,dirty:()=>false,busy:()=>{},pending:()=>false,notice:()=>{},refresh:()=>{}}),data);
for(const width of [1440,390]){
 await page.setViewportSize({width,height:950});
 const box=page.locator('#study-maintenance');
 assert((await box.innerText()).includes('8 de 8 consultas obrigatórias'));
 for(const name of ['Rodar verificação','Atualizar organizadores'])assert(await box.getByRole('button',{name,exact:true}).isEnabled());
 for (const filter of ['g01','o01','BLOQUEIO']) {
   await box.locator('[data-filter="'+filter+'"]').click({timeout:2000});
   const items=await box.locator('.mnt-list').innerText();
   assert(items.includes(filter==='g01'?'Sem cidade':filter==='o01'?'Organizador':'BLOQUEIO'),filter+items.slice(0,120));
   if(filter==='BLOQUEIO')assert(!items.includes('Organizador'));
   const sw=await page.evaluate(()=>document.documentElement.scrollWidth);
   console.log('tela',width,filter,sw);
   assert(sw<=width+1);
 }
 await page.evaluate(()=>window.scrollTo(0,0));
 await page.screenshot({path:'output/playwright/geo-'+width+'.png'});
}
assert.deepEqual(errors,[]);
}finally{await cleanup()}
})().catch(e=>{console.error(e);process.exitCode=1});
