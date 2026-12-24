"""Offline fixtures for additional research, using artificial event and gallery IDs."""
from pathlib import Path
import subprocess
import json
import base64

prior = subprocess.check_output(['python3', str(Path(__file__).with_name('foco-official.py'))], text=True)
helpers=prior.split("assertions=0;")[0]
print(helpers[:helpers.index("function focoResearchDistinctResults(")])
print("function focoResearchDistinctResults(a,b){return variables.distinctResults;}")
print(helpers[helpers.index("function focoResearchShortName("):])

def event(name, day, address, venue="", hour="07:00"):
    data={"@type":"SportsEvent","name":name,"startDate":day+"T"+hour,
          "location":{"address":address,"name":venue}}
    return '<script type="application/ld+json">'+json.dumps(data,ensure_ascii=False)+'</script>'

def address(city,uf):
    return {"addressLocality":city,"addressRegion":uf}

def sample(day,city,uf,title,other,gallery,expect,*,target="",owner="",proof=None,shared=False,reviewed=False,runners=180,original=0):
    html=dict(proof or {})
    html["https://www.focoradical.com.br/evento/album-exemplo"]="<title>"+gallery+" "+city+" - "+uf+" "+"/".join(reversed(day.split('-')))+" - Foco Radical</title>"
    return dict(day=day,city=city,uf=uf,title=title,other=other,gallery=gallery,expect=expect,target=target,
                owner=owner,html=html,shared=shared,reviewed=reviewed,runners=runners,original=original)

portal='https://www.portaldascorridas.com.br/event-details/corrida-da-saude-de-carvalhos'
kids='https://www.ticketsports.com.br/e/corrida-do-dragao-kids-1234'
ticket='https://www.ticketsports.com.br/e/night-run-1234'
chip='https://chiprun.com.br/evento/night-run-paraiso/'
clock='https://resultados.racetag.com.br/empresa/'
supercrono='https://www.supercrono.com.br/resultados/result/'
tf='https://www.tfsports.com.br/'
porto='https://blog.portoseguro.com.br/porto-trackfield-experience-2025-confira-o-calendario-completo'
article='https://atleticogoianiense.com.br/noticias/corrida-do-dragao-2026.html'
photos='https://fotop.com.br/fotos/webservices/eventos/nome-eventos?h=1&n=riomar%20fortaleza%20ii'
table="<table>"+''.join('<tr><td>15 de fevereiro</td><td>Running Fortaleza'+cat+' | Stark</td><td>Fortaleza, CE</td></tr>' for cat in ('',' Kids'))+"</table>"
nextdata={"props":{"pageProps":{"seo":{"title":"Porto Track&Field Experience 2025"},"props":[{"content":{"rendered":table}}]}}}
tests=[
 sample("2023-04-23","Timbó","SC","Cross Country Timbó 2023","Circuito Catarinense Fca Cross Coutry","Cross Country 2023 - Timbó","dismissed",shared=True,proof={
 "https://www.catarinarun.com.br/evento/cross-country-timbo-2023":event("Cross Country Timbó 2023","2023-04-23",address("Timbó","Santa Catarina"))}),
 sample("2023-10-22","Carvalhos","MG","Corrida Saúde Sem Limite","Corrida da Saúde de Carvalhos","Corrida Saúde sem Limite","dismissed",owner=portal,shared=True,runners=0,proof={
 portal:event("Corrida da Saúde de Carvalhos","2023-10-22","Rua do Centro - Carvalhos, MG, Brasil","Carvalhos")}),
 sample("2023-12-17","Petrolina","PE","3 Edição Desafio Corredores do Vale Pnz 2023 - Petrolina","3º Desafio Corredores do Vale Pnz 2022","3 Edição Desafio Corredores do Vale PNZ 2023 - Petrolina","dismissed",shared=True,runners=0,owner="http://www.cronoschip.com.br/index.php?page=inscricao_novo&prova=123"),
 sample("2025-02-15","Fortaleza","CE","Track&Field Experience 2025 - Running Fortaleza | Stark","Track&Field Experience 2025 - Running Fortaleza Kids | Stark","TF EXPERIENCE - RUNNING FORTALEZA - STARK","linked",shared=True,target=tf+"tf-experience/running-fortaleza-stark/",owner=tf+"tf-experience/running-fortaleza-kids-stark/",proof={porto:'<script id="__NEXT_DATA__" type="application/json">'+json.dumps(nextdata)+'</script>'}),
 sample("2026-09-20","Junqueirópolis","SP","3ª Etapa Junqueirópolis - Circuito de Corridas Farmais","3ª Etapa Presidente Venceslau - Circuito de Corridas Farmais","Circuito de Corridas Farmais - 3ª Etapa","linked",reviewed=True,target=clock+"#/etapa-farmais",proof={
 clock+"data/events.json":json.dumps([dict(name="3ª Etapa Junqueirópolis - Circuito de Corridas Farmais",link="etapa-farmais",startDate="2026-09-20",place="Farmais | Junqueirópolis"),dict(name="Circuito de Corridas Farmais - 2 Etapa",link="outra",startDate="2026-06-21",place="Presidente Venceslau/SP")])}),
 sample("2026-03-29","Goiânia","GO","Corrida do Dragão 2026","Corrida do Dragão Kids","Corrida do Dragão - 4° Edição 2026","linked",owner=kids,proof={
 kids:event("Corrida do Dragão Kids","2026-03-29",address("Goiânia","GO"),"Estádio Antônio Accioly","09:00"),
 article:'<title>Corrida do Dragão 2026</title><div id="texto"><p>Dia 29 de março (domingo), com largada às 06h30, no Estádio Antônio Accioly, a Corrida do Dragão chega para sua quarta edição. Percursos de caminhada 3km, corrida 5 e 10 Km, além de corridinha infantil.</p><p>A largada da primeira bateria será às 9h00.</p></div>'}),
 sample("2026-11-21","Campo Alegre","SC","2ª Night Run","2ª Night Run Paraíso da Serra","2ª Night Run","dismissed",target=ticket+" "+supercrono+"#/outra-prova",owner=chip,original=126,proof={
 ticket:event("2ª Night Run","2026-11-21",address("Campo Alegre","SC")),
 chip:"<title>2ª Night Run Paraíso da Serra – ChipRun</title>2ª Night Run Paraíso da Serra Campo Alegre 21/11/2026",
 supercrono+"data/events.json":json.dumps([dict(name="1 Neumarkt Night Run 2026",link="outra-prova",startDate="2026-11-21",place="Neumarkt Shopping")])}),
 sample("2024-10-20","Fortaleza","CE","Track&Field Experience 2024 - RioMar Fortaleza II","Track&Field Run Series 2024 - Iguatemi Fortaleza","Corrida Track&Field RioMar II","linked",owner=tf+"run-series/iguatemi-fortaleza-1/",proof={
 photos:json.dumps([dict(slug="santander-track-&-field-run-series-riomar-fortaleza-ii--fortaleza-ce",data="20/10/2024",local="Fortaleza - CE",parceiro="Fotop Eventos")])}),
]
print('rows8=deserializeJSON(toString(binaryDecode("'+base64.b64encode(json.dumps(tests,ensure_ascii=False).encode()).decode()+'","base64"),"utf-8"));')
print(r'''
function reviewEight(required struct x,required struct ctx,required struct candidate,required struct pages,boolean automatic=true){
 var pool={cache={},remaining=0,spent=0,used=0,started=getTickCount()};
 for(var key in pages)pool.cache[hash(key,"SHA-256")]=pages[key];
 var baseline=focoPlan([candidate],ctx,80,automatic);
 var study=focoOfficialCollect([candidate],ctx,baseline,automatic,pool);
 return focoResearchRetry(focoOfficialPlan([candidate],ctx,80,automatic,study),ctx,study);
}
assertions=0;
distinctResults=true;
for(x in rows8){
 ctx=fixtureContext();t=ctx.target;o=ctx.owners["101"];
 for(k in [t,o]){k.firstday=x.day;k.lastday=x.day;k.city=x.city;k.uf=x.uf;k.sharedRegistration=false;}
 t.urls=listToArray(x.target," ");o.urls=listToArray(x.owner," ");o.matched="101";o.badge="101";
 t.proof=x.target;o.proof=x.owner;t.name=x.title;o.name=x.other;t.runners=x.runners;o.runners=x.original;
 if(x.shared)t.badge="101";
 if(x.reviewed){o.city="Presidente Venceslau";o.manual=true;o.mode="manual_review";o.links["101"]="legacy_badge";}
 c={competitionId="101",competitionName=x.gallery,competitionDate=x.day,place=x.city,uf=x.uf,
    score=88,exactDate=true,exactPlace=true,exactUf=true,data={id="101",competition_path="album-exemplo",photos=1,launch_date=x.day & " 14:00:00"}};
 p=reviewEight(x,ctx,c,x.html);
 checkFoco(p.status==x.expect && (p.status=="linked"?p.source==o.id:!p.source),"Expected " & x.expect & " for " & x.title);
 checkFoco(reviewEight(x,ctx,c,{}).status=="conflict","No proof " & x.title);
 t.state="processing";
 checkFoco(reviewEight(x,ctx,c,{}).mode=="official_retry","Missing pages must retry once " & x.title);
 t.mode="official_retry";
 checkFoco(reviewEight(x,ctx,c,{}).status=="conflict","No indefinite retry");
 t.mode="";t.state="linked";
 if(x.original){
  distinctResults=false;
  checkFoco(reviewEight(x,ctx,c,x.html).status=="conflict","Results overlap");
  distinctResults=true;
 }
 if(x.reviewed)checkFoco(p.officialStage && !structKeyExists(p,"officialManual"),"Stage authorizes only imported links");
 wrong=duplicate(x.html);
 for(key in x.html){
  if(find("focoradical.com.br/",key))wrong[key]=replace(x.html[key],dateFormat(x.day,"dd/mm/yyyy"),"01/01/2000");
  if(key contains "portoseguro.com.br")wrong[key]=replace(x.html[key],"15 de fevereiro","14 de fevereiro");
  if(key contains "atleticogoianiense")wrong[key]=replace(x.html[key],"quarta","terceira");
 }
 checkFoco(reviewEight(x,ctx,c,wrong).status=="conflict","Wrong date or edition");
 if(x.reviewed){
  wrong=duplicate(x.html);
  for(key in x.html)if(find("events.json",key))wrong[key]=replace(x.html[key],"2 Etapa","3 Etapa");
  checkFoco(reviewEight(x,ctx,c,wrong).status=="conflict","Competing stage in timing calendar");
 }
 if(x.original){
  wrong=duplicate(x.html);
  structDelete(wrong,t.urls[1]);
  checkFoco(reviewEight(x,ctx,c,wrong).status=="conflict","Missing registration cannot bypass timing check");
  wrong=duplicate(x.html);
  for(key in x.html)if(find("events.json",key))wrong[key]=replace(x.html[key],"1 Neumarkt","2 Neumarkt");
  checkFoco(reviewEight(x,ctx,c,wrong).status=="conflict","Same edition is ambiguous");
 }
 if(find("RioMar",x.title)){
  wrong=duplicate(x.html);
  for(key in x.html)if(find("fotop.com.br",key))wrong[key]=replace(x.html[key],"ii--","iii--");
  checkFoco(reviewEight(x,ctx,c,wrong).status=="conflict","Different roman edition");
 }
 checkFoco(!reviewEight(x,ctx,c,x.html,false).source,"autoLink false");
 o.note=true;
 checkFoco(reviewEight(x,ctx,c,x.html).status=="conflict","Preserve human note");
 o.note=false;
 ctx.unsafe["101"]=true;
 checkFoco(reviewEight(x,ctx,c,x.html).status=="conflict","Other badge");
 ctx.unsafe={};
 bad=duplicate(c);bad.competitionName=x.gallery & " e Kids";
 checkFoco(reviewEight(x,ctx,bad,x.html).status=="conflict","Shared title");
 bad=duplicate(c);bad.score=79;
 checkFoco(!reviewEight(x,ctx,bad,x.html).source,"Never transfer below threshold");
 if(x.expect=="linked"){
  ctx.rivals=[{id=1018,name=x.gallery,shortname="",runners=0}];
  checkFoco(!reviewEight(x,ctx,c,x.html).source,"Third claimant");
  ctx.rivals=[];
  o.links["101"]="manual_review";
  checkFoco(!reviewEight(x,ctx,c,x.html).source,"Direct manual choice");
 }
}
writeOutput("FOCO_RESEARCH_PASSED " & assertions);
</cfscript>''')
