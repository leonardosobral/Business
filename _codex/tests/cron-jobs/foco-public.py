"""Generate offline CFML tests for the public photo action. No HTTP or database writes."""
from pathlib import Path

jobs = Path(__file__).resolve().parents[3] / "api/foco/jobs"
print("<cfscript>")
for name in ("public-page.cfm", "public-audit.cfm"):
    module = jobs / name
    if module.exists():
        print(module.read_text().split("<cfscript>", 1)[1].split("</cfscript>", 1)[0])
print(r'''
function assertPublic(required boolean pass,required string why){
    if (!pass)throw(message=why);
    variables.tests++;
}
tests=0;
assertPublic(structKeyExists(variables,"focoPublicInspect"),"Cron does not inspect the public photo action");
function photoFixture(required array data, string extra="", boolean duplicate=false){
    var tag='<button type="button" class="btn" data-mdb-modal-init data-mdb-target="##modal_cupom_foco" '
        & extra & ' data-mdb-foco-galleries="' & encodeForHTMLAttribute(serializeJSON(data)) & '">Fotos</button>';
    var page='<a class="event-correction-link" href="/atendimento/?origem=correcao-evento&amp;evento=22##novo-chamado"></a>'
        & '<div id="pos-prova"><div class="event-result-action-row">' & (arrayLen(data) ? tag : "") & (duplicate ? tag : "") & '</div></div>'
        & '<div id="modal_cupom_foco"><a id="linkFoco"></a><div id="focoGalleryList"></div></div>';
    return {code=200,doc=createObject("java","org.jsoup.Jsoup").parse(page)};
}
assertPublic(focoPublicUrl("Teste-1")=="https://roadrunners.run/evento/Teste-1/","Public origin");
assertPublic(find("%3F",focoPublicUrl("ano?"))>0,"Encode query character");
for (bad in ["..",".","/etc","foo/bar","https://outro/","",chr(92)&"abc"])
    assertPublic(!len(focoPublicUrl(bad)),"Unsafe path");
slug={id="101",url="https://www.focoradical.com.br/prova/teste-2026",source="vinculo"};
num={id="102",url="https://www.focoradical.com.br/busca-numero?type=1&competition_id=102",source="vinculo"};
s={pageId=22,visible=true,links=[{gallery="101",path="teste-2026"}]};
assertPublic(focoPublicInspect(s,photoFixture([slug]))=="ok","Photo-only button");
assertPublic(focoPublicInspect(s,photoFixture([]))=="missing_button","Modal alone is insufficient");
assertPublic(focoPublicInspect(s,photoFixture([slug],"hidden"))=="invalid_button","Hidden");
assertPublic(focoPublicInspect(s,photoFixture([slug],"disabled"))=="invalid_button","Disabled");
assertPublic(focoPublicInspect(s,photoFixture([slug],'style="color:red; display: none !important"'))=="invalid_button","Inline style");
hiddenParent=photoFixture([slug]);
hiddenParent.doc.select("##pos-prova").attr("style","visibility:hidden");
assertPublic(focoPublicInspect(s,hiddenParent)=="invalid_button","Hidden ancestor");
assertPublic(focoPublicInspect(s,photoFixture([slug],"",true))=="invalid_button","Duplicate");
for (field in ["url","id","source"]) {
    bad=duplicate(slug);
    bad[field]=field=="url" ? "https://www.focoradical.com.br.example/prova/teste-2026" : (field=="id"?"0101":"badge");
    assertPublic(focoPublicInspect(s,photoFixture([bad]))=="wrong_gallery","Mismatched "&field);
}
badPage=photoFixture([slug]);
badPage.doc.select("button").attr("data-mdb-foco-galleries","{");
assertPublic(focoPublicInspect(s,badPage)=="wrong_gallery","Malformed data");
s.pageId=23;
assertPublic(focoPublicInspect(s,photoFixture([slug]))=="wrong_event","Wrong final event");
s.pageId=22;
arrayAppend(s.links,{gallery="102",path=""});
assertPublic(focoPublicInspect(s,photoFixture([num,slug]))=="ok","Multiple galleries out of order");
assertPublic(focoPublicInspect(s,photoFixture([slug]))=="wrong_gallery","Missing gallery");
assertPublic(focoPublicInspect(s,photoFixture([slug,slug]))=="wrong_gallery","Duplicate gallery");
s.links=[{gallery="0",path=""}];
zero={id="0",url="https://www.focoradical.com.br/busca-numero?type=1&competition_id=0",source="vinculo"};
assertPublic(focoPublicInspect(s,photoFixture([zero]))=="invalid_id","Do not accept legacy zero");
arrayAppend(s.links,{gallery="101",path="teste-2026"});
assertPublic(focoPublicInspect(s,photoFixture([zero,num]))=="wrong_gallery","Check the remaining destination first");
assertPublic(focoPublicInspect(s,photoFixture([zero,slug]))=="invalid_id","Only a verified placeholder");
s.visible=false;
assertPublic(focoPublicInspect(s,photoFixture([]))=="hidden","Before release or suspended");
assertPublic(focoPublicInspect(s,photoFixture([num]))=="unexpected_button","Unexpected visibility");
assertPublic(focoPublicInspect(s,{code=503})=="http_error","Temporary outage");
assertPublic(focoPublicInspect(s,{code=404})=="not_found","404");
assertPublic(focoPublicInspect(s,{code=301})=="redirect","Unknown redirect");
hist={};
s.id=22;
s.releaseTime=0;
assertPublic(focoPublicSave(s,"not_found",404,hist)=="retry","First failure is transient");
assertPublic(focoPublicSave(s,"http_error",503,hist)=="retry" && hist["22"].failures==1,"Changed reason");
assertPublic(focoPublicSave(s,"http_error",503,hist)=="retry","Retry");
assertPublic(focoPublicSave(s,"http_error",503,hist)=="review","Persisting failure");
assertPublic(focoPublicSave(s,"ok",200,hist)=="ok" && hist["22"].failures==0,"Recovered");
assertPublic(hist["22"].due-hist["22"].checked==216000,"Revisit in 60 hours");
assertPublic(focoPublicDue({checked=100,due=604900,failures=0})==216100,"Bring older success forward");
assertPublic(focoPublicDue({checked=100,due=101,failures=0})==101,"Keep earlier release");
assertPublic(focoPublicDue({checked=100,due=3700,failures=1})==3700,"Do not delay retry");
assertPublic(focoPublicCapacity(40,0.2)==12 && focoPublicCapacity(3,0.2)==3,"Cap maximum and honor smaller limit");
assertPublic(focoPublicCapacity(12,0.6)==6 && focoPublicCapacity(12,-1)==6,"Reduce under pressure or unknown load");
assertPublic(focoPublicCapacity(12,0.85)==0,"High load stops batch");
assertPublic(focoPublicPauseUntil({a={checked=100},b={checked=200}},true)==290,"Space ordinary batches");
assertPublic(focoPublicPauseUntil({a={checked=100},b={checked=200}},false)==0,"Single event diagnosis");
assertPublic(focoPublicPauseUntil({a={checked=100,pause_until=500},b={checked=200}},false)==500,"Respect outage across jobs");
assertPublic(focoPublicBackoff(200,1,0)==0 && focoPublicBackoff(200,2,0)==300,"Two slow replies stop requests");
assertPublic(focoPublicBackoff(429,0,0)==900 && focoPublicBackoff(503,0,1800)==1800,"Honor Retry-After");
assertPublic(focoPublicBackoff(500,0,0)==300 && focoPublicBackoff(404,0,0)==0,"Distinguish error from repairable tag");
assertPublic(focoPublicDelay(1000,1100)==1150 && focoPublicDelay(1000,2500)==0,"Pace every new request");
assertPublic(focoPublicGet("test",getTickCount()+1000,{lastStart=0}).code==-3,"Never start a fetch without enough time");
s.releaseTime=hist["22"].checked+3600;
assertPublic(focoPublicSave(s,"hidden",200,hist)=="hidden" && hist["22"].due==s.releaseTime,"Release check");
expired=focoPublicRun(0,40,false,getTickCount()-110000);
assertPublic(!expired.checked && expired.deferred && !expired.repaired,"Leave the queue intact if the budget expired");
writeOutput(serializeJSON({passed=tests}));
</cfscript>''')
