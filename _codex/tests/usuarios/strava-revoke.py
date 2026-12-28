"""Emit an isolated ColdFusion test with synthetic links and a mock OAuth response."""
from pathlib import Path

base = Path(__file__).resolve().parents[3] / "administracao/usuarios/includes"
helper = (base / "strava_revoke.cfm").read_text().split("<cfscript>")[1].split("</cfscript>")[0]
assert 'url="https://www.strava.com/oauth/revoke"' in helper and 'method="post"' in helper
assert 'redirect=false' in helper and 'type="url"' not in helper
assert 'name="Authorization",value=arguments.authorization' in helper
assert 'name="token",value=arguments.token' in helper
assert 'name="token_type_hint",value=arguments.hint' in helper
helper = helper[helper.index("function userManagerStravaRevokeRequest"):]
helper = helper[:helper.index("    cfhttp(")] + """
    variables.calls++;
    variables.sent=duplicate(arguments);
    reply=variables.mock;
""" + helper[helper.index("    // OAuth revocation"):]
helper = helper[:helper.index("    var source=queryExecute")] + """
    var source=variables.fixture;
""" + helper[helper.index("    if (!source.recordCount"):]
assert "cfhttp" not in helper and "queryExecute" not in helper
print("<cfscript>")
print(helper)
print('''
function userManagerStravaClient() { return variables.auth; }
function expectRevoke(required boolean success,required numeric expectedCalls,string revision="1:5:2") {
    variables.calls=0;
    var ok=false;
    try {
        ok=userManagerStravaRevoke(1,arguments.revision) EQ 5;
    } catch(UserStrava.Unlink expected) {
        if (find("FAKE_",expected.message)) throw(message="Sensitive error");
    }
    if (ok NEQ arguments.success || variables.calls NEQ arguments.expectedCalls)
        throw(message="Unexpected revoke outcome at check " & (variables.checks+1));
    variables.checks++;
}
checks=0;
auth="Basic FAKE_SECRET";
fixture=queryNew("strava_id,revision,shared,refresh_value,access_value","integer,varchar,bit,varchar,varchar",
    [{strava_id=5,revision="1:5:2",shared=false,refresh_value="FAKE_REFRESH",access_value="FAKE_ACCESS"}]);
mock={statusCode="200 OK",fileContent=""};
expectRevoke(true,1);
if (sent.token NEQ "FAKE_REFRESH" || sent.hint NEQ "refresh_token" || sent.authorization NEQ auth)
    throw(message="Incorrect refresh revocation");
expectRevoke(false,0,"1:5:1");
fixture.shared[1]=true;
expectRevoke(false,0);
fixture.shared[1]=false;
fixture.access_value[1]="";
expectRevoke(true,1);
fixture.refresh_value[1]="";
expectRevoke(false,0);
fixture.access_value[1]="FAKE_ACCESS";
expectRevoke(true,1);
if (sent.token NEQ "FAKE_ACCESS" || sent.hint NEQ "access_token") throw(message="Incorrect access revocation");
auth="";
expectRevoke(false,0);
auth="Basic FAKE_SECRET";
for (bad in ["2000","204 No Content","302 Found","400","401 Unauthorized","403","429","500","503","Connection Failure",""]) {
    mock={statusCode=bad,fileContent=""};
    expectRevoke(false,1);
}
for (body in ["<html>Login</html>",'{"error":"FAKE_SECRET"}',"FAKE_ACCESS"]) {
    mock={statusCode="200 OK",fileContent=body};
    expectRevoke(false,1);
}
mock={statusCode="200 OK"};
expectRevoke(false,1);
fixture=queryNew("strava_id");
expectRevoke(false,0);
writeOutput(serializeJSON({checks=checks}));
</cfscript>''')
