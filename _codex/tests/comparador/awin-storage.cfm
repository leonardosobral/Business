<cfscript>
cfsetting(showdebugoutput=false,requesttimeout=45);
checks=0;
function check(required boolean ok,required string label){
    if(!ok)throw(type="AwinTestFailure",message=arguments.label);
    variables.checks++;
}
root=getTempDirectory() & 'business-awin-check-' & createUUID();
admin={actorId=1,isAdmin=true,delegated=false,isPost=true,csrfVerified=true};
directoryCreate(root);
try {
    directoryCreate(root & '/cache');
    publication=new AwinStorageFixture().init(root);
    feed=new services.ComparadorAwinFeedService().init(root);
    pubPath=root & '/cache/publication.json';
    feedPath=root & '/cache/feed-publication.json';
    fixture={schemaVersion=1,publisherId='1455398',sourceUpdatedAt='',publishedAt='',offers=[],decisions=[],
        rules={'100'={mode='bloqueado',reason='Revisão de preço'}},history=[]};
    for(i=1;i<=105;i++)arrayAppend(fixture.history,{seq=i});
    fileWrite(pubPath,serializeJSON(fixture),'utf-8');
    fileWrite(feedPath,serializeJSON({schemaVersion=1,publisherId='1455398',offers=[],feeds=[],blocked={},history=fixture.history}),'utf-8');
    data={publisherId='1455398',updatedAt=createObject('java','java.time.Instant').now().toString(),promotions=[]};
    publication.synchronize(admin,data);
    written=deserializeJSON(fileRead(pubPath,'utf-8'));
    check(arrayLen(written.history)==100,'Limite da publicação de campanhas');
    check(written.history[1].action=='sincronizar' AND written.history[100].seq==99,'Ordem e retenção das campanhas');
    check(written.rules['100'].reason=='Revisão de preço','Regra editorial preservada');
    feed.saveBlock(admin,'13:10','bloquear',feed.dashboard(admin).token);
    written=deserializeJSON(fileRead(feedPath,'utf-8'));
    check(arrayLen(written.history)==100 AND written.history[100].seq==99,'Retenção do histórico de preços');
    check(written.blocked['13:10'] AND written.history[1].action=='bloquear','Bloqueio preservado');
    fileWrite(pubPath,'{"history":[{"at":"incompleto','utf-8');
    broken=fileRead(pubPath,'utf-8');
    caught=false;
    try {publication.synchronize(admin,data);}catch(Comparador.Awin expected){caught=true;}
    check(caught AND compare(broken,fileRead(pubPath,'utf-8'))==0,'Uma publicação ilegível não permite zerar regras');
    check(arrayLen(directoryList(root & '/cache'))==2,'Sem temporários abandonados');
} finally {directoryDelete(root,true);}
writeOutput(serializeJSON({ok=true,checks=checks}));
</cfscript>
