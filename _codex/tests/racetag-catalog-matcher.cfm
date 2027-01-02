<cfscript>
testPort=createObject("java","java.lang.System").getenv("RACETAG_FIXTURE_PORT");
if (isNull(testPort) OR NOT reFind("^[0-9]+$",testPort)) throw(type="TestFixture",message="Missing isolated fixture port");
testMappings=duplicate(getApplicationSettings().mappings);
testMappings["/services"]=getDirectoryFromPath(getCurrentTemplatePath()) & "services";
application action="update" mappings=testMappings datasource="fixture" datasources={fixture={
    class="org.postgresql.Driver",bundleName="org.postgresql.jdbc",bundleVersion="42.2.20",
    connectionString="jdbc:postgresql://127.0.0.1:" & testPort & "/postgres?sslmode=disable&prepareThreshold=0",
    username="postgres",password=""
}};

function check(required boolean accepted,required string label) {
    if (!arguments.accepted) throw(type="TestFixture",message=arguments.label);
}

matcher=new services.RaceTagCatalogMatcher();
day=createDate(2026,11,29);
name="5ª CORRIDA RÚSTICA NO LIMITE";
transaction {
    queryExecute("SET TRANSACTION READ ONLY");
    suggestion=matcher.match(name,"CURVELO","mg",day,day);
    check(suggestion.status EQ "probable" AND suggestion.events[1].eventId EQ 42337,
        "The same normalized name, calendar day and Curvelo/MG should propose ID 42337");
    check(find("29/11/2026",suggestion.events[1].label) AND find("Curvelo/MG",suggestion.events[1].label),"Labels expose the calendar evidence");
}
check(matcher.match(name,"Curvelo","MG",dateAdd("d",-1,day),day).status EQ "probable","Multiday intervals with overlap can yield a probable match");
check(matcher.match(name,"Curvelo","MG",dateAdd("d",-1,day),dateAdd("d",-1,day)).status EQ "review","A date adjacent to the event is review only");
check(matcher.match(name,"Pirapora","MG",day,day).status EQ "review","The same title on the same day in a different city is review only");
check(matcher.match(name,"Curvelo","SP",day,day).status EQ "no_match","Never suggest an event in a different state");
check(matcher.match("6ª CORRIDA RÚSTICA NO LIMITE","Curvelo","MG",day,day).status EQ "review","Different explicit editions do not yield a probable link");

queryExecute("INSERT INTO public.tb_evento_corridas VALUES (42338,'5a Corrida Rustica No Limite','Curvelo','MG','2026-11-29','2026-11-29',true)");
ambiguous=matcher.match(name,"Curvelo","MG",day,day);
check(ambiguous.status EQ "review" AND arrayLen(ambiguous.events) EQ 2,"Two equivalent active events remain ambiguous");
queryExecute("UPDATE public.tb_evento_corridas SET ativo=false WHERE id_evento=42338");
check(matcher.match(name,"Curvelo","MG",day,day).status EQ "probable","An inactive duplicate is not a challenger");
check(matcher.match(name,"","MG",day,day).status EQ "insufficient","Missing city is not evidence of a missing catalogue event");
check(matcher.match("1ª corrida de 5 km","Curvelo","MG",day,day).status EQ "insufficient","Generic-only title is not sufficient evidence");
check(matcher.match("Travessia Alpina Solar","Curvelo","MG",day,day).status EQ "no_match","Unrelated catalogue names do not enter the suggestion list");

hope="Corrida Hope Run";
check(matcher.match(hope,"Patos de Minas","MG",day,day).status EQ "no_match","A meaningful short name can be searched with full location/date even when no event matches");
queryExecute("INSERT INTO public.tb_evento_corridas VALUES
    (42339,'Hope Run','Uberlândia','MG','2026-11-29','2026-11-29',true),
    (42340,'Hope Run','Patos de Minas','MG','2026-11-28','2026-11-28',true),
    (42341,'Hopeful Run','Patos de Minas','MG','2026-11-29','2026-11-29',true)");
check(matcher.match(hope,"Patos de Minas","MG",day,day).status EQ "no_match","Short-name comparisons reject another city, adjacent day or similar spelling");
queryExecute("INSERT INTO public.tb_evento_corridas VALUES (42342,'1ª Corrida Hópe','Patos de Minas','MG','2026-11-29','2026-11-29',true)");
hopeMatch=matcher.match(hope,"PATOS DE MINAS","mg",day,day);
check(hopeMatch.status EQ "probable" AND arrayLen(hopeMatch.events) EQ 1 AND hopeMatch.events[1].eventId EQ 42342,
    "A unique exact normalized short name in the same municipality and date may be suggested");
check(matcher.match("2ª Corrida Hope Run","Patos de Minas","MG",day,day).status EQ "review","Conflicting editions of an exact short name remain review only");
queryExecute("INSERT INTO public.tb_evento_corridas VALUES (42343,'Hope Run','Patos de Minas','MG','2026-11-29','2026-11-29',true)");
ambiguousHope=matcher.match(hope,"Patos de Minas","MG",day,day);
check(ambiguousHope.status EQ "review" AND arrayLen(ambiguousHope.events) EQ 2,"Identical short names in the same municipality and date remain ambiguous");

queryExecute("ALTER TABLE public.tb_evento_corridas ADD COLUMN url_resultado text, ADD COLUMN url_wiclax text");
queryExecute("CREATE TABLE public.tb_resultados (id_evento integer)");
queryExecute("CREATE TABLE public.tb_evento_corridas_percursos (id_evento integer, percurso_evento numeric, unidade_de_medida text)");
queryExecute("INSERT INTO public.tb_evento_corridas_percursos VALUES (42337,5,'Km'),(42337,5000,'m'),(42337,400,'m'),(42337,10.5,'km'),(42337,0,'km')");
queryExecute("INSERT INTO public.tb_resultados VALUES (42337)");
transaction {
    queryExecute("INSERT INTO public.tb_evento_corridas(id_evento,nome_evento,cidade,estado,data_inicial,ativo) VALUES
        (51067,'CORRIDA E CAMINHADA CORRIDA E CAMINHADA UFSCAR 2026','Sorocaba','SP','2026-12-06',true),
        (51068,'CORRIDA UFSCAR 2026','Araras','SP','2026-11-29',true),
        (47403,'ALEGRIA RUNNERS 5KM ...OU QUASE ISSO!!','São Paulo','SP','2026-12-12',true),
        (50641,'5ª CORRIDA DO NATAL RUN BEATS BADALADOS','Campo Grande','MS','2026-12-12',true),
        (47724,'2º CORRE - MOVFIT','Cabo Frio','RJ','2026-12-13',true)");
    for (example in [
        {name="Corrida UFSCAR 2026 - 20 Anos",city="UFSCAR",day=6,id=51067},
        {name="ALEGRIA RUNNERS 5KM",city="Pq. Estadual do Belém",day=12,id=47403},
        {name="5ª CORRIDA DO NATAL RUN BEATS BADALADOS",city="CAMPO GRANDE",day=12,id=50641},
        {name="2º CORRE - MOVFIT",city="Unamar",day=13,id=47724}
    ]) {
        eventDay=createDate(2026,12,example.day);
        expanded=matcher.match(example.name,example.city,"",eventDay,eventDay,true);
        check(expanded.status EQ "review" AND arrayLen(expanded.events) EQ 1 AND expanded.events[1].eventId EQ example.id,
            "Incomplete geography only yields an explicit review candidate: " & example.name);
    }
    check(matcher.match(name,"Curvelo","MG",dateAdd("d",7,day),dateAdd("d",7,day),true).status EQ "review",
        "Seven days plus the exact location and title is review only");
    check(matcher.match(name,"Curvelo","MG",dateAdd("d",8,day),dateAdd("d",8,day),true).status EQ "no_match"
        AND matcher.match(name,"Pirapora","MG",dateAdd("d",7,day),dateAdd("d",7,day),true).status EQ "no_match"
        AND matcher.match(name,"Curvelo","SP",day,day,true).status EQ "no_match"
        AND matcher.match("6ª Corrida Rústica No Limite","Curvelo","",day,day,true).status EQ "no_match"
        AND matcher.match("Hope Run","","",day,day,true).status EQ "no_match",
        "Expanded suggestions do not cross UF, edition, short name or calendar boundaries");
    transaction action="rollback";
}
queryExecute("UPDATE public.tb_evento_corridas SET data_final=NULL,
    url_resultado='https://result.racetag.com.br/fixture/##/etapa/',
    url_wiclax='https://result.racetag.com.br/fixture/data/ABC/event.json' WHERE id_evento=42337");
queryExecute("UPDATE public.tb_evento_corridas SET url_resultado='https://timer.example/##/fixture?ignored=1',
    url_wiclax='https://timer.example/data/ABC/event.json?ignored=1' WHERE id_evento=42340");
incoming={name="6ª Corrida Rústica No Limite",startDate="2026-11-29",endDate="2026-11-29",
    url="https://resultados.racetag.com.br/fixture/data/ABC/event.json",publicUrl="https://resultados.racetag.com.br/fixture/##/etapa"};
location={city="Curvelo",state="MG"};
transaction {
    queryExecute("SET TRANSACTION READ ONLY");
    check(matcher.match(name,"Curvelo","MG",day,day).status EQ "probable","A missing finish date defaults to the start");
    choices=matcher.comparisonEvents([],incoming,location);
    check(arrayLen(choices) EQ 1 AND choices[1].eventId EQ 42337 AND choices[1].urlMatch
        AND choices[1].sameCity AND choices[1].sameDate AND choices[1].editionConflict AND choices[1].hasResults
        AND arrayToList(choices[1].distances) EQ "400,5000,10500","Exact pair of aliases supplies review evidence, not a link");
    check(!choices[1].nameCandidate AND choices[1].stateComparison EQ "match" AND choices[1].cityComparison EQ "match"
        AND choices[1].technicalComparison EQ "match" AND choices[1].publicComparison EQ "match",
        "Alias-only candidate: both URLs match including the optional trailing slash, not a ranked name");
    choices=matcher.comparisonEvents([],incoming,{city="CÚRVELO",state="SP"});
    check(choices[1].cityComparison EQ "match" AND choices[1].stateComparison EQ "different" AND !choices[1].sameCity,
        "City label ignores accents and case without relaxing the combined city and UF check");
    choices=matcher.comparisonEvents([],incoming,{city="Pirapora",state="MG"});
    check(choices[1].cityComparison EQ "different" AND choices[1].stateComparison EQ "match" AND !choices[1].sameCity,
        "Same state does not imply the same municipality");
    choices=matcher.comparisonEvents([],incoming,{city="",state=""});
    check(choices[1].cityComparison EQ "missing" AND choices[1].stateComparison EQ "missing" AND !choices[1].sameCity,
        "Missing geography does not mean a mismatch");
    incoming.publicUrl=replace(incoming.publicUrl,"etapa","outra");
    choices=matcher.comparisonEvents([{eventId=42339}],incoming,location);
    check(arrayLen(choices) EQ 2 AND choices[1].eventId EQ 42337 AND !choices[1].urlMatch
        AND choices[1].publicComparison EQ "different","The matching timer and code precede a name-only candidate even with a different slug");
    choices=matcher.comparisonEvents([],incoming,location,42339);
    check(arrayLen(choices) EQ 2 AND choices[1].eventId EQ 42339 AND choices[2].eventId EQ 42337,
        "An explicit review target is first but does not hide URL matches");
    choices=matcher.comparisonEvents([],incoming,location,42338);
    check(arrayLen(choices) EQ 1 AND choices[1].eventId EQ 42337,"Inactive review targets are excluded");
    choices=matcher.comparisonEvents([{eventId=42337}],incoming,location);
    check(choices[1].nameCandidate AND choices[1].technicalComparison EQ "match" AND choices[1].publicComparison EQ "different"
        AND !choices[1].urlMatch,"A different public slug is not hidden by a matching technical reference");
    incoming.publicUrl=replace(incoming.publicUrl,"outra","etapa");
    incoming.url=replace(incoming.url,"fixture","elsewhere");
    check(!arrayLen(matcher.comparisonEvents([],incoming,location)),"Identical slugs do not match across timer folders");
    choices=matcher.comparisonEvents([{eventId=42337}],incoming,location);
    check(arrayLen(choices) EQ 1 AND !choices[1].urlMatch AND choices[1].hasUrls,"A name candidate with other addresses is flagged");
    check(choices[1].technicalComparison EQ "different" AND choices[1].publicComparison EQ "match",
        "A different timer folder is flagged separately from the matching public reference");
    choices=matcher.comparisonEvents([{eventId=42339},{eventId=42340}],incoming,location);
    check(!choices[1].hasUrls AND choices[1].technicalComparison EQ "missing" AND choices[1].publicComparison EQ "missing",
        "Unregistered URLs are not mismatches");
    check(choices[2].hasUrls AND choices[2].technicalComparison EQ "missing" AND choices[2].publicComparison EQ "missing"
        AND !len(choices[2].url) AND !len(choices[2].publicUrl),"Private URLs are neither comparable nor exposed");
    incoming.publicUrl="";
    choices=matcher.comparisonEvents([{eventId=42337}],incoming,location);
    check(choices[1].publicComparison EQ "missing" AND !choices[1].urlMatch,"A missing provider URL is not a mismatch");
    check(!len(matcher.reviewUrl("https://example.invalid/##/race?foo=bar")) AND !len(matcher.reviewUrl("https://user@example.invalid/##/race"))
        AND !len(matcher.reviewUrl("javascript:alert(1)")),"Private or unsafe URLs are never displayed");
}

queryExecute("UPDATE public.tb_evento_corridas SET url_wiclax='https://www.timer.example/resultados/data/1VINRA4/event.json',
    url_resultado='https://www.timer.example/resultados/##/corrida-do-social-2026' WHERE id_evento=42339");
social={name="CORRIDA DO SOCIAL 2026",startDate="",endDate="",
    url="https://timer.example/resultados/data/1VINRA4/event.json",publicUrl="https://timer.example/resultados/##/corrida-do-social-2026"};
center={city="CENTRO",state=""};
choices=matcher.comparisonEvents([],social,center);
numericReview=matcher.comparisonEvents([],social,center,javaCast("double",choices[1].eventId));
check(numericReview[1].eventId EQ choices[1].eventId,"An integral Double review ID must reach PostgreSQL as an integer");
check(arrayLen(choices) EQ 1 AND choices[1].eventId EQ 42339 AND choices[1].urlMatch
    AND choices[1].cityComparison EQ "different","www aliases match despite incorrect metadata and no name candidate");
social.url=replace(social.url,"1VINRA4","1vinra4");
check(!arrayLen(matcher.comparisonEvents([],social,center)),"RaceTag codes are case-sensitive");
social.url="https://another.example/resultados/data/1VINRA4/event.json";
check(!arrayLen(matcher.comparisonEvents([],social,center)),"The ID alone on another domain is not a candidate");
social.url="https://timer.example/resultados/data/1VINRA4/event.json";
queryExecute("UPDATE public.tb_evento_corridas SET url_wiclax='https://timer.example/resultados/data/1VINRA4/event.json' WHERE id_evento=42341");
choices=matcher.comparisonEvents([],social,center);
check(arrayLen(choices) EQ 2 AND choices[1].urlMatch AND !choices[2].urlMatch,
    "Do not hide a competing technical reference without a public URL");
social.publicUrl="";
check(arrayLen(matcher.comparisonEvents([],social,center)) EQ 2,"Technical paths still provide options when the public URL is missing");

transaction {
    timerBase="https://resultados.racetag.com.br/trcrono/";
    mirrorBase="https://result.racetag.com.br/mycrono/";
    technicalPath="data/1I5RDZ5/event.json";
    publicPath="##/corrida-da-virada";
    mirrorSource={name="Virada",startDate="",endDate="",url=mirrorBase & technicalPath,publicUrl=mirrorBase & publicPath};
    queryExecute("UPDATE public.tb_evento_corridas SET url_wiclax=:technical,url_resultado=:official WHERE id_evento=42337",
        {technical=timerBase & technicalPath,official=timerBase & publicPath});
    choices=matcher.comparisonEvents([],mirrorSource,center);
    check(arrayLen(choices) EQ 1 AND choices[1].eventId EQ 42337 AND choices[1].urlMatch
        AND choices[1].url EQ timerBase & technicalPath AND choices[1].hasResults,
        "The MyCrono mirror matches the real timer's exact code and public slug, without obscuring existing results");
    mirrorSource.publicUrl=mirrorBase & "##/outra";
    choices=matcher.comparisonEvents([],mirrorSource,center);
    check(!choices[1].urlMatch AND choices[1].technicalComparison EQ "match" AND choices[1].publicComparison EQ "different",
        "The same code does not make an unrelated public slug equivalent");
    for (wrong in ["https://resultados.racetag.com.br/other/" & technicalPath,
            "https://timer.example/mycrono/" & technicalPath,mirrorBase & "data/1i5rdz5/event.json",
            mirrorBase & "data/1I5RDZ52/event.json",mirrorBase & "extra/" & technicalPath]) {
        mirrorSource.url=wrong;
        check(!arrayLen(matcher.comparisonEvents([],mirrorSource,center)),"No mirror across real timers, domains or different technical codes");
    }
    mirrorSource.url=mirrorBase & technicalPath;
    mirrorSource.publicUrl=mirrorBase & publicPath;
    queryExecute("UPDATE public.tb_evento_corridas SET url_wiclax='https://resultados.racetag.com.br/other-test/data/1I5RDZ5/event.json' WHERE id_evento=42339");
    check(arrayLen(matcher.comparisonEvents([],mirrorSource,center)) EQ 1,"Test timers are not MyCrono mirrors");
    queryExecute("UPDATE public.tb_evento_corridas SET url_wiclax=replace(url_wiclax,'other-test','other') WHERE id_evento=42339");
    check(arrayLen(matcher.comparisonEvents([],mirrorSource,center)) EQ 2,"Two timers with this code stay visible for review");
    queryExecute("UPDATE public.tb_evento_corridas SET url_wiclax=:technical,url_resultado=:official WHERE id_evento=42337",
        {technical=mirrorBase & technicalPath,official=mirrorBase & publicPath});
    mirrorSource.url=timerBase & technicalPath;
    mirrorSource.publicUrl=timerBase & publicPath;
    choices=matcher.comparisonEvents([],mirrorSource,center);
    check(arrayLen(choices) EQ 1 AND choices[1].eventId EQ 42337 AND choices[1].urlMatch,
        "The real timer finds a MyCrono catalogue reference, never the unrelated real timer");
    check(matcher.officialTimer(timerBase & technicalPath & "/","1I5RDZ5") EQ "trcrono"
        AND !len(matcher.officialTimer(timerBase & technicalPath,"1i5rdz5"))
        AND !len(matcher.officialTimer(replace(timerBase,"trcrono","trcrono-test") & technicalPath,"1I5RDZ5")),
        "Official timer parsing requires the exact ID on a production RaceTag host and path");
    transaction action="rollback";
}

writeOutput("RACETAG_CATALOG_MATCHER_OK");
</cfscript>
