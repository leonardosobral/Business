component output=false {
    public any function init(required any transport) {
        variables.transport = arguments.transport;
        variables.stages = [
            {key="backlog", label="Listado"}, {key="doing", label="Iniciado"}, {key="testing", label="Em teste"},
            {key="done", label="Concluído"}, {key="rejected", label="Rejeitado"}
        ];
        variables.priorities = {high="Prioridade alta", medium="Prioridade média", low="Prioridade baixa"};
        variables.catalogKeys = "clubs-pvp,achievement-gender,push-notifications,zone-customization,activity-animation,personalized-speed,"
            & "theme-admin,email-system,email-prefs,user-feedbacks,plan-billing,sponsor-campaign-billing,route-creation-export,pwa-update-banner";
        return this;
    }

    public struct function load(required struct actor) {
        if (structIsEmpty(arguments.actor)) return {status="forbidden"};
        try {
            var response = variables.transport.adminBacklog(arguments.actor);
            if ((response.status ?: "") EQ "forbidden") return {status="forbidden"};
            if ((response.status ?: "") NEQ "ready") return {status="unavailable"};
            return readBoard(response.data);
        } catch (any unavailable) {
            return {status="unavailable"};
        }
    }

    private struct function readBoard(required struct data) {
        var columns = [];
        var seen = {};
        var total = 0;
        requireValid(isArray(arguments.data.columns) && arrayLen(arguments.data.columns) EQ arrayLen(variables.stages));
        for (var columnIndex=1; columnIndex LTE arrayLen(variables.stages); columnIndex++) {
            var stage = variables.stages[columnIndex];
            var column = arguments.data.columns[columnIndex];
            requireValid(isInstanceOf(column.key, "java.lang.String") && compare(column.key, stage.key) EQ 0
                && isArray(column.items) && integerValue(column.count) EQ arrayLen(column.items));
            var cards = [];
            for (var position=1; position LTE arrayLen(column.items); position++) {
                var card = readCard(column.items[position], stage.key, position);
                requireValid(!structKeyExists(seen, card.key));
                seen[card.key] = true;
                arrayAppend(cards, card);
            }
            total += arrayLen(cards);
            arrayAppend(columns, {key=stage.key, label=stage.label, count=arrayLen(cards), items=cards});
        }
        for (var key in listToArray(variables.catalogKeys)) {
            requireValid(structKeyExists(seen, key));
        }
        requireValid(integerValue(arguments.data.total) EQ total);
        return {status="ready", total=total, columns=columns};
    }

    private struct function readCard(required struct raw, required string stage, required numeric position) {
        requireValid(isInstanceOf(arguments.raw.key, "java.lang.String") && isInstanceOf(arguments.raw.source, "java.lang.String")
            && listFind("catalog,custom", arguments.raw.source) && isInstanceOf(arguments.raw.status, "java.lang.String")
            && compare(arguments.raw.status, arguments.stage) EQ 0 && integerValue(arguments.raw.order) EQ arguments.position
            && isInstanceOf(arguments.raw.status_source, "java.lang.String") && listFind("saved,default", arguments.raw.status_source));
        var custom = compare(arguments.raw.source, "custom") EQ 0;
        var key = arguments.raw.key;
        var title = "";
        if (custom) {
            requireValid(reFind("^custom-[1-9][0-9]{0,9}$", key) GT 0);
            title = "Cartão personalizado " & listLast(key, "-");
        } else {
            requireValid(listFind(variables.catalogKeys, key) && isInstanceOf(arguments.raw.title, "java.lang.String")
                && len(trim(arguments.raw.title)) GT 0 && len(arguments.raw.title) LTE 240);
            title = trim(arguments.raw.title);
        }
        var priority = "Sem prioridade";
        if (isNull(arguments.raw.priority)) {
            requireValid(custom);
        } else {
            requireValid(isInstanceOf(arguments.raw.priority, "java.lang.String") && listFind("high,medium,low", arguments.raw.priority));
            priority = variables.priorities[arguments.raw.priority];
        }
        return {key=key, title=title, priority=priority, saved=compare(arguments.raw.status_source, "saved") EQ 0};
    }

    private numeric function integerValue(required any value) {
        requireValid(isInstanceOf(arguments.value, "java.lang.Number") && arguments.value GTE 0
            && arguments.value LTE 9007199254740991 && fix(arguments.value) EQ arguments.value);
        return arguments.value;
    }

    private void function requireValid(required boolean valid) {
        if (!arguments.valid) throw(type="GoRunners.InvalidAdminBacklog");
    }
}
