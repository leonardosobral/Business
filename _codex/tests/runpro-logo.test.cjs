// LOGO_TEST=1 node --test _codex/tests/runpro-logo.test.cjs for offline Chrome checks.
const {test} = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const root = path.resolve(__dirname, '../..');
const read = name => fs.readFileSync(path.join(root, name), 'utf8');
const compact = read('lib/images/business-compact.svg');

test('Both Business marks preserve their curves, contrast and matching stripes', () => {
    for (const file of ['business','business-compact']) {
        const dark = read('lib/images/'+file+'.svg');
        assert.match(dark, /<title>Road Runners Business<\/title>/);
        assert.equal(read('lib/images/'+file+'-light.svg'), dark.replaceAll('fill="#ffffff"', 'fill="#333333"'));
        const stripes = dark.split('<g fill="#f4b120">')[1].split('</g>')[0].trim().split('\n');
        assert.equal(stripes.length, 2);
        assert.notEqual(stripes[0],stripes[1]);
        assert.equal(...stripes.map(line=>line.replace(/translate\([\d.]+,/, 'translate(0,')));
    }
});

test('Business switches without a plate, geometry changes or lost alt text', {skip: !process.env.LOGO_TEST}, async t => {
    const {chromium} = require('playwright');
    const {PNG} = require('pngjs');
    const browser = await chromium.launch({channel:'chrome'});
    t.after(() => browser.close());
    const page = await browser.newPage({colorScheme:'light',viewport:{width:390,height:844}});
    const logo = read('home.cfm').match(/<img class="business-wordmark" [^>]+>/)[0];
    const small = read('selecionar-conta/index.cfm').match(/<img class="business-wordmark-compact" [^>]+>/)[0];
    const header = '<header class="site-header"><a class="brand">'+logo+'</a></header>';
    const inviteCss = read('convites/home.cfm').split('<style>')[1].split('</style>')[0]
        .replace(/<cfoutput>.*?<\/cfoutput>/,read('assets/css/runpro-stripes.css'));
    const html = '<!doctype html><html data-mdb-theme="dark"><meta name="viewport" content="width=device-width">'+
        '<link rel="stylesheet" href="/assets/css/business-theme.css"><script src="/assets/js/business-theme.js"></script>'+
        '<body class="business-body"><div class="business-theme-profile"><span data-business-theme-slot></span></div>'+header+
        '<div class="login-dialog">'+logo+'</div><div class="business-shell-header">'+logo+'</div>'+
        '<div class="runpro-picker">'+small+'</div><header class="reports-bar">'+logo+'</header>'+
        '<a class="report-brand">'+small+'</a><footer>'+logo+'</footer>';
    const invite = '<!doctype html><html data-mdb-theme="dark"><style>'+inviteCss+'</style><body>'+
        '<main><header class="rp-access-intro runpro-stripes">'+compact+'</header></main>';
    await page.route('**/*', route => {
        const url = new URL(route.request().url());
        if (url.hostname!=='localhost') return route.abort();
        if (url.pathname==='/' || url.pathname==='/convites/') {
            return route.fulfill({contentType:'text/html',body:url.pathname==='/' ? html : invite});
        }
        if (!/^\/(assets|lib)\//.test(url.pathname)) return route.abort();
        return route.fulfill({path:path.join(root,url.pathname)});
    });
    await page.goto('http://localhost/');
    const images = page.getByRole('img',{name:'Road Runners Business'});
    const sizes = () => images.evaluateAll(items=>items.map(el=>[el.offsetWidth,el.offsetHeight]));
    const initial = await sizes();
    assert.equal(initial.length,7);
    for (const mode of ['dark','light','dark']) {
        await page.locator('[data-business-mode="'+mode+'"]').click();
        assert.deepEqual(await sizes(),initial);
        for (const img of await images.all()) {
            const style = await img.evaluate(el=>{
                const s = getComputedStyle(el);
                return [s.backgroundColor,s.boxShadow,s.content];
            });
            assert.deepEqual(style.slice(0,2),['rgba(0, 0, 0, 0)','none']);
            assert.equal(style[2].includes('-light.svg'),mode==='light');
        }
        const {data} = PNG.sync.read(await images.first().screenshot());
        let letters=0, yellow=0;
        const ink = mode==='light' ? 51 : 255;
        for(let i=0;i<data.length;i+=4){
            if(data[i]===ink && data[i+1]===ink && data[i+2]===ink) letters++;
            if(data[i]===244 && data[i+1]===177 && data[i+2]===32) yellow++;
        }
        assert.ok(letters>250 && yellow>40,mode+' lettering and yellow stripes');
    }
    await page.emulateMedia({media:'print'});
    assert.match(await images.first().evaluate(img=>getComputedStyle(img).content),/business-light\.svg/);
    await page.emulateMedia({media:'screen'});
    await page.goto('http://localhost/convites/');
    const fill = selector => page.locator('svg [fill="'+selector+'"]').first().evaluate(el=>getComputedStyle(el).fill);
    assert.equal(await fill('#ffffff'),'rgb(255, 255, 255)');
    await page.evaluate(() => { document.documentElement.dataset.mdbTheme = 'light'; });
    assert.equal(await fill('#ffffff'),'rgb(51, 51, 51)');
    assert.equal(await fill('#f4b120'),'rgb(244, 177, 32)');
});
