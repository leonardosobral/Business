component output=false {
    public any function init(required any api) {
        variables.api = arguments.api;
        return this;
    }

    public struct function load(any period=30) {
        var days = isSimpleValue(arguments.period) && listFind("7,30,90,365", arguments.period) ? val(arguments.period) : 30;
        try {
            if (!variables.api.enabled()) return {status="unavailable", days=days};
            var response = variables.api.call("GET", "/admin/devices?days=" & days);
            if (countValue(response.period_days) NEQ days) return {status="unavailable", days=days};
            return {status="ready", days=days,
                logins=countValue(response.total.logins), users=countValue(response.total.users),
                groups=[
                    {title="Sistemas operacionais", rows=groupRows(response.by_os, "os")},
                    {title="Tipos de dispositivo", rows=groupRows(response.by_device_type, "device_type")},
                    {title="Navegadores", rows=groupRows(response.by_browser, "browser")}
                ], nativeApps=nativeApps(response.native_apps ?: "")};
        } catch (any unavailable) {
            return {status="unavailable", days=days};
        }
    }

    private numeric function countValue(required any value) {
        if (!isSimpleValue(arguments.value) || !reFind("^[0-9]{1,16}$", toString(arguments.value)) || arguments.value GT 9007199254740991) {
            throw(type="GoRunners.InvalidDeviceAnalytics");
        }
        return val(arguments.value);
    }

    private array function groupRows(required array rows, required string labelKey) {
        if (arrayLen(arguments.rows) GT 100) throw(type="GoRunners.InvalidDeviceAnalytics");
        var names = {desktop="Computador", mobile="Celular", tablet="Tablet", other="Outros"};
        var result = [];
        for (var row in arguments.rows) {
            var label = row[arguments.labelKey] ?: "";
            if (!isSimpleValue(label) || len(label) GT 80) throw(type="GoRunners.InvalidDeviceAnalytics");
            label = trim(label);
            if (len(label)) {
                if (structKeyExists(names,label)) label = names[label];
            } else {
                label = "Não identificado";
            }
            arrayAppend(result, {label=label, logins=countValue(row.logins), users=countValue(row.users)});
        }
        return result;
    }

    private struct function nativeApps(required any payload) {
        try {
            if (!isArray(arguments.payload.by_platform) || arrayLen(arguments.payload.by_platform) GT 2) {
                throw(type="GoRunners.InvalidDeviceAnalytics");
            }
            var result = {users=countValue(arguments.payload.users), platforms=[]};
            var format = createObject("java","java.time.format.DateTimeFormatter").ofPattern("dd/MM/yyyy HH:mm")
                .withZone(createObject("java","java.time.ZoneId").of("America/Sao_Paulo"));
            for (var platform in arguments.payload.by_platform) {
                if (!listFind("android,ios", platform.platform)) throw(type="GoRunners.InvalidDeviceAnalytics");
                var users = countValue(platform.users);
                var lastSeen = "";
                if (users GTE 5 && len(platform.last_seen_at ?: "")) {
                    lastSeen = format.format(createObject("java","java.time.Instant").parse(platform.last_seen_at));
                }
                arrayAppend(result.platforms, {label=platform.platform EQ "ios" ? "iOS" : "Android", users=users, lastSeen=lastSeen});
            }
            return result;
        } catch (any invalidApps) {
            return {};
        }
    }
}
