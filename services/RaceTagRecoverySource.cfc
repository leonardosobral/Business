component output="false" {
    variables.transport = new services.RaceTagApprovedHostHttp();

    // An empty roster, chip reads and zero clocks are not published finishes.
    public boolean function waiting(required array rows) {
        for (var row in arguments.rows) {
            if (!isStruct(row) || listFindNoCase("DSQ,DQ,DNF",trim(row.s ?: ""))
                || reFind("[1-9]",row.tn ?: "")) return false;
        }
        return true;
    }

    private string function routeKey(required array routes) {
        var keys=[];
        var seen={};
        for (var route in arguments.routes) {
            if (!isStruct(route) || !len(trim(route.i ?: "")) || !len(trim(route.n ?: ""))
                || !isNumeric(route.d ?: "") || route.d<=0 || structKeyExists(seen,route.i)) return "";
            seen[route.i]=true;
            arrayAppend(keys,serializeJSON([route.i & "",lCase(trim(route.n)),toString(val(route.d))]));
        }
        arraySort(keys,"text");
        return serializeJSON(keys);
    }

    public boolean function sameRace(required any processor, required struct first, required struct second, required string code) {
        if (!arguments.processor.sameProviderEvent(arguments.first,arguments.second,arguments.code)
            || arguments.processor.authorization(arguments.first).state!="enabled"
            || arguments.processor.authorization(arguments.second).state!="enabled"
            || (arguments.first.useLaps ?: false) || (arguments.second.useLaps ?: false)) return false;
        var key=routeKey(arguments.first.routes);
        return len(key)>0 && !compare(key,routeKey(arguments.second.routes));
    }

    private string function words(required string value) {
        var normalized=createObject("java","java.text.Normalizer").normalize(lCase(arguments.value),
            createObject("java","java.text.Normalizer$Form").valueOf("NFD"));
        var plain=createObject("java","java.lang.String").init(normalized).replaceAll("\p{M}+","");
        return trim(reReplace(plain,"[^a-z0-9]+"," ","all"));
    }

    // Exact catalogue code, tenant and event on the provider, plus dates and
    // location on our own record. A similar event title is never a join key.
    public boolean function catalogueMatches(required struct race, required struct meta, required array catalogue) {
        var count=0;
        for (var item in arguments.catalogue) {
            if (!isStruct(item) || compare(item.id ?: "",arguments.race.code)) continue;
            count++;
            if (compare(item.startDate ?: "",arguments.race.firstDay) || compare(item.endDate ?: "",arguments.race.lastDay)
                || compare(item.cloudId ?: "",arguments.meta.cloudId) || compare(item.tenantId ?: "",arguments.meta.tenantId)) return false;
            var place=words(item.place ?: "");
            var city=words(arguments.race.city);
            if (!len(city) || !find(" " & city & " "," " & place & " ")) return false;
            var uf=listLast(place," ");
            if (len(uf)==2 && uf!=arguments.race.uf) return false;
            if (arguments.race.requireSlug && (!len(arguments.race.slug) || compare(item.link ?: "",arguments.race.slug))) return false;
        }
        return count==1;
    }

    private struct function readFile(required string address, boolean catalogue=false) {
        // DNS, TLS and socket failures can come directly from the pinned Java
        // transport. They have the same retry semantics as an unavailable file.
        try {
            var data=variables.transport.get(arguments.address,5,12*1024*1024,arguments.catalogue);
        } catch (any transportError) {
            throw(type="RaceTag.ProviderUnavailable",message="Não foi possível consultar a cronometragem agora.");
        }
        if (!isJSON(data.fileContent)) throw(type="RaceTag.ProviderUnavailable",message="Arquivo indisponível.");
        return data;
    }

    private struct function stop(required string reason, string status="review") {
        return {status=arguments.status,reason=arguments.reason};
    }

    // The submitted or saved source remains authoritative. Only look for a
    // second publication when the authorised first one has no finish times.
    public struct function resolve(required any processor, required struct race, required struct source,
        struct meta={}, struct response={}, string peer="") {
        var code=arguments.source.eventId;
        var primary=arguments.source;
        var details=arguments.meta;
        var data=arguments.response;
        if (reFindNoCase("(^|[./_-])test(es?)?([./_-]|$)",primary.eventUrl)) return stop("test_source");
        if (structIsEmpty(details)) details=deserializeJSON(readFile(primary.eventUrl).fileContent);
        if (!arguments.processor.eventMatchesSource(details,code,true)
            || arguments.processor.authorization(details).state!="enabled") return stop("authorization_unconfirmed");
        if (!structKeyExists(details,"cloudId") || !structKeyExists(details,"tenantId")
            || !arguments.processor.sameProviderEvent(details,details,code)) return stop("missing_identity");
        // A partner URL saved against an official submission only inherits
        // that exact client's transport eligibility, never its authorization.
        var proof=arguments.race.evidence ?: "";
        var confirmed={};
        if (len(proof) && compare(proof,primary.eventUrl)) {
            if (structIsEmpty(arguments.processor.automaticSource(proof,code,arguments.race.client,"racezone"))
                || reFindNoCase("(^|[./_-])test(es?)?([./_-]|$)",proof)) return stop("invalid_source");
            confirmed=deserializeJSON(readFile(proof).fileContent);
            if (!sameRace(arguments.processor,details,confirmed,code)) return stop("origin_mismatch");
        }
        if (structIsEmpty(data)) data=readFile(primary.resultsUrl);
        var entries=structKeyExists(data,"parsedRows") ? data.parsedRows : deserializeJSON(data.fileContent);
        structDelete(data,"parsedRows");
        if (!isArray(entries)) return stop("invalid_file");
        var used=primary;
        var mirror=false;
        if (waiting(entries)) {
            var myCrono="https://resultados.racetag.com.br/mycrono/data/" & code & "/event.json";
            var alternatives=[];
            var peerUrl=len(arguments.peer) ? arguments.peer : proof;
            if (len(peerUrl) && compare(peerUrl,primary.eventUrl)) arrayAppend(alternatives,peerUrl);
            if (!find("/mycrono/",primary.eventUrl) && !arrayFind(alternatives,myCrono)) arrayAppend(alternatives,myCrono);
            for (var alternate in alternatives) {
                used=arguments.processor.automaticSource(alternate,code,arguments.race.client,"racezone");
                if (structIsEmpty(used) || reFindNoCase("(^|[./_-])test(es?)?([./_-]|$)",alternate)) return stop("invalid_source");
                var other=!compare(proof,used.eventUrl) ? confirmed : deserializeJSON(readFile(used.eventUrl).fileContent);
                if (!isStruct(other) || !sameRace(arguments.processor,details,other,code)) return stop("origin_mismatch");
                data=readFile(used.resultsUrl);
                entries=deserializeJSON(data.fileContent);
                if (!isArray(entries)) return stop("invalid_file");
                if (waiting(entries)) continue;
                details=other;
                mirror=true;
                break;
            }
            if (!mirror) return stop("no_times","waiting");
        }
        var catalogueUrl=left(used.eventUrl,len(used.eventUrl)-len(code & "/event.json")) & "events.json";
        var catalog=deserializeJSON(readFile(catalogueUrl,true).fileContent);
        if (!isArray(catalog) || !catalogueMatches(arguments.race,details,catalog)) return stop("catalogue_mismatch");
        if (arrayLen(entries)>1500) {
            // Validate and serialize before taking ANY queue, event or row lock.
            var bulk=new services.RaceTagRecoveryBulk();
            bulk.checkCapacity();
            var plan=new services.RaceTagRecoveryBatch().prepare(details,entries,queryNew("num_peito"));
            if (!plan.valid) return stop(plan.reason);
            plan.blocks=bulk.pack(plan,entries,val(left(arguments.race.lastDay,4)));
            // The bulk importer only needs the checked index and compact blocks.
            data={recoveryPlan=plan};
        }
        return {status="ready",reason=mirror ? "confirmed_mirror" : "direct",meta=details,response=data};
    }
}
