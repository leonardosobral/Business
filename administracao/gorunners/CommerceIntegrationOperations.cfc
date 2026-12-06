component output=false {
    public any function init(required any api) {
        variables.api = arguments.api;
        variables.instant = createObject("java", "java.time.Instant");
        variables.localDate = createObject("java", "java.time.LocalDate");
        var formatter = createObject("java", "java.time.format.DateTimeFormatter");
        variables.lastUseFormat = formatter.ofPattern("dd/MM/yyyy HH:mm")
            .withZone(createObject("java", "java.time.ZoneId").of("America/Sao_Paulo"));
        variables.dayFormat = formatter.ofPattern("dd/MM/yyyy");
        variables.chartDayFormat = formatter.ofPattern("dd/MM");
        return this;
    }

    public struct function load(any days="30") {
        var selectedDays = isSimpleValue(arguments.days) && listFind("7,30,90", arguments.days) ? val(arguments.days) : 30;
        var result = {state="unavailable", days=selectedDays};
        try {
            if (!variables.api.enabled()) {
                result.state = "unconfigured";
                return result;
            }
            var response = variables.api.call("GET", "/admin/commerce/integration?days=" & selectedDays);
            result.key = readKey(response.key);
            result.deliveries = readDeliveries(response.deliveries, selectedDays);
            result.state = "ready";
        } catch (any unavailable) {}
        return result;
    }

    private struct function readKey(required struct data) {
        requireValid(isInstanceOf(arguments.data.environment, "java.lang.String") && listFind("live,test", arguments.data.environment)
            && isInstanceOf(arguments.data.active, "java.lang.Boolean") && arguments.data.active
            && isInstanceOf(arguments.data.webhook_configured, "java.lang.Boolean") && isArray(arguments.data.scopes));
        var result = {environment=arguments.data.environment EQ "live" ? "Produção" : "Teste",
            webhookConfigured=arguments.data.webhook_configured, scopes=[], lastUsed={}};
        for (var scopeKey in arguments.data.scopes) {
            requireValid(isInstanceOf(scopeKey, "java.lang.String") && len(scopeKey) LTE 100
                && reFind("^[a-z][a-z0-9-]*(?::[a-z][a-z0-9-]*){1,3}$", scopeKey));
            arrayAppend(result.scopes, scopeKey);
        }
        if (!isNull(arguments.data.last_used_at)) {
            var lastUsed = variables.instant.parse(arguments.data.last_used_at);
            result.lastUsed = {iso=lastUsed.toString(), label=variables.lastUseFormat.format(lastUsed)};
        }
        return result;
    }

    private struct function readDeliveries(required struct data, required numeric days) {
        requireValid(integerValue(arguments.data.period_days) EQ arguments.days
            && isArray(arguments.data.daily) && arrayLen(arguments.data.daily) EQ arguments.days);
        var counts = statusCounts(arguments.data);
        var total = integerValue(arguments.data.total);
        requireValid(total EQ counts.pending + counts.delivered + counts.failed);
        var queue = {pending=integerValue(arguments.data.queue.pending), due=integerValue(arguments.data.queue.due_now)};
        requireValid(queue.due LTE queue.pending);
        var daily = [];
        var chart = {"type":"line","labels":[],"datasets":[
            {"label":"Pendentes","data":[]}, {"label":"Entregues","data":[]}, {"label":"Falhas","data":[]}
        ]};
        var sum = {pending=0, delivered=0, failed=0};
        var previous = "";
        for (var row in arguments.data.daily) {
            requireValid(isInstanceOf(row.day, "java.lang.String") && reFind("^[0-9]{4}-[0-9]{2}-[0-9]{2}$", row.day));
            var day = variables.localDate.parse(row.day);
            requireValid(!len(previous) || compare(day.minusDays(javaCast("long", 1)).toString(), previous) EQ 0);
            var dayCounts = statusCounts(row);
            dayCounts.day = day.toString();
            dayCounts.label = variables.dayFormat.format(day);
            arrayAppend(daily, dayCounts);
            arrayAppend(chart.labels, variables.chartDayFormat.format(day));
            arrayAppend(chart.datasets[1].data, dayCounts.pending);
            arrayAppend(chart.datasets[2].data, dayCounts.delivered);
            arrayAppend(chart.datasets[3].data, dayCounts.failed);
            sum.pending += dayCounts.pending;
            sum.delivered += dayCounts.delivered;
            sum.failed += dayCounts.failed;
            previous = dayCounts.day;
        }
        requireValid(sum.pending EQ counts.pending && sum.delivered EQ counts.delivered && sum.failed EQ counts.failed);
        return {total=total, counts=counts, daily=daily, queue=queue, chart=chart};
    }

    private struct function statusCounts(required struct data) {
        return {pending=integerValue(arguments.data.pending), delivered=integerValue(arguments.data.delivered),
            failed=integerValue(arguments.data.failed)};
    }

    private numeric function integerValue(required any value) {
        requireValid(isInstanceOf(arguments.value, "java.lang.Number") && arguments.value GTE 0
            && arguments.value LTE 9007199254740991 && fix(arguments.value) EQ arguments.value);
        return arguments.value;
    }

    private void function requireValid(required boolean valid) {
        if (!arguments.valid) throw(type="GoRunners.InvalidIntegrationOperations");
    }
}
