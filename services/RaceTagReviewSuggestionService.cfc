component output="false" {
    variables.prefix="business-racetag-review-v2-" & hash(getApplicationMetadata().name ?: "business","SHA-256") & "-";
    // Invalidate older decisions without evicting reusable provider metadata.
    variables.groupPrefix=variables.prefix & "group-v2-";
    variables.metadataRevision="20261129-place";
    variables.sourcePreviewLimit=256 * 1024;
    variables.placeStateCodes="AC,AL,AP,AM,BA,CE,DF,ES,GO,MA,MT,MS,MG,PA,PB,PR,PE,PI,RJ,RN,RS,RO,RR,SC,SE,SP,TO";
    variables.placeStateNames={acre="AC",alagoas="AL",amapa="AP",amazonas="AM",bahia="BA",ceara="CE",
        "distrito federal"="DF","espirito santo"="ES",goias="GO",maranhao="MA","mato grosso"="MT",
        "mato grosso do sul"="MS","minas gerais"="MG",para="PA",paraiba="PB",parana="PR",pernambuco="PE",
        piaui="PI","rio de janeiro"="RJ","rio grande do norte"="RN","rio grande do sul"="RS",
        rondonia="RO",roraima="RR","santa catarina"="SC",sergipe="SE","sao paulo"="SP",tocantins="TO"};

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
        return analyzeContext(storedContext(arguments.submissionId),false);
    }

    public struct function compareSuggestion(required string submissionId,boolean includeConflicts=true) {
        var context=storedContext(arguments.submissionId);
        var comparison=analyzeContext(context,true);
        if (arguments.includeConflicts AND arrayLen(comparison.events)) {
            new services.ResultImportQueueService().addReviewConflicts(context.eventGroup,comparison.events);
        }
        if (!structKeyExists(comparison,"source")) comparison.source={};
        return comparison;
    }

    private struct function analyzeContext(required struct context, required boolean comparing) {
        if (structIsEmpty(context)) return emptySuggestion("unsupported");
        var group=context.eventGroup;
        if (structIsEmpty(context.source)) {
            var unsupported=emptySuggestion("unsupported");
            remember(variables.groupPrefix & group,unsupported,createTimeSpan(0,3,0,0));
            return unsupported;
        }
        // Refresh the ranking from the cached catalogue for comparisons: a
        // previous group decision may predate a change to the local event.
        if (!arguments.comparing) {
            var previous=cachedFor(group);
            if (previous.status NEQ "not_checked" AND previous.status NEQ "unsupported") return previous;
        }

        // Derive the catalog path solely from the technical URL accepted by the existing provider policy.
        var catalogue=readCatalogue(context.catalogueUrl);
        var result={};
        if (NOT catalogue.ok) {
            result=emptySuggestion("unavailable");
            remember(variables.groupPrefix & group,result,createTimeSpan(0,0,5,0));
            return result;
        }

        var lookup=hash(context.source.eventId,"SHA-256");
        var event=structKeyExists(catalogue.items,lookup) ? catalogue.items[lookup] : {};
        var metadata=eventMetadata(event);
        result=matchMetadata(metadata);
        result.metadataRevision=variables.metadataRevision;
        remember(variables.groupPrefix & group,result,createTimeSpan(0,3,0,0));
        if (!arguments.comparing) return result;

        var matcher=new services.RaceTagCatalogMatcher();
        var source={name=metadata.title,place=metadata.place,
            startDate=isDate(metadata.start) ? dateFormat(metadata.start,"yyyy-mm-dd") : "",
            endDate=isDate(metadata.finish) ? dateFormat(metadata.finish,"yyyy-mm-dd") : "",
            url=matcher.reviewUrl(context.source.eventUrl,true),publicUrl=matcher.reviewUrl(context.publicUrl),
            explicitState=metadata.location.explicitState,distances=[],authorization="unknown"};
        var choices=matcher.comparisonEvents(result.events,source,metadata.location);
        var status=result.status;
        if (arrayLen(choices)) {
            // Even a perfect URL pair is a suggestion for a human, not a
            // replacement for an existing result or proof of authorization.
            if (choices[1].urlMatch OR status NEQ "probable") status="review";
            var preview=routePreview(context.source);
            source.distances=preview.distances ?: [];
            source.incomplete=!structKeyExists(preview,"incomplete") OR preview.incomplete;
            source.authorization=preview.authorization ?: "unknown";
        } else if (arrayLen(result.events)) {
            status="no_match";
        }
        return {status=status,events=choices,source=source,externalLabel=result.externalLabel};
    }

    // Preview only. URL and identity always come from the same stored submission.
    public struct function prepareExpressEvent(required string submissionId) {
        var context=storedContext(arguments.submissionId);
        if (structIsEmpty(context) OR structIsEmpty(context.source)) return {status="unsupported",draft={}};

        var catalogue=readCatalogue(context.catalogueUrl);
        var lookup=hash(context.source.eventId,"SHA-256");
        if (!catalogue.ok OR !structKeyExists(catalogue.items,lookup) OR structIsEmpty(catalogue.items[lookup])) {
            // The operator may still enter the fields manually. Source validation and
            // the duplicate check remain mandatory when the draft is submitted.
            return {status="ready",draft={name="",startDate="",endDate="",city="",cityId=0,uf="",organizer="",
                routes=[],publicUrl=context.publicUrl,metadataAvailable=false}};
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
            organizer=textField(event,"organizer",256),routes=previewRoutes(context.source),publicUrl=context.publicUrl,metadataAvailable=true
        }};
    }

    // Called only by the authenticated, CSRF-protected modal action. The caller
    // cannot choose the URL or external event ID independently of the submission.
    public struct function inspectSource(required string submissionId) {
        var context=storedContext(arguments.submissionId,true);
        if (structIsEmpty(context)) return {status="unavailable",error="Esta submissão não está disponível para consulta no modal."};
        if (structIsEmpty(context.source)) return {status="unsupported",error="O endereço técnico deste envio não é uma origem RaceTag aceita para consulta."};

        var transport=new services.RaceTagApprovedHostHttp();
        var event={status="unavailable",text="",truncated=false};
        var catalogue={status="unavailable",text="",truncated=false};
        try {
            var eventResponse=transport.get(context.source.eventUrl,5,8*1024*1024);
            event=describeEventJson(eventResponse.fileContent,context.source.eventId,context.source.approvedAlias);
        } catch (any eventUnavailable) {}
        try {
            var catalogueResponse=transport.get(context.catalogueUrl,5,8*1024*1024,true);
            catalogue=describeCatalogueEvent(catalogueResponse.fileContent,context.source.eventId);
        } catch (any catalogueUnavailable) {}
        return {status="ok",event=event,catalogue=catalogue};
    }

    public struct function describeEventJson(required string body, required string eventId, required boolean requireId) {
        try {
            var payload=deserializeJSON(arguments.body);
            if (!isStruct(payload)) return sourcePreview("invalid", "", "O arquivo não contém um objeto JSON de prova.");
            if (!structKeyExists(payload,"id") OR isNull(payload.id)) {
                if (arguments.requireId) return sourcePreview("invalid",arguments.body,"O arquivo não informa o ID da prova.");
            } else if (!isSimpleValue(payload.id) OR compare(payload.id & "",arguments.eventId) NEQ 0) {
                return sourcePreview("invalid",arguments.body,"O ID no arquivo é diferente do ID no endereço técnico recebido.");
            }
            return sourcePreview("ok",arguments.body);
        } catch (any invalidJson) {
            return sourcePreview("invalid", "", "A origem não retornou um objeto JSON válido.");
        }
    }

    public struct function describeCatalogueEvent(required string body, required string eventId) {
        try {
            var events=deserializeJSON(arguments.body);
            if (!isArray(events) OR arrayLen(events) GT 10000) {
                return sourcePreview("invalid", "", "O catálogo não é uma lista de eventos no formato aceito.");
            }
            var found=false;
            var matching={};
            for (var item in events) {
                if (isStruct(item) AND structKeyExists(item,"id") AND !isNull(item.id)
                    AND isSimpleValue(item.id) AND compare(item.id & "",arguments.eventId) EQ 0) {
                    if (found) return sourcePreview("ambiguous");
                    matching=item;
                    found=true;
                }
            }
            return found ? sourcePreview("ok",serializeJSON(matching)) : sourcePreview("not_found");
        } catch (any invalidJson) {
            return sourcePreview("invalid", "", "A origem não retornou um catálogo JSON válido.");
        }
    }

    private struct function sourcePreview(required string status, string body="", string message="") {
        return {status=arguments.status,text=left(arguments.body,variables.sourcePreviewLimit),
            truncated=len(arguments.body) GT variables.sourcePreviewLimit,message=arguments.message};
    }

    private struct function storedContext(required string submissionId, boolean allowLinked=false) {
        if (!reFindNoCase("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$",arguments.submissionId)) return {};
        var item=new services.ResultImportQueueService().submission(arguments.submissionId,true,0);
        if (!item.recordcount OR item.queue_status[1] NEQ "pendente" OR (!arguments.allowLinked AND item.event_active[1])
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
        return routePreview(arguments.source).routes;
    }

    private struct function routePreview(required struct source) {
        var key=variables.prefix & "express-routes-" & hash(arguments.source.eventUrl,"SHA-256");
        var previous=readCache(key);
        if (structKeyExists(previous,"routes")) return previous;

        var routes=[];
        var distances=[];
        var authorization="unknown";
        var incomplete=false;
        var ready=false;
        try {
            var response=new services.RaceTagApprovedHostHttp().get(arguments.source.eventUrl,5,8*1024*1024);
            var payload=deserializeJSON(response.fileContent);
            var engine=new services.RaceTagQueueProcessor();
            if (engine.eventMatchesSource(payload,arguments.source.eventId,true) AND arrayLen(payload.routes) LTE 1000) {
                var state=engine.authorization(payload).eventState;
                authorization=state EQ "enabled" ? "yes" : (state EQ "disabled" ? "no" : "unknown");
                for (var route in payload.routes) {
                    if (!isStruct(route)) {
                        incomplete=true;
                        continue;
                    }
                    var meters=textField(route,"d",32);
                    var distance=engine.formatRouteDistance(meters);
                    if (!len(distance)) incomplete=true;
                    if (len(distance) AND !arrayFind(distances,val(meters))) arrayAppend(distances,val(meters));
                    if (arrayLen(routes) GTE 12) continue;
                    var name=textField(route,"n",96);
                    var label=name & (len(name) AND len(distance) ? " · " : "") & distance;
                    if (len(label) AND !arrayFind(routes,label)) arrayAppend(routes,label);
                }
                arraySort(distances,"numeric");
                ready=true;
            }
        } catch (any upstream) {
            routes=[];
            distances=[];
            authorization="unknown";
        }
        var preview={routes=routes,distances=distances,authorization=authorization,incomplete=incomplete OR !ready};
        remember(key,preview,ready ? createTimeSpan(0,0,10,0) : createTimeSpan(0,0,2,0));
        return preview;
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

    private struct function eventMetadata(required struct event) {
        var title=textField(arguments.event,"name",256);
        var place=textField(arguments.event,"place",192);
        var start=parseDay(textField(arguments.event,"startDate",32));
        var suppliedEnd=textField(arguments.event,"endDate",32);
        var finish=len(suppliedEnd) ? parseDay(suppliedEnd) : start;
        var label=title & (isDate(start) ? " · " & dateFormat(start,"dd/mm/yyyy") : "") & (len(place) ? " · " & place : "");
        return {title=title,place=place,start=start,finish=finish,label=label,location=resolvePlace(place)};
    }

    private struct function matchMetadata(required struct metadata) {
        var event=arguments.metadata;
        if (!len(event.title) OR !len(event.location.city) OR !len(event.location.state)
            OR !isDate(event.start) OR !isDate(event.finish)) return emptySuggestion("insufficient",event.label);
        var result=new services.RaceTagCatalogMatcher().match(event.title,event.location.city,event.location.state,event.start,event.finish);
        result.externalLabel=event.label;
        return result;
    }

    private string function foldedPlace(required string value) {
        var normalized=createObject("java","java.text.Normalizer").normalize(lCase(arguments.value),
            createObject("java","java.text.Normalizer$Form").valueOf("NFD"));
        var plain=createObject("java","java.lang.String").init(normalized).replaceAll("\p{M}+","");
        return trim(reReplace(plain,"[^a-z0-9]+"," ","all"));
    }

    private struct function placeStateSuffix(required string value) {
        var text=right(arguments.value,1) EQ ")" ? trim(left(arguments.value,len(arguments.value)-1)) : arguments.value;
        var match={};
        var separators=" /,(-";
        // The official UF names all fit here. Try suffixes longest last, without
        // folding the original city name or accepting embedded substrings.
        for (var boundary=len(text)-1;boundary GT 1 AND len(text)-boundary LTE 30;boundary--) {
            if (!find(mid(text,boundary,1),separators)) continue;
            var suffix=foldedPlace(mid(text,boundary+1,len(text)-boundary));
            var named=structKeyExists(variables.placeStateNames,suffix);
            var state=named ? variables.placeStateNames[suffix] : uCase(suffix);
            if (!listFind(variables.placeStateCodes,state)) continue;
            var cut=boundary;
            var punctuation=false;
            while (cut GT 0 AND find(mid(text,cut,1),separators)) {
                if (mid(text,cut,1) NEQ " ") punctuation=true;
                cut--;
            }
            if (cut GT 0) match={city=left(text,cut),state=state,named=named,punctuation=punctuation};
        }
        return match;
    }

    private query function placeCityMatches(required array names, string state="") {
        return queryExecute("WITH keys AS (
            SELECT DISTINCT regexp_replace(lower(public.unaccent(value)), '[^a-z0-9]+', '', 'g') AS city_key
            FROM jsonb_array_elements_text(CAST(:names AS jsonb))
        ) SELECT DISTINCT c.cod_cidade,c.nome_cidade,upper(trim(c.uf)) AS uf,k.city_key
          FROM public.tb_cidades c JOIN keys k
            ON regexp_replace(lower(public.unaccent(c.nome_cidade)), '[^a-z0-9]+', '', 'g')=k.city_key
          WHERE k.city_key<>'' AND (:uf='' OR upper(trim(c.uf))=:uf)",{
              names={value=serializeJSON(arguments.names),cfsqltype="cf_sql_varchar"},
              uf={value=arguments.state,cfsqltype="cf_sql_varchar"}
          },{timeout=3});
    }

    private struct function exactPlace(required string city, required query matches, required boolean resolveId, string suppliedState="") {
        var result={city=arguments.city,state="",cityId=0,explicitState=false};
        var states={};
        for (var row in arguments.matches) states[row.uf]=true;
        if (structCount(states) EQ 1 AND listFind(variables.placeStateCodes,arguments.matches.uf[1])) {
            result.state=arguments.matches.uf[1];
            // A venue prefix may disappear when resolving the city. Only the
            // provider's actual suffix, never a city lookup, proves the UF.
            result.explicitState=result.state EQ arguments.suppliedState;
            if (arguments.resolveId AND arguments.matches.recordcount EQ 1) {
                result.city=arguments.matches.nome_cidade[1];
                result.cityId=arguments.matches.cod_cidade[1];
            }
        }
        return result;
    }

    private struct function resolvePlace(required string place, boolean resolveId=false) {
        // Use Java's regexp engine for Unicode spaces and dashes on both CF runtimes.
        var city=createObject("java","java.lang.String").init(arguments.place).replaceAll("[\p{Z}\s]+"," ");
        city=trim(createObject("java","java.lang.String").init(city).replaceAll("[\p{Pd}\u2212]","-"));
        if (!len(city)) return {city="",cityId=0,state="",explicitState=false};
        var suffix=placeStateSuffix(city);
        var state=structIsEmpty(suffix) ? "" : suffix.state;

        // A full state name may actually belong to the municipality name: e.g.
        // Conceição do Pará/MG or Bom Jesus do Tocantins in more than one UF.
        if (!len(state) OR (suffix.named AND !suffix.punctuation)) {
            var whole=placeCityMatches([city]);
            if (whole.recordcount) return exactPlace(city,whole,arguments.resolveId);
        }
        if (len(state)) city=suffix.city;

        // Providers sometimes send a stage label before the city. Consider only
        // explicitly delimited components and accept a verified, unique last city.
        var pieces=listToArray(reReplace(city,"\s+-\s*|\s*-\s+|[,/()]","|","all"),"|");
        if (len(state) AND (arguments.resolveId OR arrayLen(pieces) GT 1)) {
            var direct=placeCityMatches([city],state);
            if (direct.recordcount) return exactPlace(city,direct,arguments.resolveId,state);
        }
        if (arrayLen(pieces) GTE 2 AND arrayLen(pieces) LTE 8) {
            var related=placeCityMatches(pieces);
            var last=trim(pieces[arrayLen(pieces)]);
            if (related.recordcount EQ 1 AND related.city_key[1] EQ replace(foldedPlace(last)," ","","all")
                AND (!len(state) OR state EQ related.uf[1])) {
                return exactPlace(related.nome_cidade[1],related,arguments.resolveId,state);
            }
        }
        return {city=city,cityId=0,state=state,explicitState=len(state) GT 0};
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
