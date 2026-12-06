component output=false {
    public any function init(required any transport) {
        variables.transport = arguments.transport;
        variables.dateFormat = createObject("java", "java.time.format.DateTimeFormatter").ofPattern("dd/MM/yyyy HH:mm")
            .withZone(createObject("java", "java.time.ZoneId").of("America/Sao_Paulo"));
        variables.instant = createObject("java", "java.time.Instant");
        variables.roles = {user="Usuário", admin="Administrador", super_admin="Superadministrador"};
        variables.levels = {iniciante="Iniciante", intermediario="Intermediário", avancado="Avançado", elite="Elite"};
        variables.grants = {cortesia="Cortesia", fundador="Fundador", teste="Teste", compensacao="Compensação",
            parceiro="Parceiro", rp_troca="Troca de RP"};
        return this;
    }

    public struct function load(required any rawId, required struct actor) {
        if (structIsEmpty(arguments.actor)) return {status="forbidden"};
        if (!isSimpleValue(arguments.rawId) || !reFindNoCase("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$", arguments.rawId)) {
            return {status="not_found"};
        }
        var id = lCase(arguments.rawId);
        try {
            var response = variables.transport.profile(id, arguments.actor);
            var state = response.status ?: "";
            if (listFind("not_found,forbidden,unavailable", state)) return {status=state};
            if (compare(state, "ready") NEQ 0 || compare(response.data.user.id, id) NEQ 0) return {status="unavailable"};
            var user = response.data.user;
            var stats = response.data.stats;
            return {
                status="ready",
                id=id,
                account={
                    role=label(variables.roles, user.role),
                    level=label(variables.levels, user.user_level),
                    created=displayDate(user.created_at),
                    levelExpires=optionalDate(user, "level_expires_at"),
                    accessBlocked=flag(user.access_blocked),
                    importBlocked=flag(user.import_blocked)
                },
                grant=readGrant(response.data),
                stats={
                    activities=countValue(stats.activities_total),
                    ignored=countValue(stats.activities_ignored),
                    areas=countValue(stats.hex_count),
                    strikes=countValue(stats.active_strikes),
                    lastActivity=optionalDate(stats, "last_activity_at")
                }
            };
        } catch (any unavailable) {
            return {status="unavailable"};
        }
    }

    private struct function readGrant(required struct data) {
        if (isNull(arguments.data.active_grant)) return {};
        var grant = arguments.data.active_grant;
        return {
            type=label(variables.grants, grant.grant_type),
            level=label(variables.levels, grant.level),
            starts=displayDate(grant.starts_at),
            expires=optionalDate(grant, "expires_at")
        };
    }

    private string function label(required struct labels, required any key) {
        if (!isSimpleValue(arguments.key) || !structKeyExists(arguments.labels, arguments.key)) {
            throw(type="GoRunners.InvalidPeopleProfile");
        }
        return arguments.labels[arguments.key];
    }

    private struct function optionalDate(required struct data, required string field) {
        return isNull(arguments.data[arguments.field]) ? {} : displayDate(arguments.data[arguments.field]);
    }

    private struct function displayDate(required any value) {
        if (!isInstanceOf(arguments.value, "java.lang.String")) throw(type="GoRunners.InvalidPeopleProfile");
        var date = variables.instant.parse(arguments.value);
        return {iso=date.toString(),label=variables.dateFormat.format(date)};
    }

    private boolean function flag(required any value) {
        if (!isInstanceOf(arguments.value, "java.lang.Boolean")) throw(type="GoRunners.InvalidPeopleProfile");
        return arguments.value;
    }

    private numeric function countValue(required any value) {
        if (!isInstanceOf(arguments.value, "java.lang.Number") || arguments.value LT 0 || arguments.value GT 9007199254740991
            || fix(arguments.value) NEQ arguments.value) throw(type="GoRunners.InvalidPeopleProfile");
        return arguments.value;
    }
}
