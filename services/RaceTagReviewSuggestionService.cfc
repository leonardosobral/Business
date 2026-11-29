component output="false" {
    variables.prefix="business-racetag-review-v2-" & hash(getApplicationMetadata().name ?: "business","SHA-256") & "-";
    // Invalidate older decisions without evicting reusable provider metadata.
    variables.groupPrefix=variables.prefix & "group-v2-";
    variables.metadataRevision="20261129-sp";

    // Suggestions are advisory: no update to a submission, link, or importer.
    public struct function cachedFor(required string eventGroup) {
        if (!reFind("^[0-9a-f]{32}$",arguments.eventGroup)) return emptySuggestion("not_checked");
        var key=variables.groupPrefix & arguments.eventGroup;
        var found=readCache(key);
        if (!structKeyExists(found,"status")) return emptySuggestion("not_checked");
        // A previous validation may have rejected usable metadata (such as SP).
        // Recheck only those rejected analyses, leaving other triage decisions intact.
        if (found.status EQ "insufficient" AND (found.metadataRevision ?: "") NEQ variables.metadataRevision) {
            return emptySuggestion("not_checked");
        }
        return found;
    }

    // On a queue GET, consult only cached suggestions for the already scoped groups.
    public array function queuePriorities(required array eventGroups) {
        var order={probable=1,review=2,no_match=3,unavailable=4,unsupported=5,insufficient=6};
        var ranked=[];
        for (var group in arguments.eventGroups) {
            var state=cachedFor(group).status;
            if (structKeyExists(order,state)) arrayAppend(ranked,[group,order[state]]);
        }
        return ranked;
    }

    public struct function analyze(required string submissionId) {
        var context=storedContext(arguments.submissionId);
        if (structIsEmpty(context)) return emptySuggestion("unsupported");
        var group=context.eventGroup;
        if (structIsEmpty(context.source)) {
            var unsupported=emptySuggestion("unsupported");
            remember(variables.groupPrefix & group,unsupported,createTimeSpan(0,3,0,0));
            return unsupported;
        }
        var result=cachedFor(group);
        if (result.status NEQ "not_checked" AND result.status NEQ "unsupported") return result;

        // Derive the catalog path solely from the technical URL accepted by the existing provider policy.
        var catalogue=readCatalogue(context.catalogueUrl);
        if (NOT catalogue.ok) {
            result=emptySuggestion("unavailable");
            remember(variables.groupPrefix & group,result,createTimeSpan(0,0,5,0));
            return result;
        }

        var lookup=hash(context.source.eventId,"SHA-256");
        var event=structKeyExists(catalogue.items,lookup) ? catalogue.items[lookup] : {};
        result=matchMetadata(event);
        result.metadataRevision=variables.metadataRevision;
        remember(variables.groupPrefix & group,result,createTimeSpan(0,3,0,0));
        return result;
    }

    // Preview only. URL and identity always come from the same stored submission.
    public struct function prepareExpressEvent(required string submissionId) {
        var context=storedContext(arguments.submissionId);
        if (structIsEmpty(context) OR structIsEmpty(context.source)) return {status="unsupported",draft={}};

        var catalogue=readCatalogue(context.catalogueUrl);
        var lookup=hash(context.source.eventId,"SHA-256");
        if (!catalogue.ok OR !structKeyExists(catalogue.items,lookup) OR structIsEmpty(catalogue.items[lookup])) {
            return {status="unavailable",draft={}};
        }
        var event=catalogue.items[lookup];
        var start=parseDay(textField(event,"startDate",32));
        var endText=textField(event,"endDate",32);
        var finish=len(endText) ? parseDay(endText) : start;
        if (isDate(start) AND isDate(finish) AND (dateDiff("d",start,finish) LT 0 OR dateDiff("d",start,finish) GT 31)) finish="";
        var location=resolvePlace(textField(event,"place",192),true);
        return {status="ready",draft={
            name=textField(event,"name",256),
            startDate=isDate(start) ? dateFormat(start,"yyyy-mm-dd") : "",
            endDate=isDate(finish) ? dateFormat(finish,"yyyy-mm-dd") : "",
            city=location.city,cityId=location.cityId,uf=location.state,
            organizer=textField(event,"organizer",256),routes=previewRoutes(context.source),publicUrl=context.publicUrl
        }};
    }

    private struct function storedContext(required string submissionId) {
        if (!reFindNoCase("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$",arguments.submissionId)) return {};
        var item=new services.ResultImportQueueService().submission(arguments.submissionId,true,0);
        if (!item.recordcount OR item.queue_status[1] NEQ "pendente" OR item.event_active[1]
            OR compareNoCase(trim(item.cod_timer[1]),"racezone") NEQ 0) return {};

        var source=new services.RaceTagQueueProcessor().automaticSource(item.url_resultado[1],item.external_event_id[1] ?: "",item.client_id[1],item.cod_timer[1]);
        if (structIsEmpty(source)) return {eventGroup=item.event_group[1],source={}};
        return {eventGroup=item.event_group[1],source=source,
            catalogueUrl=reReplace(source.eventUrl,"/data/[A-Za-z0-9_-]+/event\.json$","/data/events.json"),
            publicUrl=publicReference(item.url_resultado_publica[1] ?: "")};
    }

    private string function publicReference(required string value) {
        var raw=trim(arguments.value);
        if (!len(raw) OR len(raw) GT 2048) return "";
        try {
            var uri=createObject("java","java.net.URI").init(raw);
            if (compareNoCase(uri.getScheme() ?: "","https") EQ 0 AND NOT isNull(uri.getHost()) AND isNull(uri.getUserInfo())) return raw;
        } catch (any invalidUrl) {}
        return "";
    }

    private array function previewRoutes(required struct source) {
        var key=variables.prefix & "express-routes-" & hash(arguments.source.eventUrl,"SHA-256");
        var previous=readCache(key);
        if (structKeyExists(previous,"routes")) return previous.routes;

        var routes=[];
        var ready=false;
        try {
            var response=new services.RaceTagApprovedHostHttp().get(arguments.source.eventUrl,5,8*1024*1024);
            var payload=deserializeJSON(response.fileContent);
            var engine=new services.RaceTagQueueProcessor();
            if (engine.eventMatchesSource(payload,arguments.source.eventId,true) AND arrayLen(payload.routes) LTE 1000) {
                for (var route in payload.routes) {
                    if (!isStruct(route)) continue;
                    var name=textField(route,"n",96);
                    var distance=engine.formatRouteDistance(textField(route,"d",32));
                    var label=name & (len(name) AND len(distance) ? " · " : "") & distance;
                    if (len(label) AND !arrayFind(routes,label)) arrayAppend(routes,label);
                    if (arrayLen(routes) GTE 12) break;
                }
                ready=true;
            }
        } catch (any upstream) {
            routes=[];
        }
        remember(key,{routes=routes},ready ? createTimeSpan(0,0,10,0) : createTimeSpan(0,0,2,0));
        return routes;
    }

    // All candidates depend on the whitelisted catalog, never on a submitted display slug.
    private struct function readCatalogue(required string catalogueUrl) {
        var key=variables.prefix & "catalogue-" & hash(arguments.catalogueUrl,"SHA-256");
        var result=readCache(key);
        if (structKeyExists(result,"ok")) return result;

        result={ok=false,items={}};
        lock name=key type="exclusive" timeout="4" throwOnTimeout="false" {
            var previous=readCache(key);
            if (structKeyExists(previous,"ok")) {
                result=previous;
            } else {
                try {
                    var response=new services.RaceTagApprovedHostHttp().get(arguments.catalogueUrl,5,8*1024*1024,true);
                    var events=deserializeJSON(response.fileContent);
                    if (isArray(events) AND arrayLen(events) LTE 10000) {
                        for (var event in events) {
                            if (!isStruct(event)) continue;
                            var id=textField(event,"id",128);
                            if (!reFind("^[A-Za-z0-9_-]{1,128}$",id)) continue;
                            var eventKey=hash(id,"SHA-256");
                            if (structKeyExists(result.items,eventKey)) {
                                // A duplicate external identifier is not a safe basis for a suggestion.
                                result.items[eventKey]={};
                            } else {
                                result.items[eventKey]={name=textField(event,"name",256),place=textField(event,"place",192),organizer=textField(event,"organizer",256),
                                    startDate=textField(event,"startDate",32),endDate=textField(event,"endDate",32)};
                            }
                        }
                        result.ok=true;
                    }
                } catch (any upstream) {
                    result={ok=false,items={}};
                }
                remember(key,result,result.ok ? createTimeSpan(0,0,10,0) : createTimeSpan(0,0,5,0));
            }
        }
        return result;
    }

    private struct function matchMetadata(required struct event) {
        var title=textField(arguments.event,"name",256);
        var place=textField(arguments.event,"place",192);
        var start=parseDay(textField(arguments.event,"startDate",32));
        var suppliedEnd=textField(arguments.event,"endDate",32);
        var finish=len(suppliedEnd) ? parseDay(suppliedEnd) : start;
        var label=title & (isDate(start) ? " · " & dateFormat(start,"dd/mm/yyyy") : "") & (len(place) ? " · " & place : "");
        var result=emptySuggestion("insufficient",label);
        if (!len(title) OR !len(place) OR !isDate(start) OR !isDate(finish) OR dateDiff("d",start,finish) LT 0
            OR dateDiff("d",start,finish) GT 31) return result;

        var location=resolvePlace(place);
        if (!len(location.city) OR !len(location.state)) return result;
        result=new services.RaceTagCatalogMatcher().match(title,location.city,location.state,start,finish);
        result.externalLabel=label;
        return result;
    }

    private struct function resolvePlace(required string place, boolean resolveId=false) {
        var city=trim(arguments.place);
        var state="";
        var states="AC,AL,AP,AM,BA,CE,DF,ES,GO,MA,MT,MS,MG,PA,PB,PR,PE,PI,RJ,RN,RS,RO,RR,SC,SE,SP,TO";
        if (!len(city)) return {city="",cityId=0,state=""};
        var locationText=right(city,1) EQ ")" ? left(city,len(city)-1) : city;
        var suffix=len(locationText) GT 2 ? uCase(right(locationText,2)) : "";
        var beforeSuffix=len(suffix) ? left(locationText,len(locationText)-2) : "";
        // RaceTag providers use 'Cidade - UF', 'Cidade/UF', 'Cidade (UF)' and 'Cidade UF'.
        if (listFind(states,suffix) AND len(beforeSuffix) AND find(right(beforeSuffix,1)," /,(-")) {
            while (len(beforeSuffix) AND find(right(beforeSuffix,1)," /,(-")) {
                beforeSuffix=left(beforeSuffix,len(beforeSuffix)-1);
            }
            city=trim(beforeSuffix);
            state=suffix;
        } else {
            var inferred=queryExecute("SELECT min(uf) AS uf FROM public.tb_cidades
                WHERE regexp_replace(lower(public.unaccent(nome_cidade)), '[^a-z0-9]+', '', 'g') =
                      regexp_replace(lower(public.unaccent(CAST(:city AS text))), '[^a-z0-9]+', '', 'g')
                HAVING count(DISTINCT uf)=1",{city={value=city,cfsqltype="cf_sql_varchar"}},{timeout=3});
            if (inferred.recordcount) state=trim(inferred.uf[1]);
        }
        if (!listFind(states,state)) state="";
        var cityId=0;
        if (arguments.resolveId AND len(city) AND len(state)) {
            var matches=queryExecute("SELECT cod_cidade,nome_cidade FROM public.tb_cidades WHERE uf=:uf
                AND regexp_replace(lower(public.unaccent(nome_cidade)), '[^a-z0-9]+', '', 'g') =
                    regexp_replace(lower(public.unaccent(CAST(:city AS text))), '[^a-z0-9]+', '', 'g') LIMIT 2",{
                    city={value=city,cfsqltype="cf_sql_varchar"},uf={value=state,cfsqltype="cf_sql_varchar"}
                },{timeout=3});
            if (matches.recordcount EQ 1) {
                cityId=matches.cod_cidade[1];
                city=matches.nome_cidade[1];
            }
        }
        return {city=city,cityId=cityId,state=state};
    }

    private string function textField(required struct data, required string field, required numeric limit) {
        if (!structKeyExists(arguments.data,arguments.field) OR isNull(arguments.data[arguments.field])
            OR !isSimpleValue(arguments.data[arguments.field])) return "";
        return left(trim(reReplace(arguments.data[arguments.field] & "","[[:cntrl:]]+"," ","all")),arguments.limit);
    }

    private any function parseDay(required string value) {
        var day=left(arguments.value,10);
        if (!reFind("^20[0-9]{2}-[0-9]{2}-[0-9]{2}$",day) OR (len(arguments.value) GT 10 AND mid(arguments.value,11,1) NEQ "T")) return "";
        try {
            var dateValue=createDate(val(left(day,4)),val(mid(day,6,2)),val(right(day,2)));
            return dateFormat(dateValue,"yyyy-mm-dd") EQ day ? dateValue : "";
        } catch (any invalidDate) { return ""; }
    }

    private struct function emptySuggestion(required string status, string externalLabel="") {
        return {status=arguments.status,events=[],externalLabel=arguments.externalLabel};
    }

    private struct function readCache(required string key) {
        try {
            var value=cacheGet(arguments.key);
            if (!isNull(value) AND isStruct(value)) return value;
        } catch (any unavailable) {}
        return {};
    }

    private void function remember(required string key, required struct value, required numeric ttl) {
        try { cachePut(arguments.key,arguments.value,arguments.ttl); } catch (any unavailable) {}
    }
}
