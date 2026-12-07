const { readLayout, assertLayout } = require('../runpro-main-width/layout.cjs');
// node _codex/tests/runpro-inscricoes-ui/browser.cjs /tmp/insc-preview
const assert=require('node:assert/strict');
const fs=require('node:fs');
const { chromium }=require('playwright');
const dir=process.argv[2];
const states=['admin','account','emptyGroup','noData','unlinked','viewerEdit','operatorEdit'];
const base='https://insc.test/inscricoes/';
async function serve(route){
    const req=route.request(), url=new URL(req.url());
    if(req.method()!=='GET' || url.hostname!=='insc.test') return route.abort();
    if(url.pathname==='/inscricoes/'){
        const state=url.searchParams.get('state')||'account';
        if(states.includes(state))return route.fulfill({contentType:'text/html;charset=utf-8',path:dir+'/'+state+'.html'});
    }
    if(/^\/(assets\/|inscricoes\/runpro-inscricoes\.)/.test(url.pathname)&&fs.existsSync('.'+url.pathname))
        return route.fulfill({path:'.'+url.pathname});
    return route.abort();
}
async function test(page,state,width){
    await page.goto(base+'?state='+state);
    assertLayout(await page.evaluate(readLayout), state+' '+width);
    const get=s=>page.locator(s);
    const fits=async()=>assert.equal(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth), true);
    await fits();
    assert.equal(await get('h1').innerText(), 'INSCRIÇÕES');
    const stripe=await get('.runpro-stripes').evaluate(el=>{
        const s=getComputedStyle(el,"::before");
        return [s.backgroundImage,parseFloat(s.width),parseFloat(s.height)];
    });
    assert.match(stripe[0],/^linear-gradient\(106deg/);
    assert.ok(stripe[1]>=180&&stripe[2]<=2*stripe[1]+1);
    assert.deepEqual(await get('option').evaluateAll(o=>o.map(el=>el.value)),['88278','72611','37071','72266','70020','72357']);
    assert.equal(await get('#inscricoes-evento').inputValue(),'72611');
    assert.equal(await get('wbr').count(),0);
    if(['noData','unlinked'].includes(state)){
        assert.equal(await get('option:checked').textContent(),'Evento 72611');
        assert.equal(await get('.rp-insc-report').count(),0);
        assert.equal(await get('.rp-insc-empty a').getAttribute('href'),state==='noData'?'/eventos/':'/eventos/#primeiro-evento');
        return;
    }
    assert.ok((await get('option:checked').textContent()).includes('Maratona'));
    const row=get('#ex1-pills-1 tr[data-insc-coupon]').first();
    const percent=i=>get('#ex1-pills-'+i+' td[data-label="Participação"]').first();
    assert.equal(await row.evaluate(el=>getComputedStyle(el).display),width>=1440?'table-row':'grid');
    assert.equal(await percent(1).innerText(),'60,0%');
    assert.equal(await get('#ex1-pills-1 .rp-insc-edit').count(),state==='operatorEdit'?1:0);
    if(state==='admin' && [390,1440].includes(width))await page.screenshot({path:dir+'/'+width+'.png',fullPage:true});
    const selected=()=>get('a[aria-selected=true]').getAttribute('id');
    await get('#ex1-tab-1').press('ArrowRight');
    assert.equal(await selected(),'ex1-tab-2');
    assert.equal(await percent(2).innerText(),'100,0%');
    await get('#rp-insc-search').fill('agil');
    assert.ok(await get('#ex1-pills-2 tbody tr').first().isVisible());
    await get('#ex1-tab-3').click();
    assert.equal(await selected(),'ex1-tab-3');
    assert.match(await get('#ex1-pills-3').innerText(),/Nenhum cupom/);
    await fits();
    await page.goBack();
    await get('#ex1-pills-2').waitFor();
    await get('#inscricoes-evento').selectOption('70020');
    await page.waitForURL(base+'?cod_evento=70020#ex1-pills-2');
    assert.equal(await selected(),'ex1-tab-2');
}
(async()=>{
    const browser=await chromium.launch({channel:'chrome'});
    try{
        for(const width of [320,390,768,1440,2160]){
            const page=await browser.newPage({viewport:{width,height:860}});
            await page.route('**/*',serve);
            for(const state of states)await test(page,state,width);
            await page.close();
        }
        const page=await browser.newPage({javaScriptEnabled:false});
        await page.route('**/*',serve);
        await page.goto(base+'?state=account');
        assert.equal(await page.locator('.rp-insc-report:visible').count(),3);
        assert.ok(await page.getByRole('button',{name:'Consultar'}).isVisible());
        console.log('PASS 35 states and no-script fallback');
    }finally{await browser.close();}
})().catch(e=>{console.error(e);process.exitCode=1});
