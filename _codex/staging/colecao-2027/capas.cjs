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
 const pg=await browser.newPage({viewport:{width:1120,height:700}});
const rel=f=>require('url').pathToFileURL(path.resolve(f)).href;
const prior='_codex/staging/bqc-pdf96-20261220/', full='_codex/staging/bqc-100-20261220/',pilot='_codex/staging/bqc-foto-piloto-v2/';
const imgs=Object.fromEntries(Array.from({length:8},(_,k)=>[k+1,rel((k<4?prior:full)+'fotos'+(k+1)+'.png')]));
Object.assign(imgs,{chegada:rel(__dirname+'/elas-dupla.png'),mais:rel(pilot+'50-mais.png'),ano:rel('estudo/anual/capa-2026.webp'),dupla:rel(prior+'dupla.png')})
async function display(text){
 fs.writeFileSync(t+'/arte.html','<!doctype html><html lang="pt-BR"><meta charset=utf-8>'+text+'</html>');
 await pg.goto(rel(t+'/arte.html'));await pg.evaluate(()=>document.fonts.ready); sample();
}

const logo=rel('estudos/leitor/assets/road-runners.png'), fonts=rel('assets/fonts/runpro-public');
const covers=[
 ['elas','chegada',0,50,'#d5a4ff','Elas','correm','Participação feminina','2027'],
 ['meias',5,2,52,'#75c6ff','O Brasil','dos 21 km','Meias maratonas','2027'],
 ['interior',6,3,58,'#b6e978','O Brasil corre','no interior','Cidades e regiões','2027'],
 ['maratonas',2,3,67,'#ff8752','Maratonas','do Brasil','Os 42 km em números','2027'],
 ['longevidade','mais',0,69,'#86e0d5','A corrida','depois dos 50','Idade e participação','2027'],
 ['calendario',7,1,47,'#ffd255','A disputa pelo','calendário','Datas e concorrência','2027'],
 ['organizadores',7,2,46,'#ff9c9a','Organizadores','e circuitos','Quem faz as provas','Especial'],
 ['precos',7,3,58,'#9ec4f6','Quanto custa','correr?','Preços de inscrição','Especial'],
 ['brasil-2026','ano',0,84,'#f4b120','O Brasil que','corre provas','Edição anual','2026']
];
const html=covers.map(([id,p,b,x,c,a,d,k,ano],i)=>{
 const pos=b?[0,'1%','50%','99%'][b]:'50%';
 return `<section id="${id}" style="--c:${c};--fs:${Math.min(169,Math.round(1630/Math.max(a.length,d.length)))}px">
 <div class="photo" style="background-image:url('${imgs[p]}');background-size:${b?'auto 310%':'cover'};background-position:${x}% ${pos}"></div>
 <header><img src="${logo}"><b>${ano}</b></header>
 <article><aside><i></i>${k}</aside><h1>${a}<br><em>${d}</em></h1></article>
 <footer><b>ROAD RUNNERS &nbsp; / &nbsp; ESTUDOS</b><span></span><strong>${i===8?'26':('0'+(i+1))}</strong></footer>
 </section>`
}).join('');
await display(`<style>
 @font-face{font-family:Barlow;src:url("${fonts}/display.woff2");font-weight:800}
 @font-face{font-family:Manrope;src:url("${fonts}/body.woff2");font-weight:200 900}
 *{box-sizing:border-box;margin:0}body{background:#323232;display:grid;gap:20px;grid-template-columns:repeat(3,720px)}
 section{position:relative;height:960px;width:720px;background:#101010;color:#faf8f2;isolation:isolate;overflow:hidden;font:800 21px/1 Manrope;text-transform:uppercase}
 #elas .photo,#meias .photo,#interior .photo,#maratonas .photo{top:56px;mask-image:linear-gradient(transparent,#000 11%)}
 .photo{position:absolute;inset:0 0 23%;z-index:-2;filter:grayscale(1);background-repeat:no-repeat}
 #elas .photo{background-position:50% 23%!important}
 #brasil-2026 .photo{filter:none}
 section:before{content:"";position:absolute;z-index:-1;inset:0;background:linear-gradient(#080808aa,transparent 22%,transparent 33%,#10101080 51%,#101010 77%),linear-gradient(155deg,transparent 33%,color-mix(in srgb,var(--c) 55%,transparent) 68%,transparent 80%)}
 section:after{content:"";position:absolute;bottom:-400px;right:-520px;width:980px;height:980px;background:repeating-radial-gradient(circle,var(--c) 0 2px,transparent 3px 38px);opacity:.16;z-index:-1;pointer-events:none;mask-image:linear-gradient(transparent,#000 60%)}
 header,footer{display:flex;align-items:center;justify-content:space-between;position:absolute;inset:36px 46px auto;letter-spacing:.08em}
 header img{width:236px}
 header b{background:var(--c);color:#111;transform:rotate(-4deg);font:800 34px/1 Barlow;padding:4px 15px 7px;letter-spacing:.012em}
 article{position:absolute;bottom:137px;left:46px;right:36px}
 aside{letter-spacing:.12em;font-weight:800;font-size:20px;display:flex;gap:22px;align-items:center;margin:0 0 28px 4px;text-shadow:0 2px 14px #000}
 i{display:inline-block;width:8px;height:27px;background:var(--c);transform:skew(-10deg);box-shadow:13px 0 var(--c);margin-right:8px}
 h1{font:800 var(--fs)/.89 Barlow;letter-spacing:-.017em;white-space:nowrap}em{font-style:normal;color:var(--c)}
 footer{bottom:30px;top:auto;gap:26px;border-top:1px solid #ffffff88;padding-top:21px}
 footer b{font-size:17px;letter-spacing:.14em}footer span{background:repeating-linear-gradient(112deg,var(--c) 0 3px,transparent 3px 9px);height:17px;flex:1;opacity:.8}strong{font:800 36px/1 Barlow;color:var(--c)}
 </style><body>${html}</body>`);
await pg.evaluate(()=>{for(let h of document.querySelectorAll('h1')){let size=parseInt(getComputedStyle(h).fontSize);while(h.scrollWidth>h.clientWidth && size>60)h.style.fontSize=(--size)+'px'}});
for(const [id]of covers){const s=pg.locator('#'+id);assert(await s.locator('h1').evaluate(h=>h.scrollWidth<=h.clientWidth));await s.screenshot({path:'estudos/colecao/capas/'+id+'.jpg',quality:91})}
await pg.evaluate(()=>window.scrollTo(0,0));await pg.addStyleTag({content:'body{zoom:.432}'});await pg.setViewportSize({width:952,height:1265});await pg.screenshot({path:t+'/capas.jpg',quality:90});await pg.close();

 assert.equal(errors.length,0);
}finally{await stop()}})().catch(e=>{console.error(e);process.exitCode=1})
