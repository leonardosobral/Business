"""Emit isolated ColdFusion tests. Neither the portal nor Strava is called."""
from pathlib import Path

helper = Path(__file__).resolve().parents[3] / 'administracao/usuarios/includes/strava_sync.cfm'
print('<cfscript>')
if helper.exists():
    source = helper.read_text()
    assert 'cfhttpparam(type="url",name="resumo",value="1")' in source
    print(source.split('<cfscript>', 1)[1].split('</cfscript>', 1)[0])
print(r'''
function checkSync(required boolean pass,required string label) {
    if (!pass) throw(message=label);
    variables.checks++;
}
checks=0;
checkSync(structKeyExists(variables,"userManagerStravaFull"),"Missing Strava action");
checkSync(!len(userManagerStravaFull("recentes")),"Recent activity");
checkSync(!compare(userManagerStravaFull("ano"),"true"),"Current year");
checkSync(!compare(userManagerStravaFull("historico"),"promax"),"History");
for(badMode in ["","full","1","promax","ano,recente","ano&limparStrava=1"]) {
    rejected=false;
    try {userManagerStravaFull(badMode);} catch(UserStrava.InvalidMode bad){ rejected=true; }
    checkSync(rejected,"Unexpected mode");
}
summary='{"version":1,"pages":1,"activities":10,"saved":8,"preserved":2,"queued":1,"errors":0,"truncated":false}';
for(status in [0,302,401,403,429,500,504]) {
    r=userManagerStravaResponse(status,summary);
    checkSync(r.level!="sucesso","Unexpected HTTP response");
}
legacy='<html><div class="card"><div class="card-header"><h1>Atividades - Página 1</h1></div><div class="card-body">'
    & '<table class="table table-striped"><tr><td>redacted_fixture</td></tr></table></div></div></html>';
for(text in ["","null","{}","[]",legacy,"<html>Login</html>",left(summary,len(summary)-1),
    replace(summary,'"version":1','"version":2'),replace(summary,'"pages":1','"pages":0'),
    replace(summary,'"pages":1','"pages":21'),replace(summary,'"activities":10','"activities":201'),
    replace(summary,'"saved":8','"saved":9'),replace(summary,'"saved":8','"saved":7'),
    replace(summary,'"queued":1','"queued":11'),replace(summary,'"queued":1','"queued":-1'),
    replace(summary,'"errors":0','"errors":1'),replace(summary,'"errors":0','"errors":false'),
    replace(summary,'"errors":0','"errors":null'),replace(summary,'"errors":0,',''),
    replace(summary,'"preserved":2','"preserved":1.5'),replace(summary,'"preserved":2','"preserved":"2"'),
    replace(summary,'"truncated":false','"truncated":"false"'),replace(summary,'"truncated":false','"truncated":0'),
    replace(summary,'"queued":1','"queued":"redacted_fixture"')]){
    r=userManagerStravaResponse(200,text);
    checkSync(r.level!="sucesso" && !find("redacted_fixture",serializeJSON(r)),"No false success or output disclosure");
}
r=userManagerStravaResponse(200,replace(summary,'{','{"message":"redacted_fixture",'));
checkSync(r.level=="sucesso" && r.activities==10 && !find("redacted_fixture",serializeJSON(r)),"Summary with extra fields");
checkSync(find("8 gravadas",r.message) && find("2 preservadas",r.message) && find("1 novo ponto",r.message)
    && find("fila",r.message) && !findNoCase("creditado",r.message),"Saved, preserved and queued are distinct");
r=userManagerStravaResponse(200,'{"version":1,"pages":1,"activities":1,"saved":0,"preserved":1,"queued":0,"errors":0,"truncated":false}');
checkSync(r.level=="sucesso" && r.activities==1 && find("1 preservada",r.message) && !find("fila",r.message),"Detailed activity kept");
r=userManagerStravaResponse(200,'{"version":1,"pages":2,"activities":204,"saved":204,"preserved":0,"queued":2,"errors":0,"truncated":false}');
checkSync(r.level=="sucesso" && r.activities==204 && find("2 novos pontos",r.message),"Multiple pages");
r=userManagerStravaResponse(200,'{"version":1,"pages":1,"activities":0,"saved":0,"preserved":0,"queued":0,"errors":0,"truncated":false}');
checkSync(r.level=="aviso" && !r.activities,"No activities");
r=userManagerStravaResponse(200,replace(summary,'"truncated":false','"truncated":true'));
checkSync(r.level=="aviso" && find("limite",r.message),"Truncated history");
r=userManagerStravaResponse(200,replace(summary,'"errors":0','"errors":1'));
checkSync(r.level=="erro" && r.activities==10 && find("fila",r.message),"Failure after a successful page");
writeOutput(serializeJSON({checks=checks}));
</cfscript>''')
