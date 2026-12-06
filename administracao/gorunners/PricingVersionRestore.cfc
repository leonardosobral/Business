component output=false {
    public any function init(required any api, required any proof) {
        variables.api=arguments.api;
        variables.proof=arguments.proof;
        variables.pricingChanges=new administracao.gorunners.CommercialPriceChanges(arguments.api,arguments.proof);
        return this;
    }

    public struct function capability(required struct actor) {
        return variables.pricingChanges.reviewCapability(arguments.actor);
    }

    public string function checkedReason(required any reason) {
        return variables.pricingChanges.checkedReason(arguments.reason);
    }

    private numeric function checkedVersion(required any version) {
        if (!isSimpleValue(arguments.version) || !reFind("^[1-9][0-9]{0,9}$",arguments.version) || val(arguments.version) GT 2147483647) {
            throw(type="Pricing.Input",message="Selecione uma versão de preços válida.");
        }
        return val(arguments.version);
    }

    private void function requireActor(required struct actor) {
        if (structIsEmpty(arguments.actor) || !variables.api.pricingScope("read") || !variables.api.pricingScope("write")) {
            throw(type="Pricing.Scope",message="A restauração exige um superadministrador ativo no GoRunners.");
        }
    }

    private void function requireResult(required struct result,required string unavailable) {
        switch (arguments.result.status) {
            case "ready": return;
            case "forbidden": throw(type="Pricing.Scope",message="A restauração exige um superadministrador ativo no GoRunners.");
            case "not_found": throw(type="Pricing.Input",message="A versão escolhida não foi encontrada no histórico.");
            case "already_current": throw(type="Pricing.Input",message="A versão escolhida já está vigente.");
            case "stale": throw(type="Pricing.Input",message="A tabela mudou ou a confirmação já foi usada. Faça uma nova revisão.");
            case "invalid": throw(type="Pricing.Input",message="O GoRunners recusou a restauração. Confira a versão e o motivo.");
        }
        throw(type="Pricing.Unconfirmed",message=arguments.unavailable);
    }

    private string function displayChange(required struct change,required string key) {
        if (isNull(arguments.change[arguments.key])) return "—";
        return serializeJSON(arguments.change[arguments.key]);
    }

    public struct function review(required any version,required struct actor) {
        var selected=checkedVersion(arguments.version);
        requireActor(arguments.actor);
        var headers=variables.proof.pricingRestoreHeaders(selected,arguments.actor);
        var result=variables.api.pricingRestoreReview(selected,headers);
        var unavailable="Não foi possível consultar as alterações da restauração no GoRunners.";
        requireResult(result,unavailable);
        var data=result.data;
        var current=checkedVersion(data.current_version ?: "");
        if (checkedVersion(data.source_version ?: "") NEQ selected || current LTE selected || isNull(data.changes)
            || !isArray(data.changes) || arrayLen(data.changes) GT 500 || isNull(data.truncated) || !isBoolean(data.truncated)
            || isNull(data.change_count) || !isNumeric(data.change_count) || data.change_count LT arrayLen(data.changes)
            || fix(data.change_count) NEQ data.change_count || data.truncated NEQ (data.change_count GT arrayLen(data.changes))) {
            throw(type="Pricing.Unconfirmed",message=unavailable);
        }
        var changes=[];
        for (var item in data.changes) {
            if (!isStruct(item) || !isSimpleValue(item.path ?: {}) || !len(item.path ?: "")) {
                throw(type="Pricing.Unconfirmed",message=unavailable);
            }
            arrayAppend(changes,{path:item.path,before:displayChange(item,"from"),after:displayChange(item,"to")});
        }
        return {currentVersion:current,sourceVersion:selected,changes:changes,truncated:data.truncated,changeCount:data.change_count};
    }

    public numeric function publish(required struct snapshot,required struct actor,required string nonce,required string reason) {
        var selected=checkedVersion(arguments.snapshot.sourceVersion ?: "");
        var current=checkedVersion(arguments.snapshot.currentVersion ?: "");
        requireActor(arguments.actor);
        if (selected GTE current) throw(type="Pricing.Input",message="Escolha uma versão anterior à versão vigente.");
        var signature=variables.proof.signPricingRestore(arguments.actor,arguments.nonce,current,selected,checkedReason(arguments.reason));
        var answer=variables.api.publishPricingRestore(selected,signature);
        var unconfirmed="O GoRunners não confirmou a restauração. Confira a versão vigente no histórico antes de tentar novamente.";
        requireResult(answer,unconfirmed);
        if ((answer.data.version ?: 0)==current+1 && (answer.data.restored_from ?: 0)==selected
            && isStruct(answer.data.config ?: "") && (answer.data.config.version ?: 0)==answer.data.version
            && (answer.data.config.currency ?: "")=="BRL") return answer.data.version;
        throw(type="Pricing.Unconfirmed",message=unconfirmed);
    }
}
