component output=false {
    public any function init(required any api) {
        variables.api = arguments.api;
        variables.instant = createObject("java", "java.time.Instant");
        variables.localDate = createObject("java", "java.time.LocalDate");
        return this;
    }

    public struct function order(any target="", any from="", any to="") {
        return loadReport("orders", arguments.target, arguments.from, arguments.to);
    }

    public struct function sponsor(any target="", any from="", any to="") {
        return loadReport("sponsors", arguments.target, arguments.from, arguments.to);
    }

    public struct function orderCsv(any target="", any from="", any to="") {
        return loadReport("orders", arguments.target, arguments.from, arguments.to, true);
    }

    private struct function loadReport(required string kind, required any target, required any from, required any to, boolean csv=false) {
        var result = {status="idle", query={target="", from="", to=""}, validation=""};
        var rawTarget = isSimpleValue(arguments.target) ? trim(arguments.target) : "";
        if (!isSimpleValue(arguments.target)) return invalidQuery(result, "target");

        var lookupKey = arguments.kind EQ "orders" ? orderKey(rawTarget) : sponsorKey(rawTarget);
        if (len(rawTarget) && !len(lookupKey)) return invalidQuery(result, "target");
        result.query.target = rawTarget;

        var filters = [];
        var exclusiveEnd = "";
        try {
            result.query.from = dateInput(arguments.from);
            result.query.to = dateInput(arguments.to);
            if (len(result.query.from) && len(result.query.to) && compare(result.query.from, result.query.to) GT 0) {
                return invalidQuery(result, "dates");
            }
            if (len(result.query.from)) arrayAppend(filters, "from=" & result.query.from);
            // The UI includes the selected day. The API excludes the end boundary.
            if (len(result.query.to)) {
                exclusiveEnd = variables.localDate.parse(result.query.to).plusDays(1).toString();
                arrayAppend(filters, "to=" & exclusiveEnd);
            }
        } catch (any invalidDate) {
            return invalidQuery(result, "dates");
        }
        if (!len(lookupKey)) return result;

        try {
            if (!variables.api.reportsReady()) {
                result.status = "unconfigured";
                return result;
            }
            if (arguments.csv) {
                result.csv = variables.api.orderReportCsv(lookupKey, result.query.from, exclusiveEnd);
            } else {
                // The Adobe ColdFusion HTTP client preserves the lowercase names in a literal query string.
                var path = "/analytics/" & arguments.kind & "/" & lookupKey;
                if (arrayLen(filters)) path &= "?" & arrayToList(filters, "&");
                var payload = variables.api.call("GET", path);
                result.data = readReport(payload, arguments.kind, lookupKey);
            }
            result.status = "ready";
        } catch (Commerce.ReportNotFound notFound) {
            result.status = arguments.csv ? "not_found" : "unavailable";
        } catch (any unavailable) {
            result.status = "unavailable";
        }
        return result;
    }

    private struct function invalidQuery(required struct result, required string field) {
        arguments.result.status = "invalid";
        arguments.result.validation = arguments.field;
        return arguments.result;
    }

    private string function orderKey(required string target) {
        if (!reFind("^[1-9][0-9]{0,15}$", arguments.target) || val(arguments.target) GT 9007199254740991) return "";
        return arguments.target;
    }

    private string function sponsorKey(required string target) {
        if (!len(arguments.target) || len(arguments.target) GT 120 || reFind("[\x00-\x1f\x7f]", arguments.target)) return "";
        var normalizer = createObject("java", "java.text.Normalizer");
        var decomposed = normalizer.normalize(javaCast("string", arguments.target), createObject("java", "java.text.Normalizer$Form").NFD);
        var ascii = reReplace(lCase(decomposed), "[" & chr(768) & "-" & chr(879) & "]", "", "all");
        var key = reReplace(reReplace(ascii, "[^a-z0-9]+", "-", "all"), "^-|-$", "", "all");
        // Business looks up public names; document identifiers are not carried in URLs.
        return reFind("[a-z]", key) ? key : "";
    }

    private string function dateInput(required any candidate) {
        requireValid(isSimpleValue(arguments.candidate));
        var value = trim(arguments.candidate);
        if (!len(value)) return "";
        requireValid(reFind("^[0-9]{4}-[0-9]{2}-[0-9]{2}$", value) && val(left(value, 4)) GT 0
            && val(left(value, 4)) LT 9999);
        return variables.localDate.parse(value).toString();
    }

    private void function requireValid(required boolean valid) {
        if (!arguments.valid) throw(type="GoRunners.InvalidCommercialReport", message="Relatório comercial inválido.");
    }

    private numeric function numberField(required struct row, required string field, boolean whole=true) {
        var value = arguments.row[arguments.field];
        requireValid(isInstanceOf(value, "java.lang.Number") && value GTE 0 && value LTE 9007199254740991
            && (!arguments.whole || fix(value) EQ value));
        return value;
    }

    private any function protectedCount(required struct row, required string field) {
        var raw = arguments.row[arguments.field];
        if (isSimpleValue(raw) && compare(raw, "<5") EQ 0) return "<5";
        var count = numberField(arguments.row, arguments.field);
        return count GT 0 && count LT 5 ? "<5" : count;
    }

    private struct function readPeriod(required struct raw, boolean orderWindow=false) {
        var start = variables.instant.parse(arguments.raw.from);
        var end = variables.instant.parse(arguments.raw.to);
        requireValid(arguments.orderWindow || !end.isBefore(start));
        return {from=start.toString(), to=end.isBefore(start) ? start.toString() : end.toString()};
    }

    private string function product(required string raw) {
        requireValid(listFind("sponsor_zone,naming_right,user_plan,sponsored_competition,sponsored_challenge", arguments.raw) GT 0);
        return arguments.raw;
    }

    private struct function readSummary(required struct raw) {
        var summary = {
            reach=protectedCount(arguments.raw, "reach"),
            unique_runners=protectedCount(arguments.raw, "unique_runners"),
            km_in_area=numberField(arguments.raw, "km_in_area", false),
            link_clicks={},
            total_link_clicks=0
        };
        for (var key in ["logo_views","area_interactions","area_clicks","passes","runs_crossing"]) {
            summary[key] = numberField(arguments.raw, key);
        }
        for (key in arguments.raw.link_clicks) {
            var count = numberField(arguments.raw.link_clicks, key);
            var channel = listFindNoCase("instagram,website,facebook,tiktok,whatsapp,youtube,strava,linkedin,x,twitter", key)
                ? lCase(key) : "outro";
            summary.link_clicks[channel] = (summary.link_clicks[channel] ?: 0) + count;
            summary.total_link_clicks += count;
        }
        for (key in ["entries","runs","areas","completions","medals","campaign_views","campaign_link_clicks"]) {
            if (structKeyExists(arguments.raw, key)) summary[key] = numberField(arguments.raw, key);
        }
        if (structKeyExists(arguments.raw, "km")) summary.km = numberField(arguments.raw, "km", false);
        if (structKeyExists(arguments.raw, "active_participants")) {
            summary.active_participants = protectedCount(arguments.raw, "active_participants");
        }
        return summary;
    }

    private array function readTimeline(required array rows, required string key, required numeric upperBound) {
        var timeline = [];
        for (var row in arguments.rows) {
            var value = numberField(row, arguments.key);
            requireValid(value LT arguments.upperBound);
            var item = {passes=numberField(row, "passes")};
            item[arguments.key] = value;
            arrayAppend(timeline, item);
        }
        return timeline;
    }

    private array function readDistribution(required array rows) {
        var distribution = [];
        for (var row in arguments.rows) {
            var pct = numberField(row, "pct", false);
            requireValid(pct LTE 100 && isSimpleValue(row.name) && len(trim(row.name)));
            arrayAppend(distribution, {name=left(trim(row.name), 120), pct=pct});
        }
        return distribution;
    }

    private struct function readReport(required struct payload, required string kind, required string lookupKey) {
        var data = {
            period=readPeriod(arguments.payload.period),
            summary=readSummary(arguments.payload.summary),
            daily=[],
            by_hour=readTimeline(arguments.payload.by_hour, "hour", 24),
            by_weekday=readTimeline(arguments.payload.by_weekday, "weekday", 7),
            top_hexes=[],
            top_ranking=[],
            audience={cities=[], platforms=[]}
        };
        // Suppressed reach cannot release an audience breakdown.
        if (isNumeric(data.summary.reach) && data.summary.reach GTE 5) {
            data.audience.cities = readDistribution(arguments.payload.audience.cities);
            data.audience.platforms = readDistribution(arguments.payload.audience.platforms);
        }
        for (var row in arguments.payload.daily) {
            arrayAppend(data.daily, {
                date=dateInput(row.date),
                logo_views=numberField(row, "logo_views"),
                area_interactions=numberField(row, "area_interactions"),
                area_clicks=numberField(row, "area_clicks"),
                link_clicks=numberField(row, "link_clicks"),
                passes=numberField(row, "passes"),
                unique_runners=protectedCount(row, "unique_runners")
            });
        }
        for (row in arguments.payload.top_hexes) {
            requireValid(reFind("^[0-9a-f]{15}$", row.hex_id) GT 0);
            arrayAppend(data.top_hexes, {hex_id=row.hex_id, passes=numberField(row, "passes")});
        }
        if (structKeyExists(arguments.payload, "top_ranking")) {
            for (row in arguments.payload.top_ranking) {
                arrayAppend(data.top_ranking, {position=numberField(row, "position"), value=numberField(row, "value", false)});
            }
        }

        if (arguments.kind EQ "orders") {
            data.order_id = numberField(arguments.payload, "order_id");
            requireValid(data.order_id EQ val(arguments.lookupKey));
            data.product = product(arguments.payload.product);
        } else {
            requireValid(compare(arguments.payload.sponsor_key, arguments.lookupKey) EQ 0);
            data.sponsor_name = len(sponsorKey(arguments.payload.sponsor_name)) ? trim(arguments.payload.sponsor_name) : arguments.lookupKey;
            data.orders = [];
            for (row in arguments.payload.orders) {
                var id = numberField(row, "order_id");
                requireValid(id GT 0 && listFind("draft,pending_payment,active,expired,cancelled,refunded", row.status) GT 0);
                arrayAppend(data.orders, {order_id=id, product=product(row.product), status=row.status, period=readPeriod(row.period, true)});
            }
        }
        return data;
    }
}
