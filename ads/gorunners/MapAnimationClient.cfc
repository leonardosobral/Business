component output=false {
    variables.origin = "https://gorunners.roadrunners.run";
    variables.keyDirectory = "/etc/runnerhub-business-gorunners/";

    public any function init() {
        return this;
    }

    public boolean function configured(required string environment) {
        return len(environmentKey(arguments.environment)) GT 0;
    }

    public struct function get(required string environment, required string reference) {
        return requestCampaign("GET", arguments.environment, arguments.reference);
    }

    public struct function save(required string environment, required string reference, required struct payload) {
        return requestCampaign("PUT", arguments.environment, arguments.reference, arguments.payload);
    }

    public struct function pause(required string environment, required string reference, required boolean paused) {
        return requestCampaign("PATCH", arguments.environment, arguments.reference, {"paused":arguments.paused});
    }

    private boolean function validEnvironment(required string environment) {
        return compare(arguments.environment, "test") EQ 0 || compare(arguments.environment, "live") EQ 0;
    }

    private string function environmentKey(required string environment) {
        if (!validEnvironment(arguments.environment)) return "";
        try {
            if (arguments.environment EQ "test") {
                var envPath = variables.keyDirectory & "business-media-test.env";
                if (fileExists(envPath)) {
                    var setting = trim(fileRead(envPath, "US-ASCII"));
                    if (reFind("^GR_MEDIA_KEY=grk_test_[A-Za-z0-9]{32,96}$", setting))
                        return mid(setting, len("GR_MEDIA_KEY=") + 1, len(setting));
                    return "";
                }
            }
            var path = variables.keyDirectory & "map-animations-" & arguments.environment & ".key";
            if (!fileExists(path)) return "";
            var key = trim(fileRead(path, "US-ASCII"));
            return reFind("^grk_" & arguments.environment & "_[A-Za-z0-9]{32,96}$", key) && !reFind("\s", key) ? key : "";
        } catch (any unavailable) {
            return "";
        }
    }

    private struct function requestCampaign(required string method, required string environment, required string reference, struct payload={}) {
        if (!validEnvironment(arguments.environment)) return failure(400, "invalid_environment");
        if (!len(arguments.reference) || len(arguments.reference) GT 80 || reFind("[^A-Za-z0-9_-]", arguments.reference))
            return failure(400, "invalid_reference");
        var key = environmentKey(arguments.environment);
        if (!len(key)) return failure(503, "unconfigured");

        var response = {};
        try {
            cfhttp(url=variables.origin & "/api/commerce/v1/map-animations/" & arguments.reference,
                method=arguments.method, timeout=20, redirect=false, throwonerror=false,
                result="local.response", charset="utf-8") {
                cfhttpparam(type="header", name="Authorization", value="Bearer " & key);
                cfhttpparam(type="header", name="User-Agent", value="RunnerHub-Business-MapAnimations/1.0");
                cfhttpparam(type="header", name="Accept", value="application/json");
                if (arguments.method NEQ "GET") {
                    cfhttpparam(type="header", name="Content-Type", value="application/json; charset=utf-8");
                    cfhttpparam(type="body", value=serializeJSON(arguments.payload));
                }
            }
        } catch (any unavailable) {
            return failure(0, "unavailable");
        }

        var statusCode = val(response.statusCode ?: "");
        switch (statusCode) {
            case 200: return campaignResult(response.fileContent ?: "", arguments.reference);
            case 400:
            case 422: return failure(statusCode, "invalid_campaign");
            case 401: return failure(statusCode, "unauthorized");
            case 403: return failure(statusCode, "insufficient_scope");
            case 404: return failure(statusCode, "not_found");
            case 409: return failure(statusCode, "version_conflict");
            case 413: return failure(statusCode, "payload_too_large");
            case 429: return failure(statusCode, "rate_limited");
            default: return failure(statusCode, "unavailable");
        }
    }

    private struct function campaignResult(required any body, required string reference) {
        try {
            var raw = isBinary(arguments.body) ? charsetEncode(arguments.body, "UTF-8") : arguments.body;
            if (!isSimpleValue(raw) || len(raw) GT 8192) return failure(200, "invalid_response");
            var campaign = deserializeJSON(raw);
            if (!isStruct(campaign) || !isSimpleValue(campaign.ref ?: "") || compare(campaign.ref ?: "", arguments.reference)
                || !positiveInteger(campaign.id ?: "") || !positiveInteger(campaign.version ?: "")
                || !listFind("rocket,airliner,tow,fireworks", campaign.format ?: "")
                || !isoDate(campaign.starts_on ?: "") || !isoDate(campaign.ends_on ?: "")
                || !structKeyExists(campaign, "approved") || !isInstanceOf(campaign.approved, "java.lang.Boolean")
                || !structKeyExists(campaign, "paused") || !isInstanceOf(campaign.paused, "java.lang.Boolean"))
                return failure(200, "invalid_response");

            var metadata = {
                "id":campaign.id, "ref":campaign.ref, "format":campaign.format,
                "starts_on":campaign.starts_on, "ends_on":campaign.ends_on,
                "approved":campaign.approved, "paused":campaign.paused, "version":campaign.version
            };
            return {statusCode=200, success=true, errorCode="", data=metadata};
        } catch (any malformedResponse) {
            return failure(200, "invalid_response");
        }
    }

    private boolean function positiveInteger(required any value) {
        return isInstanceOf(arguments.value, "java.lang.Number") && arguments.value GT 0
            && arguments.value LTE 2147483647 && fix(arguments.value) EQ arguments.value;
    }

    private boolean function isoDate(required any value) {
        return isSimpleValue(arguments.value) && len(arguments.value) EQ 10
            && reFind("^[0-9]{4}-[0-9]{2}-[0-9]{2}$", arguments.value) GT 0;
    }

    private struct function failure(required numeric statusCode, required string errorCode) {
        return {statusCode=arguments.statusCode, success=false, errorCode=arguments.errorCode, data={}};
    }
}
