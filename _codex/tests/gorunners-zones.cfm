<!--- Run only inside the isolated ColdFusion test application with its transaction-local test table. --->
<cfscript>
function check(required boolean condition,required string label) {
    if (!condition) throw(type="Zones.Test",message=label);
    arrayAppend(passed,label);
}
function delivery(required string kind,required string stamp,required struct snapshot) {
    return {event=arguments.kind,created_at=arguments.stamp,data={order=arguments.snapshot}};
}
if (!(request.gorunnersTestFixture ?: false)) abort;
passed=[]; fake=new GoRunnersZoneFake(); svc=new ads.gorunners.ZoneSales(fake,"runner_dba");
for (invalidKey in ["","sk_live_fixture","sk_fixture","pk_test_fixture","sk_test_"]) {
    state=createObject("component","ads.components.PagarMeClient").initZoneSandbox(invalidKey).getStatus();
    check(!state.checkoutEnabled && state.errorCode=="invalid_secret","checkout do piloto exige uma chave secreta de teste");
}
sandboxClient=createObject("component","ads.components.PagarMeClient").initZoneSandbox("sk_test_fixture");
state=sandboxClient.getStatus();
check(state.checkoutEnabled && state.mode=="test"
    && sandboxClient.isCheckoutUrlAllowed("https://payment-link-v3-sdx.pagar.me/fixture")
    && !sandboxClient.isCheckoutUrlAllowed("https://payment-link.pagar.me/fixture"),
    "checkout de zonas aceita somente a chave e o endereço de teste");
legacy={zone_start="2027-02-10",zone_end="2027-03-12",zone_area="[[-46.66,-23.58],[-46.65,-23.58],[-46.65,-23.59]]"};
ids=["89a91b5506bffff","89a91b5507bffff","89a91b552a7ffff"];
fields={zone_start=legacy.zone_start,zone_end=legacy.zone_end,zone_hex_ids=serializeJSON(ids)};
buyer={zone_brand="Marca piloto",zone_customer="Cliente de teste",zone_email="teste@example.org"};
transaction {
    try {
        tooMany=[]; arraySet(tooMany,1,2501,ids[1]);
        for (badSelection in ["","not JSON","{}","[]",'[true]',serializeJSON([ids[1],ids[1]]),
                '["not-an-h3-cell"]','["88a91b5507fffff"]','["89a91b5506bfffe"]',serializeJSON(tooMany)]) {
            bad=duplicate(fields); bad.zone_hex_ids=badSelection;
            try {svc.quote(21,132,bad);throw(message="expected invalid hex selection");} catch (Zones.Input expected) {}
        }
        mixed=duplicate(legacy); mixed.zone_hex_ids=fields.zone_hex_ids;
        try {svc.quote(21,132,mixed);throw(message="expected ambiguous selection");} catch (Zones.Input expected) {}
        check(!arrayLen(fake.quotes),"seleções inválidas ou ambíguas rejeitadas antes da cotação remota");
        submitted=duplicate(fields); submitted.total_brl=0.01; submitted.held=true; submitted.account_id=22;
        draft=svc.quoteDraft(submitted);
        check(structCount(draft)==3 && serializeJSON(draft.hex_ids)==serializeJSON(ids) &&
            draft.starts_on==fields.zone_start && draft.ends_on==fields.zone_end,"rascunho recupera apenas as células e datas da seleção");
        submitted.zone_hex_ids=serializeJSON([ids[1],"bad"]); submitted.zone_end="2027-02-30";
        draft=svc.quoteDraft(submitted);
        check(!arrayLen(draft.hex_ids) && draft.ends_on=="" && draft.starts_on==fields.zone_start &&
            !arrayLen(svc.quoteDraft(mixed).hex_ids),"rascunho rejeita conjunto parcial, seleção ambígua e data impossível");
        box="-48.51,-27.70,-48.45,-27.65";
        audienceBox="-48.531,-27.669,-48.527,-27.665";
        check(svc.audience(ids[1],audienceBox).unique_runners=="<5" && svc.audience(ids[2],audienceBox).unique_runners==12
            && svc.audience(ids[3],audienceBox).unique_runners==0,"corredores distintos da janela de 90 dias, inclusive faixa privada e ausência de visitas");
        fake.failure="no_reports";
        check(svc.audience(ids[1],audienceBox).available,"a ficha consulta o resumo com catalog:read, sem reports:read");
        fake.failure="no_catalog";
        check(!svc.audience(ids[1],audienceBox).available,"sem escopo de catálogo os dados de movimento ficam indisponíveis");
        fake.failure="";
        inv=svc.inventory(box,fields.zone_start,fields.zone_end);
        check(inv.occupancy_detail && arrayLen(inv.hexes)==3 && inv.default_hex.daily_brl==2.50 && inv.hexes[1].sponsored_by=="Marca teste"
              && inv.hexes[1].passes_total==970 && inv.hexes[1].traffic==0 && inv.hexes[1].daily_brl==2.50
              && inv.hexes[3].passes_total==0 && !fake.catalogCalls &&
              fake.inventoryCalls[1].starts_on==fields.zone_start && fake.inventoryCalls[1].ends_on==fields.zone_end,
              "inventário completo inclui células vazias e separa passagens históricas da precificação");
        check(inv.hexes[1].zone_occupied && inv.hexes[1].held && !len(inv.hexes[1].naming_right_until)
              && !inv.hexes[2].held && inv.hexes[2].naming_right_held && inv.hexes[2].naming_right_until=="2027-03-01"
              && !inv.hexes[3].zone_occupied && !inv.hexes[3].held && !inv.hexes[3].naming_right_held,
              "zona e reserva de zona vigentes bloqueiam e naming rights respeitam fim exclusivo sem bloquear");
        for (badBox in ["-48,-28,-49,-27.5","-75,-60,-25,-20","abc","-48.51,-27.70,-48.51,-27.65"]) {
            try {svc.inventory(badBox,fields.zone_start,fields.zone_end);throw(message="expected invalid bounds");} catch (Zones.Input expected) {}
        }
        try {svc.inventory(box,fields.zone_end,fields.zone_start);throw(message="expected invalid dates");} catch (Zones.Input expected) {}
        check(arrayLen(fake.inventoryCalls)==1,"limites e datas inválidos rejeitados antes da consulta de inventário");
        otherWindow=svc.inventory(box,"2027-04-01","2027-04-11");
        check(otherWindow.hexes[2].passes_total==inv.hexes[2].passes_total && !len(otherWindow.hexes[2].naming_right_until)
              && !otherWindow.hexes[2].naming_right_held && otherWindow.hexes[1].held && otherWindow.hexes[1].zone_occupied,
              "alterar período filtra ocupação nominativa e mantém passagens acumuladas");
        for (broken in ["incomplete","no_occupancy","missing_history","invalid_count","wrong_window","bad_hold","bad_period","unknown_cell"]) {
            fake.failure=broken;
            try {svc.inventory(box,fields.zone_start,fields.zone_end);throw(message="expected invalid inventory " & broken);}
            catch (Zones.Unavailable expected) {}
        }
        check(!fake.catalogCalls,"inventário moderno incompleto rejeitado sem recorrer ao legado");
        fake.failure="legacy"; legacyInv=svc.inventory(box,fields.zone_start,fields.zone_end);
        check(!legacyInv.occupancy_detail && fake.catalogCalls==1 && legacyInv.hexes[1].zone_occupied
            && legacyInv.hexes[2].held && !legacyInv.hexes[2].naming_right_held && legacyInv.hexes[2].naming_right_until=="2027-03-01"
            && legacyInv.hexes[2].passes_total==5 && legacyInv.default_hex.traffic==0,
            "inventário legado confirma métrica e versão do catálogo e sinaliza reserva sem tipo");
        for (incompatible in ["legacy_recent","legacy_wrong_version"]) {
            fake.failure=incompatible;
            try {svc.inventory(box,fields.zone_start,fields.zone_end);throw(message="expected unverified history");}
            catch (Zones.InventoryHistory expected) {}
        }
        check(true,"métrica de 90 dias e divergência de versão impedem inferência de histórico legado");
        fake.failure="";fake.summaryCalls=[];
        originalCalls=arrayLen(fake.inventoryCalls);
        for (bad in [["x",""],["7d","2025"],["year",""],["year","2025.0"],["year","9999"],["","2025"]]) {
            try {svc.inventory(box,fields.zone_start,fields.zone_end,bad[1],bad[2]);throw(message="expected invalid activity");}
            catch (Zones.Input expected) {}
        }
        check(arrayLen(fake.inventoryCalls)==originalCalls && !arrayLen(fake.summaryCalls),"valida o intervalo do movimento antes das chamadas ao jogo");
        inv=svc.inventory(box,fields.zone_start,fields.zone_end,"all");
        check(inv.activity.available && inv.activity.period=="all" && inv.hexes[1].period_passes==970 &&
            inv.hexes[1].unique_runners=="<5" && inv.hexes[2].unique_runners==23 &&
            inv.hexes[1].zone_occupied && inv.hexes[2].daily_brl==2.5,"acumulado e únicos associam pelo H3 e preservam preço e ocupação");
        for (days in [7,30,90,180,365]) {
            inv=svc.inventory(box,fields.zone_start,fields.zone_end,days & "d");
            check(inv.activity.available && inv.hexes[3].passes_total==0 && inv.hexes[3].period_passes==days &&
                inv.hexes[1].unique_runners=="<5" && inv.hexes[2].unique_runners==12,
                "janela de " & days & " dias usa registros individuais e mascara de 1 a 4 corredores");
        }
        inv=svc.inventory(box,fields.zone_start,fields.zone_end,"year","2025");
        check(inv.activity.available && inv.activity.year==2025 && inv.hexes[1].period_passes==8 &&
            inv.hexes[2].period_passes==0 && inv.hexes[2].unique_runners==0,
            "ano civil devolvido pelo jogo, inclusive ausência confirmada no ano");
        for (broken in ["summary_bad_count","summary_missing","summary_other_id","summary_down"]) {
            fake.failure=broken;inv=svc.inventory(box,fields.zone_start,fields.zone_end,"30d");
            check(!inv.activity.available && !structKeyExists(inv.hexes[1],"period_passes") &&
                inv.hexes[1].passes_total==970 && inv.hexes[1].zone_occupied,"falha "&broken&" conserva inventário e não inventa contagens");
        }
        for (a=0;a<7;a++) for (b=0;b<7;b++) for(c=0;c<3;c++)
            arrayAppend(fake.extraHexes,"89a900" & right("00000" & formatBaseN((a*64+b*8+c)*4+3,16),5) & "ffff");
        fake.failure="summary_second_batch";fake.summaryCalls=[];
        inv=svc.inventory(box,fields.zone_start,fields.zone_end,"7d");
        check(!inv.activity.available && !structKeyExists(inv.hexes[1],"unique_runners") &&
            arrayLen(fake.summaryCalls)==2 && arrayLen(fake.summaryCalls[1])==100 && arrayLen(fake.summaryCalls[2])==50,
            "lotes limitados a 100 e falha no segundo lote preserva inventário sem contagem parcial");
        fake.failure="";fake.summaryCalls=[];
        inv=svc.inventory(box,fields.zone_start,fields.zone_end,"365d");
        check(inv.activity.available && arrayLen(fake.summaryCalls)==2 && inv.hexes[150].period_passes==365,
            "todos os hexágonos de ambos os lotes recebem métricas");
        fake.extraHexes=[];fake.summaryCalls=[];
        lock scope="application" type="exclusive" timeout=2 {structDelete(application,"goRunnersActivitySummary");}
        inv=svc.inventory(box,fields.zone_start,fields.zone_end,"30d","","map-A");
        arrayAppend(fake.extraHexes,"89a90000003ffff");
        moved=svc.inventory(box,fields.zone_start,fields.zone_end,"year","2025","map-A");
        check(inv.activity.available && moved.activity.available && arrayLen(fake.summaryCalls)==2 &&
            arrayLen(fake.summaryCalls[2])==1 && fake.summaryCalls[2][1]==fake.extraHexes[1],
            "movimento do mapa e troca de janela reaproveitam H3 e consultam só a célula nova");
        originalCalls=arrayLen(fake.summaryCalls);fake.extraHexes=[];
        for (a=0;a<7;a++) for(b=0;b<7;b++) for(c=0;c<7;c++) for(d=0;d<2;d++)
            arrayAppend(fake.extraHexes,"89a900"&right("00000"&formatBaseN((a*512+b*64+c*8+d)*4+3,16),5)&"ffff");
        broad=svc.inventory(box,fields.zone_start,fields.zone_end,"7d","","map-A");
        check(!broad.activity.available && broad.activity.reason=="zoom" && broad.hexes[1].zone_occupied &&
            originalCalls==arrayLen(fake.summaryCalls),"mais de 600 células novas pede aproximação antes de enviar lotes");
        fake.extraHexes=[];
        for (i=1;i<=24;i++) inv=svc.inventory(box,fields.zone_start,fields.zone_end,"30d","","map-other-" & i);
        check(!inv.activity.available && inv.activity.reason=="busy" && arrayLen(fake.summaryCalls)==24 &&
            !structKeyExists(inv.hexes[1],"period_passes"),"limite compartilhado entre contas reserva a capacidade da chave para as operações comerciais");
        cached=svc.inventory(box,fields.zone_start,fields.zone_end,"365d","","map-A");
        check(cached.activity.available && cached.hexes[2].period_passes==365 && arrayLen(fake.summaryCalls)==24,
            "janela em cache permanece consultável mesmo quando o orçamento dos resumos termina");
        fake.failure="conflict";
        try {svc.quote(21,132,legacy);throw(message="expected conflict");} catch (Zones.Input expected) {}
        check(structKeyExists(fake.quotes[1],"geojson") && svc.recent(21).recordCount==0,"polígono legado preservado, conflito sem cotação local");
        fake.failure="wrong_count";
        try {svc.quote(21,132,fields);throw(message="expected wrong cell count");} catch (Zones.Input expected) {}
        check(svc.recent(21).recordCount==0,"contagem remota divergente impede a venda");
        fake.failure="";
        ref=svc.quote(21,132,fields); row=svc.sale(21,ref);
        sent=fake.quotes[arrayLen(fake.quotes)];
        check(serializeJSON(sent.hex_ids)==serializeJSON(ids) && !structKeyExists(sent,"geojson") &&
            row.hex_count==arrayLen(ids),"a cotação usa exatamente os H3 selecionados e registra sua quantidade");
        check(row.amount_cents==10991 && svc.recent(22).recordCount==0,"total em centavos e lista por conta");
        try {svc.sale(22,ref);throw(message="expected missing");} catch (Zones.Missing expected) {}
        check(true,"acesso direto bloqueado para outra conta");
        fake.failure="expired";
        try {svc.reserve(row);throw(message="expected expiry");} catch (Zones.Input expected) {}
        check(!len(svc.sale(21,ref).game_status ?: ""),"reserva vencida não fecha venda");
        fake.failure=""; svc.reserve(row);row=svc.sale(21,ref);
        svc.order(row,buyer);row=svc.sale(21,ref);svc.order(row,buyer);
        check(row.order_id==501 && svc.recent(21).recordCount==1,"reserva e pedido único");
        check(arrayLen(fake.sponsorRequests)==1 && !structKeyExists(fake.sponsorRequests[1],"color")
            && !structKeyExists(fake.sponsorRequests[1],"zone_name") && !structKeyExists(fake.sponsorRequests[1],"links"),
            "formulários anteriores continuam usando os padrões do GoRunners");
        svc.checkout(row);svc.checkout(row);
        check(fake.links==1 && fake.linkModes[1]=="test" && svc.sale(21,ref).checkout_state=="ready","checkout de teste único mesmo com repetição");
        p={id="or_fixture",code=ref,status="paid",chargeStatus="paid",currency="BRL",amountCents=10991,
           chargePaidCents=1,chargeCount=1,paidAt="2027-02-01T15:10:00Z"};
        fake.paymentOrders=[p];check(svc.paymentEvent(ref,"test")=="REVIEW","divergência é encaminhada à conferência");
        check(fake.marks==0 && svc.sale(21,ref).checkout_state=="review","divergência bloqueia confirmação");
        p.chargePaidCents=10991;fake.paymentOrders=[p];fake.failure="unavailable";
        check(svc.paymentEvent(ref,"test")=="FAILED","temporariamente indisponível para confirmar recebimento");
        check(len(svc.sale(21,ref).received_at) && svc.sale(21,ref).game_status=="pending_payment","recebimento preservado após falha no jogo");
        fake.failure="";svc.paymentEvent(ref,"test");svc.paymentEvent(ref,"test");
        check(fake.marks==1 && svc.sale(21,ref).game_status=="active","retentativa confirma uma única vez");
        ev=delivery("order.activated","2027-02-10T04:00:00Z",fake.snapshot("active"));
        svc.gameEvent(ev);svc.gameEvent(ev);
        svc.gameEvent(delivery("order.created","2027-02-01T15:00:00Z",fake.snapshot("pending_payment")));
        check(len(svc.sale(21,ref).activated_at) && svc.sale(21,ref).game_status=="active","entregas repetidas e fora de ordem");
        check(svc.report(row).unique_runners=="<5","relatório agregado");
        svc.gameEvent(delivery("order.expired","2027-03-12T03:00:00Z",fake.snapshot("expired")));
        check(svc.sale(21,ref).game_status=="expired","fim da veiculação");

        fake.quoteId=createObject("java","java.util.UUID").randomUUID().toString();
        firstRef=svc.quote(21,132,fields);
        staleQuote=svc.sale(21,firstRef);
        try {svc.closeSale(22,firstRef,"discard");throw(message="expected wrong account");} catch (Zones.Missing expected) {}
        check(svc.closeAction(staleQuote)=="discard","cotação sem reserva permite descarte só na própria conta");
        svc.closeSale(21,firstRef,"discard");svc.closeSale(21,firstRef,"discard");
        try {svc.reserve(staleQuote);throw(message="expected closed quote");} catch (Zones.Input expected) {}
        check(svc.sale(21,firstRef).game_status=="closed" && svc.recent(21).recordCount==1 && fake.holdReleases==0,
            "descarte local idempotente mantém histórico e impede reserva pelo formulário antigo");

        fake.quoteId=createObject("java","java.util.UUID").randomUUID().toString(); heldRef=svc.quote(21,132,fields); svc.reserve(svc.sale(21,heldRef));
        staleHold=svc.sale(21,heldRef);
        try {svc.closeSale(21,heldRef,"discard");throw(message="expected state guard");} catch (Zones.Input expected) {}
        check(svc.closeAction(staleHold)=="release","reserva requer liberação confirmada pelo jogo");
        fake.failure="wrong_hold";
        try {svc.closeSale(21,heldRef,"release");throw(message="expected wrong response");} catch (Zones.Input expected) {}
        check(svc.sale(21,heldRef).game_status=="releasing","resposta de outra reserva não libera a área");
        try {svc.order(staleHold,buyer);throw(message="expected stale hold");} catch (Zones.Input expected) {}
        fake.failure="";
        svc.closeSale(21,heldRef,"release");svc.closeSale(21,heldRef,"release");
        check(svc.sale(21,heldRef).game_status=="closed" && svc.recent(21).recordCount==1 && fake.holdReleases==2,
            "liberação repetida aceita hold já ausente e impede pedido de uma aba antiga");

        fake.orderId=502;fake.quoteId=createObject("java","java.util.UUID").randomUUID().toString(); cancelRef=svc.quote(21,132,fields);svc.reserve(svc.sale(21,cancelRef));
        svc.order(svc.sale(21,cancelRef),buyer);staleOrder=svc.sale(21,cancelRef);
        check(svc.closeAction(staleOrder)=="cancel" && svc.closeAction(svc.sale(21,ref))=="","só o pedido pendente sem cobrança pode ser cancelado");
        for (stage in ["creating","ready","review"]) {
            exposed=duplicate(staleOrder);exposed.checkout_state=stage;
            check(svc.closeAction(exposed)=="","checkout " & stage & " impede cancelamento");
        }
        fake.failure="unavailable";
        try {svc.closeSale(21,cancelRef,"cancel");throw(message="expected ambiguous cancel");} catch (Zones.Unavailable expected) {}
        svc.checkout(staleOrder);
        check(svc.sale(21,cancelRef).game_status=="cancelling" && fake.links==1,"falha de cancelamento bloqueia emissão de checkout em outra aba");
        fake.failure="";svc.closeSale(21,cancelRef,"cancel");svc.closeSale(21,cancelRef,"cancel");
        check(svc.sale(21,cancelRef).game_status=="cancelled" && fake.cancels==1 && svc.recent(21).recordCount==2,
            "pedido cancelado com confirmação do jogo permanece no histórico, idempotente");
        fake.orderId=503;fake.quoteId=createObject("java","java.util.UUID").randomUUID().toString();
        advancedRef=svc.quote(21,132,fields);svc.reserve(svc.sale(21,advancedRef));svc.order(svc.sale(21,advancedRef),buyer);
        fake.remoteStatus="active";
        try {svc.closeSale(21,advancedRef,"cancel");throw(message="expected updated game state");} catch (Zones.Input expected) {}
        check(svc.sale(21,advancedRef).game_status=="active" && fake.cancels==1,
            "pedido ativado no jogo atualiza o Business sem enviar cancelamento");
        fake.orderId=504; fake.quoteBRL=5; fake.quoteId=createObject("java","java.util.UUID").randomUUID().toString();
        pilotRef=svc.quote(21,132,fields); svc.reserve(svc.sale(21,pilotRef));
        svc.order(svc.sale(21,pilotRef),buyer); pilotSale=svc.sale(21,pilotRef);
        try {svc.checkout(pilotSale,true);throw(message="expected test-only order");} catch (Zones.Input expected) {}
        fake.authorizedLiveRef=pilotRef; fake.sandboxReady=false;
        listedOrders=svc.recent(21); listedLive=0;
        for (orderIndex=1;orderIndex<=listedOrders.recordCount;orderIndex++) {
            listedOrder=queryGetRow(listedOrders,orderIndex);
            check(listedOrder.account_id==21 && fake.isLivePayment(listedOrder)==(compare(listedOrder.reference,pilotRef)==0),
                "modalidade na lista confere com a referência e a conta do pedido");
            if (fake.isLivePayment(listedOrder)) listedLive++;
        }
        check(listedLive==1,"uma cobrança real entre os pedidos da lista");
        try {svc.checkout(pilotSale);throw(message="expected outdated test form");} catch (Zones.Input expected) {}
        fake.liveReady=false;
        try {svc.checkout(pilotSale,true);throw(message="expected unconfigured merchant");} catch (Zones.CheckoutUnavailable expected) {}
        check(svc.paymentEvent(pilotRef,"production")=="IGNORED","pedido sem link não aciona conciliação");
        svc.paymentEvent("not-a-zone","production"); svc.paymentEvent("RHGR-" & repeatString("0",32),"production");
        check(fake.links==1 && svc.sale(21,pilotRef).checkout_state=="new","modalidade divergente ou indisponível não inicia a cobrança");
        fake.liveReady=true;
        svc.checkout(pilotSale,true); svc.checkout(pilotSale,true);
        check(fake.links==2 && fake.linkModes[2]=="live" && svc.sale(21,pilotRef).checkout_state=="ready",
            "uma cobrança do pedido autorizado, mesmo com o checkout de teste desabilitado");
        p.id="or_fixture_live"; p.code=pilotRef; p.amountCents=500; p.chargePaidCents=500;
        fake.paymentOrders=[p]; svc.paymentEvent(pilotRef,"production");
        check(fake.lookupModes[arrayLen(fake.lookupModes)]=="live" && fake.marks==2 && svc.sale(21,pilotRef).game_status=="active",
            "evento consulta o merchant do pedido salvo e confirma os 500 centavos");

        fixedRef="RHGR-" & lcase(replace(createUUID(),"-","","all"));
        plan={reference:fixedRef,accountId:21,amountCents:500,sponsor:"Marca piloto",logo:"https://example.invalid/brand.png",
            hex:ids[1],start:dateFormat(dateAdd("d",1,now()),"yyyy-mm-dd"),end:dateFormat(dateAdd("d",2,now()),"yyyy-mm-dd")};
        fake.quoteId=createObject("java","java.util.UUID").randomUUID().toString();fake.orderId=505;fake.authorizedLiveRef=fixedRef;
        fake.quoteExpires=createObject("java","java.time.Instant").now().plusSeconds(1800).toString();fake.holdExpires=fake.quoteExpires;
        holdsBefore=fake.holds;linksBefore=fake.links;fake.quoteBRL=5.004;
        try {svc.checkoutPrepared(plan,132,"Cliente","cliente@example.org");throw(message="expected wrong quote");} catch (Zones.Input expected) {}
        check(structIsEmpty(svc.preparedSale(plan)) && fake.links==linksBefore && fake.holds==holdsBefore,"preço acima de R$ 5 bloqueia antes da gravação e da reserva");
        fake.quoteBRL=5;svc.checkoutPrepared(plan,132,"Cliente","cliente@example.org");
        quoteCalls=arrayLen(fake.quotes);svc.checkoutPrepared(plan,132,"Cliente","cliente@example.org");
        check(fake.links==linksBefore+1 && fake.holds==holdsBefore+1 && quoteCalls==arrayLen(fake.quotes)
            && svc.preparedSale(plan).checkout_state=="ready","dupla confirmação do pedido preparado cria uma única reserva e um único link");
        plan.reference="RHGR-" & lcase(replace(createUUID(),"-","","all"));fake.authorizedLiveRef=plan.reference;
        fake.quoteId=createObject("java","java.util.UUID").randomUUID().toString();fake.orderId=506;fake.failure="checkout_uncertain";
        try {svc.checkoutPrepared(plan,132,"Cliente","cliente@example.org");throw(message="expected uncertain issuance");} catch (Zones.Unavailable expected) {}
        fake.failure="";linksBefore=fake.links;
        try {svc.checkoutPrepared(plan,132,"Cliente","cliente@example.org");throw(message="expected review required");} catch (Zones.Input expected) {}
        check(fake.links==linksBefore && svc.preparedSale(plan).checkout_state=="review","falha ambígua preserva conferência sem reemitir o link");

        // The second company tests a normal date/price quotation, distinct from the prepared pilot.
        fake.liveAccounts=[22]; fake.quoteId=createObject("java","java.util.UUID").randomUUID().toString(); fake.orderId=507; fake.quoteBRL=59.87;
        normalFields={zone_hex_ids:serializeJSON(ids),zone_start:plan.start,zone_end:plan.end,amount_cents:500};
        fake.allowNewLiveQuotes=false;
        try {svc.quote(22,133,normalFields);throw(message="expected admission pause");} catch (Zones.CheckoutUnavailable expected) {}
        fake.allowNewLiveQuotes=true;
        liveRef=svc.quote(22,133,normalFields);
        liveRow=svc.sale(22,liveRef);
        check(liveRow.payment_mode=="live" && liveRow.amount_cents==5987,"cotação comum usa o preço remoto e persiste produção");
        check(svc.sale(21,ref).payment_mode=="sandbox","liberação não promove pedidos antigos");
        fake.liveAccounts=[]; fake.allowNewLiveQuotes=false;
        svc.reserve(liveRow);
        liveRow=svc.sale(22,liveRef);
        brandCount=arrayLen(fake.sponsorRequests);
        for(invalidBrand in [{zone_color:"##fab120"},{zone_color:"##222222"},{zone_color:"azul"},
            {zone_name:repeatString("x",121)},{zone_logo:"http://example.invalid/logo.png"},{zone_youtube:"javascript:alert(1)"},
            {zone_website:"https://user@example.invalid"}]) {
            invalidBuyer=duplicate(buyer);structAppend(invalidBuyer,invalidBrand,true);
            try {svc.order(liveRow,invalidBuyer);throw(message="expected invalid brand");} catch (Zones.Input expected) {}
        }
        check(svc.sale(22,liveRef).game_status=="held" && arrayLen(fake.sponsorRequests)==brandCount,
            "cor reservada ou inválida, nome longo e link impróprio são recusados antes de criar o pedido");
        brandedBuyer=duplicate(buyer);
        structAppend(brandedBuyer,{zone_name:"Zona de teste",zone_color:"##2d7782",zone_logo:"https://example.invalid/logo.png",
            zone_website:"https://example.invalid/",zone_instagram:"https://instagram.com/exemplo",zone_facebook:"https://facebook.com/exemplo",
            zone_twitter:"https://x.com/exemplo",zone_tiktok:"https://tiktok.com/@exemplo",zone_youtube:"https://youtube.com/@exemplo"},true);
        svc.order(liveRow,brandedBuyer);
        sentBrand=fake.sponsorRequests[arrayLen(fake.sponsorRequests)];
        check(sentBrand.zone_name==brandedBuyer.zone_name && sentBrand.color=="##2D7782" && sentBrand.logo_url==brandedBuyer.zone_logo
            && structCount(sentBrand.links)==6 && sentBrand.links.twitter==brandedBuyer.zone_twitter,
            "o pedido transmite nome, logo, cor normalizada e os seis links do patrocinador");
        liveRow=svc.sale(22,liveRef);
        try {svc.checkout(liveRow);throw(message="expected stale checkout mode");} catch (Zones.Input expected) {}
        svc.checkout(liveRow,true);svc.checkout(liveRow,true);
        check(fake.links==linksBefore+1 && fake.linkModes[arrayLen(fake.linkModes)]=="live", "emissão real única pelo valor salvo após desabilitar novas cotações");
        p.id="or_normal_live";p.code=liveRef;p.amountCents=5987;p.chargePaidCents=5987;
        p.paidAt=createObject("java","java.time.Instant").now().toString();fake.paymentOrders=[p];
        previousMarks=fake.marks;previousLookups=arrayLen(fake.lookupModes);
        check(svc.paymentEvent(liveRef,"test")=="IGNORED" && arrayLen(fake.lookupModes)==previousLookups,"evento de ambiente divergente não aciona merchant");
        check(svc.paymentEvent(liveRef,"production")=="PROCESSED" && fake.marks==previousMarks+1,"produção confirma o pedido da empresa após fechar o grupo de novas vendas");

        // A late canonical payment is recorded, but the expired campaign must not start.
        fake.liveAccounts=[22];fake.allowNewLiveQuotes=true;
        fake.quoteId=createObject("java","java.util.UUID").randomUUID().toString();fake.orderId=508;
        lateRef=svc.quote(22,133,normalFields);svc.reserve(svc.sale(22,lateRef));svc.order(svc.sale(22,lateRef),buyer);
        svc.checkout(svc.sale(22,lateRef),true);
        p.id="or_late_live";p.code=lateRef;p.paidAt=plan.end & "T03:00:01Z";
        fake.paymentOrders=[p];previousMarks=fake.marks;
        check(svc.paymentEvent(lateRef,"production")=="REVIEW" && fake.marks==previousMarks
            && len(svc.sale(22,lateRef).received_at),"pagamento após o fim é contabilizado sem ativar a zona");
    } finally {transaction action="rollback";}
}
writeOutput(serializeJSON(passed));
</cfscript>
