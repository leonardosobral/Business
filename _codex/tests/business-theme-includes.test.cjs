const test = require('node:test');
const assert = require('node:assert/strict');
const {readdirSync, readFileSync} = require('node:fs');
const {resolve} = require('node:path');
const root = resolve(__dirname, '../..');
const read = file => readFileSync(resolve(root, file), 'utf8');
const skip = new Set(['_codex', '_legado', 'docs', 'tmp', 'output', 'outputs', 'lib', 'typescript', 'vendor', 'node_modules']);
function* sources(dir = '') {
    for (const entry of readdirSync(resolve(root, dir), {withFileTypes:true})) {
        if (entry.name.startsWith('.') || skip.has(entry.name)) continue;
        const relative = dir + entry.name;
        if (entry.isDirectory()) yield* sources(relative + '/');
        else if (entry.isFile() && /\.(cfm|cfc|html)$/i.test(relative)) {
            const source = read(relative).replace(/<!---[\s\S]*?--->/g, '');
            if (/<body\b|includes\/estrutura\/head\.cfm|theme_head\.cfm/i.test(source)) yield [relative, source];
        }
    }
}
const pages = [...sources()];
const common = /<cfinclude\s+template=["'][^"']*includes\/estrutura\/head\.cfm["']/i;
const standalone = /(?:<cfinclude\s+template=|\binclude\s+)["'][^"']*\/theme_head\.cfm["']/i;
const html = /(?:<cfinclude\s+template=|\binclude\s+)["'][^"']*\/business_html\.cfm["']/i;
const slot = /theme_switch\.cfm|data-business-theme-slot/i;
const oldOverride = /<body\b[^>]*(?:data-mdb-theme\s*=|\bbg-dark-subtle\b)/i;

test('the normalized server preference lives on html, with a synchronous shared controller', () => {
    const opening = read('includes/estrutura/business_html.cfm');
    assert.match(opening, /REQUEST\.businessTheme\s*=\s*"light"[\s\S]*?<cfif\b/i);
    assert.match(opening, /compare\(\s*COOKIE\.rr_business_theme\s*,\s*"dark"\s*\)\s+EQ\s+0>\s*<cfset REQUEST\.businessTheme\s*=\s*"dark"/i);
    assert.match(opening, /<html\b[^>]*data-mdb-theme="#REQUEST\.businessTheme#"/i);
    assert.doesNotMatch(opening, /<html\b[^>]*#COOKIE\./i);
    const head = read('includes/estrutura/head.cfm');
    assert.match(head, /<head>[\s\S]*theme_head\.cfm[\s\S]*business-visuals\.js[\s\S]*<\/head>/i);
    const shared = read('includes/estrutura/theme_head.cfm');
    assert.match(shared, /<meta name="theme-color"[^>]*<cfif REQUEST\.businessTheme EQ 'dark'>#101010<cfelse>#f5f5f5<\/cfif>/i);
    for (const [file, source] of pages) {
        if (common.test(source) || standalone.test(source)) {
            assert.doesNotMatch(source, /<meta\b[^>]*name=["']theme-color["']/i, file);
        }
    }
    assert.match(shared, /href="\/assets\/css\/business-theme\.css/);
    const script = shared.match(/<script\b[^>]*src="\/assets\/js\/business-theme\.js[^>]*>/i);
    assert.ok(script);
    assert.doesNotMatch(script[0], /\b(?:defer|async)\b/i);
    assert.match(read('assets/css/business-theme.css'), /business-ui\.css/);
    assert.match(read('includes/estrutura/theme_switch.cfm'), /data-business-theme-slot/);
});

test('all standard entry points resolve the theme before their shared head and inherit it on body', t => {
    const standard = pages.filter(([, source]) => common.test(source));
    t.diagnostic(standard.length + ' CFML files with shared head');
    assert.ok(standard.length >= 124, 'Review routes removed from the shared layout');
    for (const [file, source] of standard) {
        const before = source.slice(0, source.search(common));
        const after = source.slice(source.search(common));
        assert.match(before, html, file);
        assert.match(after, /<body\b[^>]*business-body/i, file);
        assert.doesNotMatch(source, oldOverride, file);
        if (file === 'selecionar-conta/index.cfm') assert.match(after, /account_context_modal\.cfm/, file);
        else assert.match(after, /includes\/estrutura\/header\.cfm/i, file);
    }
    const header = read('includes/estrutura/header.cfm');
    assert.match(header, /navbar\.cfm/);
    assert.match(header, /sidenav\.cfm/);
    const navbar = read('includes/estrutura/navbar.cfm');
    assert.match(navbar, /business-theme-top[\s\S]*?theme_switch\.cfm/);
    assert.match(navbar, /business-theme-profile[\s\S]*?theme_switch\.cfm/);
    assert.match(read('includes/estrutura/sidenav.cfm'), /business-theme-drawer[\s\S]*?theme_switch\.cfm/);
});

test('standalone layouts, permission denials and mixed routes include a reachable control', t => {
    const isolated = pages.filter(([, source]) => standalone.test(source));
    t.diagnostic(isolated.length + ' CFML files with standalone theme head');
    assert.ok(isolated.length >= 54, 'Review routes removed from the standalone layout');
    for (const [file, source] of isolated) {
        const start = source.search(standalone);
        assert.match(source.slice(0, start), html, file);
        assert.match(source.slice(start), /<\/head>\s*<body\b/i, file);
        assert.doesNotMatch(source, oldOverride, file);
        if (file.startsWith('administracao/relatorios/') && /menu\.cfm/.test(source)) {
            assert.match(read('administracao/relatorios/menu.cfm'), slot, file);
        } else if (file === 'cadastro/index.cfm') {
            assert.match(source, /template="home\.cfm"/);
            assert.match(read('cadastro/home.cfm'), slot);
        } else assert.match(source, slot, file);
    }
    for (const file of ['selecionar-conta/index.cfm', 'ads/legacy/index.cfm']) {
        const source = read(file);
        assert.equal(source.split(html).length - 1, 2, file);
        assert.match(source, common, file);
        assert.match(source, standalone, file);
    }
});

test('the reader and collection apply the saved theme in head; the invite stays script-free', () => {
    const studies = pages.filter(([file]) => /^estudos\/(?:colecao|leitor)\/.*\.html$/.test(file));
    assert.ok(studies.length >= 13);
    const controller = read('includes/estrutura/theme_head.cfm').match(/src="([^"]+business-theme\.js\?v=[^"]+)"/)[1];
    for (const [file, source] of studies) {
        const [head, body] = source.split(/<\/head>/i);
        assert.match(head, /<html\b[^>]*data-mdb-theme="light"/, file);
        assert.ok(head.includes('src="' + controller + '"'), file);
        assert.match(head, /\/assets\/css\/business-theme\.css/, file);
        assert.match(body, /data-business-theme-slot/, file);
        assert.doesNotMatch(body, oldOverride, file);
    }
    const invite = read('convites/home.cfm');
    assert.match(invite, html);
    assert.doesNotMatch(invite, /<script\b|theme_head\.cfm/i);
    assert.match(invite, /<input\b[^>]*role="switch"[^>]*REQUEST\.businessTheme/i);
});
