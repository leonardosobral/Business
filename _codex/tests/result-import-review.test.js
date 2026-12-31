const test = require("node:test");
const assert = require("node:assert/strict");
const { readFileSync } = require("node:fs");
const { join } = require("node:path");
const { runInNewContext } = require("node:vm");
const window = {};
runInNewContext(readFileSync(join(__dirname, "../../assets/js/result-import-review.js"), "utf8"), { window });
const { evidence, formatDistances, markStrong } = window.ResultImportReview;
const source = { name: "1ª CORRIDA DO CAFÉ", explicitState: true, distances: [5000, 500], authorization: "yes" };
const event = { name: "1ª Corrida do Cafe", sameCity: true, sameDate: true, distances: [500, 5000, 5000] };
const safe = (from, to, status = "probable", count = 1) => evidence(from, to, status, count).strong;

test("preselect only visible, uncontested Dados coincidem rows and respect choices during the scan", () => {
    const rows = [{}, { contested: true }, { hidden: true }, { done: "saved" }, { error: "conflict" },
        { category: "review" }, { category: "none" }, { touched: true },
        { category: "review", touched: true, checked: true }].map(row => ({ category: "strong", checked: false, ...row }));
    const visible = row => !row.hidden;
    markStrong(rows, visible, true);
    assert.deepEqual(rows.map(row => row.checked), [true, false, false, false, false, false, false, false, true]);
    markStrong(rows, visible);
    assert.deepEqual(rows.map(row => row.checked), [true, false, false, false, false, false, false, true, true]);
});

test("a single exact normalized pair with all routes is eligible, never a fuzzy suggestion", () => {
    assert.equal(safe(source, event), true);
    assert.equal(safe(source, event, "review"), false);
    assert.equal(safe(source, event, "probable", 2), false);
    assert.equal(formatDistances([5000, 500, 1000, 21097, 0, 5000]), "500 m · 1 km · 5 km · 21,097 km");
});

test("six independent checks: missing URL does not disqualify the otherwise exact pair", () => {
    const candidate = { ...event, cityComparison:"match", stateComparison:"match", hasUrls:false };
    const proof = evidence(source, candidate, "probable", 1);
    assert.deepEqual({ ...proof.checks }, { UF:"match", Cidade:"match", Nome:"match", Data:"match", Distância:"match", URL:"missing" });
    assert.equal(proof.strong, true);
    const noState = evidence({ ...source, explicitState:false }, candidate, "probable", 1);
    assert.equal(noState.checks.UF, "missing");
    assert.equal(noState.checks.Cidade, "match");
    assert.equal(noState.strong, false);
    const otherState = evidence(source, { ...candidate, sameCity:false, stateComparison:"different" }, "review", 1);
    assert.equal(otherState.checks.UF, "different");
    assert.equal(otherState.checks.Cidade, "match");
});

test("similar titles, dates and routes are partial; conflicts and absent evidence are distinct", () => {
    const origin = { ...source, startDate:"2026-12-20", endDate:"2026-12-21" };
    const candidate = { ...event, name:"Corrida do Café 2026", nameCandidate:true, distances:[5000,10000],
        sameDate:false, startDate:"2026-12-21", endDate:"2026-12-21", cityComparison:"different" };
    const compare = changes => evidence(origin, { ...candidate, ...changes }, "review", 1).checks;
    assert.deepEqual({ ...compare({}) }, { UF:"missing", Cidade:"different", Nome:"partial", Data:"partial", Distância:"partial", URL:"missing" });
    assert.equal(compare({ startDate:"2026-12-22", endDate:"2026-12-22" }).Data, "partial");
    assert.equal(compare({ startDate:"2026-12-23", endDate:"2026-12-23" }).Data, "different");
    assert.equal(compare({ startDate:"" }).Data, "missing");
    assert.equal(compare({ name:"Outra corrida", nameCandidate:false }).Nome, "different");
    assert.equal(compare({ editionConflict:true }).Nome, "different");
    assert.equal(compare({ name:"" }).Nome, "missing");
    assert.equal(compare({ distances:[4000] }).Distância, "different");
    assert.equal(compare({ distances:source.distances, incomplete:true }).Distância, "partial");
    assert.equal(compare({ distances:[] }).Distância, "missing");
});

test("a unique verified RaceTag path and public URL take priority over incomplete metadata", () => {
    const incoming = { ...source, name:"CORRIDA DO SOCIAL 2026", place:"CENTRO", explicitState:false,
        url:"https://timer.example/resultados/data/1VINRA4/event.json", distances:[3000,5000] };
    const target = { ...event, name:incoming.name, place:"Angra dos Reis/RJ", cityComparison:"different",
        sameCity:false, distances:[], incomplete:true, hasResults:true, hasUrls:true,
        urlMatch:true, technicalComparison:"match", publicComparison:"match" };
    const proof = evidence(incoming, target, "review", 1);
    assert.equal(proof.strong, true);
    assert.equal(proof.code, "1VINRA4");
    assert.deepEqual([...proof.alerts], ["Já tem resultados"]);
    assert.equal(proof.checks.Cidade, "different");
    assert.equal(proof.checks.Distância, "missing");
    assert.equal(safe(incoming, { ...target, name:"Outro nome", sameDate:false }, "review"), true);
    assert.equal(safe(incoming, target, "review", 2), false);
    for (const changes of [{ authorization:"no" }, { authorization:"unknown" },
        { url:"https://timer.example/teste/data/1VINRA4/event.json" }]) {
        assert.equal(safe({ ...incoming, ...changes }, target, "review"), false);
    }
    for (const changes of [{ editionConflict:true }, { technicalComparison:"different" },
        { publicComparison:"missing", urlMatch:false }, { publicComparison:"different", urlMatch:false }]) {
        assert.equal(safe(incoming, { ...target, ...changes }, "review"), false);
    }
});

test("compare technical and public references without an identifiable code or hiding warnings", () => {
    for (const [technicalComparison,publicComparison,level] of [
        ["match","match","match"], ["different","match","partial"], ["match","missing","partial"],
        ["different","different","different"], ["missing","different","different"], ["missing","missing","missing"]
    ]) {
        const proof = evidence(source, { ...event, technicalComparison, publicComparison,
            hasUrls:true, urlMatch:level==="match" }, "probable", 1);
        assert.equal(proof.checks.URL, level);
        assert.equal(proof.strong, false);
    }
    const flagged = evidence({ ...source, authorization:"no", url:"https://test.example/" },
        { ...event, hasResults:true }, "review", 1);
    assert.deepEqual([...flagged.alerts], ["Origem de teste", "Já tem resultados", "Provedor não autorizou"]);
});
test("city, dates, provider authorization, name, distances and competing data require manual review", () => {
    for (const changes of [{ name: "2ª Corrida do Café" }, { sameCity:false }, { sameDate:false }, { distances:[6000] },
        { distances:[] }, { incomplete:true }, { editionConflict:true }, { hasResults:true }, { hasUrls:true }]) {
        assert.equal(safe(source, { ...event, ...changes }), false, JSON.stringify(changes));
    }
    for (const changes of [{ explicitState:false }, { authorization:"no" }, { authorization:"unknown" },
        { incomplete:true }, { name:"" }, { distances:[] }, { url:"https://timer.example/timer-test/data/XX/event.json" }]) {
        assert.equal(safe({ ...source, ...changes }, event), false, JSON.stringify(changes));
    }
});
