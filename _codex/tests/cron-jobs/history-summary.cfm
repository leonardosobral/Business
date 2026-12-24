<cfscript>
// Run after loading the first cfscript block from administracao/cron-jobs/home.cfm.
function checkCronHistory(required boolean condition, required string explanation) {
    if (!arguments.condition) throw(message=arguments.explanation);
    VARIABLES.cronHistoryChecks++;
}

VARIABLES.cronHistoryChecks = 0;
cronHistoryRaw = '{"ERROR_SAMPLES":[{"message":"Falha ao carregar a notícia na CBAt: 403 Forbidden","title":"Nova Norma 7 aprimora regras para corridas de rua"}],"success":false,"status":"completed_with_errors","RESPONSE_COMPACTED":true,"fatal_error":"","processed":20,"erros":1}';
cronHistoryTest = cronJobsBuildFriendlySummary(cronHistoryRaw);
checkCronHistory(cronHistoryTest.isJson AND cronHistoryTest.raw EQ cronHistoryRaw, "Keep the complete response.");
checkCronHistory(arrayLen(cronHistoryTest.errors) EQ 1 AND find("Nova Norma 7", cronHistoryTest.errors[1])
    AND find("403 Forbidden", cronHistoryTest.errors[1]), "Show the affected article and the HTTP error.");
checkCronHistory(arrayLen(cronHistoryTest.metrics) EQ 2 AND cronHistoryTest.metrics[1].value EQ "20"
    AND cronHistoryTest.metrics[2].value EQ "1", "Retain processed and error counts.");

cronHistoryTest = cronJobsBuildFriendlySummary('{"message":"Importação interrompida","fatal_error":"Falha na origem","results":[{"action":"Ignorado","message":"Duplicado"},{"action":"Erro","message":"Item <A> & B"}]}');
checkCronHistory(cronHistoryTest.message EQ "Importação interrompida" AND arrayLen(cronHistoryTest.errors) EQ 2
    AND cronHistoryTest.errors[1] EQ "Falha na origem" AND cronHistoryTest.errors[2] EQ "Item <A> & B",
    "Report fatal and individual errors, leaving HTML encoding to the view.");

cronHistoryTest = cronJobsBuildFriendlySummary('{"message":"Falha","fatal_error":"Falha","error_samples":[{"message":"A"}],"results":[{"action":"Erro","message":"A"},{"status":"rejected","error_code":"invalid_item"},{"action":"Erro","message":"C"}]}');
checkCronHistory(arrayLen(cronHistoryTest.errors) EQ 2 AND cronHistoryTest.errors[1] EQ "A"
    AND cronHistoryTest.errors[2] EQ "invalid_item", "Avoid duplicates and cap the list at two distinct errors.");
cronHistoryTest = cronJobsBuildFriendlySummary(serializeJSON({error_samples=[{title="A",message=repeatString("x",600)}]}));
checkCronHistory(len(cronHistoryTest.errors[1]) EQ 500, "Bound long error messages.");
cronHistoryTest = cronJobsBuildFriendlySummary('{"erros":["Erro A","Erro A"],"errors":["Erro B"]}');
checkCronHistory(cronHistoryTest.metrics[1].value EQ "2" AND arrayToList(cronHistoryTest.errors) EQ "Erro A,Erro B",
    "Retain the original error count and support both legacy arrays.");
cronHistoryTest = cronJobsBuildFriendlySummary('{"success":true,"message":"Versão preservada","erros":0,"results":[{"action":"Ignorado","message":"Preservado"}]}');
checkCronHistory(cronHistoryTest.message EQ "Versão preservada" AND !arrayLen(cronHistoryTest.errors), "Successful skips are not errors.");
cronHistoryTest = cronJobsBuildFriendlySummary('{"error_samples":[false,{"message":{}}],"results":[{},{"action":"Erro","message":"Falha válida"}]}');
checkCronHistory(cronHistoryTest.isJson AND arrayToList(cronHistoryTest.errors) EQ "Falha válida", "Ignore malformed samples.");
cronHistoryTest = cronJobsBuildFriendlySummary(cronHistoryRaw, "Timeout");
checkCronHistory(!cronHistoryTest.isJson AND cronHistoryTest.message EQ "Timeout", "Keep transport error precedence.");
cronHistoryTest = cronJobsBuildFriendlySummary('{"status":"failed","erros":1,"results":[');
checkCronHistory(cronHistoryTest.isJson AND cronHistoryTest.status EQ "failed", "Preserve the truncated JSON fallback.");

checkCronHistory(cronJobsHistoryTabUrl("erros", "5") EQ "./?aba=erros&historico_job_id=5##historico-recente", "Keep the ID when opening errors.");
checkCronHistory(cronJobsHistoryTabUrl("historico", "5") EQ "./?aba=historico&historico_job_id=5##historico-recente", "Keep the ID when returning to history.");
checkCronHistory(cronJobsHistoryTabUrl("erros", "5&acao=excluir") EQ "./?aba=erros##historico-recente", "Never forward nonnumeric job filters.");
checkCronHistory(cronJobsHistoryTabUrl("historico", "") EQ "./?aba=historico##historico-recente", "Keep global history unfiltered.");
</cfscript>
