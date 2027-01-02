// Run after NoticeRender inside a private temporary directory. All markup and CSS are local.
const { chromium } = require('playwright');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const dir = process.argv[2];
const root = process.argv[3] || '.';
const token = 'event-notice-' + process.pid + '-' + Date.now();
const css = ['assets/css/mdb.min.css','assets/css/business-ui.css','assets/css/business-theme.css','eventos/assets/runpro-editor.css']
    .map(p => fs.readFileSync(path.join(root,p),'utf8')).join('\n');
let server;
let browser;
let closing;
async function close() {
    if (!closing) closing = (async()=>{
        try { if (browser) await browser.close(); }
        finally {
            if (server) {
                const proc = server.process();
                await server.close();
                assert(proc.exitCode!==null || proc.signalCode!==null, 'test browser still running');
                console.log('closed', token, proc.pid);
            }
        }
    })();
    return closing;
}
for (const sig of ['SIGINT','SIGTERM','SIGHUP']) process.once(sig, async()=>{ await close();process.exit(1); });
async function run(){
    try {
        server = await chromium.launchServer({headless:true,channel:'chrome',args:['--rr-test-session='+token]});
        console.log('created',token,server.process().pid,new Date().toISOString());
        browser = await chromium.connect(server.wsEndpoint());
        let cases=0;
        for(const state of ['confirmed','pending','draft','expired','blocked']) {
            const page=await browser.newPage({locale:'pt-BR'});
            await page.route('**/*', r=>r.abort());
            const markup=fs.readFileSync(path.join(dir,state+'.html'),'utf8');
            await page.setContent('<!doctype html><html lang="pt-BR" data-mdb-theme="light"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><style>'+css+'</style></head><body class="business-body"><main class="rp-events rp-editor container p-3"><h1>Corrida da Lagoa</h1><div id="ex1-content" class="card"><div class="card-header">Percurso de 10 km</div><div class="card-body">'+markup+'</div></div></main></body></html>');
            await page.locator('summary').first().click();
            assert.equal(await page.locator('[name=notice_csrf]').count(),1);
            assert.equal(await page.locator('form').count(),1);
            if (state!=='blocked') {
                assert.equal(await page.locator('[name=notice_status]').inputValue(),state==='pending'||state==='draft'?'pending':'confirmed');
                assert.equal(await page.locator('form').evaluate(f=>f.checkValidity()),false);
                await page.locator('[name=notice_checked]').check();
                if (state!=='draft') assert.equal(await page.locator('form').evaluate(f=>f.checkValidity()),true);
            }
            if (state!=='draft') {
                await page.locator('details details summary').click();
                assert.equal(await page.locator('[value=withdraw]').isVisible(),true);
            }
            for(const theme of ['light','dark']) for(const width of [320,390,768,1440]) {
                await page.evaluate(t=>document.documentElement.dataset.mdbTheme=t,theme);
                await page.setViewportSize({width,height:864});
                const size=await page.evaluate(()=>document.documentElement.scrollWidth);
                assert.ok(size<=width+1, state+' width '+width+' rendered '+size);
                if (state==='confirmed' && ((width===390 && theme==='light') || (width===1440 && theme==='dark'))) {
                    await page.screenshot({path:path.join(dir,'comunicado-'+width+'.png'),fullPage:true,animations:'disabled'});
                }
                ++cases;
            }
            await page.close();
        }
        console.log('Business notice UI PASS',cases,'cases');
    } finally {await close();}
}
run().catch(e=>{console.error(e);process.exitCode=1;});
