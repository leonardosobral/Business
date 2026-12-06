component output=false {
    public any function init(required any api) {
        variables.api = arguments.api;
        variables.day = createObject("java","java.time.LocalDate");
        variables.label = createObject("java","java.time.format.DateTimeFormatter").ofPattern("dd/MM");
        variables.types = {bug="Problema",suggestion="Sugestão",other="Outro"};
        variables.states = [
            {key="open",label="Abertos"},{key="in_progress",label="Em andamento"},
            {key="resolved",label="Resolvidos"},{key="closed",label="Encerrados"}
        ];
        return this;
    }

    public struct function load() {
        var unavailable = {status="unavailable"};
        try {
            if (!variables.api.enabled()) return unavailable;
            var data = variables.api.call("GET","/admin/operations/feedbacks");
            requireValid(countValue(data.period_days) EQ 30 && arrayLen(data.daily) EQ 30 && arrayLen(data.by_type) EQ 3);
            var result = {status="ready",total=countValue(data.total),states=[],types=[],daily=[]};
            for (var state in variables.states) {
                arrayAppend(result.states,{label=state.label,count=countValue(data.by_status[state.key])});
            }
            var typeTotals = {};
            for (var item in data.by_type) {
                var kind = item.type;
                requireValid(listFind("bug,suggestion,other",kind) && !structKeyExists(typeTotals,kind));
                var group = {type=variables.types[kind],total=countValue(item.total),counts=[]};
                var subtotal = 0;
                for (state in variables.states) {
                    var stateCount = countValue(item[state.key]);
                    arrayAppend(group.counts,stateCount);
                    subtotal += stateCount;
                }
                requireValid(subtotal EQ group.total);
                typeTotals[kind] = subtotal;
                arrayAppend(result.types,group);
            }
            var previous = "";
            var submitted = 0;
            for (var row in data.daily) {
                var point = variables.day.parse(row.day);
                requireValid(compare(row.day,point.toString()) EQ 0);
                if (isObject(previous)) requireValid(previous.plusDays(javaCast("long",1)).equals(point));
                previous = point;
                var dailyCount = countValue(row.submitted);
                submitted += dailyCount;
                arrayAppend(result.daily,{day=row.day,label=point.format(variables.label),count=dailyCount});
            }
            requireValid(submitted EQ result.total);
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
        if (!arguments.condition) throw(type="GoRunners.InvalidFeedbackOverview",message="Dados de feedback inválidos.");
    }
}
