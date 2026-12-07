<cfscript>
if (!(request.gorunnersTestFixture ?: false)) abort;
function checkAudience(required boolean passed, required string description) {
    if (!passed) throw(message=description);
    arrayAppend(results, description);
}
results = [];
sample = {
    period={from="2026-10-01T12:00:00.000Z", to="2026-10-31T12:00:00.000Z"},
    dau=0, wau=5, mau=6, active_runners=6, runs=19, km=125.4, areas_conquered=91,
    cities=[{name="Cidade A", state="RJ", users="<5"}, {name="Cidade B", users=5}],
    platforms=[{name="Web", pct=12.5}], run_hours=[{hour=8, pct=100}],
    monthly=[{month="2026-10", active_runners=6, runs=19, km=125.4}]
};
fixture = {enabled=false, calls=0, fail=false, data=duplicate(sample)};
api = {
    reportsReady=function() { return fixture.enabled; },
    call=function(required string method, required string path) {
        fixture.calls++;
        fixture.method = method;
        fixture.path = path;
        if (fixture.fail) throw(message="falha simulada");
        return fixture.data;
    }
};
service = new administracao.gorunners.AudienceReport(api);
result = service.load();
checkAudience(result.status EQ "unconfigured" && fixture.calls EQ 0 && !structKeyExists(result, "data"), "Sem escopo, nenhuma chamada ou contador.");
fixture.enabled = true;
result = service.load();
checkAudience(result.status EQ "ready" && fixture.calls EQ 1 && fixture.method EQ "GET" && fixture.path EQ "/analytics/audience", "Consulta de leitura à API contratada.");
checkAudience(result.data.dau EQ 0 && result.data.km EQ 125.4 && result.data.monthly[1].active_runners EQ 6 && result.data.run_hours[1].pct EQ 100, "Zero e métricas reais preservados.");
checkAudience(result.data.cities[1].users EQ "<5" && result.data.cities[2].state EQ "" && result.data.cities[2].users EQ 5, "Supressão, limiar e UF opcional preservados.");
fixture.data.cities[1].users = 4;
checkAudience(service.load().data.cities[1].users EQ "<5", "Contagem pequena protegida.");
fixture.data.cities = []; fixture.data.platforms = []; fixture.data.monthly = [];
checkAudience(service.load().status EQ "ready", "Coleções vazias válidas.");
structDelete(fixture.data, "runs");
result = service.load();
checkAudience(result.status EQ "unavailable" && !structKeyExists(result, "data"), "Dados incompletos não produzem indicadores.");
fixture.data = duplicate(sample);
fixture.data.platforms[1].pct = 101;
checkAudience(service.load().status EQ "unavailable", "Percentual inválido rejeitado.");
fixture.data = duplicate(sample);
fixture.data.period.to = fixture.data.period.from;
checkAudience(service.load().status EQ "unavailable", "Período inválido rejeitado.");
fixture.fail = true;
result = service.load();
checkAudience(result.status EQ "unavailable" && !structKeyExists(result, "data"), "Falha de transporte não produz dados.");
overview = new administracao.gorunners.GameOverview();
publicSample = {users=500, activities=231, distance_km=6000, hexes=0, clubs=3, updated_at="2026-12-04T12:00:00.000Z", cached=true};
function parseOverview(required struct payload, numeric status=200) {
    return overview.fromResponse({statusCode=status, fileContent=serializeJSON(payload)});
}
result = parseOverview(publicSample);
checkAudience(result.status EQ "ready" && result.data.hexes EQ 0 && result.data.distance_km EQ 6000
    && result.data.updated_at EQ publicSample.updated_at, "Resumo público com data da fonte, contagens e zeros observados.");
for (invalidOverview in [
    {cached=false}, {error=true}, {updated_at="2026-02-31T12:00:00Z"}, {users=-1},
    {clubs=1.5}, {clubs=true}, {activities="inválida"}
]) {
    state = duplicate(publicSample);
    structAppend(state, invalidOverview, true);
    result = parseOverview(state);
    checkAudience(result.status EQ "unavailable" && !structKeyExists(result,"data"),
        "Resumo público descarta resposta com " & structKeyList(invalidOverview) & "=" & invalidOverview[structKeyList(invalidOverview)] & ".");
}
state = duplicate(publicSample);
structDelete(state,"hexes");
checkAudience(parseOverview(state).status EQ "unavailable" && parseOverview(publicSample,503).status EQ "unavailable"
    && overview.fromResponse({statusCode=200,fileContent="<html>"}).status EQ "unavailable", "Resumo público rejeita campo ausente, falha HTTP e HTML.");
</cfscript>
<!--- Synthetic identities and session selections are confined to the isolated test application. --->
<cfset scenarios = [
    {label="Administrador global direto", allowed=true},
    {label="Cliente", admin=false, accountId="31", companyMenu=true},
    {label="Administrador com conta selecionada", accountId="31", companyMenu=true},
    {label="Delegação da requisição", mode="DELEGATED"},
    {label="Delegação da sessão", sessionMode="DELEGATED"},
    {label="Simulação da conta", simulation=true, accountId="31"},
    {label="Simulação guardada em sessão", sessionSimulation=31},
    {label="Contexto de suporte", support=true, accountId="31"},
    {label="Seleção de conta inválida", invalid=true},
    {label="Identidade ausente", anonymous=true}
]/>
<cfset sessionKeys = ["businessAccessSelection","businessSimulatedAccountId","businessSupportSession","businessAccessSelectionInvalid"]/>
<cfset requestKeys = ["businessIdentity","businessAccessContext"]/>
<cfset savedSession = {}/>
<cfset savedRequest = {}/>
<cfloop array="#sessionKeys#" index="key"><cfif structKeyExists(SESSION,key)><cfset savedSession[key]=SESSION[key]/></cfif></cfloop>
<cfloop array="#requestKeys#" index="key"><cfif structKeyExists(REQUEST,key)><cfset savedRequest[key]=REQUEST[key]/></cfif></cfloop>
<cftry>
    <cfset VARIABLES.template="/administracao/gorunners/"/>
    <cfset VARIABLES.goRunnersAdminTab="nova-zona"/>
    <cfset VARIABLES.adsAccessCanViewZones=true/>
    <cfloop array="#scenarios#" index="scenario">
        <cfloop array="#sessionKeys#" index="key"><cfset structDelete(SESSION,key)/></cfloop>
        <cfset REQUEST.businessIdentity={id=42}/>
        <cfif structKeyExists(scenario,"anonymous")><cfset structDelete(REQUEST,"businessIdentity")/></cfif>
        <cfset REQUEST.businessAccessContext={accessMode=(scenario.mode ?: "DIRECT")}/>
        <cfset SESSION.businessAccessSelection={accessMode=(scenario.sessionMode ?: "DIRECT")}/>
        <cfif structKeyExists(scenario,"sessionSimulation")><cfset SESSION.businessSimulatedAccountId=scenario.sessionSimulation/></cfif>
        <cfif structKeyExists(scenario,"support")><cfset SESSION.businessSupportSession={}/></cfif>
        <cfif structKeyExists(scenario,"invalid")><cfset SESSION.businessAccessSelectionInvalid=true/></cfif>
        <cfset VARIABLES.businessEffectiveIsAdmin=!structKeyExists(scenario,"admin")/>
        <cfset VARIABLES.businessAccountSimulationActive=scenario.simulation ?: false/>
        <cfset VARIABLES.businessActiveAccountId=scenario.accountId ?: ""/>
        <cfset VARIABLES.adsAccessHasAccount=len(VARIABLES.businessActiveAccountId) GT 0/>
        <cfsavecontent variable="platformMenu"><cfinclude template="../../includes/estrutura/sidenav_gorunners_admin.cfm"/></cfsavecontent>
        <cfsavecontent variable="adsMenu"><cfinclude template="../../includes/estrutura/sidenav_gorunners.cfm"/></cfsavecontent>
        <cfset allowed = scenario.allowed ?: false/>
        <cfset checkAudience(VARIABLES.goRunnersAdminAllowed EQ allowed
            AND (find('href="/administracao/gorunners/"', platformMenu) GT 0) EQ allowed
            AND (find('href="/administracao/gorunners/nova-zona.cfm" aria-current="page"', platformMenu) GT 0) EQ allowed
            AND (find('href="/administracao/gorunners/nova-zona.cfm"', adsMenu) GT 0) EQ allowed
            AND (find('href="/ads/gorunners/"', adsMenu) GT 0) EQ (scenario.companyMenu ?: false), scenario.label & " — menus Plataforma e publicidade.")/>
    </cfloop>
    <cffinally>
        <cfloop array="#sessionKeys#" index="key"><cfset structDelete(SESSION,key)/></cfloop>
        <cfloop array="#requestKeys#" index="key"><cfset structDelete(REQUEST,key)/></cfloop>
        <cfset structAppend(SESSION,savedSession)/>
        <cfset structAppend(REQUEST,savedRequest)/>
    </cffinally>
</cftry>
<cfscript>
writeOutput(serializeJSON(results));
</cfscript>
