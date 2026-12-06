component output=false {
    public any function init(required any api) {
        variables.api=arguments.api;
        variables.day=createObject("java","java.time.LocalDate");
        variables.dayLabel=createObject("java","java.time.format.DateTimeFormatter").ofPattern("dd/MM");
        variables.categories=[
            {key="activity_moderation",label="Moderação de atividades"}, {key="people",label="Pessoas"},
            {key="competitions",label="Competições"}, {key="operations",label="Operação"},
            {key="configuration",label="Configuração"}, {key="other",label="Outros"}
        ];
        return this;
    }

    public struct function load() {
        var unavailable={status="unavailable"};
        try {
            if (!variables.api.enabled()) return unavailable;
            var data=variables.api.call("GET","/admin/system/logs");
            requireValid(countValue(data.period_days) EQ 30 && arrayLen(data.daily) EQ 30);
            var result={status="ready",total=countValue(data.total),categories=[],daily=[]};
            var categoryTotal=0;
            for (var category in variables.categories) {
                var events=countValue(data.by_category[category.key]);
                categoryTotal+=events;
                arrayAppend(result.categories,{label=category.label,events=events});
            }
            var dailyTotal=0;
            var previous="";
            for (var row in data.daily) {
                var point=variables.day.parse(row.day);
                requireValid(compare(row.day,point.toString()) EQ 0);
                if (isObject(previous)) requireValid(previous.plusDays(javaCast("long",1)).equals(point));
                previous=point;
                var dailyEvents=countValue(row.events);
                dailyTotal+=dailyEvents;
                arrayAppend(result.daily,{day=row.day,label=point.format(variables.dayLabel),events=dailyEvents});
            }
            requireValid(result.total EQ categoryTotal && result.total EQ dailyTotal);
            return result;
        } catch (any invalidResponse) {
            return unavailable;
        }
    }

    private numeric function countValue(required any value) {
        requireValid(isInstanceOf(arguments.value,"java.lang.Number") && arguments.value GTE 0
            && arguments.value LTE 9007199254740991 && fix(arguments.value) EQ arguments.value);
        return arguments.value;
    }

    private void function requireValid(required boolean condition) {
        if (!arguments.condition) throw(type="GoRunners.InvalidSystemLogs",message="Resumo de registros inválido.");
    }
}
