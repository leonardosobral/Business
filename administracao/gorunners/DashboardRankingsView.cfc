component output=false {
    public any function init(required any transport) {
        variables.transport = arguments.transport;
        variables.instant = createObject("java", "java.time.Instant");
        variables.dateFormat = createObject("java", "java.time.format.DateTimeFormatter").ofPattern("dd/MM/yyyy HH:mm")
            .withZone(createObject("java", "java.time.ZoneId").of("America/Sao_Paulo"));
        return this;
    }

    public struct function load(required struct actor) {
        if (structIsEmpty(arguments.actor)) return {status="forbidden"};
        try {
            var response = variables.transport.dashboardRankings(arguments.actor);
            if ((response.status ?: "") EQ "forbidden") return {status="forbidden"};
            if ((response.status ?: "") NEQ "ready") return {status="unavailable"};
            var data = response.data;
            requireValid(isInstanceOf(data.generated_at, "java.lang.String"));
            var generated = variables.instant.parse(data.generated_at);
            return {
                status="ready",
                generated={iso=generated.toString(), label=variables.dateFormat.format(generated)},
                territories=readRanking(data.top_territories, "hex_count", "Áreas"),
                distance=readRanking(data.top_distance, "distance_km", "Distância (km)")
            };
        } catch (any unavailable) {
            return {status="unavailable"};
        }
    }

    private struct function readRanking(required array source, required string metric, required string label) {
        requireValid(arrayLen(arguments.source) LTE 5);
        var result = {rows=[], chart={"type":"bar", "indexAxis":"y", "labels":[],
            "datasets":[{"label":arguments.label, "data":[]}]}};
        var seen = [];
        var previous = 9007199254740991;
        for (var index=1; index LTE arrayLen(arguments.source); index++) {
            var raw = arguments.source[index];
            var value = integerValue(raw[arguments.metric]);
            requireValid(integerValue(raw.position) EQ index && value LTE previous && (arguments.metric NEQ "hex_count" || value GT 0)
                && isInstanceOf(raw.username, "java.lang.String") && reFind("^[A-Za-z0-9_]{3,20}$", raw.username)
                && !arrayFind(seen, raw.username));
            var handle = "@" & raw.username;
            arrayAppend(seen, raw.username);
            previous = value;
            arrayAppend(result.rows, {position=index, handle=handle, value=value});
            arrayAppend(result.chart.labels, handle);
            arrayAppend(result.chart.datasets[1].data, value);
        }
        return result;
    }

    private numeric function integerValue(required any value) {
        requireValid(isInstanceOf(arguments.value, "java.lang.Number") && arguments.value GTE 0
            && arguments.value LTE 9007199254740991 && fix(arguments.value) EQ arguments.value);
        return arguments.value;
    }

    private void function requireValid(required boolean valid) {
        if (!arguments.valid) throw(type="GoRunners.InvalidDashboardRankings");
    }
}
