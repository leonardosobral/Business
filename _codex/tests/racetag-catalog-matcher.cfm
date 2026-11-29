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

writeOutput("RACETAG_CATALOG_MATCHER_OK");
</cfscript>
