// Run with STRIPES_TEST=1 node --test _codex/tests/runpro-stripes.test.cjs.
// Requires Chrome, Playwright and pngjs. No network access or real accounts.
const {test} = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');
const fs = require('node:fs');

const surfaces = [
    ['home', 'runpro-public', '', 'hero', 'after'],
    ['registration', 'runpro-public runpro-registration', '', 'hero cadastro-main', 'after'],
    ['delegation', 'runpro-public runpro-home-delegated', '', 'hero delegated-context', 'after'],
    ['pending', 'runpro-pending', 'pending-workspace', 'pending-workspace-header'],
    ['admin', 'admin-suite admin-dashboard runpro-home-admin', 'business-global-dashboard admin-suite-page', 'admin-suite-header'],
    ['account', 'runpro-home-account', 'business-account-dashboard', 'account-hero'],
    ['selection', 'runpro-account-picker', 'runpro-picker-page runpro-picker', 'picker-intro'],
    ['switch', 'runpro-account-picker', 'runpro-picker business-account-modal', 'modal-header picker-intro'],
    ['team', 'runpro-team', 'accounts-page', 'accounts-client-hero'],
    ['directory', 'runpro-team', 'accounts-page', 'business-page-header'],
    ['detail', 'runpro-team', 'accounts-page', 'accounts-management-header']
];

// Difference two renders of the same box to isolate just its decorative layer.
// Inspect every painted scanline, including the ends where lateral clipping occurs.
function measure(painted, base) {
    const {width,height} = painted;
    assert.equal(base.width,width);
    assert.equal(base.height,height);
    const rows=[];
    for(let y=0;y<height;y++){
        const edges=[];
        let active=false;
        for(let x=0;x<width;x++){
            const i=4*(y*width+x);
            // Yellow raises red and green over charcoal, but lowers blue over white.
            // Measure the red/blue separation relative to the same unpainted pixel.
            const gold=(painted.data[i]-painted.data[i+2])-(base.data[i]-base.data[i+2])>8;
            if(gold!==active) edges.push(x);
            active=gold;
        }
        if(active) edges.push(width);
        if(edges.length) rows.push({y,edges});
    }
    assert.ok(rows.length>=28,'No measurable diagonal pair');
    const theta=Math.PI*16/180;
    const start=rows[0];
    assert.equal(rows.length,rows.at(-1).y-start.y+1,'Interrupted stripes');
    for(const {y,edges} of rows){
        const diagnostic='row '+y+' edges ['+edges+']';
        assert.equal(edges.length,4,'Two stripes expected at '+diagnostic);
        assert.ok(edges[0]>0 && edges[3]<width,'Stripes must end together, clear of the sides at '+diagnostic);
        assert.ok(Math.abs((edges[2]-edges[1])*Math.cos(theta)-14)<=1,'Gap should be 14px at '+diagnostic);
        const lengths=[edges[1]-edges[0],edges[3]-edges[2]];
        assert.ok(Math.abs(lengths[0]-lengths[1])<=1,'Unequal widths at '+diagnostic);
        for(const length of lengths)
            assert.ok(Math.abs(length*Math.cos(theta)-15)<=1,'Perpendicular width should be 15px at '+diagnostic);
        for(let k=0;k<4;k++){
            const expected=start.edges[k]-(y-start.y)*Math.tan(theta);
            assert.ok(Math.abs(edges[k]-expected)<=1.2,'Expected a straight 16-degree slant from vertical at '+diagnostic);
        }
    }
}

test('RunPro diagonal geometry',{skip:!process.env.STRIPES_TEST},async t=>{
    const {PNG}=require('pngjs');
    const browser=await require('playwright').chromium.launch({channel:'chrome'});
    t.after(()=>browser.close());
    const page=await browser.newPage({deviceScaleFactor:1});
    let fixture;
    await page.route('**/*',route=>{
        const {pathname,hostname}=new URL(route.request().url());
        if(hostname!=='localhost') return route.abort();
        if(pathname==='/')return route.fulfill({contentType:'text/html; charset=utf-8',body:fixture});
        if(pathname.startsWith('/assets/')){
            const file=path.join(process.cwd(),pathname);
            if(fs.existsSync(file)) return route.fulfill({path:file});
        }
        return route.abort();
    });

    for(const [name,sheets,container,classes,pseudo='before'] of surfaces){
        const urls=(pseudo==='before' ? 'mdb.min business-theme '+sheets : sheets+' business-theme').split(' ');
        fixture='<!doctype html><html data-mdb-theme="dark"><meta name="viewport" content="width=device-width,initial-scale=1">'+
            urls.map(s=>'<link rel="stylesheet" href="/assets/css/'+s+'.css">').join('')+
            '<style>body{margin:0} [data-box]>h1{visibility:hidden}</style>'+
            '<body><div class="'+container+'">'+(name==='detail'?'<div class="accounts-detail-modal">':'')+
            '<header data-box class="'+classes+'"'+(name==='home'?' id="inicio"':'')+'><h1>RunPro</h1></header></div>';
        await page.goto('http://localhost/');
        const box=page.locator('[data-box]');
        for(const theme of ['dark','light']) for(const [screen,width,lines] of [[320,250,1],[390,350,28],[1440,1100,2],[1440,780,28]]){
            await t.test(name+' '+theme+' '+screen+'px, '+lines+' lines',async()=>{
                await page.evaluate(theme=>document.documentElement.dataset.mdbTheme=theme, theme);
                await page.setViewportSize({width:screen,height:844});
                await box.evaluate((el,{width,lines})=>{
                    el.style.width=width+'px';
                    const title=el.querySelector('h1');
                    title.style.cssText='font-size:36px;line-height:40px;margin:0';
                    title.innerHTML=Array(lines).fill('RunPro').join('<br>');
                },{width,lines});
                await page.evaluate(()=>document.fonts.ready);
                const result=await box.evaluate((el,pseudo)=>{
                    const style=getComputedStyle(el,'::'+pseudo);
                    return {layer:style.backgroundImage,events:style.pointerEvents,background:getComputedStyle(el).backgroundImage};
                },pseudo);
                assert.match(result.layer,/106deg/);
                assert.equal(result.events,'none');
                assert.doesNotMatch(result.background,/106deg/,'No old pair behind the pseudo-element');
                const painted=PNG.sync.read(await box.screenshot({animations:'disabled'}));
                const base=PNG.sync.read(await box.screenshot({animations:'disabled',style:'[data-box]::'+pseudo+' { visibility:hidden!important }'}));
                measure(painted,base);
            });
        }
    }
});
