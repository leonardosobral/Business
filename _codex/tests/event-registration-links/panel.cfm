<cfscript>
function assertCard(required boolean condition,required string label) {
    if (!condition) throw(message=label);
}

URL.sessao="conversoes";
registrationService=new services.EventRegistrationLinks();
conversionUrl="/eventos/?id_evento=801&sessao=conversoes";
conversionError="";
conversionUnavailable="";
conversionCanManage=true;
conversionCsrf="fixture-only";
conversionConfig=queryNew("event_id");
conversionResults=queryNew("event_id");

for (fixtureCase in [
    {primary="https://www.movnow.com.br/eventos/402",extras=["https://www.ticketsports.com.br/e/corrida-12345"],ticket=true,mov=true},
    {primary="https://www.ticketsports.com.br/e/corrida-12345",extras=[],ticket=true,mov=false},
    {primary="https://www.movnow.com.br/eventos/402",extras=[],ticket=false,mov=true},
    {primary="https://example.org/?dest=movnow.com.br",extras=[],ticket=false,mov=false}
]) {
    conversionPlatforms=registrationService.detect(fixtureCase.primary,serializeJSON(fixtureCase.extras));
    conversionSuggestedId=conversionPlatforms.ticketSportsEventId;
    savecontent variable="registrationHtml" {include "/eventos/form_edicao_conversoes.cfm";}
    assertCard((find('id="conversion-settings-title"',registrationHtml)>0)==fixtureCase.ticket,"Cartão Ticket Sports");
    assertCard((find('Gerar pixel',registrationHtml)>0)==fixtureCase.ticket,"Ação só na Ticket Sports");
    assertCard((find('id="conversion-movnow-title"',registrationHtml)>0)==fixtureCase.mov,"Cartão MovNow");
    assertCard((find('Integração em validação',registrationHtml)>0)==fixtureCase.mov,"Status MovNow");
    assertCard((find('Nenhuma plataforma compatível',registrationHtml)>0)==(!fixtureCase.mov && !fixtureCase.ticket),"Estado sem plataformas");
    if (fixtureCase.ticket) assertCard(find('value="12345"',registrationHtml)>0,"Sugestão do código Ticket Sports");
}
writeOutput("EVENT_REGISTRATION_CARDS_PASSED");
</cfscript>
