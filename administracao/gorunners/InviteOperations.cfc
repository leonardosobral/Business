component output=false {
    public any function init(required any api) {
        variables.api = arguments.api;
        variables.dateFormat = createObject("java", "java.time.format.DateTimeFormatter").ofPattern("dd/MM/yyyy HH:mm")
            .withZone(createObject("java", "java.time.ZoneId").of("America/Sao_Paulo"));
        variables.instant = createObject("java", "java.time.Instant");
        return this;
    }

    public struct function load() {
        try {
            if (!variables.api.enabled()) return {status="unavailable"};
            var response = variables.api.call("GET", "/admin/people/invites-waitlist");
            return {
                status="ready",
                invites=readInvites(response.invites),
                metrics=readMetrics(response.waitlist.metrics),
                cycle=readCycle(response.waitlist.cycle ?: {})
            };
        } catch (any unavailable) {
            return {status="unavailable"};
        }
    }

    private array function readInvites(required array rows) {
        var invites = [];
        var seen = {};
        var origins = {admin="Criados por administradores", waitlist="Gerados pela lista de espera"};
        for (var row in arguments.rows) {
            var origin = row.origin;
            requireValid(listFind("admin,waitlist", origin) && !structKeyExists(seen, origin));
            seen[origin] = true;
            var totals = {
                origin=origins[origin], total=countValue(row.total),
                active=countValue(row.active), expired=countValue(row.expired),
                exhausted=countValue(row.exhausted), revoked=countValue(row.revoked),
                used=countValue(row.used_count), available=countValue(row.available_quota)
            };
            requireValid(totals.total EQ totals.active + totals.expired + totals.exhausted + totals.revoked);
            arrayAppend(invites, totals);
        }
        return invites;
    }

    private struct function readMetrics(required struct raw) {
        var conversion = numberValue(arguments.raw.conversion_rate_pct);
        var total = countValue(arguments.raw.total);
        var averageAvailable = !isNull(arguments.raw.avg_hours_to_signup);
        var result = {
            total=total, waiting=countValue(arguments.raw.waiting), invited=countValue(arguments.raw.invited),
            converted=countValue(arguments.raw.converted), removed=countValue(arguments.raw.removed),
            conversion=conversion, averageAvailable=averageAvailable,
            average=averageAvailable ? numberValue(arguments.raw.avg_hours_to_signup) : 0
        };
        requireValid(conversion LTE 100 && result.waiting LTE total && result.invited LTE total
            && result.converted LTE total && result.removed LTE total);
        return result;
    }

    private struct function readCycle(required struct cycle) {
        if (structIsEmpty(arguments.cycle)) return {};
        var interval = countValue(arguments.cycle.interval_minutes);
        requireValid(interval GT 0);
        var result = {interval=interval, nextAt="", nextLabel=""};
        if (!isNull(arguments.cycle.next_at)) {
            var instant = variables.instant.parse(arguments.cycle.next_at);
            result.nextAt = instant.toString();
            result.nextLabel = variables.dateFormat.format(instant);
        }
        return result;
    }

    private numeric function numberValue(required any value) {
        requireValid(isInstanceOf(arguments.value, "java.lang.Number") && arguments.value GTE 0
            && arguments.value LTE 9007199254740991);
        return arguments.value;
    }

    private numeric function countValue(required any value) {
        var number = numberValue(arguments.value);
        requireValid(fix(number) EQ number);
        return number;
    }

    private void function requireValid(required boolean condition) {
        if (!arguments.condition) throw(type="GoRunners.InvalidInviteOperations", message="Indicadores de convites inválidos.");
    }
}
