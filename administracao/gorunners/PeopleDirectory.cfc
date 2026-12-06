component output=false {
    public any function init(required any api) {
        variables.api=arguments.api;
        variables.shortDate=createObject("java","java.time.format.DateTimeFormatter").ofPattern("dd/MM/yyyy")
            .withZone(createObject("java","java.time.ZoneId").of("America/Sao_Paulo"));
        return this;
    }

    public struct function load(required struct query) {
        var filters={page=1,q="",role="",level="",hasStrikes=false,accessBlocked=false};
        if (isSimpleValue(arguments.query.pagina ?: "") && reFind("^[1-9][0-9]{0,3}$",arguments.query.pagina ?: "")) filters.page=val(arguments.query.pagina);
        if (isSimpleValue(arguments.query.q ?: "")) filters.q=left(trim(arguments.query.q ?: ""),100);
        if (isSimpleValue(arguments.query.papel ?: "") && listFind("admin,user",arguments.query.papel ?: "")) filters.role=arguments.query.papel;
        if (isSimpleValue(arguments.query.nivel ?: "") && listFind("iniciante,intermediario,avancado,elite",arguments.query.nivel ?: "")) filters.level=arguments.query.nivel;
        filters.hasStrikes=isSimpleValue(arguments.query.alertas ?: "") && compare(arguments.query.alertas ?: "","1")==0;
        filters.accessBlocked=isSimpleValue(arguments.query.bloqueados ?: "") && compare(arguments.query.bloqueados ?: "","1")==0;
        var result={status="unavailable", filters=filters};
        try {
            if (!variables.api.enabled()) return result;
            var path="/admin/people/users?page=" & filters.page
                & (len(filters.q) ? "&q=" & encodeForURL(filters.q) : "")
                & (len(filters.role) ? "&role=" & filters.role : "")
                & (len(filters.level) ? "&level=" & filters.level : "")
                & (filters.hasStrikes ? "&hasStrikes=1" : "")
                & (filters.accessBlocked ? "&accessBlocked=1" : "");
            var response=variables.api.call("GET",path);
            if (!isArray(response.rows) || arrayLen(response.rows)>25 || countValue(response.page) NEQ filters.page) return result;
            result.total=countValue(response.total);
            result.pages=countValue(response.pages);
            result.profilesAvailable=isInstanceOf(response.profile_available ?: false,"java.lang.Boolean")
                && (response.profile_available ?: false);
            result.rows=[];
            var levels={iniciante="Iniciante",intermediario="Intermediário",avancado="Avançado",elite="Elite"};
            var roles={admin="Administrador",super_admin="Superadministrador",user="Usuário"};
            for (var user in response.rows) {
                if (!reFindNoCase("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$",user.id ?: "")) return result;
                var date = "";
                if (len(user.last_activity_at ?: "")) date=variables.shortDate.format(createObject("java","java.time.Instant").parse(user.last_activity_at));
                arrayAppend(result.rows,{profileId=user.id,name=displayText(user.full_name ?: ""),username=displayText(user.username ?: ""),
                    city=displayText(user.city ?: ""),role=roles[user.role ?: ""] ?: "Outro",level=levels[user.user_level ?: ""] ?: "—",
                    blocked=compare(serializeJSON(user.access_blocked ?: false),"true")==0,importBlocked=compare(serializeJSON(user.import_blocked ?: false),"true")==0,
                    strikes=countValue(user.active_strikes),activities=countValue(user.activity_count),areas=countValue(user.hex_count),lastActivity=date});
            }
            result.status="ready";
        } catch (any unavailable) {
            return {status="unavailable",filters=filters};
        }
        return result;
    }

    private numeric function countValue(required any value) {
        if (!isSimpleValue(arguments.value) || !reFind("^[0-9]{1,16}$",toString(arguments.value)) || arguments.value GT 9007199254740991) {
            throw(type="GoRunners.InvalidPeopleDirectory");
        }
        return val(arguments.value);
    }

    private string function displayText(required any value) {
        if (!isSimpleValue(arguments.value)) throw(type="GoRunners.InvalidPeopleDirectory");
        return left(trim(arguments.value),150);
    }
}
