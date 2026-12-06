component output=false {
    public any function init(required any api) {
        variables.api=arguments.api;
        variables.labels={goals="Metas semanais",platoon="Pelotão",hype="Embalo",league="Liga semanal",treasury="Cofre",
            xp="Níveis e XP",duel="Duelo",owner_tools="Ferramentas do dono",wall="Mural"};
        return this;
    }

    public struct function load(any search="") {
        var term=isSimpleValue(arguments.search) ? left(trim(arguments.search),100) : "";
        var result={status="unavailable", term=term};
        try {
            if (!variables.api.enabled()) return result;
            var payload=variables.api.call("GET","/admin/clubs/mechanics");
            if (!isArray(payload.features) || !isArray(payload.clubs) || arrayLen(payload.clubs) GT 300 || arrayLen(payload.features) GT 20) return result;
            result.columns=[];
            result.rows=[];
            for (var key in payload.features) {
                if (!isSimpleValue(key) || !reFind("^[a-z0-9_]{1,48}$",key)) return result;
                arrayAppend(result.columns,{key=key,label=variables.labels[key] ?: key});
            }
            for (var club in payload.clubs) {
                if (!isSimpleValue(club.name) || !len(trim(club.name)) || len(club.name) GT 200) return result;
                if (len(term) && !findNoCase(term,club.name)) continue;
                if (!isNumeric(club.member_count) || club.member_count LT 0 || fix(club.member_count) NEQ club.member_count) return result;
                var values=[];
                var edits=[];
                var editable=isStruct(club.revisions ?: "");
                for (var column in result.columns) {
                    var enabled=compare(serializeJSON(club.features[column.key] ?: false),"true")==0;
                    arrayAppend(values,enabled);
                    if (editable && structKeyExists(variables.labels,column.key)) {
                        var revision=structKeyExists(club.revisions,column.key) ? club.revisions[column.key] : "0";
                        if (!isRevision(revision)) {
                            editable=false;
                        } else {
                            arrayAppend(edits,{key=column.key,label=column.label,enabled=enabled,revision=revision});
                        }
                    }
                }
                var clubId=normalizeId(club.id ?: "");
                arrayAppend(result.rows,{id=clubId,name=club.name,members=club.member_count,
                    verified=compare(serializeJSON(club.verified ?: false),"true")==0,features=values,
                    edits=len(clubId) && editable ? edits : []});
            }
            result.status="ready";
        } catch (any unavailable) {
            return {status="unavailable",term=term};
        }
        return result;
    }

    public string function normalizeId(required any value) {
        if (!isSimpleValue(arguments.value) || !reFind("^[1-9][0-9]{0,15}$",arguments.value)
            || val(arguments.value) GT 9007199254740991) return "";
        return toString(arguments.value);
    }

    public boolean function isRevision(required any value) {
        return isInstanceOf(arguments.value,"java.lang.String") && reFind("^[0-9]{1,20}$",arguments.value) GT 0;
    }
}
