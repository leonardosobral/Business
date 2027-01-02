// RUNPRO_URL=http://127.0.0.1:8080/ node --test _codex/tests/runpro-public.test.cjs
// Requires playwright-core and Chrome. Set NODE_PATH if installed outside this project.
const test = require("node:test");
const assert = require("node:assert/strict");

const url = process.env.RUNPRO_URL;

async function checkWidth(page) {
    const width = await page.evaluate(() => document.documentElement.scrollWidth);
    assert.ok(width <= page.viewportSize().width, `Horizontal overflow to ${width}px`);
}

async function checkFirstScreen(locator) {
    assert.ok(await locator.isVisible(), `Hidden action: ${locator}`);
    // The floating WhatsApp button used to cover the right edge of the primary action.
    const clear = await locator.evaluate(el => {
        const { left, right, top, bottom, width, height } = el.getBoundingClientRect();
        return left >= 0 && top >= 0 && right <= innerWidth && bottom <= innerHeight
            && [0.1, 0.5, 0.9].every(x =>
                el.contains(document.elementFromPoint(left + width * x, top + height / 2)));
    });
    assert.ok(clear, `Action clipped or covered: ${locator}`);
}

async function checkProfiles(page) {
    const tabs = page.locator('#solucoes [role="tab"]');
    assert.equal(await tabs.count(), 4);
    const panels = [];
    for (const tab of await tabs.all()) {
        const id = await tab.getAttribute("aria-controls");
        assert.ok(id);
        const panel = page.locator(`[role="tabpanel"][id="${id}"]`);
        const label = await tab.getAttribute("id");
        assert.ok(label);
        assert.equal(await panel.getAttribute("aria-labelledby"), label);
        panels.push(panel);
    }
    async function checkSelection(index) {
        for (const [i, panel] of panels.entries()) {
            assert.equal(await tabs.nth(i).getAttribute("aria-selected"), String(i === index));
            assert.equal(await tabs.nth(i).evaluate(el => el.tabIndex), i === index ? 0 : -1);
            assert.equal(await panel.isVisible(), i === index);
        }
    }
    await checkSelection(0);
    for (const [index, panel] of panels.entries()) {
        await tabs.nth(index).click();
        await checkSelection(index);
        const shot = panel.locator("img:visible").first();
        await shot.scrollIntoViewIfNeeded();
        await shot.evaluate(img => img.decode());
        assert.ok((await shot.getAttribute("alt"))?.trim(), "Missing screenshot description");
        await checkWidth(page);
    }
    await tabs.last().focus();
    for (const [key, index] of [["Home", 0], ["ArrowLeft", 3], ["ArrowRight", 0], ["ArrowRight", 1], ["End", 3]]) {
        await page.keyboard.press(key);
        assert.ok(await tabs.nth(index).evaluate(el => el === document.activeElement), key);
        await checkSelection(index);
    }
}

test("RunPro public home", { skip: !url && "Set RUNPRO_URL to test a served page" }, async t => {
    const { chromium } = require("playwright-core");
    const browser = await chromium.launch({ channel: "chrome" });
    t.after(() => browser.close());
    for (const [width, height] of [[320, 568], [390, 844], [768, 1024], [1440, 900]]) {
        await t.test(`${width} × ${height}`, async t => {
            const context = await browser.newContext({
                viewport: { width, height }, isMobile: width <= 768, hasTouch: width <= 768,
                locale: "pt-BR", reducedMotion: "reduce", serviceWorkers: "block"
            });
            t.after(() => context.close());
            await context.addCookies([{name: 'rr_business_theme', value: 'light', url: new URL(url).origin + '/'}]);
            // Fresh anonymous context. Never submit registrations or credentials.
            await context.route("**/*", route =>
                ["GET", "HEAD"].includes(route.request().method()) ? route.continue() : route.abort());
            const page = await context.newPage();
            page.setDefaultTimeout(8000);
            const errors = [];
            page.on("pageerror", error => errors.push(error.stack || error.message));
            const response = await page.goto(url);
            assert.equal(response.status(), 200);
            assert.equal(await page.locator('html').getAttribute('data-mdb-theme'), 'dark');
            assert.equal(await page.locator('meta[name="theme-color"]').getAttribute('content'), '#101010');
            assert.equal(await page.locator('script[src*="business-theme.js"],[data-business-theme-slot]').count(), 0);
            await page.evaluate(() => document.fonts.ready);
            assert.equal(await page.locator("h1").count(), 1);
            await checkWidth(page);

            const signup = page.locator('main a[href="/cadastro/"]').first();
            assert.ok(await signup.isVisible());
            if (width === 390 || width === 1440) await checkFirstScreen(signup);
            const login = page.locator("header [data-login-open]:visible");
            await checkFirstScreen(login);
            const modal = page.locator("[data-login-modal]");
            await login.click();
            await modal.waitFor({ state: "visible" });
            assert.equal(await page.locator('[data-business-mode]').count(), 0);
            assert.equal(await page.evaluate(() => getComputedStyle(document.documentElement).colorScheme), 'dark');
            assert.equal((await context.cookies(url)).find(c => c.name === 'rr_business_theme')?.value, 'light');
            assert.ok(await modal.evaluate(el => el.contains(document.activeElement)));
            if (new URL(url).hostname === "business.roadrunners.run") {
                await page.frameLocator(".g_id_signin iframe").getByRole("button").waitFor();
            }
            await checkWidth(page);
            await page.keyboard.press("Escape");
            await modal.waitFor({ state: "hidden" });
            assert.ok(await login.evaluate(el => el === document.activeElement));

            const lines = new Set();
            for (const [km, gain] of [[5, 19], [21, 112], [10, 48]]) {
                const choice = page.locator(`[data-route="${km}"]`);
                if (width <= 768) await choice.tap();
                else await choice.press("Space");
                assert.equal(await choice.getAttribute("aria-pressed"), "true");
                assert.equal(await page.locator("#distance").textContent(), km + " km");
                assert.equal(await page.locator("#gain").textContent(), gain + " m");
                lines.add(await page.locator("#route-line").getAttribute("d"));
            }
            assert.equal(lines.size, 3);

            const toggle = page.locator("[data-menu-toggle]");
            const nav = page.locator("[data-main-nav]");
            const collapsed = await toggle.isVisible();
            if (width < 400) assert.ok(collapsed);
            if (collapsed) {
                await toggle.click();
                assert.equal(await toggle.getAttribute("aria-expanded"), "true");
                await page.keyboard.press("Escape");
                assert.equal(await toggle.getAttribute("aria-expanded"), "false");
                await toggle.click();
            }
            await nav.locator('a[href="#solucoes"]').click();
            if (collapsed) assert.equal(await toggle.getAttribute("aria-expanded"), "false");
            await checkProfiles(page);

            const entries = page.locator("#faq details");
            assert.ok(await entries.count());
            for (const entry of await entries.all()) {
                const before = await entry.evaluate(el => el.open);
                await entry.locator("summary").click();
                assert.equal(await entry.evaluate(el => el.open), !before);
                await checkWidth(page);
            }
            const links = await page.locator("a[href]").evaluateAll(anchors => anchors.map(a => a.href));
            for (const target of ["https://runnerhub.run/", "https://runnerhub.run/runtv/",
                "https://roadrunners.run/", "https://openresults.run/"]) {
                assert.ok(links.includes(target), `Missing ecosystem link: ${target}`);
            }
            assert.ok(links.includes("https://wa.me/message/6ZP5S5ZDJNGWE1"));
            assert.ok(!links.some(href => href.includes("5548991534589")));
            assert.deepEqual(errors, []);
        });
    }
});
