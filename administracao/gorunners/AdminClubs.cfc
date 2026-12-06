component output=false {
    public any function init(required any api) {
        variables.api = arguments.api;
        variables.dateFormat = createObject("java", "java.time.format.DateTimeFormatter").ofPattern("dd/MM/yyyy")
            .withZone(createObject("java", "java.time.ZoneId").of("America/Sao_Paulo"));
        variables.visibilityNames = {private="Privado", public_open="Público", public_approval="Público com aprovação"};
        variables.filterOptions = [
            {id="all", name="Todos"}, {id="verified", name="Verificados"}, {id="unverified", name="Sem verificação"},
            {id="public", name="Públicos"}, {id="private", name="Privados"}
        ];
        return this;
    }

    public struct function load(any search="", any filter="all", any page="1") {
        var query = directoryQuery(arguments.search, arguments.filter, arguments.page);
        var result = {status="unavailable", query={search=query.search, filter=query.filter, page=query.page}, filters=variables.filterOptions};
        if (!query.valid) {
            result.status = "invalid";
            return result;
        }
        try {
            if (!variables.api.enabled()) return result;
            var path = "/admin/clubs?page=" & numberFormat(query.page, "0") & "&filter=" & query.filter;
            if (len(query.search)) path &= "&q=" & encodeForURL(query.search);
            result.data = readDirectory(variables.api.call("GET", path), query.page);
            result.status = "ready";
        } catch (any unavailable) {
            return result;
        }
        return result;
    }

    public struct function directoryQuery(any search="", any filter="all", any page="1") {
        var invalid = {valid=false, search="", filter="all", page=1};
        if (!isSimpleValue(arguments.search) || !isSimpleValue(arguments.filter) || !isSimpleValue(arguments.page)) {
            return invalid;
        }
        var term = trim(arguments.search);
        var pageText = trim(arguments.page);
        if (len(term) GT 120 || reFind("[\x00-\x1f\x7f]", term)
            || !listFind("all,verified,unverified,public,private", arguments.filter)
            || !reFind("^[1-9][0-9]{0,9}$", pageText) || val(pageText) GT 2147483647) {
            return invalid;
        }
        return {valid=true, search=term, filter=arguments.filter, page=val(pageText)};
    }

    public struct function detail(required any id) {
        if (!isSimpleValue(arguments.id) || !reFind("^[1-9][0-9]{0,9}$", arguments.id) || val(arguments.id) GT 2147483647) {
            return {status="not_found"};
        }
        try {
            if (!variables.api.enabled()) return {status="unavailable"};
            var response = variables.api.call("GET", "/admin/clubs/" & arguments.id);
            var club = readClub(response);
            requireValid(club.id EQ val(arguments.id));
            club.teamCount = countValue(response.team_count);
            var competitions = readBreakdown(response.competitions_by_status, [
                {key="draft", label="Rascunhos"}, {key="open", label="Abertas"},
                {key="closed", label="Encerradas"}, {key="awarded", label="Premiadas"}
            ]);
            var byRole = readBreakdown(response.members_by_role, [
                {key="owner", label="Donos"}, {key="admin", label="Administradores"}, {key="member", label="Membros"}
            ]);
            requireValid(competitions.total EQ club.totalCompetitions && response.competitions_by_status.open EQ club.openCompetitions
                && byRole.total EQ club.members);
            var levels = [];
            if (!isNull(response.members_by_level)) {
                var byLevel = readBreakdown(response.members_by_level, [
                    {key="iniciante", label="Iniciante"}, {key="intermediario", label="Intermediário"},
                    {key="avancado", label="Avançado"}, {key="elite", label="Elite"}
                ]);
                requireValid(byLevel.total GTE 5 && byLevel.total LTE club.members);
                levels = byLevel.rows;
            }
            return {status="ready", club=club, competitions=competitions.rows, roles=byRole.rows, levels=levels};
        } catch (Commerce.ClubNotFound missing) {
            return {status="not_found"};
        } catch (any unavailable) {
            return {status="unavailable"};
        }
    }

    private struct function readDirectory(required struct response, required numeric requestedPage) {
        var page = countValue(arguments.response.page);
        var pages = countValue(arguments.response.pages);
        var total = countValue(arguments.response.total);
        requireValid(page EQ arguments.requestedPage && pages EQ ceiling(total / 25)
            && isArray(arguments.response.rows ?: "") && arrayLen(arguments.response.rows) LTE 25
            && (page LTE pages || !arrayLen(arguments.response.rows)));
        var clubs = [];
        for (var row in arguments.response.rows) {
            arrayAppend(clubs, readClub(row));
        }
        return {rows=clubs, total=total, page=page, pages=pages};
    }

    private struct function readClub(required struct row) {
        var id = countValue(arguments.row.id);
        var name = trim(arguments.row.name);
        var visibility = arguments.row.visibility;
        var verified = serializeJSON(arguments.row.verified);
        var created = createObject("java", "java.time.Instant").parse(arguments.row.created_at);
        var openCompetitions = countValue(arguments.row.open_competitions);
        var totalCompetitions = countValue(arguments.row.total_competitions);
        requireValid(id GT 0 && len(name) && len(name) LTE 160 && listFind("private,public_open,public_approval", visibility)
            && (compare(verified, "true") EQ 0 || compare(verified, "false") EQ 0) && openCompetitions LTE totalCompetitions);
        return {
            id=id, name=name, visibility=variables.visibilityNames[visibility], verified=compare(verified, "true") EQ 0,
            members=countValue(arguments.row.member_count), openCompetitions=openCompetitions, totalCompetitions=totalCompetitions,
            pendingRequests=countValue(arguments.row.pending_requests), createdAt=created.toString(),
            createdLabel=variables.dateFormat.format(created)
        };
    }

    private struct function readBreakdown(required struct data, required array labels) {
        var result = {rows=[], total=0};
        for (var item in arguments.labels) {
            var count = countValue(arguments.data[item.key]);
            arrayAppend(result.rows, {label=item.label, count=count});
            result.total += count;
        }
        return result;
    }

    private numeric function countValue(required any value) {
        requireValid(isInstanceOf(arguments.value, "java.lang.Number") && arguments.value GTE 0
            && arguments.value LTE 9007199254740991 && fix(arguments.value) EQ arguments.value);
        return arguments.value;
    }

    private void function requireValid(required boolean condition) {
        if (!arguments.condition) throw(type="GoRunners.InvalidClubs", message="Diretório de clubes inválido.");
    }
}
