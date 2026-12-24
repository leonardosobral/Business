<cfif getBaseTemplatePath() EQ getCurrentTemplatePath()><cfheader statuscode="404"><cfabort></cfif>
<cfscript>
function focoResearchUF(required string region) {
    var n=listFind("acre,alagoas,amapa,amazonas,bahia,ceara,distrito federal,espirito santo,goias,maranhao,mato grosso,mato grosso do sul,minas gerais,para,paraiba,parana,pernambuco,piaui,rio de janeiro,rio grande do norte,rio grande do sul,rondonia,roraima,santa catarina,sao paulo,sergipe,tocantins",region);
    return n ? listGetAt("ac,al,ap,am,ba,ce,df,es,go,ma,mt,ms,mg,pa,pb,pr,pe,pi,rj,rn,rs,ro,rr,sc,sp,se,to",n) : region;
}

function focoResearchDate(required string day) {
    return val(right(day,2)) & " de " & listGetAt("janeiro,fevereiro,marco,abril,maio,junho,julho,agosto,setembro,outubro,novembro,dezembro",val(mid(day,6,2)));
}

// Old slugs can contain a superseded date, venue or city. Check the current public heading.
function focoResearchGallery(required struct c, required struct pool) {
    var path=focoStructValue(c.data,"competition_path");
    if(!reFind("^[a-z0-9-]{1,240}$",path))return false;
    pool.research=true;
    var body=focoOfficialBody("https://www.focoradical.com.br/evento/" & path,pool);
    if(!len(body))return false;
    var heading=createObject("java","org.jsoup.Jsoup").parse(body).title();
    return focoNormalize(heading) EQ focoNormalize(c.competitionName & " " & c.place & " " & c.uf & " "
        & dateFormat(c.competitionDate,"dd/mm/yyyy") & " Foco Radical");
}

// Both records already point to this same gallery. These checks can only preserve its current holder.
function focoResearchShared(required struct t,required struct o,required struct c,required struct study,required struct pool){
    var title=focoNormalize(c.competitionName);
    var name=focoNormalize(t.name);
    var old=focoNormalize(o.name);
    var city=focoNormalize(t.city);
    var day=t.firstday;
    var y=left(day,4);
    var ownerHost=focoStructValue(study.owner,"host");
    if(title EQ name AND findNoCase("portaldascorridas.com.br/event-details/",o.proof))pool.research=true;
    if(title EQ name AND ownerHost EQ "www.portaldascorridas.com.br" AND study.owner.day EQ day
        AND focoTitleEvidence(title,city,o).name AND !focoEdition(title) AND !focoEdition(old)
        AND focoResearchGallery(c,pool))return {action="keep",host=ownerHost,rule="shared_registration_title"};
    if(t.uf EQ "SC" AND name EQ "cross country " & city & " " & y AND title EQ "cross country " & y & " " & city
        AND reFind("(^| )cross cou(n)?try$",old) AND !focoOfficialYearConflict(old,day) AND t.runners GT 0){
        var host="www.catarinarun.com.br";
        pool.research=true;
        var body=focoOfficialBody("https://" & host & "/evento/" & replace(name," ","-","all"),pool);
        if(len(body) AND focoStructValue(focoOfficialPage(body,host,t),"day") EQ day AND focoResearchGallery(c,pool))
            return {action="keep",host=host,rule="shared_calendar_title"};
    }
    // Some registration titles kept the previous year. A dead registration URL is not evidence.
    // Require an exact edition and complete distinctive name, plus a live dated gallery.
    var edition=focoEdition(title);
    if(title NEQ name OR !edition OR edition NEQ focoEdition(old) OR !listFind(name,y," ")
        OR !listFind(old,y-1," ") OR !reFind("^[0-9]+ edicao ",name))return {};
    var core=trim(reReplace(name,"^[0-9]+ edicao | " & y & " " & city & "$","","all"));
    if(focoTitleEvidence(core,city,t).name LT 3 OR old NEQ edition & " " & core & " " & (y-1))return {};
    for(var url in o.urls){
        if(reFindNoCase("^https?://(www[.])?cronoschip[.]com[.]br/index[.]php[?]page=inscricao_novo&prova=[0-9]+$",url)
            AND focoResearchGallery(c,pool))return {action="keep",host="www.focoradical.com.br",rule="shared_edition_title"};
    }
    return {};
}

// Resolve only the explicit #/event fragment of a known timing platform in its public event index.
function focoResearchIndex(required struct t,required string provider,required struct pool){
    var pattern=provider EQ "racetag" ? "^https://result(ados)?[.]racetag[.]com[.]br/[A-Za-z0-9_-]+/##/[a-z0-9-]+$"
        : "^https://www[.]supercrono[.]com[.]br/resultados/result/##/[a-z0-9-]+$";
    var link="";
    for(var u in t.urls){
        if(!reFind(pattern,u))continue;
        if(len(link) AND compare(link,u))return {};
        link=u;
    }
    if(!len(link))return {};
    pool.research=true;
    var body=focoOfficialBody(listFirst(link,"##") & "data/events.json",pool);
    if(!len(body))return {};
    var rows=deserializeJSON(body);
    if(!isArray(rows) OR arrayLen(rows) GT 2000)return {};
    var hit={};
    for(var row in rows){
        if(compare(focoStructValue(row,"link"),listLast(link,"/")))continue;
        if(!structIsEmpty(hit) OR left(focoStructValue(row,"startDate"),10) NEQ t.firstday
            OR reFindNoCase("cancelad|adiad",focoStructValue(row,"status") & " " & row.name))return {};
        hit=row;
    }
    if(structIsEmpty(hit) OR focoOfficialYearConflict(hit.name,t.firstday))return {};
    return {row=hit,entries=rows,host=listGetAt(link,2,"/")};
}

function focoResearchStage(required struct t,required struct o,required struct c,required struct pool){
    var name=focoNormalize(t.name);
    var stage=focoEdition(name);
    var city=focoNormalize(t.city);
    var other=focoNormalize(o.city);
    var prefix=stage & " etapa " & city & " ";
    if(!stage OR find(prefix,name) NEQ 1)return {};
    var circuit=removeChars(name,1,len(prefix));
    if(len(circuit) LT 8 OR focoNormalize(o.name) NEQ stage & " etapa " & other & " " & circuit
        OR focoNormalize(c.competitionName) NEQ circuit & " " & stage & " etapa")return {};
    var idx=focoResearchIndex(t,"racetag",pool);
    if(structIsEmpty(idx) OR focoNormalize(idx.row.name) NEQ name
        OR !reFind("(^| )" & city & "( " & focoNormalize(t.uf) & ")?$",focoNormalize(idx.row.place)))return {};
    var earlier=false;
    for(var row in idx.entries){
        var label=focoNormalize(focoStructValue(row,"name"));
        var place=focoNormalize(focoStructValue(row,"place"));
        var held=left(focoStructValue(row,"startDate"),10);
        if(left(held,4) NEQ left(t.firstday,4) OR !find(circuit,label))continue;
        if(!compare(row.link,idx.row.link))continue;
        if(held EQ t.firstday OR reFind("(^| )" & stage & " etapa( |$)",label))return {};
        if(stage GT 1 AND label EQ circuit & " " & (stage-1) & " etapa" AND isDate(held) AND held LT t.firstday
            AND place EQ other & " " & focoNormalize(o.uf))earlier=true;
    }
    if(earlier AND focoResearchGallery(c,pool))return {action="move",host=idx.host,rule="stage_calendar"};
    return {};
}

// A different timing edition only corroborates two races when both result sets are populated and distinct.
function focoResearchDistinctResults(required numeric a,required numeric b){
    var q=queryExecute("WITH finishers AS (
            SELECT DISTINCT id_evento,lower(trim(nome)) AS athlete,num_peito
            FROM tb_resultados WHERE id_evento IN (:a,:b) AND concluinte
                AND length(trim(nome))>3 AND num_peito IS NOT NULL)
        SELECT (SELECT count(*) FROM finishers WHERE id_evento=:a) AS total_a,
            (SELECT count(*) FROM finishers WHERE id_evento=:b) AS total_b,
            EXISTS(SELECT 1 FROM finishers a JOIN finishers b USING(athlete,num_peito)
                WHERE a.id_evento=:a AND b.id_evento=:b) AS shared",
        {a={value=a,cfsqltype="cf_sql_integer"},b={value=b,cfsqltype="cf_sql_integer"}},{timeout=3});
    return q.total_a[1] GTE 50 AND q.total_b[1] GTE 50 AND !q.shared[1];
}

function focoResearchShortName(required struct t,required struct o,required struct c,required struct study,required struct pool){
    var title=focoNormalize(c.competitionName);
    var edition=focoEdition(title);
    if(edition AND title EQ focoNormalize(t.name) AND find(title & " ",focoNormalize(o.name)) EQ 1
        AND findNoCase("supercrono.com.br/resultados/result/",t.proof))pool.research=true;
    if(!edition OR title NEQ focoNormalize(t.name) OR find(title & " ",focoNormalize(o.name)) NEQ 1
        OR focoStructValue(study.target,"day") NEQ t.firstday OR focoStructValue(study.owner,"day") NEQ t.firstday
        OR study.target.host EQ study.owner.host OR min(t.runners,o.runners) LT 50)return {};
    var idx=focoResearchIndex(t,"supercrono",pool);
    if(structIsEmpty(idx))return {};
    var result=focoOfficialName(idx.row.name);
    var suffix=listRest(title," ");
    if(focoEdition(result) AND focoEdition(result) NEQ edition AND len(suffix) GTE 6
        AND right(result,len(suffix)+1) EQ " " & suffix AND listLen(result," ") GT listLen(title," ")
        AND !focoKids(result) AND focoResearchGallery(c,pool) AND focoResearchDistinctResults(t.id,o.id))
        return {action="keep",host=idx.host,rule="different_result_edition"};
    return {};
}

function focoResearchPorto(required string main,required string kids,required struct t,required struct pool){
    var y=left(t.firstday,4);
    var host="blog.portoseguro.com.br";
    pool.research=true;
    var body=focoOfficialBody("https://" & host & "/porto-trackfield-experience-" & y & "-confira-o-calendario-completo",pool);
    if(!len(body))return {};
    var jsoup=createObject("java","org.jsoup.Jsoup");
    var data=jsoup.parse(body).select("script[id=__NEXT_DATA__]");
    if(data.size() NEQ 1)return {};
    var page=deserializeJSON(data.first().data()).props.pageProps;
    if(!find("track field experience " & y,focoNormalize(page.seo.title)))return {};
    var rows=jsoup.parse(page.props[1].content.rendered).select("tr");
    var day=focoResearchDate(t.firstday);
    var city=focoNormalize(t.city & " " & t.uf);
    var general=0;
    var junior=0;
    if(rows.size() GT 1000)return {};
    for(var i=0;i LT rows.size();i++){
        var cells=rows.get(javaCast("int",i)).select("td");
        if(cells.size() NEQ 3 OR focoNormalize(cells.first().text()) NEQ day OR focoNormalize(cells.last().text()) NEQ city)continue;
        var label=focoNormalize(cells.get(javaCast("int",1)).text());
        if(label EQ main)general++;
        else if(label EQ kids)junior++;
        else if(find(main,label) OR find(kids,label))return {};
    }
    if(general EQ 1 AND junior EQ 1)return {action="move",host=host,rule="separate_categories"};
    return {};
}

function focoResearchArticle(required struct t,required struct c,required struct proof,required struct pool){
    var y=left(t.firstday,4);
    var race=focoNormalize(t.name);
    var title=focoNormalize(c.competitionName);
    var stem=focoOfficialName(t.name);
    if(t.uf EQ "GO" AND focoNormalize(t.city) EQ "goiania" AND find(stem & " ",title) EQ 1)pool.research=true;
    if(t.uf NEQ "GO" OR focoNormalize(t.city) NEQ "goiania" OR race NEQ stem & " " & y
        OR !reFind("^" & stem & " [1-9] edicao " & y & "$",title) OR focoStructValue(proof,"day") NEQ t.firstday
        OR !len(proof.clock) OR !find("estadio antonio accioly",proof.venue))return {};
    var ordinal=listGetAt("primeira,segunda,terceira,quarta,quinta,sexta,setima,oitava,nona",val(mid(title,len(stem)+2,1)));
    var host="atleticogoianiense.com.br";
    var body=focoOfficialBody("https://" & host & "/noticias/" & replace(race," ","-","all") & ".html",pool);
    if(!len(body))return {};
    var doc=createObject("java","org.jsoup.Jsoup").parse(body);
    var article=doc.select("div[id=texto]");
    if(article.size() NEQ 1 OR focoNormalize(doc.title()) NEQ race)return {};
    var story=focoNormalize(article.text());
    var children=val(left(proof.clock,2)) & "h" & right(proof.clock,2);
    var start=reFind("dia " & focoResearchDate(t.firstday) & " [a-z ]{0,20}com largada as ([0-9]{1,2})h([0-9]{2}) no estadio antonio accioly",story,1,true);
    if(!start.pos[1] OR val(start.match[2]) GTE 24 OR val(start.match[3]) GTE 60 OR find("cancelad",story) OR find("adiad",story)
        OR val(start.match[2])*60+val(start.match[3]) GTE val(left(proof.clock,2))*60+val(right(proof.clock,2))
        OR !find(stem & " chega para sua " & ordinal & " edicao",story) OR !find("corridinha infantil",story)
        OR !find("largada da primeira bateria sera as " & children & " "," " & story & " "))return {};
    if(!focoResearchGallery(c,pool))return {};
    return {action="move",host=host,rule="separate_starts"};
}

function focoResearchTrack(required struct t,required struct o,required struct c,required struct pool){
    var y=left(t.firstday,4);
    var city=focoNormalize(t.city);
    var prefix="track field experience " & y & " ";
    var name=focoNormalize(t.name);
    var old=focoNormalize(o.name);
    var title=focoNormalize(c.competitionName);
    if(find(prefix,name) NEQ 1)return {};
    var main=removeChars(name,1,len(prefix));
    if(focoKids(old)){
        if(find(prefix,old) NEQ 1 OR title NEQ "tf experience " & main
            OR !findNoCase("https://www.tfsports.com.br/tf-experience/",t.proof)
            OR !findNoCase("https://www.tfsports.com.br/tf-experience/",o.proof))return {};
        var junior=removeChars(old,1,len(prefix));
        if(trim(reReplace(junior," kids( |$)"," ")) NEQ main OR !find(" " & city & " "," " & main & " ")
            OR !focoResearchGallery(c,pool))return {};
        return focoResearchPorto(main,junior,t,pool);
    }
    // Fotop indexes paid and courtesy albums separately. Accept only one stage after de-duplication.
    if(find("track field run series " & y & " ",old) NEQ 1 OR !find(" " & city & " "," " & old & " ")
        OR !findNoCase("https://www.tfsports.com.br/run-series/",o.proof)
        OR !reFind("^[a-z0-9]{4,} " & city & " (i|ii|iii|iv|v)$",main) OR listFind(old,listFirst(main," ")," ")
        OR title NEQ "corrida track field " & replace(main," " & city & " "," ")
        OR !focoResearchGallery(c,pool))return {};
    var host="fotop.com.br";
    var body=focoOfficialBody("https://" & host & "/fotos/webservices/eventos/nome-eventos?h=1&n=" & replace(main," ","%20","all"),pool);
    if(!len(body))return {};
    var rows=deserializeJSON(body);
    if(!isArray(rows) OR arrayLen(rows) GT 100)return {};
    var place=focoNormalize(t.city & " " & t.uf);
    var hit="";
    for(var row in rows){
        if(focoStructValue(row,"data") NEQ dateFormat(t.firstday,"dd/mm/yyyy") OR focoNormalize(row.local) NEQ place)continue;
        var slug=reReplace(focoNormalize(row.slug),"^cortesia ","");
        if(row.parceiro NEQ "Fotop Eventos" OR !reFind("^(santander )?track field run series " & main & " " & place & "$",slug)
            OR (len(hit) AND slug NEQ hit))return {};
        hit=slug;
    }
    if(len(hit))return {action="move",host=host,rule="stage_photos"};
    return {};
}

// A temporary lookup failure can defer a new conflict once. Never requeue a reviewed case.
function focoResearchRetry(required struct plan,required struct context,required struct study){
    var t=context.target;
    if(plan.status NEQ "conflict" OR plan.source OR arrayLen(plan.links) OR !focoStructValue(study,"retry",false)
        OR t.manual OR t.note OR t.mode EQ "official_retry" OR (len(t.state) AND !listFind("processing,pending,not_found,error",t.state))
        OR compare(study.stamp,hash(serializeJSON(context),"SHA-256")))return plan;
    return {status="pending",mode="official_retry",source=0,links=[],ignored=[],selected={},
        message="Fonte externa indisponível. Nova consulta na próxima rodada."};
}

function focoResearch(required struct c,required struct context,required struct o,required struct study,required struct pool){
    var t=context.target;
    var g=c.competitionId;
    var title=focoNormalize(c.competitionName);
    var city=focoNormalize(t.city);
    var day=left(c.competitionDate,10);
    var other=focoNormalize(o.city);
    if(!t.active OR !o.active OR !t.eligible OR !o.eligible OR t.manual OR t.note OR o.note OR o.separate OR len(t.dupe) OR len(o.dupe)
        OR !len(city) OR !len(other) OR city NEQ focoNormalize(c.place) OR c.uf NEQ t.uf OR t.uf NEQ o.uf
        OR t.firstday NEQ day OR t.lastday NEQ day OR o.firstday NEQ day OR o.lastday NEQ day
        OR !isDate(day) OR dateCompare(day,now(),"d") GT 0 OR focoKids(title) OR focoKids(focoNormalize(t.name))
        OR focoOfficialYearConflict(title,day) OR focoOfficialYearConflict(t.name,day)
        OR o.badge NEQ g OR (len(t.badge) AND t.badge NEQ g) OR structCount(o.links) NEQ 1
        OR !structKeyExists(o.links,g) OR !listFind("legacy_badge,auto_high_score",o.links[g])
        OR (len(o.matched) AND o.matched NEQ g) OR focoStructValue(o,"otherRejected",false))return {};
    for(var rival in context.rivals){
        if(rival.id EQ o.id)continue;
        if(focoOfficialSameName(rival.name,c.competitionName) OR focoOfficialSameName(rival.shortname,c.competitionName)
            OR focoTokenSimilarity(title,focoNormalize(rival.name)) GTE 0.65)return {};
    }
    if(city NEQ other){
        if(t.runners GT 0 AND !o.runners AND !focoKids(focoNormalize(o.name)) AND !structKeyExists(study.owner,"day"))
            return focoResearchStage(t,o,c,pool);
        return {};
    }
    if(o.manual)return {};
    if(!focoKids(focoNormalize(o.name))){
        if(t.badge EQ g)return focoResearchShared(t,o,c,study,pool);
        if(t.runners AND o.runners)return focoResearchShortName(t,o,c,study,pool);
    }
    if(!t.runners OR o.runners OR focoOfficialYearConflict(o.name,day))return {};
    if(find("track field experience ",focoNormalize(t.name)) EQ 1)return focoResearchTrack(t,o,c,pool);
    if(focoNormalize(o.name) EQ focoOfficialName(t.name) & " kids")return focoResearchArticle(t,c,study.owner,pool);
    return {};
}
</cfscript>
