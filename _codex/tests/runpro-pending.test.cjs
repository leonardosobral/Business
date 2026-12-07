const {readLayout, assertLayout} = require('./runpro-main-width/layout.cjs');
// From the project root, using Chrome, Playwright and local Lucee:
// java -cp "$HOME/.CommandBox/lib/*" _codex/tests/RunProPendingPreview.java /tmp/runpro-pending
// PENDING_FIXTURE=/tmp/runpro-pending node --test _codex/tests/runpro-pending.test.cjs
// Set PENDING_SCREENSHOTS=1 to keep selected captures alongside the fixture HTML.
const assert = require("node:assert/strict");
const test = require("node:test");
const path = require("node:path");
const fixture = process.env.PENDING_FIXTURE;

const workspaceStates = ["new", "existing", "missing", "invalid", "event", "reserved", "applied",
    "draft", "waiting", "review", "changes", "cleared", "provisional", "provisionalEvent"];
const statusStates = ["pending", "fallback", "agency", "approved", "refused", "cancelled", "mismatch", "joining",
    "member", "wrongUser", "wrongRequest"];
const locked = new Set(["existing", "missing", "invalid", ...statusStates]);
const titles = {
    pending: /análise/i, agency: /revisão/i, approved: /aprovado/i, refused: /recusado/i, cancelled: /cancelado/i
};

async function checkView(page, state, width) {
    const summary = page.locator(".pending-receipt summary");
    if (workspaceStates.includes(state)) {
        assert.ok(await summary.isVisible(), state);
        await summary.press("Enter");
        assert.ok(await page.locator(".pending-receipt dl").isVisible(), state);
    }
    const content = await page.locator("main").innerText();
    assert.equal(await page.locator("h1:visible").count(), 1, state);
    assert.equal(await page.locator("form").count(), 0, state);
    const links = await page.locator("a[href]").evaluateAll(nodes => nodes.map(el => el.getAttribute("href")));
    const operations = links.filter(href => /^\/(eventos|ads)\//.test(href));
    const expected = [];
    if (!locked.has(state)) {
        expected.push("/eventos/#primeiro-evento", "/ads/?view=payments#ads-voucher-form");
        if (["event", "applied", "provisionalEvent"].includes(state)) {
            expected.push("/ads/?view=campaigns&mode=new#campaign-form");
        } else if (!["new", "reserved", "provisional"].includes(state)) {
            expected.push("/ads/?view=campaigns");
        }
    }
    assert.deepEqual(operations.sort(), expected.sort(), state);
    if (state !== "fallback") {
        assert.match(content, /2718/, state);
        assert.match(content, ["refused", "changes"].includes(state) ? /<script>company<\/script>/i : /Equipe da Orla & Eventos/i, state);
    }
    if (statusStates.includes(state)) {
        assert.ok(links.includes("/logout.cfm"), state);
        assert.ok(links.includes("https://wa.me/message/6ZP5S5ZDJNGWE1"), state);
        assert.equal(links.includes("/cadastro/"), state !== "agency", state);
        if (state === "agency") assert.ok(links.includes("/faq/"), state);
        if (titles[state]) assert.match(await page.locator("h1").innerText(), titles[state], state);
    }
    assert.match(content, /Marina Almeida/i, state);
    assert.match(content, /marina\.almeida\.organizacao\.provas@example\.test/i, state);
    if (state === "changes") {
        assert.match(content, /<script>feedback<\/script>/i);
        assert.match(content, /corrigir campanha/i);
    } else assert.doesNotMatch(content, /<script>feedback/i, state);
    if (state === "reserved") assert.match(content, /125,50/);
    if (state === "applied") assert.match(content, /aplicado/i);
    if (state === "draft") assert.match(content, /rascunho/i);
    if (state === "waiting") assert.match(content, /pré-requisitos/i);
    if (state === "review") assert.match(content, /analisando o anúncio/i);
    if (state === "cleared") assert.match(content, /aprovada/i);
    assert.ok(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth), state + " overflow");
    if (workspaceStates.includes(state)) await summary.press("Enter");
    for (const href of operations) {
        const action = page.locator('a[href="' + href + '"]');
        assert.ok(await action.isVisible(), state + " " + href);
        await action.focus();
        assert.ok(await action.evaluate(el => document.activeElement === el), state);
        const box = await action.boundingBox();
        assert.ok(box && box.x >= 0 && box.x + box.width <= width && box.height >= 40, state + " " + href);
    }
}

test("RunPro pending accounts", {skip: !fixture && "Set PENDING_FIXTURE to rendered previews"}, async t => {
    const {chromium} = require("playwright-core");
    const browser = await chromium.launch({channel:"chrome"});
    t.after(() => browser.close());
    for (const [width,height] of [[320,568], [390,844], [768,1024], [1440,900],[2160,1000]]) {
        await t.test(width + " × " + height, async t => {
            const page = await browser.newPage({viewport:{width,height}, locale:"pt-BR", isMobile:width<=768, hasTouch:width<=768});
            t.after(() => page.close());
            page.setDefaultTimeout(5000);
            const errors = [];
            page.on("pageerror", error => errors.push(error.message));
            // No network access. Every response comes from the local fixture or project assets.
            await page.route("**/*", route => {
                const request = route.request();
                const {hostname,pathname} = new URL(request.url());
                if (request.method() !== "GET" || hostname !== "localhost") return route.abort();
                if (/^\/[a-z]+\.html$/i.test(pathname)) {
                    return route.fulfill({path:path.join(fixture, "public", path.basename(pathname))});
                }
                if (/^\/(assets|lib)\//.test(pathname)) return route.fulfill({path:"." + pathname});
                return route.abort();
            });
            for (const state of [...statusStates, ...workspaceStates]) {
                await page.goto("http://localhost/" + state + ".html");
                if (await page.locator('.business-shell-header').count()) {
                    assertLayout(await page.evaluate(readLayout), state+" "+width);
                } else {
                    const edges = await page.evaluate(() => {
                        const container = document.querySelector('main.container, main > .container');
                        const content = container.getBoundingClientRect();
                        return [content.left, document.documentElement.clientWidth-content.right];
                    });
                    assert.ok(Math.abs(edges[0]-edges[1]) <= 1 && edges.every(offset => offset >= 0 && offset <= 48),
                        state+' public main gutters '+edges);
                }
                await page.evaluate(() => document.fonts.ready);
                if (process.env.PENDING_SCREENSHOTS && [390,1440].includes(width)
                    && ["new", "pending", "provisional", "provisionalEvent", "existing", "agency"].includes(state)) {
                    await page.screenshot({path:path.join(fixture, state + width + ".jpg"), quality:90, fullPage:true});
                }
                await checkView(page,state,width);
                assert.deepEqual(errors, [], state);
            }
        });
    }
});
