const { readLayout, assertLayout } = require('../runpro-main-width/layout.cjs');
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { chromium } = require("playwright");

const dir = process.argv[2];
const states = ["globalNew", "owner", "delegated", "longName", "global", "globalConversion"];
const origin = "https://events.test";
const widths = [320, 390, 768, 1440, 2160];
const writes = [];

async function serve(route) {
    const request = route.request();
    const url = new URL(request.url());
    if (request.method() !== "GET") {
        writes.push(request.method());
        return route.abort();
    }
    if (url.origin !== origin) return route.abort();
    const state = url.searchParams.get("fixture");
    if (url.pathname === "/eventos/" && states.includes(state)) {
        return route.fulfill({ contentType: "text/html;charset=utf-8", path: path.join(dir, state + ".html") });
    }
    const file = "." + url.pathname;
    if (/^\/(eventos\/)?assets\//.test(url.pathname) && fs.existsSync(file)) {
        return route.fulfill({ path: file });
    }
    return route.abort();
}

async function fits(page) {
    const problems = await page.evaluate(() => {
        const issues = [];
        if (document.documentElement.scrollWidth > innerWidth + 1) issues.push("document wider than viewport");
        for (const item of document.querySelectorAll(".rp-editor :is(input,select,button,a,table)")) {
            if (!item.checkVisibility() || !item.offsetWidth) continue;
            const box = item.getBoundingClientRect();
            if (box.left < -1 || box.right > innerWidth + 1) issues.push([item.tagName, item.name || item.className]);
        }
        return issues;
    });
    assert.deepEqual(problems, []);
}

async function check(page, state, width) {
    console.log(width, state);
    let sections = 0;
    const get = selector => page.locator(selector);
    const id = state === "globalNew" ? 0 : 1;
    await page.setViewportSize({ width, height: 900 });
    await page.goto(origin + "/eventos/?fixture=" + state + "&id_evento=" + id + "&busca=test");
    await page.evaluate(() => document.fonts.ready);
    assertLayout(await page.evaluate(readLayout), state+' '+width);
    await fits(page);
    assert.ok(await get("#rp-editor-title").isVisible());
    assert.equal(await get(".rp-events-hero script").count(), 0);
    assert.ok(await get(".runpro-stripes").evaluate(el =>
        getComputedStyle(el, "::before").backgroundImage.includes("linear-gradient")));
    const target = new URL(await get(".rp-editor-back").getAttribute("href"), origin);
    assert.equal(target.searchParams.get("busca"), "Corrida & outra");
    assert.equal(await get("#txtNomeEvento").isDisabled(), state === "delegated");
    assert.equal(await get(".rp-editor-tabs a").count(), !id ? 0 : state.startsWith("global") ? 9 : 5);
    assert.equal(await get('input[name=action][value="editar_evento_basico"]').count(), 1);
    if (state === "global" && [390, 1440].includes(width)) {
        await page.screenshot({ path: path.join(dir, "global-" + width + ".png"), fullPage: true });
    }
    if (!id) return sections;
    const active = state === "globalConversion" ? "Conversões" : state === "owner" ? "Fornecedores" : "Dados";
    assert.equal(await get(".rp-editor-tabs [aria-current]").textContent(), active);
    const menu = get(".rp-editor-menu");
    assert.equal(await menu.isVisible(), width <= 800);

    for (const link of await get(".rp-editor-tabs a").all()) {
        const selector = "#" + await link.getAttribute("data-editor-panel");
        if (!await get(selector).count()) {
            assert.equal(selector, "#evento-conversoes");
            const url = new URL(await link.getAttribute("href"), origin);
            assert.equal(url.searchParams.get("sessao"), "conversoes");
            assert.equal(url.searchParams.get("busca"), "Corrida & outra");
            continue;
        }
        if (await menu.isVisible() && !await link.isVisible()) await menu.click();
        await link.press("Enter");
        assert.ok(await get(selector).isVisible());
        await fits(page);
        if (selector === "#ex1-tabs-4") {
            assert.equal(await get("#valor-largada-30").count(), 1);
            assert.equal(await get("#complemento-largada-30").count(), 1);
            const action = new URL(await get("#ex1-tabs-4 form").first().getAttribute("action"), origin);
            assert.equal(action.searchParams.get("busca"), "Corrida & outra");
        }
        if (selector === "#ex1-tabs-5") {
            let prompted = false;
            page.once("dialog", async dialog => {
                prompted = true;
                await dialog.dismiss();
            });
            await page.getByRole("button", { name: "Excluir Evento", exact: true }).click();
            assert.ok(prompted);
        }
        sections++;
        if (selector === "#ex1-tabs-1" && state !== "delegated") await get("#txtNomeEvento").fill("Rascunho");
    }
    if (state !== "delegated") assert.equal(await get("#txtNomeEvento").inputValue(), "Rascunho");
    assert.equal(await get("a[rel=next]").count(), 1);
    await get("summary").first().click();
    assert.ok(await get("#tblEventos").isVisible());
    await fits(page);
    return sections;
}

(async () => {
    const browser = await chromium.launch({ channel: process.env.BROWSER_CHANNEL || "chrome" });
    let sections = 0;
    try {
        const page = await browser.newPage();
        page.setDefaultTimeout(5000);
        await page.route("**/*", serve);
        for (const width of widths) {
            for (const state of states) sections += await check(page, state, width);
        }
        assert.deepEqual(writes, []);
        console.log("PASS", states.length * widths.length, "states", sections, "sections");
    } finally {
        await browser.close();
    }
})().catch(error => {
    console.error(error);
    process.exitCode = 1;
});
