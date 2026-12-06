component output=false {
    public struct function load() {
        var response = {};
        try {
            cfhttp(url="https://gorunners.roadrunners.run/api/public/stats", method="GET",
                timeout=5, redirect=false, throwonerror=false, result="local.response") {
                cfhttpparam(type="header", name="Accept", value="application/json");
            }
            return fromResponse(response);
        } catch (any unavailable) {
            return {status="unavailable"};
        }
    }

    public struct function fromResponse(required struct response) {
        try {
            if (val(response.statusCode) NEQ 200) return {status="unavailable"};
            var payload = deserializeJSON(response.fileContent);
            // During a failed cold start the API returns HTTP 200 and placeholder zeros.
            if (!isStruct(payload) || !isInstanceOf(payload.cached, "java.lang.Boolean")
                || !payload.cached || (structKeyExists(payload,"error") && payload.error)) {
                return {status="unavailable"};
            }
            createObject("java","java.time.Instant").parse(payload.updated_at);
            var data = {updated_at=payload.updated_at};
            for (var key in ["users","activities","distance_km","hexes","clubs"]) {
                var count = payload[key];
                if (!isInstanceOf(count,"java.lang.Number") || count LT 0 || count GT 9007199254740991 || fix(count) NEQ count) {
                    return {status="unavailable"};
                }
                data[key] = count;
            }
            return {status="ready", data=data};
        } catch (any invalidResponse) {
            return {status="unavailable"};
        }
    }
}
