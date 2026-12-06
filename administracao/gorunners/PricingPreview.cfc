component output=false {
    variables.products = [
        {id:"sponsor_zone", label:"Zona patrocinada"},
        {id:"naming_right", label:"Direito de nome"},
        {id:"sponsored_competition", label:"Competição patrocinada"},
        {id:"sponsored_challenge", label:"Desafio patrocinado"}
    ];

    public any function init(required any api) {
        variables.api = arguments.api;
        return this;
    }

    public array function products() {
        return duplicate(variables.products);
    }

    public struct function defaults() {
        var timezone = createObject("java","java.time.ZoneId").of("America/Sao_Paulo");
        var today = createObject("java","java.time.LocalDate").now(timezone);
        return {
            produto:"sponsor_zone", inicio:today.toString(), fim:today.plusDays(javaCast("long",30)).toString(),
            areas:"", alvos:"", desconto:"", valor_fechado:""
        };
    }

    public struct function fields(required struct submitted) {
        var result = defaults();
        for (var key in result) {
            result[key] = !isNull(arguments.submitted[key]) && isSimpleValue(arguments.submitted[key])
                ? trim(arguments.submitted[key]) : "";
        }
        return result;
    }

    private void function requireInput(required boolean condition, required string message) {
        if (!arguments.condition) throw(type="PricingPreview.Input",message=arguments.message);
    }

    private void function validateISODate(required string value) {
        requireInput(reFind("^[0-9]{4}-[0-9]{2}-[0-9]{2}$",arguments.value) GT 0
            && left(arguments.value,4) NEQ "0000","Confira as datas da simulação.");
        try {
            createObject("java","java.time.LocalDate").parse(javaCast("string",arguments.value));
        } catch (any invalidDate) {
            throw(type="PricingPreview.Input",message="Confira as datas da simulação.");
        }
    }

    private string function amount(required string value, required string label, required numeric max) {
        if (!len(arguments.value)) return "";
        var normalized = replace(arguments.value,",",".","all");
        requireInput(reFind("^(0|[1-9][0-9]{0,9})([.][0-9]{1,2})?$",normalized) GT 0 && val(normalized) LTE arguments.max,
            "Informe um valor válido para " & arguments.label & ", com até duas casas decimais.");
        return normalized;
    }

    private struct function inputs(required struct formValues) {
        var product = arguments.formValues.produto;
        var start = arguments.formValues.inicio;
        var finish = arguments.formValues.fim;
        validateISODate(start);
        validateISODate(finish);
        requireInput(listFind("sponsor_zone,naming_right,sponsored_competition,sponsored_challenge",product) GT 0,
            "Escolha um produto para simular.");
        requireInput(compare(finish,start) GT 0,"A data final precisa ser posterior à data de início.");
        var result = {
            "product":product, "starts_on":start, "ends_on":finish
        };

        if (listFind("sponsor_zone,naming_right,sponsored_challenge",product)) {
            requireInput(len(arguments.formValues.areas) LTE 2048,"Selecione até 96 áreas para simular.");
            var selected = [];
            var text = trim(reReplace(lCase(arguments.formValues.areas),"[,\s;]+"," ","all"));
            for (var cell in listToArray(text," ")) {
                requireInput(reFind("^89[0-9a-f]{13}$",cell) GT 0,"Confira os IDs das áreas. Use células H3 de resolução 9.");
                if (arrayFind(selected,cell) EQ 0) arrayAppend(selected,cell);
            }
            requireInput(arrayLen(selected) LTE 96,"Selecione até 96 áreas para simular.");
            if (product EQ "sponsor_zone") requireInput(arrayLen(selected) GT 0,"Selecione pelo menos uma área para a zona patrocinada.");
            if (product EQ "naming_right") requireInput(arrayLen(selected) EQ 1,"Selecione uma área para o direito de nome.");
            if (arrayLen(selected)) result["hex_ids"] = arrayToList(selected);
            if (product EQ "sponsored_challenge" && len(arguments.formValues.alvos)) {
                requireInput(!arrayLen(selected),"Escolha as áreas no mapa ou informe a quantidade de áreas-alvo.");
                requireInput(reFind("^[0-9]{1,4}$",arguments.formValues.alvos) GT 0 && val(arguments.formValues.alvos) LTE 2500,
                    "A quantidade de áreas-alvo deve ser um inteiro de 0 a 2.500.");
                result["target_hex_count"] = toString(val(arguments.formValues.alvos));
            }
        }

        var discount = amount(arguments.formValues.desconto,"o desconto do vendedor",100);
        var negotiated = amount(arguments.formValues.valor_fechado,"o valor negociado",9999999999.99);
        if (len(discount)) result["seller_discount_pct"] = discount;
        if (len(negotiated)) result["override_brl"] = negotiated;
        return result;
    }

    private struct function readQuote(required struct result, required struct parameters) {
        if ((arguments.result.status ?: "") NEQ "ready") return arguments.result;
        var quote = arguments.result.quote ?: {};
        if (!isStruct(quote) || compare(quote.product ?: "",arguments.parameters.product) NEQ 0 ||
            compare(quote.starts_on ?: "",arguments.parameters.starts_on) NEQ 0 ||
            compare(quote.ends_on ?: "",arguments.parameters.ends_on) NEQ 0 ||
            isNull(quote.lines) || !isArray(quote.lines) || isNull(quote.conflicts) || !isArray(quote.conflicts) ||
            len(quote.quote_id ?: "") || len(quote.expires_at ?: "")) return {status:"unavailable"};

        for (var key in listToArray("hex_count,days,gross_brl,duration_discount_pct,city_multiplier,seller_discount_pct,total_brl,pricing_version")) {
            if (isNull(quote[key]) || !isNumeric(quote[key]) || quote[key] LT 0) return {status:"unavailable"};
        }
        if (structKeyExists(quote,"override_brl") && !isNull(quote.override_brl) && !isNumeric(quote.override_brl)) {
            return {status:"unavailable"};
        }
        var tiers = [];
        var tierIndex = {};
        for (var line in quote.lines) {
            if (!isStruct(line) || !reFind("^89[0-9a-f]{13}$",line.hex_id ?: "") ||
                !len(line.tier_id ?: "") || !isSimpleValue(line.tier_label ?: {}) ||
                isNull(line.traffic) || !isNumeric(line.traffic) || isNull(line.daily_brl) || !isNumeric(line.daily_brl)) {
                return {status:"unavailable"};
            }
            if (!structKeyExists(tierIndex,line.tier_id)) {
                arrayAppend(tiers,{label:line.tier_label,count:0,daily:0});
                tierIndex[line.tier_id] = arrayLen(tiers);
            }
            var tier = tiers[tierIndex[line.tier_id]];
            tier.count++;
            tier.daily += line.daily_brl;
        }
        for (var conflict in quote.conflicts) {
            if (!isStruct(conflict) || !reFind("^89[0-9a-f]{13}$",conflict.hex_id ?: "") ||
                !isSimpleValue(conflict.reason ?: {}) || !isSimpleValue(conflict.until ?: "")) return {status:"unavailable"};
        }
        return {status:"ready", quote:quote, tiers:tiers};
    }

    public struct function simulate(required struct formValues, struct draft={}) {
        var result = {current:{status:"new"},draft:{status:"new"}};
        try {
            var parameters = inputs(arguments.formValues);
        } catch (PricingPreview.Input invalid) {
            result.current = {status:"invalid",message:invalid.message};
            return result;
        }

        try {
            result.current = readQuote(variables.api.pricingSimulation(parameters),parameters);
            if (structIsEmpty(arguments.draft)) return result;
            var version = 0;
            if (result.current.status EQ "ready") version = result.current.quote.pricing_version;
            if (result.current.status EQ "invalid") version = new ads.gorunners.ZonePricing(variables.api).current().version;
            if (version NEQ arguments.draft.version) {
                result.draft = {status:"stale",message:"A versão vigente não pôde ser confirmada para este rascunho. Revise a tabela de preços para comparar."};
                return result;
            }
            result.draft = readQuote(variables.api.pricingSimulation(parameters,arguments.draft.configJSON),parameters);
            if (result.draft.status EQ "ready" && result.draft.quote.pricing_version NEQ version) {
                result.draft = {status:"stale",message:"A tabela de preços mudou durante a simulação. Revise o rascunho para comparar."};
            }
        } catch (any unavailable) {
            var failed = result.current.status EQ "new" ? "current" : "draft";
            result[failed] = {status:"unavailable"};
        }
        return result;
    }
}
