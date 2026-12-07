const {readLayout, assertLayout} = require('./runpro-main-width/layout.cjs');
// Run after RunProAccountPreview.java. Set ACCOUNT_BASELINE=1 to compare old and new rendered HTML.
// ACCOUNT_FIXTURE=/tmp/runpro-account ACCOUNT_BASELINE=1 ACCOUNT_SCREENSHOTS=1 node --test _codex/tests/runpro-account.test.cjs
const assert = require("node:assert/strict");
const test = require("node:test");
const path = require("node:path");
const fs = require("node:fs");
const dir = process.env.ACCOUNT_FIXTURE;
const states = "owner admin operador visualizador simulation empty pending viewerempty ready past multiple long unavailable".split(" ");
const noTabs = new Set(["empty", "pending", "viewerempty", "unavailable"]);
const hashes = ["resumo", "provas", "campanhas"];

function operations(doc) {
    const root = doc ? new DOMParser().parseFromString(doc,"text/html") : document;
    const links = Array.from(root.querySelectorAll("a[href]"), a => a.getAttribute("href")).filter(s => !s.startsWith("#"));
    const controls = Array.from(root.querySelectorAll("form, input, select, textarea, button[type=submit]"),
        el => [el.tagName, el.getAttribute("name"), el.getAttribute("type"), el.getAttribute("action"), el.value || ""]);
    return {links:[...new Set(links)].sort(), controls};
}

function expectedLinks(state) {
    if (state === "unavailable") return [];
    if (noTabs.has(state)) return ["/eventos/", "/eventos/#primeiro-evento"];
    const links = ["/eventos/", "/inscricoes/", "/ads/", "/portal/conteudo/", "/cupons-rr/"];
    if (state !== "past") {
        for (const id of [101,102,103,104]) links.push("/eventos/?id_evento=" + id);
    }
    if (state !== "ready") {
        for (const id of [201,202,203,204,205]) {
            const status = id === 205 ? "ended" : id === 204 ? "draft" : "ongoing";
            links.push("/ads/?view=campaigns&status=" + status + "&manage=" + id + "#campaign-" + id);
        }
    }
    return links.sort();
}

async function checkLayout(page, state) {
    assert.ok(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth), state + " overflow");
}

async function shot(page, name, width) {
    if (process.env.ACCOUNT_SCREENSHOTS && [390,1440].includes(width)) {
        await page.screenshot({path:path.join(dir,name + width + ".jpg"), quality:90, fullPage:true});
    }
}

async function checkTab(page,index) {
    const tab = page.locator("[role=tab]").nth(index);
    const panel = page.locator("[role=tabpanel]:visible");
    assert.equal(await tab.getAttribute("aria-selected"), "true", hashes[index]);
    assert.equal(await panel.count(), 1);
    assert.equal(await panel.getAttribute("id"), await tab.getAttribute("aria-controls"));
    assert.equal(await panel.getAttribute("aria-labelledby"), await tab.getAttribute("id"));
}

async function checkState(page,state,width) {
    const url = "http://localhost/current-" + state + ".html";
    await page.goto(url);
    assertLayout(await page.evaluate(readLayout), state+" "+width);
    await page.evaluate(() => document.fonts.ready);
    const current = await page.evaluate(operations);
    if (process.env.ACCOUNT_BASELINE) {
        const baseline = fs.readFileSync(path.join(dir,"public","baseline-" + state + ".html"), "utf8");
        assert.deepEqual(current, await page.evaluate(operations,baseline), state + " changed destinations or fields");
    }
    assert.deepEqual(current, {links:expectedLinks(state),controls:[]}, state);
    await checkLayout(page,state);
    const tabs = page.locator("[role=tab]");
    assert.equal(await tabs.count(), noTabs.has(state) ? 0 : 3, state);
    if (state === "unavailable") {
        assert.doesNotMatch(await page.locator("main").innerText(), /Synthetic database error/);
        return;
    }
    const dashboard = page.locator(".business-account-dashboard");
    assert.equal(await dashboard.locator("h1:visible").count(),1);
    const heading = await dashboard.locator(".account-hero").innerText();
    const roles = {admin:/administrador/i, operador:/operador/i, visualizador:/visualizador/i, viewerempty:/visualizador/i};
    assert.match(heading, roles[state] || /titular/i, state);
    if (state === "simulation") assert.match(heading, /simulação/i);
    if (["visualizador","viewerempty"].includes(state)) {
        const labels = (await dashboard.locator("a").allTextContents()).join(" ");
        assert.doesNotMatch(labels, /editar prova|nova campanha|completar agora|solicitar vínculo|atualizar prova|gerenciar/i);
    }
    if (state === "long") assert.match(await dashboard.innerText(), /<script>company<\/script>/i);
    if (noTabs.has(state)) {
        await shot(page, state, width);
        return;
    }
    const reachable = new Set();
    for (const [index, hash] of hashes.entries()) {
        if (index) {
            if (width < 800) await tabs.nth(index).tap();
            else await tabs.nth(index).click();
        }
        await checkTab(page,index);
        await checkLayout(page,state);
        if (state === "owner") await shot(page, hash, width);
        const toggles = page.locator("[data-business-list-toggle]:visible");
        if (index === 1 && state === "owner") assert.equal(await toggles.count(),2);
        for (const toggle of await toggles.all()) {
            const list = page.locator("#" + await toggle.getAttribute("data-business-list-toggle"));
            assert.equal(await list.locator(".dashboard-list-item:visible").count(),2);
            assert.equal(await toggle.getAttribute("aria-expanded"), "false");
            await toggle.press("Enter");
            assert.equal(await toggle.getAttribute("aria-expanded"), "true");
            assert.ok(await list.locator(".dashboard-list-item:visible").count() > 2);
        }
        for (const link of await dashboard.locator("a[href]:visible").evaluateAll(rows => rows.map(el => el.getAttribute("href")))) {
            if (!link.startsWith("#")) reachable.add(link);
        }
        await checkLayout(page,state);
        for (const toggle of await toggles.all()) await toggle.press("Enter");
    }
    assert.deepEqual([...reachable].sort(), current.links, state + " hidden links");
    if (state !== "owner") return;
    await tabs.last().focus();
    for (const [key,index] of [["Home",0],["ArrowLeft",2],["ArrowRight",0],["ArrowRight",1],["End",2]]) {
        await page.keyboard.press(key);
        assert.ok(await tabs.nth(index).evaluate(el => el === document.activeElement), key);
        await checkTab(page,index);
    }
    for (const [index,hash] of hashes.entries()) {
        await page.goto(url + "#" + hash);
        await page.reload();
        await checkTab(page,index);
    }
    for (const id of ["businessHomeUpcomingList","businessHomeContentList"]) {
        await page.goto(url + "#" + id);
        await page.locator("#" + id).waitFor();
        await checkTab(page,1);
    }
    // If the tab script fails to load, retain all sections and event links.
    const js = "**/assets/js/runpro-home-account.js*";
    await page.route(js, route => route.abort());
    await page.reload();
    assert.equal(await page.locator("[role=tabpanel]:visible").count(), 3);
    assert.equal(await page.locator("#businessHomeUpcomingList .dashboard-list-item:visible").count(), 4);
    await page.unroute(js);
}

test("RunPro direct account dashboard", {skip: !dir && "Set ACCOUNT_FIXTURE to the rendered preview"}, async t => {
    const {chromium} = require("playwright-core");
    const browser = await chromium.launch({channel:"chrome"});
    t.after(() => browser.close());
    for (const [width,height] of [[320,568],[390,844],[768,1024],[1440,900],[2160,1000]]) {
        await t.test(width + " × " + height,async t => {
            const page = await browser.newPage({viewport:{width,height},locale:"pt-BR",
                isMobile:width<=768,hasTouch:width<=768,reducedMotion:"reduce",serviceWorkers:"block"});
            t.after(() => page.close());
            page.setDefaultTimeout(5000);
            const errors = [];
            page.on("pageerror", error => errors.push(error.message));
            await page.route("**/*", route => {
                const request = route.request();
                const {hostname,pathname} = new URL(request.url());
                if (request.method() !== "GET" || hostname !== "localhost") return route.abort();
                if (/^\/current-[a-z]+\.html$/.test(pathname)) {
                    return route.fulfill({path:path.join(dir,"public",path.basename(pathname))});
                }
                if (/^\/(assets|lib)\//.test(pathname)) return route.fulfill({path:"." + pathname});
                return route.abort();
            });
            for (const state of states) {
                await checkState(page,state,width);
                assert.deepEqual(errors,[],state);
            }
        });
    }
});
