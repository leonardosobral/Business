component output=false {
    public any function init(required any transport) {
        variables.transport = arguments.transport;
        variables.localDate = createObject("java", "java.time.LocalDate");
        variables.instant = createObject("java", "java.time.Instant");
        variables.dateFormat = createObject("java", "java.time.format.DateTimeFormatter").ofPattern("dd/MM/yyyy HH:mm:ss")
            .withZone(createObject("java", "java.time.ZoneId").of("America/Sao_Paulo"));
        variables.queryFields = ["action_type", "actor_role", "before_id", "event_id", "from", "outcome", "to"];
        variables.options = {
            action_type=[
                {key="club_mechanics", label="Mecânicas de clubes"}, {key="feature_gate", label="Permissões por nível"},
                {key="people", label="Pessoas"}, {key="settings", label="Configurações"}, {key="moderation", label="Moderação"},
                {key="commerce", label="Comercial"}, {key="system_operation", label="Operação do sistema"}, {key="other", label="Outra ação"}
            ],
            actor_role=[
                {key="super_admin", label="Superadministrador"}, {key="admin", label="Administrador"}, {key="system", label="Sistema"},
                {key="api", label="API"}, {key="widget", label="Widget"}, {key="other", label="Outro papel"}
            ],
            outcome=[
                {key="denied", label="Negada"}, {key="executed", label="Executada"},
                {key="failed", label="Falha"}, {key="recorded", label="Registrada"}
            ],
            target_type=[
                {key="user", label="Usuário"}, {key="activity", label="Atividade"}, {key="competition", label="Competição"},
                {key="challenge", label="Desafio"}, {key="club", label="Clube"}, {key="feature", label="Recurso"},
                {key="setting", label="Configuração"}, {key="order", label="Pedido"}, {key="integration", label="Integração"},
                {key="other", label="Outro alvo"}
            ]
        };
        return this;
    }

    public struct function filterOptions() {
        return {action_type=duplicate(variables.options.action_type), actor_role=duplicate(variables.options.actor_role),
            outcome=duplicate(variables.options.outcome)};
    }

    public struct function load(required struct query, required struct actor) {
        var result = {status="unavailable", filters={}, canonicalQuery=""};
        if (structIsEmpty(arguments.actor)) return {status="forbidden", filters={}, canonicalQuery=""};
        try {
            result.filters = readFilters(arguments.query);
            result.canonicalQuery = canonicalQuery(result.filters);
        } catch (any invalidFilter) {
            result.status = "invalid";
            return result;
        }
        try {
            var response = variables.transport.auditEntries(result.canonicalQuery, arguments.actor);
            var status = response.status ?: "";
            if (listFind("forbidden,invalid,unavailable", status)) {
                result.status = status;
                return result;
            }
            if (compare(status, "ready") NEQ 0) return result;
            var page = readPage(response.data, result.filters);
            result.status = "ready";
            result.rows = page.rows;
            result.hasMore = page.hasMore;
            result.nextQuery = "";
            var firstPage = duplicate(result.filters);
            firstPage.before_id = "";
            result.firstQuery = canonicalQuery(firstPage);
            if (page.hasMore) {
                firstPage.before_id = page.cursor;
                result.nextQuery = canonicalQuery(firstPage);
            }
        } catch (any unavailable) {
            result.status = "unavailable";
        }
        return result;
    }

    private struct function readFilters(required struct raw) {
        var filters = {};
        for (var field in variables.queryFields) {
            var input = arguments.raw[field] ?: "";
            requireValid(isSimpleValue(input));
            var value = trim(input);
            if (len(value)) {
                if (structKeyExists(variables.options, field)) {
                    optionLabel(field, value);
                } else if (listFind("event_id,before_id", field)) {
                    requireValid(validId(value));
                } else {
                    requireValid(reFind("^[0-9]{4}-[0-9]{2}-[0-9]{2}$", value) && val(left(value, 4)) GT 0);
                    requireValid(compare(variables.localDate.parse(value).toString(), value) EQ 0);
                }
            }
            filters[field] = value;
        }
        requireValid(!(len(filters.before_id) && len(filters.event_id)));
        requireValid(!(len(filters.from) && len(filters.to) && compare(filters.from, filters.to) GT 0));
        return filters;
    }

    private string function canonicalQuery(required struct filters) {
        var parts = [];
        for (var field in variables.queryFields) {
            if (len(arguments.filters[field])) arrayAppend(parts, field & "=" & arguments.filters[field]);
        }
        return arrayToList(parts, "&");
    }

    private struct function readPage(required struct data, required struct filters) {
        requireValid(isArray(arguments.data.rows) && arrayLen(arguments.data.rows) LTE 50
            && isInstanceOf(arguments.data.has_more, "java.lang.Boolean"));
        var rows = [];
        var previous = arguments.filters.before_id;
        for (var row in arguments.data.rows) {
            var id = row.event_id;
            requireValid(validId(id) && (!len(previous) || smallerId(id, previous))
                && (!len(arguments.filters.event_id) || compare(id, arguments.filters.event_id) EQ 0));
            requireValid(isInstanceOf(row.occurred_at, "java.lang.String"));
            var timestamp = variables.instant.parse(row.occurred_at);
            arrayAppend(rows, {
                id=id,
                iso=timestamp.toString(),
                occurred=variables.dateFormat.format(timestamp),
                action=optionLabel("action_type", row.action_type),
                actor=optionLabel("actor_role", row.actor_role),
                outcome=optionLabel("outcome", row.outcome),
                target=isNull(row.target_type) ? "—" : optionLabel("target_type", row.target_type)
            });
            previous = id;
        }
        var cursor = isNull(arguments.data.next_before_id) ? "" : arguments.data.next_before_id;
        if (arguments.data.has_more) {
            requireValid(arrayLen(rows) EQ 50 && !len(arguments.filters.event_id)
                && validId(cursor) && compare(rows[arrayLen(rows)].id, cursor) EQ 0);
        } else {
            requireValid(isInstanceOf(cursor, "java.lang.String") && !len(cursor));
        }
        return {rows=rows, hasMore=arguments.data.has_more, cursor=cursor};
    }

    private boolean function validId(required any id) {
        return isInstanceOf(arguments.id, "java.lang.String") && reFind("^[1-9][0-9]{0,18}$", arguments.id) GT 0
            && (len(arguments.id) LT 19 || compare(arguments.id, "9223372036854775807") LTE 0);
    }

    private boolean function smallerId(required string leftId, required string rightId) {
        return len(arguments.leftId) LT len(arguments.rightId) || (len(arguments.leftId) EQ len(arguments.rightId)
            && compare(arguments.leftId, arguments.rightId) LT 0);
    }

    private string function optionLabel(required string field, required any key) {
        if (isInstanceOf(arguments.key, "java.lang.String")) {
            for (var option in variables.options[arguments.field]) {
                if (compare(option.key, arguments.key) EQ 0) return option.label;
            }
        }
        throw(type="GoRunners.InvalidAudit");
    }

    private void function requireValid(required boolean valid) {
        if (!arguments.valid) throw(type="GoRunners.InvalidAudit");
    }
}
