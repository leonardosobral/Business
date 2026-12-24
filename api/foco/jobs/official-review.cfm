<cfif getBaseTemplatePath() EQ getCurrentTemplatePath()><cfheader statuscode="404"><cfabort></cfif>
<cfinclude template="official-research.cfm" />
<cfinclude template="official-coverage.cfm" />
<cfscript>
// The request cache never leaves this job. Only the selected host and rule are retained.
function focoOfficialBody(required string url,required struct pool) {
    var safe=focoOfficialURL(url);
    if (!len(safe)) return "";
    var key=hash(safe,"SHA-256");
    if (structKeyExists(pool.cache,key)) {
        if(!len(pool.cache[key]))pool.unavailable=true;
        return pool.cache[key];
    }
    if (pool.remaining LTE 0 OR pool.spent GTE 12000 OR getTickCount()-pool.started GTE 65000) {
        pool.unavailable=true;
        return "";
    }
    var started=getTickCount();
    pool.remaining--;
    pool.used++;
    pool.cache[key]=focoOfficialFetch(safe);
    if(!len(pool.cache[key]))pool.unavailable=true;
    pool.spent+=getTickCount()-started;
    return pool.cache[key];
}

function focoOfficialName(required string name) {
    var result=focoNormalize(name);
    result=reReplace(result,"^races com br ","");
    return trim(reReplace(result,"(^| )20[0-9]{2}$",""));
}

function focoOfficialSameName(required string a,required string b) {
    var x=focoOfficialName(a);
    var y=focoOfficialName(b);
    return len(x) GTE 6 AND x EQ y AND focoKids(x) EQ focoKids(y);
}

function focoOfficialYearConflict(required string title,required string day) {
    for(var yearFound in reMatch("\b20[0-9]{2}\b",title)){
        if(yearFound NEQ left(day,4))return true;
    }
    return false;
}

function focoOfficialNodes(required any data,required struct nodes,numeric depth=0) {
    if (depth GT 4 OR arrayLen(nodes.events) GT 1) return;
    if (isArray(data)) {
        if (arrayLen(data) GT 40) { arrayAppend(nodes.events,{});arrayAppend(nodes.events,{});return; }
        for(var item in data) focoOfficialNodes(item,nodes,depth+1);
    } else if(isStruct(data)) {
        if(reFindNoCase("(^|/)(SportsEvent|Event)$",focoStructValue(data,"@type"))) arrayAppend(nodes.events,data);
        if(structKeyExists(data,"@graph")) focoOfficialNodes(data["@graph"],nodes,depth+1);
    }
}

// A single Event/SportsEvent. Never combine a title from one card with another card's date.
function focoOfficialPage(required string body, required string host, required struct race) {
    var doc=createObject("java","org.jsoup.Jsoup").parse(body);
    var blocks=doc.select("script[type=application/ld+json]");
    var nodes={events=[]};
    if(blocks.size() GT 12) return {};
    for(var n=0;n LT blocks.size();n++){
        var raw=trim(blocks.get(javaCast("int",n)).data());
        if(len(raw) AND len(raw) LTE 120000 AND isJSON(raw)) focoOfficialNodes(deserializeJSON(raw),nodes);
    }
    var city=focoNormalize(race.city);
    var uf=focoNormalize(race.uf);
    if(arrayLen(nodes.events) GT 1 OR !len(city) OR !len(uf)) return {};
    var name="";
    var day="";
    var place="";
    var clock="";
    if(arrayLen(nodes.events)){
        var entry=nodes.events[1];
        name=focoStructValue(entry,"name");
        if(!focoOfficialSameName(name,race.name))return {};
        var status=focoStructValue(entry,"eventStatus");
        if(len(status) AND !reFindNoCase("(^|/)(EventScheduled|EventRescheduled)$",status))return {contradiction=true};
        var location=focoStructValue(entry,"location",{});
        var address=focoStructValue(location,"address",{});
        var town="";
        var region="";
        place=focoNormalize(focoStructValue(location,"name"));
        if(isStruct(address)){
            town=focoNormalize(focoStructValue(address,"addressLocality"));
            region=focoResearchUF(focoNormalize(focoStructValue(address,"addressRegion")));
            place=trim(place & " " & focoNormalize(focoStructValue(address,"streetAddress")));
        }else if(isSimpleValue(address) AND host EQ "www.portaldascorridas.com.br"
            AND find(" " & city & " " & uf & " "," " & focoNormalize(address) & " ")){
            place=trim(place & " " & focoNormalize(address));
        }else return {};
        if(len(town) AND town NEQ city OR len(region) AND region NEQ uf)return {contradiction=true};
        if((!len(town) OR !len(region)) AND !find(" " & city & " " & uf & " "," " & place & " "))return {};
        var start=focoStructValue(entry,"startDate");
        if(!reFind("^[0-9]{4}-[01][0-9]-[0-3][0-9](T| |$)",start))return {};
        day=left(start,10);
        if(reFind("^[0-9-]{10}T[0-2][0-9]:[0-5][0-9]",start))clock=mid(start,12,5);
    } else if(listFind("sympla.com.br,www.sympla.com.br",host)){
        // Sympla's event card, including a labelled venue and the start rather than the end.
        name=reReplaceNoCase(doc.title()," em [^|]+ - Sympla$","");
        if(!focoOfficialSameName(name,race.name))return {};
        var text=focoNormalize(left(doc.body().text(),1000));
        var marker=" evento presencial em ";
        var atPos=find(marker,text);
        var startPos=find(focoNormalize(name),text);
        if(!startPos OR !atPos OR atPos LTE startPos OR atPos-startPos GT 360)return {};
        var header=mid(text,startPos,atPos-startPos);
        var dateRow=reFind(" de ([0-9]{1,2}) de ([a-z]+) de (20[0-9][0-9]) as ([0-2][0-9])h([0-5][0-9])",header,1,true);
        if(!dateRow.pos[1])return {};
        var monthNum=listFind("janeiro,fevereiro,marco,abril,maio,junho,julho,agosto,setembro,outubro,novembro,dezembro",dateRow.match[3]);
        if(!monthNum)return {};
        day=dateRow.match[4]&"-"&numberFormat(monthNum,"00")&"-"&numberFormat(dateRow.match[2],"00");
        clock=dateRow.match[5]&":"&dateRow.match[6];
        var addressLine=mid(text,atPos+len(marker),180)&" ";
        var endPos=find(" "&city&" "&uf&" ",addressLine);
        if(endPos LTE 6)return {};
        place=trim(left(addressLine,endPos-1));
    } else if(listFind("chiprun.com.br,www.chiprun.com.br,centralderesultados.com.br,www.centralderesultados.com.br",host)){
        name=trim(reReplaceNoCase(doc.title(),"(^Central de Resultados [|] | [–-] ChipRun$)","","all"));
        if(!focoOfficialSameName(name,race.name))return {};
        var card=focoNormalize(left(doc.body().text(),430));
        var d=dateFormat(race.firstday,"dd mm yyyy");
        var title=focoNormalize(name);
        if(!find(title & " " & city & " " & d,card) AND !find(title & " " & d & " " & city,card))return {};
        day=race.firstday;
    } else return {};
    if(focoOfficialYearConflict(name,day) OR focoOfficialYearConflict(race.name,day))return {contradiction=true};
    if(day LT race.firstday OR day GT race.lastday)return {contradiction=true,otherDate=day};
    return {host=host,name=name,day=day,venue=place,clock=clock};
}

function focoOfficialCalendar(required string body,required string host,required struct race) {
    var data=deserializeJSON(body);
    var rows=[];
    var targetCity=focoNormalize(race.city & " " & race.uf);
    for(var group in ["listEventos","listResults"]){
        var entries=focoStructValue(data,group,[]);
        if(!isArray(entries) OR arrayLen(entries) GT 1500)return {};
        for(var entry in entries){
            var name=focoStructValue(entry,"eve_nome",focoStructValue(entry,"nome"));
            if(!focoOfficialSameName(name,race.name))continue;
            var city=trim(focoStructValue(entry,"eve_cidade",focoStructValue(entry,"cidade")) & " " & focoStructValue(entry,"eve_estado"));
            if(focoNormalize(city) NEQ targetCity)continue;
            var stamp=focoStructValue(entry,"eve_data_evento",focoStructValue(entry,"data"));
            if(!reFind("^[0-3][0-9]/[01][0-9]/20[0-9]{2}$",stamp))continue;
            var day=right(stamp,4)&"-"&mid(stamp,4,2)&"-"&left(stamp,2);
            if(day LT race.firstday OR day GT race.lastday OR focoOfficialYearConflict(name,day)
                OR focoOfficialYearConflict(race.name,day))continue;
            if(reFindNoCase("cancelad|adiad",focoStructValue(entry,"status") & " " & name))return {contradiction=true};
            arrayAppend(rows,{host=host,name=name,day=day,venue="",clock=""});
        }
    }
    return arrayLen(rows) EQ 1 ? rows[1] : {};
}

function focoOfficialRace(required struct race,required struct pool){
    var visited={};
    var hits={};
    for(var link in focoStructValue(race,"urls",[])){
        var url=trim(link);
        if(reFindNoCase("^https://result(ados)?[.]racetag[.]com[.]br/trichip/##/",url))url="https://www.trichip.com.br/evento/";
        if(reFindNoCase("^https://(www[.])?incentivoesporte[.]com[.]br/##/evento/",url))url="https://incentivoesporte.com.br/evento/";
        var safe=focoOfficialURL(url);
        if(!len(safe) OR reFindNoCase("/(login|redirecionar|g-live[.]html|index[.]php|resultados/?$|inscricao/categoria[.]aspx)",safe))continue;
        var host=lCase(listGetAt(safe,2,"/"));
        if(find("focoradical.com.br",host))continue;
        var provider=listFirst(reReplace(host,"^www[.]",""),".");
        var calendar=listFind("lmdeventosesportivos,trichip,incentivoesporte",provider);
        if(calendar){
            host=(provider EQ "incentivoesporte" ? "" : "www.") & provider & ".com.br";
            safe="https://" & host & "/session/" & dateFormat(now(),"yyyymmdd") & "_" & provider & "_events.json";
        }
        if(structKeyExists(visited,safe))continue;
        if(structCount(visited) GTE 2)break;
        visited[safe]=true;
        try {
            var body=focoOfficialBody(safe,pool);
            if(!len(body))continue;
            var record=calendar ? focoOfficialCalendar(body,host,race) : focoOfficialPage(body,host,race);
            record.pageKey=hash(safe,"SHA-256");
            if(structKeyExists(record,"contradiction"))return record;
            if(!structKeyExists(record,"day"))continue;
            if(structKeyExists(hits,"day") AND (record.day NEQ hits.day
                OR (len(hits.clock) AND len(record.clock) AND hits.clock NEQ record.clock)
                OR (len(hits.venue) AND len(record.venue) AND hits.venue NEQ record.venue)))return {contradiction=true};
            if(structIsEmpty(hits))hits=record;
        } catch(any unusable){continue;}
    }
    return hits;
}

// Only the two aggregate totals leave the database. Disjoint results alone prove nothing.
function focoSharedFinishers(required numeric firstId,required numeric secondId) {
    var q=queryExecute("WITH finishers AS (
        SELECT DISTINCT id_evento,lower(trim(nome)) AS athlete,num_peito,tempo_total
        FROM tb_resultados WHERE id_evento IN (:a,:b) AND concluinte
          AND length(trim(nome))>3 AND num_peito IS NOT NULL AND tempo_total IS NOT NULL
        ), overlap AS (
        SELECT count(*) AS shared FROM finishers a WHERE a.id_evento=:a AND EXISTS
          (SELECT 1 FROM finishers b WHERE b.id_evento=:b AND b.athlete=a.athlete
            AND b.num_peito=a.num_peito AND b.tempo_total=a.tempo_total))
        SELECT shared,(SELECT count(*) FROM finishers WHERE id_evento=:a) AS total_a,
            (SELECT count(*) FROM finishers WHERE id_evento=:b) AS total_b FROM overlap",
        {a={value=firstId,cfsqltype="cf_sql_integer"},b={value=secondId,cfsqltype="cf_sql_integer"}},{timeout=3});
    return q.shared[1] GTE 50 AND q.shared[1] GTE 0.98*max(q.total_a[1],q.total_b[1]);
}

function focoOfficialCollect(required array candidates, required struct context,required struct baseline,
                             required boolean enabled,required struct pool){
    var study={};
    if(!enabled OR !arrayLen(candidates) OR baseline.mode EQ "previously_rejected")return study;
    var t=context.target;
    var contenders=[];
    for(var c in candidates){
        if(structKeyExists(context.blocked,c.competitionId) OR structKeyExists(t.links,c.competitionId))continue;
        if(c.exactDate AND c.exactPlace AND c.exactUf AND c.score GTE 80)arrayAppend(contenders,c);
    }
    if(!arrayLen(contenders))return study;
    pool.unavailable=false;
    pool.research=false;
    study.stamp=hash(serializeJSON(context),"SHA-256");
    study.target=focoOfficialRace(t,pool);
    study.owner={};
    study.retire="";
    study.sameResults=false;
    if(arrayLen(contenders) NEQ 1)return study;
    var g=contenders[1].competitionId;
    if(!structKeyExists(context.owners,g))return study;
    var owner=context.owners[g];
    study.gallery=g;
    study.owner=focoOfficialRace(owner,pool);
    if(baseline.status NEQ "conflict")return study;

    if(t.runners GTE 50 AND owner.runners GTE 50 AND min(t.runners,owner.runners) GTE max(t.runners,owner.runners)*0.98
        AND !owner.separate AND !compare(t.firstday,owner.firstday) AND t.uf EQ owner.uf AND focoNormalize(t.city) EQ focoNormalize(owner.city)){
        try{
            study.sameResults=focoSharedFinishers(t.id,owner.id);
        } catch(any noResults){study.sameResults=false;}
    }
    if(!study.sameResults AND arrayLen(candidates) EQ 1 AND structIsEmpty(t.links)
        AND !structKeyExists(context.unsafe,g) AND !structKeyExists(study.target,"contradiction")
        AND !structKeyExists(study.owner,"contradiction")){
        try {
            study.extra=focoCoverage(contenders[1],context,owner,study,pool);
            if(structIsEmpty(study.extra))study.extra=focoResearch(contenders[1],context,owner,study,pool);
        } catch(any unusableEvidence){study.extra={};}
        study.retry=pool.research AND pool.unavailable AND structIsEmpty(study.extra);
    }
    // A failed search, HTTP error or missing photo is never proof of cancellation.
    if(structCount(t.links) NEQ 1 OR t.manual OR t.note OR !structKeyExists(t.links,t.badge)
        OR t.links[t.badge] NEQ "legacy_badge" OR !reFind("^[1-9][0-9]{0,11}$",t.badge)
        OR structKeyExists(context.blocked,t.badge) OR structKeyExists(context.owners,t.badge))return study;
    var id=t.badge;
    var state=focoOfficialBody("https://www.focoradical.com.br/busca-numero?type=1&competition_id=" & id,pool);
    if(state EQ "cancelada:" & id)study.retire=id;
    var path=left(state,7) EQ "evento:" ? mid(state,8,len(state)) : "";
    if(!len(study.retire) AND reFind("^[0-9]{8}-[a-z0-9-]+$",path)){
        try{
            var body=focoOfficialBody("https://www.focoradical.com.br/evento/" & path,pool);
            if(len(body)){
                var doc=createObject("java","org.jsoup.Jsoup").parse(body);
                if(findNoCase(" - Encerrada",doc.title()) AND find("vendas encerradas",focoNormalize(doc.select("h2").text()))
                    AND find("as fotos deste evento nao estao mais disponiveis",focoNormalize(doc.select("h3").text())))study.retire=id;
            }
        }catch(any unknown){study.retire="";}
    }
    return study;
}

function focoOfficialHold(required boolean occupied){
    return {status=occupied ? "conflict" : "review",mode=occupied ? "competition_conflict" : "candidate_review",
        message="A fonte oficial diverge do cadastro. Conferir a edição, o local e a data.",source=0,links=[],ignored=[],selected={}};
}

// Two current, differently named albums at the same place on the same day.
// The original badge must already be the other album and its publication
// must fall after the official start. Never pick a replacement by score.
function focoOfficialReplacement(required struct choice,required array candidates,required struct context,
                                 required struct owner,required struct proof){
    var g=owner.badge;
    if(!len(g) OR g EQ choice.competitionId OR structCount(owner.links) NEQ 2
        OR !structKeyExists(owner.links,g) OR owner.links[g] NEQ "auto_high_score"
        OR !structKeyExists(context.owners,g) OR context.owners[g].id NEQ owner.id
        OR structKeyExists(context.blocked,g) OR structKeyExists(context.unsafe,g)
        OR !len(focoStructValue(proof,"clock")) OR !owner.runners OR !context.target.runners
        OR owner.matched NEQ choice.competitionId OR !owner.manual)return "";
    var published=focoStructValue(choice.data,"launch_date");
    var dateKey=left(choice.competitionDate,10);
    if(left(published,10) NEQ dateKey OR !isDate(published) OR !isDate(dateKey & " " & proof.clock)
        OR dateDiff("n",published,dateKey & " " & proof.clock) LT 120)return "";
    for(var other in candidates){
        if(other.competitionId NEQ g OR !other.exactDate OR !other.exactPlace OR !other.exactUf
            OR left(other.competitionDate,10) NEQ dateKey OR compare(g,toString(focoStructValue(other.data,"id"))) NEQ 0
            OR !len(trim(focoStructValue(other.data,"competition_path"))) OR focoStructValue(other.data,"photos",0) NEQ 1)continue;
        var otherTime=focoStructValue(other.data,"launch_date");
        var ownName=reReplace(focoOfficialName(owner.name),"^[0-9]{1,2} ","");
        if(ownName EQ focoOfficialName(other.competitionName) AND !focoOfficialYearConflict(other.competitionName,dateKey)
            AND left(otherTime,10) EQ dateKey AND isDate(otherTime) AND dateDiff("n",dateKey & " " & proof.clock,otherTime) GT 0)return g;
    }
    return "";
}

function focoOfficialPlan(required array candidates,required struct context,required numeric threshold,
                          required boolean enabled,required struct study){
    var plan=focoPlan(candidates,context,threshold,enabled);
    if(!enabled OR structIsEmpty(study))return plan;
    if(compare(study.stamp,hash(serializeJSON(context),"SHA-256")) NEQ 0){
        if(plan.source OR arrayLen(plan.links))return focoOfficialHold(structCount(context.owners) GT 0);
        return plan;
    }
    var t=context.target;
    var g=focoStructValue(study,"gallery");
    var targetProof=study.target;
    var ownerProof=study.owner;
    if((focoStructValue(t,"pastLegacy",false) OR len(study.retire)) AND len(g)
        AND focoEdition(focoNormalize(t.name)) AND focoEdition(focoNormalize(context.owners[g].name))
        AND focoEdition(focoNormalize(t.name)) NEQ focoEdition(focoNormalize(context.owners[g].name)))return focoOfficialHold(true);
    // A shared registration page can confirm a new date while disagreeing with the old one.
    var rescheduled=len(g) AND focoStructValue(context.owners[g],"sharedRegistration",false) AND structKeyExists(ownerProof,"otherDate")
        AND ownerProof.otherDate EQ focoStructValue(targetProof,"day") AND structKeyExists(targetProof,"pageKey")
        AND !compare(targetProof.pageKey,ownerProof.pageKey);
    if(structKeyExists(targetProof,"contradiction") OR (structKeyExists(ownerProof,"contradiction") AND !rescheduled))
        return focoOfficialHold(len(g) GT 0 OR plan.status EQ "conflict");
    if(plan.status NEQ "conflict" OR !len(g) OR !structKeyExists(context.owners,g) OR t.manual OR t.note
        OR len(t.dupe) OR !t.eligible OR !t.active OR structKeyExists(context.unsafe,g))return plan;
    var o=context.owners[g];
    if(!o.eligible OR !o.active OR !structKeyExists(o.links,g) OR o.note OR !listFind("review,conflict,linked,not_found",o.state))return plan;
    var choice={};
    for(var item in candidates){
        if(item.competitionId EQ g)choice=item;
        else if(!structKeyExists(context.blocked,item.competitionId)){
            // A low-scoring unrelated race is safe only when it already has its own owner.
            if(!structKeyExists(context.owners,item.competitionId) OR item.score GTE min(80,threshold)
                OR focoTitleEvidence(focoNormalize(item.competitionName),focoNormalize(item.place),t).name)return plan;
        }
    }
    if(structIsEmpty(choice) OR choice.score LT max(80,threshold) OR !choice.exactPlace OR !choice.exactUf OR !choice.exactDate
        OR !reFind("^[1-9][0-9]{0,11}$",g) OR compare(g,toString(focoStructValue(choice.data,"id"))) NEQ 0
        OR !len(trim(focoStructValue(choice.data,"competition_path"))) OR focoStructValue(choice.data,"photos",0) NEQ 1)return plan;
    var title=focoNormalize(choice.competitionName);
    var whenHeld=left(choice.competitionDate,10);
    var inTarget=focoStructValue(targetProof,"day") EQ whenHeld;
    var inOwner=focoStructValue(ownerProof,"day") EQ whenHeld;
    var sameDay=whenHeld GTE o.firstday AND whenHeld LTE o.lastday;
    var sameCity=focoNormalize(o.city) EQ focoNormalize(t.city) AND o.uf EQ t.uf;
    var kids=focoKids(focoNormalize(o.name));
    var hasOld=structCount(t.links) GT 0;
    var mainName=focoOfficialSameName(choice.competitionName,t.name);
    var ownerName=focoOfficialSameName(choice.competitionName,o.name);
    var evidence=focoTitleEvidence(title,focoNormalize(t.city),t);
    var site=inTarget ? targetProof.host : (inOwner ? ownerProof.host : "");
    var extra=focoStructValue(study,"extra",{});
    var move=focoStructValue(extra,"action") EQ "move";
    var keep=focoStructValue(extra,"action") EQ "keep";
    var shared=keep AND extra.rule EQ "both_categories";
    if(focoOfficialYearConflict(title,whenHeld) OR (focoKids(title) AND !shared) OR focoKids(focoNormalize(t.name)))return plan;
    if(focoStructValue(extra,"action") EQ "wait"){
        plan.mode="official_wait_photos";
        plan.message="Galeria sem fotos publicadas. Conferir novamente após a prova.";
        return plan;
    }
    if(move OR keep)site=extra.host;
    var matchRunners=study.sameResults AND t.runners GTE 50 AND o.runners GTE 50;
    if(!len(site) AND !matchRunners)return plan;
    var sameRecord=matchRunners AND (o.dupe EQ t.id OR focoOfficialSameName(t.name,o.name) OR o.sharedRegistration);
    var expanded=inOwner AND !inTarget AND mainName AND listLen(title," ") GTE 3 AND focoEdition(title)
        AND !findNoCase("supercrono.com.br/resultados/result/",t.proof)
        AND find(title & " ",focoNormalize(o.name)) EQ 1 AND t.runners GT 0 AND o.runners GT 0 AND o.badge EQ g;
    var shortGallery=trim(reReplace(title," " & focoNormalize(o.city) & " [0-9]{2} [0-9]{2} 20[0-9]{2}$",""));
    var spelling=focoTitleEvidence(shortGallery,focoNormalize(o.city),o);
    var sameSpelling=shortGallery EQ focoOfficialName(o.name) OR (spelling.spelling EQ 1 AND spelling.name GTE 1
        AND spelling.name+1 EQ spelling.total AND listLen(shortGallery," ") EQ listLen(focoOfficialName(o.name)," "));
    var compatible=inOwner AND (ownerName OR expanded OR (hasOld AND (sameSpelling OR inTarget AND o.sharedRegistration)));
    if((!kids OR shared) AND !o.separate AND sameDay AND sameCity AND (!len(o.dupe) OR o.dupe EQ t.id)
        AND (sameRecord OR compatible OR keep) AND !structKeyExists(ownerProof,"contradiction")
        AND (!hasOld OR len(study.retire))){
        plan.status="dismissed";
        plan.mode="auto_official_owner";
        plan.retire=study.retire;
        plan.evidence=len(site)?site:"resultados coincidentes";
        plan.message="Galeria " & g & " confirmada no evento " & o.id & " por " & plan.evidence & ".";
        if(shared)plan.message="A Foco identifica as duas provas na galeria " & g & ". O titular e as referências nos dois cadastros foram mantidos.";
        return plan;
    }
    var replacement=inOwner AND sameDay AND sameCity ? focoOfficialReplacement(choice,candidates,context,o,ownerProof) : "";
    if((!inTarget AND !move) OR hasOld OR len(o.dupe) OR !evidence.name OR !listFind("legacy_badge,auto_high_score,manual_review",o.links[g])
        OR (len(t.badge) AND t.badge NEQ g) OR (!len(replacement) AND ((len(o.badge) AND o.badge NEQ g) OR structCount(o.links) NEQ 1))
        OR (len(o.matched) AND o.matched NEQ g)
        OR (focoEdition(title) AND focoEdition(focoNormalize(t.name)) AND focoEdition(title) NEQ focoEdition(focoNormalize(t.name))))return plan;
    var launch=left(focoStructValue(choice.data,"launch_date"),10);
    if(!isDate(launch) OR abs(dateDiff("d",whenHeld,launch)) GT 1 OR dateCompare(whenHeld,now(),"d") GT 0)return plan;
    for(var rival in context.rivals){
        if(rival.id EQ o.id)continue;
        if(focoOfficialSameName(rival.name,choice.competitionName) OR focoOfficialSameName(rival.shortname,choice.competitionName)
            OR focoTokenSimilarity(title,focoNormalize(rival.name)) GTE 0.65)return plan;
    }
    var separateStarts=inTarget AND inOwner AND sameCity AND sameDay AND len(ownerProof.clock) AND len(targetProof.clock)
        AND ownerProof.clock NEQ targetProof.clock AND len(targetProof.venue) GT 5 AND len(ownerProof.venue) GT 5
        AND focoTokenSimilarity(targetProof.venue,ownerProof.venue) LT 0.35;
    var different=mainName AND (separateStarts OR len(replacement)) AND !ownerName AND !focoTitleEvidence(title,focoNormalize(o.city),o).name;
    var relocated=(!sameDay OR !sameCity) AND mainName AND ownerName AND !inOwner
        AND (!o.separate OR (o.sharedRegistration AND sameCity AND !sameDay));
    var mainCategory=inTarget AND kids AND !o.separate AND sameDay AND sameCity AND mainName AND inOwner AND t.runners GT 0
        AND len(targetProof.clock) AND len(ownerProof.clock) AND targetProof.clock NEQ ownerProof.clock;
    if(o.separate AND !relocated AND !(move AND extra.rule EQ "night_coverage"))return plan;
    if(move AND extra.rule EQ "stage_calendar" AND o.manual AND o.mode EQ "manual_review" AND o.state EQ "linked"
        AND o.links[g] EQ "legacy_badge" AND o.matched EQ g){
        plan.officialStage=true;
    }else if(o.manual OR o.links[g] EQ "manual_review"){
        if(!different OR !o.manual OR o.mode NEQ "manual_review" OR o.links[g] NEQ "manual_review" OR !focoStructValue(o,"cleanManual",false))return plan;
        plan.officialManual=true;
    }else if(!relocated AND !mainCategory AND !different AND !move)return plan;
    plan.status="linked";
    plan.mode="auto_official_transfer";
    plan.replacement=replacement;
    plan.links=[choice];
    plan.source=o.id;
    plan.selected=choice;
    plan.evidence=site;
    plan.message="Galeria " & g & " transferida do evento " & o.id & " ao " & t.id & " após consulta a " & site & ".";
    return plan;
}
</cfscript>
