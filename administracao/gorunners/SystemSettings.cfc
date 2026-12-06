component output=false {
    public any function init(required any api) {
        variables.api = arguments.api;
        return this;
    }

    public struct function load() {
        try {
            if (!variables.api.enabled()) return {status="unavailable"};
            var response = variables.api.call("GET", "/admin/system/settings");
            var version = "";
            if (!isNull(response.app_version)) {
                if (!isInstanceOf(response.app_version, "java.lang.String") || len(response.app_version) GT 128) {
                    throw(type="GoRunners.InvalidSystemSettings");
                }
                version = trim(response.app_version);
            }
            var platform = optionalValues(response, "platform", "registration_mode", "java.lang.String");
            if (structKeyExists(platform, "registration_mode") && !listFind("invite_only,open", platform.registration_mode)) {
                throw(type="GoRunners.InvalidSystemSettings");
            }
            structAppend(platform, optionalValues(response, "platform", "is_beta", "java.lang.Boolean"));
            return {
                status="ready",
                version=version,
                platform=platform,
                invitations=optionalValues(response, "invitations", "per_user,validity_days,streak_days,max_unused", "java.lang.Number"),
                notifications=optionalValues(response, "notifications", "push_per_day,in_app_per_day,email_per_day", "java.lang.Number"),
                airrun=selectValues(response.airrun, "follow_zoom,follow_pitch,speed_ms_per_km,duration_min_s,duration_max_s", "java.lang.Number"),
                hud=selectValues(response.airrun.hud, "logo,title,top_stats,owner,big_dist,bottom_stats", "java.lang.Boolean")
            };
        } catch (any unavailable) {
            return {status="unavailable"};
        }
    }

    private struct function optionalValues(required struct data, required string group, required string fields, required string valueType) {
        if (!structKeyExists(arguments.data, arguments.group) || isNull(arguments.data[arguments.group])) return {};
        return selectValues(arguments.data[arguments.group], arguments.fields, arguments.valueType);
    }

    private struct function selectValues(required struct data, required string fields, required string valueType) {
        var result = {};
        for (var field in listToArray(arguments.fields)) {
            if (!structKeyExists(arguments.data, field) || isNull(arguments.data[field])) continue;
            if (!isInstanceOf(arguments.data[field], arguments.valueType)) {
                throw(type="GoRunners.InvalidSystemSettings");
            }
            result[field] = arguments.data[field];
        }
        return result;
    }
}
