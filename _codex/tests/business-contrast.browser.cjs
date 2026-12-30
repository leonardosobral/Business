// From the repository root with Playwright and Chrome:
// node _codex/tests/business-contrast.browser.cjs
const assert = require('node:assert/strict');
const fs = require('node:fs');
const {chromium} = require('playwright');

const palette = ['primary', 'warning', 'secondary', 'success', 'info', 'danger', 'light', 'dark'];
const styles = ['mdb.min', 'style', 'cores_admin', 'business-theme', 'business-shell', 'runpro-interior'];
const buttons = [...palette, ...palette.map(name => 'outline-' + name), 'link'].map(name =>
    '<button class="btn btn-' + name + '">Ação</button><button disabled class="btn btn-' + name + '">Indisponível</button>').join('');
const labels = palette.flatMap(name => ['badge-', 'bg-', 'text-bg-'].map(prefix =>
    '<span class="badge ' + prefix + name + '">Status</span>')).join('');
const fixture = `<!doctype html><html lang="pt-BR" data-mdb-theme="light"><head>
${styles.map(name => '<link rel="stylesheet" href="/assets/css/' + name + '.css">').join('')}
<style>* { transition:none!important; animation:none!important }
.dropdown-menu.show { position:static } .modal-content { width:100% }</style></head>
<body class="business-body"><div class="rp-interior-style"></div><main class="rp-interior">
<section class="business-page"><div class="business-panel">
<label class="form-label" for="find">Buscar</label><input id="find" class="form-control" placeholder="Nome">
<small class="form-text">Informe o nome</small><code>chave</code>
<a href="#item" class="link-light">Percurso</a>
<nav class="nav nav-tabs"><a href="#item" class="nav-link">Histórico</a><a href="#item" class="nav-link active">Atual</a></nav>
<nav class="nav nav-pills"><a href="#item" class="nav-link">Histórico</a><a href="#item" class="nav-link active">Atual</a></nav>
<div class="alert alert-info">Aviso <a href="#item">Detalhes</a></div>
${buttons}${labels}</div></section></main>
<div class="dropdown-menu show"><h6 class="dropdown-header">Conta</h6>
<a class="dropdown-item" href="#item">Perfil</a><a class="dropdown-item active" href="#item">Preferências</a></div>
<div class="modal-content" role="dialog"><div class="modal-body">
<p>Confirmar <a href="#item">Troca de conta</a></p>
<label class="form-label">Conta</label><select class="form-select"><option>Cliente</option></select>
${buttons}</div></div></body></html>`;

// Composite foreground and translucent backgrounds, then compare relative luminance.
function measure(element, pseudo) {
    function channels(value) {
        const values = value.match(/[\d.]+/g).map(Number);
        if (value.startsWith('color(srgb ')) {
            for (let i=0; i<3; i++) values[i] *= 255;
        } else {
            if (!value.startsWith('rgb')) throw new Error('Unsupported colour ' + value);
        }
        return values;
    }
    function over([r,g,b,a=1], backdrop, opacity=1) {
        return [r,g,b].map((v,i) => backdrop[i] + (v-backdrop[i])*a*opacity);
    }
    function lum(color) {
        return color.reduce((l,v,i) => {
            const c = v/255;
            return l + [.2126,.7152,.0722][i]*(c <= .04045 ? c/12.92 : ((c+.055)/1.055)**2.4);
        },0);
    }
    const style = getComputedStyle(element,pseudo);
    let fg = channels(style.color), bg = [0,0,0,0];
    // Build two pixels with and without the glyph, applying group opacity from the inside out.
    function flatten(node, ink) {
        if (!node) return over(ink,[255,255,255]);
        const s = getComputedStyle(node);
        const [r,g,b,a=1] = channels(s.backgroundColor);
        const alpha = ink[3] ?? 1;
        const combined = alpha + a*(1-alpha);
        const rgb = [r,g,b].map((v,i) => combined ? (ink[i]*alpha+v*a*(1-alpha))/combined : 0);
        return flatten(node.parentElement,[...rgb,combined*Number(s.opacity)]);
    }
    if (pseudo) fg[3] = (fg[3] ?? 1)*Number(style.opacity);
    fg = flatten(element,fg);
    bg = flatten(element,bg);
    const a = lum(fg)+.05, b = lum(bg)+.05;
    return {name:element.className || element.textContent.trim(), ratio:Math.max(a/b,b/a),
        fg:fg.map(Math.round),bg:bg.map(Math.round)};
}

(async () => {
    const browser = await chromium.launch({channel:'chrome', headless:true});
    try {
        const page = await browser.newPage({serviceWorkers:'block', viewport:{width:1280,height:1000}});
        await page.route('**/*', route => {
            const url = new URL(route.request().url());
            if (url.origin !== 'https://fixture.test') return route.abort();
            if (url.pathname === '/') return route.fulfill({contentType:'text/html', body:fixture});
            if (!/^\/assets\/css\/[\w.-]+\.css$/.test(url.pathname)) return route.abort();
            return route.fulfill({contentType:'text/css',body:fs.readFileSync('.'+url.pathname)});
        });
        await page.goto('https://fixture.test/');
        const failures = [];
        let count = 0;
        async function check(item, state, pseudo) {
            const result = await item.evaluate(measure, pseudo);
            count++;
            if (result.ratio < 4.5) failures.push({...result,state});
        }
        const items = page.locator('button,a,label,code,.badge,.form-text,.alert,.dropdown-header,input,select');
        for (const item of await items.all()) {
            await check(item,'normal');
            if (await item.getAttribute('placeholder')) await check(item,'placeholder','::placeholder');
            if (!await item.evaluate(e => e.matches('a,button:enabled,input'))) continue;
            await item.scrollIntoViewIfNeeded();
            await page.keyboard.press('Tab');
            await item.focus();
            await check(item,'focus');
            const rect = await item.boundingBox();
            await page.mouse.move(rect.x+rect.width/2,rect.y+rect.height/2);
            assert.ok(await item.evaluate(e => e.matches(':hover')), 'Unreachable control');
            await check(item,'hover');
            await page.mouse.down();
            await check(item,'active');
            await page.mouse.up();
            await page.mouse.move(0,0);
            await item.evaluate(e=>e.blur());
        }
        console.log(count+' contrast checks, '+failures.length+' failures');
        for(const x of failures)console.log(x.name,x.state,x.ratio.toFixed(2),x.fg.join(','),x.bg.join(','));
        assert.equal(failures.length,0);
    } finally {
        await browser.close();
    }
})().catch(e=>{ console.error(e); process.exitCode=1; });
