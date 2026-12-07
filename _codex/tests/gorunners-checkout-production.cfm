<!--- Run only in an isolated webroot with a synthetic config/pagarme.local.cfm.
      Set request.gorunnersCheckoutFixture to "valid" or the error code expected from that config. --->
<cfscript>
if (!structKeyExists(request,"gorunnersCheckoutFixture")) abort;
function requireCheckoutCheck(required boolean valid,required string message) {
    if (!valid) throw(type="GoRunners.CheckoutTest",message=message);
}
liveClient=createObject("component","ads.components.PagarMeClient").initZoneProduction();
liveConfig=liveClient.getStatus();
ref="RHGR-" & repeatString("a",32);
requireCheckoutCheck(!liveClient.isCheckoutUrlAllowed("https://payment-link-v3-sdx.pagar.me/example"),
    "Um pedido real não abre checkout de sandbox, inclusive quando a configuração está inválida.");
if (request.gorunnersCheckoutFixture=="valid") {
    requireCheckoutCheck(liveConfig.mode=="production" && liveConfig.checkoutEnabled && liveClient.getMinimumAmountCents()==500,
        "Cliente real das zonas usa o comerciante de produção e aceita a diária do piloto.");
    for (badAmount in [0,499,499.9,500.1,501,5000]) {
        result=liveClient.createPaymentLink(ref,badAmount);
        requireCheckoutCheck(!result.success && result.errorCode=="invalid_amount","Somente 500 centavos exatos podem emitir cobrança.");
    }
    adsRef="RHADS-" & repeatString("b",32);
    requireCheckoutCheck(liveClient.createPaymentLink(adsRef,500).errorCode=="invalid_order_code"
        && liveClient.listOrdersByCode(adsRef).errorCode=="invalid_order_code","Não gera nem consulta cobrança de publicidade pela interface de zonas.");
    requireCheckoutCheck(liveClient.isCheckoutUrlAllowed("https://payment-link.pagar.me/example")
        && liveClient.isCheckoutUrlAllowed("https://payment-link-v3.pagar.me/example")
        && !liveClient.isCheckoutUrlAllowed("https://example.org/example"),"Links devem apontar para o checkout do Pagar.me.");
    adsClient=createObject("component","ads.components.PagarMeClient").init();
    requireCheckoutCheck(adsClient.getMinimumAmountCents()>=5000 && adsClient.createPaymentLink(adsRef,500).errorCode=="invalid_amount",
        "A compra de R$ 5,00 é exclusiva das zonas.");
} else {
    requireCheckoutCheck(!liveConfig.checkoutEnabled && liveConfig.errorCode==request.gorunnersCheckoutFixture,
        "Configuração recusada com o motivo esperado.");
}
writeOutput("OK");
</cfscript>
