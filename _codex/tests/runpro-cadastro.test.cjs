// From the repository root. Requires playwright-core and Chrome.
// java -cp "$HOME/.CommandBox/lib/*" _codex/tests/RunProCadastroPreview.java /tmp/preview
// CADASTRO_FIXTURE=/tmp/preview node --test _codex/tests/runpro-cadastro.test.cjs
// CADASTRO_LIVE=1 node --test _codex/tests/runpro-cadastro.test.cjs
const assert = require("node:assert/strict");
const test = require("node:test");
const path = require("node:path");

const live = process.env.CADASTRO_LIVE === "1";
const fixture = process.env.CADASTRO_FIXTURE;
const url = (live ? "https://business.roadrunners.run" : "http://localhost") + "/cadastro/";
const states = live ? ["anonymous"] : ["anonymous", "identity", "error", "existing", "success", "disabled"];

async function checkGoogle(page) {
    const settings = page.locator("#g_id_onload");
    assert.ok(await settings.getAttribute("data-nonce"));
    assert.ok(await settings.getAttribute("data-client_id"));
    assert.equal(await settings.getAttribute("data-callback"), "handleCadastroCredentialResponse");
    assert.equal(await page.locator("form.cadastro-form").count(), 0);
    assert.ok(await page.locator("[data-cadastro-auth-gate]").isVisible());
    if (live) {
        const button = page.frameLocator(".g_id_signin iframe").getByRole("button");
        await button.waitFor();
        const box = await button.boundingBox();
        assert.ok(box && box.x >= 0 && box.x + box.width <= page.viewportSize().width);
        return;
    }
    // Capture the serialized synthetic callback locally, never send it.
    const post = await page.evaluate(() => {
        let data;
        HTMLFormElement.prototype.submit = function () {
            data = [this.method, this.getAttribute("action"), Object.fromEntries(new FormData(this))];
        };
        handleCadastroCredentialResponse({});
        if (data) throw Error("Missing credential submitted");
        if (!document.querySelector("[data-auth-status]").textContent) throw Error("Missing Google error");
        handleCadastroCredentialResponse({ credential: "fixture-credential" });
        return data;
    });
    assert.deepEqual(post, ["post", "/", {
        action: "googlesignin", credential: "fixture-credential", business_login_csrf: "preview-login-csrf"
    }]);
}

async function checkForm(page, state) {
    const form = page.locator("form.cadastro-form");
    const data = async f => {
        assert.equal((await f.getAttribute("method")).toLowerCase(), "post");
        assert.equal(await f.getAttribute("action"), "/cadastro/");
        return f.evaluate(el => Object.fromEntries(new FormData(el)));
    };
    const csrf = "preview-registration-csrf";
    const change = page.locator('form:has([value="trocar_conta_google"])');
    assert.deepEqual(await data(change), { acao: "trocar_conta_google", cadastro_csrf: csrf });
    assert.ok(await change.locator('button[type="submit"]').isVisible());
    const values = await data(form);
    assert.equal(values.acao, "solicitar_acesso");
    assert.equal(values.cadastro_csrf, csrf);
    for (const field of ["nome_responsavel", "email_responsavel"]) {
        assert.ok(await form.locator('[name="' + field + '"]').evaluate(el => el.readOnly));
        assert.ok(values[field] && (await page.locator(".cadastro-google-identity").innerText()).includes(values[field]));
    }
    for (const field of ["site", "telefone_responsavel", "cidade", "estado", "mensagem"]) {
        assert.ok(field in values);
    }
    const submit = form.locator('button[type="submit"]');
    assert.equal(await submit.isDisabled(), state === "disabled");
    if (state === "existing" || state === "error") {
        assert.equal(values.nome_empresa, "Equipe da Orla");
        assert.equal(values.mensagem, "Aulas & eventos");
        assert.equal(values.tipo_prestador, "Assessoria");
        if (state === "existing") {
            assert.equal(values.confirmar_conta_existente, "1");
            assert.match(await form.innerText(), /Clube da Orla/);
            const documentField = form.locator('[name="documento"]');
            await documentField.fill("123");
            assert.equal((await data(form)).confirmar_conta_existente, "0");
            assert.ok(await form.locator("[data-confirm-account]").isHidden());
            await documentField.fill(values.documento);
            assert.equal((await data(form)).confirmar_conta_existente, "1");
        } else {
            assert.match(await page.locator('[role="alert"]:visible').first().innerText(), /Verifique o documento/);
        }
    }
    if (state !== "identity") return;
    assert.equal(values.confirmar_conta_existente, undefined);
    assert.equal(values.tipo_titular, "PJ");
    await submit.click();
    assert.equal(await page.evaluate(() => document.activeElement.getAttribute("aria-invalid")), "true");
    assert.equal(await form.locator(".invalid-feedback:visible").count(), 3);
    await form.locator('[name="tipo_prestador"]').selectOption("Organizador");
    await form.locator('[name="nome_empresa"]').fill("Equipe de teste");
    for (const [type, digits] of [["PJ", "11222333000181"], ["PF", "52998224725"]]) {
        await form.locator('[name="tipo_titular"]').selectOption(type);
        await form.locator('[name="documento"]').fill(digits);
        const current = await data(form);
        assert.equal(current.tipo_titular, type);
        assert.equal(current.documento.replace(/\D/g, ""), digits);
        assert.ok(await form.evaluate(el => el.checkValidity()));
        assert.equal(await form.locator(".invalid-feedback:visible").count(), 0);
    }
}

test("RunPro registration", { skip: !live && !fixture && "Set CADASTRO_FIXTURE or CADASTRO_LIVE" }, async t => {
    const { chromium } = require("playwright-core");
    const browser = await chromium.launch({ channel: "chrome" });
    t.after(() => browser.close());
    for (const [width, height] of [[320,568], [390,844], [768,1024], [1440,900]]) {
        await t.test(width + " × " + height, async t => {
            const page = await browser.newPage({
                viewport: {width, height}, locale: "pt-BR", isMobile: width <= 768,
                hasTouch: width <= 768, serviceWorkers: "block", reducedMotion: "reduce"
            });
            t.after(() => page.close());
            await page.context().addCookies([{name: 'rr_business_theme', value: 'light', url: new URL(url).origin + '/'}]);
            page.setDefaultTimeout(10000);
            const errors = [];
            page.on("pageerror", error => errors.push(error.message));
            await page.route("**/*", route => {
                const req = route.request();
                if (!["GET", "HEAD"].includes(req.method())) return route.abort();
                if (live) return route.continue();
                const { hostname, pathname } = new URL(req.url());
                if (hostname !== "localhost") return route.abort();
                if (pathname.startsWith("/cadastro/")) {
                    return route.fulfill({path: path.join(fixture, "public", path.basename(pathname))});
                }
                if (/^\/(assets|lib)\//.test(pathname)) return route.fulfill({path: "." + pathname});
                return route.abort();
            });
            for (const state of states) {
                const response = await page.goto(url + (live ? "" : state + ".html"));
                assert.equal(response.status(), 200);
                await page.evaluate(() => document.fonts.ready);
                assert.equal(await page.locator('html').getAttribute('data-mdb-theme'), 'dark');
                assert.equal(await page.locator('meta[name="theme-color"]').getAttribute('content'), '#101010');
                assert.equal(await page.locator('script[src*="business-theme.js"],[data-business-theme-slot],[data-business-mode]').count(), 0);
                assert.equal((await page.context().cookies(url)).find(c => c.name === 'rr_business_theme')?.value, 'light');
                assert.equal(await page.locator("h1").count(), 1);
                assert.ok(await page.locator('header a[href="/?login=1"]').isVisible());
                assert.ok(await page.locator('footer a[href="/#faq"]').isVisible());
                assert.ok(await page.locator('footer a[href="/?login=1&redirect=%2Fsuporte%2F"]').isVisible());
                assert.ok(await page.locator('a[href="https://wa.me/message/6ZP5S5ZDJNGWE1"]').first().isVisible());
                const step = state === "anonymous" ? 0 : state === "success" ? 2 : 1;
                assert.equal(await page.locator(".cadastro-step").nth(step).getAttribute("aria-current"), "step");
                if (state === "anonymous") await checkGoogle(page);
                else if (state === "success") {
                    assert.equal(await page.locator("form.cadastro-form").count(), 0);
                    assert.match(await page.locator("main").innerText(), /123/);
                } else await checkForm(page, state);
                assert.ok(await page.evaluate(w => document.documentElement.scrollWidth <= w, width), state + " overflow");
                assert.deepEqual(errors, []);
            }
        });
    }
});
