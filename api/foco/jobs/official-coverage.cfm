<cfif getBaseTemplatePath() EQ getCurrentTemplatePath()><cfheader statuscode="404"><cfabort></cfif>
<cfscript>
// Confirm that the public page is the same gallery the competition API returned.
function focoCoverageData(required struct c,required struct pool){
    var path=focoStructValue(c.data,"competition_path");
    if(!reFind("^[a-z0-9-]{1,240}$",path))return {};
    pool.research=true;
    var body=focoOfficialBody("https://www.focoradical.com.br/evento/" & path,pool);
    if(!len(body))return {};
    var doc=createObject("java","org.jsoup.Jsoup").parse(body);
    var scripts=doc.select("script[id=dto][type=application/json]");
    if(scripts.size() NEQ 1)return {};
    var page=deserializeJSON(scripts.first().data()).pageData;
    var data=page.competition;
    if(compare(toString(data.id),c.competitionId) OR compare(data.path,path)
        OR data.date NEQ left(c.competitionDate,10) OR focoNormalize(data.place) NEQ focoNormalize(c.place)
        OR data.state.abbreviation NEQ c.uf OR focoNormalize(data.name) NEQ focoNormalize(c.competitionName)
        OR data.launch_date NEQ focoStructValue(c.data,"launch_date") OR !isNumeric(data.imageCount))return {};
    data.galleries=page.galleries;
    return data;
}

// A reviewed organizer logo can disambiguate an abbreviation. The filename itself is unreliable.
function focoCoverageLogo(required struct t,required struct o,required struct c,required struct pool){
    var name=focoNormalize(c.competitionName);
    var day=t.firstday;
    if(name NEQ focoNormalize(t.name) OR t.uf NEQ "PE" OR focoNormalize(t.city) NEQ "vitoria de santo antao"
        OR name NEQ "1 corrida do cgb " & left(day,4) & " " & focoNormalize(t.city)
        OR focoNormalize(o.name) NEQ "1 corrida do 1 grupamento de bombeiros")return {};
    var data=focoCoverageData(c,pool);
    if(structIsEmpty(data) OR data.imageCount LTE 0 OR !focoResearchGallery(c,pool)
        OR !reFind("^logos/[A-Za-z0-9_-]{1,150}[.]png$",focoStructValue(data,"organizerImage")))return {};
    var digest=focoOfficialBody("https://cdn.focoradical.com.br/newfoco/" & data.organizerImage,pool);
    // 1ª Corrida do 1º GB 2024. See the source and the ALEPE record in the review report.
    if(left(day,4) EQ "2024" AND digest EQ "bdc21c94d4771c75271e0ecb66ee8354fb29aad7b56603a4883d3a198557bdff")
        return {action="keep",rule="verified_organizer_logo",host="cdn.focoradical.com.br"};
    return {};
}

function focoCoverageShared(required struct t,required struct o,required struct c,required struct study,required struct pool){
    var a=study.target;
    var b=study.owner;
    if(focoStructValue(a,"day") NEQ t.firstday OR focoStructValue(b,"day") NEQ t.firstday
        OR !len(a.clock) OR !len(b.clock) OR a.clock EQ b.clock OR a.pageKey EQ b.pageKey
        OR len(a.venue) LT 16 OR replace(a.venue," n "," ") NEQ replace(b.venue," n "," ")
        OR focoNormalize(a.name) NEQ focoNormalize(t.name) OR focoNormalize(b.name) NEQ focoNormalize(o.name)
        OR focoNormalize(c.competitionName) NEQ focoNormalize(t.name & " e " & o.name)
        OR focoStructValue(t,"badgepath") NEQ focoStructValue(c.data,"competition_path"))return {};
    var data=focoCoverageData(c,pool);
    if(!structIsEmpty(data) AND data.imageCount GT 0 AND arrayLen(data.galleries) EQ 1
        AND data.galleries[1].url EQ "/evento/" & data.path & "/resultado-de-busca?pesquisa_por=todas"
        AND focoResearchGallery(c,pool))return {action="keep",rule="both_categories",host="www.focoradical.com.br"};
    return {};
}

// Use public timestamps only. Pages containing photo URLs are never put in the job cache.
function focoCoveragePage(required string address,required struct pool){
    var safe=focoOfficialURL(address);
    if(!len(safe))return {};
    var key=hash(safe,"SHA-256");
    if(structKeyExists(pool.cache,key))return deserializeJSON(pool.cache[key]);
    if(focoStructValue(pool,"photoRemaining",0) LTE 0 OR pool.photoSpent GTE 15000 OR getTickCount()-pool.started GTE 65000){
        pool.unavailable=true;
        return {};
    }
    var started=getTickCount();
    pool.photoRemaining--;
    pool.used++;
    var body=focoOfficialFetch(safe);
    pool.photoSpent+=getTickCount()-started;
    if(!len(body)){pool.unavailable=true;return {};}
    return deserializeJSON(body);
}

// Fetch every page for each photographer. The ordering on the site is not chronological.
function focoCoverageTimes(required struct data,required struct pool,required numeric adult,required numeric kids){
    if(adult LT 1080 OR adult GT 1320 OR kids LT 0 OR adult-kids LT 210 OR data.imageCount LT 100
        OR data.imageCount GT 10000 OR data.photographerCount LT 2 OR data.photographerCount GT 3)return false;
    var base="https://www.focoradical.com.br/next-api/search-results/list-by-gallery?competition_id=" & data.id & "&gallery=all&";
    var summary=focoCoveragePage(base & "max_per_photographer=50",pool);
    if(structIsEmpty(summary) OR summary.total_count NEQ data.imageCount OR arrayLen(summary.items) NEQ data.photographerCount)return false;
    var seen={};
    var sources={};
    var countAfter=0;
    for(var stream in summary.items){
        var code=stream.photographer.initials;
        var total=stream.totalInPhotographer;
        if(!reFind("^[A-Za-z0-9]{2,10}$",code) OR structKeyExists(sources,code) OR total LT 50 OR total GT data.imageCount)return false;
        sources[code]=true;
        var after=0;
        for(var offset=0;offset LT total;offset+=500){
            var page=focoCoveragePage(base & "photographer_initials=" & code & "&limit=500&offset=" & offset,pool);
            if(structIsEmpty(page) OR arrayLen(page.items) NEQ 1)return false;
            var batch=page.items[1];
            if(compare(batch.photographer.initials,code) OR batch.totalInPhotographer NEQ total)return false;
            var n=0;
            for(var moment in batch.moments){
                for(var frame in moment.photos){
                    var id=toString(frame.id);
                    var stamp=focoStructValue(frame,"takenAt");
                    if(frame.isVideo OR !reFind("^[0-9]+$",id) OR structKeyExists(seen,id)
                        OR !reFind("^" & data.date & " ([01][0-9]|2[0-3]):[0-5][0-9]:[0-5][0-9]$",stamp))return false;
                    var minutes=val(mid(stamp,12,2))*60+val(mid(stamp,15,2));
                    if(minutes LT adult-60 OR minutes GT adult+180)return false;
                    if(minutes GTE adult)after++;
                    seen[id]=true;
                    n++;
                }
            }
            if(n NEQ min(500,total-offset) OR batch.hasMoreInPhotographer NEQ (offset+n LT total))return false;
        }
        if(after LT 0.90*total)return false;
        countAfter+=after;
    }
    return structCount(seen) EQ data.imageCount AND countAfter GTE data.imageCount*0.90;
}

// Match one dated Fotop event to its own page. Its program must give both local starts.
function focoCoverageStarts(required struct t,required string title,required struct pool){
    var day=t.firstday;
    var city=focoNormalize(t.city & " " & t.uf);
    var urlBase="https://fotop.com.br";
    var body=focoOfficialBody(urlBase & "/fotos/webservices/eventos/nome-eventos?h=1&n=" & replace(title," ","%20","all"),pool);
    if(!len(body))return {};
    var rows=deserializeJSON(body);
    if(!isArray(rows) OR arrayLen(rows) GT 100)return {};
    var link="";
    for(var row in rows){
        if(row.data NEQ dateFormat(day,"dd/mm/yyyy") OR focoNormalize(row.local) NEQ city)continue;
        if(len(link) OR !reFind("^/eventos/[a-z0-9-]+/e/[0-9]{1,12}$",row.url) OR compare(listLast(row.url,"/"),toString(row.id)))return {};
        link=replace(row.url,"/eventos/","/events/");
    }
    if(!len(link))return {};
    body=focoOfficialBody(urlBase & link,pool);
    if(!len(body))return {};
    var doc=createObject("java","org.jsoup.Jsoup").parse(body);
    var name=trim(reReplace(focoNormalize(doc.title()),"^fotop fotos ",""));
    if(!reFind("^([0-9]+ )?" & title & " [a-z0-9 ]*edicao noturna " & city & "$",name)
        OR focoOfficialYearConflict(name,day))return {};
    var program=focoNormalize(left(doc.body().text(),3500));
    var marker=find(reReplace(name," " & city & "$","") & " " & focoResearchDate(day) & " ",program);
    if(!marker OR arrayLen(reMatch("largada kids ",program)) NEQ 1 OR arrayLen(reMatch("largada adulto ",program)) NEQ 1)return {};
    var start=reFind(" " & focoNormalize(t.city) & " largada kids ([0-9]{1,2})h largada adulto ([0-9]{1,2})h ",mid(program,marker,320),1,true);
    if(!start.pos[1])return {};
    return {kids=val(start.match[2])*60,adult=val(start.match[3])*60};
}

function focoCoverageNight(required struct c,required struct t,required struct o,required struct pool){
    var title=focoNormalize(c.competitionName);
    var y=left(t.firstday,4);
    if(len(t.badge) OR o.runners OR listLen(title," ") LT 3 OR focoNormalize(t.name) NEQ title & " edicao noturna " & y
        OR focoNormalize(o.name) NEQ title & " edicao kids " & y OR !focoTitleEvidence(title,focoNormalize(t.city),t).name)return {};
    var timing="";
    for(var link in t.urls){
        if(!reFind("^https://www[.]cronoserv[.]com[.]br/evento/[0-9]+([?]tab=result)?$",link))continue;
        if(len(timing) AND timing NEQ listFirst(link,"?"))return {};
        timing=listFirst(link,"?");
    }
    if(!len(timing))return {};
    pool.research=true;
    var body=focoOfficialBody(timing,pool);
    if(!len(body))return {};
    var card=focoNormalize(left(createObject("java","org.jsoup.Jsoup").parse(body).body().text(),850));
    if(!find("cronoserv " & title & " resultado ",card)
        OR !find("data do evento " & dateFormat(t.firstday,"dd mm yyyy") & " ver lista de inscritos local do evento " & focoNormalize(t.city & " " & t.uf) & " ",card)
        OR !find("provas disponiveis",card) OR !find(" noturna ",card))return {};
    var data=focoCoverageData(c,pool);
    if(structIsEmpty(data) OR !focoResearchGallery(c,pool) OR data.videoCount NEQ 0 OR data.imageCount LTE 0
        OR arrayLen(data.galleries) NEQ 1 OR data.galleries[1].url NEQ "/evento/" & data.path & "/resultado-de-busca?pesquisa_por=todas")return {};
    var hours=focoCoverageStarts(t,title,pool);
    if(!structIsEmpty(hours) AND focoCoverageTimes(data,pool,hours.adult,hours.kids))
        return {action="move",rule="night_coverage",host="www.focoradical.com.br",photos=data.imageCount};
    return {};
}

// Called only for a single occupied candidate. Recheck the parties again under lock in focoOfficialPlan.
function focoCoverage(required struct c,required struct context,required struct o,required struct study,required struct pool){
    var t=context.target;
    var g=c.competitionId;
    var day=left(c.competitionDate,10);
    var name=focoNormalize(c.competitionName);
    var city=focoNormalize(t.city);
    var isKids=focoKids(focoNormalize(o.name));
    if(!t.active OR !o.active OR !t.eligible OR !o.eligible OR t.manual OR o.manual OR t.note OR o.note
        OR len(t.dupe) OR len(o.dupe) OR !len(city) OR !len(name) OR !isDate(day) OR !len(t.uf)
        OR t.firstday NEQ day OR o.firstday NEQ day OR t.lastday NEQ day OR o.lastday NEQ day
        OR city NEQ focoNormalize(o.city) OR city NEQ focoNormalize(c.place) OR t.uf NEQ o.uf OR c.uf NEQ t.uf
        OR o.badge NEQ g OR (len(t.badge) AND t.badge NEQ g) OR structCount(o.links) NEQ 1
        OR !structKeyExists(o.links,g) OR !listFind("auto_high_score,legacy_badge",o.links[g])
        OR (len(o.matched) AND o.matched NEQ g) OR focoStructValue(o,"otherRejected",false)
        OR focoKids(focoNormalize(t.name)) OR focoOfficialYearConflict(t.name,day) OR focoOfficialYearConflict(o.name,day)
        OR focoOfficialYearConflict(name,day) OR focoStructValue(c.data,"photos",0) NEQ 1)return {};
    for(var rival in context.rivals){
        if(rival.id EQ o.id)continue;
        if(focoOfficialSameName(rival.name,c.competitionName) OR focoOfficialSameName(rival.shortname,c.competitionName)
            OR focoTokenSimilarity(name,focoNormalize(rival.name)) GTE 0.65)return {};
    }
    var launch=focoStructValue(c.data,"launch_date");
    if(!isDate(launch) OR abs(dateDiff("d",day,launch)) GT 1)return {};
    if(dateCompare(now(),day,"d") LT 0){
        if(isKids AND !focoKids(name) AND o.links[g] EQ "auto_high_score" AND !len(t.badge)
            AND focoStructValue(study.target,"day") EQ day AND focoStructValue(study.owner,"day") EQ day
            AND study.target.clock EQ study.owner.clock AND len(study.owner.clock)
            AND len(study.target.venue) AND len(study.owner.venue) AND study.target.venue NEQ study.owner.venue){
            var future=focoCoverageData(c,pool);
            if(!structIsEmpty(future) AND !future.imageCount AND !future.videoCount AND !arrayLen(future.galleries))
                return {action="wait",rule="unpublished_gallery",host="www.focoradical.com.br"};
        }
        return {};
    }
    if(dateCompare(launch,now()) GT 0)return {};
    if(!isKids){
        if(t.badge EQ g AND !o.separate AND o.links[g] EQ "legacy_badge")return focoCoverageLogo(t,o,c,pool);
        return {};
    }
    if(o.links[g] NEQ "auto_high_score" OR o.state NEQ "linked" OR o.matched NEQ g)return {};
    if(t.badge EQ g AND !o.separate AND focoKids(name))return focoCoverageShared(t,o,c,study,pool);
    if(!focoKids(name))return focoCoverageNight(c,t,o,pool);
    return {};
}
</cfscript>
