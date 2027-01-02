<cfscript>
// Run in the disposable test root with racetag-provider-fixture.cfc as transport.
recoverySource=new services.RaceTagRecoverySource();
recoveryEngine=new services.RaceTagQueueProcessor();
recoveryUrl="https://resultados.racetag.com.br/timer/data/ABC/event.json";
recoveryMirror=replace(recoveryUrl,"/timer/","/mycrono/");
recoveryPrimary=recoveryEngine.automaticSource(recoveryUrl,"ABC");
recoveryRace={code="ABC",client="",city="Gurjão",uf="PB",firstDay="2026-11-01",lastDay="2026-11-01",requireSlug=true,slug="dia-um"};
recoveryMeta={id="ABC",tenantId="adbd3d7a-1b83-4099-8efa-b69e716e17a6",cloudId="6ab0a0e0-7c7e-4400-baa9-6780b3dec776",
    routes=[{i="5",n="5KM",d=5000}],openResultsEnabled=true};
recoveryCatalog=[{id="ABC",link="dia-um",place="GURJAO/PB",startDate="2026-11-01",endDate="2026-11-01",
    cloudId=recoveryMeta.cloudId,tenantId=recoveryMeta.tenantId}];
// The provider can omit accents or use combining marks in the same city name.
for (recoveryPlace in ["GURJAO/PB","Gurjão - PB","Gurja" & chr(771) & "o/PB"]) {
    recoveryCopy=duplicate(recoveryCatalog);
    recoveryCopy[1].place=recoveryPlace;
    if (!recoverySource.catalogueMatches(recoveryRace,recoveryMeta,recoveryCopy))
        throw(type="TestFailure",message="Grafias equivalentes do município deveriam coincidir.");
}
if (recoverySource.catalogueMatches(recoveryRace,recoveryMeta,[recoveryCatalog[1],recoveryCatalog[1]]))
    throw(type="TestFailure",message="Código duplicado no catálogo aceito.");
recoveryRoster=[{n=1,nm="Atleta",r="5",g="F",c="A"}];
recoveryTimes=duplicate(recoveryRoster);
recoveryTimes[1].tn="00:20:01.110";
recoveryTimes[1].tg="00:20:02.000";
request.fixtureProvider={};
request.fixtureReads=[];
request.fixtureProvider[hash(recoveryUrl,"SHA-256")]=recoveryMeta;
request.fixtureProvider[hash(replace(recoveryUrl,"event.json","results.json"),"SHA-256")]=recoveryRoster;
request.fixtureProvider[hash(recoveryMirror,"SHA-256")]=duplicate(recoveryMeta);
request.fixtureProvider[hash(replace(recoveryMirror,"event.json","results.json"),"SHA-256")]=recoveryTimes;
request.fixtureProvider[hash(replace(recoveryMirror,"ABC/event.json","events.json"),"SHA-256")]=recoveryCatalog;
recoveryChoice=recoverySource.resolve(recoveryEngine,recoveryRace,recoveryPrimary);
if (recoveryChoice.status!="ready" || recoveryChoice.reason!="confirmed_mirror" || arrayLen(request.fixtureReads)!=5
    || compare(request.fixtureReads[5],replace(recoveryMirror,"ABC/event.json","events.json")))
    throw(type="TestFailure",message="Espelho autorizado não selecionado.");
for (recoveryMismatch in [{tenantId=createUUID()},{cloudId=recoveryMeta.tenantId},{id="XYZ"},{openResultsEnabled=false},
    {openResultsEnabled="true"},{routes=[{i="5",n="5KM",d=5001}]}]) {
    request.fixtureReads=[];
    recoveryCopy=duplicate(recoveryMeta);
    structAppend(recoveryCopy,recoveryMismatch,true);
    request.fixtureProvider[hash(recoveryMirror,"SHA-256")]=recoveryCopy;
    recoveryChoice=recoverySource.resolve(recoveryEngine,recoveryRace,recoveryPrimary);
    if (recoveryChoice.status!="review" || arrayLen(request.fixtureReads)!=3)
        throw(type="TestFailure",message="A origem divergente não foi bloqueada antes dos tempos.");
}
request.fixtureProvider[hash(recoveryMirror,"SHA-256")]=duplicate(recoveryMeta);
request.fixtureProvider[hash(replace(recoveryMirror,"event.json","results.json"),"SHA-256")]=recoveryRoster;
if (recoverySource.resolve(recoveryEngine,recoveryRace,recoveryPrimary).status!="waiting")
    throw(type="TestFailure",message="Inscritos sem tempos não foram adiados.");
for (recoveryMismatch in [{place="Gurjão/RJ"},{place="Sertânia/PB"},{place="Gurjãozinho/PB"},
    {link="outra"},{startDate="2025-11-01"},{endDate="2026-11-02"}]) {
    recoveryCopy=duplicate(recoveryCatalog);
    structAppend(recoveryCopy[1],recoveryMismatch,true);
    if (recoverySource.catalogueMatches(recoveryRace,recoveryMeta,recoveryCopy))
        throw(type="TestFailure",message="Metadados divergentes do catálogo.");
}
request.fixtureProvider[hash(replace(recoveryUrl,"event.json","results.json"),"SHA-256")]=recoveryTimes;
request.fixtureProvider[hash(replace(recoveryUrl,"ABC/event.json","events.json"),"SHA-256")]=recoveryCatalog;
request.fixtureReads=[];
if (recoverySource.resolve(recoveryEngine,recoveryRace,recoveryPrimary).reason!="direct" || arrayLen(request.fixtureReads)!=3
    || compare(request.fixtureReads[3],replace(recoveryUrl,"ABC/event.json","events.json")))
    throw(type="TestFailure",message="A publicação do cronometrador deveria ter prioridade.");
// A large publication on the confirmed mirror must be prepared before the event lock.
recoveryMany=[];
for (recoveryNumber=1; recoveryNumber<=1501; recoveryNumber++) {
    arrayAppend(recoveryMany,{n=recoveryNumber,nm="Atleta " & recoveryNumber,r="5",g="F",c="A",
        tn="00:20:01.110",tg="00:20:02.000"});
}
request.fixtureProvider[hash(replace(recoveryUrl,"event.json","results.json"),"SHA-256")]=recoveryRoster;
request.fixtureProvider[hash(replace(recoveryMirror,"event.json","results.json"),"SHA-256")]=recoveryMany;
recoveryChoice=recoverySource.resolve(recoveryEngine,recoveryRace,recoveryPrimary);
if (recoveryChoice.status!="ready" || recoveryChoice.reason!="confirmed_mirror"
    || recoveryChoice.response.recoveryPlan.finish!=1501 || arrayLen(recoveryChoice.response.recoveryPlan.blocks)!=4)
    throw(type="TestFailure",message="O espelho confirmado não encaminhou o lote grande.");
recoveryMany[1501].n=1;
if (recoverySource.resolve(recoveryEngine,recoveryRace,recoveryPrimary).reason!="invalid_identity")
    throw(type="TestFailure",message="Duplicidade no último bloco do espelho aceita.");
request.fixtureReads=[];
recoveryMeta.openResultsEnabled=false;
request.fixtureProvider[hash(recoveryUrl,"SHA-256")]=recoveryMeta;
if (recoverySource.resolve(recoveryEngine,recoveryRace,recoveryPrimary).status!="review" || arrayLen(request.fixtureReads)!=1)
    throw(type="TestFailure",message="Uma recusa não pode ser contornada pelo espelho.");
request.fixtureProvider={};
try {
    recoverySource.resolve(recoveryEngine,recoveryRace,recoveryPrimary);
    throw(type="TestFailure",message="Fonte indisponível aceita.");
} catch (RaceTag.ProviderUnavailable expectedRetry) {
    // Transport failures must remain retryable, without claiming a queue item.
}
</cfscript>
