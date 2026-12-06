component output=false {
    public any function init(required any api, required any proof) {
        variables.api=arguments.api;
        variables.proof=arguments.proof;
        return this;
    }

    public boolean function canReview(required struct actor) {
        return reviewCapability(arguments.actor).status=="ready";
    }

    public struct function reviewCapability(required struct actor) {
        if (structIsEmpty(arguments.actor) || !variables.api.pricingScope("read") || !variables.api.pricingScope("write")) {
            return {status:"forbidden"};
        }
        try {
            var result=variables.api.pricingReviewCapability(variables.proof.pricingReviewHeaders(arguments.actor));
            if (result.status=="forbidden") return {status:"forbidden"};
            if (result.status=="ready" && !isNull(result.data.can_write) && isBoolean(result.data.can_write) && result.data.can_write
                && isNumeric(result.data.version ?: "") && result.data.version GTE 1 && result.data.version LTE 2147483647
                && fix(result.data.version)==result.data.version) return {status:"ready",version:result.data.version};
        } catch (any unavailable) {}
        return {status:"unavailable"};
    }

    public string function checkedReason(required any reason) {
        if (!isSimpleValue(arguments.reason)) throw(type="Pricing.Input",message="Informe o motivo da publicação em uma linha.");
        var text=trim(arguments.reason);
        if (len(text) LT 5 || len(text) GT 500 || reFind("[\x00-\x1f\x7f]",text)
            || find(chr(133),text) || find(chr(8232),text) || find(chr(8233),text)) {
            throw(type="Pricing.Input",message="Informe um motivo de 5 a 500 caracteres em uma linha.");
        }
        return text;
    }

    public numeric function publish(required struct draft, required struct actor, required string reason) {
        if (structIsEmpty(arguments.actor) || !variables.api.pricingScope("read") || !variables.api.pricingScope("write")) {
            throw(type="Pricing.Scope",message="A publicação exige um superadministrador ativo no GoRunners.");
        }
        var signature=variables.proof.signPricingReview(arguments.actor,arguments.draft.nonce,arguments.draft.version,
            checkedReason(arguments.reason),arguments.draft.configJSON);
        var answer=variables.api.publishPricingReview(signature);
        switch (answer.status) {
            case "forbidden": throw(type="Pricing.Scope",message="A publicação exige um superadministrador ativo no GoRunners.");
            case "stale": throw(type="Pricing.Input",message="A tabela mudou ou a confirmação já foi usada. Consulte a versão vigente e faça outra revisão.");
            case "invalid": throw(type="Pricing.Input",message="O GoRunners recusou a tabela revisada. Confira os campos e o motivo antes de publicar.");
        }
        if (answer.status=="ready" && (answer.data.version ?: 0)==arguments.draft.version+1
            && isStruct(answer.data.config ?: "") && (answer.data.config.version ?: 0)==answer.data.version
            && (answer.data.config.currency ?: "")=="BRL") return answer.data.version;
        throw(type="Pricing.Unconfirmed",message="O GoRunners não confirmou a publicação. Consulte a tabela vigente antes de tentar novamente.");
    }
}
