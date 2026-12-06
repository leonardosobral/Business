component output=false {
    public any function init() {
        var gorunnersConfig = {};
        if (fileExists(expandPath("/config/gorunners.local.cfm"))) include "/config/gorunners.local.cfm";
        variables.cfg = gorunnersConfig;
        if (!len(variables.cfg.pagarmeTestKey ?: "") && len(variables.cfg.pagarmeTestKeyFile ?: "")) {
            try {
                if (fileExists(variables.cfg.pagarmeTestKeyFile))
                    variables.cfg.pagarmeTestKey = trim(fileRead(variables.cfg.pagarmeTestKeyFile, "UTF-8"));
            } catch (any unreadableKey) {
                variables.cfg.pagarmeTestKey = "";
            }
        }
        var key = variables.cfg.apiKey ?: "";
        var origin = variables.cfg.origin ?: "";
        variables.liveGame = (variables.cfg.allowLiveGameKey ?: false)
            && origin == "https://gorunners.roadrunners.run" && reFind("^grk_live_[A-Za-z0-9_-]+$",key)
            && isArray(variables.cfg.scopes ?: "") && arrayFind(variables.cfg.scopes,"orders:write");
        var testGame = reFind("^grk_test_[A-Za-z0-9_-]+$",key)
            && reFind("^https://[a-z0-9-]+(\.[a-z0-9-]+)+$",origin)
            && len(variables.cfg.webhookSecret ?: "") && len(variables.cfg.pagarmeTestKey ?: "");
        variables.gameConfigured = (variables.cfg.enabled ?: false) && (testGame || variables.liveGame)
            && isArray(variables.cfg.pilotAccountIds ?: "");
        return this;
    }
    public boolean function configured() { return variables.gameConfigured; }
    public boolean function enabled() {
        return configured() && (arrayLen(variables.cfg.pilotAccountIds)>0
            || (usesLiveInventory() && ((variables.cfg.liveCheckoutAllAccounts ?: false) || arrayLen(liveCheckoutAccountIds())>0)));
    }
    public array function pilotAccounts() { return enabled() ? duplicate(variables.cfg.pilotAccountIds) : []; }
    public boolean function usesLiveInventory() { return variables.liveGame; }
    public boolean function allows(required numeric accountId) {
        return enabled() && arguments.accountId>0 && (liveCheckoutAccount(arguments.accountId)
            || arrayFind(variables.cfg.pilotAccountIds,arguments.accountId)>0);
    }
    private array function liveCheckoutAccountIds() {
        return isArray(variables.cfg.liveCheckoutAccountIds ?: "") ? variables.cfg.liveCheckoutAccountIds : [];
    }
    public boolean function liveCheckoutAccount(required numeric accountId) {
        return configured() && usesLiveInventory() && arguments.accountId>0
            && ((variables.cfg.liveCheckoutAllAccounts ?: false) || arrayFind(liveCheckoutAccountIds(),arguments.accountId)>0);
    }
    public boolean function acceptsLiveQuotes() {
        return variables.cfg.liveCheckoutAcceptNewQuotes ?: true;
    }
    public numeric function workspaceAccountId(required numeric activeAccountId, required boolean internalAdmin, required string role) {
        if (arguments.activeAccountId GT 0) {
            if (!allows(arguments.activeAccountId)) return 0;
            if (usesLiveInventory() && !arguments.internalAdmin && !listFindNoCase("OWNER,ADMIN",arguments.role)) return 0;
            return arguments.activeAccountId;
        }
        var adminAccount = val(variables.cfg.adminPilotAccountId ?: 0);
        if (arguments.internalAdmin && usesLiveInventory() && allows(adminAccount)) return adminAccount;
        return 0;
    }
    public boolean function reportsReady() {
        if (!enabled()) return false;
        if (!structKeyExists(variables.cfg,"scopes")) return !variables.liveGame;
        return isArray(variables.cfg.scopes) && arrayFind(variables.cfg.scopes,"reports:read") GT 0;
    }
    public boolean function inventoryReady() {
        if (!enabled()) return false;
        if (!structKeyExists(variables.cfg,"scopes")) return !variables.liveGame;
        return isArray(variables.cfg.scopes) && arrayFind(variables.cfg.scopes,"catalog:read") GT 0;
    }
    public boolean function pricingScope(required string capability) {
        return enabled() && listFind("read,write",arguments.capability)
            && isArray(variables.cfg.scopes ?: "") && arrayFind(variables.cfg.scopes,"pricing:" & arguments.capability) GT 0;
    }
    private boolean function liveReference(required struct row) {
        var ref=variables.cfg.livePaymentReference ?: "";
        return reFind("^RHGR-[0-9a-f]{32}$",ref)>0 && compare(ref,arguments.row.reference ?: "")==0;
    }
    public boolean function isPreparedPayment(struct row={}) {
        var authorizedAccount = val(variables.cfg.livePaymentAccountId ?: 0);
        return liveReference(arguments.row) && usesLiveInventory() && authorizedAccount>0
            && (arguments.row.account_id ?: 0)==authorizedAccount && (arguments.row.amount_cents ?: 0)==500;
    }
    public boolean function isLivePayment(struct row={}) {
        if (liveReference(arguments.row)) return isPreparedPayment(arguments.row);
        return compare(arguments.row.payment_mode ?: "","live")==0;
    }
    public struct function preparedZone() {
        var plan=variables.cfg.preparedZone ?: {};
        var account=val(variables.cfg.livePaymentAccountId ?: 0);
        var ref=variables.cfg.livePaymentReference ?: "";
        if (!isStruct(plan) || !isPreparedPayment({reference:ref,account_id:account,amount_cents:500})
            || !reFind("^89[0-9a-f]{13}$",plan.hex ?: "") || !len(trim(plan.sponsor ?: ""))
            || !reFind("^https://",plan.logo ?: "") || !isValid("url",plan.logo)
            || !reFind("^\d{4}-\d{2}-\d{2}$",plan.start ?: "") || !reFind("^\d{4}-\d{2}-\d{2}$",plan.end ?: "")) return {};
        return {reference:ref, accountId:account, amountCents:500, sponsor:plan.sponsor,
            logo:plan.logo, hex:plan.hex, start:plan.start, end:plan.end};
    }
    public boolean function paymentsReady(struct row={}) {
        if (!configured()) return false;
        if (liveReference(arguments.row) && !isLivePayment(arguments.row)) return false;
        if (isLivePayment(arguments.row) && !usesLiveInventory()) return false;
        if (!isLivePayment(arguments.row) && !len(variables.cfg.pagarmeTestKey ?: "")) return false;
        return payments(arguments.row).getStatus().checkoutEnabled;
    }
    public any function payments(struct row={}) {
        if (liveReference(arguments.row) && !isPreparedPayment(arguments.row))
            throw(type="Zones.Unavailable",message="A conta ou o valor não corresponde à autorização de cobrança.");
        if (isLivePayment(arguments.row)) {
            if (!configured() || !usesLiveInventory()) throw(type="Zones.Unavailable",message="A integração de cobrança real está indisponível.");
            return createObject("component","ads.components.PagarMeClient").initZoneProduction(isPreparedPayment(arguments.row));
        }
        if (!configured() || !len(variables.cfg.pagarmeTestKey ?: ""))
            throw(type="Zones.Unavailable",message="O checkout de teste aguarda configuração.");
        return createObject("component","ads.components.PagarMeClient").initZoneSandbox(variables.cfg.pagarmeTestKey);
    }
    public boolean function gameEventsReady() {
        return enabled() && len(variables.cfg.webhookSecret ?: "") GT 0;
    }
    public boolean function signed(required any raw, required string signature) {
        if (!gameEventsReady() || !reFind("^sha256=[0-9a-f]{64}$",arguments.signature)) return false;
        var bytes = isBinary(arguments.raw) ? arguments.raw : charsetDecode(arguments.raw,"UTF-8");
        var mac = createObject("java","javax.crypto.Mac").getInstance("HmacSHA256");
        mac.init(createObject("java","javax.crypto.spec.SecretKeySpec").init(charsetDecode(variables.cfg.webhookSecret,"UTF-8"),"HmacSHA256"));
        return createObject("java","java.security.MessageDigest").isEqual(mac.doFinal(bytes),binaryDecode(mid(arguments.signature,8,64),"hex"));
    }
    public struct function call(required string method, required string path, struct payload={}) {
        return requestJSON(method,path,payload);
    }

    public struct function profile(required string uuid, required struct actor) {
        if (!enabled()) return {status="unavailable"};
        if (!reFind("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$",arguments.uuid)) return {status="not_found"};
        try {
            var headers = new administracao.gorunners.BusinessActorProof().profileHeaders(arguments.uuid,arguments.actor);
            var response = requestResource(method="GET",path="/admin/people/" & arguments.uuid & "/profile",payload={},extraHeaders=headers);
            return adminResult(response);
        } catch (any unavailable) {
            return {status="unavailable"};
        }
    }

    public boolean function gatesMinLevelReady() {
        return enabled() && new administracao.gorunners.BusinessActorProof().ready();
    }

    public struct function gateMinLevelReview(required string featureKey, required struct actor) {
        if (!enabled()) return {status="unavailable"};
        try {
            var proof = new administracao.gorunners.BusinessActorProof().gateReviewHeaders(arguments.featureKey,arguments.actor);
            var response = requestResource(method="GET",path="/admin/game/gates/" & arguments.featureKey & "/edit",payload={},extraHeaders=proof);
            return adminResult(response);
        } catch (any unavailable) {
            return {status="unavailable"};
        }
    }

    public struct function gateMinLevelSet(required string featureKey, required struct actor, required string nonce,
        required string expectedRevision, required string minLevel, required string reason) {
        if (!enabled()) return {status="unavailable"};
        try {
            var proof = new administracao.gorunners.BusinessActorProof().signGateMinLevel(arguments.featureKey,
                arguments.actor,arguments.nonce,arguments.expectedRevision,arguments.minLevel,arguments.reason);
            var response = requestResource("POST","/admin/game/gates/" & arguments.featureKey & "/set-min-level",proof);
            return adminResult(response,true);
        } catch (any unconfirmed) {
            return {status="unconfirmed"};
        }
    }

    public struct function auditEntries(required string canonicalQuery, required struct actor) {
        if (!enabled()) return {status="unavailable"};
        try {
            var signedRequest=new administracao.gorunners.BusinessActorProof().auditRequest(arguments.canonicalQuery,arguments.actor);
            var response=requestResource(method="GET",path=signedRequest.path,payload={},extraHeaders=signedRequest.headers);
            if (val(response.statusCode) EQ 400) return {status="invalid"};
            return adminResult(response);
        } catch (any unavailable) {
            return {status="unavailable"};
        }
    }

    public struct function launchPlan(required struct actor) {
        if (!enabled()) return {status="unavailable"};
        try {
            var proof=new administracao.gorunners.BusinessActorProof().launchPlanHeaders(arguments.actor);
            var response=requestResource(method="GET",path="/admin/system/launch-plan",payload={},extraHeaders=proof);
            return adminResult(response);
        } catch (any unavailable) {
            return {status="unavailable"};
        }
    }

    public struct function adminBacklog(required struct actor) {
        if (!enabled()) return {status="unavailable"};
        try {
            var proof=new administracao.gorunners.BusinessActorProof().backlogHeaders(arguments.actor);
            var response=requestResource(method="GET",path="/admin/system/backlog",payload={},extraHeaders=proof);
            return adminResult(response);
        } catch (any unavailable) {
            return {status="unavailable"};
        }
    }

    public struct function adminImportTools(required numeric days, required struct actor) {
        if (!enabled()) return {status="unavailable"};
        try {
            var signedRequest=new administracao.gorunners.BusinessActorProof().importToolsRequest(arguments.days,arguments.actor);
            var response=requestResource(method="GET",path=signedRequest.path,payload={},extraHeaders=signedRequest.headers);
            return adminResult(response);
        } catch (any unavailable) {
            return {status="unavailable"};
        }
    }

    public struct function dashboardRankings(required struct actor) {
        if (!enabled()) return {status="unavailable"};
        try {
            var proof=new administracao.gorunners.BusinessActorProof().dashboardRankingsHeaders(arguments.actor);
            var response=requestResource(method="GET",path="/admin/dashboard/people",payload={},extraHeaders=proof);
            return adminResult(response);
        } catch (any unavailable) {
            return {status="unavailable"};
        }
    }

    public struct function competitionPrizes(required string id, struct actor={}) {
        if (!reFind("^[1-9][0-9]{0,9}$",arguments.id) || val(arguments.id) GT 2147483647) return {status="not_found"};
        if (!enabled()) return {status="unavailable"};
        try {
            var path="/admin/game/competitions/" & arguments.id & "/prizes";
            var response=requestResource(method="GET",path=path,payload={});
            if (!structIsEmpty(arguments.actor) && val(response.statusCode) EQ 403 && isJSON(response.fileContent)) {
                var denial=deserializeJSON(response.fileContent);
                if (isStruct(denial) && compare(denial.error ?: "","business_actor_required") EQ 0) {
                    var headers=new administracao.gorunners.BusinessActorProof().competitionPrizesHeaders(arguments.id,arguments.actor);
                    response=requestResource(method="GET",path=path,payload={},extraHeaders=headers);
                }
            }
            return adminResult(response);
        } catch (any unavailable) {
            return {status="unavailable"};
        }
    }

    private struct function adminResult(required struct response, boolean write=false) {
        var statusCode=val(arguments.response.statusCode);
        if (statusCode EQ 403) return {status="forbidden"};
        if (statusCode EQ 404) return {status="not_found"};
        if (arguments.write && statusCode EQ 409) return {status="stale"};
        if (statusCode EQ 200 && isJSON(arguments.response.fileContent)) {
            var data=deserializeJSON(arguments.response.fileContent);
            if (isStruct(data)) return {status="ready",data=data};
        }
        return {status=arguments.write ? "unconfirmed" : "unavailable"};
    }
    // Preserve nulls, key spelling and numeric types when replacing the complete pricing document.
    public string function pricingJSON(required string method,string body="") {
        return requestJSON(method,"/pricing",{},arguments.body,true);
    }

    public struct function pricingReviewCapability(required struct headers) {
        try {
            return adminResult(requestResource(method="GET",path="/pricing/business-review",payload={},extraHeaders=arguments.headers));
        } catch (any unavailable) {
            return {status:"unavailable"};
        }
    }

    public struct function honoreeDetail(required string groupId,required struct headers) {
        if (!reFind("^([a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}|[1-9][0-9]{0,18})$",arguments.groupId)) {
            return {status:"invalid"};
        }
        return honoreeRequest("GET","/" & arguments.groupId,arguments.headers);
    }

    public struct function honoreeManageCapability(required struct headers) {
        return honoreeRequest("GET","/manage",arguments.headers);
    }

    public struct function publishHonoreeChange(required string envelopeJSON) {
        return honoreeRequest("POST","/change",{},arguments.envelopeJSON);
    }

    private struct function honoreeRequest(required string method,required string suffix,required struct headers,string envelope="") {
        var write=arguments.method=="POST";
        var uncertain={status:write ? "unconfirmed" : "unavailable"};
        try {
            var response=requestResource(method=arguments.method,path="/admin/commerce/naming-rights/honorees" & arguments.suffix,
                payload={},body=arguments.envelope,raw=write,extraHeaders=arguments.headers);
            var http=val(response.statusCode ?: "");
            var body=isJSON(response.fileContent ?: "") ? deserializeJSON(response.fileContent) : {};
            if (http EQ 403) {
                if (isStruct(body) && (body.error ?: "")=="admin_required") return {status:"forbidden",code:"admin_required"};
                return {status:"forbidden"};
            }
            if (http EQ 404) return {status:"not_found"};
            if (!isStruct(body)) return uncertain;
            if (http EQ 200 || (write && http EQ 201)) return {status:"ready",data:body};
            var code=body.error ?: "";
            if (http EQ 409) return {status:"conflict",code:listFind("stale_revision,replayed_request,hex_conflict",code) ? code : ""};
            if (http EQ 400 || http EQ 422) return {status:"invalid",code:listFind("invalid_input,reason_required",code) ? code : ""};
        } catch (any unavailable) {}
        return uncertain;
    }

    public struct function publishPricingReview(required struct envelope) {
        try {
            var response=requestResource("POST","/pricing/business-review",arguments.envelope);
            var status=val(response.statusCode ?: "");
            if (status EQ 400 || status EQ 422) return {status:"invalid"};
            return adminResult(response,true);
        } catch (any unavailable) {
            return {status:"unconfirmed"};
        }
    }

    public struct function pricingRestoreReview(required numeric version, required struct headers) {
        return requestPricingRestore("GET",arguments.version,{},arguments.headers);
    }

    public struct function publishPricingRestore(required numeric version, required struct envelope) {
        return requestPricingRestore("POST",arguments.version,arguments.envelope,{});
    }

    private struct function requestPricingRestore(required string method,required numeric version,required struct payload,required struct headers) {
        var write=arguments.method=="POST";
        if (arguments.version LT 1 || arguments.version GT 2147483647 || fix(arguments.version) NEQ arguments.version) return {status:"invalid"};
        try {
            var path="/pricing/business-review/restore/" & int(arguments.version);
            var response=requestResource(method=arguments.method,path=path,payload=arguments.payload,extraHeaders=arguments.headers);
            var http=val(response.statusCode ?: "");
            if ((http EQ 403 || http EQ 409) && isJSON(response.fileContent ?: "")) {
                var body=deserializeJSON(response.fileContent);
                var code=isStruct(body) ? (body.error ?: "") : "";
                if (http EQ 409 && code=="already_current") return {status:"already_current"};
                if (http EQ 403 && code=="super_admin_required") return {status:"forbidden",code:code};
            }
            if (http EQ 400 || http EQ 422) return {status:"invalid"};
            if (http EQ 409) return {status:"stale"};
            return adminResult(response,write);
        } catch (any unavailable) {
            return {status:write ? "unconfirmed" : "unavailable"};
        }
    }

    private struct function requestPricingRead(required string path,required struct parameters,required array fields) {
        var query = [];
        for (var field in arguments.fields) {
            if (structKeyExists(arguments.parameters,field)) {
                arrayAppend(query,{name:field,value:arguments.parameters[field]});
            }
        }
        return requestResource(method="GET",path=arguments.path,payload={},queryParameters=query);
    }

    public struct function pricingPresets(required string target,struct parameters={}) {
        var path = "/pricing/simulate";
        var fields = [];
        switch (arguments.target) {
            case "areas":
                path &= "/areas";
                fields = ["bbox","mode","product","starts_on","ends_on"];
                break;
            case "zones":
                path &= "/zones";
                fields = ["q","before_id"];
                break;
            case "zone":
                var zoneId = arguments.parameters.id ?: "";
                if (!isSimpleValue(zoneId) || !reFind("^[1-9][0-9]{0,9}$",zoneId) || val(zoneId) GT 2147483647)
                    return {status:"invalid",code:"invalid_input"};
                path &= "/zones/" & zoneId;
                break;
            default:
                return {status:"invalid",code:"invalid_input"};
        }
        try {
            var response = requestPricingRead(path,arguments.parameters,fields);
            var status = val(response.statusCode ?: 0);
            var data = isJSON(response.fileContent ?: "") ? deserializeJSON(response.fileContent) : {};
            if (!isStruct(data)) return {status:"unavailable"};
            if (status EQ 200) return {status:"ready",data:data};
            var code = data.error ?: "";
            if (status EQ 403 && code EQ "insufficient_scope") return {status:"restricted",code:code};
            if (status EQ 404 && code EQ "not_found") return {status:"not_found",code:code};
            if (listFind("400,422",status) && listFind("invalid_input,invalid_period,bbox_too_large,too_many_hexes,no_hexes,days_out_of_range,invalid_zone_geometry",code)) {
                return {status:"invalid",code:code};
            }
        } catch (any unavailable) {
            return {status:"unavailable"};
        }
        return {status:"unavailable"};
    }

    public struct function pricingSimulation(required struct parameters, string configJSON="") {
        var path = "/pricing/simulate";
        var response = {};
        if (len(arguments.configJSON)) {
            var parser = createObject("java","com.google.gson.JsonParser").init();
            var body = parser.parse("{}").getAsJsonObject();
            for (var field in ["product","starts_on","ends_on"]) {
                body.addProperty(field,javaCast("string",arguments.parameters[field]));
            }
            var hexes = parser.parse("[]").getAsJsonArray();
            for (var cell in listToArray(arguments.parameters.hex_ids ?: "")) {
                hexes.add(javaCast("string",cell));
            }
            body.add("hex_ids",hexes);
            for (var field in ["target_hex_count","seller_discount_pct","override_brl"]) {
                if (structKeyExists(arguments.parameters,field)) {
                    body.add(field,parser.parse(javaCast("string",arguments.parameters[field])));
                }
            }
            body.add("config",parser.parse(javaCast("string",arguments.configJSON)).getAsJsonObject());
            body.addProperty("replace_config",javaCast("boolean",true));
            response = requestResource("POST",path,{},body.toString(),true);
        } else {
            response = requestPricingRead(path,arguments.parameters,
                ["product","starts_on","ends_on","hex_ids","target_hex_count","seller_discount_pct","override_brl"]);
        }
        var data = isJSON(response.fileContent ?: "") ? deserializeJSON(response.fileContent) : {};
        var status = val(response.statusCode ?: 0);
        if (status EQ 200 && isStruct(data)) return {status:"ready",quote:data};
        if (status EQ 403 && isStruct(data) && compare(data.error ?: "","insufficient_scope") EQ 0) {
            return {status:"restricted",message:"A chave de integração precisa da permissão pricing:read para simular."};
        }
        var messages = {
            "invalid_input":"Confira o produto, as áreas e os valores da simulação.",
            "invalid_product":"Escolha um produto para simular.",
            "invalid_period":"Confira as datas da simulação.",
            "days_out_of_range":"O período informado está fora dos limites da tabela para este produto.",
            "no_hexes":"Selecione as áreas para simular o produto.",
            "naming_right_single_hex":"Selecione uma área para o direito de nome.",
            "invalid_hex":"Confira os IDs das áreas. Use células H3 válidas de resolução 9.",
            "invalid_hexes":"Confira os IDs das áreas. Use células H3 válidas de resolução 9.",
            "too_many_hexes":"Selecione até 96 áreas para simular.",
            "invalid_discount":"Confira o desconto do vendedor.",
            "seller_discount_too_high":"O desconto do vendedor ultrapassa o limite da tabela.",
            "invalid_override":"Confira o preço negociado.",
            "override_required":"Este produto está sem preço de tabela. Informe o preço negociado.",
            "override_not_allowed":"A tabela deste produto não permite preço negociado.",
            "below_price_floor":"O preço negociado está abaixo do piso da tabela.",
            "invalid_config":"A tabela do rascunho precisa ser revisada antes de simular."
        };
        var code = isStruct(data) ? (data.error ?: "") : "";
        if (listFind("400,422",status) && isSimpleValue(code) && structKeyExists(messages,code)) {
            return {status:"invalid",code:code,message:messages[code]};
        }
        return {status:"unavailable"};
    }

    public string function orderReportCsv(required string orderId, string from="", string to="") {
        var datePattern = "^[0-9]{4}-[0-9]{2}-[0-9]{2}$";
        if (!reFind("^[1-9][0-9]{0,15}$", arguments.orderId) || val(arguments.orderId) GT 9007199254740991
            || (len(arguments.from) && !reFind(datePattern, arguments.from))
            || (len(arguments.to) && !reFind(datePattern, arguments.to))) {
            throw(type="Commerce.InvalidReport", message="Confira o pedido e o período do relatório.");
        }
        var path = "/analytics/orders/" & arguments.orderId & "/export?format=csv";
        if (len(arguments.from)) path &= "&from=" & arguments.from;
        if (len(arguments.to)) path &= "&to=" & arguments.to;
        var response = requestResource("GET", path, {}, "", false, "text/csv");
        var status = val(response.statusCode);
        if (status EQ 404) throw(type="Commerce.ReportNotFound", message="Relatório do pedido indisponível.");
        if (status NEQ 200 || compareNoCase(listFirst(response.mimeType ?: "", ";"), "text/csv") NEQ 0
            || !isSimpleValue(response.fileContent ?: "")) {
            throw(type="Commerce.InvalidReport", message="O GoRunners não retornou o CSV do pedido.");
        }
        var csv = response.fileContent;
        var lines = listToArray(csv, chr(10));
        var columns = "date,logo_views,area_interactions,area_clicks,link_clicks,passes,unique_runners,km_in_area";
        if (arrayLen(lines) LT 2 || compare(trim(lines[1]), columns) NEQ 0) {
            throw(type="Commerce.InvalidReport", message="O GoRunners retornou colunas inesperadas no CSV.");
        }
        for (var index=2; index LTE arrayLen(lines); index++) {
            var firstColumn = index EQ arrayLen(lines) ? "total" : "[0-9]{4}-[0-9]{2}-[0-9]{2}";
            if (!reFind("^" & firstColumn & "(,[0-9]+){5},(0|[5-9]|[1-9][0-9]+|<5),[0-9]+([.][0-9]+)?$", trim(lines[index]))) {
                throw(type="Commerce.InvalidReport", message="O GoRunners retornou uma linha inválida no CSV.");
            }
        }
        return csv;
    }

    private struct function requestResource(required string method,required string path,required struct payload,
        string body="",boolean raw=false,string accept="",struct extraHeaders={},array queryParameters=[]) {
        if (!configured()) throw(type="Zones.Unavailable",message="Integração indisponível.");
        var result = {};
        cfhttp(url=variables.cfg.origin & "/api/commerce/v1" & arguments.path,method=arguments.method,
            timeout=8,redirect=false,throwonerror=false,result="local.result",charset="utf-8") {
            cfhttpparam(type="header",name="Authorization",value="Bearer " & variables.cfg.apiKey);
            cfhttpparam(type="header",name="Accept-Language",value="pt-BR");
            if (len(arguments.accept)) cfhttpparam(type="header",name="Accept",value=arguments.accept);
            for (var headerName in arguments.extraHeaders) {
                cfhttpparam(type="header",name=headerName,value=arguments.extraHeaders[headerName]);
            }
            if (arguments.method == "POST") {
                cfhttpparam(type="header",name="Content-Type",value="application/json");
                cfhttpparam(type="body",value=arguments.raw ? arguments.body : serializeJSON(arguments.payload));
            } else if (arguments.method == "GET") {
                for (var name in arguments.payload)
                    cfhttpparam(type="url",name=name,value=arguments.payload[name]);
                for (var parameter in arguments.queryParameters)
                    cfhttpparam(type="url",name=parameter.name,value=parameter.value);
            }
        }
        return result;
    }

    private any function requestJSON(required string method,required string path,required struct payload,string body="",boolean raw=false) {
        var result = requestResource(arguments.method,arguments.path,arguments.payload,arguments.body,arguments.raw);
        var status = val(result.statusCode);
        var data = isJSON(result.fileContent) ? deserializeJSON(result.fileContent) : {};
        if (status >= 200 && status < 300 && isStruct(data) && !structIsEmpty(data)) return arguments.raw ? result.fileContent : data;
        if (status EQ 404 && arguments.method EQ "GET" && reFind("^/admin/game/(competitions|challenges)/[1-9][0-9]{0,9}$",arguments.path))
            throw(type="GoRunners.GameNotFound",message="Competição ou desafio não encontrado.");
        if (status EQ 404 && arguments.method EQ "GET" && isStruct(data) && compare(data.error ?: "","not_found") EQ 0
            && reFind("^/admin/clubs/[1-9][0-9]{0,9}$",arguments.path))
            throw(type="Commerce.ClubNotFound",message="Clube não encontrado.");
        if (status EQ 404 && arguments.method EQ "GET" && isStruct(data) && compare(data.error ?: "","not_found") EQ 0
            && reFind("^/admin/commerce/activations/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/stats$",arguments.path))
            throw(type="GoRunners.ActivationNotFound",message="Campanha de ativação não encontrada.");
        if (arguments.raw && status==403 && (data.error ?: "")=="insufficient_scope")
            throw(type="Pricing.Scope",message="A chave do piloto não recebeu esta permissão de preços no GoRunners.");
        if (status == 409 && (data.error ?: "") == "quote_used" && val(data.order_id ?: 0) > 0)
            return call("GET","/orders/" & int(data.order_id));
        var messages = {
            "bbox_too_large":"Aproxime o mapa para carregar os hexágonos.",
            "no_hexes":"Amplie um pouco a área selecionada.",
            "too_many_hexes":"Reduza a área para até 2.500 hexágonos.",
            "invalid_document":"Confira o CPF ou CNPJ do cliente.",
            "invalid_period":"Confira as datas da campanha.",
            "days_out_of_range":"O período deve atender aos limites da zona patrocinada.",
            "quote_expired":"A cotação venceu. Faça uma nova cotação.",
            "hold_expired":"A reserva venceu. Faça uma nova cotação.",
            "hold_conflict":"Outra campanha reservou essa área. Escolha outra área ou período.",
            "hexes_unavailable":"A área já está ocupada nesse período."
        };
        var code = isStruct(data) ? (data.error ?: "") : "";
        if (structKeyExists(messages,code)) throw(type="Zones.Input",message=messages[code]);
        throw(type="Zones.Unavailable",message="O GoRunners não confirmou a operação. Tente novamente.");
    }
}
