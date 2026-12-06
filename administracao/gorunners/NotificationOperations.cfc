component output=false {
    public any function init(required any api) {
        variables.api = arguments.api;
        variables.day = createObject("java", "java.time.LocalDate");
        variables.instant = createObject("java", "java.time.Instant");
        var formatter = createObject("java", "java.time.format.DateTimeFormatter");
        variables.shortDate = formatter.ofPattern("dd/MM");
        variables.fullDate = formatter.ofPattern("dd/MM/yyyy HH:mm")
            .withZone(createObject("java", "java.time.ZoneId").of("America/Sao_Paulo"));
        variables.channels = {inapp="No aplicativo", push="Push", email="E-mail"};
        return this;
    }

    public struct function load() {
        var unavailable = {status="unavailable"};
        try {
            if (!variables.api.enabled()) return unavailable;
            var response = variables.api.call("GET", "/admin/operations/notifications");
            requireValid(countValue(response.period_days) EQ 30 && arrayLen(response.daily) EQ 30);
            var result = {
                status="ready", daily=[], channels=[], nextAt="", nextLabel="",
                metrics=[
                    {label="Campanhas criadas", value=countValue(response.campaigns.created)},
                    {label="Campanhas processadas", value=countValue(response.campaigns.sent)},
                    {label="Campanhas criadas com falha registrada", value=countValue(response.campaigns.failed)}
                ],
                queue=[
                    {label="Agendadas", value=countValue(response.queue.scheduled)},
                    {label="Em processamento", value=countValue(response.queue.sending)},
                    {label="Agendadas com atraso", value=countValue(response.queue.overdue)}
                ]
            };
            if (!isNull(response.queue.next_scheduled_at)) {
                var nextSchedule = variables.instant.parse(response.queue.next_scheduled_at);
                result.nextAt = nextSchedule.toString();
                result.nextLabel = variables.fullDate.format(nextSchedule);
            }
            var previous = "";
            for (var row in response.daily) {
                var dayPoint = variables.day.parse(row.day);
                requireValid(compare(dayPoint.toString(), row.day) EQ 0);
                if (isObject(previous)) requireValid(previous.plusDays(javaCast("long", 1)).equals(dayPoint));
                previous = dayPoint;
                arrayAppend(result.daily, {day=row.day, label=dayPoint.format(variables.shortDate),
                    created=countValue(row.created), sent=countValue(row.sent)});
            }
            var seen = {};
            for (var channel in response.channels) {
                requireValid(listFind("inapp,push,email", channel.channel) && !structKeyExists(seen, channel.channel));
                seen[channel.channel] = true;
                arrayAppend(result.channels, {label=variables.channels[channel.channel],
                    sent=countValue(channel.campaigns_sent), recipients=countValue(channel.recipients_targeted)});
            }
            return result;
        } catch (any invalidResponse) {
            return unavailable;
        }
    }

    private numeric function countValue(required any value) {
        requireValid(isInstanceOf(arguments.value, "java.lang.Number") && arguments.value GTE 0
            && arguments.value LTE 9007199254740991 && fix(arguments.value) EQ arguments.value);
        return arguments.value;
    }

    private void function requireValid(required boolean condition) {
        if (!arguments.condition) throw(type="GoRunners.InvalidNotificationOperations", message="Histórico de notificações inválido.");
    }
}
