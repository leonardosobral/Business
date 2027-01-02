<cfscript>
// Keep all data in memory. The final bib changes course, so a truncated
// prior query cannot pass even if every source row was examined.
function largeRecoveryFixture(required numeric size) {
    var meta={useLaps=false,routes=[{i="R5",n="5 KM",d=5000},{i="R10",n="10 KM",d=10000}],
        categories=[{i="G",n="Geral"}],teams=[]};
    var rows=[];
    var prior=queryNew("id_resultado,num_peito,percurso,modalidade,sexo,nome",
        "integer,integer,integer,varchar,varchar,varchar");
    arrayResize(rows,arguments.size);
    queryAddRow(prior,arguments.size);
    for (var bib=1;bib<=arguments.size;bib++) {
        var km=(bib mod 4<2) ? 5 : 10;
        var runner={n=bib,nm="Atleta " & bib,g=(bib mod 2 ? "F" : "M"),r="R" & km,c="G"};
        if (bib==arguments.size-3) runner.s="DNF";
        else if (bib!=arguments.size-1) {
            runner.tn="00:38:10.250";
            runner.tg="00:38:11.500";
            if (bib==arguments.size-2) runner.s="DSQ";
        }
        rows[bib]=runner;
        if (bib==arguments.size) km=km==5 ? 10 : 5;
        querySetCell(prior,"id_resultado",100000+bib,bib);
        querySetCell(prior,"num_peito",bib,bib);
        querySetCell(prior,"percurso",km,bib);
        querySetCell(prior,"modalidade",km & " KM",bib);
        querySetCell(prior,"sexo",runner.g,bib);
        querySetCell(prior,"nome",runner.nm,bib);
    }
    return {meta=meta,rows=rows,prior=prior};
}

function checkLargeRecovery(required numeric size) {
    var n=arguments.size;
    var fixture=largeRecoveryFixture(n);
    var engine=new services.RaceTagRecoveryBatch();
    var plan=engine.prepare(fixture.meta,fixture.rows,fixture.prior);
    if (!plan.valid || plan.total!=n || structCount(plan.expected)!=n || plan.finish!=n-3)
        throw(type="TestFailure",message="Lote incompleto de " & n & " registros.",detail=plan.reason);
    if (plan.expected[n-3].flag!=1 || len(plan.expected[n-3].net)
        || plan.expected[n-2].flag!=2 || len(plan.expected[n-2].net) || compare(plan.expected[n-2].gross,"00:38:11.500")
        || plan.expected[n-1].flag!=4 || plan.expected[n].flag!=0 || compare(plan.expected[n].net,"00:38:10.250"))
        throw(type="TestFailure",message="Situações e tempos incorretos no fim do lote de " & n & ".");
    if (arrayLen(plan.moves)!=1 || plan.moves[1].id!=100000+n || plan.moves[1].bib!=n || plan.moves[1].km!=plan.expected[n].km)
        throw(type="TestFailure",message="Troca de percurso ignorada após o registro 1.500.");

    var bulk=new services.RaceTagRecoveryBulk();
    fixture.rows[1].a=0;
    fixture.rows[1].st="2026-11-01T07:00:01.100";
    var blocks=bulk.pack(plan,fixture.rows,2026);
    var firstRow=deserializeJSON(blocks[1])[1];
    var tail=deserializeJSON(blocks[arrayLen(blocks)]);
    if (arrayLen(blocks)!=ceiling(n/500) || arrayLen(tail)!=(n mod 500 ? n mod 500 : 500)
        || tail[arrayLen(tail)][1]!=n || compare(tail[arrayLen(tail)][13],"00:38:10.250")
        || compare(firstRow[8],"2026-12-31") || compare(firstRow[10],"07:00:01.100"))
        throw(type="TestFailure",message="Blocos incompletos ou perda de precisão na preparação da prova.");
    if (len(engine.compareRoster(plan,fixture.prior)) || arrayLen(plan.moves)!=1)
        throw(type="TestFailure",message="A conferência dos temporários duplicou a troca de percurso.");

    // Mutate just the tail, sharing the full fixture across failure cases.
    fixture.rows[n].tn="00:62:00";
    plan=engine.prepare(fixture.meta,fixture.rows,fixture.prior);
    if (plan.valid || plan.reason!="invalid_time" || structCount(plan.expected) || arrayLen(plan.moves))
        throw(type="TestFailure",message="Tempo inválido no último registro deixou um lote parcial.");
    if (n==1501) {
        fixture.rows[n].tn="00:38:10.250";
        fixture.rows[n].n=1;
        plan=engine.prepare(fixture.meta,fixture.rows,fixture.prior);
        if (plan.valid || plan.reason!="invalid_identity")
            throw(type="TestFailure",message="Número repetido entre o primeiro e o último registro.");
        fixture.rows[n].n=n+1;
        plan=engine.prepare(fixture.meta,fixture.rows,fixture.prior);
        if (plan.valid || plan.reason!="partial_roster")
            throw(type="TestFailure",message="A troca do último número de peito ocultou um inscrito anterior.");
        fixture.rows[n].n=n;
        querySetCell(fixture.prior,"num_peito",1,n);
        plan=engine.prepare(fixture.meta,fixture.rows,fixture.prior);
        if (plan.valid || plan.reason!="partial_roster")
            throw(type="TestFailure",message="Número duplicado no final da lista anterior.");
    }
}

checkLargeRecovery(1501);
checkLargeRecovery(5000);
request.raceTagRecoveryDeadline=getTickCount()+500;
try {
    new services.RaceTagRecoveryBulk().checkCapacity();
    throw(type="TestFailure",message="Um lote grande começou sem tempo para a conferência.");
} catch (RaceTag.RecoveryBusy expectedDeferral) {
    // Retry before acquiring the event lock.
} finally {
    structDelete(request,"raceTagRecoveryDeadline");
}
</cfscript>
