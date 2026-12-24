"""Generate offline CFML cases for the official source review. No remote requests."""
import subprocess
from pathlib import Path
jobs = Path(__file__).resolve().parents[3] / 'api/foco/jobs'
prior = subprocess.check_output(['python3',str(Path(__file__).with_name('foco-conflict.py'))],text=True)
print(prior.split('assertions=0;')[0])
for name in ('official-fetch.cfm', 'official-research.cfm', 'official-coverage.cfm', 'official-review.cfm'):
    if (jobs/name).exists():
        text = (jobs/name).read_text().split('<cfscript>',1)[1].split('</cfscript>',1)[0]
        print(text)
print(r'''
assertions=0;
function checkDecision(required struct context,required array options,required struct pages,boolean enabled=true,numeric threshold=80){
 var baseline=focoPlan(options,context,threshold,enabled);
 if(!structKeyExists(variables,"focoOfficialPlan"))return baseline;
 var research=focoOfficialCollect(options,context,baseline,enabled,pages);
 return focoOfficialPlan(options,context,threshold,enabled,research);
}
function eventDoc(required string title, string stamp="2026-01-20T07:30", string town="Recife", string venue="Praca Central") {
 var row={"@type"="SportsEvent","name"=title,"startDate"=stamp,"location"={"name"=venue,"address"={"addressLocality"=town,"addressRegion"="PE"}}};
 return '<script type="application/ld+json">' & serializeJSON(row) & '</script>';
}
function pagesFor(required struct ctx) {
 var cache={};
 cache[hash(ctx.target.urls[1],"SHA-256")]=eventDoc(ctx.target.name);
 cache[hash(ctx.owners["101"].urls[1],"SHA-256")]=eventDoc(ctx.owners["101"].name,"2026-01-20T09:30","Recife","Parque Sul");
 return {cache=cache,remaining=0,used=0,spent=0,started=getTickCount()};
}
a={competitionId="101",competitionName="Corrida da Serra",competitionDate="2026-01-20",score=100,
   place="Recife",uf="PE",exactName=true,exactPlace=true,exactUf=true,exactDate=true,
   data={id="101",competition_path="20260120-corrida-da-serra",launch_date="2026-01-20 11:00:00",photos=1}};
ctx=fixtureContext();ctx.target.urls=["https://www.ticketsports.com.br/e/corrida-da-serra-101"];
o=ctx.owners["101"];o.urls=["https://www.ticketsports.com.br/e/corrida-da-serra-kids-102"];
o.name="Corrida da Serra Kids";
ctx.target.runners=230;
docs=pagesFor(ctx);
p=checkDecision(ctx,[a],docs);
checkFoco(p.source==872 && p.mode=="auto_official_transfer","Two races confirmed separately and only the main title in the gallery");
checkFoco(!checkDecision(ctx,[a],docs,false).source,"autoLink=false");
checkFoco(!checkDecision(ctx,[a],{cache={},remaining=0,used=0,spent=0,started=getTickCount()}).source,"No network evidence");
for(invalid in ["",eventDoc("Corrida da Serra","2025-01-20"),eventDoc("Corrida da Serra","2026-01-20","Olinda"),
 eventDoc("Corrida da Serra Kids"),eventDoc("Corrida da Serra") & eventDoc("Outra prova"),
 replace(eventDoc("Corrida da Serra"),'"SportsEvent"','"SportsEvent","eventStatus":"https://schema.org/EventCancelled"'),
 "<title>Corrida da Serra</title>data 20/01/2026 Recife PE","<html>Verificação de segurança</html>"]){
 bad=pagesFor(ctx);bad.cache[hash(ctx.target.urls[1],"SHA-256")]=invalid;
 checkFoco(!checkDecision(ctx,[a],bad).source,"Reject unsuitable date, city, category, multiple events or unverified page");
}
second=duplicate(a);second.competitionId="102";second.data.id="102";
checkFoco(!checkDecision(ctx,[a,second],docs).source,"No partial answer when another gallery competes");
ctx.rivals=[{name="Corrida da Serra",shortname="",runners=0,id=16}];
checkFoco(!checkDecision(ctx,[a],docs).source,"Conflicting third registration");
ctx.rivals=[];
for(title in ["Corrida da Serra e Corrida Kids","Corrida da Serra Noturna Kids","2 Corrida da Serra 2025","Serra"]){
 bad=duplicate(a);bad.competitionName=title;
 checkFoco(!checkDecision(ctx,[bad],docs).source,"Shared gallery, wrong edition or generic title");
}
o.separate=true;checkFoco(!checkDecision(ctx,[a],docs).source,"Separate categories");o.separate=false;
o.name="Corrida do Porto";o.manual=true;o.links["101"]="manual_review";o.matched="101";o.mode="manual_review";
o.cleanManual=true;
docs=pagesFor(ctx);
checkFoco(checkDecision(ctx,[a],docs).source==872,"Two distinct official venues and start times, exact current album");
o.note=true;checkFoco(!checkDecision(ctx,[a],docs).source,"Never override an annotated choice");o.note=false;
o.cleanManual=false;checkFoco(!checkDecision(ctx,[a],docs).source,"Guard the original link");o.cleanManual=true;
docs.cache[hash(o.urls[1],"SHA-256")]=eventDoc(o.name);
checkFoco(!checkDecision(ctx,[a],docs).source,"No manual change with coincident venue or time");
o.links["102"]="auto_high_score";o.badge="102";
second.competitionName="Corrida do Porto";second.score=72;second.data.launch_date="2026-01-20 22:00:00";
ctx.owners["102"]=o;ctx.target.runners=150;o.runners=550;
docs.cache[hash(o.urls[1],"SHA-256")]=eventDoc(o.name,"2026-01-20T17:00","Recife","Praca Central");
p=checkDecision(ctx,[a,second],docs);
checkFoco(p.source==872 && p.replacement=="102","Only one of two galleries belongs to the other confirmed event");
second.data.launch_date="2026-01-20 10:00:00";
checkFoco(!checkDecision(ctx,[a,second],docs).source,"Second gallery must not predate its own event");
structDelete(o.links,"102");structDelete(ctx.owners,"102");o.badge="";
o.manual=false;o.links["101"]="legacy_badge";o.mode="exact_unique";o.name=ctx.target.name;
o.firstday="2026-01-13";o.lastday=o.firstday;o.separate=true;o.sharedRegistration=true;
o.urls=ctx.target.urls; o.runners=220;
docs=pagesFor(ctx);
checkFoco(checkDecision(ctx,[a],docs).source==872,"Shared official page confirms rescheduled date");
study=focoOfficialCollect([a],ctx,focoPlan([a],ctx,80,true),true,docs);
invalidOwner=duplicate(study);invalidOwner.owner={contradiction=true};
checkFoco(!focoOfficialPlan([a],ctx,80,true,invalidOwner).source,"Never move when the previous owner has conflicting evidence");
o.revision="new";
checkFoco(!focoOfficialPlan([a],ctx,80,true,study).source,"Changed owner under lock");
o.firstday=ctx.target.firstday;o.lastday=o.firstday;o.separate=false;
ctx.target.links["77"]="legacy_badge";ctx.target.badge="77";
expiredUrl="https://www.focoradical.com.br/busca-numero?type=1&competition_id=77";
docs.cache[hash(expiredUrl,"SHA-256")]="cancelada:77";
p=checkDecision(ctx,[a],docs);
checkFoco(p.status=="dismissed" && p.retire=="77","Explicit legacy cancellation and confirmed remaining owner");
for(invalid in ["","404","cancelada:88","erro","Encerrada"]){
 docs.cache[hash(expiredUrl,"SHA-256")]=invalid;
 checkFoco(checkDecision(ctx,[a],docs).status=="conflict","Absence never retires a gallery");
}
docs.cache[hash(expiredUrl,"SHA-256")]="cancelada:77";
ctx.target.links["77"]="manual_review";
checkFoco(checkDecision(ctx,[a],docs).status=="conflict","Never automatically retire manual links");
ctx.target.links["77"]="legacy_badge";
docs.cache[hash(expiredUrl,"SHA-256")]="evento:20260120-corrida-serra";
docs.cache[hash("https://www.focoradical.com.br/evento/20260120-corrida-serra","SHA-256")]="<title>Corrida da Serra - Encerrada</title><h2>Vendas Encerradas!</h2><h3>As fotos deste evento não estão mais disponíveis para venda.</h3>";
p=checkDecision(ctx,[a],docs);
checkFoco(p.status=="dismissed" && p.retire=="77","Explicit sales closure via the public Foco album");
ctx.target.paths={"77"="20260120-corrida-serra"};docs.cache[hash(expiredUrl,"SHA-256")]="";
checkFoco(checkDecision(ctx,[a],docs).status=="conflict","A legacy path alone cannot identify the closed album");
ctx.target.links={};ctx.target.badge="";ctx.target.pastLegacy=true;o.sharedRegistration=false;o.urls=["https://www.ticketsports.com.br/e/outra-prova-101"];
ctx.target.name="21 Corrida da Serra";o.name="52 Corrida da Serra";a.competitionName=o.name;
checkFoco(checkDecision(ctx,[a],pagesFor(ctx)).status=="conflict","Mixed registration remains visible after legacy cancellation");
ctx.target.pastLegacy=false;
ctx.target.links["77"]="legacy_badge";ctx.target.badge="77";
docs=pagesFor(ctx);docs.cache[hash(expiredUrl,"SHA-256")]="cancelada:77";
checkFoco(checkDecision(ctx,[a],docs).status=="conflict","Confirmed owner cannot resolve mismatched edition on a cancelled link");
ctx.target.links={};ctx.target.badge="";
o.badge="101";ctx.target.name="2 Night Run";o.name="2 Night Run Paraíso da Serra";a.competitionName=ctx.target.name;
checkFoco(checkDecision(ctx,[a],pagesFor(ctx)).status=="conflict","Two matching official sites but a generic gallery");
docs=pagesFor(ctx);docs.cache[hash(ctx.target.urls[1],"SHA-256")]="";
checkFoco(checkDecision(ctx,[a],docs).mode=="auto_official_owner","Official timing confirms expanded title and keeps the current owner");
ctx.target.name="Corrida da Serra";o.name="Corrida da Serra Kids";a.competitionName=ctx.target.name;
docs=pagesFor(ctx);docs.cache[hash(ctx.target.urls[1],"SHA-256")]=eventDoc("Corrida da Serra 2025");
checkFoco(!checkDecision(ctx,[a],docs).source,"Conflicting year in an official title");
targetExample=race(32,"3ª Volta da Ponte 2026");
rowA={"nome"="3ª Volta da Ponte","cidade"="Recife - PE","data"="20/01/2026"};
rowB={"nome"="3ª Volta da Ponte","cidade"="Olinda - PE","data"="20/01/2026"};
rowC={"nome"="3ª Volta da Ponte","cidade"="Recife - PE","data"="20/01/2025"};
feed={"listResults"=[rowB,rowC]};
checkFoco(structIsEmpty(focoOfficialCalendar(serializeJSON(feed),"www.trichip.com.br",targetExample)),"No cross-row match");
arrayAppend(feed.listResults,rowA);
checkFoco(focoOfficialCalendar(serializeJSON(feed),"www.trichip.com.br",targetExample).day=="2026-01-20","One matching calendar result");
arrayAppend(feed.listResults,rowA);
checkFoco(structIsEmpty(focoOfficialCalendar(serializeJSON(feed),"www.trichip.com.br",targetExample)),"Duplicate entries do not decide");
feed={"listEventos"=[{"eve_nome"="3 Volta da Ponte 2026","eve_cidade"="Recife","eve_estado"=" - PE","eve_data_evento"="20/01/2026"}]};
checkFoco(focoOfficialCalendar(serializeJSON(feed),"www.lmdeventosesportivos.com.br",targetExample).day=="2026-01-20","Organizer calendar");
sympla="<title>3 Volta da Ponte em Recife - Sympla</title><p>3 Volta da Ponte De 20 de janeiro de 2026, às 07h30 até 20 de janeiro de 2026, às 09h00. Evento presencial em Praia Central, Recife - PE</p>";
dataPage=focoOfficialPage(sympla,"www.sympla.com.br",targetExample);
checkFoco(dataPage.clock=="07:30" && dataPage.venue=="praia central","Use only labelled start on Sympla");
checkFoco(structIsEmpty(focoOfficialPage(sympla,"www.races.com.br",targetExample)),"Never treat arbitrary HTML as Sympla");
ctx=fixtureContext();ctx.owners={};ctx.target.urls=["https://www.ticketsports.com.br/e/corrida-da-serra-101"];
a.competitionName=ctx.target.name;
docs={cache={},remaining=0,used=0,spent=0,started=getTickCount()};
docs.cache[hash(ctx.target.urls[1],"SHA-256")]=eventDoc(ctx.target.name,"2027-01-20");
checkFoco(checkDecision(ctx,[a],docs).status=="review","Conflicting next edition blocks an otherwise automatic free link");
checkFoco(!docs.used,"Offline inputs and exhausted budgets make no network requests");
ctx.target.urls=["https://www.ticketsports.com.br/e/corrida-da-serra-101","https://www.ticketsports.com.br/e/corrida-da-serra-202"];
docs.cache[hash(ctx.target.urls[1],"SHA-256")]=eventDoc(ctx.target.name);
docs.cache[hash(ctx.target.urls[2],"SHA-256")]=eventDoc(ctx.target.name,"2026-01-20T09:00");
checkFoco(focoOfficialRace(ctx.target,docs).contradiction,"Two conflicting clocks do not decide");
feed.listEventos[1].status="cancelado";
checkFoco(focoOfficialCalendar(serializeJSON(feed),"www.trichip.com.br",targetExample).contradiction,"Cancelled calendar row vetoes a link");
writeOutput("OFFICIAL_RULES_PASSED " & assertions);
</cfscript>''')
