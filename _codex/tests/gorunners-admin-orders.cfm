<cfscript>
if (!(request.gorunnersOrdersTestFixture ?: false)) abort;

ordersChecks = [];
function checkOrders(required boolean passed, required string description) {
    if (!arguments.passed) throw(message=arguments.description);
    arrayAppend(ordersChecks, arguments.description);
}

sampleOrder = deserializeJSON('{
    "id":101,"product":"user_plan","source":"admin","status":"active",
    "sponsor_name":"Plano Elite","created_at":"2026-12-04T02:30:00.000Z",
    "starts_at":null,"ends_at":null,"total_brl":129.90,
    "customer":{"name":"Nome do comprador","email":"comprador@example.invalid","document":"00000000000"},
    "external_reference":"REFERENCIA_INTERNA","checkout_url":"https://example.invalid/checkout"
}');
ordersFixture = {available=false, calls=0, fail=false, data={orders=[]}};
fakeOrdersApi = {
    enabled=function() { return ordersFixture.available; },
    call=function(required string method, required string path) {
        ordersFixture.calls++;
        ordersFixture.method = method;
        ordersFixture.path = path;
        if (ordersFixture.fail) throw(message="falha simulada");
        return ordersFixture.data;
    }
};
commerceOrders = new administracao.gorunners.CommerceOrders(fakeOrdersApi);
result = commerceOrders.load();
checkOrders(result.state EQ "unavailable" && ordersFixture.calls EQ 0, "Integração desabilitada não dispara chamada.");

ordersFixture.available = true;
for (idx=1; idx LTE 26; idx++) {
    sample = duplicate(sampleOrder);
    sample.id = idx + 100;
    arrayAppend(ordersFixture.data.orders, sample);
}
ordersPage = commerceOrders.load("2", "active", "user_plan");
checkOrders(ordersFixture.method EQ "GET" &&
    compare(ordersFixture.path, "/orders?scope=all&limit=26&offset=25&status=active&product=user_plan") EQ 0,
    "Consulta global ao endpoint, com filtros e paginação.");
checkOrders(ordersPage.state EQ "ready" && arrayLen(ordersPage.rows) EQ 25 && ordersPage.hasNext,
    "A linha extra sinaliza a próxima página.");
checkOrders(ordersPage.rows[1].created EQ "03/12/2026" && !len(ordersPage.rows[1].starts)
    && !len(ordersPage.rows[1].ends) && ordersPage.rows[1].product EQ "Plano Elite", "Data em Brasília e datas opcionais de plano.");
checkOrders(structCount(ordersPage.rows[1]) EQ 8 && !structKeyExists(ordersPage.rows[1],"customer")
    && !findNoCase("example.invalid",serializeJSON(ordersPage)), "O resultado mantém apenas campos necessários à tela.");

request.goRunnersAudiencePage = true;
variables.audienceTab = "pedidos";
savecontent variable="ordersMarkup" { include "../../administracao/gorunners/orders.cfm"; }
checkOrders(findNoCase("Plano Elite",ordersMarkup) && findNoCase("129,90",ordersMarkup)
    && findNoCase("Anterior",ordersMarkup) && findNoCase("Próxima",ordersMarkup)
    && findNoCase("/admin/comercial/pedidos?order=101",ordersMarkup)
    && !findNoCase("comprador",ordersMarkup) && !findNoCase("REFERENCIA_INTERNA",ordersMarkup),
    "A tabela exibe dados comerciais e paginação sem identificadores de compradores.");

ordersFixture.data.orders = [];
ordersPage = commerceOrders.load(["2","3"], "active,refunded", "user_plan,sponsor_zone");
checkOrders(ordersPage.state EQ "ready" && ordersPage.page EQ 1 && !ordersPage.hasNext
    && compare(ordersFixture.path,"/orders?scope=all&limit=26&offset=0") EQ 0,
    "Parâmetros fora do formato são ignorados e a lista vazia é válida.");
savecontent variable="ordersMarkup" { include "../../administracao/gorunners/orders.cfm"; }
checkOrders(findNoCase("Nenhum pedido encontrado",ordersMarkup), "A aba apresenta o estado vazio.");

ordersFixture.data.orders = [{id=101}];
checkOrders(commerceOrders.load().state EQ "unavailable", "Resposta inválida não gera dados parciais.");
ordersFixture.fail = true;
ordersPage = commerceOrders.load();
savecontent variable="ordersMarkup" { include "../../administracao/gorunners/orders.cfm"; }
checkOrders(ordersPage.state EQ "unavailable" && !arrayLen(ordersPage.rows)
    && findNoCase("Tentar novamente",ordersMarkup), "Falha na API apresenta a opção de tentar novamente.");

writeOutput(serializeJSON(ordersChecks));
</cfscript>
