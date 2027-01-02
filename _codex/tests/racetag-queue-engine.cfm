<cfscript>
// Execute from a disposable CommandBox root with a synthetic PostgreSQL fixture.
// The queue and processor are the real implementation. Only the DB procedures
// are synthetic so a late failure can prove rollback without publishing anything.
testPort=createObject("java","java.lang.System").getenv("RACETAG_FIXTURE_PORT");
if (isNull(testPort) OR !reFind("^[0-9]+$",testPort)) {
    throw(type="TestFixture",message="RACETAG_FIXTURE_PORT is required");
}
testRoot=getDirectoryFromPath(getCurrentTemplatePath());
testMappings=duplicate(getApplicationSettings().mappings);
testMappings["/services"]=testRoot & "services";
application action="update" mappings=testMappings datasource="runner_dba" caches={suggestionFixture={
    class="lucee.runtime.cache.ram.RamCache",storage=false,default="object",custom={}
}} datasources={runner_dba={
    class="org.postgresql.Driver",bundleName="org.postgresql.jdbc",bundleVersion="42.2.20",
    connectionString="jdbc:postgresql://127.0.0.1:" & testPort & "/postgres?sslmode=disable&prepareThreshold=0",
    username="postgres",password=""
}};
function check(required boolean pass,required string explanation) {
    if (!arguments.pass) throw(type="TestFixture",message=arguments.explanation);
}

engine=new services.RaceTagQueueProcessor();
check(compare(engine.formatRouteDistance("800"),"800 m") EQ 0,"Distances below one kilometer use meters");
check(compare(engine.formatRouteDistance("999.5"),"999,5 m") EQ 0,"Fractional meters keep their precision below the threshold");
check(compare(engine.formatRouteDistance("1000"),"1 km") EQ 0,"The kilometer threshold is inclusive");
check(compare(engine.formatRouteDistance("1001"),"1,001 km") EQ 0,"A kilometer plus one meter retains its precision");
check(compare(engine.formatRouteDistance("4900"),"4,9 km") EQ 0,"Fractional kilometers are displayed without rounding");
check(engine.formatRouteDistance("0") EQ "" AND engine.formatRouteDistance("invalid") EQ "","Invalid or zero distances are omitted");
sourceInspector=new services.RaceTagReviewSuggestionService();
inspectionBody='{"id":"ABC","startDate":"","place":"<b>Origem</b>"}';
inspection=sourceInspector.describeEventJson(inspectionBody,"ABC",true);
check(inspection.status EQ "ok" AND compare(inspection.text,inspectionBody) EQ 0,
    "The inspector shows the original file even when a date or routes are missing");
check(sourceInspector.describeEventJson(inspectionBody,"abc",true).status EQ "invalid"
    AND sourceInspector.describeEventJson('{"place":"Maceió"}',"ABC",true).status EQ "invalid"
    AND sourceInspector.describeEventJson('{"place":"Maceió"}',"ABC",false).status EQ "ok"
    AND sourceInspector.describeEventJson('[]',"ABC",true).status EQ "invalid",
    "An unrelated ID, missing mandatory ID or non-object cannot be presented as a valid selected file");
catalogueInspection=sourceInspector.describeCatalogueEvent('[{"id":"abc","name":"Outra prova"},{"id":"ABC","name":"Prova alvo","place":""}]',"ABC");
check(catalogueInspection.status EQ "ok" AND deserializeJSON(catalogueInspection.text).name EQ "Prova alvo"
    AND !findNoCase("Outra prova",catalogueInspection.text),"The catalogue inspector returns only the exact case-sensitive event record");
check(sourceInspector.describeCatalogueEvent('[{"id":"abc"}]',"ABC").status EQ "not_found"
    AND sourceInspector.describeCatalogueEvent('[{"id":"ABC"},{"id":"ABC"}]',"ABC").status EQ "ambiguous"
    AND sourceInspector.describeCatalogueEvent('{}',"ABC").status EQ "invalid",
    "A missing or duplicate event never exposes a different record or the full catalogue");
largeInspection=sourceInspector.describeEventJson('{"id":"ABC","other":"' & repeatString("x",256*1024) & '"}',"ABC",true);
check(largeInspection.truncated AND len(largeInspection.text) EQ 256*1024,"The preview is capped even when the source is larger");
check(sourceInspector.inspectSource("not-a-submission").status EQ "unavailable","An invalid modal submission is rejected without reading upstream");
queue=new services.ResultImportQueueService();
oldSubmission="00000000-0000-4000-8000-000000000011";
newSubmission="00000000-0000-4000-8000-000000000012";
canonical="https://resultados.racetag.com.br/fixture/data/ABC/event.json";
publicUrl="https://resultados.racetag.com.br/fixture/" & chr(35) & "/corrida-teste";
approvedAlias="https://chipamazonia.com.br/resultados/data/ABC/event.json";
partnerAlias="https://partner.timing.example.org/cronometrista/provas/data/ABC/event.json";
trustedClient="timer-racezone";

source=engine.automaticSource(canonical,"ABC");
check(structKeyExists(source,"eventId") AND source.eventId EQ "ABC" AND right(source.resultsUrl,12) EQ "results.json","The technical provider URL determines both files and the immutable provider event ID");
check(!source.approvedAlias,"The official provider does not use the custom-origin path");
check(structIsEmpty(engine.automaticSource(canonical,"DEF")),"A conflicting provider event ID is rejected");
check(structIsEmpty(engine.automaticSource(publicUrl)),"Public result URLs require detailed review");
check(structIsEmpty(engine.automaticSource(partnerAlias)),"An arbitrary technical URL without an authenticated partner identity cannot enter automatic processing");
check(structIsEmpty(engine.automaticSource(approvedAlias,"ABC","fixture-timer","racezone")),"A timer code alone does not authorize custom RaceTag sources");
check(structIsEmpty(engine.automaticSource(partnerAlias,"ABC",trustedClient,"other-provider")),"An approved client ID does not authorize other timer adapters");
customSource=engine.automaticSource(approvedAlias,"ABC",trustedClient,"racezone");
check(!structIsEmpty(customSource) AND customSource.approvedAlias AND compare(customSource.eventId,"ABC") EQ 0
    AND compare(customSource.eventUrl,approvedAlias) EQ 0
    AND customSource.resultsUrl EQ "https://chipamazonia.com.br/resultados/data/ABC/results.json",
    "An approved alias uses the specified folder, keeps the case-sensitive provider ID and derives a results file on the same origin");
otherCustomSource=engine.automaticSource(partnerAlias,"ABC",trustedClient,"racezone");
check(!structIsEmpty(otherCustomSource) AND otherCustomSource.approvedAlias
    AND compare(otherCustomSource.resultsUrl,"https://partner.timing.example.org/cronometrista/provas/data/ABC/results.json") EQ 0,
    "The same provider credential can use another partner host and prefix with no domain registration");
check(structIsEmpty(engine.automaticSource(approvedAlias,"abc",trustedClient,"racezone")),"Custom origins also enforce a case-sensitive submitted event ID");
for (invalidAlias in [
    "http://chipamazonia.com.br/resultados/data/ABC/event.json",
    "https://chipamazonia.com.br/resultados/data/%41BC/event.json",
    "https://chipamazonia.com.br/resultados/../data/ABC/event.json",
    "https://chipamazonia.com.br/resultados/data/ABC/results.json",
    "https://user@chipamazonia.com.br/resultados/data/ABC/event.json",
    "https://chipamazonia.com.br:443/resultados/data/ABC/event.json",
    "https://runnerhub.run/resultados/data/ABC/event.json",
    "https://api.roadrunners.run/resultados/data/ABC/event.json",
    "https://preview.openresults.run/resultados/data/ABC/event.json",
    approvedAlias & "?source=other",
    approvedAlias & chr(35) & "other"
]) {
    check(structIsEmpty(engine.automaticSource(invalidAlias,"ABC",trustedClient,"racezone")),
        "Automatic custom sources still require the strict technical HTTPS path on an external domain");
}

check(engine.authorization({openResultsEnabled=true},false,true).state EQ "enabled","Literal live true overrides stale persisted false");
check(engine.authorization({openResultsEnabled=false},true,true).state EQ "disabled","Literal live false overrides stored/default true");
check(engine.authorization(deserializeJSON('{"openResultsEnabled":"true"}')).state EQ "invalid","A string spelling true is not provider confirmation");
check(engine.authorization({openResultsEnabled=1}).state EQ "invalid","Numeric one is not provider confirmation");
check(engine.authorization({},true,true).state EQ "missing","Absent live flag remains distinguishable from affirmative authorisation");
check(engine.authorization({openResultsEnabled=false},true,true,true,true).overrideAccepted,"Operator manual override remains available to internal admin");
for (strictProviderPayload in [{},{openResultsEnabled=false},deserializeJSON('{"openResultsEnabled":"true"}'),
        {openResultsEnabled=1},deserializeJSON('{"openResultsEnabled":null}')]) {
    strictCatalogueDecision=engine.authorization(strictProviderPayload,true,true,true,true,true);
    check(!strictCatalogueDecision.standardAllowed AND !strictCatalogueDecision.processingAllowed
        AND !strictCatalogueDecision.overrideAvailable AND !strictCatalogueDecision.overrideAccepted,
        "A catalogue discovery does not fall back to saved authorization or permit an administrator override");
}
check(engine.authorization({openResultsEnabled=true},false,true,true,true,true).processingAllowed,
    "Catalogue discoveries are permitted when the current provider payload gives a literal boolean true");

check(queue.processingCandidate(oldSubmission,true,0).recordcount EQ 0,"The old pending call is hidden by a newer submission of the same event");
check(queue.processingCandidate(newSubmission,false,99).recordcount EQ 0,"The newest submission stays outside an unrelated account");
check(queue.processingCandidate(newSubmission,false,20).recordcount EQ 1,"The latest call with an active event can be selected by the integrated account");
check(engine.process(oldSubmission,false,20,123).status EQ "ignorado","The process entry point rejects a stale submission without requesting its source");
check(engine.process(newSubmission,false,99,123).status EQ "ignorado","The process entry point rejects a foreign submission without requesting its source");
check(engine.process(newSubmission,true,0,0).message EQ "Submissão indisponível para processamento.","A manual call still requires a real actor");
check(engine.processScheduled(oldSubmission).status EQ "ignorado","Cron refuses a stale submission before requesting its source");
check(queue.scheduledCandidate() EQ newSubmission,"Cron selects the latest linked canonical pending item");
queryExecute("UPDATE tb_resultados_importacoes SET external_event_id='abc' WHERE id_resultado_importacao=12");
check(queue.scheduledCandidate() EQ "","Cron excludes mismatched source IDs case-sensitively");
queryExecute("UPDATE tb_resultados_importacoes SET external_event_id=NULL WHERE id_resultado_importacao=12");
queue.deferProcessing(newSubmission,true,0,"Waiting for the provider");
check(queue.scheduledCandidate() EQ "","Cron does not hammer a deferred source or process the older pending call");
queryExecute("UPDATE tb_resultados_importacoes SET data_atualizacao=now()-interval '2 hours' WHERE id_resultado_importacao=12");
check(queue.scheduledCandidate() EQ newSubmission,"A deferred submission can be picked up once the cooldown expires");
filters={days=0,search="",status="pendente",status_publicacao="",cod_timer="",client_id="",event_group=""};
check(arrayToList(queue.batchCandidates(filters,false,20)) EQ newSubmission,"Batch only selects the grouped latest candidate in its scope");
transaction {
    searchFilters=duplicate(filters);
    searchFilters.page=1;
    searchFilters.link="";
    queryExecute("UPDATE tb_resultados_importacoes SET
        url_resultado='https://resultados.racetag.com.br/bikedracena/data/ORAAF3/event.json',
        url_resultado_publica='https://resultados.racetag.com.br/bikedracena/##/desafio-caiua',
        tag_evento_informada='etapa-sul',id_evento_informado=901");
    for (miss in ["bike","BIKEDRACENA","oraaf","event.json","desafio-caiua","' OR true --"]) {
        searchFilters.search=miss;
        searchPage=queue.queue(searchFilters,false,20);
        check(searchPage.total EQ 0 AND searchPage.rows.recordCount EQ 0 AND searchPage.summary.pendentes[1] EQ 0
            AND !arrayLen(queue.batchCandidates(searchFilters,false,20)),"Text must not match hidden URLs or partial codes: " & miss);
    }
    for (hit in ["Corrida de Teste","corrida-teste","etapa sul","12","620","901",newSubmission,"oraaf3",
            "https://resultados.racetag.com.br/bikedracena/data/ORAAF3/event.json",
            "resultados.racetag.com.br/bikedracena/##/desafio-caiua"]) {
        searchFilters.search=hit;
        searchPage=queue.queue(searchFilters,false,20);
        check(searchPage.total EQ 1 AND searchPage.rows.submission_id[1] EQ newSubmission
            AND searchPage.summary.pendentes_para_lote[1] EQ 1 AND arrayToList(queue.batchCandidates(searchFilters,false,20)) EQ newSubmission,
            "Names, tags, identifiers, full codes and explicit URLs filter both the queue and the batch: " & hit);
    }
    check(!queue.queue(searchFilters,false,99).total,"An explicit URL cannot escape account scoping");
    queryExecute("UPDATE tb_evento_corridas SET nome_evento='Bike - Etapa Sul' WHERE id_evento=620");
    searchFilters.search="bike - etapa sul";
    check(queue.queue(searchFilters,false,20).total EQ 1,"A pasted event name keeps matching with spaces and punctuation");
    queryExecute("UPDATE tb_resultados_importacoes SET id_evento=NULL,tag_evento_informada=NULL,
        url_resultado_publica='https://resultados.racetag.com.br/bikedracena/##/1-nac-bike'");
    searchFilters.link="sem";
    for (hit in ["bike","NAC BIKE","1-nac-bike"]) {
        searchFilters.search=hit;
        check(queue.queue(searchFilters,false,20).total EQ 1,"An unlinked event remains searchable by its displayed title: " & hit);
    }
    queryExecute("UPDATE tb_resultados_importacoes SET url_resultado_publica='https://resultados.racetag.com.br/bikedracena/',
        external_account_id='bike-team',url_resultado='https://resultados.racetag.com.br/bikedracena/data/ABC/event.json'");
    searchFilters.search="bike";
    check(!queue.queue(searchFilters,true,0).total,"A timer directory and external account are not event tags");
    searchFilters.search="ABC";
    check(queue.queue(searchFilters,true,0).total EQ 1,"A code made of letters alone is a valid full code");
    queryExecute("UPDATE tb_resultados_importacoes SET url_resultado='https://timer.example/data/47116/event.json'");
    searchFilters.search="47116";
    check(queue.queue(searchFilters,true,0).total EQ 1,"Numeric codes are searchable on a private timer domain");
    transaction action="rollback";
}
function setFixtureSource(required string sourceUrl, required numeric submissionNumber) {
    queryExecute("UPDATE tb_resultados_importacoes SET url_resultado=:technical_url WHERE id_resultado_importacao=:submission",
        {technical_url={value=arguments.sourceUrl,cfsqltype="cf_sql_varchar"},
         submission={value=arguments.submissionNumber,cfsqltype="cf_sql_bigint"}});
}
setFixtureSource(approvedAlias,11);
setFixtureSource(approvedAlias,12);
check(queue.scheduledCandidate() EQ "","Cron excludes an untrusted client's custom URL");
queryExecute("UPDATE tb_resultados_importacoes SET client_id='timer-racezone' WHERE id_resultado_importacao IN (11,12)");
queryExecute("UPDATE tb_conta_integracoes_resultados SET client_id='timer-racezone' WHERE id_conta=20");
check(queue.scheduledCandidate() EQ newSubmission,"Cron selects the latest linked pending item for the trusted provider on Chip Amazônia");
transaction {
    // Same timer and exact code as the catalogue, without a prior import,
    // matching public slug or a manual decision. The event already has results.
    queryExecute("UPDATE tb_resultados_importacoes SET id_evento=NULL,
        url_resultado='https://timer.example/resultados/data/1VINRA4/event.json',
        url_resultado_publica='https://timer.example/resultados/##/outro-titulo'");
    queryExecute("UPDATE tb_evento_corridas SET url_wiclax='https://www.timer.example/resultados/data/1VINRA4/event.json',
        url_resultado='https://www.timer.example/resultados/##/social' WHERE id_evento=620");
    byCode=queue.submission(newSubmission,false,20);
    check(byCode.suggested_event_id[1] EQ 620 AND byCode.link_source[1] EQ "url"
        AND !val(byCode.id_evento[1] ?: "") AND !val(byCode.saved_link_event_id[1] ?: "")
        AND queue.submission(newSubmission,false,99).recordCount EQ 0,
        "The technical alias resolves without a GET write, forged manual decision or cross-account access");
    check(queue.scheduledCandidate() EQ newSubmission AND arrayToList(queue.batchCandidates(filters,false,20)) EQ newSubmission,
        "The latest update reaches cron and batch without opening the review");
    codeFilters=duplicate(filters);
    codeFilters.page=1;
    codeFilters.link="sem";
    check(queue.queue(codeFilters,false,20).total EQ 0,"The match leaves Sem vínculo");
    codeFilters.link="com";
    check(queue.queue(codeFilters,false,20).total EQ 1,"The match counts once in Com vínculo");
    queue.deferProcessing(newSubmission,true,0,"O provedor desautorizou o envio dos resultados.",false,"authorization_denied");
    check(queue.submission(newSubmission,true,0).triage_status[1] EQ "nao_importar"
        AND queue.scheduledCandidate() EQ "" AND !arrayLen(queue.batchCandidates(filters,false,20)),
        "A linked group still respects provider denial and the recheck delay");
    queryExecute("UPDATE tb_resultados_importacoes SET erro_codigo=NULL,erro_detalhe=NULL");
    queryExecute("UPDATE tb_resultados_importacoes SET external_event_id='1vinra4' WHERE id_resultado_importacao=12");
    check(queue.scheduledCandidate() EQ "" AND !queue.submission(newSubmission,true,0).event_active[1],
        "An older call cannot mask a conflicting ID on the latest alias");
    queryExecute("UPDATE tb_resultados_importacoes SET external_event_id=NULL");
    queryExecute("INSERT INTO tb_evento_corridas (id_evento,nome_evento,tag,data_inicial,data_final,url_wiclax)
        SELECT 621,'Outro cadastro','outro-cadastro',data_inicial,data_final,
            'https://timer.example/resultados/data/1VINRA4/event.json' FROM tb_evento_corridas WHERE id_evento=620");
    check(queue.submission(newSubmission,true,0).link_source[1] EQ "ambiguous" AND queue.scheduledCandidate() EQ "",
        "An exact and an alias match on different targets require review");
    queryExecute("UPDATE tb_evento_corridas SET url_wiclax=NULL,
        url_resultado='https://timer.example/resultados/##/outro-titulo' WHERE id_evento=621");
    check(queue.submission(newSubmission,true,0).link_source[1] EQ "ambiguous" AND queue.scheduledCandidate() EQ "",
        "Conflicting public and technical references do not pick an arbitrary winner");
    queryExecute("UPDATE tb_evento_corridas SET ativo=false WHERE id_evento=621");
    check(queue.scheduledCandidate() EQ newSubmission,"An inactive candidate is excluded");
    queryExecute("UPDATE tb_evento_corridas SET url_resultado='https://timer.example/resultados/##/outro-titulo' WHERE id_evento=620");
    for (differentPath in ["other.example/resultados/data/1VINRA4","www.timer.example/outro/data/1VINRA4",
            "www.timer.example/resultados/data/1vinra4","www.timer.example/resultados/data/1VINRA42"]) {
        queryExecute("UPDATE tb_evento_corridas SET url_wiclax=:url WHERE id_evento=620",
            {url={value="https://" & differentPath & "/event.json",cfsqltype="cf_sql_varchar"}});
        check(!queue.submission(newSubmission,true,0).event_active[1] AND queue.scheduledCandidate() EQ "",
            "A matching public slug cannot override a different technical identity: " & differentPath);
    }
    queryExecute("UPDATE tb_evento_corridas SET url_wiclax=NULL WHERE id_evento=620");
    check(queue.scheduledCandidate() EQ newSubmission,"Keep legacy matching when only a public reference is registered");
    queryExecute("UPDATE tb_resultados_importacoes SET url_resultado='https://www.timer.example/resultados/data/1VINRA4/event.json'");
    queryExecute("UPDATE tb_evento_corridas SET url_resultado=NULL,
        url_wiclax='https://timer.example/resultados/data/1VINRA4/event.json' WHERE id_evento=620");
    check(queue.scheduledCandidate() EQ newSubmission,"The www alias works in either direction");
    queryExecute("UPDATE tb_resultados_importacoes SET url_resultado='https://resultados.racetag.com.br/crono/data/ABC/event.json'");
    queryExecute("UPDATE tb_evento_corridas SET url_wiclax='https://result.racetag.com.br/crono/data/ABC/event.json' WHERE id_evento=620");
    check(queue.scheduledCandidate() EQ newSubmission,"The official RaceTag hosts are equivalent for the same timer and ID");
    queryExecute("UPDATE tb_resultados_importacoes SET url_resultado=replace(url_resultado,'/crono/','/crono-test/')");
    queryExecute("UPDATE tb_evento_corridas SET url_wiclax=replace(url_wiclax,'/crono/','/crono-test/') WHERE id_evento=620");
    check(queue.scheduledCandidate() EQ "","Host expansion does not promote test origins");
    transaction action="rollback";
}
setFixtureSource(partnerAlias,11);
setFixtureSource(partnerAlias,12);
check(queue.scheduledCandidate() EQ newSubmission,"Cron also selects another technical origin from that provider without a separate registration");
check(arrayToList(queue.batchCandidates(filters,false,20)) EQ newSubmission,"Batch includes the partner origin without sending the older item");
check(arrayLen(queue.batchCandidates(filters,false,99)) EQ 0,"A custom origin does not broaden a batch account's scope");
transaction {
    otherSubmission="00000000-0000-4000-8000-000000000021";
    queryExecute("UPDATE tb_resultados_importacoes SET data_recebimento=now()-interval '6 hours' WHERE id_resultado_importacao=11");
    queryExecute("UPDATE tb_resultados_importacoes SET data_recebimento=now()-interval '5 hours',
        data_atualizacao=now()-interval '2 hours' WHERE id_resultado_importacao=12");
    queryExecute("INSERT INTO tb_evento_corridas (id_evento,nome_evento,tag,data_inicial,data_final)
        VALUES (621,'Outra Corrida de Teste','outra-corrida-teste','2026-11-28','2026-11-28')");
    queryExecute("INSERT INTO tb_resultados_importacoes
        (id_resultado_importacao,public_id,id_evento,client_id,url_resultado,url_resultado_publica,data_recebimento)
        VALUES (21,CAST(:other AS uuid),621,'timer-racezone','https://partner.timing.example.org/outro/data/DEF/event.json',
            'https://partner.timing.example.org/outro/',now()-interval '3 hours')",
        {other={value=otherSubmission,cfsqltype="cf_sql_varchar"}});
    check(queue.scheduledCandidate() EQ otherSubmission,"A deferred source returns to the queue relative to its most recent check");
    queryExecute("UPDATE tb_resultados_importacoes SET erro_codigo=NULL WHERE id_resultado_importacao=12");
    check(queue.scheduledCandidate() EQ newSubmission,"An older eligible race is processed ahead of the newer group");
    transaction action="rollback";
}
setFixtureSource(canonical,11);
check(queue.scheduledCandidate() EQ "" AND arrayLen(queue.batchCandidates(filters,false,20)) EQ 0,
    "Custom origins do not bypass the competing-source guard for a linked event");
queryExecute("UPDATE tb_resultados_importacoes SET open_results_enabled=false WHERE id_resultado_importacao=11");
check(queue.submission(oldSubmission,false,20).triage_status[1] EQ "nao_importar"
    AND queue.scheduledCandidate() EQ "" AND arrayLen(queue.batchCandidates(filters,false,20)) EQ 0,
    "Separating a competing source in Não importar does not silently resolve the source conflict");
queryExecute("UPDATE tb_resultados_importacoes SET open_results_enabled=true WHERE id_resultado_importacao=11");
setFixtureSource("https://admin.openresults.run/resultados/data/ABC/event.json",11);
setFixtureSource("https://admin.openresults.run/resultados/data/ABC/event.json",12);
check(queue.scheduledCandidate() EQ "","Cron excludes platform-owned hostnames even for the trusted provider");
queryExecute("UPDATE tb_resultados_importacoes SET client_id='fixture-timer' WHERE id_resultado_importacao IN (11,12)");
queryExecute("UPDATE tb_conta_integracoes_resultados SET client_id='fixture-timer' WHERE id_conta=20");
setFixtureSource(canonical,11);
setFixtureSource(canonical,12);
filters.search="not the tracked event";
check(arrayLen(queue.batchCandidates(filters,false,20)) EQ 0,"Batch respects filters");

transaction {
    // Simulate a grouped row in the pending queue with older versions, including
    // records sharing its receive timestamp, and another arrival after display.
    queryExecute("ALTER TABLE public.tb_resultados_importacoes ADD COLUMN idempotency_key text");
    queryExecute("UPDATE public.tb_resultados_importacoes SET data_recebimento=timestamp '2026-11-28 16:01',
        idempotency_key='discard-fixture-' || id_resultado_importacao WHERE id_resultado_importacao IN (11,12)");
    queryExecute("UPDATE public.tb_resultados_importacoes SET status_processamento='falhou',tentativas=1,
        erro_codigo='ProcedureError',erro_detalhe='Synthetic failure before discard'
        WHERE id_resultado_importacao=11");
    queryExecute("INSERT INTO public.tb_resultados_importacoes
        (id_resultado_importacao,public_id,id_evento,client_id,external_account_id,url_resultado,url_resultado_publica,
            data_recebimento,status_processamento,erro_codigo)
        SELECT sample.number,CAST('00000000-0000-4000-8000-' || lpad(CAST(sample.number AS text),12,'0') AS uuid),
            original.id_evento,sample.client,sample.account,
            CASE WHEN sample.number=906 THEN replace(original.url_resultado,'/ABC/','/OTHER/')
                ELSE original.url_resultado END,
            original.url_resultado_publica,CAST(sample.received AS timestamp),sample.status,sample.error_code
        FROM public.tb_resultados_importacoes original CROSS JOIN (VALUES
            (901,'fixture-timer',NULL,          '2026-11-28 15:30','processado',NULL),
            (902,'fixture-timer',NULL,          '2026-11-28 15:40','processando',NULL),
            (903,'fixture-timer',NULL,          '2026-11-28 15:20','pendente',NULL),
            (904,'fixture-timer',NULL,          '2026-11-28 15:50','pendente',NULL),
            (906,'fixture-timer',NULL,          '2026-11-28 15:50','pendente',NULL),
            (907,'fixture-timer','other-tenant','2026-11-28 15:50','pendente',NULL),
            (908,'different-client',NULL,      '2026-11-28 15:50','pendente',NULL),
            (909,'fixture-timer',NULL,          '2026-11-28 15:35','cancelado','superseded')
        ) AS sample(number,client,account,received,status,error_code)
        WHERE original.id_resultado_importacao=12");
    discardFilters=duplicate(filters);
    discardFilters.search=canonical;
    discardFilters.page=1;
    activeDiscard=queue.queue(discardFilters,false,20);
    check(activeDiscard.total EQ 1 AND activeDiscard.rows.submission_id[1] EQ newSubmission,
        "The grouped list exposes the displayed pending version, not its earlier calls");
    check(queue.discardSubmissions(newSubmission,false,99,true) EQ 0,
        "A grouped discard is not available from another Business account");
    queryExecute("UPDATE public.tb_resultados_importacoes SET status_processamento='processando' WHERE id_resultado_importacao=12");
    check(queue.discardSubmissions(newSubmission,false,20,true) EQ 0
        AND queue.submission(oldSubmission,false,20).queue_status[1] EQ "falhou",
        "If the selected version starts processing, the grouped request leaves its earlier calls alone");
    queryExecute("UPDATE public.tb_resultados_importacoes SET status_processamento='pendente' WHERE id_resultado_importacao=12");

    nextDiscard="00000000-0000-4000-8000-000000000905";
    queryExecute("INSERT INTO public.tb_resultados_importacoes
        (id_resultado_importacao,public_id,id_evento,client_id,url_resultado,url_resultado_publica,data_recebimento)
        SELECT 905,CAST(:id AS uuid),id_evento,client_id,url_resultado,url_resultado_publica,data_recebimento
        FROM public.tb_resultados_importacoes WHERE id_resultado_importacao=12",
        {id={value=nextDiscard,cfsqltype="cf_sql_varchar"}});
    check(queue.discardSubmissions(newSubmission,false,20,true) EQ 3,
        "Grouped discard cancels the selected call, earlier pending calls and failures only");
    discardRows=queryExecute("SELECT string_agg(status_processamento,',' ORDER BY id_resultado_importacao) AS states
        FROM public.tb_resultados_importacoes");
    check(discardRows.states[1] EQ
        "cancelado,cancelado,processado,processando,pendente,cancelado,pendente,pendente,pendente,pendente,cancelado",
        "The new arrival, processing, published and archived rows, and other sources/tenants remain unchanged");
    discardAudit=queryExecute("SELECT CAST(public_id AS text) AS submission_id,idempotency_key,erro_codigo,erro_detalhe,tentativas
        FROM public.tb_resultados_importacoes WHERE id_resultado_importacao=11");
    check(discardAudit.submission_id[1] EQ oldSubmission AND discardAudit.idempotency_key[1] EQ "discard-fixture-11"
        AND discardAudit.erro_codigo[1] EQ "ProcedureError" AND discardAudit.erro_detalhe[1] EQ "Synthetic failure before discard"
        AND discardAudit.tentativas[1] EQ 1,
        "Discard keeps the submission, idempotency key, diagnostics and attempts");
    check(queryExecute("SELECT count(*) AS n FROM public.tb_resultados WHERE id_evento=620 AND nome='Resultado anterior'").n[1] EQ 1,
        "Discard leaves the event's existing published results intact");
    activeDiscard=queue.queue(discardFilters,false,20);
    check(activeDiscard.total EQ 1 AND activeDiscard.rows.submission_id[1] EQ nextDiscard
        AND queue.discardSubmissions(newSubmission,false,20,true) EQ 0,
        "The next version remains queued, even if the old discard is posted again");
    discardFilters.status="cancelado";
    check(queue.queue(discardFilters,false,20).total EQ 3,"Discarded calls remain visible through the canceled filter");
    discardHistory=duplicate(discardFilters);
    discardHistory.search="";
    discardHistory.status="";
    discardHistory.event_group=activeDiscard.rows.event_group[1];
    check(queue.queue(discardHistory,false,20).rows.recordCount EQ 8,"Full event history still shows all of the group's calls");

    queryExecute("UPDATE public.tb_resultados_importacoes SET status_processamento='pendente' WHERE id_resultado_importacao=12");
    check(queue.discardSubmissions(nextDiscard,false,20) EQ 1 AND queue.submission(newSubmission,false,20).queue_status[1] EQ "pendente",
        "An individual discard from history touches just the selected call");
    check(queue.discardSubmissions(newSubmission,false,20,true) EQ 1,"Grouped discard removes the remaining pending call");
    discardFilters.status="pendente";
    check(queue.queue(discardFilters,false,20).total EQ 0,"No older pending call reappears in the active group after discard");
    transaction action="rollback";
}

transaction {
    invalidFilters=duplicate(filters);
    invalidFilters.search="";
    invalidFilters.page=1;
    queryExecute("UPDATE public.tb_resultados_importacoes SET tentativas=2 WHERE id_resultado_importacao=12");
    queue.deferProcessing(newSubmission,false,20,"Temporary upstream error",false,"provider_unavailable");
    transientCheck=queue.submission(newSubmission,false,20);
    check(transientCheck.queue_status[1] EQ "pendente" AND transientCheck.erro_codigo[1] EQ "queue_check_deferred:provider_unavailable",
        "A temporary provider error is still pending and eligible after cooldown");
    check(!queue.failInvalidEvent(oldSubmission,false,20,0)
        AND !queue.failInvalidEvent(newSubmission,false,99,2)
        AND !queue.failInvalidEvent(newSubmission,false,20,1),
        "Invalid event disposition cannot change an older, out-of-scope or concurrently attempted submission");
    preciseFailure="O event.json não contém percursos no campo routes.";
    check(queue.failInvalidEvent(newSubmission,false,20,2,false,preciseFailure),
        "Invalid event disposition records a failure on the latest scoped submission");
    invalidCheck=queue.submission(newSubmission,false,20);
    check(invalidCheck.queue_status[1] EQ "falhou" AND invalidCheck.erro_codigo[1] EQ "invalid_event"
        AND compare(invalidCheck.erro_detalhe[1],preciseFailure) EQ 0 AND invalidCheck.tentativas[1] EQ 3,
        "The invalid snapshot is stored as a failure with the exact diagnostic and attempt");
    check(queue.submission(oldSubmission,false,20).queue_status[1] EQ "pendente"
        AND queue.queue(invalidFilters,false,20).total EQ 0
        AND queue.scheduledCandidate() EQ ""
        AND arrayLen(queue.batchCandidates(invalidFilters,false,20)) EQ 0,
        "The invalid event disappears from pending without promoting its earlier submission or retrying automatically");
    invalidFilters.status="falhou";
    failedInvalid=queue.queue(invalidFilters,false,20);
    check(failedInvalid.total EQ 1 AND failedInvalid.rows.submission_id[1] EQ newSubmission
        AND !failedInvalid.rows.can_retry_procedure_error[1] AND arrayLen(queue.batchCandidates(invalidFilters,false,20)) EQ 0
        AND !queue.failInvalidEvent(newSubmission,false,20,3) AND !queue.failInvalidEvent(newSubmission,false,20,3,true),
        "The invalid event remains visible in failures without another failure attempt or procedure retry");
    check(queryExecute("SELECT count(*) AS n FROM public.tb_resultados WHERE id_evento=620 AND nome='Resultado anterior'").n[1] EQ 1,
        "An invalid upstream event does not change published results");
    correctedSubmission="00000000-0000-4000-8000-000000000913";
    queryExecute("INSERT INTO public.tb_resultados_importacoes
        (id_resultado_importacao,public_id,id_evento,client_id,url_resultado,url_resultado_publica,data_recebimento)
        SELECT 913,CAST(:next_id AS uuid),id_evento,client_id,url_resultado,url_resultado_publica,data_recebimento+interval '1 second'
        FROM public.tb_resultados_importacoes WHERE id_resultado_importacao=12",
        {next_id={value=correctedSubmission,cfsqltype="cf_sql_varchar"}});
    check(queue.scheduledCandidate() EQ correctedSubmission,"A later submission of the same event can still be validated");
    transaction action="rollback";
}

// Manual review is a view of latest pending submissions, not a queue state change.
reviewFilters=duplicate(filters);
reviewFilters.search="";
reviewFilters.page=1;
reviewFilters.link="revisao";
transaction {
    holdOlder="00000000-0000-4000-8000-000000001660";
    holdCurrent="00000000-0000-4000-8000-000000001661";
    holdOtherTenant="00000000-0000-4000-8000-000000001662";
    holdNewer="00000000-0000-4000-8000-000000001663";
    holdTechnical="https://resultados.racetag.com.br/fixture/data/HoldReview/event.json";
    holdPublic="https://resultados.racetag.com.br/fixture/" & chr(35) & "/fixture-hold-review";
    holdURLs={technical={value=holdTechnical,cfsqltype="cf_sql_varchar"},public_url={value=holdPublic,cfsqltype="cf_sql_varchar"}};
    queryExecute("INSERT INTO tb_resultados_importacoes
        (id_resultado_importacao,public_id,client_id,external_account_id,url_resultado,url_resultado_publica,data_recebimento,data_atualizacao,
         open_results_enabled,tentativas,erro_codigo,erro_detalhe)
        SELECT number,CAST(uuid AS uuid),client,account,:technical,:public_url,now()+seconds*interval '1 second',now(),
               enabled,attempts,code,details
        FROM (VALUES
            (1660,'00000000-0000-4000-8000-000000001660','fixture-timer',NULL,1,true,0,CAST(NULL AS text),CAST(NULL AS text)),
            (1661,'00000000-0000-4000-8000-000000001661','fixture-timer',NULL,2,true,2,'upstream_evidence','Original upstream diagnostic'),
            (1662,'00000000-0000-4000-8000-000000001662','fixture-timer','other-team',2,true,0,NULL,NULL)
        ) source_data(number,uuid,client,account,seconds,enabled,attempts,code,details)",holdURLs);

    beforeHold=queue.submission(holdCurrent,false,20);
    holdGroup=beforeHold.event_group[1];
    holdPredicates={group_id={value=holdGroup,cfsqltype="cf_sql_varchar"}};
    holdFilters=duplicate(reviewFilters);
    holdFilters.search="fixture-hold-review";
    holdFilters.link="sem";
    check(queue.queue(holdFilters,false,20).total EQ 1 AND beforeHold.queue_status[1] EQ "pendente",
        "The eligible unlinked source starts as one operational pending event");
    queryExecute("INSERT INTO tb_log(log_item,log_item_id,log_user,site)
        VALUES ('result_import_awaiting_data',:group_id,'wrong-site','API'),('unrelated_action',:group_id,'wrong-action','RH')",holdPredicates);
    check(queue.submission(holdCurrent,false,20).queue_status[1] EQ "pendente",
        "Unrelated actions and records outside the trusted Business log site do not pause a group");
    check(!queue.setAwaitingData(holdOlder,123,true) AND !queue.setAwaitingData(holdCurrent,0,true)
        AND !queue.setAwaitingData(newSubmission,123,true) AND !queue.setAwaitingData(holdCurrent,123,false),
        "A stale submission, missing operator or already-linked event cannot be placed on hold; only a valid hold can be reopened");
    check(queue.setAwaitingData(holdCurrent,123,true),"The operator explicitly sets the unlinked event aside for missing data");
    queue.setAwaitingData(holdCurrent,123,true);
    check(queryExecute("SELECT count(*) AS n FROM tb_log
        WHERE log_item='result_import_awaiting_data' AND log_item_id=:group_id AND site='RH'",holdPredicates).n[1] EQ 1,
        "Repeating the request does not append duplicate Business hold decisions");
    holdPending=queue.queue(holdFilters,false,20);
    check(holdPending.total EQ 0 AND holdPending.rows.recordCount EQ 0 AND holdPending.summary.pendentes[1] EQ 0
        AND holdPending.summary.aguardando_dados[1] EQ 1,
        "An event awaiting data leaves Sem vínculo and the pending counts but remains counted separately");
    holdFilters.link="";
    check(queue.queue(holdFilters,false,20).total EQ 0 AND queue.submission(holdOtherTenant,true,0).queue_status[1] EQ "pendente",
        "The hold also leaves all pending and does not spill to another external account on the same URL");
    holdFilters.status="aguardando_dados";
    holdView=queue.queue(holdFilters,false,20);
    check(holdView.total EQ 1 AND holdView.rows.recordCount EQ 1 AND holdView.rows.submission_id[1] EQ holdCurrent
        AND holdView.rows.queue_status[1] EQ "aguardando_dados" AND queue.queue(holdFilters,false,99).total EQ 0,
        "Aguardando dados displays the latest held submission once and respects account visibility");
    queryExecute("UPDATE tb_resultados_importacoes SET open_results_enabled=false WHERE id_resultado_importacao=1661");
    check(queue.submission(holdCurrent,false,20).triage_status[1] EQ "aguardando_dados"
        AND queue.queue(holdFilters,false,20).summary.nao_importar[1] EQ 0,
        "An explicit awaiting-data decision takes precedence over the webhook flag");
    queryExecute("UPDATE tb_resultados_importacoes SET open_results_enabled=true WHERE id_resultado_importacao=1661");
    holdHistory=duplicate(holdFilters);
    holdHistory.status="";
    holdHistory.event_group=holdGroup;
    check(queue.queue(holdHistory,false,20).rows.recordCount EQ 2,
        "Setting a group aside preserves the full history and both submitted records");
    duringHold=queue.submission(holdCurrent,false,20);
    check(duringHold.status_processamento[1] EQ "pendente" AND duringHold.tentativas[1] EQ 2
        AND duringHold.erro_codigo[1] EQ "upstream_evidence" AND duringHold.erro_detalhe[1] EQ "Original upstream diagnostic"
        AND duringHold.data_atualizacao[1] EQ beforeHold.data_atualizacao[1]
        AND duringHold.open_results_enabled[1] EQ beforeHold.open_results_enabled[1],
        "The internal hold preserves the submitted processing status, diagnostics, attempts, timestamp and authorization hint");

    queryExecute("INSERT INTO tb_resultados_importacoes
        (id_resultado_importacao,public_id,client_id,url_resultado,url_resultado_publica,data_recebimento)
        VALUES (1663,CAST(:uuid AS uuid),'fixture-timer',:technical,:public_url,now()+interval '1 minute')",
        {uuid={value=holdNewer,cfsqltype="cf_sql_varchar"},technical=holdURLs.technical,public_url=holdURLs.public_url});
    holdView=queue.queue(holdFilters,false,20);
    check(holdView.total EQ 1 AND holdView.rows.submission_id[1] EQ holdNewer AND holdView.rows.group_total[1] EQ 3
        AND !queue.setAwaitingData(holdCurrent,123,false),
        "A new webhook in the same group inherits the hold, and a stale page cannot reopen the superseded submission");
    queryExecute("INSERT INTO tb_evento_corridas (id_evento,nome_evento,tag,url_wiclax,data_inicial,data_final)
        VALUES (1664,'Synthetic Research Hold','fixture-research-hold',:technical,'2026-11-28','2026-11-28')",{technical=holdURLs.technical});
    queryExecute("UPDATE tb_resultados_importacoes SET url_resultado='https://resultados.racetag.com.br/fixture/data/OtherReview/event.json'
        WHERE id_resultado_importacao=1662");
    queryExecute("UPDATE tb_resultados_importacoes SET status_processamento='cancelado' WHERE id_resultado_importacao IN (11,12)");
    holdBatch=duplicate(holdFilters);
    holdBatch.search="HoldReview";
    holdBatch.status="pendente";
    holdBatch.link="com";
    check(queue.submission(holdNewer,false,20).suggested_event_id[1] EQ 1664
        AND !queue.processingCandidate(holdNewer,false,20).recordcount AND !arrayLen(queue.batchCandidates(holdBatch,false,20))
        AND queue.scheduledCandidate() EQ "" AND engine.processScheduled(holdNewer).status EQ "ignorado",
        "Even if the catalogue now identifies the event, review hold takes precedence over eligibility or provider authorization");
    check(queue.setAwaitingData(holdNewer,123,false),"The operator can explicitly return the held group to the pending queue");
    check(queue.queue(holdFilters,false,20).total EQ 0 AND queue.queue(holdBatch,false,20).total EQ 1
        AND arrayToList(queue.batchCandidates(holdBatch,false,20)) EQ holdNewer AND queue.scheduledCandidate() EQ holdNewer
        AND queryExecute("SELECT count(*) AS n FROM tb_log
             WHERE log_item='result_import_resume_data' AND log_item_id=:group_id AND site='RH'",holdPredicates).n[1] EQ 1,
        "The newest submission becomes eligible after reopening without changing the hold history");
    transaction action="rollback";
}
function expectReview(required string expectedReason) {
    var view=queue.queue(reviewFilters,true,0);
    var expectedCount=len(arguments.expectedReason) ? 1 : 0;
    check(view.rows.recordCount EQ expectedCount AND view.summary.pendentes_revisao[1] EQ expectedCount,
        "Manual review list and count agree for " & (arguments.expectedReason ?: "no blocker"));
    if (expectedCount) {
        check(view.rows.submission_id[1] EQ newSubmission AND view.rows.manual_review_reason[1] EQ arguments.expectedReason,
            "Only the latest pending submission shows reason " & arguments.expectedReason);
    }
}
transaction {
    // A saved link resolves the link review, not a separate processing blocker.
    queryExecute("UPDATE tb_resultados_importacoes SET id_evento=NULL WHERE id_resultado_importacao IN (11,12)");
    splitFilters=duplicate(reviewFilters);
    splitFilters.link="sem";
    unlinkedTab=queue.queue(splitFilters,true,0);
    check(unlinkedTab.total EQ 1 AND unlinkedTab.rows.submission_id[1] EQ newSubmission
        AND unlinkedTab.rows.manual_review_reason[1] EQ "no_link"
        AND unlinkedTab.summary.pendentes_bloqueados[1] EQ 0,
        "Only the current unlinked submission appears for linking and does not count as a linked blocker");

    queue.deferProcessing(newSubmission,true,0,"O provedor desautorizou o envio dos resultados.");
    check(queue.saveManualLink(newSubmission,620,0,123).status EQ "saved","The pending source can be linked without importing");
    unlinkedTab=queue.queue(splitFilters,true,0);
    check(unlinkedTab.total EQ 0 AND unlinkedTab.rows.recordCount EQ 0,
        "Saving the link removes the submission from the unlinked tab despite another blocker");

    splitFilters.link="bloqueios";
    blockedTab=queue.queue(splitFilters,true,0);
    check(blockedTab.total EQ 0 AND blockedTab.rows.recordCount EQ 0 AND blockedTab.summary.pendentes_bloqueados[1] EQ 0,
        "An explicit negative authorization leaves the linked blockers tab for its own category");
    splitFilters.link="com";
    linkedTab=queue.queue(splitFilters,true,0);
    check(linkedTab.total EQ 0 AND linkedTab.rows.recordCount EQ 0
        AND linkedTab.summary.pendentes[1] EQ 0 AND linkedTab.summary.pendentes_com_vinculo[1] EQ 0
        AND linkedTab.summary.pendentes_para_lote[1] EQ 0 AND linkedTab.summary.nao_importar[1] EQ 1
        AND arrayLen(queue.batchCandidates(splitFilters,true,0)) EQ 0 AND queue.scheduledCandidate() EQ "",
        "A recorded denial is not counted as pending or batch-ready, and the cron respects the cooldown");
    ordinaryFilters=duplicate(splitFilters);
    ordinaryFilters.link="";
    check(queue.queue(ordinaryFilters,true,0).total EQ 0,
        "The ordinary pending list does not promote an older pending submission from the same denied group");

    noImportFilters=duplicate(splitFilters);
    noImportFilters.status="nao_importar";
    noImportFilters.link="";
    deniedView=queue.queue(noImportFilters,false,20);
    deniedDetail=queue.submission(newSubmission,false,20);
    check(deniedView.total EQ 1 AND deniedView.rows.recordCount EQ 1 AND deniedView.rows.submission_id[1] EQ newSubmission
        AND deniedView.rows.triage_status[1] EQ "nao_importar" AND deniedView.rows.event_active[1]
        AND deniedDetail.triage_status[1] EQ "nao_importar" AND deniedDetail.import_hold_reason[1] EQ "provider_denied"
        AND deniedDetail.queue_status[1] EQ "pendente" AND deniedDetail.status_processamento[1] EQ "pendente"
        AND deniedDetail.open_results_enabled[1] AND deniedDetail.tentativas[1] EQ 0
        AND queue.queue(noImportFilters,false,99).total EQ 0,
        "Não importar displays a live denial over a true webhook hint and preserves the original processing state and account scope");

    queue.deferProcessing(newSubmission,true,0,"Provider unavailable during recheck",false,"provider_unavailable");
    queue.deferProcessing(newSubmission,true,0,"Provider did not include an authorization during recheck",false,"authorization_unconfirmed");
    recheckDenial=queue.submission(newSubmission,false,20);
    check(recheckDenial.import_hold_reason[1] EQ "provider_denied" AND recheckDenial.triage_status[1] EQ "nao_importar"
        AND queue.scheduledCandidate() EQ "",
        "A failed or unconfirmed recheck never replaces a recorded denial with a pending count or bypasses cooldown");

    queryExecute("UPDATE tb_resultados_importacoes SET data_atualizacao=now()-interval '2 hours' WHERE id_resultado_importacao=12");
    check(queue.queue(splitFilters,true,0).summary.pendentes_para_lote[1] EQ 0
        AND arrayLen(queue.batchCandidates(splitFilters,true,0)) EQ 0 AND queue.scheduledCandidate() EQ newSubmission,
        "An old denial stays out of the operator batch while the cron can recheck live authorization");
    newestAfterDenial="00000000-0000-4000-8000-000000000914";
    queryExecute("INSERT INTO tb_resultados_importacoes (id_resultado_importacao,public_id,id_evento,client_id,url_resultado,
        url_resultado_publica,data_recebimento,open_results_enabled)
        SELECT 914,CAST(:latest AS uuid),id_evento,client_id,url_resultado,url_resultado_publica,
            data_recebimento+interval '1 minute',false FROM tb_resultados_importacoes WHERE id_resultado_importacao=12",
        {latest={value=newestAfterDenial,cfsqltype="cf_sql_varchar"}});
    linkedTab=queue.queue(splitFilters,false,20);
    flaggedView=queue.queue(noImportFilters,false,20);
    check(linkedTab.total EQ 0 AND !arrayLen(queue.batchCandidates(splitFilters,false,20))
        AND flaggedView.total EQ 1 AND flaggedView.rows.submission_id[1] EQ newestAfterDenial
        AND flaggedView.rows.import_hold_reason[1] EQ "payload_disabled" AND queue.scheduledCandidate() EQ newestAfterDenial
        AND queue.processingCandidate(newestAfterDenial,false,20).recordcount EQ 1,
        "A newer false webhook represents its group in Não importar but remains eligible for a live cron check");
    noImportHistory=duplicate(noImportFilters);
    noImportHistory.status="";
    noImportHistory.event_group=deniedDetail.event_group[1];
    check(queue.queue(noImportHistory,false,20).total EQ 3,
        "Both authorization indications remain available in their original source history");

    reopenedWebhook="00000000-0000-4000-8000-000000000915";
    queryExecute("INSERT INTO tb_resultados_importacoes (id_resultado_importacao,public_id,id_evento,client_id,url_resultado,
        url_resultado_publica,data_recebimento,open_results_enabled)
        SELECT 915,CAST(:latest AS uuid),id_evento,client_id,url_resultado,url_resultado_publica,data_recebimento+interval '1 minute',true
        FROM tb_resultados_importacoes WHERE id_resultado_importacao=914",{latest={value=reopenedWebhook,cfsqltype="cf_sql_varchar"}});
    linkedTab=queue.queue(splitFilters,false,20);
    check(linkedTab.total EQ 1 AND linkedTab.rows.submission_id[1] EQ reopenedWebhook
        AND linkedTab.summary.pendentes_para_lote[1] EQ 1 AND queue.queue(noImportFilters,false,20).total EQ 0
        AND arrayToList(queue.batchCandidates(splitFilters,false,20)) EQ reopenedWebhook,
        "The latest webhook may restore eligibility when it no longer says not to import and has no live denial");
    splitFilters.link="bloqueios";
    blockedTab=queue.queue(splitFilters,false,20);
    check(blockedTab.total EQ 0 AND blockedTab.rows.recordCount EQ 0,
        "The new eligible submission replaces its formerly blocked representative in the latest-only tabs");
    splitFilters.link="com";
    check(queue.queue(splitFilters,false,99).summary.pendentes_para_lote[1] EQ 0
        AND !arrayLen(queue.batchCandidates(splitFilters,false,99)),"Batch plan count and rows enforce the same account scope");
    transaction action="rollback";
}

transaction {
    cappedFilters=duplicate(reviewFilters);
    cappedFilters.link="com";
    cappedFilters.search="fixture-batch-limit";
    queryExecute("INSERT INTO tb_evento_corridas (id_evento,nome_evento,tag,data_inicial,data_final)
        SELECT 740+n,'Fixture batch limit ' || n,'fixture-batch-limit-' || n,'2026-11-28','2026-11-28'
        FROM generate_series(1,14) AS n");
    queryExecute("INSERT INTO tb_resultados_importacoes (id_resultado_importacao,public_id,id_evento,client_id,url_resultado,url_resultado_publica,
        data_recebimento,data_atualizacao,status_publicacao,erro_codigo,erro_detalhe)
        SELECT 940+n,CAST('00000000-0000-4000-8000-' || lpad(CAST(940+n AS text),12,'0') AS uuid),
            CASE WHEN n<15 THEN 740+n END,'fixture-timer',
            CASE WHEN n=12 THEN 'https://not-an-approved.example.org/fixture/data/L12/event.json'
                 ELSE 'https://resultados.racetag.com.br/fixture/data/L' || n || '/event.json' END,
            'https://resultados.racetag.com.br/fixture/##/fixture-batch-limit-' || n,
            now()+n*interval '1 second',CASE WHEN n=14 THEN now()-interval '2 hours' ELSE now() END,
            CASE WHEN n=1 THEN 'final' ELSE 'atualizacao' END,
            CASE WHEN n=11 THEN 'queue_check_deferred' WHEN n IN (13,14) THEN 'queue_check_deferred:provider_unavailable' END,
            CASE WHEN n=11 THEN 'O provedor não confirmou a autorização no arquivo do evento.' END
        FROM generate_series(1,15) AS n");
    cappedBatch=queue.batchCandidates(cappedFilters,false,20);
    cappedView=queue.queue(cappedFilters,false,20);
    check(cappedView.total EQ 11 AND cappedView.rows.recordCount EQ 11
        AND cappedView.summary.pendentes_com_vinculo[1] EQ 14 AND cappedView.summary.pendentes_para_lote[1] EQ 11
        AND arrayLen(cappedBatch) EQ 10,
        "Com vínculo shows and counts eligible events before applying the round limit");
    for (selectedId in cappedBatch) {
        check(listFindNoCase(valueList(cappedView.rows.submission_id),selectedId) GT 0,
            "Every selected submission appears in the eligible tab");
    }
    cappedFilters.link="bloqueios";
    cappedBlocked=queue.queue(cappedFilters,false,20);
    check(cappedBlocked.total EQ 3 AND cappedBlocked.rows.recordCount EQ 3 AND cappedBlocked.summary.pendentes_bloqueados[1] EQ 3
        AND valueList(cappedBlocked.rows.id_resultado_importacao) EQ "953,952,951"
        AND valueList(cappedBlocked.rows.manual_review_reason) EQ "deferred_check,invalid_source,authorization_unconfirmed",
        "Bloqueios displays every excluded linked event and its exact cooldown, source or authorization reason");
    cappedFilters.link="sem";
    cappedUnlinked=queue.queue(cappedFilters,false,20);
    check(cappedUnlinked.total EQ 1 AND cappedUnlinked.rows.recordCount EQ 1
        AND cappedUnlinked.rows.id_resultado_importacao[1] EQ 955 AND cappedUnlinked.rows.manual_review_reason[1] EQ "no_link",
        "Sem vínculo contains the unlinked submission, not a linked submission outside the batch");
    cappedFilters.link="";
    cappedAll=queue.queue(cappedFilters,false,20);
    check(cappedAll.total EQ 15 AND cappedAll.rows.recordCount EQ 15
        AND cappedView.total+cappedBlocked.total+cappedUnlinked.total EQ cappedAll.total,
        "The three tabs partition all pending submissions within the same filters");
    cappedFilters.link="com";
    for (excludedNumber in [951,952,953]) {
        cappedFilters.search="00000000-0000-4000-8000-" & numberFormat(excludedNumber,"000000000000");
        check(queue.queue(cappedFilters,false,20).summary.pendentes_para_lote[1] EQ 0
            AND !arrayLen(queue.batchCandidates(cappedFilters,false,20)),"The blocked item does not enter a focused batch: " & excludedNumber);
    }
    cappedFilters.search="00000000-0000-4000-8000-000000000954";
    check(queue.queue(cappedFilters,false,20).summary.pendentes_para_lote[1] EQ 1
        AND arrayToList(queue.batchCandidates(cappedFilters,false,20)) EQ cappedFilters.search,
        "A transient failure becomes ready again after the one-hour cooldown");
    cappedFilters.search="fixture-batch-limit";
    cappedFilters.status_publicacao="final";
    check(queue.queue(cappedFilters,false,20).summary.pendentes_para_lote[1] EQ 1
        AND arrayToList(queue.batchCandidates(cappedFilters,false,20)) EQ "00000000-0000-4000-8000-000000000941",
        "Publication filters constrain both the displayed batch count and actual selected IDs");
    transaction action="rollback";
}

// Use a disposable cache and synthetic timestamps inverted against the ranking:
// without ordering before the SQL OFFSET, the incomplete cases crowd page one.
transaction {
    suggestionFilters=duplicate(reviewFilters);
    suggestionFilters.link="sem";
    suggestionFilters.search="https://resultados.racetag.com.br/fixture-suggestion-rank/";
    queryExecute("INSERT INTO public.tb_resultados_importacoes (id_resultado_importacao,public_id,client_id,url_resultado,url_resultado_publica,data_recebimento)
        SELECT 1200+n,CAST('00000000-0000-4000-8000-' || lpad(CAST(1200+n AS text),12,'0') AS uuid),
            'fixture-timer','https://resultados.racetag.com.br/fixture-suggestion-rank/data/S' || n || '/event.json',
            'https://resultados.racetag.com.br/fixture-suggestion-rank/',now()+n*interval '1 second'
        FROM generate_series(1,32) AS n");
    queryExecute("UPDATE public.tb_resultados_importacoes SET data_recebimento=(
        SELECT data_recebimento FROM public.tb_resultados_importacoes WHERE id_resultado_importacao=1226)
        WHERE id_resultado_importacao=1225");
    suggestionSeeds=[{number=1224,state="not_checked"},{number=1225,state="probable"},{number=1226,state="probable"},
        {number=1227,state="review"},{number=1228,state="no_match"},{number=1229,state="unavailable"},
        {number=1230,state="unsupported"},{number=1231,state="insufficient"},{number=1232,state="insufficient"}];
    keys=[];
    prefix="business-racetag-review-v2-" & hash(getApplicationMetadata().name ?: "business","SHA-256") & "-group-v2-";
    for (seed in suggestionSeeds) {
        id="00000000-0000-4000-8000-" & numberFormat(seed.number,"000000000000");
        row=queue.submission(id,true,0);
        key=prefix & row.event_group[1];
        arrayAppend(keys,key);
        seedEntry={status=seed.state,events=[],externalLabel="Synthetic fixture"};
        if (seed.state EQ "insufficient") seedEntry.metadataRevision="20261129-place";
        cachePut(key,seedEntry,createTimeSpan(0,0,5,0));
    }
    firstSuggestions=queue.queue(suggestionFilters,true,0,true);
    check(firstSuggestions.total EQ 32 AND firstSuggestions.pages EQ 2 AND firstSuggestions.rows.recordCount EQ 25
        AND firstSuggestions.rows.id_resultado_importacao[1] EQ 1224
        AND firstSuggestions.rows.id_resultado_importacao[24] EQ 1201
        AND firstSuggestions.rows.id_resultado_importacao[25] EQ 1226,
        "Global Sem vínculo rank puts unreviewed first and resolves tied probable dates by submission number before pagination");
    suggestionFilters.page=2;
    secondQueueInstance=new services.ResultImportQueueService();
    secondSuggestions=secondQueueInstance.queue(suggestionFilters,true,0,true);
    check(valueList(secondSuggestions.rows.id_resultado_importacao) EQ "1225,1227,1228,1229,1230,1232,1231",
        "The next page retains the cached rank across service instances: probable, review, no match, unavailable, unsupported, insufficient");

    // An analysis performed between page loads changes rank without changing the submission itself.
    cachePut(keys[1],{status="probable",events=[],externalLabel="Synthetic fixture"},createTimeSpan(0,0,5,0));
    updatedSuggestions=queue.queue(suggestionFilters,true,0,true);
    check(updatedSuggestions.rows.id_resultado_importacao[1] EQ 1224,
        "A recently analyzed group is moved to its own tier across pages");
    suggestionFilters.page=1;
    check(queue.queue(suggestionFilters,false,20,true).rows.id_resultado_importacao[1] EQ 1232
        AND queue.queue(suggestionFilters,true,0).rows.id_resultado_importacao[1] EQ 1232,
        "The chronological view is preserved for scoped accounts and when sorting is not requested");
    suggestionFilters.link="";
    check(queue.queue(suggestionFilters,true,0,true).rows.id_resultado_importacao[1] EQ 1232,
        "Suggestion ranking is limited to the Sem vínculo tab");
    for (key in keys) cacheRemove(key);
    transaction action="rollback";
}
transaction {
    // Queue display optimizations must preserve full-scope filter options even
    // when the visible page is narrowed by time, search, or status.
    queryExecute("INSERT INTO public.tb_conta_integracoes_resultados
        VALUES (20,true,'fixture-archive','older-timer','legacy-team',false),
            (99,true,'fixture-foreign','private-timer',NULL,true),
            (20,false,'fixture-inactive','inactive-timer',NULL,true)");
    queryExecute("INSERT INTO public.tb_resultados_importacoes (id_resultado_importacao,public_id,client_id,cod_timer,
            external_account_id,url_resultado,url_resultado_publica,data_recebimento)
        SELECT sample.number,CAST('00000000-0000-4000-8000-' || lpad(CAST(sample.number AS text),12,'0') AS uuid),
            sample.client_id,sample.cod_timer,sample.external_account_id,
            'https://fixture.example.org/data/' || sample.number || '/event.json','https://fixture.example.org',now()-interval '120 days'
        FROM (VALUES (1350,'fixture-archive','older-timer','legacy-team'),
            (1351,'fixture-archive','older-timer','legacy-team'),
            (1352,'fixture-foreign','private-timer','other-team'),
            (1353,'fixture-inactive','inactive-timer',NULL),
            (1354,'FIXTURE-ARCHIVE','OLDER-TIMER','other-team')) AS sample(number,client_id,cod_timer,external_account_id)");
    queryExecute("INSERT INTO public.tb_evento_corridas (id_evento,nome_evento,tag,data_inicial,data_final)
        VALUES (639,'Fixture without results','fixture-without-results','2026-11-28','2026-11-28')");
    queryExecute("INSERT INTO public.tb_resultados_importacoes (id_resultado_importacao,public_id,id_evento,client_id,
            status_processamento,url_resultado,url_resultado_publica,data_recebimento)
        SELECT 1300+n,CAST('00000000-0000-4000-8000-' || lpad(CAST(1300+n AS text),12,'0') AS uuid),
            CASE WHEN n=29 THEN 639 ELSE 620 END,'fixture-timer',CASE WHEN n=0 THEN 'falhou' ELSE 'processado' END,
            CASE WHEN n=29 THEN 'https://resultados.racetag.com.br/fixture-perf-history/data/NEW/event.json'
                ELSE 'https://resultados.racetag.com.br/fixture-perf-history/data/HISTORY/event.json' END,
            'https://resultados.racetag.com.br/fixture-perf-history/',now()+n*interval '1 second'
        FROM generate_series(0,29) AS n");
    perfFilters={days=1,search="https://resultados.racetag.com.br/fixture-perf-history/",status="processado",status_publicacao="",cod_timer="",client_id="",event_group="",page=3};
    perfGrouped=queue.queue(perfFilters,false,20);
    check(isQuery(perfGrouped.timers) AND isQuery(perfGrouped.clients)
        AND valueList(perfGrouped.timers.cod_timer) EQ "older-timer,racezone"
        AND valueList(perfGrouped.clients.client_id) EQ "fixture-archive,fixture-timer",
        "Distinct sorted dropdown queries include all-time values in scope, but not foreign or inactive providers");
    check(perfGrouped.total EQ 2 AND perfGrouped.pages EQ 1 AND perfGrouped.page EQ 1
        AND valueList(perfGrouped.rows.id_resultado_importacao) EQ "1329,1328"
        AND !perfGrouped.rows.has_event_results[1] AND perfGrouped.rows.has_event_results[2],
        "A nonpending grouped list counts representatives, clamps the page and accurately reports existing published results");
    perfFilters.event_group=perfGrouped.rows.event_group[2];
    perfProcessed=queue.queue(perfFilters,false,20);
    check(perfProcessed.total EQ 28 AND perfProcessed.pages EQ 2 AND perfProcessed.page EQ 2
        AND valueList(perfProcessed.rows.id_resultado_importacao) EQ "1303,1302,1301",
        "A filtered history counts individual matching calls before pagination");
    perfFilters.status="";
    perfHistory=queue.queue(perfFilters,false,20);
    check(perfHistory.total EQ 29 AND perfHistory.pages EQ 2 AND perfHistory.page EQ 2
        AND valueList(perfHistory.rows.id_resultado_importacao) EQ "1303,1302,1301,1300"
        AND perfHistory.rows.queue_status[4] EQ "arquivado",
        "Unfiltered history includes the archived call, without promoting it to the grouped list");
    perfFilters.event_group="";
    perfFilters.status="arquivado";
    perfArchive=queue.queue(perfFilters,false,20);
    check(perfArchive.total EQ 1 AND perfArchive.pages EQ 1 AND perfArchive.page EQ 1
        AND valueList(perfArchive.rows.id_resultado_importacao) EQ "1300",
        "The global archive filter also counts individual archived calls");
    transaction action="rollback";
}
transaction {
    // A legacy origin refusal becomes obsolete when the credential and source now qualify.
    setFixtureSource(approvedAlias,11);
    setFixtureSource(approvedAlias,12);
    queryExecute("UPDATE tb_resultados_importacoes SET client_id='timer-racezone' WHERE id_resultado_importacao IN (11,12)");
    queryExecute("UPDATE tb_conta_integracoes_resultados SET client_id='timer-racezone' WHERE id_conta=20");
    queue.deferProcessing(newSubmission,true,0,"A origem precisa de conferência no importador detalhado.");
    expectReview("deferred_check");
    queryExecute("UPDATE tb_resultados_importacoes SET data_atualizacao=now()-interval '2 hours' WHERE id_resultado_importacao=12");
    expectReview("");

    for (reviewCase in [
        {reason="provider_unavailable",expected="deferred_check"},
        {reason="authorization_unconfirmed",expected="authorization_unconfirmed"},
        {reason="authorization_denied",expected=""},
        {reason="invalid_public_url",expected="invalid_public_url"}
    ]) {
        queue.deferProcessing(newSubmission,true,0,"Synthetic provider outcome",false,reviewCase.reason);
        expectReview(reviewCase.expected);
        pendingReview=queue.submission(newSubmission,true,0);
        check(pendingReview.queue_status[1] EQ "pendente" AND pendingReview.tentativas[1] EQ 0,
            "Deferral classification does not claim or fail a submission");
        if (reviewCase.reason EQ "authorization_denied") {
            check(pendingReview.triage_status[1] EQ "nao_importar" AND pendingReview.import_hold_reason[1] EQ "provider_denied",
                "A typed provider denial also leaves both ordinary pending and manual review");
        }
        check(queue.scheduledCandidate() EQ "","Typed deferrals keep the cron cooldown");
        if (reviewCase.reason EQ "provider_unavailable") {
            queryExecute("UPDATE tb_resultados_importacoes SET data_atualizacao=now()-interval '2 hours' WHERE id_resultado_importacao=12");
            expectReview("");
            check(queue.scheduledCandidate() EQ newSubmission,"A transient failure is automatically eligible after the cooldown");
        }
    }
    queryExecute("UPDATE tb_resultados_importacoes SET open_results_enabled=false WHERE id_resultado_importacao=12");
    expectReview("invalid_public_url");
    check(queue.submission(newSubmission,true,0).triage_status[1] EQ "pendente",
        "A public URL error only occurs after live approval, which takes precedence over an older false webhook");
    scopedReview=queue.queue(reviewFilters,false,20);
    foreignReview=queue.queue(reviewFilters,false,99);
    check(scopedReview.rows.recordCount EQ 1 AND foreignReview.rows.recordCount EQ 0
        AND foreignReview.summary.pendentes_revisao[1] EQ 0,"Review diagnostics remain scoped to the integrated account");

    queryExecute("UPDATE tb_resultados_importacoes SET erro_codigo=NULL,erro_detalhe=NULL,open_results_enabled=true WHERE id_resultado_importacao=12");
    queryExecute("UPDATE tb_resultados_importacoes SET external_event_id='abc' WHERE id_resultado_importacao=12");
    expectReview("invalid_source");
    queryExecute("UPDATE tb_resultados_importacoes SET external_event_id=NULL WHERE id_resultado_importacao=12");
    queryExecute("UPDATE tb_evento_corridas SET ativo=false WHERE id_evento=620");
    expectReview("inactive_event");
    queryExecute("UPDATE tb_evento_corridas SET ativo=true WHERE id_evento=620");
    queryExecute("UPDATE tb_resultados_importacoes SET id_evento=NULL WHERE id_resultado_importacao IN (11,12)");
    expectReview("no_link");

    aliasBinding={technical_url={value=approvedAlias,cfsqltype="cf_sql_varchar"}};
    queryExecute("UPDATE tb_evento_corridas SET url_wiclax=:technical_url WHERE id_evento=620",aliasBinding);
    queryExecute("INSERT INTO tb_evento_corridas (id_evento,nome_evento,tag,data_inicial,data_final,url_wiclax)
        VALUES (621,'Prova ambígua','prova-ambigua','2026-11-28','2026-11-28',:technical_url)",aliasBinding);
    expectReview("ambiguous_link");
    queryExecute("UPDATE tb_resultados_importacoes SET id_evento=620,cod_timer='other-supplier' WHERE id_resultado_importacao IN (11,12)");
    expectReview("unsupported_timer");

    queryExecute("UPDATE tb_resultados_importacoes SET cod_timer='racezone' WHERE id_resultado_importacao IN (11,12)");
    setFixtureSource(canonical,11);
    conflictReview=queue.queue(reviewFilters,true,0);
    check(conflictReview.rows.recordCount EQ 2 AND conflictReview.summary.pendentes_revisao[1] EQ 2
        AND conflictReview.rows.manual_review_reason[1] EQ "source_conflict"
        AND conflictReview.rows.manual_review_reason[2] EQ "source_conflict","Competing source groups require review before processing");
    queryExecute("UPDATE tb_resultados_importacoes SET status_processamento='processando' WHERE id_resultado_importacao=11");
    expectReview("source_conflict");
    check(queue.scheduledCandidate() EQ "","A currently processing competing source blocks both the batch and cron");
    queryExecute("UPDATE tb_resultados_importacoes SET status_processamento='processado',data_processamento=now(),data_recebimento=
        (SELECT data_recebimento + interval '1 minute' FROM tb_resultados_importacoes WHERE id_resultado_importacao=12)
        WHERE id_resultado_importacao=11");
    archiveFilters=duplicate(reviewFilters);
    archiveFilters.link="";
    pendingAfterPublication=queue.queue(archiveFilters,false,20);
    check(pendingAfterPublication.total EQ 0 AND pendingAfterPublication.summary.pendentes[1] EQ 0
        AND pendingAfterPublication.summary.pendentes_bloqueados[1] EQ 0
        AND pendingAfterPublication.summary.arquivados[1] EQ 1
        AND !arrayLen(queue.batchCandidates(archiveFilters,false,20)) AND queue.scheduledCandidate() EQ "",
        "A later successful publication on a different source removes the old call from the pending and blockers counts and both processing paths");
    archiveFilters.status="arquivado";
    archiveView=queue.queue(archiveFilters,false,20);
    archivedOtherSource=queue.submission(newSubmission,false,20);
    adminArchiveDetail=queue.submission(newSubmission,true,0);
    check(archiveView.total EQ 1 AND archiveView.rows.submission_id[1] EQ newSubmission
        AND archivedOtherSource.queue_status[1] EQ "arquivado" AND archivedOtherSource.status_processamento[1] EQ "pendente"
        AND archivedOtherSource.has_newer_event_import[1] AND archivedOtherSource.tentativas[1] EQ 0
        AND adminArchiveDetail.has_newer_event_import[1] AND adminArchiveDetail.newer_event_import_id[1] EQ 11,
        "The effective archive preserves the raw submission and identifies the replacement in internal detail");
    archiveFilters.status="";
    archiveFilters.event_group=archivedOtherSource.event_group[1];
    archiveHistory=queue.queue(archiveFilters,false,20);
    check(archiveHistory.total EQ 1 AND archiveHistory.rows.queue_status[1] EQ "arquivado",
        "The archived call remains inspectable in the source history");

    queryExecute("UPDATE tb_resultados_importacoes SET client_id='fixture-foreign-publication' WHERE id_resultado_importacao=11");
    invisibleReplacement=queue.submission(newSubmission,false,20);
    check(invisibleReplacement.queue_status[1] EQ "arquivado" AND invisibleReplacement.has_newer_event_import[1]
        AND !val(invisibleReplacement.newer_event_import_id[1] ?: 0) AND !len(invisibleReplacement.superseding_submission_id[1] ?: "")
        AND !val(invisibleReplacement.superseding_id[1] ?: 0) AND !isDate(invisibleReplacement.last_processed_at[1] ?: ""),
        "A later publication outside the account still supersedes the pending call without exposing the foreign submission or its processing date");

    queryExecute("INSERT INTO public.tb_resultados_importacoes_vinculos (event_group,id_evento,id_resultado_importacao,vinculado_por)
        VALUES (:event_group,620,12,123)",
        {event_group={value=archivedOtherSource.event_group[1],cfsqltype="cf_sql_varchar"}});
    queryExecute("UPDATE tb_resultados_importacoes SET id_evento=NULL WHERE id_resultado_importacao=12");
    manualArchive=queue.submission(newSubmission,false,20);
    check(manualArchive.queue_status[1] EQ "arquivado" AND manualArchive.link_source[1] EQ "manual"
        AND manualArchive.suggested_event_id[1] EQ 620,
        "The archive also recognizes the saved relationship of a source with no event ID on the original webhook");
    queryExecute("INSERT INTO public.tb_log (log_item,log_item_id,log_user,site) VALUES
        ('result_import_awaiting_data',:event_group,'123','RH')",
        {event_group={value=archivedOtherSource.event_group[1],cfsqltype="cf_sql_varchar"}});
    check(queue.submission(newSubmission,false,20).queue_status[1] EQ "aguardando_dados",
        "A manually held group does not lose that state because a different source was processed");
    queryExecute("INSERT INTO public.tb_log (log_item,log_item_id,log_user,site) VALUES
        ('result_import_resume_data',:event_group,'123','RH')",
        {event_group={value=archivedOtherSource.event_group[1],cfsqltype="cf_sql_varchar"}});

    queryExecute("INSERT INTO public.tb_evento_corridas (id_evento,nome_evento,tag,data_inicial,data_final)
        SELECT 622,nome_evento,'fixture-outra-edicao',data_inicial+7,data_final+7 FROM tb_evento_corridas WHERE id_evento=620");
    queryExecute("INSERT INTO public.tb_resultados_importacoes
        (id_resultado_importacao,public_id,id_evento,client_id,url_resultado,url_resultado_publica,data_recebimento)
        SELECT 31,CAST('00000000-0000-4000-8000-000000000031' AS uuid),NULL,src.client_id,src.url_resultado,src.url_resultado_publica,published.data_recebimento
            FROM tb_resultados_importacoes src, tb_resultados_importacoes published
            WHERE src.id_resultado_importacao=12 AND published.id_resultado_importacao=11
        UNION ALL
        SELECT 32,CAST('00000000-0000-4000-8000-000000000032' AS uuid),622,client_id,
            'https://resultados.racetag.com.br/fixture/data/OtherEdition/event.json',url_resultado_publica,data_recebimento - interval '1 minute'
            FROM tb_resultados_importacoes WHERE id_resultado_importacao=12");
    nextCall="00000000-0000-4000-8000-000000000031";
    otherEdition="00000000-0000-4000-8000-000000000032";
    archiveFilters.status="pendente";
    archiveFilters.event_group="";
    archiveFilters.link="com";
    pendingAfterNewCall=queue.queue(archiveFilters,false,20);
    check(pendingAfterNewCall.total EQ 2 AND listFindNoCase(valueList(pendingAfterNewCall.rows.submission_id),nextCall)
        AND listFindNoCase(valueList(pendingAfterNewCall.rows.submission_id),otherEdition)
        AND queue.submission(newSubmission,false,20).queue_status[1] EQ "arquivado",
        "A same-time receipt with a greater submission number and a same-name separate event remain pending without reopening the superseded call");
    transaction action="rollback";
}

eventPayload={
    id="ABC",
    openResultsEnabled=true,
    routes=[{i="R1",n="5 km",d=5000}],
    categories=[{i="C1",n="Geral"}]
};
check(engine.eventMatchesSource(eventPayload,"ABC",true),"An approved alias must provide a nonempty routes array and the exact event ID");
check(!engine.eventMatchesSource(eventPayload,"abc",true),"Custom-origin payload identity is case-sensitive");
check(!engine.eventMatchesSource({routes=eventPayload.routes},"ABC",true),"An alias payload must give its ID explicitly");
check(engine.eventMatchesSource({routes=eventPayload.routes},"ABC"),"Legacy official payloads still support an omitted ID");
check(!engine.eventMatchesSource({id=["ABC"],routes=eventPayload.routes},"ABC",true),"An alias payload cannot use a non-scalar event ID");
check(!engine.eventMatchesSource({id="ABC",routes=[]},"ABC",true),"A matching alias ID does not make empty routes importable");
check(!engine.eventMatchesSource({id="ABC",routes={}},"ABC",true),"An alias payload requires an array of routes");
check(!engine.eventMatchesSource({id="DEF",routes=eventPayload.routes},"ABC"),"Even the official host cannot import a payload explicitly naming a different event ID");
validEventCheck=engine.eventValidation(eventPayload,"ABC",true);
check(validEventCheck.valid AND !validEventCheck.idMismatch AND !validEventCheck.routesMissing,
    "An exact ID and routes do not produce a failure reason");
idMismatchCheck=engine.eventValidation(eventPayload,"abc",true);
check(!idMismatchCheck.valid AND idMismatchCheck.idMismatch AND !idMismatchCheck.idMissing AND !idMismatchCheck.routesMissing,
    "An ID mismatch is case-sensitive and distinct from missing routes");
for (routesProblem in [{id="ABC",routes=[]},{id="ABC"},{id="ABC",routes={}}]) {
    missingRoutesCheck=engine.eventValidation(routesProblem,"ABC",true);
    check(!missingRoutesCheck.valid AND missingRoutesCheck.routesMissing AND !missingRoutesCheck.idMismatch AND !missingRoutesCheck.idMissing,
        "Absent, empty and non-array routes are reported independently of a matching ID");
}
bothReasons=engine.eventValidation({id="DEF",routes=[]},"ABC",true);
check(!bothReasons.valid AND bothReasons.idMismatch AND bothReasons.routesMissing,
    "Both ID mismatch and missing routes are reported for the same invalid event");
aliasMissingId=engine.eventValidation({routes=eventPayload.routes},"ABC",true);
canonicalMissingId=engine.eventValidation({routes=eventPayload.routes},"ABC");
check(!aliasMissingId.valid AND aliasMissingId.idMissing AND !aliasMissingId.idMismatch AND !aliasMissingId.routesMissing AND canonicalMissingId.valid,
    "Omitted ID is fatal only for an alias, preserving the official-host legacy behavior");
nonObjectEvent=engine.eventValidation([],"ABC",true);
check(!nonObjectEvent.valid AND nonObjectEvent.payloadInvalid AND !nonObjectEvent.routesMissing AND !nonObjectEvent.idMismatch,
    "A non-object JSON root has its own failure reason rather than a missing field");
sourceEvent={id="ABC",endDate="2026-11-28"};
resultsResponse={
    statusCode="200 OK",
    fileContent=serializeJSON([{n=123,nm="Resultado atualizado",r="R1",c="C1",g="M",tn="00:23:00"}])
};
transaction {
    queryExecute("INSERT INTO public.tb_evento_corridas (id_evento,nome_evento,tag,cidade,estado,data_inicial,data_final,ativo)
        VALUES (621,'Prova do Vínculo','prova-do-vinculo','Curitiba','PR','2026-11-28','2026-11-28',true),
               (622,'Prova do Vínculo Inativa','prova-do-vinculo-inativa','Curitiba','PR','2026-11-29','2026-11-29',false),
               (623,'Outro Evento Ativo','outro-evento-ativo','Curitiba','PR','2026-11-29','2026-11-29',true)");
    check(arrayLen(queue.searchManualLinkEvents("")) EQ 0 AND arrayLen(queue.searchManualLinkEvents("x")) EQ 0,
        "Blank and too-short searches do not list the whole catalogue");
    numericMatch=queue.searchManualLinkEvents("621");
    nameMatch=queue.searchManualLinkEvents("prova do vinculo");
    check(arrayLen(numericMatch) EQ 1 AND numericMatch[1].eventId EQ 621 AND find("Curitiba/PR",numericMatch[1].label) GT 0,
        "An active exact ID has an identifiable date/name/location label");
    check(arrayLen(nameMatch) EQ 1 AND nameMatch[1].eventId EQ 621 AND arrayLen(queue.searchManualLinkEvents("622")) EQ 0,
        "Case- and accent-independent name search excludes inactive events");
    queryExecute("UPDATE public.tb_resultados_importacoes SET id_evento=NULL,open_results_enabled=false
        WHERE id_resultado_importacao IN (11,12)");
    check(queue.scheduledCandidate() EQ "","A pending submission with no saved or inferred link is not ready for the scheduler");
    check(queue.saveManualLink(oldSubmission,621,0,123).status EQ "unavailable","Reject saving to an older submission in the same source group");
    check(queue.saveManualLink(newSubmission,622,0,123).status EQ "invalid_event","Reject an inactive destination even when the source is the latest pending item");
    check(queue.saveManualLink(newSubmission,621,0,0).status EQ "unavailable","The link action requires the actual logged-in actor");
    check(queue.saveManualLink(newSubmission,621,0,123,true).status EQ "unavailable","Batch cannot approve a disabled submission");
    priorPending=queue.submission(newSubmission,true,0);
    check(queue.saveManualLink(newSubmission,621,0,123).status EQ "saved","Save a verified link without importing results");
    linkedPending=queue.submission(newSubmission,true,0);
    check(linkedPending.link_source[1] EQ "manual" AND linkedPending.suggested_event_id[1] EQ 621
        AND linkedPending.saved_link_event_id[1] EQ 621,"The stored group relationship is available to the queue and cron");
    check(linkedPending.queue_status[1] EQ "pendente" AND linkedPending.triage_status[1] EQ "nao_importar"
        AND linkedPending.tentativas[1] EQ priorPending.tentativas[1]
        AND NOT linkedPending.open_results_enabled[1],"Saving preserves the pending state, attempt count and denied API intent");
    check(queue.scheduledCandidate() EQ newSubmission,"Saving only makes the submission eligible for the normal live authorization check");
    check(queue.saveManualLink(newSubmission,621,621,123).status EQ "unchanged","Resubmitting the stored link is a no-op");
    check(queue.saveManualLink(newSubmission,623,0,123).status EQ "changed","An outdated form cannot overwrite an already-saved link");

    successor="00000000-0000-4000-8000-000000000022";
    queryExecute("INSERT INTO public.tb_resultados_importacoes
        (id_resultado_importacao,public_id,id_evento,id_evento_informado,client_id,url_resultado,url_resultado_publica,data_recebimento)
        SELECT 22,CAST(:successor AS uuid),620,620,client_id,url_resultado,url_resultado_publica,data_recebimento+interval '1 minute'
        FROM public.tb_resultados_importacoes WHERE id_resultado_importacao=12",
        {successor={value=successor,cfsqltype="cf_sql_varchar"}});
    inherited=queue.submission(successor,true,0);
    check(inherited.id_evento[1] EQ 620 AND inherited.suggested_event_id[1] EQ 621 AND inherited.link_source[1] EQ "manual",
        "A newer webhook inherits the reviewed link over its hint without rewriting its original payload");
    check(queue.scheduledCandidate() EQ successor AND queue.saveManualLink(newSubmission,623,621,123).status EQ "unavailable",
        "Only the new representative advances after a subsequent webhook");

    deniedAfterLink=false;
    try {
        engine.publish(eventId=621,eventPayload={id="ABC",routes=eventPayload.routes,openResultsEnabled=false},resultsResponse=resultsResponse,
            sourceEvent={id="ABC"},eventUrl=canonical,publicUrl=publicUrl,submissionId=successor,automated=true);
    } catch (RaceTag.QueueConflict deniedByProvider) { deniedAfterLink=true; }
    check(deniedAfterLink AND queue.submission(successor,true,0).queue_status[1] EQ "pendente"
        AND queue.submission(successor,true,0).tentativas[1] EQ 0,"The saved link never bypasses live provider authorization");
    check(queue.saveManualLink(successor,623,621,123).status EQ "saved"
        AND queue.submission(successor,true,0).suggested_event_id[1] EQ 623,"A fresh operator can correct the link for the current source group");
    check(queryExecute("SELECT count(*) AS n FROM public.tb_resultados_processa").n[1] EQ 0
        AND queryExecute("SELECT nome FROM public.tb_resultados WHERE id_evento=620").nome[1] EQ "Resultado anterior",
        "No save action touches the results or processing log");
    transaction action="rollback";
}
publishArgs={
    eventId=620,eventPayload=eventPayload,resultsResponse=resultsResponse,sourceEvent=sourceEvent,
    eventUrl=canonical,publicUrl=publicUrl,submissionId=newSubmission,unscoped=false,accountId=20,automated=true
};

transaction {
    testUrl="https://resultados.racetag.com.br/racezone-test/data/DFW15X/event.json";
    liveUrl=replace(testUrl,"/racezone-test/","/cronotime/");
    queryExecute("UPDATE tb_resultados_importacoes SET client_id='timer-racezone',id_evento=NULL, url_resultado=:u,url_resultado_publica=''",{u=testUrl});
    check(queue.submission(newSubmission,true,0).queue_status[1] EQ "pendente","No official counterpart: do not silently hide a test");
    check(queue.saveManualLink(newSubmission,620,0,123).status EQ "saved","Previous manual test decision");
    queryExecute("UPDATE tb_evento_corridas SET url_wiclax=:u WHERE id_evento=620",{u=liveUrl});
    testRow=queue.submission(newSubmission,true,0);
    check(testRow.ignored_test[1] AND testRow.queue_status[1] EQ "arquivado" AND testRow.status_processamento[1] EQ "pendente"
        AND testRow.is_superseded[1] AND queue.scheduledCandidate() EQ "" AND !arrayLen(queue.batchCandidates(reviewFilters,true,0)),
        "An official catalog entry retires the test group without deleting or processing it");
    queryExecute("UPDATE tb_evento_corridas SET url_wiclax=NULL WHERE id_evento=620");
    setFixtureSource(liveUrl,11);
    queryExecute("UPDATE tb_resultados_importacoes SET external_account_id='foreign' WHERE id_resultado_importacao=11");
    check(!queue.submission(newSubmission,true,0).ignored_test[1],"Another account is not evidence of an official webhook");
    queryExecute("UPDATE tb_resultados_importacoes SET external_account_id=NULL WHERE id_resultado_importacao=11");
    check(queue.submission(newSubmission,true,0).ignored_test[1] AND queue.saveManualLink(oldSubmission,620,0,123,true).status EQ "saved"
        AND queue.scheduledCandidate() EQ oldSubmission,"An older official webhook wins even with an existing manual test link");
    queryExecute("UPDATE tb_resultados_importacoes SET status_processamento='falhou' WHERE id_resultado_importacao=11");
    check(queue.submission(newSubmission,true,0).ignored_test[1],"A failed real import must not activate the test");
    transaction action="rollback";
}

for (reversePair in [false,true]) {
    transaction {
        rrOfficial="https://resultados.racetag.com.br/acrono/data/3IFHH8/event.json";
        privateOrigin="https://timing.example.org/resultados/racetag/data/3IFHH8/event.json";
        rrCurrent=reversePair ? rrOfficial : privateOrigin;
        rrPeer=reversePair ? privateOrigin : rrOfficial;
        rrFile=duplicate(eventPayload);
        rrFile.id="3IFHH8";
        rrFile.tenantId="11111111-1111-4111-8111-111111111111";
        rrFile.cloudId="22222222-2222-4222-8222-222222222222";
        rrFile.openResultsEnabled=true;
        request.fixtureProvider={};
        request.fixtureReads=[];
        request.fixtureProvider[hash(rrCurrent,"SHA-256")]=rrFile;
        request.fixtureProvider[hash(rrPeer,"SHA-256")]=duplicate(rrFile);
        queryExecute("UPDATE tb_resultados_importacoes SET client_id='timer-racezone',url_resultado=:u,id_evento=NULL,url_resultado_publica=''",{u=rrCurrent});
        queryExecute("UPDATE tb_evento_corridas SET url_wiclax=:u WHERE id_evento=620",{u=rrPeer});
        check(!queue.submission(newSubmission,true,0).event_active[1] AND queue.scheduledCandidate() EQ "" AND !arrayLen(request.fixtureReads),
            "No link or downloads from a shared code alone");
        for (missing in ["cloudId","tenantId","id","routes"]) {
            badFile=duplicate(rrFile);
            structDelete(badFile,missing);
            check(!engine.sameProviderEvent(rrFile,badFile,rrFile.id,true)
                AND !engine.sameProviderEvent(badFile,rrFile,rrFile.id,true),
                "A missing field on either side is an identity mismatch: " & missing);
        }
        otherTenant=duplicate(rrFile);
        otherTenant.tenantId="33333333-3333-4333-8333-333333333333";
        check(!engine.sameProviderEvent(rrFile,otherTenant,rrFile.id,true) AND !engine.sameProviderEvent(rrFile,rrFile,"3ifhh8"),
            "Standalone catalogue checks still require matching tenants and exact event codes");
        check(!engine.confirmSourcePair(rrCurrent,rrPeer,rrFile.id,"untrusted") AND !arrayLen(request.fixtureReads),
            "Unregistered client never triggers remote validation");
        request.fixtureProvider[hash(rrPeer,"SHA-256")]=duplicate(otherTenant);
        check(!engine.confirmSourcePair(rrCurrent,rrPeer,rrFile.id,"timer-racezone",false)
            AND engine.confirmSourcePair(rrCurrent,rrPeer,rrFile.id,"timer-racezone",true)
            AND engine.checkMirror(rrCurrent,rrPeer,rrFile.id,"timer-racezone") EQ "confirmed",
            "Only scoped webhook mirrors may share a cloud identity across tenants");
        request.fixtureProvider[hash(rrPeer,"SHA-256")]=duplicate(rrFile);
        request.fixtureReads=[];
        check(queue.confirmPendingOrigin() AND arrayLen(request.fixtureReads) EQ 2 AND !queue.confirmPendingOrigin(),
            "Only one proof is recorded for two validated files");
        linkedOrigin=queue.submission(newSubmission,true,0);
        check(linkedOrigin.link_source[1] EQ "confirmed_origin" AND linkedOrigin.confirmed_peer[1] EQ rrPeer
            AND queue.scheduledCandidate() EQ newSubmission AND !val(linkedOrigin.saved_link_event_id[1] ?: 0),
            "A verified pair enables the regular cron without inventing a manual link");
        setFixtureSource(rrPeer,11);
        check(queue.scheduledCandidate() EQ "" AND queue.confirmPendingMirror(),
            "A catalogue proof cannot replace the course check of two live submissions");
        check(arrayToList(queue.batchCandidates(reviewFilters,true,0)) EQ newSubmission AND queue.scheduledCandidate() EQ newSubmission
            AND !queue.processingCandidate(oldSubmission,true,0).recordCount,"Only the latest of the two confirmed sources competes");
        if (!reversePair) {
            request.fixtureProvider[hash(rrPeer,"SHA-256")].openResultsEnabled=false;
            check(engine.processScheduled(newSubmission).reason EQ "authorization_denied","Live denial by the registered timer is decisive");
            request.fixtureProvider[hash(rrPeer,"SHA-256")]=duplicate(rrFile);
            request.fixtureProvider[hash(rrPeer,"SHA-256")].cloudId=rrFile.tenantId;
            check(engine.processScheduled(newSubmission).reason EQ "origin_mismatch","Changed cloud identity stops a formerly confirmed link");
            queue.deferProcessing(newSubmission,true,0,"Identidade divergente",false,"origin_mismatch");
            check(queue.queue(reviewFilters,true,0).summary.pendentes_bloqueados[1] GT 0
                AND !arrayLen(queue.batchCandidates(reviewFilters,true,0)),"A changed identity is blocked in the UI");
            queryExecute("UPDATE tb_resultados_importacoes SET erro_codigo=NULL,erro_detalhe=NULL WHERE id_resultado_importacao=12");
            request.fixtureProvider[hash(rrPeer,"SHA-256")]=duplicate(rrFile);
            request.fixtureProvider[hash(replace(rrCurrent,"event.json","results.json"),"SHA-256")]=deserializeJSON(resultsResponse.fileContent);
            check(engine.processScheduled(newSubmission).status EQ "processado" AND queue.scheduledCandidate() EQ ""
                AND queryExecute("SELECT url_wiclax FROM tb_evento_corridas WHERE id_evento=620").url_wiclax[1] EQ privateOrigin,
                "A current authorized update retains the timer's domain and retires older calls");
        } else {
            queryExecute("UPDATE tb_evento_corridas SET url_wiclax=replace(url_wiclax,'timing.example.org','other.example.org') WHERE id_evento=620");
            check(!queue.submission(newSubmission,true,0).event_active[1],"Changing the registered origin invalidates proof");
        }
        transaction action="rollback";
    }
}

// Use only synthetic, scoped reviewer decisions inside the disposable test root.
triagePath=testRoot & "services/queries/racetag_triage.cfm";
check(!fileExists(triagePath),"Expected a disposable test root");
pairedFilters=duplicate(reviewFilters);
pairedFilters.link="com";
for (newerIsHosted in [true,false]) {
    transaction {
        hostedBase="https://resultados.racetag.com.br/acrono/";
        directBase="https://timing.example.org/resultados/racetag/";
        directNumber=newerIsHosted ? 11 : 12;
        pairSeeds=[];
        request.fixtureProvider={};
        request.fixtureReads=[];
        priorPublic=newerIsHosted ? "" : "https://outro.example/resultado/oficial";
        queryExecute("UPDATE tb_evento_corridas SET url_resultado=:prior,url_wiclax=NULL WHERE id_evento=620",{prior=priorPublic});
        for (number in [11,12]) {
            pairBase=number EQ directNumber ? directBase : hostedBase;
            pairUrl=pairBase & "data/3IFHH8/event.json";
            pairPublic=pairBase & "##/corrida-real";
            request.fixtureProvider[hash(pairUrl,"SHA-256")]=duplicate(number EQ directNumber ? rrFile : otherTenant);
            queryExecute("UPDATE tb_resultados_importacoes SET client_id='timer-racezone',id_evento=NULL,
                url_resultado=:u,url_resultado_publica=:p WHERE id_resultado_importacao=:n",
                {u=pairUrl,p=pairPublic,n={value=number,cfsqltype="cf_sql_bigint"}});
            groupKey=queue.submission(number EQ 11 ? oldSubmission : newSubmission,true,0).event_group[1];
            pairSeed={"n":number,"g":groupKey,"code":"3IFHH8","kind":"probable","target":620};
            arrayAppend(pairSeeds,pairSeed);
        }
        fileWrite(triagePath,"<cfabort/>" & chr(10) & serializeJSON(pairSeeds),"utf-8");
        pairedQueue=new services.ResultImportQueueService();
        pairedEngine=new services.RaceTagQueueProcessor();
        check(pairedQueue.confirmPendingMirror() AND arrayLen(request.fixtureReads) EQ 2,
            "The cron verifies both originals even if both have the same recommendation");
        request.fixtureReads=[];
        pairedReview=pairedQueue.reviewedBatch("probable");
        check(arrayLen(pairedReview) EQ 1 AND pairedReview[1].number EQ 12 AND pairedReview[1].pairedNumber EQ 11
            AND pairedReview[1].submissionId EQ newSubmission AND pairedReview[1].timerUrl EQ privateOrigin
            AND pairedReview[1].timerPublicUrl EQ (directBase & "##/corrida-real")
            AND pairedQueue.submission(newSubmission,true,0).review_target[1] EQ 620
            AND pairedQueue.scheduledCandidate() EQ "" AND !arrayLen(request.fixtureReads),
            "A reviewed pair is one latest proposal, not an automatic decision or an upstream read");
        if (newerIsHosted) {
            check(pairedQueue.saveManualLink(newSubmission,620,0,123,true,99).status NEQ "saved"
                AND pairedQueue.saveManualLink(newSubmission,620,0,123).status NEQ "saved"
                AND pairedQueue.saveManualLink(newSubmission,620,0,123,true).status NEQ "saved"
                AND pairedQueue.saveManualLink(oldSubmission,620,0,123,true,12).status NEQ "saved",
                "A fabricated, omitted or reversed peer cannot approve any part of the pair");
            request.fixtureProvider[hash(privateOrigin,"SHA-256")].routes[1].d=10000;
            check(pairedQueue.saveManualLink(newSubmission,620,0,123,true,11).status EQ "pair_mismatch",
                "Different distances cannot replace each other even when cloud identity and code match");
            request.fixtureProvider[hash(privateOrigin,"SHA-256")]=duplicate(rrFile);
            queryExecute("INSERT INTO tb_resultados_importacoes
                (id_resultado_importacao,public_id,client_id,url_resultado,url_resultado_publica,data_recebimento)
                SELECT 13,'00000000-0000-4000-8000-000000000013',client_id,url_resultado,url_resultado_publica,
                    data_recebimento + interval '1 hour' FROM tb_resultados_importacoes WHERE id_resultado_importacao=11");
            check(pairedQueue.saveManualLink(newSubmission,620,0,123,true,11).status NEQ "saved",
                "A newer webhook on the older side invalidates a stale pair proposal");
            queryExecute("UPDATE tb_resultados_importacoes SET id_evento=620,
                url_resultado='https://resultados.racetag.com.br/other/data/OTHER/event.json',
                url_resultado_publica='' WHERE id_resultado_importacao=13");
            check(pairedQueue.saveManualLink(newSubmission,620,0,123,true,11).status EQ "conflict"
                AND !queryExecute("SELECT 1 FROM tb_resultados_importacoes_vinculos WHERE id_evento=620").recordCount,
                "A third source still blocks approval; none of the rejected requests left a half-link");
            queryExecute("UPDATE tb_resultados_importacoes SET status_processamento='cancelado' WHERE id_resultado_importacao=13");
        }
        check(pairedQueue.saveManualLink(newSubmission,620,0,123,true,11).status EQ "saved"
            AND queryExecute("SELECT 1 FROM tb_resultados_importacoes_vinculos WHERE id_evento=620
                AND vinculado_por=123 AND id_resultado_importacao IN (11,12)").recordCount EQ 2
            AND !arrayLen(pairedQueue.reviewedBatch("probable")),"One confirmation saves both scoped links");
        pairedOld=pairedQueue.submission(oldSubmission,true,0);
        pairedCurrent=pairedQueue.processingCandidate(newSubmission,true,0);
        check(pairedOld.status_processamento[1] EQ "pendente" AND pairedOld.paired_older[1] EQ 1
            AND pairedCurrent.recordCount AND pairedCurrent.paired_peer_url[1] EQ pairedOld.url_resultado[1]
            AND pairedCurrent.paired_timer_url[1] EQ privateOrigin AND !pairedCurrent.paired_older[1]
            AND !pairedQueue.processingCandidate(oldSubmission,true,0).recordCount
            AND arrayToList(pairedQueue.batchCandidates(pairedFilters,true,0)) EQ newSubmission
            AND pairedQueue.scheduledCandidate() EQ newSubmission AND pairedQueue.queue(pairedFilters,true,0).total EQ 1,
            "Only the newest linked call is visible and eligible; saving a link never archives the peer");
        manualOldBlocked=false;
        try {
            pairedEngine.publish(620,rrFile,resultsResponse,{id="3IFHH8"},pairedOld.url_resultado[1],
                pairedOld.url_resultado_publica[1],oldSubmission);
        } catch (RaceTag.QueueConflict expectedOld) {
            manualOldBlocked=true;
        }
        check(manualOldBlocked,"The detailed importer cannot publish the older half of a linked pair");
        for (blockedState in ["processando","falhou"]) {
            queryExecute("UPDATE tb_resultados_importacoes SET status_processamento=:state WHERE id_resultado_importacao=12",
                {state=blockedState});
            check(!pairedQueue.archivePrevious(newSubmission,true,0) AND pairedQueue.scheduledCandidate() EQ ""
                AND pairedQueue.submission(oldSubmission,true,0).status_processamento[1] EQ "pendente",
                "No archive and no fallback to older data when the latest call is " & blockedState);
        }
        queryExecute("UPDATE tb_resultados_importacoes SET status_processamento='pendente' WHERE id_resultado_importacao=12");
        otherFile=hash(pairedOld.url_resultado[1],"SHA-256");
        request.fixtureProvider[otherFile].openResultsEnabled=false;
        check(pairedEngine.processScheduled(newSubmission).reason EQ "authorization_denied"
            AND pairedQueue.submission(oldSubmission,true,0).status_processamento[1] EQ "pendente",
            "The paired origin must still authorize publication; denial archives nothing");
        request.fixtureProvider[otherFile].openResultsEnabled=true;
        newestResults=replace(pairedCurrent.url_resultado[1],"event.json","results.json");
        request.fixtureProvider[hash(newestResults,"SHA-256")]=deserializeJSON(resultsResponse.fileContent);
        pairedResult=pairedEngine.processScheduled(newSubmission);
        pairedArchive=pairedQueue.submission(oldSubmission,true,0);
        pairedCatalogue=queryExecute("SELECT url_wiclax,url_resultado FROM tb_evento_corridas WHERE id_evento=620");
        check(pairedResult.status EQ "processado" AND pairedArchive.queue_status[1] EQ "arquivado"
            AND pairedArchive.status_processamento[1] EQ "cancelado" AND pairedArchive.erro_codigo[1] EQ "superseded"
            AND pairedCatalogue.url_wiclax[1] EQ privateOrigin AND pairedCatalogue.url_resultado[1] EQ (len(priorPublic) ? priorPublic : directBase & "##/corrida-real")
            AND pairedQueue.scheduledCandidate() EQ "","Publication of the newest data archives the peer and keeps both timer URLs: " & pairedResult.message);
        queryExecute("INSERT INTO tb_resultados_importacoes
            (id_resultado_importacao,public_id,client_id,url_resultado,url_resultado_publica,data_recebimento)
            SELECT 14,'00000000-0000-4000-8000-000000000014',client_id,url_resultado,url_resultado_publica,
                data_recebimento + interval '1 day' FROM tb_resultados_importacoes WHERE id_resultado_importacao=:hosted",
            {hosted={value=newerIsHosted ? 12 : 11,cfsqltype="cf_sql_bigint"}});
        check(!len(pairedQueue.scheduledCandidate()) AND pairedQueue.confirmPendingMirror()
            AND pairedQueue.scheduledCandidate() EQ "00000000-0000-4000-8000-000000000014",
            "New hosted calls continue to verify the real timer after the first successful publication");
        transaction action="rollback";
    }
}

fileDelete(triagePath);

// Completely new sources: no triage file, no catalogue URL and no hard-coded partner folder.
discoveredCode="NEXT74";
discoveredTimer="https://resultados.racetag.com.br/novotimer/data/NEXT74/event.json";
discoveredCopy="https://resultados.racetag.com.br/racezone/data/NEXT74/event.json";
discoveredFile=duplicate(rrFile);
discoveredFile.id=discoveredCode;
twoCourses=duplicate(discoveredFile);
arrayAppend(twoCourses.routes,{i="R2",n="10 km",d=10000});
reordered=duplicate(discoveredFile);
arrayPrepend(reordered.routes,{n="10 KM",d="10000",i="R2"});
check(engine.sameProviderEvent(twoCourses,reordered,discoveredCode,true),
    "The same route set is independent of JSON key order, array order and name case");
reordered.routes[1].i="R1";
check(!engine.sameProviderEvent(twoCourses,reordered,discoveredCode,true)
    AND !engine.sameProviderEvent(twoCourses,discoveredFile,discoveredCode,true),
    "Duplicated identifiers and missing courses never identify a mirror");
for (missing in ["i","n","d"]) {
    incompleteCourse=duplicate(discoveredFile);
    structDelete(incompleteCourse.routes[1],missing);
    check(!engine.sameProviderEvent(incompleteCourse,discoveredFile,discoveredCode,true)
        AND !engine.sameProviderEvent(discoveredFile,incompleteCourse,discoveredCode,true),
        "Incomplete course data requires review, not a transport retry: " & missing);
}
for (untimedName in ["KIDS","Corrida Kids","Caminhada"]) {
    mixedCourses=duplicate(discoveredFile);
    arrayAppend(mixedCourses.routes,{i="R2",n=untimedName});
    mixedPeer=duplicate(discoveredFile);
    arrayPrepend(mixedPeer.routes,{i="R2",n=" " & lCase(untimedName) & " "});
    check(engine.sameProviderEvent(mixedCourses,mixedPeer,discoveredCode,true,true)
        AND !engine.sameProviderEvent(mixedCourses,mixedPeer,discoveredCode,true),
        "Only webhook mirrors accept the same unmeasured course alongside the 5 km: " & untimedName);
    mixedPeer.tenantId=otherTenant.tenantId;
    check(engine.sameProviderEvent(mixedCourses,mixedPeer,discoveredCode,true,true),
        "A matching unmeasured course also works across publishing tenants: " & untimedName);
    mixedPeer.routes[1].d=" ";
    check(engine.sameProviderEvent(mixedCourses,mixedPeer,discoveredCode,true,true),
        "A blank distance matches an omitted distance for " & untimedName);
    mixedPeer.routes[1].d=500;
    check(!engine.sameProviderEvent(mixedCourses,mixedPeer,discoveredCode,true,true)
        AND !engine.sameProviderEvent(mixedPeer,mixedCourses,discoveredCode,true,true),
        "A distance on only one side must not be ignored: " & untimedName);
    for (invalidDistance in [0,-1,"unknown",{}]) {
        invalidCourses=duplicate(mixedCourses);
        invalidCourses.routes[2].d=invalidDistance;
        check(!engine.sameProviderEvent(invalidCourses,duplicate(invalidCourses),discoveredCode,true,true),
            "Two invalid distances are not two omitted distances: " & untimedName);
    }
}
mixedCourses=duplicate(discoveredFile);
arrayAppend(mixedCourses.routes,{i="R2",n="Caminhada"});
for (otherCourse in [{i="R3",n="Caminhada"},{i="R2",n="Kids"}]) {
    changedCourses=duplicate(mixedCourses);
    changedCourses.routes[2]=otherCourse;
    check(!engine.sameProviderEvent(mixedCourses,changedCourses,discoveredCode,true,true),
        "Unmeasured courses must match on both identifier and name");
}
changedCourses=duplicate(mixedCourses);
changedCourses.routes[1].d=10000;
check(!engine.sameProviderEvent(mixedCourses,changedCourses,discoveredCode,true,true),
    "A shared unmeasured walk cannot group separate 5 km and 10 km races");
structDelete(changedCourses.routes[1],"d");
check(!engine.sameProviderEvent(changedCourses,duplicate(changedCourses),discoveredCode,true,true),
    "An ordinary race still requires distance on both mirrors even alongside an unmeasured walk");
mixedCourses.routes[2].n="Corrida e Caminhada";
check(!engine.sameProviderEvent(mixedCourses,duplicate(mixedCourses),discoveredCode,true,true),
    "A mixed course name is not enough to waive its distance");
unlinkedFilters=duplicate(reviewFilters);
unlinkedFilters.link="sem";
transaction {
    request.fixtureReads=[];
    request.fixtureProvider={};
    timerKey=hash(discoveredTimer,"SHA-256");
    copyKey=hash(discoveredCopy,"SHA-256");
    request.fixtureProvider[timerKey]=duplicate(discoveredFile);
    request.fixtureProvider[copyKey]=duplicate(discoveredFile);
    queryExecute("UPDATE tb_evento_corridas SET url_resultado=NULL,url_wiclax=NULL WHERE id_evento=620");
    queryExecute("UPDATE tb_resultados_importacoes SET client_id='timer-racezone',id_evento=NULL,url_resultado_publica=''");
    setFixtureSource(discoveredTimer,11);
    setFixtureSource(discoveredCopy,12);
    check(queue.queue(unlinkedFilters,true,0).total EQ 2 AND !arrayLen(request.fixtureReads),
        "Before discovery the queue never merges by code alone or downloads provider data");
    queryExecute("UPDATE tb_resultados_importacoes SET external_account_id='other' WHERE id_resultado_importacao=11");
    check(!queue.confirmPendingMirror() AND !arrayLen(request.fixtureReads),"A shared code never bridges external accounts");
    queryExecute("UPDATE tb_resultados_importacoes SET external_account_id=NULL,client_id='fixture-timer'");
    check(!queue.confirmPendingMirror() AND !arrayLen(request.fixtureReads),"Only trusted API clients participate in mirror discovery");
    queryExecute("UPDATE tb_resultados_importacoes SET client_id='timer-racezone'");
    setFixtureSource(replace(discoveredCopy,"/racezone/","/racezone-test/"),12);
    check(!queue.confirmPendingMirror() AND !arrayLen(request.fixtureReads),"Never treat a test deployment as an official source");
    setFixtureSource(discoveredCopy,12);
    check(queue.confirmPendingMirror() AND !queue.confirmPendingMirror() AND arrayLen(request.fixtureReads) EQ 2,
        "A confirmed pair is reusable without repeated file reads");
    discoveredPage=queue.queue(unlinkedFilters,true,0);
    check(discoveredPage.total EQ 1 AND discoveredPage.rows.submission_id[1] EQ newSubmission
        AND discoveredPage.rows.paired_timer_url[1] EQ discoveredTimer AND queue.scheduledCandidate() EQ "",
        "Two verified sources without a catalogue suggestion need only one manual choice");
    check(queue.saveManualLink(newSubmission,620,0,123).status EQ "saved"
        AND queryExecute("SELECT 1 FROM tb_resultados_importacoes_vinculos WHERE id_evento=620").recordCount EQ 2
        AND queue.scheduledCandidate() EQ newSubmission,"Linking the representative saves every verified source");
    queryExecute("INSERT INTO tb_resultados_importacoes
        (id_resultado_importacao,public_id,client_id,url_resultado,url_resultado_publica,data_recebimento)
        SELECT 13,'00000000-0000-4000-8000-000000000013',client_id,url_resultado,url_resultado_publica,
            data_recebimento + interval '1 hour' FROM tb_resultados_importacoes WHERE id_resultado_importacao=11");
    check(queue.scheduledCandidate() EQ "" AND !arrayLen(queue.batchCandidates(pairedFilters,true,0)),
        "A new webhook on either side requires a new proof before automation");
    request.fixtureProvider[timerKey].routes[1].d=21097;
    check(!queue.confirmPendingMirror() AND queue.submission(newSubmission,true,0).mirror_block[1] EQ "origin_mismatch"
        AND queue.queue(reviewFilters,true,0).summary.pendentes_bloqueados[1] EQ 2
        AND queue.scheduledCandidate() EQ "" AND !arrayLen(queue.batchCandidates(pairedFilters,true,0)),
        "Changed courses leave separate rows for manual review even with a common saved destination");
    request.fixtureProvider[timerKey]=duplicate(discoveredFile);
    structDelete(request.fixtureProvider[timerKey],"cloudId");
    check(engine.checkMirror(discoveredCopy,discoveredTimer,discoveredCode,"timer-racezone") EQ "mismatch"
        AND engine.checkMirror(discoveredTimer,discoveredCopy,discoveredCode,"timer-racezone") EQ "mismatch",
        "A matching code and distances cannot compensate for a missing cloud identity");
    for (invalidCloud in ["","00000000-0000-0000-0000-000000000000","invalid"]) {
        request.fixtureProvider[timerKey].cloudId=invalidCloud;
        request.fixtureProvider[copyKey].cloudId=invalidCloud;
        check(engine.checkMirror(discoveredCopy,discoveredTimer,discoveredCode,"timer-racezone") EQ "mismatch",
            "Matching but invalid cloud IDs cannot authorize a mirror");
    }
    request.fixtureProvider[copyKey]=duplicate(discoveredFile);
    request.fixtureProvider[timerKey]=duplicate(discoveredFile);
    request.fixtureProvider[timerKey].cloudId=discoveredFile.tenantId;
    check(engine.checkMirror(discoveredCopy,discoveredTimer,discoveredCode,"timer-racezone") EQ "mismatch",
        "Equal tenant IDs do not bridge different provider event identities");
    transaction action="rollback";
}

// A suspended source must not re-enter automation via a newer, otherwise eligible copy.
for (bothHeld in [false,true]) {
    transaction {
        request.fixtureReads=[];
        request.fixtureProvider={};
        request.fixtureProvider[timerKey]=duplicate(discoveredFile);
        request.fixtureProvider[copyKey]=duplicate(discoveredFile);
        queryExecute("UPDATE tb_evento_corridas SET url_resultado=NULL,url_wiclax=NULL WHERE id_evento=620");
        queryExecute("UPDATE tb_resultados_importacoes SET client_id='timer-racezone',id_evento=NULL,url_resultado_publica=''");
        setFixtureSource(discoveredTimer,11);
        setFixtureSource(discoveredCopy,12);
        check(queue.setAwaitingData(oldSubmission,123,true)
            AND (!bothHeld OR queue.setAwaitingData(newSubmission,123,true)),
            "The operator held one or both origins before the cron knew they were mirrors");
        queryExecute("UPDATE tb_evento_corridas SET url_wiclax=:u WHERE id_evento=620",{u=discoveredTimer});
        heldMirrors=duplicate(reviewFilters);
        heldMirrors.status="aguardando_dados";
        heldMirrors.link="";
        check(queue.confirmPendingOrigin() AND arrayLen(request.fixtureReads) EQ 2,
            "A data hold does not prevent the cron from comparing the event files");
        heldView=queue.queue(heldMirrors,true,0);
        check(heldView.total EQ 1 AND heldView.summary.aguardando_dados[1] EQ 1
            AND heldView.summary.pendentes[1] EQ 0 AND heldView.rows.submission_id[1] EQ newSubmission
            AND heldView.rows.paired_timer_url[1] EQ discoveredTimer
            AND queue.scheduledCandidate() EQ "" AND !arrayLen(queue.batchCandidates(pairedFilters,true,0))
            AND !queue.processingCandidate(newSubmission,true,0).recordCount
            AND queryExecute("SELECT 1 FROM tb_resultados_importacoes WHERE status_processamento='pendente'").recordCount EQ 2,
            "Verified copies share one held row without importing or archiving either call");
        check(!queue.setAwaitingData(oldSubmission,123,false) AND queue.setAwaitingData(newSubmission,123,false)
            AND queue.queue(heldMirrors,true,0).total EQ 0
            AND queue.submission(oldSubmission,true,0).queue_status[1] EQ "pendente"
            AND queue.scheduledCandidate() EQ newSubmission,
            "Only the latest representative can release the held pair, including its older source");
        transaction action="rollback";
    }
}

transaction {
    // A third source must clear its own live check and can veto publication.
    thirdSubmission="00000000-0000-4000-8000-000000000013";
    thirdTimer="https://timing.example.org/novotimer/data/NEXT74/event.json";
    request.fixtureReads=[];
    request.fixtureProvider={};
    for (address in [discoveredTimer,discoveredCopy,thirdTimer])
        request.fixtureProvider[hash(address,"SHA-256")]=duplicate(discoveredFile);
    queryExecute("UPDATE tb_evento_corridas SET url_resultado=NULL,url_wiclax=NULL WHERE id_evento=620");
    queryExecute("UPDATE tb_resultados_importacoes SET client_id='timer-racezone',id_evento=NULL,url_resultado_publica=''");
    setFixtureSource(thirdTimer,11);
    setFixtureSource(discoveredTimer,12);
    queryExecute("UPDATE tb_resultados_importacoes SET id_evento=620 WHERE id_resultado_importacao=11");
    queryExecute("INSERT INTO tb_resultados_importacoes
        (id_resultado_importacao,public_id,client_id,url_resultado,url_resultado_publica,data_recebimento)
        SELECT 13,CAST(:sid AS uuid),client_id,:u,'',data_recebimento FROM tb_resultados_importacoes WHERE id_resultado_importacao=12",
        {sid=thirdSubmission,u=discoveredCopy});
    thirdKey=hash(thirdTimer,"SHA-256");
    structDelete(request.fixtureProvider,thirdKey);
    check(queue.confirmPendingMirror() AND queue.scheduledCandidate() EQ "",
        "A partial proof cannot release any of three distinct submissions");
    thirdRetry=queryExecute("SELECT log_item_id FROM tb_log WHERE log_item='result_import_mirror_retry'");
    check(thirdRetry.recordCount EQ 1,"Only the temporarily unavailable source should be retried");
    cacheRemove("business-racetag-mirror-" & thirdRetry.log_item_id[1]);
    request.fixtureProvider[thirdKey]=duplicate(discoveredFile);
    request.fixtureReads=[];
    check(queue.confirmPendingMirror() AND arrayLen(request.fixtureReads) EQ 2 AND !queue.confirmPendingMirror()
        AND queue.scheduledCandidate() EQ thirdSubmission AND queue.queue(pairedFilters,true,0).total EQ 1,
        "The newest call inherits a unique destination only after both independent checks");
    // A historical tenant mismatch must not be combined with a stale positive
    // result for the third source. A full review only appends fresh evidence.
    oldProofs=queryExecute("SELECT log_item_id FROM tb_log WHERE log_item='result_import_mirror_ok' ORDER BY id_log");
    queryExecute("INSERT INTO tb_log (log_item,log_item_id,log_user,site)
        VALUES ('result_import_mirror_mismatch',:k,'system/racetag-cron','RH')",{k=oldProofs.log_item_id[1]});
    request.fixtureProvider[thirdKey].tenantId="aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa";
    check(!queue.confirmPendingMirror() AND queue.scheduledCandidate() EQ ""
        AND !queue.confirmPendingMirror({},[oldProofs.log_item_id[1]]) AND queue.scheduledCandidate() EQ "",
        "A partial recheck must never rescue a rejected triple");
    allProofs=[oldProofs.log_item_id[1],oldProofs.log_item_id[2]];
    check(queue.confirmPendingMirror({},allProofs) AND queue.scheduledCandidate() EQ thirdSubmission
        AND !queue.confirmPendingMirror({},allProofs)
        AND queryExecute("SELECT 1 FROM tb_log WHERE log_item='result_import_mirror_mismatch'").recordCount EQ 1,
        "A complete review accepts equal cloud identities while retaining the original rejection");
    request.fixtureProvider[thirdKey].openResultsEnabled=false;
    check(engine.processScheduled(thirdSubmission).reason EQ "authorization_denied"
        AND queryExecute("SELECT 1 FROM tb_resultados_importacoes WHERE status_processamento='pendente'").recordCount EQ 3,
        "The third source can deny publication without retiring any submission");
    request.fixtureProvider[thirdKey].openResultsEnabled=true;
    request.fixtureProvider[hash(replace(discoveredCopy,"event.json","results.json"),"SHA-256")]=deserializeJSON(resultsResponse.fileContent);
    check(engine.processScheduled(thirdSubmission).status EQ "processado"
        AND queryExecute("SELECT 1 FROM tb_resultados_importacoes WHERE status_processamento='cancelado' AND erro_codigo='superseded'").recordCount EQ 2
        AND queryExecute("SELECT url_wiclax FROM tb_evento_corridas WHERE id_evento=620").url_wiclax[1] EQ thirdTimer,
        "Only successful processing of the newest call archives both peers and keeps the timer's domain");
    transaction action="rollback";
}

transaction {
    // Eleven independent pairs: the first timer is unavailable, the second lacks
    // a cloud ID, and every later pair matches. The budget counts attempts.
    request.fixtureReads=[];
    request.fixtureProvider={};
    queryExecute("INSERT INTO tb_resultados_importacoes
        (id_resultado_importacao,public_id,client_id,url_resultado,url_resultado_publica,data_recebimento)
        SELECT 20000+2*n+k,CAST('00000000-0000-4000-8000-'||lpad(CAST(20000+2*n+k AS text),12,'0') AS uuid),
            'timer-racezone','https://resultados.racetag.com.br/'||folder||'/data/PAIR'||n||'/event.json','','2031-01-01'
        FROM generate_series(1,11) n CROSS JOIN (VALUES (0,'novotimer'),(1,'racezone')) AS mirror(k,folder)");
    for (pairIndex=1;pairIndex LTE 11;pairIndex++) {
        batchFile=duplicate(discoveredFile);
        batchFile.id="PAIR" & pairIndex;
        request.fixtureProvider[hash(replace(discoveredCopy,discoveredCode,batchFile.id),"SHA-256")]=duplicate(batchFile);
        if (pairIndex EQ 1) continue;
        if (pairIndex EQ 2) structDelete(batchFile,"cloudId");
        request.fixtureProvider[hash(replace(discoveredTimer,discoveredCode,batchFile.id),"SHA-256")]=batchFile;
    }
    check(queue.confirmPendingOrigin(),"A retry and a mismatch do not interrupt the following checks");
    firstRound=queryExecute("SELECT count(*) AS attempts,
        count(*) FILTER (WHERE log_item='result_import_mirror_ok') AS confirmed,
        count(*) FILTER (WHERE log_item='result_import_mirror_mismatch') AS mismatched,
        count(*) FILTER (WHERE log_item='result_import_mirror_retry') AS deferred
        FROM tb_log WHERE log_user='system/racetag-cron' AND log_item LIKE 'result_import_mirror_%'");
    check(firstRound.attempts[1] EQ 10 AND firstRound.confirmed[1] EQ 8
        AND firstRound.mismatched[1] EQ 1 AND firstRound.deferred[1] EQ 1
        AND arrayLen(request.fixtureReads) EQ 19,
        "The first cron tick stops at ten pairs including unavailable and divergent origins");
    request.fixtureReads=[];
    check(queue.confirmPendingOrigin() AND arrayLen(request.fixtureReads) EQ 2
        AND find("/PAIR11/",request.fixtureReads[1]) AND !queue.confirmPendingOrigin()
        AND arrayLen(request.fixtureReads) EQ 2,
        "The next round checks only the eleventh pair and respects the retry cooldown");
    transaction action="rollback";
}

// Exercise actual publication in both directions, including a newer MyCrono
// webhook arriving while the timer's previous submission is still pending.
transaction {
    platform="https://resultados.racetag.com.br/";
    timerPath="trcrono/data/1I5RDZ5/event.json";
    queryExecute("UPDATE tb_evento_corridas SET url_wiclax=:technical WHERE id_evento=620",{technical=platform & timerPath});
    queryExecute("UPDATE tb_resultados_importacoes SET id_evento=NULL,url_resultado_publica=''");
    for (otherSource in [platform & "mycrono-test/data/1I5RDZ5/event.json",platform & "timer2/data/1I5RDZ5/event.json",
            platform & "mycrono/data/1i5rdz5/event.json","https://timer.example/mycrono/data/1I5RDZ5/event.json"]) {
        queryExecute("UPDATE tb_resultados_importacoes SET url_resultado=:technical",{technical=otherSource});
        check(!queue.submission(newSubmission,true,0).event_active[1] AND queue.scheduledCandidate() EQ "",
            "A different timer, code, domain or test folder is not a mirror: " & otherSource);
    }
    queryExecute("UPDATE tb_resultados_importacoes SET url_resultado=:technical",
        {technical=platform & "mycrono/data/1I5RDZ5/event.json"});
    queryExecute("INSERT INTO tb_evento_corridas (id_evento,nome_evento,tag,data_inicial,data_final,url_wiclax)
        SELECT 621,'Outro timer','outro-timer',data_inicial,data_final,replace(url_wiclax,'trcrono','timer2')
        FROM tb_evento_corridas WHERE id_evento=620");
    check(queue.submission(newSubmission,true,0).link_source[1] EQ "ambiguous" AND queue.scheduledCandidate() EQ "",
        "A mirror code shared by two active events is ambiguous");
    queryExecute("UPDATE tb_evento_corridas SET ativo=false WHERE id_evento=621");
    setFixtureSource(platform & timerPath,11);
    queryExecute("UPDATE tb_resultados_importacoes SET external_account_id='different' WHERE id_resultado_importacao=11");
    check(queue.scheduledCandidate() EQ "" AND queue.queue(reviewFilters,true,0).summary.pendentes_bloqueados[1] EQ 2,
        "The mirror rule does not merge external accounts");
    queryExecute("UPDATE tb_resultados_importacoes SET external_account_id=NULL WHERE id_resultado_importacao=11");
    queryExecute("UPDATE tb_evento_corridas SET url_wiclax=replace(url_wiclax,'trcrono','mycrono') WHERE id_evento=620");
    setFixtureSource(platform & "timer2/data/1I5RDZ5/event.json",12);
    check(queue.scheduledCandidate() EQ "" AND queue.queue(reviewFilters,true,0).summary.pendentes_bloqueados[1] EQ 2,
        "Two real timers cannot become one through a shared MyCrono entry");
    transaction action="rollback";
}

for (mirrorCase in ["mirror","timer","both"]) {
    transaction {
        raceCode=mirrorCase EQ "timer" ? "DYN0TE" : "1I5RDZ5";
        timerBase="https://resultados.racetag.com.br/trcrono/";
        timerUrl=timerBase & "data/" & raceCode & "/event.json";
        timerPublic=timerBase & "##/corrida-real";
        mirrorUrl=replace(timerUrl,"/trcrono/","/mycrono/");
        mirrorPublic=replace(timerPublic,"/trcrono/","/mycrono/");
        queryExecute("UPDATE tb_evento_corridas SET url_wiclax=:technical,url_resultado=:official WHERE id_evento=620",
            {technical=mirrorCase EQ "mirror" ? timerUrl : mirrorUrl,official=mirrorCase EQ "mirror" ? timerPublic : mirrorPublic});
        mirrorArgs=duplicate(publishArgs);
        mirrorArgs.sourceEvent.id=raceCode;
        mirrorArgs.eventPayload.id=raceCode;
        mirrorArgs.eventUrl=mirrorCase EQ "timer" ? timerUrl : mirrorUrl;
        mirrorArgs.publicUrl=mirrorCase EQ "timer" ? timerPublic : mirrorPublic;
        queryExecute("UPDATE tb_resultados_importacoes SET id_evento=NULL,url_resultado=:technical,url_resultado_publica=:official",
            {technical=mirrorArgs.eventUrl,official=mirrorArgs.publicUrl});
        if (mirrorCase EQ "both") {
            queryExecute("UPDATE tb_resultados_importacoes SET client_id='timer-racezone'");
            queryExecute("UPDATE tb_conta_integracoes_resultados SET client_id='timer-racezone' WHERE id_conta=20");
            queryExecute("UPDATE tb_resultados_importacoes SET url_resultado=:technical,url_resultado_publica=:official
                WHERE id_resultado_importacao=11",{technical=timerUrl,official=timerPublic});
            check(queue.submission(oldSubmission,true,0).event_group[1] NEQ queue.submission(newSubmission,true,0).event_group[1],
                "MyCrono does not rewrite the timer's audit group");
            request.fixtureProvider={};
            request.fixtureReads=[];
            mirrorIdentity=duplicate(rrFile);
            mirrorIdentity.id=raceCode;
            request.fixtureProvider[hash(timerUrl,"SHA-256")]=mirrorIdentity;
            request.fixtureProvider[hash(mirrorUrl,"SHA-256")]=duplicate(mirrorIdentity);
            request.fixtureProvider[hash(replace(mirrorUrl,"event.json","results.json"),"SHA-256")]=deserializeJSON(resultsResponse.fileContent);
            check(queue.scheduledCandidate() EQ "" AND !arrayLen(queue.batchCandidates(reviewFilters,false,20))
                AND !arrayLen(request.fixtureReads) AND queue.confirmPendingMirror(),
                "The MyCrono hostname alone cannot collapse two calls until the cron checks their files");
            queryExecute("UPDATE tb_resultados_importacoes SET open_results_enabled=false WHERE id_resultado_importacao=12");
            check(!arrayLen(queue.batchCandidates(reviewFilters,false,20)),"An older mirror must not bypass the latest provider hold");
            queryExecute("UPDATE tb_resultados_importacoes SET open_results_enabled=true WHERE id_resultado_importacao=12");
        }
        mirrorFilters=duplicate(reviewFilters);
        mirrorFilters.link="com";
        mirrorPage=queue.queue(mirrorFilters,false,20);
        check(mirrorPage.total EQ 1 AND mirrorPage.summary.pendentes[1] EQ 1 AND mirrorPage.summary.pendentes_bloqueados[1] EQ 0
            AND mirrorPage.rows.suggested_event_id[1] EQ 620 AND queue.scheduledCandidate() EQ newSubmission
            AND arrayToList(queue.batchCandidates(mirrorFilters,false,20)) EQ newSubmission
            AND !queue.processingCandidate(oldSubmission,true,0).recordCount,"One current candidate per mirror: " & mirrorCase);
        mirrorPublished=mirrorCase EQ "both" ? engine.processScheduled(newSubmission).status EQ "processado"
            : engine.publish(argumentCollection=mirrorArgs).total EQ 1;
        savedPair=queryExecute("SELECT url_wiclax,url_resultado FROM tb_evento_corridas WHERE id_evento=620");
        check(mirrorPublished AND compare(savedPair.url_wiclax[1],timerUrl) EQ 0
            AND compare(savedPair.url_resultado[1],timerPublic) EQ 0 AND queue.scheduledCandidate() EQ ""
            AND queue.submission(oldSubmission,false,20).queue_status[1] EQ "arquivado",
            "Successful publication leaves only the timer's real URLs and no repeat: " & mirrorCase);
        transaction action="rollback";
    }
}

transaction {
    // A sender-controlled key (or an unrelated audit row) must not identify a discovery.
    queryExecute("ALTER TABLE public.tb_resultados_importacoes ADD COLUMN idempotency_key text");
    queryExecute("UPDATE public.tb_resultados_importacoes SET idempotency_key='rr-catalog-v1:spoofed'
        WHERE id_resultado_importacao=12");
    queryExecute("INSERT INTO public.tb_log (log_item,log_item_id,log_user,site)
        SELECT marker.kind,CAST(imp.public_id AS text),'fixture',marker.site
        FROM public.tb_resultados_importacoes imp
        CROSS JOIN (VALUES ('result_import_catalog','CT'),('result_import_other','RH')) marker(kind,site)
        WHERE imp.id_resultado_importacao=12");
    catalogueFilters=duplicate(filters);
    catalogueFilters.search=canonical;
    catalogueFilters.page=1;
    catalogueList=queue.queue(catalogueFilters,false,20);
    check(catalogueList.rows.recordCount EQ 1 AND catalogueList.rows.submission_id[1] EQ newSubmission
        AND !catalogueList.rows.catalogue_discovery[1] AND !queue.submission(newSubmission,false,20).catalogue_discovery[1],
        "A catalogue-looking idempotency key, wrong site or unrelated log type does not confer catalogue provenance");
    queryExecute("INSERT INTO public.tb_log (log_item,log_item_id,log_user,site)
        SELECT 'result_import_catalog',CAST(public_id AS text),'fixture','RH'
        FROM public.tb_resultados_importacoes WHERE id_resultado_importacao=12");
    catalogueList=queue.queue(catalogueFilters,false,20);
    catalogueItem=queue.submission(newSubmission,false,20);
    check(catalogueList.rows.recordCount EQ 1 AND catalogueList.rows.catalogue_discovery[1]
        AND catalogueItem.catalogue_discovery[1] AND !queue.submission(oldSubmission,false,20).catalogue_discovery[1]
        AND queue.submission(newSubmission,false,99).recordCount EQ 0,
        "Only the exact trusted audit row marks its submission as catalogue discovery without widening its account scope");

    manualCatalogueArgs=duplicate(publishArgs);
    manualCatalogueArgs.automated=false;
    manualCatalogueArgs.unscoped=true;
    manualCatalogueArgs.accountId=0;
    structDelete(manualCatalogueArgs.eventPayload,"openResultsEnabled");
    catalogueDenied=false;
    try { engine.publish(argumentCollection=manualCatalogueArgs); }
    catch(RaceTag.QueueConflict deniedDiscovery) { catalogueDenied=true; }
    afterDeniedCatalogue=queue.submission(newSubmission,false,20);
    check(catalogueDenied AND afterDeniedCatalogue.queue_status[1] EQ "pendente" AND afterDeniedCatalogue.tentativas[1] EQ 0
        AND queryExecute("SELECT count(*) AS n FROM public.tb_resultados_processa").n[1] EQ 0
        AND queryExecute("SELECT nome FROM public.tb_resultados WHERE id_evento=620").nome[1] EQ "Resultado anterior"
        AND queryExecute("SELECT nome FROM public.tb_resultados_temp WHERE id_evento='620'").nome[1] EQ "Resultado anterior",
        "Even an internal non-automated publish refuses missing provider authorization on a catalogue discovery before any write or attempt");
    transaction action="rollback";
}

for (providerPayload in [
    {},{openResultsEnabled=false},deserializeJSON('{"openResultsEnabled":"true"}'),
    {openResultsEnabled=1},deserializeJSON('{"openResultsEnabled":null}')
]) {
    rejected=false;
    deniedArgs=duplicate(publishArgs);
    structDelete(deniedArgs.eventPayload,"openResultsEnabled");
    structAppend(deniedArgs.eventPayload,providerPayload,true);
    try { engine.publish(argumentCollection=deniedArgs); } catch(any providerDenied) { rejected=true; }
    check(rejected,"Automated publish refuses each value other than a live boolean true");
    deniedSubmission=queue.submission(newSubmission,true,0);
    check(deniedSubmission.queue_status EQ "pendente" AND deniedSubmission.tentativas EQ 0,"Unauthorised processing never reserves the submission");
    check(queryExecute("SELECT nome FROM tb_resultados WHERE id_evento=620").nome[1] EQ "Resultado anterior","Unauthorised processing does not replace results");
}

failureArgs=duplicate(publishArgs);
failureArgs.resultsResponse.fileContent=serializeJSON([{n=124,nm="Falha induzida",r="R1",c="C1",g="M",tn="00:24:00"}]);
failed=false;
failureReason="";
try {
    engine.publish(argumentCollection=failureArgs);
} catch(any lateFailure) {
    failureReason=lateFailure.message & " " & lateFailure.detail & " " & (lateFailure.sql ?: "");
    failed=findNoCase("fixture late failure",failureReason) GT 0;
}
check(failed,"Expected the fixture's late database failure, got: " & failureReason);
check(queryExecute("SELECT nome FROM tb_resultados WHERE id_evento=620").nome[1] EQ "Resultado anterior","The transaction restores previously published results");
check(queryExecute("SELECT nome FROM tb_resultados_temp WHERE id_evento='620'").nome[1] EQ "Resultado anterior","The transaction restores the staging rows");
check(queryExecute("SELECT count(*) AS n FROM tb_resultados_processa").n[1] EQ 0,"The transaction rolls the log back");
check(queryExecute("SELECT url_resultado FROM tb_evento_corridas WHERE id_evento=620").url_resultado[1] EQ "https://example.org/resultado-anterior","Failure does not change catalog links");
check(queue.submission(oldSubmission,true,0).queue_status EQ "pendente","Failure archives no previous submissions");
check(queue.submission(newSubmission,true,0).queue_status EQ "falhou","A real processing failure is visible in the queue");
check(queue.processingCandidate(newSubmission,false,20,"falhou").recordcount EQ 0,"Other failure codes require manual review");
check(queue.scheduledCandidate() EQ "" AND engine.processScheduled(newSubmission).status EQ "ignorado","Cron never retries a failed submission");

for (testCase in [
    {id=13,athlete="Aviso induzido",error="RaceTag.EmptyProduction"},
    {id=14,athlete="Sem novos resultados",error="RaceTag.EmptyProduction"}
]) {
    failed=false;
    extraArgs=duplicate(publishArgs);
    extraArgs.submissionId="00000000-0000-4000-8000-0000000000" & testCase.id;
    queryExecute("INSERT INTO tb_resultados_importacoes (id_resultado_importacao,public_id,id_evento,client_id,url_resultado,url_resultado_publica,data_recebimento)
        SELECT :id,CAST(:submissionId AS uuid),id_evento,client_id,url_resultado,url_resultado_publica,data_recebimento+(:id-12)*interval '1 minute'
        FROM tb_resultados_importacoes WHERE id_resultado_importacao=12", {
            id={value=testCase.id,cfsqltype="cf_sql_integer"},
            submissionId={value=extraArgs.submissionId,cfsqltype="cf_sql_varchar"}
        });
    extraArgs.resultsResponse.fileContent=serializeJSON([{n=126,nm=testCase.athlete,r="R1",c="C1",g="M",tn="00:26:00"}]);
    failureReason="";
    try { engine.publish(argumentCollection=extraArgs); } catch(any gateError) {
        failureReason=gateError.type & " " & gateError.message;
        failed=compareNoCase(gateError.type,testCase.error) EQ 0;
    }
    check(failed,"A fresh log with only older results rolls back with or without a row warning: " & failureReason);
    check(queryExecute("SELECT nome FROM tb_resultados WHERE id_evento=620").nome[1] EQ "Resultado anterior","A misleading procedure result cannot replace baseline");
    check(queryExecute("SELECT count(*) AS n FROM tb_resultados_processa").n[1] EQ 0,"The rejected procedure's log row is rolled back");
}

// A corrected submission from the same source supersedes the older calls.
queryExecute("INSERT INTO tb_resultados_importacoes (id_resultado_importacao,public_id,id_evento,client_id,url_resultado,url_resultado_publica,data_recebimento,open_results_enabled)
    SELECT 15,'00000000-0000-4000-8000-000000000015',id_evento,client_id,url_resultado,url_resultado_publica,data_recebimento+interval '1 minute',false
    FROM tb_resultados_importacoes WHERE id_resultado_importacao=14");
publishArgs.submissionId="00000000-0000-4000-8000-000000000015";
check(queue.submission(publishArgs.submissionId,true,0).triage_status[1] EQ "nao_importar"
    AND queue.scheduledCandidate() EQ publishArgs.submissionId,
    "A technically eligible false webhook is set aside in the UI without preventing a live cron check");
completed=engine.publish(argumentCollection=publishArgs);
check(completed.total EQ 1 AND completed.archivedCount EQ 4,
    "Live approval supersedes the stale false webhook and publication archives only superseded calls");
check(queryExecute("SELECT nome FROM tb_resultados WHERE id_evento=620").nome[1] EQ "Resultado atualizado","The existing event now has the new results");
check(queryExecute("SELECT count(*) AS n FROM tb_evento_corridas").n[1] EQ 1,"Processing an update does not create a second event");
check(queryExecute("SELECT url_resultado FROM tb_evento_corridas WHERE id_evento=620").url_resultado[1] EQ publicUrl,"Publication updates the event's source URL");
check(queue.submission(publishArgs.submissionId,true,0).triage_status[1] EQ "processado","A successful call leaves Não importar");
check(queue.submission(oldSubmission,true,0).queue_status EQ "arquivado","The previous call can still be audited in the history");
check(queue.processingCandidate(publishArgs.submissionId,true,0).recordcount EQ 0,"The completed call cannot be processed a second time");

queryExecute("INSERT INTO tb_resultados (id_evento,num_peito,nome,modalidade,sexo,percurso) VALUES
    (620,301,'Anterior exato','Curta exata','M',4.9),(620,302,'Anterior legado','Curta legado','M',5)");
queryExecute("INSERT INTO tb_resultados_importacoes (id_resultado_importacao,public_id,id_evento,client_id,url_resultado,url_resultado_publica,data_recebimento)
    SELECT 16,'00000000-0000-4000-8000-000000000016',id_evento,client_id,url_resultado,url_resultado_publica,data_recebimento+interval '1 minute'
    FROM tb_resultados_importacoes WHERE id_resultado_importacao=15");
distanceArgs=duplicate(publishArgs);
distanceArgs.submissionId="00000000-0000-4000-8000-000000000016";
distanceArgs.eventPayload.routes=[
    {i="R1",n="Curta exata",d=4900},
    {i="R2",n="Curta legado",d=4900},
    {i="R3",n="Curta nova",d=4900}
];
distanceArgs.resultsResponse.fileContent=serializeJSON([
    {n=301,nm="Resultado exato",r="R1",c="C1",g="M",tn="00:24:00"},
    {n=302,nm="Resultado legado",r="R2",c="C1",g="M",tn="00:25:00"},
    {n=303,nm="Resultado novo",r="R3",c="C1",g="M",tn="00:26:00"}
]);
distanceImport=engine.publish(argumentCollection=distanceArgs);
check(distanceImport.total EQ 3,"All three routes were processed");
distanceRows=queryExecute("SELECT modalidade,percurso FROM tb_resultados WHERE id_evento=620 ORDER BY modalidade");
check(distanceRows.recordcount EQ 3,"Distance update produces three current athletes");
check(distanceRows.modalidade[1] EQ "Curta exata" AND distanceRows.percurso[1] EQ 4.9,"Reprocessing preserves a designated 4.9 km route");
check(distanceRows.modalidade[2] EQ "Curta legado" AND distanceRows.percurso[2] EQ 5,"Reprocessing preserves a historical rounded route identifier");
check(distanceRows.modalidade[3] EQ "Curta nova" AND distanceRows.percurso[3] EQ 4.9,"A new route retains fractional kilometers");

// Retry a call previously rejected by the blanket procedure-warning guard.
warningSubmission="00000000-0000-4000-8000-000000000017";
queryExecute("INSERT INTO tb_resultados_importacoes (id_resultado_importacao,public_id,id_evento,client_id,url_resultado,url_resultado_publica,data_recebimento,
    status_processamento,erro_codigo,tentativas)
    SELECT 17,'00000000-0000-4000-8000-000000000017',id_evento,client_id,url_resultado,url_resultado_publica,data_recebimento+interval '1 minute',
        'falhou','ProcedureError',1
    FROM tb_resultados_importacoes WHERE id_resultado_importacao=16");
check(queue.processingCandidate(warningSubmission,false,99,"falhou").recordcount EQ 0,"A prior warning failure does not grant access to an unrelated account");
check(queue.processingCandidate(warningSubmission,false,20).recordcount EQ 0,"A prior warning failure must be explicitly selected for retry");
check(queue.processingCandidate(warningSubmission,false,20,"falhou").recordcount EQ 1,"The integrated account can explicitly retry a prior procedure warning");
filters.search="";
filters.status="pendente";
check(arrayLen(queue.batchCandidates(filters,false,20)) EQ 0,"A prior warning failure is not automatically swept into the pending batch");
filters.status="falhou";
check(arrayToList(queue.batchCandidates(filters,false,20)) EQ warningSubmission,"The failure batch includes the latest eligible warning failure");
transaction {
    retryFilters=duplicate(filters);
    retryFilters.search=warningSubmission;
    retryFilters.page=1;
    check(queue.queue(retryFilters,false,20).summary.falhas_reprocessaveis[1] EQ 1,
        "The failure count includes an eligible technical source with ProcedureError");
    queryExecute("UPDATE tb_resultados_importacoes SET external_event_id='different-source-id' WHERE id_resultado_importacao=17");
    check(queue.queue(retryFilters,false,20).summary.falhas_reprocessaveis[1] EQ 0
        AND !arrayLen(queue.batchCandidates(retryFilters,false,20)),
        "The failure count and selection both exclude an incorrect technical source ID");
    transaction action="rollback";
}
warningArgs=duplicate(distanceArgs);
warningArgs.submissionId=warningSubmission;
warningArgs.retryProcedureError=true;
warningArgs.resultsResponse.fileContent=serializeJSON([
    {n=301,nm="Aviso induzido",r="R1",c="C1",g="M",tn="00:24:00"},
    {n=305,nm="Resultado publicável",r="R1",c="C1",g="M",tn="00:25:00"}
]);
warningsImport=engine.publish(argumentCollection=warningArgs);
check(warningsImport.warning AND warningsImport.total EQ 1,"A mixed run commits with a warning and reports only the newly published row");
warningCall=queue.submission(warningSubmission,false,20);
check(warningCall.queue_status EQ "processado" AND warningCall.erro_codigo EQ "procedure_warning" AND warningCall.total_resultados EQ 1,
    "Queue persists the warning and current-run result count on the completed retry");
check(warningCall.tentativas EQ 2,"The successful retry records exactly one new attempt");
warningRows=queryExecute("SELECT num_peito,nome FROM tb_resultados WHERE id_evento=620 AND num_peito IN (301,305) ORDER BY num_peito");
check(warningRows.recordcount EQ 2 AND warningRows.nome[1] EQ "Resultado exato" AND warningRows.nome[2] EQ "Resultado publicável",
    "The valid row publishes and the rejected row's older result survives");

queryExecute("INSERT INTO tb_resultados_importacoes (id_resultado_importacao,public_id,id_evento,client_id,url_resultado,url_resultado_publica,data_recebimento)
    SELECT 18,'00000000-0000-4000-8000-000000000018',id_evento,client_id,url_resultado,url_resultado_publica,data_recebimento+interval '1 minute'
    FROM tb_resultados_importacoes WHERE id_resultado_importacao=17");
statusArgs=duplicate(publishArgs);
statusArgs.submissionId="00000000-0000-4000-8000-000000000018";
statusArgs.resultsResponse.fileContent=serializeJSON([
    {n=401,nm="Desclassificado",r="R1",c="C1",g="M",s="DSQ"},
    {n=402,nm="Desclassificado alternativo",r="R1",c="C1",g="M",s="DQ"},
    {n=403,nm="Não terminou",r="R1",c="C1",g="M",s="DNF"},
    {n=404,nm="Não largou",r="R1",c="C1",g="M",s="DNS",tn="00:25:00"},
    {n=405,nm="Tempo após status vazio",r="R1",c="C1",g="M",s=" ",tn="00:23:00"},
    {n=406,nm="Tempo sem status",r="R1",c="C1",g="M",tn="00:24:00"},
    {n=407,nm="Sem tempo e sem status",r="R1",c="C1",g="M"}
]);
statusImport=engine.publish(argumentCollection=statusArgs);
check(statusImport.total EQ 7,"Non-finish rows and valid finish times can be processed together");
statusRows=queryExecute("SELECT tempo_total, tempo_total IS NULL AS no_time FROM tb_resultados_temp WHERE id_evento='620' ORDER BY num_peito");
check(statusRows.tempo_total[1] EQ "DESCLASSIFICADO" AND statusRows.tempo_total[2] EQ "DESCLASSIFICADO","DSQ and DQ use the database's disqualification marker");
check(statusRows.tempo_total[3] EQ "NÃO TERMINOU","DNF uses the database's non-finish marker");
check(statusRows.no_time[4] AND statusRows.no_time[7],"DNS and an absent time are stored as SQL null");
check(statusRows.tempo_total[5] EQ "00:23:00" AND statusRows.tempo_total[6] EQ "00:24:00","Blank or absent status falls back to the RaceTag finish time");

// A start list has chip IDs but no race results. Never replace a completed import with it.
rosterArgs=duplicate(statusArgs);
rosterArgs.submissionId="";
rosterArgs.automated=false;
rosterArgs.resultsResponse.fileContent=serializeJSON([
    {n=401,nm="Inscrição",r="R1",c="C1",g="M",tl=["1234"],aw={}},
    {n=402,nm="Tempo vazio",r="R1",c="C1",g="M",tn="00:00:00.000"}
]);
rosterBlocked=false;
try { engine.publish(argumentCollection=rosterArgs); }
catch(RaceTag.NoFinishData emptyRoster) { rosterBlocked=true; }
check(rosterBlocked,"A start list cannot be published as results");
check(queryExecute("SELECT 1 FROM tb_resultados_temp WHERE id_evento='620'").recordCount EQ 7
    AND queryExecute("SELECT 1 FROM tb_resultados WHERE id_evento=620").recordCount EQ 7,
    "A start list preserves both the staging area and the previous results");

// Express catalog entry is a different operation from publishing results.
expressSource="00000000-0000-4000-8000-000000000071";
staleExpressSource="00000000-0000-4000-8000-000000000070";
spoofedExpressSource="00000000-0000-4000-8000-000000000072";
failedLinkSource="00000000-0000-4000-8000-000000000073";
failedAuditSource="00000000-0000-4000-8000-000000000074";
unsafePublicSource="00000000-0000-4000-8000-000000000075";
trustedExpressTechnical="https://resultados.racetag.com.br/fixture/data/EXPRESS/event.json";
trustedExpressPublic="https://viewer.fixture.example/render/" & chr(35) & "/desafio-neblina";
queryExecute("INSERT INTO public.tb_resultados_importacoes
    (id_resultado_importacao,public_id,client_id,external_event_id,url_resultado,url_resultado_publica,data_recebimento,open_results_enabled)
    SELECT n,CAST(id AS uuid),'fixture-timer',external_id,
        'https://resultados.racetag.com.br/fixture/data/' || source_id || '/event.json',
        CASE WHEN n=71 THEN :public_url WHEN n=75 THEN 'https://openresults.run/evento/nao-publicar/'
            ELSE 'https://resultados.racetag.com.br/fixture/' END, CAST(received AS timestamp),false
    FROM (VALUES
        (70,'00000000-0000-4000-8000-000000000070','EXPRESS','EXPRESS','2031-04-08 11:00'),
        (71,'00000000-0000-4000-8000-000000000071','EXPRESS','EXPRESS','2031-04-08 11:01'),
        (72,'00000000-0000-4000-8000-000000000072','OTHER','SPOOF','2031-04-08 11:02'),
        (73,'00000000-0000-4000-8000-000000000073','ROLLBACKLINK','ROLLBACKLINK','2031-04-08 11:03'),
        (74,'00000000-0000-4000-8000-000000000074','ROLLBACKAUDIT','ROLLBACKAUDIT','2031-04-08 11:04'),
        (75,'00000000-0000-4000-8000-000000000075','NOPUBLIC','NOPUBLIC','2031-04-08 11:05')
    ) src(n,id,external_id,source_id,received)",{public_url={value=trustedExpressPublic,cfsqltype="cf_sql_varchar"}});
safeExpressRefs=queue.expressSourceReferences(trustedExpressTechnical,trustedExpressPublic,"EXPRESS","fixture-timer","racezone");
check(compare(safeExpressRefs.technicalUrl,trustedExpressTechnical) EQ 0 AND compare(safeExpressRefs.publicUrl,trustedExpressPublic) EQ 0,
    "Express accepts distinct validated technical and public URLs, preserving the viewer fragment");
for (invalidExpressPublic in ["","http://viewer.fixture.example/resultado","https://user@viewer.fixture.example/resultado",
        trustedExpressTechnical,"https://viewer.fixture.example/data/EXPRESS/results.json",
        "https://openresults.run/evento/nao-publicar/","https://admin.runnerhub.run/resultado","https://roadrunners.run/resultado",
        "https://openresults.run./evento/nao-publicar/","https://admin.roadrunners.run./resultado","https://127.0.0.1/resultado",
        "https://[::1]/resultado","https://localhost/resultado"]) {
    fallbackExpressRefs=queue.expressSourceReferences(trustedExpressTechnical,invalidExpressPublic,"EXPRESS","fixture-timer","racezone");
    check(compare(fallbackExpressRefs.technicalUrl,trustedExpressTechnical) EQ 0 AND !len(fallbackExpressRefs.publicUrl ?: ""),
        "An absent, unsafe, technical or platform-owned public URL is not saved as the public result link");
}
check(structIsEmpty(queue.expressSourceReferences(trustedExpressTechnical,trustedExpressPublic,"WRONG","fixture-timer","racezone")),
    "A valid public URL cannot compensate for an invalid technical source identity");
queryExecute("INSERT INTO public.tb_evento_corridas (id_evento,nome_evento,tag,cidade,cod_cidade,estado,data_inicial,data_final,ativo)
    VALUES (801,'Trilha Pedra de Rubi','trilha-rubi','Curitiba',4106902,'PR','2031-04-08','2031-04-09',true),
           (802,'Memorial Pedra de Mármore','pedra-marmore','Curitiba',4106902,'PR','2031-04-08','2031-04-09',false)");
nearCity=queue.expressCityChoices("sc","florianopolis");
check(arrayLen(nearCity) EQ 1 AND nearCity[1].cityId EQ 4205407 AND nearCity[1].label EQ "Florianópolis/SC"
    AND arrayLen(queue.expressCityChoices("pr","florianopolis")) EQ 0,
    "Express municipality search is accent-insensitive and restricted by chosen UF");
queryExecute("INSERT INTO public.tb_cidades(cod_cidade,nome_cidade,uf) VALUES
    (2507507,'João Pessoa','PB'),(2509917,'João Pessoa do Vale','PB'),(2509933,'Aaa','PB'),(3500709,'Agudos','SP'),
    (3551909,'Taciba','SP'),(1506807,'Santarém','PA'),(3550308,'São Paulo','SP'),(3144805,'Nova Lima','MG'),
    (2508604,'Lucena','PB'),(2512903,'Rio Tinto','PB'),(4123501,'Santa Helena','PR'),(4215554,'Santa Helena','SC')");
spExpressCities=queue.expressCityChoices("sp","AGUDOS");
check(arrayLen(spExpressCities) EQ 1 AND spExpressCities[1].cityId EQ 3500709 AND spExpressCities[1].label EQ "Agudos/SP"
    AND !arrayLen(queue.expressCityChoices("PR","Agudos")),"The express municipality search accepts SP without crossing state boundaries");

// Seed every cache the public draft path uses, so this test cannot contact the provider.
spPreviewCachePrefix="business-racetag-review-v2-" & hash(getApplicationMetadata().name ?: "business","SHA-256") & "-";
spCatalogueKey=spPreviewCachePrefix & "catalogue-" & hash("https://resultados.racetag.com.br/fixture/data/events.json","SHA-256");
spRoutesKey=spPreviewCachePrefix & "express-routes-" & hash(trustedExpressTechnical,"SHA-256");
cachePut(spRoutesKey,{routes=[]},createTimeSpan(0,0,5,0));
spPreviewService=new services.RaceTagReviewSuggestionService();
transaction {
    queryExecute("INSERT INTO public.tb_cidades VALUES (9910001,'Marília','SP'),(9910002,'Parauapebas','PA'),
        (9910003,'Conceição do Pará','MG'),(9910004,'Iúna','ES')");
    splitCatalogue={ok=true,items={}};
    splitCatalogue.items[hash("EXPRESS","SHA-256")]={name="Corrida da Serra",place="IÚNA E/S",startDate="2026-12-20"};
    cachePut(spCatalogueKey,splitCatalogue,createTimeSpan(0,0,5,0));
    splitDraft=spPreviewService.prepareExpressEvent(expressSource).draft;
    check(splitDraft.uf EQ "ES" AND splitDraft.cityId EQ 9910004,"The separated E/S belongs to the verified city Iúna/ES");
    queryExecute("INSERT INTO public.tb_evento_corridas (id_evento,nome_evento,tag,cidade,estado,data_inicial,data_final)
        VALUES (991001,'UNIMED RUN','fixture-marilia','Marília','SP','2026-12-19','2026-12-19'),
               (991002,'CORRIDA BIO-CARAJÁS 2025','fixture-carajas','Parauapebas','PA','2025-10-05','2025-10-05')");
    for (reviewPlace in [
        {place="PRAÇA DA AVENIDA CASCATA - MARILIA - SP",explicit=true,id=991001},
        {place="MARILIA - SP - ESTÁDIO",explicit=true,id=991001},
        {place="MARILIA (ESTÁDIO)",explicit=false,id=991001},
        {place="SERRA DOS CARAJÁS - PARAUAPEBAS - PA",explicit=true,id=991002},
        {place="SERRA DOS CARAJÁS — PARAUAPEBAS — PARÁ",explicit=true,id=991002},
        {place="PRAÇA DA AVENIDA CASCATA - MARILIA",explicit=false,id=991001},
        {place="Marília",explicit=false,id=991001},
        {place="Conceição do Pará",explicit=false,id=0},
        {place="PRAÇA DA AVENIDA CASCATA - MARILIA - PA",explicit=true,id=0},
        {place="Agudos - Marília - SP",explicit=true,id=0}
    ]) {
        placeCatalogue={ok=true,items={}};
        placeCatalogue.items[hash("EXPRESS","SHA-256")]={place=reviewPlace.place,
            name=reviewPlace.id EQ 991002 ? "CORRIDA BIO-CARAJÁS 2025" : "UNIMED RUN",
            startDate=reviewPlace.id EQ 991002 ? "2025-10-05" : "2026-12-19"};
        cachePut(spCatalogueKey,placeCatalogue,createTimeSpan(0,0,5,0));
        placePreview=spPreviewService.compareSuggestion(expressSource);
        check(placePreview.source.explicitState EQ reviewPlace.explicit,
            "Batch review distinguishes an explicit state from a guessed one: " & reviewPlace.place);
        if (reviewPlace.id) {
            check(placePreview.status EQ "probable" AND placePreview.events[1].eventId EQ reviewPlace.id
                AND placePreview.events[1].sameCity,"Verified last municipality for " & reviewPlace.place);
        } else {
            check(placePreview.status NEQ "probable","A conflict or ambiguous city must not be promoted: " & reviewPlace.place);
        }
    }
    transaction action="rollback";
}
transaction {
    // Runway's HTML prefix may be removed only while previewing, and only
    // for the trusted partner client and the unchanged external ID.
    runwayAddress="https://runwaycrono.com.br/resultados.html/data/EXPRESS/event.json";
    runwayData="https://runwaycrono.com.br/data/";
    runwayCatalogueKey=spPreviewCachePrefix & "catalogue-" & hash(runwayData & "events.json","SHA-256");
    runwayRoutesKey=spPreviewCachePrefix & "express-routes-" & hash(runwayData & "EXPRESS/event.json","SHA-256");
    runwayCatalogue={ok=true,items={}};
    runwayCatalogue.items[hash("EXPRESS","SHA-256")]={name="Trilha Pedra de Rubi",place="Curitiba - PR",startDate="2031-04-08",endDate="2031-04-09"};
    cachePut(runwayCatalogueKey,runwayCatalogue,createTimeSpan(0,0,5,0));
    cachePut(runwayRoutesKey,{routes=[],distances=[5000],authorization="yes"},createTimeSpan(0,0,5,0));
    queryExecute("UPDATE public.tb_resultados_importacoes SET url_resultado=:address WHERE public_id=CAST(:id AS uuid)",
        {address=runwayAddress,id=expressSource});
    check(spPreviewService.compareSuggestion(expressSource,false).status EQ "unsupported",
        "Preview normalization never authorizes an unapproved partner client");
    queryExecute("UPDATE public.tb_resultados_importacoes SET client_id='timer-racezone' WHERE public_id=CAST(:id AS uuid)",{id=expressSource});
    runwayPreview=spPreviewService.compareSuggestion(expressSource,false);
    check(runwayPreview.reviewOnly AND runwayPreview.status EQ "review" AND runwayPreview.events[1].eventId EQ 801
        AND runwayPreview.source.url EQ runwayData & "EXPRESS/event.json" AND runwayPreview.source.distances[1] EQ 5000
        AND queue.submission(expressSource,true,0).url_resultado[1] EQ runwayAddress
        AND structIsEmpty(new services.RaceTagQueueProcessor().automaticSource(runwayAddress,"EXPRESS","timer-racezone","racezone")),
        "Runway HTML prefix normalization supports read-only review, not automatic processing or a stored URL change");
    queryExecute("UPDATE public.tb_resultados_importacoes SET external_event_id='OTHER' WHERE public_id=CAST(:id AS uuid)",{id=expressSource});
    check(spPreviewService.compareSuggestion(expressSource,false).status EQ "unsupported","A different external ID is still rejected");
    cacheRemove(runwayCatalogueKey);
    cacheRemove(runwayRoutesKey);
    transaction action="rollback";
}
transaction {
    reviewCatalogue={ok=true,items={}};
    reviewCatalogue.items[hash("EXPRESS","SHA-256")]={name="Trilha Pedra de Rubi",place="Curitiba - PR",startDate="2031-04-08",endDate="2031-04-09"};
    cachePut(spCatalogueKey,reviewCatalogue,createTimeSpan(0,0,5,0));
    cachePut(spRoutesKey,{routes=[],distances=[500,5000],authorization="yes"},createTimeSpan(0,0,5,0));
    queryExecute("INSERT INTO public.tb_evento_corridas_percursos VALUES (801,5,'km'),(801,500,'m')");
    queryExecute("UPDATE public.tb_resultados_importacoes SET open_results_enabled=true WHERE public_id=CAST(:id AS uuid)",
        {id={value=expressSource,cfsqltype="cf_sql_varchar"}});
    preview=spPreviewService.compareSuggestion(expressSource);
    check(preview.status EQ "probable" AND preview.source.explicitState AND preview.source.authorization EQ "yes"
        AND preview.events[1].eventId EQ 801 AND preview.events[1].sameCity AND preview.events[1].sameDate
        AND arrayToList(preview.events[1].distances) EQ "500,5000","Batch review matches route evidence in meters with one exact event");
    explicitReview=spPreviewService.compareSuggestion(expressSource,false,801);
    check(explicitReview.reviewOnly AND explicitReview.status EQ "review" AND explicitReview.events[1].eventId EQ 801
        AND arrayToList(explicitReview.events[1].distances) EQ "500,5000","Simulated recommendations require explicit review even for a perfect match");
    staleReview=spPreviewService.compareSuggestion(expressSource,false,802);
    check(staleReview.reviewOnly AND len(staleReview.error) AND !arrayLen(staleReview.events),
        "An inactive suggested event never falls through to a different target");
    cachePut(spCatalogueKey,{ok=true,items={}},createTimeSpan(0,0,5,0));
    missingReview=spPreviewService.compareSuggestion(expressSource,false,801);
    check(missingReview.reviewOnly AND len(missingReview.error) AND !arrayLen(missingReview.events),
        "A simulation cannot replace missing live source metadata");
    reviewCatalogue.items[hash("EXPRESS","SHA-256")].place="Arena de largada";
    cachePut(spCatalogueKey,reviewCatalogue,createTimeSpan(0,0,5,0));
    widenedReview=spPreviewService.compareSuggestion(expressSource,false);
    check(widenedReview.reviewOnly AND widenedReview.status EQ "review" AND widenedReview.events[1].eventId EQ 801
        AND !widenedReview.source.explicitState,"A matching title and date with no UF may be reviewed, never preselected");
    check(!val(queue.submission(expressSource,true,0).saved_link_event_id[1] ?: ""),"Comparison must not save");
    check(queue.saveManualLink(expressSource,801,0,123,true).status EQ "saved","Batch accepts reviewed unlinked submission");
    check(queue.saveManualLink(expressSource,801,0,123,true).status EQ "unchanged","Batch duplicate is idempotent");
    check(queue.saveManualLink(expressSource,620,0,123,true).status EQ "changed","Batch never overwrites an intervening link");
    queryExecute("UPDATE public.tb_resultados_importacoes SET open_results_enabled=true WHERE id_resultado_importacao IN (70,73)");
    check(queue.saveManualLink(staleExpressSource,801,0,123,true).status EQ "unavailable","Batch rejects old webhook");
    conflictChoice=[{eventId=801},{eventId=622}];
    queue.addReviewConflicts(queue.submission(failedLinkSource,true,0).event_group[1],conflictChoice);
    conflictReply=queue.saveManualLink(failedLinkSource,801,0,123,true);
    check(conflictReply.status EQ "conflict" AND arrayLen(conflictReply.conflicts) EQ 1
        AND arrayLen(conflictChoice[1].conflicts) EQ 1 AND !arrayLen(conflictChoice[2].conflicts)
        AND conflictChoice[1].conflicts[1].number EQ conflictReply.conflicts[1].number
        AND conflictReply.conflicts[1].code EQ "EXPRESS" AND conflictReply.conflicts[1].url EQ trustedExpressTechnical,
        "Batch preview and locked conflict identify the same pending source");
    check(queue.submission(expressSource,true,0).queue_status[1] EQ "pendente"
        AND queue.submission(expressSource,true,0).tentativas[1] EQ 0,"Approval never processes a result");
    queryExecute("UPDATE tb_resultados_importacoes SET status_processamento='processado',
            url_resultado_publica='https://timing.example.org/?key=must-not-be-shown'
        WHERE public_id=CAST(:submission AS uuid)",{submission=expressSource});
    savedConflict=queue.saveManualLink(failedLinkSource,801,0,123,true);
    check(savedConflict.status EQ "conflict" AND savedConflict.conflicts[1].reason EQ "saved"
        AND !len(savedConflict.conflicts[1].publicUrl),"A saved decision is visible but sensitive URL parameters are not");
    transaction action="rollback";
}
cachePut(spRoutesKey,{routes=[]},createTimeSpan(0,0,5,0));
for (spProviderPlace in ["Agudos - SP","Agudos/SP","Agudos (SP)","Agudos sp","Agudos"]) {
    spCatalogue={ok=true,items={}};
    spCatalogue.items[hash("EXPRESS","SHA-256")]={name="Corrida de Agudos",place=spProviderPlace,startDate="2031-04-08",endDate="",organizer=""};
    cachePut(spCatalogueKey,spCatalogue,createTimeSpan(0,0,5,0));
    spDraft=spPreviewService.prepareExpressEvent(expressSource);
    check(spDraft.status EQ "ready" AND spDraft.draft.city EQ "Agudos" AND spDraft.draft.uf EQ "SP" AND spDraft.draft.cityId EQ 3500709,
        "The RaceTag express draft resolves the canonical São Paulo municipality for " & spProviderPlace);
}
// The provider may use spaces, full UF names and descriptive venue prefixes.
for (expressLocationCase in [
        {place="Taciba SP",city="Taciba",uf="SP",id=3551909},
        {place="Taciba" & chr(160) & "SP",city="Taciba",uf="SP",id=3551909},
        {place="SANTARÉM-PARÁ",city="Santarém",uf="PA",id=1506807},
        {place="Santarem — Para",city="Santarém",uf="PA",id=1506807},
        {place="São Paulo",city="São Paulo",uf="SP",id=3550308},
        {place="São Paulo São Paulo",city="São Paulo",uf="SP",id=3550308},
        {place="ETAPA MACACOS - NOVA LIMA",city="Nova Lima",uf="MG",id=3144805}
]) {
    spCatalogue.items[hash("EXPRESS","SHA-256")].place=expressLocationCase.place;
    cachePut(spCatalogueKey,spCatalogue,createTimeSpan(0,0,5,0));
    expressLocationDraft=spPreviewService.prepareExpressEvent(expressSource);
    check(expressLocationDraft.status EQ "ready" AND expressLocationDraft.draft.city EQ expressLocationCase.city
        AND expressLocationDraft.draft.uf EQ expressLocationCase.uf AND expressLocationDraft.draft.cityId EQ expressLocationCase.id,
        "The RaceTag express draft resolves the correct municipality for " & expressLocationCase.place);
}
for (expressAmbiguousPlace in ["Lucena - Rio Tinto","Santa Helena","Santarém-Acre"]) {
    spCatalogue.items[hash("EXPRESS","SHA-256")].place=expressAmbiguousPlace;
    cachePut(spCatalogueKey,spCatalogue,createTimeSpan(0,0,5,0));
    expressLocationDraft=spPreviewService.prepareExpressEvent(expressSource);
    check(expressLocationDraft.status EQ "ready" AND expressLocationDraft.draft.cityId EQ 0,
        "The RaceTag express draft does not guess a municipality for " & expressAmbiguousPlace);
}
expressStates={AC="Acre",AL="Alagoas",AP="Amapá",AM="Amazonas",BA="Bahia",CE="Ceará",DF="Distrito Federal",ES="Espírito Santo",
    GO="Goiás",MA="Maranhão",MT="Mato Grosso",MS="Mato Grosso do Sul",MG="Minas Gerais",PA="Pará",PB="Paraíba",PR="Paraná",
    PE="Pernambuco",PI="Piauí",RJ="Rio de Janeiro",RN="Rio Grande do Norte",RS="Rio Grande do Sul",RO="Rondônia",RR="Roraima",
    SC="Santa Catarina",SE="Sergipe",SP="São Paulo",TO="Tocantins"};
expressFixtureCityId=9900000;
for (expressUf in expressStates) {
    expressFixtureCityId++;
    queryExecute("INSERT INTO public.tb_cidades (cod_cidade,nome_cidade,uf) VALUES (:id,'Cidade do Ensaio',:uf)",{
        id={value=expressFixtureCityId,cfsqltype="cf_sql_integer"},uf={value=expressUf,cfsqltype="cf_sql_varchar"}});
    spCatalogue.items[hash("EXPRESS","SHA-256")].place="Cidade do Ensaio, " & expressStates[expressUf];
    cachePut(spCatalogueKey,spCatalogue,createTimeSpan(0,0,5,0));
    expressLocationDraft=spPreviewService.prepareExpressEvent(expressSource);
    check(expressLocationDraft.status EQ "ready" AND expressLocationDraft.draft.city EQ "Cidade do Ensaio"
        AND expressLocationDraft.draft.uf EQ expressUf AND expressLocationDraft.draft.cityId EQ expressFixtureCityId,
        "Every Brazilian UF name resolves to its exact code, including " & expressStates[expressUf]);
}
spSuggestionGroup=queue.submission(expressSource,true,0).event_group[1];
spSuggestionCacheKey=spPreviewCachePrefix & "group-v2-" & spSuggestionGroup;
spCatalogue.items[hash("EXPRESS","SHA-256")].place="Agudos - SP";
cachePut(spCatalogueKey,spCatalogue,createTimeSpan(0,0,5,0));
for (legacySuggestionStatus in ["probable","review","no_match","unavailable","unsupported"]) {
    cachePut(spSuggestionCacheKey,{status=legacySuggestionStatus,events=[],externalLabel="Previous result"},createTimeSpan(0,0,5,0));
    check(spPreviewService.cachedFor(spSuggestionGroup).status EQ legacySuggestionStatus,
        "The São Paulo fix preserves a previous suggestion with status " & legacySuggestionStatus);
}
cachePut(spSuggestionCacheKey,{status="insufficient",events=[],externalLabel="Corrida de Agudos · Agudos - SP"},createTimeSpan(0,0,5,0));
check(spPreviewService.cachedFor(spSuggestionGroup).status EQ "not_checked",
    "An insufficient decision cached before the São Paulo correction is eligible for analysis again");
spReanalysis=spPreviewService.analyze(expressSource);
spCachedReanalysis=spPreviewService.cachedFor(spSuggestionGroup);
check(spReanalysis.status EQ "no_match" AND spCachedReanalysis.status EQ "no_match"
    AND spCachedReanalysis.metadataRevision EQ "20261129-place",
    "The next analysis replaces the stale Agudos/SP decision with a revisioned no-match decision");
cacheRemove(spSuggestionCacheKey);
spCatalogue.items[hash("EXPRESS","SHA-256")].place="";
cachePut(spCatalogueKey,spCatalogue,createTimeSpan(0,0,5,0));
spCurrentInsufficient=spPreviewService.analyze(expressSource);
check(spCurrentInsufficient.status EQ "insufficient" AND spCurrentInsufficient.metadataRevision EQ "20261129-place"
    AND spPreviewService.cachedFor(spSuggestionGroup).status EQ "insufficient",
    "A genuinely incomplete provider event is still classified and cached as insufficient after the fix");
for (emptyCatalogueOk in [true,false]) {
    cachePut(spCatalogueKey,{ok=emptyCatalogueOk,items={}},createTimeSpan(0,0,5,0));
    emptyExpressDraft=spPreviewService.prepareExpressEvent(expressSource);
    check(emptyExpressDraft.status EQ "ready" AND !emptyExpressDraft.draft.metadataAvailable
        AND emptyExpressDraft.draft.name EQ "" AND emptyExpressDraft.draft.startDate EQ "" AND emptyExpressDraft.draft.cityId EQ 0
        AND emptyExpressDraft.draft.publicUrl EQ trustedExpressPublic,
        "An already approved submission can start an editable express draft without cached source metadata");
}
cacheRemove(spSuggestionCacheKey);
cacheRemove(spCatalogueKey);
cacheRemove(spRoutesKey);
for (citySearchTerm in ["JOÃO PESSOA", "joao pessoa", "JOÃO PESSSOA"]) {
    cityMatches=queue.expressCityChoices("PB",citySearchTerm);
    check(arrayLen(cityMatches) GTE 1 AND cityMatches[1].cityId EQ 2507507 AND cityMatches[1].label EQ "João Pessoa/PB",
        "Canonical João Pessoa ranks first for case/accent variants and a repeated-letter typo: " & citySearchTerm);
}
check(arrayLen(queue.expressCityChoices("PR","JOÃO PESSSOA")) EQ 0, "Typo matches cannot cross the selected state");
check(arrayLen(queue.expressCityChoices("PB","Aaaa")) EQ 0, "Short terms do not use fuzzy municipality matching");
expressData={name="Desafio da Neblina",startDate="2031-04-08",endDate="2031-04-09",uf="PR",cityId=4106902,type="trail"};
unpublishedBefore=queue.submission(expressSource,true,0);
existingEventCount=queryExecute("SELECT count(*) AS n FROM public.tb_evento_corridas").n[1];
existingResultCount=queryExecute("SELECT count(*) AS n FROM public.tb_resultados").n[1];
existingRunCount=queryExecute("SELECT count(*) AS n FROM public.tb_resultados_processa").n[1];
crossState=duplicate(expressData);
crossState.cityId=4209102;
invalidCity=queue.createExpressEvent(expressSource,crossState,123,"127.0.0.1");
invalidDate=duplicate(expressData);
invalidDate.endDate="2031-04-07";
check(invalidCity.status EQ "invalid" AND queue.createExpressEvent(expressSource,invalidDate,123,"127.0.0.1").status EQ "invalid",
    "Creating an event rejects wrong-state city codes and invalid date ranges");
check(queue.createExpressEvent(expressSource,expressData,0,"127.0.0.1").status EQ "unavailable"
    AND queue.createExpressEvent(staleExpressSource,expressData,123,"127.0.0.1").status EQ "unavailable"
    AND queue.createExpressEvent(spoofedExpressSource,expressData,123,"127.0.0.1").status EQ "unavailable",
    "Express creation rejects a missing actor, a stale submission and a mismatched external ID");
duplicateData=duplicate(expressData);
duplicateData.name="Trilha Pedra de Rubí";
duplicateEvent=queue.createExpressEvent(expressSource,duplicateData,123,"127.0.0.1");
check(duplicateEvent.status EQ "duplicate" AND arrayLen(duplicateEvent.events) EQ 1 AND duplicateEvent.events[1].eventId EQ 801,
    "An existing active event is returned to the modal as a duplicate candidate");
duplicateData.name="Memorial Pedra de Marmore";
inactiveDuplicate=queue.createExpressEvent(expressSource,duplicateData,123,"127.0.0.1");
check(inactiveDuplicate.status EQ "duplicate" AND find("802",inactiveDuplicate.message) GT 0,
    "Exact duplicates of inactive catalogue records also require review");
check(queryExecute("SELECT count(*) AS n FROM public.tb_evento_corridas").n[1] EQ existingEventCount,
    "Validation and duplicate checks create no event");

for (failureCase in [
    {id=failedLinkSource,actor=999002,title="Travessia Aurora do Sul",constraintName="fixture_express_link_failure"},
    {id=failedAuditSource,actor=999001,title="Festival Cume Dourado",constraintName="fixture_express_audit_failure"}
]) {
    rollbackData=duplicate(expressData);
    rollbackData.name=failureCase.title;
    failureVerified=false;
    failureObserved="";
    try { failureObserved=queue.createExpressEvent(failureCase.id,rollbackData,failureCase.actor,"127.0.0.1").status; }
    catch(any injectedFailure) {
        failureObserved=injectedFailure.message & " " & (injectedFailure.detail ?: "") & " SQL: " & (injectedFailure.sql ?: "");
        failureVerified=findNoCase(failureCase.constraintName,failureObserved) GT 0;
    }
    afterFailure=queue.submission(failureCase.id,true,0);
    check(failureVerified AND queryExecute("SELECT count(*) AS n FROM public.tb_evento_corridas").n[1] EQ existingEventCount
        AND queryExecute("SELECT count(*) AS n FROM public.tb_log WHERE log_item='criar_evento_expresso'").n[1] EQ 0
        AND val(afterFailure.saved_link_event_id[1] ?: 0) EQ 0 AND afterFailure.queue_status[1] EQ "pendente",
        "Failure of the link or audit insert rolls back the preceding catalog insert and preserves the queue: " & failureCase.constraintName & " / " & failureObserved);
}

tamperedExpressData=duplicate(expressData);
for (fakeField in ["technicalUrl","eventUrl","publicUrl","url_wiclax","url_resultado","url_resultado_publica"]) {
    tamperedExpressData[fakeField]="https://ignored.fixture.example/" & fakeField;
}
expressResult=queue.createExpressEvent(expressSource,tamperedExpressData,123,"127.0.0.1");
check(expressResult.status EQ "created","An active express event and source link can be created together");
expressParams={eventId={value=expressResult.eventId,cfsqltype="cf_sql_integer"}};
expressEvent=queryExecute("SELECT nome_evento,cidade,cod_cidade,estado,pais,tag,ativo,data_inicial,data_final,tipo_corrida,
    url_wiclax,url_resultado FROM public.tb_evento_corridas WHERE id_evento=:eventId",expressParams);
check(expressEvent.recordcount EQ 1 AND expressEvent.nome_evento[1] EQ expressData.name AND expressEvent.ativo[1]
    AND expressEvent.cidade[1] EQ "Curitiba" AND expressEvent.cod_cidade[1] EQ 4106902 AND expressEvent.estado[1] EQ "PR"
    AND expressEvent.pais[1] EQ "BR" AND expressEvent.tag[1] EQ "2031-desafio-da-neblina" AND expressEvent.tipo_corrida[1] EQ "trail"
    AND dateFormat(expressEvent.data_inicial[1],"yyyy-mm-dd") EQ expressData.startDate
    AND dateFormat(expressEvent.data_final[1],"yyyy-mm-dd") EQ expressData.endDate,
    "The active catalog insert contains validated location, dates, slug and type");
check(compare(expressEvent.url_wiclax[1],trustedExpressTechnical) EQ 0 AND compare(expressEvent.url_resultado[1],trustedExpressPublic) EQ 0,
    "Express atomically copies both validated links from the locked queue row, ignoring URL fields supplied by the caller");
expressLinked=queue.submission(expressSource,true,0);
check(expressLinked.suggested_event_id[1] EQ expressResult.eventId AND expressLinked.link_source[1] EQ "manual"
    AND expressLinked.queue_status[1] EQ unpublishedBefore.queue_status[1] AND expressLinked.tentativas[1] EQ unpublishedBefore.tentativas[1]
    AND NOT expressLinked.open_results_enabled[1] AND val(expressLinked.id_evento[1] ?: 0) EQ 0,
    "The express flow only confirms the source group; the pending submission and denied intent remain untouched");
expressAudit=queryExecute("SELECT log_item_id,log_user,site FROM public.tb_log WHERE log_item='criar_evento_expresso'");
check(expressAudit.recordcount EQ 1 AND expressAudit.log_item_id[1] EQ "123," & expressResult.eventId & ",71"
    AND expressAudit.log_user[1] EQ "127.0.0.1" AND expressAudit.site[1] EQ "RH",
    "The catalog and link creation is audited atomically with the actor, event and submission IDs");
check(queue.createExpressEvent(expressSource,expressData,123,"127.0.0.1").status EQ "unavailable"
    AND queryExecute("SELECT count(*) AS n FROM public.tb_evento_corridas").n[1] EQ existingEventCount+1,
    "A repeated create cannot make a second event for the newly linked source");
unsafePublicData=duplicate(tamperedExpressData);
unsafePublicData.name="Circuito Horizonte de Safira";
unsafePublicData.uf="SC";
unsafePublicData.cityId=4209102;
unsafePublicResult=queue.createExpressEvent(unsafePublicSource,unsafePublicData,123,"127.0.0.1");
check(unsafePublicResult.status EQ "created","The absence of a safe public URL does not prevent express linking");
unsafePublicEvent=queryExecute("SELECT url_wiclax,url_resultado IS NULL AS no_public_url
    FROM public.tb_evento_corridas WHERE id_evento=:eventId",{eventId={value=unsafePublicResult.eventId,cfsqltype="cf_sql_integer"}});
check(unsafePublicEvent.recordcount EQ 1 AND unsafePublicEvent.no_public_url[1]
    AND compare(unsafePublicEvent.url_wiclax[1],"https://resultados.racetag.com.br/fixture/data/NOPUBLIC/event.json") EQ 0,
    "An unsafe queued public URL remains NULL and is not replaced with the JSON endpoint or a caller-supplied URL");
check(queryExecute("SELECT count(*) AS n FROM public.tb_resultados").n[1] EQ existingResultCount
    AND queryExecute("SELECT count(*) AS n FROM public.tb_resultados_processa").n[1] EQ existingRunCount,
    "Express creation does not process or publish results");
transaction {
    request.fixtureReads=[];
    request.fixtureProvider={};
    request.fixtureProvider[hash(discoveredTimer,"SHA-256")]=duplicate(discoveredFile);
    request.fixtureProvider[hash(discoveredCopy,"SHA-256")]=duplicate(discoveredFile);
    queryExecute("INSERT INTO tb_resultados_importacoes
        (id_resultado_importacao,public_id,client_id,url_resultado,url_resultado_publica,data_recebimento)
        VALUES (78,'00000000-0000-4000-8000-000000000078','timer-racezone',:timer,'https://resultados.racetag.com.br/novotimer/##/prova','2031-01-01'),
               (79,'00000000-0000-4000-8000-000000000079','timer-racezone',:copy,'https://resultados.racetag.com.br/racezone/##/prova','2031-01-02')",
               {timer=discoveredTimer,copy=discoveredCopy});
    check(queue.confirmPendingMirror(),"A new timer and aggregator can also be grouped before express creation");
    groupedDraft=duplicate(expressData);
    groupedDraft.name="Circuito especial do lago espelhado";
    groupedDraft.startDate="2031-01-02";
    groupedDraft.endDate="2031-01-02";
    groupedResult=queue.createExpressEvent("00000000-0000-4000-8000-000000000079",groupedDraft,123,"127.0.0.1");
    check(groupedResult.status EQ "created" AND queryExecute("SELECT 1 FROM tb_resultados_importacoes_vinculos l
        JOIN tb_evento_corridas e USING(id_evento) WHERE l.id_resultado_importacao IN (78,79) AND e.url_wiclax=:timer
        AND e.url_resultado='https://resultados.racetag.com.br/novotimer/##/prova'",{timer=discoveredTimer}).recordCount EQ 2,
        "Express creation uses the timer's URLs and links all verified sources atomically");
    transaction action="rollback";
}
// Generate a small cohort in the disposable test root only. The production
// registry and any real approvals are deliberately not copied into this test.
queryExecute("INSERT INTO tb_resultados_importacoes
    (id_resultado_importacao,public_id,client_id,url_resultado,url_resultado_publica,data_recebimento)
    SELECT n,CAST('00000000-0000-4000-8000-0000000000'||n AS uuid),'timer-racezone',
        'https://resultados.racetag.com.br/fixture/data/TRIAGE'||n||'/event.json',
        'https://resultados.racetag.com.br/fixture/##/triage-'||n,'2032-06-01'
    FROM generate_series(81,86) n");
testRef=queryExecute("SELECT md5(CAST(jsonb_build_array(trim(url_wiclax),trim(url_resultado),data_inicial,nome_evento) AS text)) AS signature
    FROM tb_evento_corridas WHERE id_evento=801").signature[1];
seeds=[];
for (num in [81,82,83,84,85,86]) {
    seedId="00000000-0000-4000-8000-0000000000" & num;
    seedGroup=queue.submission(seedId,true,0).event_group[1];
    kind=num EQ 81 ? "strong" : num EQ 82 ? "probable" : num EQ 83 ? "await" : "express";
    arrayAppend(seeds,'{"n":' & num & ',"g":"' & seedGroup & '","code":"TRIAGE' & num & '","kind":"' & kind
        & '","target":801,"guard":"split","ref":"' & testRef & '","name":"Desafio das Nuvens","start":"2032-06-01",'
        & '"finish":"2032-06-01","place":"CURITIBA","city":"Curitiba","uf":"PR","type":"rua","distances":[5000],'
        & '"warning":"","blocked":' & (num EQ 85 ? "true" : "false") & '}');
}
fileWrite(triagePath,"<cfabort/>" & chr(10) & "[" & arrayToList(seeds,",") & "]","utf-8");
triage=new services.ResultImportQueueService();
strongId="00000000-0000-4000-8000-000000000081";
strongRow=triage.submission(strongId,true,0);
check(strongRow.link_source[1] EQ "reviewed_origin" AND strongRow.suggested_event_id[1] EQ 801
    AND !triage.processingCandidate(strongId,true,0).recordCount,"A split source links but cannot replace the entire event");
transaction {
    request.fixtureReads=[];
    queryExecute("INSERT INTO tb_resultados_importacoes
        (id_resultado_importacao,public_id,client_id,url_resultado,url_resultado_publica,data_recebimento)
        SELECT 87,'00000000-0000-4000-8000-000000000087',client_id,replace(url_resultado,'/fixture/','/mycrono/'),
            '',data_recebimento+interval '1 minute' FROM tb_resultados_importacoes WHERE id_resultado_importacao=81");
    check(!triage.confirmPendingMirror() AND !arrayLen(request.fixtureReads)
        AND triage.submission(strongId,true,0).mirror_block[1] EQ "source_conflict"
        AND !triage.processingCandidate("00000000-0000-4000-8000-000000000087",true,0).recordCount,
        "The same code on an aggregator cannot bypass the split-distance guard");
    transaction action="rollback";
}
check(!triage.submission(strongId,false,99).recordCount,"The batch does not bypass account scope");
probableRows=triage.reviewedBatch("probable");
check(arrayLen(probableRows) EQ 1 AND probableRows[1].number EQ 82
    AND triage.submission(probableRows[1].submissionId,true,0).review_target[1] EQ 801
    AND !triage.submission(probableRows[1].submissionId,true,0).event_active[1],"Probable is review-only");
transaction {
    missingId=probableRows[1].submissionId;
    hiddenRoutesKey=spPreviewCachePrefix & "express-routes-" & hash("https://resultados.racetag.com.br/fixture/data/TRIAGE82/event.json","SHA-256");
    cachePut(spCatalogueKey,{ok=true,items={}},createTimeSpan(0,0,5,0));
    cachePut(hiddenRoutesKey,{routes=[],distances=[5000],authorization="yes",incomplete=false},createTimeSpan(0,0,5,0));
    queryExecute("UPDATE tb_evento_corridas SET url_wiclax='https://resultados.racetag.com.br/other/data/TRIAGE82/event.json',
        url_resultado='https://resultados.racetag.com.br/other/##/triage-82' WHERE id_evento=801");
    unlistedPreview=spPreviewService.compareSuggestion(missingId,false);
    check(unlistedPreview.reviewOnly AND unlistedPreview.status EQ "review" AND arrayLen(unlistedPreview.events) EQ 1
        AND unlistedPreview.events[1].eventId EQ 801 AND !len(unlistedPreview.source.startDate)
        AND find("TRIAGE82",unlistedPreview.source.name),"A reviewed pair missing from the index needs exact code, public tag and verified routes");
    duplicateCatalogue={ok=true,items={}};
    duplicateCatalogue.items[hash("TRIAGE82","SHA-256")]={};
    cachePut(spCatalogueKey,duplicateCatalogue,createTimeSpan(0,0,5,0));
    check(!arrayLen(spPreviewService.compareSuggestion(missingId,false).events),"Duplicate external IDs cannot use the unlisted review");
    cachePut(spCatalogueKey,{ok=true,items={}},createTimeSpan(0,0,5,0));
    queryExecute("UPDATE tb_evento_corridas SET url_resultado='https://resultados.racetag.com.br/other/##/wrong' WHERE id_evento=801");
    check(!arrayLen(spPreviewService.compareSuggestion(missingId,false).events),"A different public tag blocks unlisted review");
    queryExecute("UPDATE tb_evento_corridas SET url_resultado='https://resultados.racetag.com.br/other/##/triage-82',
        url_wiclax='https://resultados.racetag.com.br/other/data/triage82/event.json' WHERE id_evento=801");
    check(!arrayLen(spPreviewService.compareSuggestion(missingId,false).events),"A changed technical code blocks unlisted review");
    cacheRemove(hiddenRoutesKey);
    cacheRemove(spCatalogueKey);
    transaction action="rollback";
}
waitingId="00000000-0000-4000-8000-000000000083";
check(triage.submission(waitingId,true,0).triage_status[1] EQ "aguardando_dados"
    AND triage.setAwaitingData(waitingId,123,false)
    AND triage.submission(waitingId,true,0).triage_status[1] EQ "pendente","Explicit resume overrides the initial hold");
drafts=triage.reviewedBatch("express");
check(arrayLen(drafts) EQ 3 AND drafts[1].cityId EQ 4106902 AND !drafts[1].blocked AND drafts[2].blocked,
    "Preview includes blocked modalities and resolves the municipality in the selected state");
testData={name=drafts[1].name,startDate=drafts[1].startDate,endDate=drafts[1].endDate,cityId=drafts[1].cityId,uf="PR",type="rua"};
check(triage.createExpressEvent(drafts[2].submissionId,testData,123,"127.0.0.1",drafts[2].stamp).status EQ "unavailable"
    AND triage.createExpressEvent(drafts[1].submissionId,testData,123,"127.0.0.1",drafts[3].stamp).status EQ "unavailable"
    AND triage.createExpressEvent(drafts[1].submissionId,testData,123,"127.0.0.1","").status EQ "unavailable",
    "Blocked modes and missing or swapped evidence cannot create a catalogue entry");
queryExecute("UPDATE tb_resultados_importacoes SET url_resultado_publica='https://fixture.example/changed' WHERE id_resultado_importacao=86");
check(triage.createExpressEvent(drafts[3].submissionId,testData,123,"127.0.0.1",drafts[3].stamp).status EQ "unavailable","A changed public URL invalidates review");
check(triage.createExpressEvent(drafts[1].submissionId,testData,123,"127.0.0.1",drafts[1].stamp).status EQ "created"
    AND arrayLen(triage.reviewedBatch("express")) EQ 2
    AND triage.createExpressEvent(drafts[1].submissionId,testData,123,"127.0.0.1",drafts[1].stamp).status EQ "unavailable",
    "Only the reviewed draft is created once");
queryExecute("UPDATE tb_evento_corridas SET url_wiclax='https://different.example/data/OTHER/event.json' WHERE id_evento=801");
check(!triage.submission(strongId,true,0).event_active[1],"Changed catalogue identity invalidates approval");
include "racetag-recovery-batch.cfm";
include "racetag-recovery-source.cfm";
include "racetag-recovery-large.cfm";
// Use only the disposable database with the two fixture procedures.
bulkFixture=largeRecoveryFixture(1501);
bulkEngine=new services.RaceTagRecoveryBulk();
bulkPlan=new services.RaceTagRecoveryBatch().prepare(bulkFixture.meta,bulkFixture.rows,queryNew("num_peito"));
bulkPlan.blocks=bulkEngine.pack(bulkPlan,bulkFixture.rows,2026);
bulkPlan.priorTempCount=0;
transaction {
    try {
        bulkEngine.importBatch(99001,bulkPlan);
        check(queryExecute("SELECT count(*) AS n FROM public.tb_resultados_temp WHERE id_evento='99001'").n[1]==1501
            && queryExecute("SELECT count(*) AS n FROM public.tb_resultados WHERE id_evento=99001").n[1]==1501
            && queryExecute("SELECT count(*) AS n FROM public.tb_resultados_processa WHERE id_evento=99001").n[1]==1,
            "Only one processing run for all four blocks");
    } finally {
        transaction action="rollback";
    }
}
check(!queryExecute("SELECT 1 FROM public.tb_resultados WHERE id_evento=99001").recordCount
    && !queryExecute("SELECT 1 FROM public.tb_resultados_temp WHERE id_evento='99001'").recordCount
    && !queryExecute("SELECT 1 FROM public.tb_resultados_processa WHERE id_evento=99001").recordCount,
    "Rollback restores both rosters and the processing log");
writeOutput("RACETAG_QUEUE_ENGINE_OK" & chr(10));
</cfscript>
