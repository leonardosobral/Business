// Run at the repo root with Playwright and Chrome:
// node _codex/tests/runpro-interior-ui/browser.cjs [320 390 768 1440]
const fs = require('node:fs');
const {readLayout,assertLayout} = require('../runpro-main-width/layout.cjs');
const path = require('node:path');
const assert = require('node:assert/strict');
const {chromium} = require('playwright');

const frames = [
  ['saude-eventos/home', '.saude-eventos-hero'],
  ['helpdesk/includes/workspace', '.hd-header'],
  ['portal/verificados/home', '.verified-heading'],
  ['portal/canais/home', '.yt-header'],
  ['portal/banners/home', '.banner-header'],
  ['portal/banners/sites/home', '.banner-header'],
  ['gestao-clientes/home', '.business-workspace-header'],
  ['crm-interno/index', '.crm-heading'],
  ['cupons-rr/home', '.cp-header'],
  ['portal/eventos-analytics/home', '.ei-heading'],
  ['administracao/chat/home', '.ca-hero'],
  ['administracao/geolocalizacao/includes/view', '.geo-hero'],
  ['administracao/chat/grupos-especiais/home', '.cm-hero'],
  ['administracao/kanban/home', '.admin-suite-header'],
  ['administracao/usuarios/home', '.user-manager-hero'],
  ['administracao/pesquisas/home', '.research-admin-hero'],
  ['administracao/consumo-openai/includes/view', '.ou-heading'],
  ['administracao/agenda/index', '.admin-suite-header'],
  ['administracao/drive/index', '.admin-suite-header'],
  ['administracao/ai-mails/index', '.admin-suite-header'],
  ['desafios/includes/catarinense_panel', '.catarinense-hero'],
  ['desafios/includes/brasil_gigante_panel', '.cbg-dashboard-hero'],
  ['administracao/cron-jobs/home', '.business-page-header'],
  ['ads/home', '.d-flex.justify-content-between:has(h1)'],
  ['faq/home', 'h3'],
  ['suporte/home', 'h3'],
  ['bi/home', '.rp-interior-heading'],
  ['portal/agendas/home','h2'],
  ['percursos/home','h2'],
  ['percursos/migracao-strava-home','h2'],
  ['desafios/home','.rp-interior-heading'],
  ...['estudo','assinaturas','administracao/gorunners','administracao/agrega-revisao',
      'administracao/importacoes-resultados','administracao/permissoes','administracao/foco-revisao']
      .map(dir=>[dir+'/home','.business-page-header']),
  ...['treinos-config','treinos-config/inscritos','helpdesk','manutencao','portal/erros','documentacao',
      'portal/runner-apps','portal/conteudo-canais','notificacoes/templates','notificacoes/envio',
      'leaderboard/admin','portal/conteudos','temas','portal/busca','fornecedores'].map(dir=>[dir+'/home','h3'])
];
const overrides = new Map(frames);
const cases = require('./inventory.json').shell.map(([file,selector,entry])=>
    [file,overrides.get(file)||selector,entry]);
for(const pair of frames)if(!cases.some(([file])=>file===pair[0]))cases.push(pair);
// Extract actual landmarks, actions, ancestors and module CSS from the CFML.
// Replace dynamic text, leaving conditional controls side by side as a stress
// case. This checks presentation, not database access or server branches.
const read = f=>fs.readFileSync(f,'utf8');
const strip = code => code
    .replace(/<!---[\s\S]*?--->/g,'')
    .replace(/<(cfscript|cfquery|script)\b[^>]*>[\s\S]*?<\/\1>/gi,'')
    .replace(/<\/?cf[^>]+>/gi,'')
    .replace('#VARIABLES.notificaAudienceLabels[notificaAudienceTab]#','Organizadores')
    .replace(/#(?:grClubDetails.status)[^#]*?#/ig,'Associação de Corredores Beira-Mar')
    .replace(/#(?:LS)?NumberFormat\([^#]*?\)#/ig,'1.234')
    .replace(/##/g,'¤').replace(/#(?:[a-zA-Z_$][\w.]*)(?:\([^#\n]*?\))?#/g,'Exemplo')
    .replace(/¤/g,'#');
async function fragment(page, file, selector, entry){
    const directory=path.dirname(entry||file).replace(/\/includes$/,'');
    const index=strip(read(entry||directory+'/index.cfm'));
    const html=strip(read(file+'.cfm') + (file==='desafios/home' ? read('desafios/includes/tabela_usuarios_padrao.cfm') : ''));
    const opts={index,html,selector, directory};
    const {content,styles,links}=await page.evaluate(({index,html,selector,directory})=>{
        const parse=s=>new DOMParser().parseFromString(s,'text/html');
        const base=parse(index), doc=parse(html);
        let frame=doc.querySelector(selector);
        if(frame?.matches('h1,h2,h3')){
            const actions=frame.closest('header,.d-flex.justify-content-between');
            if(actions && !actions.querySelector('table,canvas,iframe,.modal,.card-body'))frame=actions;
        }
        if(!frame) throw new Error('Missing fixture frame '+selector);
        const selected=new Set([frame]);
        const root=frame.closest('main') || doc.body;
        for(const pick of ['form[method=get i]','nav','.business-kpi-grid','.nav-tabs','.table-responsive','.table-wrapper-l']){
            const branch=[...root.querySelectorAll(pick)].find(el=>
                !el.closest('dialog,.modal,template,[hidden],.d-none') && !frame.contains(el) &&
                !el.contains(frame) && !el.querySelector('script,dialog,.modal'));
            if(branch)selected.add(branch);
        }
        function retain(node){
            if(selected.has(node))return node.cloneNode(true);
            if(![...selected].some(x=>node.contains(x)))return null;
            const result=node===doc.body?doc.createDocumentFragment():node.cloneNode(false);
            for(const child of node.children){
                const included=retain(child);
                if(included)result.appendChild(included);
            }
            return result;
        }
        let content=retain(root);
        if(!content.matches?.('main')){
            const source=base.querySelector('main');
            const main=source?.cloneNode(false)||doc.createElement('main');
            if(source?.firstElementChild?.matches('.runpro-main-content, .container-fluid')){
                const wrapper=source.firstElementChild.cloneNode(false);
                main.appendChild(wrapper);
                wrapper.appendChild(content);
            } else main.appendChild(content);
            content=main;
        }
        for(const node of [content,...content.querySelectorAll('*')]){
            for(const a of [...node.attributes])if(/^on/i.test(a.name))node.removeAttribute(a.name);
        }
        for(const node of content.querySelectorAll('iframe,script,style,link,object,embed'))node.remove();
        const links=[...new Set([base,doc].flatMap(source=>[...source.querySelectorAll('link[rel=stylesheet]')].map(n=>
            new URL(n.getAttribute('href'),'https://fixture.test/'+directory+'/').pathname)))];
        return {content:content.outerHTML,styles:[...doc.querySelectorAll('style')].map(n=>n.outerHTML).join(''),links};
    },opts);
    if(file.includes('pesquisas'))links.push('/administracao/pesquisas/assets/pesquisas.css');
    return {content,styles,links};
}
const standard=['mdb.min','style','cores_admin','business-theme','business-shell','runpro-navbar','runpro-sidenav','runpro-main-width','runpro-module-width'];
function doc(fixture,enhance=true){
    const css=standard.map(f=>'/assets/css/'+f+'.css');
    const link=f=>'<link rel="stylesheet" href="'+f+'">';
    return '<!doctype html><html lang="pt-br" data-mdb-theme="light"><head><meta charset="UTF-8"><meta name="viewport" content="width=device-width,initial-scale=1">'
        +css.map(link).join('')+'<script src="/assets/js/business-theme.js"></script></head><body class="business-body">'
        + (enhance ? link('/assets/css/runpro-stripes.css')+'<link class="rp-interior-style" rel="stylesheet" href="/assets/css/runpro-interior.css"><script defer src="/assets/js/runpro-interior.js"></script>' : '')
        +(fixture.links||[]).filter(f=>fs.existsSync('.'+f)).map(link).join('')+(fixture.styles||'')
        +'<header class="business-shell-header"><nav id="main-sidenav" aria-label="Menu principal"></nav><a href="/menu">Menu</a></header>'+fixture.content+'</body></html>';
}
const documents=new Map();
const cache=new Map();
async function serve(route){
    const req=route.request(),u=new URL(req.url());
    if(u.hostname!=='fixture.test'||req.method()!=='GET')return route.abort();
    if(documents.has(u.pathname))return route.fulfill({contentType:'text/html;charset=UTF-8',body:documents.get(u.pathname)});
    if(!/\.(woff2?|css)$/.test(u.pathname) && !['/assets/js/runpro-interior.js','/assets/js/business-theme.js','/assets/js/mdb.umd.min.js'].includes(u.pathname))return route.abort();
    if(!fs.existsSync('.'+u.pathname))return route.abort();
    if(!cache.has(u.pathname))cache.set(u.pathname,fs.readFileSync('.'+u.pathname));
    return route.fulfill({contentType:u.pathname.endsWith('css')?'text/css':u.pathname.endsWith('js')?'application/javascript':'font/woff2',body:cache.get(u.pathname)});
}
async function snapshot(page){
    return page.evaluate(async()=>{
        await document.fonts.ready;
        const heading=document.querySelector('main .rp-interior-heading');
        const stripe=heading&&getComputedStyle(heading,'::before');
        return {
            stripe:stripe ? [stripe.backgroundImage,parseFloat(stripe.width),parseFloat(stripe.height)] : [],
            title:document.querySelector('main .rp-interior-title')?.textContent?.trim(),
            out:Math.max(document.documentElement.scrollWidth,document.body.scrollWidth)-innerWidth,
            controls:[...document.querySelectorAll('main :is(a,form,input,select,button,textarea,summary,[role=button])')].map(e=>{
                // Controls inside a horizontally scrollable table are usable
                // when brought into view. Compare their actual hit targets.
                const box=e.closest('.table-responsive,.table-wrapper-l,.nav.overflow-auto');
                if(box && box.scrollWidth>box.clientWidth && ['auto','scroll'].includes(getComputedStyle(box).overflowX)){
                    const col=e.getBoundingClientRect(), viewport=box.getBoundingClientRect();
                    box.scrollLeft+=col.x-viewport.x+(col.width-viewport.width)/2;
                }
                const rect=e.getBoundingClientRect(), visible=e.checkVisibility()&&rect.width>0;
                const clipped=visible&&(rect.left < -1 || rect.right > innerWidth+1);
                const cx=rect.x+rect.width/2,cy=rect.y+rect.height/2;
                const hit=visible&&cy>0&&cy<innerHeight&&document.elementFromPoint(cx,cy);
                const covered=!!(hit&&!e.contains(hit));
                return {signature:[e.tagName,e.getAttribute('href'),e.name,e.type,e.getAttribute('action'),e.method,e.value,e.checked,e.disabled,e.required,e.getAttribute('aria-controls'),visible],
                        tag:e.textContent.trim().slice(0,20)||e.name||e.outerHTML.slice(0,190),clipped,covered,hit:hit?.outerHTML?.slice(0,80),rect:[cx,cy]};
            })
        };
    });
}
async function families(context,widths,js){
    const page=await context.newPage();
    const problems=[];
    for(const [i,[file,selector,entry]] of cases.entries()){
        if(!documents.has('/current'+i)){
            let fixture;
            try {fixture=await fragment(page,file,selector,entry);}
            catch(e){problems.push(file+' '+e.message);continue;}
            documents.set('/base'+i,doc(fixture,false));
            documents.set('/current'+i,doc(fixture));
        }
        const baseline=[];
        for(const phase of ['base','current']){
            await page.goto('https://fixture.test/'+phase+i);
            for(const width of widths){
                await page.setViewportSize({width,height:900});
                const now=await snapshot(page);
                if(phase==='current'){
                    const wrapper = file === 'administracao/gorunners/_animacoes-view' ? '.container-fluid' : undefined;
                    const layout=await page.evaluate(readLayout, wrapper);
                    try {assertLayout(layout,file+' '+width); }
                    catch(e){ problems.push(e.message); }
                }
                if(phase==='base'){baseline[width]=now;continue;}
                const prior=baseline[width], why=[file,width,js?'JS':'no JS'].join(' ');
                try {
                    assert.deepEqual(now.controls.map(c=>c.signature),prior.controls.map(c=>c.signature));
                    if(file==='desafios/home'){
                        const focusTable=page.locator('.table-wrapper-l');
                        assert.equal(await focusTable.count(),1);
                        const table=await focusTable.evaluate(el=>[getComputedStyle(el).overflowX,el.scrollWidth,el.clientWidth]);
                        assert.equal(table[0],'auto');
                        if(js && table[1]>table[2]+1)
                            await page.locator('.table-wrapper-l[tabindex="0"]').waitFor({timeout:1000});
                        assert.deepEqual(await page.locator('.rp-interior-heading a').evaluateAll(links=>links.map(a=>a.getAttribute('href'))),
                            ['resumo','participantes','pontos'].map(k=>'/desafios/foco/?tela='+k));
                    }
                    if(js){
                        assert.ok(now.title,'no heading');
                        assert.match(now.stripe[0],/^linear-gradient\(106deg/);
                        assert.ok(now.stripe[2]<=now.stripe[1]*2+1,'stripe ratio');
                    }
                    assert.ok(now.out<=1,'document overflow: '+now.out+' pixels; previous: '+prior.out);
                    now.controls.forEach((c,index)=>{
                        const old=prior.controls[index];
                        assert.ok(!c.clipped||old.clipped,'off screen: '+c.tag);
                        assert.ok(!c.covered||old.covered,'covered: '+c.tag+' by '+c.hit+' '+c.rect+' old '+old.rect);
                    });
                }catch(e){problems.push(why+' '+e.message);}
            }
        }
    }
    await page.close();
    return problems;
}
const controls = `<main><div class="runpro-main-content">
<div role="dialog" hidden><h1>Detalhes</h1></div>
<header class="business-page-header">
<h1>Relatórios da conta</h1>
<div class="dropdown"><button type="button" class="btn btn-warning dropdown-toggle" data-mdb-dropdown-init>Menu de opções</button>
<ul class="dropdown-menu"><li><a class="dropdown-item" href="#options">Opções</a></li></ul></div>
</header>
<form method="get" action="/sent" id="find">
<label>Busca</label><input class="form-control" name="query" type="search">
<label>Data</label><input class="form-control" name="date" type="date" id="original-id">
<label>Conta</label><input class="form-control" aria-label="Conta ativa" name="account">
<button class="btn btn-primary" type="submit">Pesquisar</button>
</form>
<form method="post" action="/save" id="edit">
<input type="hidden" name="token" value="fictional"><label>Endereço</label><input class="form-control" required name="address" value="Rua A">
<button disabled type="submit" class="btn btn-danger">Excluir</button>
<button type="submit" name="action" value="save" class="btn btn-success">Salvar</button></form>
<div id="rp-filter-1"></div>
<ul class="nav nav-tabs" role="tablist">
<li class="nav-item"><a class="nav-link active" data-mdb-tab-init role="tab" aria-controls="list" href="#list">Lista</a></li>
<li class="nav-item"><a class="nav-link" data-mdb-tab-init role="tab" aria-controls="options" href="#options">Ajustes</a></li></ul>
<div class="tab-content">
<div class="tab-pane active" id="list">
<div class="table-responsive" id="wide"><table style="width:900px"><tr><td><a href="#options">Ajustar</a></td></tr></table></div>
</div>
<div class="tab-pane" id="options">
<div class="table-responsive" id="managed" role="region" tabindex="0" aria-label="Preços"><table style="width:900px"><tr><td>Valor</td></tr></table></div>
<div class="table-responsive" id="nested"><table style="width:900px"><tr><td>Preço</td></tr></table></div>
<button type="button" class="btn" data-mdb-modal-init data-mdb-target="#modal">Ver diálogo</button>
</div></div>
<div class="modal" tabindex="-1" id="modal"><div class="modal-dialog"><div class="modal-content">
<div class="modal-header"><h1>Detalhes opcionais</h1></div>
<div class="modal-body"><button type="button" data-mdb-dismiss="modal">Fechar</button></div>
</div></div></div>
</div></main><script src="/assets/js/mdb.umd.min.js"></script>`;
async function keyboard(context,js){
    const page=await context.newPage();
    const get=s=>page.locator(s);
    page.setDefaultTimeout(3000);
    await page.setViewportSize({width:390,height:840});
    documents.set('/controls',doc({content:controls}));
    documents.set('/sent',doc({content:'<main>Exemplo</main>'}));
    await page.goto('https://fixture.test/controls');
    assert.equal(await get('.rp-skip').count(),+js);
    assert.ok(await get('[disabled]').isDisabled());
    assert.deepEqual(await get('#edit').evaluate(el=>Object.fromEntries(new FormData(el,el.querySelector('[value=save]')))),
        {token:'fictional',address:'Rua A',action:'save'});
    assert.equal(await get('[name=address]').getAttribute('id'),null);
    assert.equal(await get('[name=account]').getAttribute('id'),null);
    if(js){
        assert.equal(await get('.rp-interior-title').innerText(),'RELATÓRIOS DA CONTA');
        await page.keyboard.press('Tab');
        assert.ok(await get('.rp-skip').evaluate(el=>el===document.activeElement&&el.getBoundingClientRect().top>=0));
        await page.keyboard.press('Enter');
        assert.ok(await get('main').evaluate(el=>el===document.activeElement));
        await get('[data-mdb-dropdown-init]').press('Enter');
        await get('.dropdown-item').click();
        assert.ok(page.url().endsWith('#options'));
        await get('#find label').first().click();
        assert.ok(await get('[name=query]').evaluate(el=>el===document.activeElement&&el.id!=='rp-filter-1'));
        assert.equal(await get('#find label').nth(1).getAttribute('for'),'original-id');
        await get('#wide[tabindex="0"]').waitFor();
        await get('#wide').press('ArrowRight');
        await page.waitForFunction(()=>document.getElementById('wide').scrollLeft>0);
        await get('[role=tab][href="#options"]').press('Enter');
        await get('#nested[tabindex="0"]').waitFor();
        await get('[data-mdb-modal-init]').click();
        await get('#modal [data-mdb-dismiss]').click();
        await get('#modal').waitFor({state:'hidden'});
        await page.setViewportSize({width:1440,height:900});
        await get('#nested:not([tabindex])').waitFor();
        assert.equal(await get('#managed').getAttribute('tabindex'),'0');
        assert.equal(await get('#managed').getAttribute('aria-label'),'Preços');
        await page.emulateMedia({media:'print'});
        assert.equal(await get('.rp-skip').isVisible(),false);
        assert.equal(await get('.runpro-stripes').evaluate(el=>getComputedStyle(el,'::before').display),'none');
        await page.emulateMedia({media:'screen'});
    }
    await get('[name=query]').fill('João & Ana');
    await get('#find button').press('Enter');
    await page.waitForURL('**/sent?*');
    assert.equal(new URL(page.url()).searchParams.get('query'),'João & Ana');
    await page.close();
}
(async()=>{
    const widths=process.argv.length>2?process.argv.slice(2).map(Number):[320,390,768,1440,2160];
    const browser=await chromium.launch({channel:'chrome'});
    try{
        let failed=false;
        for(const [javaScriptEnabled,theme] of [[true,'light'],[true,'dark'],[false,'light']]){
            const context=await browser.newContext({javaScriptEnabled});
            if(theme==='dark')await context.addCookies([{name:'rr_business_theme',value:theme,url:'https://fixture.test/',secure:true}]);
            await context.route('**/*',serve);
            const problems=await families(context,widths,javaScriptEnabled);
            console.log(cases.length*widths.length+' comparisons, theme='+theme+', JavaScript='+javaScriptEnabled+', errors='+problems.length);
            for(const problem of problems) console.error(problem);
            failed ||= !!problems.length;
            await keyboard(context,javaScriptEnabled);
            console.log('Keyboard and controls passed, JavaScript='+javaScriptEnabled);
            await context.close();
        }
        if(failed)process.exitCode=1;
    } finally {await browser.close();}
})().catch(e=>{console.error(e);process.exitCode=1});
