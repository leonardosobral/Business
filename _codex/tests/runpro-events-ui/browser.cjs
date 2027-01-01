const { readLayout, assertLayout } = require('../runpro-main-width/layout.cjs');
// From the repo root with Chrome and Playwright installed:
// node _codex/tests/runpro-events-ui/browser.cjs /tmp/events-preview [320 390 768 1440]
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { chromium } = require("playwright");
const dir = process.argv[2];
const widths = process.argv.length > 3 ? process.argv.slice(3).map(Number) : [320,390,768,1440,2160];
const states = "owner viewer delegated global first firstViewer pending results filtered longName many globalMany all future unavailable notice".split(" ");

async function serve(route){
    const req=route.request(), u=new URL(req.url());
    if(req.method()!=="GET" || u.hostname!=="events.test") return route.abort();
    if(u.pathname==="/eventos/" && states.includes(u.searchParams.get("fixture")))
        return route.fulfill({contentType:"text/html;charset=utf-8",path:path.join(dir,u.searchParams.get("fixture")+".html")});
    if(/^\/(eventos\/)?assets\//.test(u.pathname) && fs.existsSync("."+u.pathname))
        return route.fulfill({path:"."+u.pathname});
    return route.abort();
}
async function fits(page){
    const problems=await page.evaluate(()=>{
        const issues=[];
        if(document.documentElement.scrollWidth>innerWidth+1) issues.push("document wider than viewport");
        for(const item of document.querySelectorAll(".rp-events :is(input,select,button,a,table)")){
            if(!item.checkVisibility() || !item.offsetWidth)continue;
            const box=item.getBoundingClientRect();
            if(box.left < -1 || box.right>innerWidth+1)issues.push([item.tagName,item.name||item.className,Math.round(box.right)]);
        }
        return issues.slice(0,3);
    });
    assert.deepEqual(problems,[]);
}
async function check(page,state,width){
    const get=sel=>page.locator(sel);
    const base="https://events.test/eventos/?fixture="+state;
    await page.goto(base);
    assertLayout(await page.evaluate(readLayout), state+' '+width);
    assert.equal(await get(".rp-events h1").textContent(),"Eventos");
    await fits(page);
    const stripe=await get(".runpro-stripes").evaluate(el=>{
        const style=getComputedStyle(el,"::before");
        return [style.backgroundImage,parseFloat(style.width),parseFloat(style.height)];
    });
    assert.match(stripe[0],/^linear-gradient\(106deg/);
    assert.ok(stripe[1] >= 180 && stripe[2]<=2*stripe[1]+1);
    assert.equal(await get('a[href^="javascript:"]').count(),0);
    const limited=["viewer","delegated","firstViewer"].includes(state);
    const first=["first","firstViewer","pending"].includes(state);
    const admin=state.startsWith("global");
    assert.equal(await get('.rp-events-hero a[href*="id_evento=0"]').count(),admin?1:0);
    assert.equal(await get(".rp-events-primary").count(),limited || state==="unavailable"?0:1);
    assert.equal(await get("#primeiro-evento").count(),first?1:0);
    assert.equal(await get(".rp-events-tabs").count(),limited?0:1);
    const list=get("#eventos-vinculados"), requests=get("#rp-event-requests");
    const mainTab=get("#rp-events-list-tab"),requestTab=get("#rp-events-requests-tab");
    const autoRequest=["results","notice"].includes(state);
    assert.equal(await list.isVisible(),!autoRequest);
    if(autoRequest) await mainTab.click();
    if(!first){
        const count=({many:80,all:81,globalMany:150,filtered:0})[state]??2;
        assert.equal(await get("#tblEventos tbody tr").count(),count);
        assert.ok(await get(".rp-event-filters").isVisible());
        const period=get('#rp-event-period');
        const expectedPeriod=({all:'',filtered:'2026'})[state] ?? '2027';
        assert.equal(await period.inputValue(),expectedPeriod);
        assert.equal(await period.locator('option[value=""]').textContent(),'Todos');
        assert.equal(await period.locator('option[value="2027"]').textContent(),'2027');
        const clearFilters=page.getByRole('link',{name:'Limpar filtros',exact:true});
        assert.equal(await clearFilters.getAttribute('href'),'/eventos/');
        if(count){
            const editor=new URL(await get('.rp-event-name').first().getAttribute('href'),base);
            assert.equal(editor.searchParams.get('periodo'),expectedPeriod);
            const style=await get("#tblEventos tbody tr").first().evaluate(tr=>getComputedStyle(tr).display);
            if(width<=390){
                assert.notEqual(style,"table-row");
                assert.ok(await get(".rp-event-label").first().isVisible(),"Missing card label");
            }
            if(width>=1440) assert.equal(style,"table-row");
            assert.equal(await get("#tblEventos thead th").count(),["future","globalMany"].includes(state)?4:5);
        }
        if(state==="global"){
            assert.deepEqual(await get(".rp-event-stats dd").allTextContents(),["50,0%","100,0%","50,0%","50,0%"]);
        }
        if(state==="globalMany"){
            assert.equal(await get(".rp-event-stats dd").last().textContent(),"100,0%");
        }
        if(state==="owner"){
            assert.deepEqual(await get(".rp-events-guide dd").allTextContents(),["2","1","1","1"]);
        }
        if(state==="many"){
            const params=await get(".rp-event-filters").evaluate(f=>Object.fromEntries(new FormData(f)));
            assert.equal(params.busca,'Prova & "teste"');
            for(const target of [get(".rp-event-name").first(),get('a[href*="mostrar=todos"]').first()]){
                const u=new URL(await target.getAttribute("href"),base);
                for(const [name,value] of Object.entries(params))if(value) assert.equal(u.searchParams.get(name),value,name);
            }
        }
    }
    if([390,1440].includes(width) && ["owner","global","first","longName"].includes(state))
        await page.screenshot({path:path.join(dir,state+"-"+width+".png"),fullPage:true});
    if(["owner","longName","delegated"].includes(state)){
        const summary=get(".rp-events-guide > summary");
        await summary.press("Enter");
        assert.equal(await get(".rp-events-guide dt").count(),4);
        assert.ok(await get(".rp-events-guide dt").first().isVisible());
        await fits(page);
        await summary.press("Enter");
    }
    if(first && !limited){
        await get(".rp-events-primary").click();
        assert.ok(await get("#rp-first-event").isVisible());
        assert.equal(await page.evaluate(()=>document.activeElement.id),"rp-first-event");
    }
    if(limited){
        assert.equal(await get("[name=evento_solicitacao_action],[name=evento_referencia]").count(),0);
        return;
    }
    await mainTab.focus();
    await page.keyboard.press("ArrowRight");
    assert.equal(await requestTab.getAttribute("aria-selected"),"true");
    assert.ok(await requests.isVisible());
    assert.equal(await list.isVisible(),false);
    await fits(page);
    if(state==="global" || state==="results"){
        const forms=get('form[method=post]');
        assert.equal(await forms.count(),admin?1:3);
        const form=forms.first(), fields=await form.evaluate(f=>Object.fromEntries(new FormData(f)));
        assert.equal(fields.business_account_access_csrf,"fixture&token");
        if(admin){
            assert.equal(fields.event_request_version,"91");
            assert.equal(fields.event_link_version,"0");
            assert.equal(fields.id_solicitacao,"81");
            assert.ok(await form.locator('button[value=aprovar]').isVisible());
            assert.ok(await form.locator('button[value=negar]').isVisible());
        }else{
            if(width<=390) assert.equal(await form.evaluate(f=>getComputedStyle(f.closest("td")).display),"block");
            assert.equal(fields.evento_solicitacao_action,"solicitar");
            assert.equal(fields.event_previous_request,"0");
            assert.equal(fields.id_conta_solicitacao,"12");
            assert.equal(fields.id_evento,"81");
            assert.equal(await forms.locator("button:disabled").count(),2);
        }
        if([390,1440].includes(width))await page.screenshot({path:path.join(dir,state+"-requests-"+width+".png"),fullPage:true});
    }
    await requestTab.press("Home");
    assert.ok(await list.isVisible());
    if(["owner","first"].includes(state)){
        await page.goto(base+"#event-request-panel");
        await requests.waitFor({state:"visible"});
        await page.reload();
        assert.ok(await requests.isVisible());
        await page.goto(base+(first?"#primeiro-evento":"#eventos-vinculados"));
        await list.waitFor({state:"visible"});
        await page.goBack();
        await requests.waitFor({state:"visible"});
    }
}

(async()=>{
    const browser=await chromium.launch({channel:"chrome"});
    let passed=0;
    try{
        for(const width of widths){
            const page=await browser.newPage({viewport:{width,height:900},reducedMotion:"reduce"});
            page.setDefaultTimeout(2500);
            await page.route("**/*",serve);
            let errors=[];
            page.on("pageerror",error=>errors.push(error.message));
            for(const state of states){
                errors=[];
                try{
                    await check(page,state,width);
                    assert.deepEqual(errors,[]);
                    passed++;
                }catch(error){
                    console.log(width,state,error.message,error.stack?.match(/at check[^\n]*/)?.[0]);
                    process.exitCode=1;
                }
            }
            await page.close();
        }
        const fallback=await browser.newPage({javaScriptEnabled:false});
        await fallback.route("**/*",serve);
        await fallback.goto("https://events.test/eventos/?fixture=owner#event-request-panel");
        assert.ok(await fallback.locator("#eventos-vinculados").isVisible());
        assert.ok(await fallback.locator("#event-request-panel").isVisible());
        await fallback.close();
        console.log("No JavaScript fallback verified");
        console.log(passed,"passed out of",widths.length*states.length);
    }finally{await browser.close();}
})().catch(e=>{console.error(e);process.exitCode=1});
