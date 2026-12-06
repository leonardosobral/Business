// Optional integration test: generate both views with RunProSwitchPreview.java,
// then SWITCH_FIXTURE=/tmp/switch-test node --test _codex/tests/runpro-switch.test.cjs.
const {test} = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const dir = process.env.SWITCH_FIXTURE;
const html = (state,version) => fs.readFileSync(path.join(dir,version,state+'.html'),'utf8');

async function serve(route){
    const req = route.request();
    const url = new URL(req.url());
    if (req.method() !== 'GET') return route.abort();
    if (url.hostname !== 'localhost') {
        if(process.env.SWITCH_FONTS && url.hostname==='use.fontawesome.com') return route.continue();
        return route.abort();
    }
    if(url.pathname.endsWith('.html')) return route.fulfill({contentType:'text/html; charset=utf-8',body:html(path.basename(url.pathname,'.html'),'new')});
    if(url.pathname==='/sample-logo.svg') return route.fulfill({contentType:'image/svg+xml',
        body:'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 40 40"><path fill="#181818" d="M3 28L12 11h7l-9 17zm11 0 9-17h7l-9 17z"/><path fill="#f4b120" d="M25 28l9-17h4l-9 17z"/></svg>'});
    if(/^\/(assets|lib)\//.test(url.pathname)){
        for(const source of [process.env.SWITCH_ROOT,process.cwd()].filter(Boolean)){
            const file=path.join(source,url.pathname);
            if (fs.existsSync(file)) return route.fulfill({path:file});
        }
    }
    return route.abort();
}

function contracts(markup){
    const page=new DOMParser().parseFromString(markup,'text/html');
    return Array.from(page.forms,form=>({
        method:form.method,action:form.getAttribute('action'),
        values:Array.from(form.querySelectorAll('input[type="hidden"]'),e=>[e.name,e.value]).sort(),
        submit:Array.from(form.querySelectorAll('[type="submit"]'),e=>e.disabled),
        logos:Array.from(form.querySelectorAll('img'),e=>e.getAttribute('src'))
    }));
}

const selector='form[action="/selecionar-conta/"]';
async function check(p,state,width){
    const modal=p.locator('#businessAccountContextModal');
    const open=p.locator('[data-business-account-modal-open]');
    const page=state.startsWith('access');
    const required=state.startsWith('required');
    await p.goto('http://localhost/'+state+'.html');
    if(!page){
        if(!required) {
            assert.equal(await modal.isVisible(),false);
            await open.click();
        }
        await p.locator('#businessAccountContextModal.show').waitFor();
    }
    const picker=p.locator('[data-account-picker]');
    await picker.waitFor();
    await p.evaluate(()=>document.fonts.ready);
    const photo=async label=>{
        if([390,1440].includes(width)) await p.screenshot({path:path.join(dir,state+'-'+width+label+'.png'),animations:'disabled'});
    };
    await photo('');
    assert.equal(await p.evaluate(()=>document.documentElement.scrollWidth),width);
    const overflow=await picker.locator('form,button,input[type="search"],a').evaluateAll(nodes=>
        nodes.filter(n=>n.getClientRects().length && (n.getBoundingClientRect().x < -1
            || n.getBoundingClientRect().right>window.innerWidth+1 || (n.type!=='search' && n.scrollWidth>n.clientWidth+2)))
        .map(n=>n.outerHTML.slice(0,120)));
    assert.deepEqual(overflow,[]);
    if(!page && !required) {
        const edge=await modal.locator('.modal-header').evaluate(h=>
            h.getBoundingClientRect().right-h.querySelector('.btn-close').getBoundingClientRect().right);
        assert.ok(edge<55, 'close button offset '+edge);
    }
    if(state==='requiredEmpty') await modal.locator('a[href="/logout.cfm"]').waitFor();
    if(state==='accessInvalid') await p.locator('[role=alert]').first().waitFor();
    if(state==='accessSupport') await p.locator('.business-support-banner').waitFor();

    const count=await p.locator(selector).count();
    const rendered=()=>p.locator(selector+':visible').count();
    const search=picker.locator('[type=search]');
    assert.equal(await search.isVisible(),count>=5);
    assert.equal(await rendered(),count);
    assert.equal(await picker.locator('img[src="/missing-logo.svg"]:visible').count(),0);
    if(page){
        assert.equal(await p.locator('a[href="/"]').count(),count>=5 && state!=='accessInvalid'?1:0);
        assert.equal(await p.locator('a[href="/logout.cfm"]').count(),1);
    }
    if(page && count>=5){
        const current=p.locator(selector).filter({hasText:/em uso/i});
        assert.equal(await current.count(),state==='accessInvalid'?0:1);
        if(state!=='accessInvalid')
            assert.equal(await current.locator('input[name="accessMode" i]').inputValue(),
                ['accessGlobal','accessDirect'].includes(state)?'DIRECT':'DELEGATED');
    }
    if(count>=5){
        const clear=picker.locator('[data-picker-clear]');
        const counter=picker.locator('[data-picker-count]');
        const empty=picker.locator('[data-picker-empty]');
        const filter=mode=>picker.locator('[data-picker-mode="'+mode+'"]');
        await search.fill('sao jose');
        await search.press('Enter');
        assert.equal(await rendered(),1);
        assert.equal(await counter.textContent(),'1 de '+count+' acessos');
        await search.fill('ausente123');
        await empty.waitFor();
        assert.equal(await rendered(),0);
        await clear.click();
        assert.equal(await rendered(),count);
        assert.equal(await search.evaluate(e=>e===document.activeElement),true);
        if(state==='accessDirect') assert.equal(await picker.locator('[data-picker-modes]').isVisible(),false);
        else if(page){
            assert.equal(await filter('INTERNAL_SIMULATION').isVisible(),state==='accessAdmin');
            await filter('DELEGATED').click();
            assert.equal(await rendered(),2);
            await search.fill('sao jose');
            assert.equal(await rendered(),0);
            await clear.click();
            assert.equal(await rendered(),2);
            await filter('').click();
            assert.equal(await rendered(),count);
        }
    }
    if(count){
        // Exercise the browser's real submit event and cancel it locally.
        await p.evaluate(()=>document.addEventListener('submit',e=>{
            e.preventDefault();
            window.testSubmission=Array.from(new FormData(e.target)).sort();
        },{capture:true,once:true}));
        const button=p.locator(selector+' button[type=submit]:enabled').last();
        const expected=await button.evaluate(b=>Array.from(new FormData(b.form)).sort());
        await button.click();
        assert.deepEqual(await p.evaluate(()=>window.testSubmission),expected);
    }
    if(!page){
        if(count>=5) await search.fill('jose');
        await modal.focus();
        await p.keyboard.press('Escape');
        if(required){
            assert.equal(await modal.getAttribute('data-mdb-backdrop'),'static');
            assert.equal(await modal.getAttribute('data-mdb-keyboard'),'false');
            assert.equal(await modal.locator('[data-mdb-dismiss=modal]').count(),0);
            await p.mouse.click(2,2);
            assert.equal(await p.locator('#businessAccountContextModal.show').count(),1);
        } else {
            await modal.waitFor({state:'hidden'});
            await p.waitForFunction(()=>document.activeElement.hasAttribute('data-business-account-modal-open'));
            await open.click();
            await p.locator('#businessAccountContextModal.show').waitFor();
            assert.equal(await rendered(),count);
            if(count>=5) assert.equal(await search.inputValue(),'');
            await modal.locator('[data-mdb-dismiss=modal]').last().click();
            await modal.waitFor({state:'hidden'});
        }
    }
}

test('RunPro account picker', {skip:!dir},async t=>{
    const browser=await require('playwright').chromium.launch({channel:'chrome'});
    t.after(()=>browser.close());
    const comparator=await browser.newPage();
    for(const file of fs.readdirSync(path.join(dir,'old')).filter(s=>s.endsWith('.html'))){
        const state=path.basename(file,'.html');
        await t.test('forms '+state,async()=>{
            const before=await comparator.evaluate(contracts,html(state,'old'));
            const after=await comparator.evaluate(contracts,html(state,'new'));
            assert.deepEqual(after,before);
            if(state==='requiredUnsafe'||state==='requiredLoop')
                assert.equal(Object.fromEntries(after[0].values).business_account_context_redirect,'/');
            if(state==='required')
                assert.equal(Object.fromEntries(after[0].values).business_account_context_redirect,'/eventos/?prova=12&ano=2027');
            if(state==='optional')
                assert.equal(Object.fromEntries(after[0].values).business_account_context_redirect,'/eventos/index.cfm?nome=prova%20A&ano=2027');
        });
    }
    await comparator.close();
    for(const [width,height] of [[390,844],[1440,900],[320,640],[844,390]]){
        const p=await browser.newPage({viewport:{width,height},hasTouch:width<1000,reducedMotion:'reduce'});
        p.setDefaultTimeout(2500);
        await p.route('**/*',serve);
        const errors=[];
        p.on('pageerror',e=>errors.push(e.message));
        p.on('request',r=>{if(r.method()!=='GET') errors.push(r.method()+' '+r.url());});
        const states=[390,1440].includes(width)
            ? 'access accessAdmin accessDirect accessGlobal accessInvalid accessSupport accessEmpty accessSingle required optional admin simulated shortModal requiredEmpty emptyModal'
            : 'accessLong longModal required admin';
        for(const state of states.split(' ')){
            await t.test(width+' '+state,async()=>{
                errors.length=0;
                await check(p,state,width);
                assert.deepEqual(errors,[]);
            });
        }
        await p.close();
    }
});
