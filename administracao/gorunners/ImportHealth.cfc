component output=false {
    public any function init(required any api) {
        variables.api = arguments.api;
        variables.localTime = createObject("java","java.time.format.DateTimeFormatter").ofPattern("dd/MM/yyyy HH:mm")
            .withZone(createObject("java","java.time.ZoneId").of("America/Sao_Paulo"));
        return this;
    }

    public struct function load() {
        try {
            if (!variables.api.enabled()) return {status="unavailable"};
            var payload = variables.api.call("GET", "/admin/imports/health");
            return {status="ready", generatedAt=dateLabel(payload.generated_at),
                weekly=weekly(payload.weekly), orphans=counts(payload.orphans,"lookback_days,total,with_gps,users"),
                queue=counts(payload.queue,"pending,processing,failed_30d"), oldestPending=dateLabel(payload.queue.oldest_pending ?: ""),
                timing=queueTiming(payload.queue.timing_by_priority ?: []), lag=latency(payload.lag_7d ?: {}),
                apiLatency=apiLatency(payload.api_latency ?: {}), polling=polling(payload.polling)};
        } catch (any unavailable) {
            return {status="unavailable"};
        }
    }

    private numeric function countValue(required any value) {
        if (!isSimpleValue(arguments.value) || !reFind("^[0-9]{1,16}$", toString(arguments.value)) || arguments.value GT 9007199254740991) {
            throw(type="GoRunners.InvalidImportHealth");
        }
        return val(arguments.value);
    }

    private struct function counts(required struct source, required string keys) {
        var result = {};
        for (var key in listToArray(arguments.keys)) result[key]=countValue(arguments.source[key]);
        return result;
    }

    private string function dateLabel(required any value) {
        if (!isSimpleValue(arguments.value) || !len(arguments.value)) return "";
        return variables.localTime.format(createObject("java","java.time.Instant").parse(arguments.value));
    }

    private string function weekLabel(required any value) {
        if (!isSimpleValue(arguments.value) || !reFind("^[0-9]{4}-[0-9]{2}-[0-9]{2}$", arguments.value)) {
            throw(type="GoRunners.InvalidImportHealth");
        }
        return mid(arguments.value,9,2) & "/" & mid(arguments.value,6,2) & "/" & left(arguments.value,4);
    }

    private struct function weekly(required struct raw) {
        if (arrayLen(arguments.raw.processed) GT 8 || arrayLen(arguments.raw.by_source) GT 240) {
            throw(type="GoRunners.InvalidImportHealth");
        }
        var result = {processed=[], bySource=[]};
        for (var row in arguments.raw.processed) {
            var count=countValue(row.n);
            arrayAppend(result.processed,{week=weekLabel(row.week), count=count});
        }
        for (var row in arguments.raw.by_source) {
            var source = row.source ?: "Não identificada";
            if (!isSimpleValue(source) || len(source) GT 80) throw(type="GoRunners.InvalidImportHealth");
            arrayAppend(result.bySource,{week=weekLabel(row.week), source=source, count=countValue(row.n)});
        }
        return result;
    }

    private array function queueTiming(required array rows) {
        if (arrayLen(arguments.rows) GT 2) throw(type="GoRunners.InvalidImportHealth");
        var output = [];
        for (var row in arguments.rows) {
            if (!listFind("high,backfill", row.priority)) throw(type="GoRunners.InvalidImportHealth");
            var countsRow=counts(row,"expired,completed_1h,skipped_1h");
            countsRow.label=row.priority EQ "high" ? "Alta prioridade" : "Reprocessamento";
            countsRow.oldestPending=dateLabel(row.oldest_pending ?: "");
            countsRow.oldestProcessing=dateLabel(row.oldest_processing ?: "");
            arrayAppend(output,countsRow);
        }
        return output;
    }

    private string function duration(required any value) {
        if (!isNumeric(arguments.value) || arguments.value LT 0 || arguments.value GT 315360000) return "";
        if (arguments.value LT 60) return round(arguments.value) & " s";
        if (arguments.value LT 3600) return round(arguments.value / 60) & " min";
        if (arguments.value LT 86400) return lsNumberFormat(arguments.value / 3600, "0.0", "pt_BR") & " h";
        return lsNumberFormat(arguments.value / 86400, "0.0", "pt_BR") & " dias";
    }

    private struct function latency(required struct raw) {
        return {p50=structKeyExists(arguments.raw,"p50") && NOT isNull(arguments.raw.p50) ? duration(arguments.raw.p50) : "",
            p95=structKeyExists(arguments.raw,"p95") && NOT isNull(arguments.raw.p95) ? duration(arguments.raw.p95) : "",
            n=countValue(arguments.raw.n ?: 0)};
    }

    private struct function apiLatency(required struct raw) {
        return {p95=structKeyExists(arguments.raw,"p95_ms") && NOT isNull(arguments.raw.p95_ms) ? (countValue(arguments.raw.p95_ms) & " ms") : "",
            requests=countValue(arguments.raw.requests ?: 0)};
    }

    private struct function polling(required struct raw) {
        var result = {enabled=compare(serializeJSON(arguments.raw.enabled),"true") EQ 0, interval=countValue(arguments.raw.intervalMinutes),
            nextRun=dateLabel(arguments.raw.nextRun ?: ""), runs=[]};
        if (!isArray(arguments.raw.recent_db_runs) || arrayLen(arguments.raw.recent_db_runs) GT 10) {
            throw(type="GoRunners.InvalidImportHealth");
        }
        for (var row in arguments.raw.recent_db_runs) {
            var run = counts(row,"queued,found");
            run.at=dateLabel(row.run_at);
            run.duration=duration(countValue(row.duration_ms) / 1000);
            arrayAppend(result.runs,run);
        }
        return result;
    }
}
