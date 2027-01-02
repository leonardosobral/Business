<cfscript>
function recoveryAssert(required boolean ok,required string detail) {
    if (!arguments.ok) throw(type="TestFailure", message=arguments.detail);
}
batchEngine=new services.RaceTagRecoveryBatch();
batchEvent={useLaps=false,routes=[{i="A",d=5000,n="5 KM"},{i="B",d=11875,n="SPRINT"}],
    categories=[{i="C",n="Geral"}],teams=[{i="E",n="Equipe"}]};
batchRows=[
    {n=1,nm="Atleta Um",r="B",g="F",c="C",t="E",tn="00:34:12.5",tg="00:34:13"},
    {n=2,nm="Atleta Dois",r="A",g="M",c="C",s="DSQ",tn="00:25:00",tg="00:25:09"},
    {n=3,nm="Atleta Três",r="A",g="M",c="C",s="DNF"},
    {n=4,nm="Atleta Quatro",r="A",g="F",c="C"}
];
batchEmpty=queryNew("id_resultado,num_peito,percurso,modalidade,sexo,nome");
batchPrior=duplicate(batchEmpty);
queryAddRow(batchPrior,{id_resultado=11,num_peito=1,percurso=5,modalidade="5 KM",sexo="F",nome=" ATLETA  UM "});
batchPlan=batchEngine.prepare(batchEvent,batchRows,batchPrior);
recoveryAssert(batchPlan.valid && batchPlan.total==4 && batchPlan.finish==1,"Lote válido");
recoveryAssert(batchPlan.expected["1"].net=="00:34:12.500" && len(batchPlan.expected["1"].gross)==12,"Precisão");
recoveryAssert(batchPlan.expected["2"].flag==2 && !len(batchPlan.expected["2"].net)
    && batchPlan.expected["3"].flag==1 && batchPlan.expected["4"].flag==4,"Situações");
recoveryAssert(arrayLen(batchPlan.moves)==1 && batchPlan.moves[1].km==11.875 && batchPlan.moves[1].id==11,"Percurso fracionário");
recoveryAssert(batchEngine.prepare(batchEvent,[batchRows[4]],batchEmpty).reason=="no_times","Lista de inscritos");
batchTeams=duplicate(batchEvent);
arrayAppend(batchTeams.teams,{i="E",n="Equipe"});
recoveryAssert(batchEngine.prepare(batchTeams,batchRows,batchEmpty).valid,"Equipe repetida em baterias diferentes");
batchTeams.teams[2].n="Outra equipe";
recoveryAssert(!batchEngine.prepare(batchTeams,batchRows,batchEmpty).valid,"Equipes com o mesmo identificador");
recoveryAssert(!batchEngine.prepare(batchEvent,[batchRows[1],batchRows[1]],batchEmpty).valid,"Duplicidade");
querySetCell(batchPrior,"num_peito",5,1);
recoveryAssert(!batchEngine.prepare(batchEvent,batchRows,batchPrior).valid,"Lote parcial");
querySetCell(batchPrior,"num_peito",1,1);
querySetCell(batchPrior,"nome","Outro atleta",1);
recoveryAssert(!batchEngine.prepare(batchEvent,batchRows,batchPrior).valid,"Troca ambígua");
for (batchMutation in [{c=""},{t="inexistente"},{r="X"},{tn="00:61:02"},{s="?"},{tg="00:01:23"},{g="?"}]) {
    batchCopy=duplicate(batchRows);
    structAppend(batchCopy[1],batchMutation,true);
    recoveryAssert(!batchEngine.prepare(batchEvent,batchCopy,batchEmpty).valid,"Dados inválidos " & structKeyList(batchMutation));
}
for (batchMutation in [{useLaps=true},{routes=[{i="B",d=5000,n="10KM"}]},
    {routes=[{i="B",d=1000,n="KIDS"}]},{categories=[{i="C",n="M"},{i="C",n="F"}]}]) {
    batchTestEvent=duplicate(batchEvent);
    structAppend(batchTestEvent,batchMutation,true);
    recoveryAssert(!batchEngine.prepare(batchTestEvent,[batchRows[1]],batchEmpty).valid,"Metadados inválidos");
}
batchCopy=duplicate(batchRows);
batchCopy[1].c="UNKNOWN";
batchPlan=batchEngine.prepare(batchEvent,batchCopy,batchEmpty);
recoveryAssert(batchPlan.valid && !len(batchEvent.categories[2].n),"Categoria ausente preservada sem inventar faixa");
batchGroup=[];
batchPrevious=duplicate(batchEmpty);
for(batchIndex=1;batchIndex<=10;batchIndex++){
    batchRunner=duplicate(batchRows[1]);
    batchRunner.n=batchIndex;
    batchRunner.nm="Pessoa " & batchIndex;
    arrayAppend(batchGroup,batchRunner);
    queryAddRow(batchPrevious,{id_resultado=batchIndex,num_peito=batchIndex,percurso=11.885,modalidade="SPRINT",
        sexo="F",nome=batchIndex==1 ? "Inscrição anterior" : batchRunner.nm});
}
batchPlan=batchEngine.prepare(batchEvent,batchGroup,batchPrevious);
recoveryAssert(batchPlan.valid && arrayLen(batchPlan.moves)==10,"Retificação de distância na mesma modalidade");
querySetCell(batchPrevious,"percurso",10,1);
recoveryAssert(batchEngine.prepare(batchEvent,batchGroup,batchPrevious).reason=="uncertain_move","Mudança isolada sem identidade");
querySetCell(batchPrevious,"nome","Divergência",2);
recoveryAssert(batchEngine.prepare(batchEvent,batchGroup,batchPrevious).reason=="roster_mismatch","Baixa correspondência");
batchLarge=[];
arrayResize(batchLarge,100001);
recoveryAssert(batchEngine.prepare(batchEvent,batchLarge,batchEmpty).reason=="batch_limit","Limite do arquivo RaceTag");
</cfscript>
