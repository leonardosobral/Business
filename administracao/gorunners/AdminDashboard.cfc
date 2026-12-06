component output=false {
    public any function init(required any api) {
        variables.api = arguments.api;
        return this;
    }

    public struct function load() {
        try {
            if (!variables.api.enabled()) return {status="unavailable"};
            return fromResponse(variables.api.call("GET", "/admin/dashboard"));
        } catch (any unavailable) {
            return {status="unavailable"};
        }
    }

    public struct function fromResponse(required struct response) {
        try {
            var overviewFields = "total_users,blocked_users,new_users_30d,new_users_7d,real_activities,total_distance_m,total_hexes,users_with_hexes,total_hex_visits,warnings_pending,warnings_confirmed,warnings_dismissed,total_clubs,reports_open,reports_under_review,competitions_open,competitions_closed,competitions_awarded,feedbacks_open,feedbacks_in_progress,feedbacks_resolved,feedbacks_closed";
            return {status="ready", overview=counts(arguments.response.overview, overviewFields),
                generatedAt=dashboardTime(arguments.response.generatedAt ?: ""),
                activity=series(arguments.response.activityByDay, "day", 31),
                levels=series(arguments.response.levels, "level", 20),
                sources=series(arguments.response.sources, "source", 30),
                queue=queue(arguments.response.queue ?: ""),
                appVersions=appVersions(arguments.response.appVersions ?: ""),
                openCompetitions=competitions(arguments.response.openCompetitions ?: "")};
        } catch (any invalidResponse) {
            return {status="unavailable"};
        }
    }

    private string function dashboardTime(required any value) {
        try {
            return createObject("java","java.time.Instant").parse(arguments.value)
                .atZone(createObject("java","java.time.ZoneId").of("America/Sao_Paulo"))
                .format(createObject("java","java.time.format.DateTimeFormatter").ofPattern("dd/MM/yyyy HH:mm"));
        } catch (any unavailable) {
            return "";
        }
    }

    private struct function counts(required struct source, required string fields) {
        var result = {};
        for (var key in listToArray(arguments.fields)) result[key] = countValue(arguments.source[key]);
        return result;
    }

    private numeric function countValue(required any value) {
        if (!isSimpleValue(arguments.value) || !reFind("^[0-9]{1,16}$", toString(arguments.value)) || arguments.value GT 9007199254740991) {
            throw(type="GoRunners.InvalidDashboard");
        }
        return val(arguments.value);
    }

    private struct function series(required array rows, required string labelField, required numeric limit) {
        if (arrayLen(arguments.rows) GT arguments.limit) throw(type="GoRunners.InvalidDashboard");
        var values = [];
        for (var entry in arguments.rows) {
            if (!isStruct(entry)) throw(type="GoRunners.InvalidDashboard");
            var label = entry[arguments.labelField];
            if (!isSimpleValue(label)) throw(type="GoRunners.InvalidDashboard");
            label = trim(label);
            if (arguments.labelField EQ "day") {
                if (!reFind("^[0-9]{4}-[0-9]{2}-[0-9]{2}(T.*)?$", label)) throw(type="GoRunners.InvalidDashboard");
                label = left(label, 10);
                createObject("java","java.time.LocalDate").parse(label);
            } else if (!reFind("^[A-Za-z0-9_ -]{1,64}$", label)) {
                throw(type="GoRunners.InvalidDashboard");
            }
            var count = countValue(entry.count);
            arrayAppend(values, {label=label, count=count});
        }
        return {values=values};
    }

    private struct function queue(required any raw) {
        try {
            return counts(arguments.raw, "waiting,active,completed,failed,delayed");
        } catch (any unavailable) {
            return {};
        }
    }

    private string function versionLabel(any version="", any build="") {
        if (!isSimpleValue(arguments.version) || len(arguments.version) GT 80) throw(type="GoRunners.InvalidDashboard");
        var value = trim(arguments.version);
        return len(arguments.build) ? (len(value) ? value & " (" & countValue(arguments.build) & ")" : toString(countValue(arguments.build))) : value;
    }

    private struct function appVersions(required any raw) {
        try {
            var result = {platforms=[], forceUpdate=compare(serializeJSON(arguments.raw.force_update_enabled), "true") EQ 0};
            for (var platform in ["android", "ios"]) {
                var info = arguments.raw.platforms[platform];
                if (!isArray(info.versions) || arrayLen(info.versions) GT 100) throw(type="GoRunners.InvalidDashboard");
                var versions = [];
                for (var version in info.versions) {
                    if (!listFind("ok,update_available,update_required", version.status)) throw(type="GoRunners.InvalidDashboard");
                    arrayAppend(versions, {label=versionLabel(version.version ?: "", version.build ?: ""),
                        active=countValue(version.active_30d), status=version.status});
                }
                arrayAppend(result.platforms, {name=platform EQ "android" ? "Android" : "iOS",
                    latest=versionLabel(info.latest_version ?: "", info.latest_build ?: ""),
                    minimum=versionLabel(info.min_supported_version ?: "", info.min_supported_build ?: ""),
                    totals=counts(info.totals, "active_30d,outdated,required"), versions=versions});
            }
            return result;
        } catch (any unavailable) {
            return {};
        }
    }

    private struct function competitions(required any raw) {
        try {
            if (!isArray(arguments.raw) || arrayLen(arguments.raw) GT 100) throw(type="GoRunners.InvalidDashboard");
            var result = [];
            var dateFormat = createObject("java","java.time.format.DateTimeFormatter").ofPattern("dd/MM/yyyy")
                .withZone(createObject("java","java.time.ZoneId").of("America/Sao_Paulo"));
            for (var competition in arguments.raw) {
                var title = trim(competition.title);
                if (!len(title) || len(title) GT 200) throw(type="GoRunners.InvalidDashboard");
                var start = createObject("java","java.time.Instant").parse(competition.starts_at);
                var end = createObject("java","java.time.Instant").parse(competition.ends_at);
                arrayAppend(result, {title=title, entries=countValue(competition.entry_count),
                    starts=dateFormat.format(start), ends=dateFormat.format(end)});
            }
            return {available=true, rows=result};
        } catch (any unavailable) {
            return {available=false, rows=[]};
        }
    }
}
