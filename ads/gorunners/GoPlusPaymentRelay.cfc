component output=false {
    variables.secretFile = "/etc/runnerhub-business-gorunners/go-plus-webhook.key";
    variables.origin = "https://gorunners.roadrunners.run";

    public string function paymentEvent(required string reference, required string providerOrderId) {
        if (!reFind("^GRPLUS-[0-9a-f]{32}$",arguments.reference)
            || !reFind("^or_[A-Za-z0-9]{1,90}$",arguments.providerOrderId)) return "REVIEW";
        if (!fileExists(variables.secretFile)) return "FAILED";
        try {
            var secret = trim(fileRead(variables.secretFile,"UTF-8"));
            if (!reFind("^[a-f0-9]{64}$",secret)) return "FAILED";
            var merchant = new ads.components.PagarMeClient().initZoneProduction(false);
            var payment = merchant.getGoPlusPayment(arguments.providerOrderId,arguments.reference);
            if (payment.status != "PAID") {
                cflog(file="gorunners_go_plus",type="warning",text="Confirmação do Pagar.me: #payment.status#.");
                return payment.status;
            }
            var lookup = postSigned("/api/gorunners/go-plus/order-lookup", {"order_code":arguments.reference}, secret);
            if (lookup.status != 200) return deliveryFailure("lookup",lookup.status);
            var order = lookup.data;
            if (!reFind("^[1-9][0-9]{0,15}$",order.order_id ?: "") || val(order.order_id) > 9007199254740991
                || (order.currency ?: "") != "BRL" || (order.amount_cents ?: 0) != payment.amountCents
                || !reFind("^[A-Za-z0-9_-]{1,90}$",order.payment_link_id ?: "")
                || (len(payment.linkId) && compare(payment.linkId,order.payment_link_id))) return "REVIEW";
            var delivery = createObject("java","java.util.UUID")
                .nameUUIDFromBytes(charsetDecode("runnerhub:go-plus:order.paid:" & arguments.providerOrderId,"UTF-8")).toString();
            var body = {
                "id":delivery,"event":"order.paid","created_at":payment.paidAt,
                "data":{"order":{
                    "id":val(order.order_id),"order_code":arguments.reference,"currency":"BRL",
                    "paid_amount_brl":payment.amountCents / 100,"paid_at":payment.paidAt,
                    "external_reference":arguments.providerOrderId
                }}
            };
            var result = postSigned("/api/gorunners/webhook.cfm",body,secret,{
                "X-GR-Event":"order.paid","X-GR-Delivery":delivery
            });
            if (result.status == 200 && (result.data.ok ?: false) && (result.data.confirmed ?: false)
                && (result.data.order_id ?: 0) == val(order.order_id)) return "PROCESSED";
            return deliveryFailure("order_paid",result.status);
        } catch (any notificationError) {
            cflog(file="gorunners_go_plus",type="error",text="Falha temporária no envio da confirmação do Go+.");
            return "FAILED";
        }
    }

    private string function deliveryFailure(required string stage,required numeric status) {
        cflog(file="gorunners_go_plus",type="warning",text="Etapa #arguments.stage# devolveu HTTP #arguments.status#.");
        // Retry authentication, transient errors, and an unconfirmed response or missing route.
        return arguments.status == 409 ? "REVIEW" : "FAILED";
    }

    private struct function postSigned(required string path,required struct payload,required string secret,struct headers={}) {
        var body = serializeJSON(arguments.payload);
        var signature = "sha256=" & lCase(hmac(body,arguments.secret,"HmacSHA256","UTF-8"));
        var reply = {};
        cfhttp(url=variables.origin & arguments.path,method="POST",timeout=7,redirect=false,
            throwOnError=false,charset="UTF-8",result="local.reply") {
            cfhttpparam(type="header",name="Content-Type",value="application/json; charset=utf-8");
            cfhttpparam(type="header",name="User-Agent",value="RunnerHub-Business-GoPlus/1.0");
            cfhttpparam(type="header",name="X-GR-Signature",value=signature);
            for (var name in arguments.headers) cfhttpparam(type="header",name=name,value=arguments.headers[name]);
            cfhttpparam(type="body",value=body);
        }
        var data = isJSON(reply.fileContent ?: "") ? deserializeJSON(reply.fileContent) : {};
        return {status=val(reply.statusCode ?: ""),data=isStruct(data) ? data : {}};
    }
}
