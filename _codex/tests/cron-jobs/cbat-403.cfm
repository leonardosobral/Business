<cfscript>
// The harness uses the importer's real failure branch, response and SELECT.
function checkCbat(required boolean condition, required string explanation) {
    if (!arguments.condition) throw(message=arguments.explanation);
    variables.cbatChecks++;
}

function fixtureQuery(required string sql, required struct params) {
    // Both relations are temporary values of this SELECT, including the JSONB metadata.
    var statement = replace(arguments.sql, "news.tb_content_imports", "fixture_links");
    statement = replace(statement, "news.tb_content", "fixture_content");
    var binds = duplicate(arguments.params);
    binds.saved_key = {value=buildImportSourceKey("cbat-noticia-42"), cfsqltype="cf_sql_varchar"};
    binds.body = {value=variables.fixtureBody, cfsqltype="cf_sql_varchar"};
    binds.published = {value=variables.fixturePublished, cfsqltype="cf_sql_bit"};
    return queryExecute("
        WITH fixture_links AS (
            SELECT 123 AS content_id, 'cbat_corridaderua' AS importer_key, :saved_key AS source_key,
                   'cbat-noticia-42' AS source_guid, 'https://cbat.org.br/noticia/42/teste' AS source_url,
                   'saved-hash' AS source_hash,
                   CAST('{""source_pubdate"":""1778611380"",""source_description_html"":""Resumo"",
                          ""source_media_url"":""capa.jpg"",""source_categories"":[""Corrida de Rua""]}' AS jsonb) AS detail_json
        ), fixture_content AS (
            SELECT 123 AS id, 7 AS content_type_id, 'Teste' AS title, :body AS body_html,
                   :published AS published, 'published' AS editorial_status
        )
    " & statement, binds);
}

cbatChecks = 0;
fixtureBody = "<p>Texto completo publicado.</p>";
fixturePublished = true;
fixtureDb = {q=fixtureQuery};
sample = {
    source_id=42, source_guid="cbat-noticia-42", source_url="https://cbat.org.br/noticia/42/teste",
    title="Teste", published_at_raw="1778611380", published_at=createDate(2026,5,12),
    description_html="Resumo", media_url="capa.jpg", categories=["Corrida de Rua"]
};
transaction {
    queryExecute("SET TRANSACTION READ ONLY");
    outcome = simulateDetailFailure(fixtureDb, sample);
    checkCbat(outcome.success AND outcome.erros EQ 0 AND outcome.preserved EQ 1 AND outcome.skipped EQ 1,
        "Isolated 403 on a matching published article should keep the saved copy.");
    checkCbat(outcome.importados EQ 0 AND outcome.duplicados EQ 0 AND outcome.results[1].action EQ "Ignorado",
        "A preserved article is neither imported nor a confirmed duplicate.");
    checkCbat(find("403", outcome.message) AND find("Teste", outcome.message), "Keep a warning in the compact response.");
    checkCbat(!simulateDetailFailure(fixtureDb, sample, 403, 0).success, "Reject a fully blocked batch.");
    checkCbat(!simulateDetailFailure(fixtureDb, sample, 403, 1, true).success, "Explicit reimport must fail.");
    checkCbat(!simulateDetailFailure(fixtureDb, sample, 403, 1, false, "retroactive").success, "Retroactive import must fail.");
    for (code in [200, 401, 404, 429, 500, 503]) {
        checkCbat(!simulateDetailFailure(fixtureDb, sample, code).success, "Unexpected tolerance for HTTP " & code);
    }
    for (field in ["source_guid","source_url","title","published_at_raw","description_html","media_url","categories"]) {
        changed = duplicate(sample);
        changed[field] = field EQ "categories" ? ["Outra categoria"] : "changed";
        outcome = simulateDetailFailure(fixtureDb, changed);
        checkCbat(!outcome.success AND outcome.erros EQ 1 AND outcome.preserved EQ 0, "Must reject changed " & field);
    }
    fixtureBody = "<p> </p>";
    checkCbat(!simulateDetailFailure(fixtureDb, sample).success, "An empty saved body cannot replace a failed read.");
    fixtureBody = "<p>Texto completo.</p>";
    fixturePublished = false;
    checkCbat(!simulateDetailFailure(fixtureDb, sample).success, "A draft is not a published copy.");
    fixturePublished = true;
}

mailItem = duplicate(sample);
savedHtml = '<a href="/cdn-cgi/l/email-protection##abc"><span data-cfemail="abc">Protegido</span></a><p>Texto</p>';
mailItem.body_html = savedHtml;
mailItem.excerpt_text = "Descrição";
mailItem.updated_at_raw = "12/05/2026";
priorHash = buildSourceHash(mailItem);
mailItem.body_html = replace(savedHtml, "abc", "fee1", "all");
checkCbat(onlyCbatEmailMarkupChanged(mailItem, savedHtml, priorHash), "Ignore rotating email markup.");
checkCbat(find("fee1",mailItem.body_html), "Never rewrite the HTML to compare it.");
checkCbat(!onlyCbatEmailMarkupChanged(mailItem, replace(savedHtml,"Texto","Anterior"), priorHash), "Keep genuine text changes.");
mailItem.title = "Título alterado";
checkCbat(!onlyCbatEmailMarkupChanged(mailItem, savedHtml, priorHash), "Keep genuine metadata changes.");
checkCbat(compare(comparableCbatHtml('<a href="/noticia/abc">Link</a>'), '<a href="/noticia/abc">Link</a>') EQ 0,
    "Do not discard other link targets.");
</cfscript>
