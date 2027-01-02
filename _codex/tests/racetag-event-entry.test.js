const test = require("node:test");
const assert = require("node:assert/strict");
const { readFileSync } = require("node:fs");
const { resolve } = require("node:path");

const read = file => readFileSync(resolve(__dirname, "../..", file), "utf8");

test("o botão e o endereço antigo abrem o mesmo importador com o ID da prova", () => {
    const link = read("eventos/form_edicao_or.cfm");
    const legacy = read("api/racezone/index.cfm");
    assert.match(link, /href="\/racetag\/\?id_evento=#qEvento\.id_evento#"/);
    assert.match(legacy, /url="\/racetag\/\?id_evento=#encodeForURL\(URL\.id_evento\)#"/);
    assert.doesNotMatch(legacy, /query_string|URL\.(auto|action|submission_id|url_resultado)\b/i);
    assert.match(legacy, /statuscode="405"/);
});

test("a pré-seleção avulsa exige acesso interno, GET sem submissão e prova ativa", () => {
    const backend = read("racetag/includes/backend.cfm");
    assert.match(backend, /raceTagStandaloneAllowed AND NOT len\(VARIABLES\.raceTagSubmissionId\)\s+AND CGI\.request_method EQ "GET" AND structKeyExists\(URL, "id_evento"\)/);
    assert.match(backend, /WHERE id_evento = <cfqueryparam cfsqltype="cf_sql_integer" value="#URL\.id_evento#"\/>\s+AND ativo = true/);
    assert.match(backend, /FORM\.id_evento = qRaceTagEntry\.id_evento\[1\]/);
    assert.doesNotMatch(backend, /FORM\.url_resultado\s*=\s*URL\./i);
});

test("a conferência mantém o ID antes da análise e exige POST para publicar", () => {
    const form = read("racetag/form.cfm");
    assert.match(form, /NOT VARIABLES\.raceTagAnalyzed AND VARIABLES\.raceTagStandaloneAllowed[^>]*>\s*<input type="hidden" name="id_evento"/);
    assert.match(form, /raceTagPublicUrlValid\(VARIABLES\.raceTagSavedPublicUrl\)/);
    assert.match(form, /CGI\.request_method EQ "POST" AND compareNoCase\(FORM\.action, "processar"\)/);
    assert.match(form, /compare\(FORM\.result_import_csrf, VARIABLES\.raceTagCsrf\)/);
});
