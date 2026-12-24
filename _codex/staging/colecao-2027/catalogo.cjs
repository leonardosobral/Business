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
 // Catálogo público estático. Os recortes vêm apenas da edição publicada de 2025.
const data=require('./especiais.json');
const target='estudos/colecao', home=site+'/estudos/',a=home+'colecao/',archive='https://roadrunners.run/brasilquecorreprovas/web/?ano=2025&amp;fonte=publicado';
const pathOf=id=>home+'?produto='+id;
const pdfOf=id=>a+'amostras/'+id+'.pdf';
const cover=id=>a+'capas/'+id+(id==='brasil-2025'?'.png':'.jpg');
const logo=home+'leitor/assets/road-runners.png';
const editorial=home+'?interesse=editorial', annual=home+'?interesse=anual';
const season=home+'?produto=colecao-2027', annual26=home+'?produto=brasil-2026';
const preview=home+'?produto=brasil-2025';
const date=d=>d.month?'Previsão · '+d.month+' de 2027':'Em pesquisa · Sem data definida';
const button=(url,label,variant='')=>`<a class="btn ${variant}" href="${url}">${label}<span aria-hidden="true">↗</span></a>`;
const nav=`<header class="mast"><div><a href="${home}" class="brand"><img src="${logo}" alt="Road Runners"><span>Estudos</span></a>
<nav aria-label="Navegação dos estudos"><a href="${home}#anuais">Anuais</a><a href="${season}">Especiais</a><a href="${home}#acesso">Como acessar</a></nav><a class="account" href="${home}?interesse=anual">Minha biblioteca <span>↗</span></a></div></header>`;
const footer=`<footer class="foot"><div><a href="${home}"><img src="${logo}" alt="Road Runners"></a><a href="${home}primeiro-acesso/">ABRACEO · Primeiro acesso ↗</a><a href="https://roadrunners.run/privacidade/">Privacidade</a></div></footer>`;
function doc(title,body,key='inicio',color='#f4b120',id='brasil-2026'){
 return `<!DOCTYPE html>
<html lang="pt-BR"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="robots" content="noindex,nofollow"><title>${title} · Estudos Road Runners</title>
<meta property="og:title" content="${title} · Estudos Road Runners">
<meta property="og:image" content="${cover(id)}">
<link rel="stylesheet" href="${a}colecao.css?v=20261221a">
<script src="${a}links.js?v=20261221a" defer></script></head>
<body class="${key}" style="--color:${color}"><a class="jump" href="#leitura">Pular para o conteúdo</a>${nav}
<main id="leitura">${body}</main>${footer}</body></html>`
}
function tile(d){return `<a href="${pathOf(d.id)}" class="tile" style="--color:${d.color}"><img src="${cover(d.id)}" alt="" width="720" height="960">
 <span>${d.month?d.month+' 2027':'Em pesquisa'}</span><h3>${d.title}&nbsp;<b aria-hidden="true">↗</b></h3><p>${d.hook}</p></a>`}
const shop=`<section class="shop" id="acesso"><div class="wrap">
 <div class="k">Formas de acesso · Em preparação</div><h2>Como você quer ler?</h2>
 <div class="formats">${[
 ['Brasil 2026','O estudo anual completo em web e PDF, com os 11 capítulos e 15 anexos.'],
 ['Especiais avulsos','Escolha um título ou monte um trio de estudos já publicados.'],
 ['Passe 2027','Todos os especiais publicados em 2027, inclusive os que saírem antes da sua compra.'],
 ['Brasil 2026 + passe','O estudo anual de 2026 e todos os especiais do passe de 2027 em uma só compra.']
 ].map(([h,p],i)=>`<article><span>0${i+1}</span><h3>${h}</h3><p>${p}</p></article>`).join('')}</div>
 <p>As vendas ainda não começaram. As datas são estimativas e o passe cobre os especiais que forem publicados em 2027. Os preços serão divulgados antes da abertura das vendas.</p>
 <div class="actions">${button(annual,'Aviso do Brasil 2026')}${button(editorial,'Avisos dos especiais','outline')}</div>
 </div></section>`;
const shelf=`<section id="especiais" class="shelf wrap"><div class="k">Coleção 2027</div><h2>Estudos especiais</h2>
 <p>Abra uma capa para ler a amostra gratuita, com dados publicados em 2025. Os meses indicam a previsão de lançamento do estudo completo.</p>
 <div class="grid">${data.map(tile).join('')}</div>
 <p class="note">Organizadores e inscrições serão os últimos temas da coleção. As datas dependem da confirmação de quem organiza cada prova e da cobertura dos dados de venda.</p></section>`;
const front=`<section class="hero" id="anuais"><div class="wrap">
 <div class="intro"><div class="k">Estudos anuais</div><h1>O Brasil que<br>corre <em>provas</em></h1>
 <p>Onde a corrida cresce, quem chega e quais distâncias ganham as ruas. Acompanhe o país de uma temporada à outra.</p>
 <div class="actions">${button(annual26,'Conhecer 2026')}${button(preview,'Ler 2025','outline')}</div></div>
 <div class="duo"><a href="${preview}"><img src="${cover('brasil-2025')}" alt="O Brasil que Corre Provas 2025"><b>2025 · Disponível</b></a>
 <a href="${annual26}"><img src="${cover('brasil-2026')}" alt="O Brasil que Corre Provas 2026"><b>2026 · Previsão jan/27</b></a></div>
 </div></section>`;
function year(y) {
 const old=y===2025;
 const intro=old?'Confira a edição publicada sobre 2025, com 5,3 milhões de chegadas. Explore as distâncias, as regiões e os tempos das provas.':'Da linha de chegada ao calendário de provas, a próxima edição reúne 11 capítulos e 15 anexos. A publicação está prevista para janeiro de 2027.';
 const main=old?button(archive,'Ler a edição de 2025')+button('https://roadrunners.run/brasilquecorreprovas/','Página do PDF','outline'):button(annual,'Receber aviso de lançamento')+button(preview,'Ler 2025','outline');
 return doc('O Brasil que Corre Provas '+y,`<section class="hero"><div class="wrap">
 <div class="intro"><div class="k">${old?'Arquivo · Publicado':'Previsão · Janeiro de 2027'}</div>
 <h1>O Brasil que<br>corre provas <em>${y}</em></h1><p>${intro}</p><div class="actions">${main}</div>
 <p class="note">${old?'O download do PDF exige acesso à sua conta Road Runners.':'A amostra de 2026 ainda está em preparação. O aviso por e-mail é opcional e gratuito.'}</p></div>
 <img class="solo" alt="Capa do estudo anual de ${y}" src="${cover('brasil-'+y)}"></div></section>
 <section class="wrap shelf"><div class="k">Para continuar</div><h2>Um tema de cada vez</h2><div class="grid">${data.slice(0,4).map(tile).join('')}</div><div class="actions">${button(season,'Todos os especiais')}</div></section>`,'ano','#f4b120','brasil-'+y)
}
const fmt=x=>x.toLocaleString('pt-BR',{maximumFractionDigits:2})+'%';
function chart(d){
 const max=Math.max(...d.series.map(([,n])=>n));
 const vals=d.series.map(([key,n],i)=>`<div style="--val:${n}%;--len:${n/max};--n:${i}" class="unit${n===max?' high':''}"><span>${key}</span><i></i><b>${fmt(n)}</b></div>`);
 const mode=({elas:'rings',meias:'stairs',interior:'rings',maratonas:'lanes',longevidade:'stairs',calendario:'stairs',organizadores:'rings',precos:'lanes'})[d.id];
 return `<figure><figcaption>${d.chart} · 2025</figcaption><div class="viz ${mode}">${vals.join('')}</div></figure>`
}
function samplePage(d,index){
 const next=data[(index+1)%data.length];
 const foot=(n,caption)=>`<div class="folio"><img src="${logo}" alt="Road Runners"><span>${caption}</span><b>0${n} / 03</b></div>`;
 return doc(d.title,`<section class="hero"><div class="wrap">
 <div class="intro"><div class="k">Amostra gratuita · ${date(d)}</div>
 <h1>${d.title}</h1><p>${d.hook}</p>
 <div class="actions">${button('#recorte','Começar a ler','start')}${button(pdfOf(d.id),'Baixar PDF','outline')}</div>
 <p class="note">Um recorte da edição publicada de 2025 e as perguntas que orientam o novo estudo.</p></div>
 <img class="solo" alt="Capa de ${d.title}" src="${cover(d.id)}"></div>
 <aside class="print-label">Amostra gratuita &nbsp; / &nbsp; Dados de 2025 &nbsp; / &nbsp; ${date(d)}</aside></section>
 <section id="recorte" class="read"><div class="wrap">
 <div class="number"><div class="k">O Brasil que Corre Provas · 2025</div>
 <h2>${d.big}</h2><p>${d.lead}</p></div>
 <div>${chart(d)}<p class="copy">${d.copy}</p></div>
 <div class="source"><p>${d.base}</p><a href="${archive}">Fonte · O Brasil que Corre Provas 2025, v3.10.3, p. ${d.page}&nbsp;↗</a></div>
 </div>${foot(2,d.title)}</section>
 <section class="teaser"><div class="wrap">
 <div class="k">No especial · ${date(d)}</div><h2>${d.next}</h2>
 <div class="questions"><p>${d.q1}</p><p>${d.q2}</p></div>
 <div class="end"><div><p>Este estudo está em preparação. Você poderá escolher um especial ou o passe anual.</p>
 <div class="actions">${button(editorial,'Quero receber os avisos')}${button(season,'Ver a coleção','outline')}</div></div>
 <a href="${season}" class="qr"><img src="${a}colecao.svg" alt="QR Code da coleção"></a></div>
 <p class="note">Imagens ilustrativas geradas com IA. As datas podem mudar conforme a conclusão da pesquisa.</p>
 </div>${foot(3,'Estudos especiais')}</section>
 <nav class="after wrap" aria-label="Outros especiais"><a href="${season}">← Todas as capas</a><a href="${pathOf(next.id)}">Próxima amostra · ${next.title} →</a></nav>`,'especial',d.color,d.id)
}
const docs={inicio:doc('O Brasil que Corre Provas',front+shelf+shop),especiais:doc('Coleção 2027',shelf.replace('<h2>Estudos especiais</h2>','<h1>Estudos especiais</h1>')+shop,'indice'),
 'brasil-2025':year(2025),'brasil-2026':year(2026)};
data.forEach((d,i)=>{docs[d.id]=samplePage(d,i)});
for(const [key,txt]of Object.entries(docs)){
 assert(!/estudo\/anual\/|pacote=|edicao=800|lancamento\/maratonas|undefined|NaN/.test(txt));
 fs.writeFileSync(target+'/'+key+'.html',txt+'\n');
}

const pg=await browser.newPage({viewport:{width:1440,height:900},reducedMotion:'reduce'});
pg.setDefaultTimeout(10000);
pg.on('pageerror',e=>errors.push(e.message));
pg.on('console',msg=>{if(msg.type()==='error')errors.push(msg.text().slice(0,90))});
const live=process.argv.includes('live');
if(!live){
 await pg.route('**/*',async r=>{
  const u=new URL(r.request().url());
  if(u.origin!==site)return r.abort();
  if(u.pathname==='/estudos/'){
   const prod=u.searchParams.get('produto');const k=prod==='colecao-2027'?'especiais':prod||'inicio';
   if(!Object.hasOwn(docs,k))return r.abort();
   return r.fulfill({body:docs[k],contentType:'text/html; charset=utf-8'});
  }
  const src=u.pathname.slice(1);
  if(!fs.existsSync(src))return r.fulfill({status:404});
  return r.fulfill({path:path.resolve(src)});
 });
}
for(const [key,txt] of Object.entries(docs)){
 const individual=data.find(d=>d.id===key);
 const url=individual?pathOf(key):({inicio:home,especiais:season,'brasil-2025':preview,'brasil-2026':annual26})[key];
 await pg.emulateMedia({media:'screen'});
 const res=await pg.goto(url,{waitUntil:'load'});
 assert.equal(res.status(),200);
 await pg.evaluate(()=>document.fonts.ready);
 assert.equal(await pg.title(),txt.match(/<title>(.*?)<\/title>/)[1]);
 assert(await pg.evaluate(()=>[...document.images].every(im=>im.naturalWidth>0)));
 assert.equal(await pg.locator('a[href*="/estudo/anual/"]').count(),0);
 if(individual)assert.equal(await pg.locator('.hero a[href$=".pdf"]').count(),1);
 if(key==='inicio')assert.equal(await pg.locator('.tile').count(),8);
 for(const w of (live?[1440,390]:[1440,1024,820,760,390,320])){
  await pg.setViewportSize({width:w,height:w===390?844:900});
  const issues=await pg.evaluate(()=>[...document.querySelectorAll('body,h1,h2,h3,p,.actions,.viz,.k,.mast>div,.unit')].filter(e=>e.clientWidth&&e.scrollWidth>e.clientWidth+2).map(e=>[e.tagName,e.className,e.scrollWidth-e.clientWidth]));
  if(issues.length)errors.push([key,w,issues]);
  if([390,1440].includes(w)&&['inicio','elas','maratonas','brasil-2026','especiais'].includes(key)){
    await pg.screenshot({path:t+'/'+(live?'site-':'')+key+w+'.jpg',fullPage:true,quality:86});
  }
 }
 if(individual&&!live){
  await pg.setViewportSize({width:720,height:960});await pg.emulateMedia({media:'print'});
  const over=await pg.evaluate(()=>[...document.querySelectorAll('.read,.teaser')].map(s=>{
    const box=s.querySelector('.wrap');
    return [Math.max(...[...box.children].map(c=>c.getBoundingClientRect().bottom))-s.querySelector('.folio').getBoundingClientRect().top,box.scrollWidth-box.clientWidth]
  }));
  if(over.some(([v,w])=>v>0||w>1))errors.push([key,'print',over]);
  await pg.pdf({path:target+'/amostras/'+key+'.pdf',printBackground:true,preferCSSPageSize:true,tagged:true,outline:true});
 }
 sample()
}
console.log(Object.keys(docs).length+' páginas. Falhas:',JSON.stringify(errors.slice(0,20)));
await pg.close();

 assert.equal(errors.length,0);
}finally{await stop()}})().catch(e=>{console.error(e);process.exitCode=1})
