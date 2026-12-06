component output=false {
    public any function init(required any api) {
        variables.api = arguments.api;
        return this;
    }

    public struct function load() {
        try {
            if (!variables.api.enabled()) return {status="unavailable"};
            var response = variables.api.call("GET", "/admin/trust/overview");
            return {
                status="ready",
                alerts=counts(response.alerts, "pending,confirmed,dismissed"),
                alertPriorities=counts(response.alerts.pending_by_priority, "high_strike,high_no_strike,legacy,low"),
                alertRules=counts(response.alerts.pending_by_rule, "impossible_pace,vehicle_signature,personal_pace,personal_distance,legacy,other"),
                reports=counts(response.activity_reports, "open,defense_pending,under_review,resolved_confirmed,resolved_archived,unresolved_older_than_7d"),
                moderation=counts(response.comment_moderation, "pending,resolved,dismissed"),
                commentAreas=counts(response.comment_moderation.pending_by_area, "hex_area,competition,challenge,club,activity,other"),
                commentBans=counts(response.comment_moderation.active_bans, "permanent,temporary")
            };
        } catch (any unavailable) {
            return {status="unavailable"};
        }
    }

    private struct function counts(required struct data, required string fields) {
        var result = {};
        for (var field in listToArray(arguments.fields)) {
            var count = arguments.data[field];
            if (!isInstanceOf(count, "java.lang.Number") || count LT 0 || count GT 9007199254740991 || fix(count) NEQ count) {
                throw(type="GoRunners.InvalidTrustOverview", message="Indicadores de confiança inválidos.");
            }
            result[field] = count;
        }
        return result;
    }
}
