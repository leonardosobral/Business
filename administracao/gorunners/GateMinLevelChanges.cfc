component output=false {
    public any function init(required any transport, required array levelOptions) {
        variables.transport = arguments.transport;
        variables.levels = arguments.levelOptions;
        return this;
    }

    public struct function selectedFeature(required struct matrix, required any featureKey) {
        if (arguments.matrix.status EQ "ready" && isSimpleValue(arguments.featureKey)) {
            for (var group in arguments.matrix.groups) {
                for (var feature in group.features) {
                    if (feature.canEditMinimum && compare(feature.key, arguments.featureKey) EQ 0) return feature;
                }
            }
        }
        throw(type="GateMinLevel.NotFound", message="Este recurso não está disponível para editar o nível mínimo.");
    }

    public struct function snapshot(required string key, required struct actor) {
        if (!reFind("^[a-z][a-z0-9_]{0,63}$", arguments.key)) {
            throw(type="GateMinLevel.NotFound", message="Recurso não encontrado.");
        }
        var response = {};
        try {
            response = variables.transport.gateMinLevelReview(arguments.key, arguments.actor);
        } catch (any upstream) {
            throw(type="GateMinLevel.Unavailable", message="Não foi possível consultar a revisão no GoRunners.");
        }
        if ((response.status ?: "") EQ "forbidden") {
            throw(type="GateMinLevel.Forbidden", message="A edição exige uma conta de superadministrador no GoRunners.");
        }
        if ((response.status ?: "") EQ "not_found") {
            throw(type="GateMinLevel.NotFound", message="Este recurso não está disponível para editar o nível mínimo.");
        }
        if ((response.status ?: "") NEQ "ready" || !isStruct(response.data ?: "")) {
            throw(type="GateMinLevel.Unavailable", message="Não foi possível consultar a revisão no GoRunners.");
        }
        var data = response.data;
        if (compare(data.feature_key ?: "", arguments.key) NEQ 0 || !validRevision(data.revision ?: "") || !rankOf(data.min_level ?: "")) {
            throw(type="GateMinLevel.Unavailable", message="A revisão retornada pelo GoRunners é inválida.");
        }
        var levelCounts = {};
        for (var level in variables.levels) {
            levelCounts[level.id] = countValue(level.id EQ "admin" ? data.admins : data.users_by_level[level.id]);
        }
        var before = countValue(data.users_with_access);
        if (before NEQ accessCount(data.min_level, levelCounts)) {
            throw(type="GateMinLevel.Unavailable", message="A revisão retornada pelo GoRunners é inválida.");
        }
        return {key=arguments.key, minimum=data.min_level, revision=data.revision,
            levelCounts=levelCounts, before=before, beforeLabel=variables.levels[rankOf(data.min_level)].name};
    }

    public struct function draft(required struct snapshot, required any level, required any rawReason) {
        var rank = rankOf(arguments.level);
        if (!rank || compare(arguments.level, arguments.snapshot.minimum) EQ 0) {
            throw(type="GateMinLevel.Input", message="Selecione um nível mínimo diferente do atual.");
        }
        var reason = isSimpleValue(arguments.rawReason) ? trim(arguments.rawReason) : "";
        if (len(reason) LT 5 || len(reason) GT 500 || reFind("[\x00-\x1f\x7f]", arguments.rawReason)) {
            throw(type="GateMinLevel.Input", message="Informe um motivo em uma linha, com 5 a 500 caracteres.");
        }
        return {minimum=arguments.level, label=variables.levels[rank].name,
            projected=accessCount(arguments.level, arguments.snapshot.levelCounts), reason=reason};
    }

    public void function save(required struct original, required struct draft, required struct actor, required string nonce) {
        var current = snapshot(arguments.original.key, arguments.actor);
        if (compare(current.revision, arguments.original.revision) NEQ 0 || compare(current.minimum, arguments.original.minimum) NEQ 0) {
            throw(type="GateMinLevel.Stale", message="O recurso mudou desde a revisão. Abra a edição novamente para conferir o nível.");
        }
        var response = {};
        try {
            response = variables.transport.gateMinLevelSet(arguments.original.key, arguments.actor, arguments.nonce,
                arguments.original.revision, arguments.draft.minimum, arguments.draft.reason);
        } catch (any upstream) {
            throw(type="GateMinLevel.Unconfirmed", message="O GoRunners não confirmou a alteração. Confira o nível atual na matriz.");
        }
        if ((response.status ?: "") EQ "forbidden") {
            throw(type="GateMinLevel.Forbidden", message="A edição exige uma conta de superadministrador no GoRunners.");
        }
        if ((response.status ?: "") EQ "not_found") {
            throw(type="GateMinLevel.NotFound", message="Este recurso não está disponível para editar o nível mínimo.");
        }
        if ((response.status ?: "") EQ "stale") {
            throw(type="GateMinLevel.Stale", message="O recurso mudou desde a revisão. Abra a edição novamente para conferir o nível.");
        }
        if ((response.status ?: "") EQ "ready" && isStruct(response.data ?: "")
            && compare(response.data.feature_key ?: "", arguments.original.key) EQ 0
            && compare(response.data.min_level ?: "", arguments.draft.minimum) EQ 0 && validRevision(response.data.revision ?: "")
            && compare(response.data.revision, arguments.original.revision) NEQ 0) return;
        throw(type="GateMinLevel.Unconfirmed", message="O GoRunners não confirmou a alteração. Confira o nível atual na matriz.");
    }

    private numeric function rankOf(required any level) {
        if (isSimpleValue(arguments.level)) {
            for (var index=1; index LTE arrayLen(variables.levels); index++) {
                if (compare(arguments.level, variables.levels[index].id) EQ 0) return index;
            }
        }
        return 0;
    }

    private numeric function accessCount(required string minimum, required struct counts) {
        var result = 0;
        for (var index=rankOf(arguments.minimum); index LTE arrayLen(variables.levels); index++) {
            result += arguments.counts[variables.levels[index].id];
        }
        return result;
    }

    private boolean function validRevision(required any revision) {
        return isInstanceOf(arguments.revision, "java.lang.String") && reFind("^[1-9][0-9]{0,18}$", arguments.revision) GT 0;
    }

    private numeric function countValue(required any value) {
        if (!isInstanceOf(arguments.value, "java.lang.Number") || arguments.value LT 0
            || arguments.value GT 9007199254740991 || fix(arguments.value) NEQ arguments.value) {
            throw(type="GateMinLevel.Unavailable", message="A revisão retornada pelo GoRunners é inválida.");
        }
        return arguments.value;
    }
}
