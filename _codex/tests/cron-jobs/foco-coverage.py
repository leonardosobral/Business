"""Emit CFML for the public gallery timestamp checks using only synthetic cache entries."""
from pathlib import Path
import subprocess

prior = subprocess.check_output(
    ["python3", str(Path(__file__).with_name("foco-official.py"))], text=True
)
helpers = prior.split("assertions=0;", 1)[0]
print(helpers)
print(r'''
function coverageFixture(required string scenario, numeric adult=1200, numeric kids=960){
    var data={id="789",date="2026-10-17",imageCount=200,photographerCount=2};
    var pool={cache={},remaining=0,photoRemaining=0,photoSpent=0,spent=0,used=0,started=getTickCount()};
    var base="https://www.focoradical.com.br/next-api/search-results/list-by-gallery?competition_id=789&gallery=all&";
    var overview={total_count=200,has_more=true,items=[]};
    var number=0;
    for(var initials in ["ABCD","EFGH"]){
        var item={photographer={initials=initials},totalInPhotographer=100,hasMoreInPhotographer=false,moments=[]};
        for(var n=1;n LTE 100;n++){
            number++;
            var stamp=data.date & " 20:" & numberFormat(10+int((n-1)/3),"00") & ":00";
            var photo={id=number,isVideo=false,takenAt=stamp};
            if(scenario EQ "kids")photo.takenAt=data.date & " 16:12:00";
            // Isolate all other bad records after the 50-photo preview.
            if(number EQ 200){
                if(scenario EQ "duplicate")photo.id=1;
                if(scenario EQ "day")photo.takenAt="2026-10-18 20:12:00";
                if(scenario EQ "mixed")photo.takenAt=data.date & " 16:15:00";
                if(scenario EQ "missingTime")structDelete(photo,"takenAt");
                if(scenario EQ "video")photo.isVideo=true;
            }
            arrayAppend(item.moments,{momentId=number,type="photo",photos=[photo]});
        }
        var preview=duplicate(item);
        preview.hasMoreInPhotographer=true;
        preview.moments=arraySlice(item.moments,1,50);
        arrayAppend(overview.items,preview);
        if(initials EQ "EFGH"){
            if(scenario EQ "missingPage")continue;
            if(scenario EQ "gap")arrayDeleteAt(item.moments,83);
            if(scenario EQ "incomplete")item.hasMoreInPhotographer=true;
            if(scenario EQ "changedTotal")item.totalInPhotographer=101;
        }
        var page={total_count=100,has_more=false,items=[item]};
        var url=base & "photographer_initials=" & initials & "&limit=500&offset=0";
        pool.cache[hash(url,"SHA-256")]=serializeJSON(page);
    }
    if(scenario EQ "total")overview.total_count=201;
    if(scenario EQ "photographers")data.photographerCount=3;
    pool.cache[hash(base & "max_per_photographer=50","SHA-256")]=serializeJSON(overview);
    var verdict=focoCoverageTimes(data,pool,adult,kids);
    checkFoco(pool.used EQ 0,"Offline coverage test made a network request");
    return verdict;
}
assertions=0;
checkFoco(coverageFixture("complete"),"Two complete sets of photos at the adult start");
for(scenario in ["total","photographers","changedTotal","missingPage","gap","incomplete",
    "duplicate","day","missingTime","kids","mixed","video"]){
    checkFoco(!coverageFixture(scenario),"Unsafe gallery accepted: " & scenario);
}
checkFoco(!coverageFixture("complete",1200,1185),"Starts too close to distinguish");
function coveragePageFixture(required struct c,required struct pool,required numeric photos){
    var row={id=c.competitionId,name=c.competitionName,date=c.competitionDate,place=c.place,state={abbreviation=c.uf},
        path=c.data.competition_path,launch_date=c.data.launch_date,imageCount=photos,videoCount=0,organizerImage="logos/test.png"};
    var cards=photos ? [{url="/evento/" & row.path & "/resultado-de-busca?pesquisa_por=todas"}] : [];
    var title=c.competitionName & " " & c.place & " - " & c.uf & " " & dateFormat(row.date,"dd/mm/yyyy") & " - Foco Radical";
    pool.cache[hash("https://www.focoradical.com.br/evento/" & row.path,"SHA-256")]='<title>' & title & '</title><script id="dto" type="application/json">' &
        serializeJSON({pageData={competition=row,galleries=cards}}) & '</script>';
}
function coveragePlan(required struct ctx,required struct c,required struct pool,required struct a,required struct b){
    var study={target=a,owner=b,gallery=c.competitionId,retire="",sameResults=false,stamp=hash(serializeJSON(ctx),"SHA-256")};
    study.extra=focoCoverage(c,ctx,ctx.owners[c.competitionId],study,pool);
    return focoOfficialPlan([c],ctx,80,true,study);
}
ctx=fixtureContext();t=ctx.target;o=ctx.owners["101"]; o.badge="101";t.badge="101";o.matched="101";
t.badgepath="20241229-festa";t.name="Corrida da Festa";o.name="Corrida Kids do Parque";
for(k in [t,o]){k.firstday="2024-12-29";k.lastday=k.firstday;k.sharedRegistration=false;k.urls=[];}
c={competitionId="101",competitionName=t.name & " E " & o.name,competitionDate=t.firstday,place=t.city,uf=t.uf,
   score=85,exactDate=true,exactPlace=true,exactUf=true,data={id="101",competition_path=t.badgepath,photos=1,launch_date=t.firstday & " 14:00:00"}};
pool={cache={},remaining=0,photoRemaining=0,used=0,spent=0,started=getTickCount()};
a={name=t.name,day=t.firstday,pageKey="one",clock="08:00",venue="parque avenida central n 100 recife pe",host="www.ticketsports.com.br"};
b={name=o.name,day=t.firstday,pageKey="two",clock="11:00",venue="parque avenida central 100 recife pe",host=a.host};
coveragePageFixture(c,pool,100);
checkFoco(coveragePlan(ctx,c,pool,a,b).status=="dismissed","Both names confirmed and existing gallery on both records");
t.badgepath="other";
checkFoco(coveragePlan(ctx,c,pool,a,b).status=="conflict","Different public access");
t.badgepath=c.data.competition_path;
b.venue="outro parque";
checkFoco(coveragePlan(ctx,c,pool,a,b).status=="conflict","Different locations");
b.venue=a.venue;o.manual=true;
checkFoco(coveragePlan(ctx,c,pool,a,b).status=="conflict","Do not override human review");
o.manual=false;
t.badge="";t.badgepath="";
for(k in [t,o]){k.firstday=dateFormat(dateAdd("d",10,now()),"yyyy-mm-dd");k.lastday=k.firstday;}
a.day=t.firstday;b.day=a.day;b.venue="outro parque";b.clock=a.clock;
c.competitionDate=t.firstday;c.data.launch_date=t.firstday & " 14:00:00";c.competitionName="Festa";
coveragePageFixture(c,pool,0);
checkFoco(coveragePlan(ctx,c,pool,a,b).mode=="official_wait_photos","Future event awaiting publication");
coveragePageFixture(c,pool,110);
checkFoco(coveragePlan(ctx,c,pool,a,b).mode=="competition_conflict","Unexpected early photos");
for(k in [t,o]){k.firstday="2024-01-14";k.lastday=k.firstday;k.city="Vitória de Santo Antão";k.badge="101";}
t.name="1ª Corrida do CGB 2024 - Vitória de Santo Antão";o.name="1ª Corrida do 1º Grupamento de Bombeiros";o.links["101"]="legacy_badge";
c.competitionName=t.name;c.competitionDate=t.firstday;c.data.launch_date=t.firstday & " 16:00:00";c.place=t.city;
coveragePageFixture(c,pool,80);
logoKey=hash("https://cdn.focoradical.com.br/newfoco/logos/test.png","SHA-256");
pool.cache[logoKey]="changed";
checkFoco(coveragePlan(ctx,c,pool,{},{}).status=="conflict","Never infer organizer from the abbreviation");
pool.cache[logoKey]="bdc21c94d4771c75271e0ecb66ee8354fb29aad7b56603a4883d3a198557bdff";
checkFoco(coveragePlan(ctx,c,pool,{},{}).status=="dismissed","Reviewed logo and matching edition");
o.name="2ª Corrida do 1º Grupamento de Bombeiros";
checkFoco(coveragePlan(ctx,c,pool,{},{}).status=="conflict","Wrong edition");
writeOutput("FOCO_COVERAGE_PASSED " & assertions);
</cfscript>''')
