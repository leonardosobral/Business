<cfprocessingdirective pageencoding="utf-8" />
<cfinclude template="matching.cfm" />
<cfinclude template="audit.cfm" />
<cfscript>
checks=[];
function auditCheck(required string label, required boolean passed) {
    arrayAppend(variables.checks,{input=label,passed=passed});
}
function auditRow(id,yr,extra={}) {
    var row={id_evento=id, nome_evento="Corrida da Tia Cotinha " & yr, cidade="São Paulo", estado="SP",
        pais="BR", tipo_corrida="rua", tag="", data_comparacao=createDate(yr,5,1), ativo=true,
        id_agrega_evento=90, tipo_agregacao="corrida", nome_evento_agregado="Corrida da Tia Cotinha"};
    structAppend(row,extra,true);
    return row;
}
function auditRun(rows,metrics={}) {
    var events=queryNew("id_evento,nome_evento,cidade,estado,pais,tipo_corrida,tag,data_comparacao,ativo,id_agrega_evento,tipo_agregacao,nome_evento_agregado",
        "integer,varchar,varchar,varchar,varchar,varchar,varchar,date,bit,integer,varchar,varchar",rows);
    return agregaReviewAudit(events,metrics);
}
function auditCase(extraA,extraB,expected,fragment="",metrics={}) {
    var pairs=auditRun([auditRow(1,2025,extraA),auditRow(2,2026,extraB)],metrics);
    auditCheck("Par " & expected & " " & fragment, arrayLen(pairs)==1 AND pairs[1].level==expected
        AND (!len(fragment) OR findNoCase(fragment,arrayToList(pairs[1].reasons)) GT 0));
}

base={total=100,female=52,distances={"5"=80,"10"=20}};
full={"1"=base,"2"=base,"3"=base,"4"=base};
test=agregaReviewCompareResults({},{});
auditCheck("Duas edições sem coleta", !test.both AND test.risk==0 AND arrayLen(test.reasons)==1);
test=agregaReviewCompareResults({courses={"10"=true}},{courses={"21"=true}});
auditCheck("Sem chegadas, cadastro divergente apenas avisa", !test.both AND test.risk==0 AND arrayLen(test.reasons)==2 AND find("cadastradas",test.reasons[2]));
test=agregaReviewCompareResults({courses={"10"=true,"21"=true}},{courses={"21.0975"=true}});
auditCheck("Basta uma distância cadastrada próxima", !test.both AND test.risk==0 AND arrayLen(test.reasons)==1);
test=agregaReviewCompareResults({total=5,distances={"10"=5},courses={"10"=true}},{total=5,distances={"10"=5},courses={"21"=true}});
auditCheck("Distâncias com chegadas prevalecem sobre o cadastro",test.both AND !arrayLen(test.reasons));
test=agregaReviewCompareResults(base,{total=0,distances={}});
auditCheck("Zero chegadas com coleta não vira queda", !test.both AND test.risk==0);
test=agregaReviewCompareResults(base,{total=100,distances={"5"=50}});
auditCheck("Quilometragem incompleta não vira mudança", test.both AND !test.distancesComplete AND test.risk==0);
test=agregaReviewCompareResults(base,{total=100,distances={"0"=100}});
auditCheck("Quilometragem inválida", !test.distancesComplete AND test.risk==0);
test=agregaReviewCompareResults(base,{total=100,distances={"10"=80,"5"=20}});
auditCheck("Mesmas distâncias com perfil invertido", test.risk==3 AND find("60%",arrayToList(test.reasons)));
test=agregaReviewCompareResults(base,{total=100,distances={"10"=50,"5"=50}});
auditCheck("Limiar de trinta pontos", test.risk==1);
test=agregaReviewCompareResults(base,{total=100,distances={"10"=49,"5"=51}});
auditCheck("Mudança abaixo do limiar", test.risk==0);
test=agregaReviewCompareResults(base,{total=100,distances={"21"=100}});
auditCheck("Nenhuma distância em comum", test.risk==3 AND find("Nenhuma",arrayToList(test.reasons)));
test=agregaReviewCompareResults({total=100,distances={"21.0975"=50,"42.195"=50}},{total=100,distances={"21"=50,"42"=50}});
auditCheck("Meia e maratona com precisão diferente", test.risk==0 AND test.distancesComplete);
test=agregaReviewCompareResults({total=100,distances={"10"=50,"10.05"=50}},{total=100,distances={"10.04"=50,"15"=50}});
auditCheck("Percursos próximos não duplicam a parcela comum", test.risk==1 AND find("50%",arrayToList(test.reasons)));
test=agregaReviewCompareResults({total=100,distances={"5.4"=100}},{total=100,distances={"5"=100}});
auditCheck("Sem arredondar quilômetros fracionários", test.risk==3);
test=agregaReviewCompareResults({total=10,distances={"5"=10}},{total=50,distances={"5"=50}});
auditCheck("Diferença absoluta pequena", test.risk==0);
test=agregaReviewCompareResults(base,{total=200,distances={"5"=160,"10"=40}});
auditCheck("Dobrou sem mudança de composição", test.risk==1 AND arrayLen(test.reasons)==1);
test=agregaReviewCompareResults({total=400,distances={"5"=320,"10"=80}},base);
auditCheck("Queda de quatro vezes sem mudança de composição", test.risk==3 AND arrayLen(test.reasons)==1);
auditCheck("Métricas originais preservadas",base.distances["5"]==80 AND base.distances["10"]==20);
auditCase({},{},"regular","",full);
auditCase({},{},"dados","Faltam chegadas",{"1"=base});
auditCase({},{},"dados","distância",{"1"=base,"2"={total=100,distances={}}});
auditCase({},{},"alta","concluintes",{"1"=base,"2"={total=600,distances={"42.195"=600}}});
auditCase({},{cidade="Sao Paulo"},"regular","",full);
auditCase({},{cidade=""},"dados","identificação",full);
auditCase({},{cidade="Santos"},"atencao","Municípios");
auditCase({},{estado="RJ"},"alta","UFs");
auditCase({},{pais="PT"},"alta","Países");
auditCase({},{tipo_corrida="trail"},"atencao","Tipos");
auditCase({},{nome_evento="Travessia do Deserto"},"atencao","Nomes");
auditCase({},{nome_evento="Travessia do Deserto",cidade="Santos"},"alta","Nomes");
auditCase({},{nome_evento="Corrida da Tia Cotinha Kids"},"atencao","infantil");
auditCase({nome_evento="1a etapa Circuito das Águas"},{nome_evento="Circuito das Águas Etapa II"},"alta","Etapas");
auditCase({nome_evento="2ª Etapa Circuito das Águas"},{nome_evento="II Etapa Circuito das Águas"},"regular","",full);
auditCase({nome_evento="3a Corrida da Tia Cotinha"},{nome_evento="2ª Corrida da Tia Cotinha"},"atencao","Edições");
auditCase({},{data_comparacao=createDate(2026,10,1)},"atencao","dias");
auditCase({nome_evento="Corrida da Cotina"},{nome_evento="Corrida da Cotinha"},"regular","",full);
excluded=auditRun([auditRow(1,2025),auditRow(2,2026,{ativo=false}),auditRow(3,2026,{tipo_agregacao="circuito"}),
    auditRow(4,2026,{id_agrega_evento=91}),auditRow(5,2026,{id_agrega_evento=0}),auditRow(6,2025,{id_agrega_evento=0})],full);
auditCheck("Sem inativos, circuitos, sem vínculo e sem pares entre agregadores",arrayLen(excluded)==0);
rows=[auditRow(4,2027,{nome_evento="3a Corrida da Tia Cotinha"}),auditRow(2,2025,{nome_evento="1ª Corrida da Tia Cotinha"}),
    auditRow(1,2024),auditRow(3,2026)];
multi=auditRun(rows,full);
auditCheck("Todas as seis combinações dos quatro anos",arrayLen(multi)==6);
auditCheck("Desempate favorável a 2025 e 2026",multi[1].focus AND multi[1].leftId==2 AND multi[1].rightId==3 AND multi[1].aggregateId==90);
auditCheck("Intervalos regulares de dois e três anos",multi[6].level=="regular");
arrayAppend(rows,auditRow(5,2026));
multi=auditRun(rows,full);
auditCheck("Mesmo ano e data, desempate por ID e conflito antes das faltas de dados",arrayLen(multi)==10
    AND multi[1].level=="alta" AND multi[1].leftId==3 AND multi[1].rightId==5 AND find("mesmo ano",arrayToList(multi[1].reasons)));
leap=auditRun([auditRow(1,2024,{data_comparacao=createDate(2024,2,29)}),auditRow(2,2026,{data_comparacao=createDate(2026,2,28)})],full);
auditCheck("Intervalo com ano bissexto",leap[1].level=="regular");
test=agregaReviewCompareResults({total=100,female=0,distances={"5"=100}}, {total=120,female=60,distances={"5"=120}});
auditCheck("Coleta de um sexo não decide identidade",test.risk EQ 0 AND test.checkSource AND find("sexo",arrayToList(test.reasons)));
test=agregaReviewCompareResults({total=100,distances={"7.5"=100}}, {total=120,distances={"75"=120}});
auditCheck("Vírgula decimal",test.checkSource AND find("dez vezes",arrayToList(test.reasons)));
writeOutput(serializeJSON(checks));
</cfscript>
