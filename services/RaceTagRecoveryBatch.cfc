component output="false" {
    private struct function reject(required string reason) {
        return {valid=false,reason=arguments.reason,expected={},moves=[],total=0,finish=0};
    }

    private string function normal(required string value) {
        return uCase(reReplace(trim(arguments.value),"[[:space:]]+"," ","all"));
    }

    // Do not round or truncate provider times. Postgres stores the parser's
    // first 12 characters and verification compares milliseconds.
    private string function clockValue(required string raw) {
        if (!len(arguments.raw)) return "";
        if (!reFind("^([01][0-9]|2[0-3]):[0-5][0-9]:[0-5][0-9](\.[0-9]{1,3})?$",arguments.raw)) return "invalid";
        return left(arguments.raw & (len(arguments.raw)==8 ? "." : "") & "000",12);
    }

    private boolean function supportedRoute(required struct route) {
        var label=normal(arguments.route.n);
        if (!structKeyExists(arguments.route,"d") || !isNumeric(arguments.route.d) || arguments.route.d<=0
            || reFind("(^|[^A-Z])(KIDS?|INFANTIL|MIRIM|VOLTAS?)([^A-Z]|$)",label)) return false;
        var hint=reFind("([0-9]+([.,][0-9]+)?) *KM",label,1,true);
        if (hint.pos[1]) {
            var declared=replace(mid(label,hint.pos[2],hint.len[2]),",",".");
            if (val(declared)*1000!=arguments.route.d) return false;
        }
        return true;
    }

    public struct function prepare(required struct eventPayload, required array rows, required query prior) {
        var result=reject("");
        var byId={routes={},categories={},teams={}};
        var missingCategories={};
        var courseNames={};
        var timed=false;
        // Keep the existing RaceTag file limit. The old 1,500 threshold now
        // selects the bulk path and is no longer an admission rule.
        if (arrayLen(arguments.rows)>100000 || arguments.prior.recordCount>100000) return reject("batch_limit");
        try {
            for (var row in arguments.rows) {
                if (!isStruct(row)) return reject("invalid_row");
                if (len(row.tn ?: "") || len(row.tg ?: "") || len(row.s ?: "")) timed=true;
            }
            if (!timed) return reject("no_times");
            if (arguments.eventPayload.useLaps ?: false) return reject("laps");
            for (var kind in byId) {
                var entries=arguments.eventPayload[kind] ?: [];
                if (!isArray(entries)) return reject("invalid_metadata");
                for (var entry in entries) {
                    if (!isStruct(entry) || !len(trim(entry.i ?: "")) || isNull(entry.n)
                        || !isSimpleValue(entry.n)) return reject("invalid_metadata");
                    // Providers repeat the same team for different waves.
                    if (structKeyExists(byId[kind],entry.i)) {
                        if (kind=="teams" && normal(byId[kind][entry.i].n)==normal(entry.n)) continue;
                        return reject("invalid_metadata");
                    }
                    byId[kind][entry.i]=entry;
                }
            }
            for (var athlete in arguments.rows) {
                var bib=athlete.n ?: "";
                if (!reFind("^[1-9][0-9]{0,9}$",bib) || val(bib)>2147483647 || structKeyExists(result.expected,bib)
                    || !len(trim(athlete.nm ?: "")) || !listFind("F,M",athlete.g ?: "")) return reject("invalid_identity");
                if (!structKeyExists(byId.routes,athlete.r ?: "")) return reject("unknown_route");
                var route=byId.routes[athlete.r];
                var mode=normal(route.n);
                if (!len(mode) || compare(route.i,athlete.r)) return reject("ambiguous_route");
                if (!structKeyExists(courseNames,mode)) {
                    if (!supportedRoute(route)) return reject("ambiguous_route");
                    courseNames[mode]=route.i;
                } else if (compare(courseNames[mode],route.i)) return reject("ambiguous_route");
                // Missing or empty codes let the legacy parser reuse a previous
                // lookup. A non-empty unknown category can safely map to blank.
                if (!len(trim(athlete.c ?: ""))) return reject("missing_category");
                if (!structKeyExists(byId.categories,athlete.c)) missingCategories[athlete.c]=athlete.c;
                if (structKeyExists(athlete,"t") && (!len(trim(athlete.t)) || !structKeyExists(byId.teams,athlete.t)))
                    return reject("unknown_team");
                var status=uCase(trim(athlete.s ?: ""));
                var net=clockValue(athlete.tn ?: "");
                var gross=clockValue(athlete.tg ?: "");
                if (net=="invalid" || gross=="invalid") return reject("invalid_time");
                var flag=4;
                if (listFind("DSQ,DQ",status)) flag=2;
                else if (status=="DNF") flag=1;
                else if (len(status) && status!="DNS") return reject("unknown_status");
                else if (len(net) || len(gross)) {
                    if (len(status) || !len(net) || !len(gross) || net=="00:00:00.000" || compare(net,gross)>0)
                        return reject("invalid_time");
                    flag=0;
                    result.finish++;
                }

                result.expected[bib]={km=route.d/1000,mode=route.n,gender=athlete.g,flag=flag,
                    person=normal(athlete.nm),category=structKeyExists(byId.categories,athlete.c) ? byId.categories[athlete.c].n : "",
                    team=structKeyExists(athlete,"t") ? byId.teams[athlete.t].n : "",
                    net=flag==0 ? net : "",gross=gross};
            }
            if (!result.finish) return reject("no_times");

            result.total=arrayLen(arguments.rows);
            var conflict=compareRoster(result,arguments.prior,true);
            if (len(conflict)) return reject(conflict);
            if (!structIsEmpty(missingCategories)) {
                if (isNull(arguments.eventPayload.categories)) arguments.eventPayload.categories=[];
                for (var code in missingCategories) {
                    arrayAppend(arguments.eventPayload.categories,{i=missingCategories[code],n=""});
                }
            }
        } catch (any malformed) {
            return reject("invalid_batch");
        }
        result.valid=true;
        return result;
    }

    // Reuse one validated index for both sets of locked rows. No second parse
    // of the provider file, and only final records can produce distance moves.
    public string function compareRoster(required struct batch, required query prior, boolean collectMoves=false) {
        if (arguments.prior.recordCount>arguments.batch.total) return "partial_roster";
        var seen={};
        var matched=0;
        var changed={};
        var needsEvidence={};
        for (var old in arguments.prior) {
            var number=old.num_peito;
            if (structKeyExists(seen,number) || !structKeyExists(arguments.batch.expected,number)) return "partial_roster";
            seen[number]=true;
            var ref=arguments.batch.expected[number];
            var samePerson=compare(normal(old.nome),ref.person)==0 && old.sexo==ref.gender;
            if (samePerson) matched++;
            if (old.percurso!=ref.km) {
                if (!isNumeric(old.percurso) || old.percurso<=0 || old.sexo!=ref.gender) return "uncertain_move";
                var sameMode=normal(old.modalidade)==normal(ref.mode);
                var changeKey=normal(ref.mode) & "|" & old.percurso & "|" & ref.km;
                if (samePerson && sameMode) changed[changeKey]=(changed[changeKey] ?: 0)+1;
                if (!samePerson) {
                    if (!sameMode) return "uncertain_move";
                    needsEvidence[changeKey]=true;
                }
                if (arguments.collectMoves) arrayAppend(arguments.batch.moves,{id=old.id_resultado,bib=number,km=ref.km});
            }
        }
        // A corrected signup list can change a few names. Never accept a
        // different roster merely because the same bibs were numbered.
        if (matched<ceiling(arguments.prior.recordCount*0.85)) return "roster_mismatch";
        for (var change in needsEvidence) {
            if ((changed[change] ?: 0)<3) return "uncertain_move";
        }
        return "";
    }
}
