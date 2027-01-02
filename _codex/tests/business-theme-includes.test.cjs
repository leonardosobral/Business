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
            yield [relative, source];
        }
    }
}
const templates = [...sources()];
const pages = templates.filter(([,source]) => /<body\b|includes\/estrutura\/head\.cfm|theme_head\.cfm/i.test(source));
const common = /<cfinclude\s+template=["'][^"']*includes\/estrutura\/head\.cfm["']/i;
const standalone = /(?:<cfinclude\s+template=|\binclude\s+)["'][^"']*\/theme_head\.cfm["']/i;
const html = /(?:<cfinclude\s+template=|\binclude\s+)["'][^"']*\/business_html\.cfm["']/i;
const slot = /theme_switch\.cfm|data-business-theme-slot/i;
const oldOverride = /<body\b[^>]*(?:data-mdb-theme\s*=|\bbg-dark-subtle\b)/i;

test('the normalized server preference lives on html, with a synchronous shared controller', () => {
    const opening = read('includes/estrutura/business_html.cfm');
    assert.match(opening, /REQUEST\.businessTheme\s*=\s*"light"[\s\S]*?<cfif\b/i);
    assert.match(opening, /compare\(\s*COOKIE\.rr_business_theme\s*,\s*"dark"\s*\)\s+EQ\s+0\)>\s*<cfset REQUEST\.businessTheme\s*=\s*"dark"/i);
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

test('only public home, login and registration opt out of theme synchronization', () => {
    const opening = read('includes/estrutura/business_html.cfm');
    assert.match(opening, /<cfparam name="REQUEST.businessFixedDark" type="boolean" default="false"/);
    assert.match(opening, /<cfif REQUEST\.businessFixedDark OR \(structKeyExists\(COOKIE,/);
    const shared = read('includes/estrutura/theme_head.cfm');
    assert.match(shared, /<cfif REQUEST\.businessFixedDark>\s*<meta name="color-scheme" content="dark"\/>\s*<cfelse>\s*<script src="\/assets\/js\/business-theme\.js[^>]+><\/script>\s*<\/cfif>/);
    const conditions = {
        'home.cfm': 'true',
        'cadastro/index.cfm': 'true',
        'teams/includes/header.cfm': 'structIsEmpty(teamUser)',
        'estudos/index.cfm': 'NOT studyActor',
        'estudos/primeiro-acesso/index.cfm': 'NOT studyActor AND campaignOpen'
    };
    for (const [file,source] of templates) {
        if (Object.hasOwn(conditions, file)) {
            const start = source.search(html);
            assert.ok(start > 0 && source.slice(0,start).includes('<cfset REQUEST.businessFixedDark = ' + conditions[file] + '/>'), file);
        } else assert.doesNotMatch(source, /<cfset REQUEST\.businessFixedDark\b/i, file);
        if (source.includes('class="g_id_signin"')) assert.match(source, /class="g_id_signin"[^>]*data-theme="filled_black"/, file);
    }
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
});

test('only the user profile dropdown includes the appearance switch', () => {
    const navbar = read('includes/estrutura/navbar.cfm');
    const profile = navbar.match(/<ul\b[^>]*aria-labelledby="navbarDropdownMenuLink"[^>]*>([\s\S]*?)<\/ul>/g);
    assert.ok(profile?.some(menu => /<li class="business-theme-profile">\s*<span class="dropdown-header">Aparência<\/span>\s*<cfinclude template="theme_switch\.cfm"\/>/.test(menu)));
    assert.equal(navbar.match(/theme_switch\.cfm/g).length, 1);
    assert.deepEqual(templates.filter(([,source]) => slot.test(source)).map(([file]) => file).sort(),
        ['includes/estrutura/navbar.cfm', 'includes/estrutura/theme_switch.cfm']);
    for (const [file, source] of templates) {
        assert.doesNotMatch(source, /business-theme-(?:drawer|dialog|standalone|top)\b|invite-light/, file);
    }
});

test('standalone layouts and permission denials load the preference without a switch', t => {
    const isolated = pages.filter(([, source]) => standalone.test(source));
    t.diagnostic(isolated.length + ' CFML files with standalone theme head');
    // The launch index and its access guard now redirect to the studies workspace.
    assert.ok(isolated.length >= 52, 'Review routes removed from the standalone layout');
    for (const [file, source] of isolated) {
        const start = source.search(standalone);
        assert.match(source.slice(0, start), html, file);
        assert.match(source.slice(start), /<\/head>\s*<body\b/i, file);
        assert.doesNotMatch(source, oldOverride, file);
        assert.doesNotMatch(source, slot, file);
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
        assert.doesNotMatch(body, slot, file);
        assert.doesNotMatch(body, oldOverride, file);
    }
    const invite = read('convites/home.cfm');
    assert.match(invite, html);
    assert.doesNotMatch(invite, /<script\b|theme_head\.cfm/i);
    assert.match(invite, /html\[data-mdb-theme="light"\] main/);
    assert.doesNotMatch(invite, /role="switch"|invite-theme-note|Tema claro/);
});
