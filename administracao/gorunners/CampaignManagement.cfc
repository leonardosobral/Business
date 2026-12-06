component output=false {
    public any function init(required any api) {
        variables.api=arguments.api;
        variables.localDate=createObject("java","java.time.LocalDate");
        variables.timeZone=createObject("java","java.time.ZoneId").of("America/Sao_Paulo");
        return this;
    }

    private void function requireInput(required boolean valid,required string message) {
        if (!arguments.valid) throw(type="Campaign.Input",message=arguments.message);
    }

    private string function inputText(required struct data,required string key,required string label,required numeric maximum,numeric minimum=0) {
        var raw=arguments.data[arguments.key] ?: "";
        requireInput(isSimpleValue(raw),"Confira " & arguments.label & ".");
        var value=trim(raw);
        requireInput(len(value)>=arguments.minimum && len(value)<=arguments.maximum,"Confira " & arguments.label & ".");
        return value;
    }

    private string function choice(required struct data,required string key,required string label,required string allowed) {
        var value=inputText(arguments.data,arguments.key,arguments.label,40,1);
        requireInput(listFind(arguments.allowed,value)>0,"Confira " & arguments.label & ".");
        return value;
    }

    private any function campaignDate(required string value) {
        requireInput(reFind("^[0-9]{4}-[0-9]{2}-[0-9]{2}$",arguments.value)>0,"Informe as duas datas da campanha.");
        try {
            return variables.localDate.parse(javaCast("string",arguments.value));
        } catch (any invalidDate) {
            throw(type="Campaign.Input",message="Confira as datas da campanha.");
        }
    }

    private string function logoURL(required string address) {
        try {
            var uri=createObject("java","java.net.URI").init(javaCast("string",arguments.address));
            requireInput(!isNull(uri.getScheme()) && compareNoCase(uri.getScheme(),"https")==0
                && !isNull(uri.getHost()) && isNull(uri.getUserInfo()),"Informe o endereço HTTPS do logo.");
            return uri.toASCIIString();
        } catch (any invalidURL) {
            throw(type="Campaign.Input",message="Informe o endereço HTTPS do logo.");
        }
    }

    private array function areas(required string value) {
        var hexes=[];
        var seen={};
        for (var cell in listToArray(arguments.value,",; " & chr(9) & chr(10) & chr(13))) {
            var hex=lCase(cell);
            requireInput(reFind("^89[0-9a-f]{13}$",hex)>0,"Informe IDs H3 de resolução 9 nas áreas-alvo.");
            if (!structKeyExists(seen,hex)) {
                seen[hex]=true;
                arrayAppend(hexes,hex);
            }
        }
        requireInput(arrayLen(hexes)<=2500,"Informe até 2.500 áreas-alvo.");
        return hexes;
    }

    private struct function quoteSummary(required struct quote,required struct input,required numeric hexCount) {
        requireInput(compare(arguments.quote.product ?: "",arguments.input.product)==0
            && compare(arguments.quote.starts_on ?: "",arguments.input.starts_on)==0
            && compare(arguments.quote.ends_on ?: "",arguments.input.ends_on)==0
            && isNumeric(arguments.quote.days ?: "") && arguments.quote.days>=1 && fix(arguments.quote.days)==arguments.quote.days
            && isNumeric(arguments.quote.pricing_version ?: "") && arguments.quote.pricing_version>=1
            && fix(arguments.quote.pricing_version)==arguments.quote.pricing_version
            && structKeyExists(arguments.quote,"hex_count") && isNumeric(arguments.quote.hex_count) && arguments.quote.hex_count==arguments.hexCount
            && isNumeric(arguments.quote.total_brl ?: "") && arguments.quote.total_brl>=0.01
            && arguments.quote.total_brl<=999999999.99
            && structKeyExists(arguments.quote,"conflicts") && isArray(arguments.quote.conflicts) && arrayLen(arguments.quote.conflicts)==0,
            "O GoRunners não confirmou o valor e o período da cotação.");
        return {amount=arguments.quote.total_brl,days=arguments.quote.days,pricingVersion=arguments.quote.pricing_version,hexCount=arguments.quote.hex_count};
    }

    public struct function prepare(required struct formData) {
        requireInput(variables.api.pricingScope("read"),"A chave do GoRunners precisa permitir a consulta de preços.");
        var product=choice(arguments.formData,"produto","o produto","sponsored_competition,sponsored_challenge");
        var title=inputText(arguments.formData,"titulo","o título",120,3);
        var brandName=inputText(arguments.formData,"marca","o nome da marca",80,2);
        var logo=logoURL(inputText(arguments.formData,"logo","o logo",1000,1));
        var customer=inputText(arguments.formData,"cliente","o responsável comercial",200,1);
        var startsOn=inputText(arguments.formData,"inicio","a data inicial",10,10);
        var endsOn=inputText(arguments.formData,"fim","a data final",10,10);
        var start=campaignDate(startsOn);
        var finish=campaignDate(endsOn);
        requireInput(!start.isBefore(variables.localDate.now(variables.timeZone)) && finish.isAfter(start),
            "O início deve ser hoje ou depois. A data final deve ser posterior e fica fora da vigência.");

        var quoteInput={"product":product,"starts_on":startsOn,"ends_on":endsOn};
        var value=inputText(arguments.formData,"valor","o valor negociado",12);
        if (len(value)) {
            requireInput(reFind("^[0-9]{1,9}([,.][0-9]{1,2})?$",value)>0 && val(replace(value,",","."))>0,
                "Informe um valor negociado maior que zero, com até duas casas decimais.");
            quoteInput["override_brl"]=val(replace(value,",","."));
        }
        var campaign={"title":title};
        var description=inputText(arguments.formData,"descricao","a descrição",4000);
        if (len(description)) campaign["description"]=description;
        var targetHexes=[];
        if (product=="sponsored_competition") {
            campaign["rules"]=inputText(arguments.formData,"regras","o regulamento",8000,1);
            campaign["rules_json"]={"type":choice(arguments.formData,"criterio","o critério da competição",
                "total_distance_km,most_hexes_captured,most_activities,total_moving_time,most_connected_areas")};
        } else {
            campaign["type"]=choice(arguments.formData,"criterio","o tipo de desafio","hex_new,hex_total,distance_km,activities,hex_visit_list");
            campaign["period"]=choice(arguments.formData,"periodo","a recorrência do desafio","week,month");
            campaign["plaque_title"]=inputText(arguments.formData,"placa","o título da placa",60,1);
            targetHexes=areas(inputText(arguments.formData,"areas","as áreas-alvo",45000));
            quoteInput["target_hex_ids"]=targetHexes;
            if (campaign.type=="hex_visit_list") {
                requireInput(arrayLen(targetHexes)>0,"Informe as áreas-alvo para o desafio de visita a uma lista.");
                campaign["target"]=arrayLen(targetHexes);
            } else {
                var goal=inputText(arguments.formData,"meta","a meta do desafio",10,1);
                requireInput(reFind("^[1-9][0-9]{0,9}$",goal)>0 && val(goal)<=2147483647,"Informe uma meta inteira maior que zero.");
                campaign["target"]=val(goal);
            }
        }
        var orderInput={"brand":{"name":brandName,"logo_url":logo},"campaign":campaign,
            "customer":{"name":customer},"payment":{"mode":"external"}};
        var quote={};
        try {
            quote=variables.api.call("POST","/pricing/simulate",quoteInput);
        } catch (Zones.Input rejected) {
            throw(type="Campaign.Input",message="O GoRunners recusou a cotação. Confira o período e as áreas-alvo.");
        } catch (any unavailable) {
            requireInput(len(value)>0,"O GoRunners não confirmou a prévia. Informe um valor negociado se o produto estiver sem tabela de preços.");
            throw(type="Campaign.Input",message="O GoRunners não confirmou a prévia. Confira o preço e o período ou tente novamente.");
        }
        var draft=quoteSummary(quote,quoteInput,arrayLen(targetHexes));
        draft.quoteInput=quoteInput;
        draft.orderInput=orderInput;
        draft.product=product;
        draft.startsOn=startsOn;
        draft.endsOn=endsOn;
        draft.paymentMode="external";
        return draft;
    }

    public string function createQuote(required struct draft) {
        var quote=variables.api.call("POST","/quotes",arguments.draft.quoteInput);
        var confirmed=quoteSummary(quote,arguments.draft.quoteInput,arguments.draft.hexCount);
        requireInput(round(100*confirmed.amount)==round(100*arguments.draft.amount)
            && confirmed.pricingVersion==arguments.draft.pricingVersion && confirmed.days==arguments.draft.days,
            "A cotação mudou desde a revisão. Gere uma nova prévia antes de criar o pedido.");
        var quoteId=quote.quote_id ?: "";
        requireInput(reFindNoCase("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$",quoteId)>0,
            "O GoRunners não retornou uma cotação utilizável.");
        return quoteId;
    }

    public struct function createOrder(required struct draft,required string quoteId,required string reference) {
        requireInput(reFindNoCase("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$",arguments.quoteId)>0,
            "O GoRunners não retornou uma cotação utilizável.");
        requireInput(reFind("^[A-Za-z0-9_-]{16,120}$",arguments.reference)>0,"A confirmação do pedido é inválida.");
        var payload=duplicate(arguments.draft.orderInput);
        payload["quote_id"]=arguments.quoteId;
        payload.payment["external_reference"]=arguments.reference;
        try {
            // CommerceClient resolve quote_used retornando o pedido que já pertence à cotação.
            var order=variables.api.call("POST","/orders",payload);
            if (!isNumeric(order.id ?: "") || order.id<1 || fix(order.id)!=order.id
                || compare(order.product ?: "",arguments.draft.product)!=0
                || compare(order.status ?: "","pending_payment")!=0
                || compare(order.external_reference ?: "",arguments.reference)!=0
                || !isNumeric(order.total_brl ?: "") || round(order.total_brl*100)!=round(arguments.draft.amount*100)) {
                throw(type="Campaign.Unconfirmed");
            }
            return {id=order.id,product=order.product,status=order.status};
        } catch (any failure) {
            throw(type="Campaign.Unconfirmed",
                message="O GoRunners não confirmou o pedido. Confira a lista de campanhas antes de gerar outra cotação.");
        }
    }

    public struct function pendingCancellation(required any orderId,required string product) {
        var validId=campaignOrderId(arguments.orderId);
        requireInput(listFind("sponsored_competition,sponsored_challenge",arguments.product)>0,
            "Selecione uma competição ou um desafio patrocinado.");
        var path="/orders?scope=mine&status=pending_payment&limit=1&product=" & arguments.product & "&order_id=" & validId;
        var result=variables.api.call("GET",path);
        requireInput(isArray(result.orders ?: "") && arrayLen(result.orders)==1,
            "O pedido precisa estar aguardando pagamento e pertencer à chave desta integração.");
        var order=result.orders[1];
        requireInput(isStruct(order) && compare(order.id ?: "",validId)==0
            && compare(order.product ?: "",arguments.product)==0
            && compare(order.status ?: "","pending_payment")==0
            && !len(order.paid_at ?: "")
            && structKeyExists(order,"total_brl") && isNumeric(order.total_brl) && order.total_brl>=0,
            "O pedido precisa estar aguardando pagamento e pertencer à chave desta integração.");
        var campaign=order.campaign ?: {};
        var title=isStruct(campaign) ? (campaign.title ?: "") : "";
        var sponsor=order.sponsor_name ?: "";
        var eligible=order.payment_confirmation_eligible ?: false;
        return {id=validId,product=arguments.product,status="pending_payment",total=order.total_brl,
            paymentMode=order.payment_mode ?: "",
            paymentEligible=compare(serializeJSON(eligible),"true")==0,
            title=isSimpleValue(title) ? left(trim(title),120) : "",
            sponsor=isSimpleValue(sponsor) ? left(trim(sponsor),80) : ""};
    }

    public struct function pendingPayment(required any orderId,required string product) {
        var review=pendingCancellation(arguments.orderId,arguments.product);
        requireInput(compare(review.paymentMode,"external")==0 && review.paymentEligible,
            "O pedido não está disponível para registrar um pagamento externo.");
        var amount=createObject("java","java.math.BigDecimal").init(javaCast("string",review.total)).stripTrailingZeros();
        requireInput(review.total>0 && review.total<=999999999.99 && amount.scale()<=2,
            "O GoRunners não confirmou o valor a receber para este pedido.");
        review.total=val(review.total);
        return review;
    }

    public void function confirmPendingPayment(required any orderId,required string product,required numeric reviewedTotal,any reference="") {
        var referenceText=inputText({reference=arguments.reference},"reference","a referência do pagamento",120);
        var review=pendingPayment(arguments.orderId,arguments.product);
        requireInput(review.total==arguments.reviewedTotal,
            "O valor do pedido mudou. Abra o pedido novamente para conferir o valor atualizado.");
        var payload={"amount_brl":arguments.reviewedTotal};
        if (len(referenceText)) payload["payment_reference"]=referenceText;
        try {
            var order=variables.api.call("POST","/orders/" & review.id & "/mark-pending-campaign-paid",payload);
            if (compare(order.id ?: "",review.id)==0 && compare(order.product ?: "",arguments.product)==0
                && compare(order.status ?: "","active")==0 && compare(order.payment_mode ?: "","external")==0
                && len(order.paid_at ?: "") && isNumeric(order.total_brl ?: "")
                && order.total_brl==arguments.reviewedTotal) return;
        } catch (any unconfirmed) {
            // A timed out response may already have committed. Never repeat the POST here.
        }
        throw(type="Campaign.PaymentUnconfirmed",
            message="O GoRunners não confirmou o recebimento. Atualize a lista para conferir a situação do pedido.");
    }

    public void function cancelPending(required any orderId,required string product,any reason="") {
        var reasonText=inputText({reason=arguments.reason},"reason","o motivo do cancelamento",500);
        pendingCancellation(arguments.orderId,arguments.product);
        var validId=campaignOrderId(arguments.orderId);
        try {
            // The dedicated endpoint checks payment state and key ownership while locking the order.
            var order=variables.api.call("POST","/orders/" & validId & "/cancel-pending-campaign",{"reason":reasonText});
            if (compare(order.id ?: "",validId)==0 && compare(order.product ?: "",arguments.product)==0
                && compare(order.status ?: "","cancelled")==0) return;
        } catch (any unconfirmed) {
            // A timed out response may already have committed. Never repeat the POST here.
        }
        throw(type="Campaign.CancelUnconfirmed",
            message="O GoRunners não confirmou o cancelamento. Atualize a lista para conferir a situação do pedido.");
    }

    public struct function pendingEdit(required any orderId,required string product) {
        var validId=campaignOrderId(arguments.orderId);
        requireInput(listFind("sponsored_competition,sponsored_challenge",arguments.product)>0,
            "Selecione uma competição ou um desafio patrocinado.");
        var order=variables.api.call("GET","/orders/" & validId & "/pending-campaign-edit");
        return editReview(order,validId,arguments.product);
    }

    public struct function editFields(required struct formData,required struct saved) {
        var payload={
            "version":arguments.saved.version,
            "title":inputText(arguments.formData,"titulo","o título",120,3),
            "description":inputText(arguments.formData,"descricao","a descrição",4000),
            "brand_name":inputText(arguments.formData,"marca","o nome da marca",80,2)
        };
        var logo=inputText(arguments.formData,"logo","o logo",1000);
        if (len(logo) && compare(logo,trim(arguments.saved.logo_url))!=0) {
            payload["logo_url"]=logoURL(logo);
        }
        if (arguments.saved.product=="sponsored_competition") {
            var rules=inputText(arguments.formData,"regras","o regulamento",8000);
            if (compare(rules,trim(arguments.saved.rules))!=0) {
                requireInput(len(rules)>0 || arguments.saved.rules_document_present,"Informe o regulamento da competição.");
                payload["rules"]=rules;
            }
        } else {
            var plaque=inputText(arguments.formData,"placa","o título da placa",60);
            if (compare(plaque,trim(arguments.saved.plaque_title))!=0) {
                requireInput(len(plaque)>0,"Informe o título da placa.");
                payload["plaque_title"]=plaque;
            }
        }
        return payload;
    }

    public void function editPending(required struct saved,required struct payload) {
        var current=pendingEdit(arguments.saved.id,arguments.saved.product);
        requireInput(compare(current.version,arguments.saved.version)==0,
            "O pedido mudou desde que você abriu a edição. Abra novamente para conferir os dados atuais.");
        try {
            // The dedicated endpoint checks the owner, payment state and reviewed version under lock.
            var updated=variables.api.call("POST","/orders/" & current.id & "/edit-pending-campaign",arguments.payload);
            var confirmed=editReview(updated,current.id,current.product);
            for (var field in arguments.payload) {
                if (field!="version" && compare(confirmed[field] ?: "",arguments.payload[field])!=0) {
                    throw(type="Campaign.EditUnconfirmed");
                }
            }
            return;
        } catch (any unconfirmed) {
            // A timeout can follow a successful write. Require a fresh read instead of repeating it.
        }
        throw(type="Campaign.EditUnconfirmed",
            message="O GoRunners não confirmou a atualização. Reabra o pedido para conferir os dados atuais.");
    }

    private struct function editReview(required struct order,required string id,required string product) {
        var version=arguments.order.version ?: "";
        requireInput(compare(arguments.order.id ?: "",arguments.id)==0
            && compare(arguments.order.product ?: "",arguments.product)==0
            && compare(arguments.order.status ?: "","pending_payment")==0
            && !len(arguments.order.paid_at ?: "")
            && isSimpleValue(version) && reFind("^[0-9a-f]{64}$",version)>0,
            "O pedido precisa estar disponível para edição e pertencer à chave desta integração.");
        var review={
            id=arguments.id,product=arguments.product,status="pending_payment",version=version,
            title=editText(arguments.order,"title"),
            description=editText(arguments.order,"description"),
            brand_name=editText(arguments.order,"brand_name"),
            logo_url=editText(arguments.order,"logo_url")
        };
        if (arguments.product=="sponsored_competition") {
            review.rules=editText(arguments.order,"rules");
            review.rules_document_present=compare(serializeJSON(arguments.order.rules_document_present ?: false),"true")==0;
            review.rules_required=len(trim(review.rules))>0 && !review.rules_document_present;
        } else {
            review.plaque_title=editText(arguments.order,"plaque_title");
            review.plaque_required=len(trim(review.plaque_title))>0;
        }
        return review;
    }

    private string function editText(required struct order,required string field) {
        var value=arguments.order[arguments.field] ?: "";
        requireInput(isSimpleValue(value),"O GoRunners retornou dados de campanha inválidos.");
        return toString(value);
    }

    private string function campaignOrderId(required any candidate) {
        requireInput(isSimpleValue(arguments.candidate) && reFind("^[1-9][0-9]{0,9}$",arguments.candidate)>0
            && val(arguments.candidate)<=2147483647,"Informe um ID de pedido válido.");
        return toString(arguments.candidate);
    }
}
