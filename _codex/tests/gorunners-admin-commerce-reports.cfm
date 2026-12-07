<cfscript>
if (!(request.gorunnersCommerceReportsTestFixture ?: false)) abort;

checks = [];
function checkCommercialReport(required boolean passed, required string description) {
    if (!arguments.passed) throw(message=arguments.description);
    arrayAppend(checks, arguments.description);
}

fixture = {
    calls=0,
    enabled=false,
    fail=false,
    response=deserializeJSON('{
        "order_id":110,"product":"sponsored_competition",
        "period":{"from":"2026-11-10T03:00:00Z","to":"2026-11-11T03:00:00Z"},
        "summary":{"logo_views":415,"reach":"<5","area_interactions":0,"area_clicks":0,
            "link_clicks":{"website":4,"referencia-individual@example.invalid":2},"passes":7,"unique_runners":4,
            "km_in_area":1.2,"runs_crossing":2,"entries":5,"active_participants":"<5","runs":2,"km":13.4,
            "areas":3,"completions":0,"medals":0,"campaign_views":415,"campaign_link_clicks":6},
        "daily":[{"date":"2026-11-10","logo_views":415,"area_interactions":0,"area_clicks":0,"link_clicks":6,
            "passes":7,"unique_runners":"<5","email":"atividade@example.invalid"}],
        "by_hour":[{"hour":19,"passes":7}],"by_weekday":[{"weekday":2,"passes":7}],
        "top_hexes":[{"hex_id":"89a91b4602bffff","passes":7}],
        "top_ranking":[{"position":1,"value":58.7,"name":"campeao@example.invalid"}],
        "audience":{"cities":[{"name":"Florianópolis","pct":100}],"platforms":[{"name":"Web","pct":100}]}
    }')
};
fakeApi = {
    reportsReady=function() { return fixture.enabled; },
    call=function(required string method, required string path) {
        fixture.calls++;
        fixture.method = method;
        fixture.path = path;
        if (fixture.fail) throw(type="Zones.Unavailable", message="Falha simulada no GoRunners");
        return fixture.response;
    }
};
service = new administracao.gorunners.CommerceReports(fakeApi);
checkCommercialReport(service.order().status EQ "idle" && fixture.calls EQ 0, "A abertura aguarda identificação.");
checkCommercialReport(service.order("110").status EQ "unconfigured" && fixture.calls EQ 0, "A chave precisa de reports:read.");
fixture.enabled = true;

checkCommercialReport(service.order(["110","111"]).validation EQ "target"
    && service.order("../110").validation EQ "target"
    && service.order("9007199254740992").validation EQ "target"
    && fixture.calls EQ 0, "IDs inválidos são recusados antes da API.");
checkCommercialReport(service.sponsor("987.654.321-00").validation EQ "target"
    && service.sponsor("98765432100").query.target EQ ""
    && fixture.calls EQ 0, "Não pesquisa documentos.");
checkCommercialReport(service.order("110","2026-02-30").validation EQ "dates"
    && service.order("110","2026-11-11","2026-11-10").validation EQ "dates"
    && fixture.calls EQ 0, "Rejeita datas impossíveis e intervalos invertidos.");

result = service.order("110","2026-11-10","2026-11-10");
checkCommercialReport(result.status EQ "ready" && fixture.method EQ "GET"
    && compare(fixture.path,"/analytics/orders/110?from=2026-11-10&to=2026-11-11") EQ 0,
    "GET por pedido com a data final inclusiva.");
checkCommercialReport(result.data.product EQ "sponsored_competition"
    && result.data.summary.reach EQ "<5" && result.data.summary.unique_runners EQ "<5"
    && result.data.summary.area_clicks EQ 0 && result.data.summary.km EQ 13.4
    && result.data.summary.active_participants EQ "<5" && result.data.summary.medals EQ 0,
    "Preserva supressão, zeros e indicadores de campanha.");
checkCommercialReport(result.data.summary.total_link_clicks EQ 6 && result.data.summary.link_clicks.outro EQ 2
    && !arrayLen(result.data.audience.cities) && !arrayLen(result.data.audience.platforms)
    && !findNoCase("example.invalid", serializeJSON(result)),
    "Resposta contém somente dados agregados autorizados.");

fixture.response.sponsor_key = "circuito-brasil-gigante";
fixture.response.sponsor_name = "Circuito Brasil Gigante";
fixture.response.summary.reach = 8;
fixture.response.orders = [
    {order_id=115,product="sponsor_zone",status="pending_payment",
        period={from="2026-11-12T03:00:00Z",to="2026-11-11T03:00:00Z"}}
];
result = service.sponsor("Circuitó Brasil Gigante","2026-11-10","");
checkCommercialReport(result.status EQ "ready"
    && compare(fixture.path,"/analytics/sponsors/circuito-brasil-gigante?from=2026-11-10") EQ 0
    && result.data.sponsor_name EQ "Circuito Brasil Gigante" && result.data.audience.cities[1].pct EQ 100,
    "Nome com acento é normalizado e a audiência liberada é preservada.");
checkCommercialReport(result.data.orders[1].order_id EQ 115
    && result.data.orders[1].period.from EQ result.data.orders[1].period.to,
    "Pedido futuro aparece sem intervalo efetivo.");

fixture.response.order_id = 111;
checkCommercialReport(service.order("110").status EQ "unavailable", "Rejeita a resposta de outro pedido.");
fixture.response.sponsor_key = "outro-patrocinador";
checkCommercialReport(service.sponsor("Circuitó Brasil Gigante").status EQ "unavailable",
    "Rejeita a resposta de outro patrocinador.");
fixture.fail = true;
checkCommercialReport(service.order("110").status EQ "unavailable", "Preserva o estado de falha da consulta.");
writeOutput(serializeJSON(checks));
</cfscript>
