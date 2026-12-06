component output=false {
    public any function init(required any api) {
        variables.api = arguments.api;
        return this;
    }

    public struct function load() {
        try {
            if (!variables.api.reportsReady()) return {status="unconfigured"};
            var payload = variables.api.call("GET", "/analytics/audience");
            return {status="ready", data=readReport(payload)};
        } catch (any unavailable) {
            return {status="unavailable"};
        }
    }

    private void function check(required boolean valid) {
        if (!arguments.valid) throw(type="GoRunners.InvalidAudience", message="Resposta de audiência inválida.");
    }

    private numeric function numberField(required struct row, required string field, boolean whole=true) {
        var value = arguments.row[arguments.field];
        check(isNumeric(value) && value GTE 0 && (!arguments.whole || fix(value) EQ value));
        return value;
    }

    private numeric function percentage(required struct row) {
        var pct = numberField(arguments.row, "pct", false);
        check(pct LTE 100);
        return pct;
    }

    private string function rowName(required struct row) {
        check(isSimpleValue(arguments.row.name) && len(trim(arguments.row.name)) GT 0);
        return arguments.row.name;
    }

    private struct function readReport(required struct payload) {
        var period = arguments.payload.period;
        var instant = createObject("java", "java.time.Instant");
        check(instant.parse(period.from).isBefore(instant.parse(period.to)));
        var data = {period={from=period.from, to=period.to}, cities=[], monthly=[], platforms=[], run_hours=[]};
        for (var key in ["dau", "wau", "mau", "active_runners", "runs", "areas_conquered", "km"]) {
            data[key] = numberField(arguments.payload, key, key NEQ "km");
        }
        for (key in ["cities", "monthly", "platforms", "run_hours"]) check(isArray(arguments.payload[key]));

        for (var city in arguments.payload.cities) {
            var count = city.users;
            if (compare(count, "<5") NEQ 0) {
                count = numberField(city, "users");
                if (count GT 0 && count LT 5) count = "<5";
            }
            var state = city.state ?: "";
            check(isSimpleValue(state));
            arrayAppend(data.cities, {name=rowName(city), state=state, users=count});
        }
        for (var platform in arguments.payload.platforms) {
            arrayAppend(data.platforms, {name=rowName(platform), pct=percentage(platform)});
        }
        for (var hourRow in arguments.payload.run_hours) {
            var hourValue = numberField(hourRow, "hour");
            check(hourValue LT 24);
            arrayAppend(data.run_hours, {hour=hourValue, pct=percentage(hourRow)});
        }
        for (var monthRow in arguments.payload.monthly) {
            check(reFind("^[0-9]{4}-(0[1-9]|1[0-2])$", monthRow.month) GT 0);
            arrayAppend(data.monthly, {
                month=monthRow.month,
                active_runners=numberField(monthRow, "active_runners"),
                runs=numberField(monthRow, "runs"),
                km=numberField(monthRow, "km", false)
            });
        }
        return data;
    }
}
