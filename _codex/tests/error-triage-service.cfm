<cfscript>
function testDb(required string sql,struct params={}) {return queryExecute(sql,params,{datasource="runner_dba"});}
testSchema="triage_test_" & lCase(replace(createUUID(),"-","","all"));
testDb("CREATE SCHEMA " & testSchema);
try {
 migration=replace(fileRead(getDirectoryFromPath(getCurrentTemplatePath()) & "../sql/2026-09-26_error_triage.sql"),"public.",testSchema & ".","all");
 testDb(migration);testDb(migration);
 testDb("CREATE TABLE " & testSchema & ".tb_log(id_log integer PRIMARY KEY,log_item text,log_item_id text,site text,log_timestamp timestamp NOT NULL DEFAULT now())");
 svc=new portal.erros.includes.ErrorTriage().init("runner_dba",testSchema);
 triageAssert(svc.ready(),"Migration is repeatable and schema ready");
 for(i=1;i<=202;i++)testDb("INSERT INTO " & testSchema & ".tb_log(id_log,log_item,log_item_id,site) VALUES(:id,'erro',:payload,'RR')",{id={value=i,cfsqltype="cf_sql_integer"},payload=fixture(i).log_item_id});
 // More recent 404s must not displace application errors from a bounded batch.
 for(i=10001;i<=10201;i++)testDb("INSERT INTO " & testSchema & ".tb_log(id_log,log_item,log_item_id,site,log_timestamp) VALUES(:id,'404','/probe','RR',now()+interval '1 second')",{id={value=i,cfsqltype="cf_sql_integer"}});
 testDb("INSERT INTO " & testSchema & ".tb_log(id_log,log_item,log_item_id,site) VALUES(11000,'busca','consulta','OR')");
 first=svc.collect(1);triageAssert(first.processed==200 && first.remaining,"Collection bounded at 200");
 triageAssert(testDb("SELECT count(*) AS n FROM " & testSchema & ".tb_error_occurrence WHERE id_log=202").n[1]==1 && testDb("SELECT count(*) AS n FROM " & testSchema & ".tb_error_occurrence WHERE id_log=1").n[1]==0,"Collector processes newest occurrences first");
 triageAssert(svc.list({}).pendingLogs==2,"Pending count includes only uncollected application errors");
 triageAssert(testDb("SELECT count(*) AS n FROM " & testSchema & ".tb_error_occurrence WHERE id_log>=10001").n[1]==0 && testDb("SELECT count(*) AS n FROM " & testSchema & ".tb_log WHERE id_log>=10001").n[1]==202,"Collector leaves 404 and other original logs untouched and unlinked");
 second=svc.collect(1);triageAssert(second.processed==2,"Next batch resumes");
 emptyBatch=svc.collect(1);
 triageAssert(emptyBatch.processed==0 && !emptyBatch.remaining && svc.list({}).pendingLogs==0,"Reprocessing idempotent with only excluded logs remaining");
 data=svc.list({});triageAssert(data.total==1 && data.items.occurrences[1]==202,"Repeats share one persistent problem");
 id=data.items.id[1];d=svc.detail(id);version=d.problem.version[1];
 fields={status="published",category="database",title="Correção SQL",analysis="Análise interna <script>alert(1)</script>",proposal="Corrigir consulta",evidence="Publicação validada",published_at=dateTimeFormat(dateAdd('h',-1,now()),"yyyy-mm-dd HH:nn:ss"),owner_id="1",reason="Publicação de teste"};
 svc.save(id,version,fields,1);
 triageAssert(svc.detail(id).problem.status[1]=="published","Publication stored with evidence");
 stale=false;try{svc.save(id,version,fields,1);}catch(Triage.Conflict e){stale=true;}
 triageAssert(stale,"Stale edit rejected");
 testDb("INSERT INTO " & testSchema & ".tb_log(id_log,log_item,log_item_id,site,log_timestamp) VALUES(0,'erro',:payload,'RR',now()-interval '2 hours')",{payload=fixture(0).log_item_id});
 triageAssert(svc.collect(1).processed==1 && svc.detail(id).problem.status[1]=="published","Late low ID found without reopening older occurrence");
 testDb("INSERT INTO " & testSchema & ".tb_log(id_log,log_item,log_item_id,site) VALUES(203,'erro',:payload,'RR')",{payload=fixture(203).log_item_id});
 triageAssert(svc.collect(1).reopened==1,"Post-publication recurrence reopens");
 triageAssert(svc.detail(id).problem.category[1]=="database","Collection preserves human category");
 triageAssert(svc.collect(1).reopened==0,"Recurrence history not duplicated");
 d=svc.detail(id);fields.status="verified";fields.evidence="";
 invalid=false;try{svc.save(id,d.problem.version[1],fields,1);}catch(Triage.Validation e){invalid=true;}
 triageAssert(invalid && svc.detail(id).problem.status[1]=="reopened","Verification needs evidence and failed edit is atomic");
 split=svc.splitOccurrence(203,d.problem.version[1],"Separar para investigar",1,id);
 triageAssert(svc.detail(split).problem.occurrences[1]==1 && svc.detail(id).problem.occurrences[1]==203,"Manual split recounts both problems");
 staleSource=false;
 try{svc.moveOccurrence(203,id,svc.detail(split).problem.version[1],svc.detail(id).problem.version[1],"Stale source",1,id);}catch(Triage.Conflict e){staleSource=true;}
 triageAssert(staleSource && svc.detail(split).problem.occurrences[1]==1,"Equal versions cannot authorize a move from a different source");
 svc.moveOccurrence(203,id,svc.detail(split).problem.version[1],svc.detail(id).problem.version[1],"Mesmo defeito",1,split);
 triageAssert(svc.detail(id).problem.occurrences[1]==204 && svc.detail(split).problem.occurrences[1]==0,"Manual move preserves empty audit record");
 packet=svc.exportProblems([id,id]);triageAssert(arrayLen(packet.problems)==1 && find("token=secret",packet.problems[1].samples[1].original_log),"Admin export includes original evidence without duplicating problems");
 triageAssert(packet.problems[1].analysis==fields.analysis && packet.problems[1].title==fields.title && packet.problems[1].proposal==fields.proposal,"Admin export preserves title and investigation notes");
 for(extra in [204,205])testDb("INSERT INTO " & testSchema & ".tb_log(id_log,log_item,log_item_id,site) VALUES(:id,'erro',:payload,'RR')",{id={value=extra,cfsqltype="cf_sql_integer"},payload=fixture(extra).log_item_id});
 workerNames="triageA" & replace(createUUID(),"-","","all") & ",triageB" & replace(createUUID(),"-","","all");
 for(workerName in listToArray(workerNames)) {
   thread name=workerName action="run" schema=testSchema {
     worker=new portal.erros.includes.ErrorTriage().init("runner_dba",attributes.schema);
     thread.collected=worker.collect(1);
   }
 }
 thread action="join" name=workerNames timeout=30000;
 for(workerName in listToArray(workerNames))triageAssert(cfthread[workerName].status=="COMPLETED","Concurrent collector completes: " & workerName);
 triageAssert(svc.detail(id).problem.occurrences[1]==206,"Concurrent collectors link each occurrence exactly once");
 // Render the actual workspace with synthetic profile data in the same transaction.
 testDb("CREATE TABLE " & testSchema & ".tb_usuarios(id integer,name text,is_admin boolean)");
 testDb("INSERT INTO " & testSchema & ".tb_usuarios VALUES(1,'Administrador de teste',true)");
 transaction {
 testDb("SET LOCAL search_path TO " & testSchema & ",public");
 VARIABLES.requireAdminAllowed=true;
 SESSION={};URL={problem_id=id};FORM={};
 include "../../portal/erros/includes/init.cfm";
 etService=svc;etReady=true;etProblemId=id;
 savecontent variable="rendered" {include "../../portal/erros/includes/workspace.cfm";}
 triageAssert(find("Salvar acompanhamento",rendered)>0 && find("Ocorrências vinculadas",rendered)>0,"Real workspace renders detail, forms and history");
 triageAssert(!find('value="secret"',rendered),"Synthetic secret absent from workspace");
 // Use the actual HTML option values, not hand-written enum values.
 statusOption=reFindNoCase('<option value="([^"]+)"[^>]*>Publicado</option>',rendered,1,true);
 categoryOption=reFindNoCase('<option value="([^"]+)"[^>]*>Banco / SQL</option>',rendered,1,true);
 browserFields=duplicate(fields);browserFields.status=mid(rendered,statusOption.pos[2],statusOption.len[2]);browserFields.category=mid(rendered,categoryOption.pos[2],categoryOption.len[2]);browserFields.evidence="Synthetic publication validated";
 svc.save(id,svc.detail(id).problem.version[1],browserFields,1);
 triageAssert(svc.detail(id).problem.status[1]=="published","Actual browser option values accepted and stored canonically");
 browserFields.status="VERIFIED";browserFields.category="DATABASE";
 svc.save(id,svc.detail(id).problem.version[1],browserFields,1);
 triageAssert(svc.detail(id).problem.status[1]=="verified","Previously open uppercase forms remain compatible");
 triageAssert(find('type="datetime-local"',rendered) && find(encodeForHTML(replace(svc.detail(id).problem.published_text[1]," ","T")),rendered),"Treatment preserves stored publication time in native date field");
 etProblemId=split;
 savecontent variable="newTimeRendered" {include "../../portal/erros/includes/workspace.cfm";}
 triageAssert(find('value="' & encodeForHTML(replace(etQueue.collector.database_now[1]," ","T")) & '"',newTimeRendered),"Unpublished problem suggests database time, not browser timezone");
 structDelete(VARIABLES,"FORM");
 FORM.triage_action="save";FORM.published_at="2026-09-20T10:12:13";
 savecontent variable="retryTimeRendered" {include "../../portal/erros/includes/workspace.cfm";}
 triageAssert(find('value="' & encodeForHTML('2026-09-20T10:12:13') & '"',retryTimeRendered),"Retry preserves user-edited publication timestamp");
 structDelete(FORM,"triage_action");structDelete(FORM,"published_at");etProblemId=id;


 triageAssert(!find("<script>alert(1)</script>",rendered) && find("&lt;script&gt;",rendered),"Human notes render as escaped text");
 if(structKeyExists(REQUEST,"triageSavePreview") && REQUEST.triageSavePreview)fileWrite(getDirectoryFromPath(getCurrentTemplatePath()) & "../../rendered.html",rendered);
 }
testDb("INSERT INTO " & testSchema & ".tb_log(id_log,log_item,log_item_id,site) VALUES(300,'404',:payload,'RR')",{payload="/" & repeatString("x/",100)});
 triageAssert(svc.list({}).pendingLogs==0 && svc.collect(1).processed==0,"New 404 logs neither count as pending nor enter triage");
 // Model an existing 404 problem imported before the collector stopped accepting them.
 normalized404=new portal.erros.includes.ErrorNormalizer().normalize({id_log=300,site="RR",log_item="404",log_item_id="/" & repeatString("x/",100)});
 target404=testDb("INSERT INTO " & testSchema & ".tb_error_problem(signature,site,title,suggested_category,category,occurrences,first_seen,last_seen) VALUES(:sig,'RR',:title,'not_found','not_found',1,now(),now()) RETURNING id",{sig=normalized404.signature,title=normalized404.title}).id[1];
 testDb("INSERT INTO " & testSchema & ".tb_error_occurrence(id_log,problem_id,occurred_at,path,confidence) VALUES(300,:id,now(),:path,'path')",{id={value=target404,cfsqltype="cf_sql_bigint"},path=normalized404.path});
 testDb("INSERT INTO " & testSchema & ".tb_error_history(problem_id,action,actor_id,note) VALUES(:id,'created',1,'Historical 404 collection')",{id={value=target404,cfsqltype="cf_sql_bigint"}});
 triageAssert(svc.collect(1).processed==0 && svc.detail(target404).problem.occurrences[1]==1 && svc.detail(target404).history.recordCount==1,"Collection preserves historical 404 links and audit history");
 defaultQueue=svc.list({});with404=svc.list({category="all"});only404=svc.list({category="not_found"});
 triageAssert(with404.total==defaultQueue.total+only404.total && only404.total==1,"Default queue excludes ordinary 404s; explicit category keeps them accessible");
 triageAssert(defaultQueue.stats.total[1]==defaultQueue.total,"Default pending cards exclude 404s too");

 testDb("UPDATE " & testSchema & ".tb_error_occurrence SET path='/{omitido}' WHERE id_log=300");
 recovered=svc.detail(target404);export404=svc.exportProblems([target404]);
 triageAssert(recovered.occurrences.path[1]=="/" & repeatString("x/",100),"Previously omitted path restored from original log on read");
 triageAssert(export404.problems[1].samples[1].path==recovered.occurrences.path[1] && export404.problems[1].title=="Página não encontrada","Existing 404 export preserves title and original path");
 testDb("UPDATE " & testSchema & ".tb_log SET log_item_id=:payload WHERE id_log=300",{payload="/" & repeatString("long/",100) & "?q=<script>alert(1)</script>"});
 fullEvidence=svc.detail(target404);
 queueEvidence=svc.list({category="not_found"});
 triageAssert(queueEvidence.items.resource_path[1]==fullEvidence.occurrences.path[1],"Queue recovers original 404 path instead of old masked summary");
 etProblemId=0;etFilters={scope="recent",status="",category="not_found",site="",page=1};
 savecontent variable="queueRendered" {include "../../portal/erros/includes/workspace.cfm";}
 triageAssert(find("Recurso:",queueRendered) && find(encodeForHTML(right(fullEvidence.occurrences.path[1],180)),queueRendered) && !find("<script>alert(1)</script>",queueRendered),"Queue shows the end of long resource paths and escapes hostile log text");
 triageAssert(len(fullEvidence.occurrences.path[1])>320 && find("<script>",fullEvidence.occurrences.original_log[1]),"Admin detail recovers full original beyond stored summary limit");
 etProblemId=target404;
 savecontent variable="originalRendered" {include "../../portal/erros/includes/workspace.cfm";}
 triageAssert(!find("<script>alert(1)</script>",originalRendered) && find("&lt;script&gt;",originalRendered),"Original log is displayed as escaped text, never executable HTML");
 testDb("DELETE FROM " & testSchema & ".tb_log WHERE id_log=300");
 missingOriginal=svc.detail(target404);
 triageAssert(svc.list({category="not_found"}).items.resource_path[1]=="/{omitido}","Queue retains stored path when original log is absent");
 triageAssert(!missingOriginal.occurrences.original_available[1] && missingOriginal.occurrences.recordCount==1,"Missing original keeps stored evidence and occurrence accessible");
 testDb("UPDATE " & testSchema & ".tb_error_problem SET last_seen=now()-interval '10 days' WHERE id=:id",{id={value=split,cfsqltype="cf_sql_bigint"}});
 recent=svc.list({});allHistory=svc.list({scope="all"});
 triageAssert(allHistory.total==recent.total+1,"Older problems preserved and accessible through history filter");
 triageAssert(svc.detail(split).problem.recordCount==1,"Historic problem remains directly accessible");
 testDb("INSERT INTO " & testSchema & ".tb_log(id_log,log_item,log_item_id,site,log_timestamp) VALUES(301,'404','/old-only','RR',now()-interval '10 days')");
 testDb("INSERT INTO " & testSchema & ".tb_log(id_log,log_item,log_item_id,site,log_timestamp) VALUES(302,'erro','old error','RR',now()-interval '10 days')");
 triageAssert(svc.collect(1).processed==0 && svc.list({}).pendingLogs==0,"Collector and pending count exclude application errors before cutoff");

 // Missing-image view reads original 404s, including logs not yet collected.
 imageFixtures=[
 {id=400,site="RR",path="/apple-touch-icon-precomposed.png?v=1"},
 {id=401,site="RR",path="https://roadrunners.run/apple-touch-icon-precomposed.png?v=2"},
 {id=402,site="BUS",path="/apple-touch-icon-precomposed.png"},
 {id=403,site="RR",path="/Fotos/Prova.JPG"},
 {id=404,site="RR",path="/fake.png.php"},
 {id=405,site="RR",path="/search?q=photo.png"},
 {id=406,site="RR",path="/<script>alert(1)</script>.svg"}
 ];
 for(img in imageFixtures)testDb("INSERT INTO " & testSchema & ".tb_log(id_log,log_item,log_item_id,site) VALUES(:id,'404',:path,:site)",{id={value=img.id,cfsqltype="cf_sql_integer"},path=img.path,site=img.site});
 testDb("INSERT INTO " & testSchema & ".tb_log VALUES(407,'404','/old.png','RR',now()-interval '10 days'),(408,'erro','/not-404.png','RR',now())");
 images=svc.missingImages({site="RR",sort="frequency"});
 triageAssert(images.total==3 && images.occurrences==4,"Missing images exclude old logs, other sites, errors and misleading extensions");
 triageAssert(images.items.path[1]=="/apple-touch-icon-precomposed.png" && images.items.occurrences[1]==2,"Image variants share exact path without query string");
 triageAssert(svc.missingImages({}).total==4,"Same path on different sites stays separate");
 triageAssert(svc.missingImages({site="none"}).total==0 && svc.missingImages({site="none",page=999}).page==1,"Empty image view clamps page safely");
 triageAssert(testDb("SELECT count(*) AS n FROM " & testSchema & ".tb_error_occurrence WHERE id_log>=400").n[1]==0,"Image view does not require or change collection state");
 URL={image_site="RR",image_sort="frequency"};
 savecontent variable="imagesRendered" {include "../../portal/erros/includes/images.cfm";}
 triageAssert(find(encodeForHTML("/apple-touch-icon-precomposed.png"),imagesRendered) && !find("<script>alert(1)</script>",imagesRendered) && find("&lt;script&gt;",imagesRendered),"Image list preserves paths as escaped text");
 for(i=500;i<=525;i++)testDb("INSERT INTO " & testSchema & ".tb_log(id_log,log_item,log_item_id,site,log_timestamp) VALUES(:id,'404',:path,'RR',now()+:seconds * interval '1 second')",{id={value=i,cfsqltype="cf_sql_integer"},path="/page-" & i & ".webp",seconds={value=i,cfsqltype="cf_sql_integer"}});
 imagesPage=svc.missingImages({site="RR",page=999});
 triageAssert(imagesPage.total==29 && imagesPage.page==2 && imagesPage.items.recordCount==4,"Image pagination includes all paths and clamps out-of-range pages");
 triageAssert(svc.missingImages({site="RR"}).items.path[1]=="/page-525.webp","Image view defaults to newest occurrence first");
 // Recreate legacy one-log problems, preserving manual work during consolidation.
 legacyIds={};
 for(seed in [{log=8001,fp=repeatString("c",64),note=""},{log=8002,fp=repeatString("c",64),note=""},{log=8003,fp=repeatString("d",64),note="Investigação humana"},{log=8004,fp=repeatString("d",64),note=""},{log=8005,fp=repeatString("e",64),note=""}]) {
  payload=fingerprintFixture(seed.log,seed.fp).log_item_id;
  testDb("INSERT INTO " & testSchema & ".tb_log(id_log,log_item,log_item_id,site) VALUES(:id,'erro',:payload,'RR')",{id={value=seed.log,cfsqltype="cf_sql_integer"},payload=payload});
  created=testDb("INSERT INTO " & testSchema & ".tb_error_problem(signature,site,title,suggested_category,category,occurrences,first_seen,last_seen,analysis) VALUES(:sig,'RR','Erro a classificar','unclassified','unclassified',1,now(),now(),:note) RETURNING id",{sig=hash(seed.log),note=seed.note});
  legacyIds[seed.log]=created.id[1];
  testDb("INSERT INTO " & testSchema & ".tb_error_occurrence(id_log,problem_id,occurred_at,confidence) VALUES(:log,:id,now(),'individual')",{log={value=seed.log,cfsqltype="cf_sql_integer"},id={value=created.id[1],cfsqltype="cf_sql_bigint"}});
 }
 beforeLogs=testDb("SELECT count(*) AS n FROM " & testSchema & ".tb_log").n[1];
 beforeQueue=svc.list({category="all"}).total;
 preview=svc.regroupFingerprints(0);
 triageAssert(!preview.applied && preview.mergedProblems==1 && preview.movedOccurrences==1,"Regroup preview identifies exact duplicate fingerprints without writing");
 rejected=false;try{svc.regroupFingerprints(0,true,"outdated");}catch(Triage.Conflict e){rejected=true;}
 triageAssert(rejected && svc.detail(legacyIds[8001]).problem.occurrences[1]==1,"Stale regroup plan is rejected without mutations");
 merged=svc.regroupFingerprints(0,true,preview.plan);
 triageAssert(svc.list({category="all"}).total==beforeQueue-1,"Consolidated empty audit IDs leave the queue without being deleted");
 triageAssert(merged.applied && svc.detail(legacyIds[8001]).problem.occurrences[1]==2,"Existing duplicates consolidate into one counted problem");
 triageAssert(svc.detail(legacyIds[8002]).problem.occurrences[1]==0 && svc.detail(legacyIds[8002]).history.recordCount==1,"Duplicate ID and audit history are retained");
 triageAssert(svc.detail(legacyIds[8003]).problem.analysis[1]=="Investigação humana" && svc.detail(legacyIds[8004]).problem.occurrences[1]==1,"Human-treated fingerprint group is untouched");
 triageAssert(testDb("SELECT count(*) AS n FROM " & testSchema & ".tb_log").n[1]==beforeLogs,"Regroup preserves every original log");
 triageAssert(arrayLen(svc.regroupFingerprints(0).groups)==0,"Regroup is idempotent");
 payload=fingerprintFixture(8006,repeatString("c",64)).log_item_id;
 testDb("INSERT INTO " & testSchema & ".tb_log(id_log,log_item,log_item_id,site) VALUES(8006,'erro',:payload,'RR')",{payload=payload});
 svc.collect(1);
 triageAssert(svc.detail(legacyIds[8001]).problem.occurrences[1]==3,"Future collection joins the consolidated fingerprint problem");
 // Legacy CFML logs without reporter fingerprints follow the same conservative maintenance path.
 legacyCfIds={};
 for(seed in [{log=9001,componentName="services.RunnerAppsMenuCache",line=200,note=""},{log=9002,componentName="services.RunnerAppsMenuCache",line=200,note=""},{log=9003,componentName="services.RunnerAppsMenuCache",line=201,note=""},{log=9004,componentName="services.Other",line=200,note="Análise preservada"},{log=9005,componentName="services.Other",line=200,note=""}]) {
  payload=legacyFixture(seed.log,seed.componentName,seed.line).log_item_id;
  testDb("INSERT INTO " & testSchema & ".tb_log(id_log,log_item,log_item_id,site) VALUES(:id,'erro',:payload,'OR')",{id={value=seed.log,cfsqltype="cf_sql_integer"},payload=payload});
  created=testDb("INSERT INTO " & testSchema & ".tb_error_problem(signature,site,title,suggested_category,category,occurrences,first_seen,last_seen,analysis) VALUES(:sig,'OR','Erro a classificar','unclassified','unclassified',1,now(),now(),:note) RETURNING id",{sig=hash(seed.log),note=seed.note});
  legacyCfIds[seed.log]=created.id[1];
  testDb("INSERT INTO " & testSchema & ".tb_error_occurrence(id_log,problem_id,occurred_at,confidence) VALUES(:log,:id,now(),'individual')",{log={value=seed.log,cfsqltype="cf_sql_integer"},id={value=created.id[1],cfsqltype="cf_sql_bigint"}});
 }
 beforeLogs=testDb("SELECT count(*) AS n FROM " & testSchema & ".tb_log").n[1];
 preview=svc.regroupFingerprints(0);
 triageAssert(preview.mergedProblems==1,"Legacy CFML preview groups only equal exceptions");
 svc.regroupFingerprints(0,true,preview.plan);
 triageAssert(svc.detail(legacyCfIds[9001]).problem.occurrences[1]==2,"Legacy duplicate occurrences consolidated");
 triageAssert(svc.detail(legacyCfIds[9003]).problem.occurrences[1]==1,"Different source lines not merged by maintenance");
 triageAssert(svc.detail(legacyCfIds[9004]).problem.analysis[1]=="Análise preservada" && svc.detail(legacyCfIds[9005]).problem.occurrences[1]==1,"Legacy manual investigations and their duplicates remain untouched");
 triageAssert(testDb("SELECT count(*) AS n FROM " & testSchema & ".tb_log").n[1]==beforeLogs,"Legacy regroup preserves all original logs");
 triageAssert(testDb("SELECT confidence FROM " & testSchema & ".tb_error_occurrence WHERE id_log=9002").confidence[1]=="legacy_exception","Maintenance preserves legacy identity confidence");
 triageAssert(arrayLen(svc.regroupFingerprints(0).groups)==0,"Legacy regroup is idempotent");
 payload=legacyFixture(9006).log_item_id;
 testDb("INSERT INTO " & testSchema & ".tb_log(id_log,log_item,log_item_id,site) VALUES(9006,'erro',:payload,'OR')",{payload=payload});svc.collect(1);
 triageAssert(svc.detail(legacyCfIds[9001]).problem.occurrences[1]==3,"Future legacy exceptions join the consolidated problem");
} finally {testDb("DROP SCHEMA " & testSchema & " CASCADE");}
</cfscript>
