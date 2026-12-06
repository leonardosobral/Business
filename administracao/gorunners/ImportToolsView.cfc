component output=false {
    public any function init(required any transport) {
        variables.transport=arguments.transport;
        variables.instant=createObject("java","java.time.Instant");
        variables.dateFormat=createObject("java","java.time.format.DateTimeFormatter").ofPattern("dd/MM/yyyy HH:mm")
            .withZone(createObject("java","java.time.ZoneId").of("America/Sao_Paulo"));
        return this;
    }

    public struct function load(any period="30", struct actor={}) {
        var days=isSimpleValue(arguments.period) && listFind("7,30,90",arguments.period) ? val(arguments.period) : 30;
        var unavailable={status="unavailable",days=days};
        if (structIsEmpty(arguments.actor)) return {status="forbidden",days=days};
        try {
            var response=variables.transport.adminImportTools(days,arguments.actor);
            if (response.status EQ "forbidden") return {status="forbidden",days=days};
            if (response.status NEQ "ready") return unavailable;
            var data=response.data;
            requireValid(countValue(data.days) EQ days);
            var scheduler=data.geo;
            var interval=numberValue(scheduler.interval_hours);
            requireValid(interval GT 0);
            return {
                status="ready",days=days,updated=dateView(data.generated_at),
                backfill=[
                    {label="Atletas na consulta",value=countValue(data.backfill.affected_users)},
                    {label="Atividades distintas no RunnerHub",value=countValue(data.backfill.runnerhub_activities)},
                    {label="Processadas",value=countValue(data.backfill.processed)},
                    {label="Com GPS disponível",value=countValue(data.backfill.with_gps)},
                    {label="Com GPS elegíveis para processamento",value=countValue(data.backfill.eligible_unprocessed)}
                ],
                history=[
                    {label="Processadas no histórico",value=countValue(data.history.processed)},
                    {label="Marcadas para reimportação",value=countValue(data.history.needs_reimport)}
                ],
                geography=[
                    {label="Territórios",value=countValue(scheduler.total_territories)},
                    {label="Resolvidos",value=countValue(scheduler.resolved)},
                    {label="Pendentes",value=countValue(scheduler.pending)}
                ],
                running=booleanValue(scheduler.running),enabled=booleanValue(scheduler.enabled),interval=interval,
                last=dateView(scheduler.last_run_at ?: ""),next=dateView(scheduler.next_run_at ?: ""),
                lastResolved=isNull(scheduler.last_resolved) ? "" : countValue(scheduler.last_resolved),
                lastSkipped=isNull(scheduler.last_skipped) ? "" : countValue(scheduler.last_skipped),
                hasError=booleanValue(scheduler.has_error)
            };
        } catch (any invalidResponse) {
            return unavailable;
        }
    }

    private struct function dateView(required any value) {
        if (!len(arguments.value)) return {iso="",label=""};
        var stamp=variables.instant.parse(arguments.value);
        return {iso=stamp.toString(),label=variables.dateFormat.format(stamp)};
    }

    private boolean function booleanValue(required any value) {
        requireValid(isInstanceOf(arguments.value,"java.lang.Boolean"));
        return arguments.value;
    }

    private numeric function countValue(required any value) {
        var count=numberValue(arguments.value);
        requireValid(fix(count) EQ count);
        return count;
    }

    private numeric function numberValue(required any value) {
        requireValid(isInstanceOf(arguments.value,"java.lang.Number") && arguments.value GTE 0 && arguments.value LTE 9007199254740991);
        return arguments.value;
    }

    private void function requireValid(required boolean condition) {
        if (!arguments.condition) throw(type="GoRunners.InvalidImportTools",message="Dados de importação inválidos.");
    }
}
