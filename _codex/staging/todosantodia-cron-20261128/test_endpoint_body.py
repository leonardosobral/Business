b=Bridge();checks=[]
try:
 fixture=secrets.token_hex(24)
 (b.work/'Application.cfc').write_text('component {this.name="'+b.work.name+'";this.datasource="runner_dba";this.serialization.preservecaseforstructkey=true;function onApplicationStart(){application.cronJobs={secrets={business_internal="'+fixture+'"}};return true;}boolean function onRequestStart(string t){if(!listFind("127.0.0.1,::1",cgi.remote_addr)||(compare(form.key ?: "","'+b.key+'")!=0 && compare(cgi.http_x_todosantodia_test ?: "","'+b.key+'")!=0)){cfheader(statuscode=404);abort;}return true;}}')
 target=b.work/'api/desafios/atualiza-todosantodia.cfm';target.parent.mkdir(parents=True);target.write_bytes(base64.b64decode(CANDIDATE))
 for path in b.work.rglob('*'):os.chmod(path,0o755 if path.is_dir() else 0o644)
 endpoint='https://business.roadrunners.run/_codex/'+b.work.name+'/api/desafios/atualiza-todosantodia.cfm'
 for label,method,body,auth,expected in [('method','GET','',False,405),('anonymous','POST','{}',False,401),('invalid_json','POST','{',True,400),('array','POST','[]',True,400),('unknown_sql','POST','{"sql":"SELECT 1"}',True,400),('string_bool','POST','{"dryRun":"true"}',True,400),('dry_run','POST','{"dryRun":true}',True,200)]:
  cmd=['curl','-sS','--max-time','10','--resolve','business.roadrunners.run:443:127.0.0.1','-X',method,'-H','X-Todosantodia-Test: '+b.key,'-H','Content-Type: application/json','-w','\n%{http_code}',endpoint]
  if auth:cmd+=['-H','Authorization: Bearer '+fixture]
  if body:cmd+=['--data',body]
  r=subprocess.run(cmd,capture_output=True,text=True,timeout=12);raw,_,status=r.stdout.rpartition('\n')
  try:payload=json.loads(raw);payload={k.lower():v for k,v in payload.items()}
  except ValueError:payload={}
  passed=r.returncode==0 and status==str(expected)
  if label=='dry_run':passed=passed and payload.get('success') is True and payload.get('executed') is False
  checks.append({'label':label,'http':status,'passed':passed,'response':payload})
  if not passed:raise RuntimeError('Endpoint test failed: '+json.dumps(checks))
 # Hold the lock in a separate localhost request; release it in finally.
 import pwd
 state=b.work/'lock-state';state.mkdir(mode=0o700);cfuser=pwd.getpwnam('coldfusion');os.chown(state,cfuser.pw_uid,cfuser.pw_gid)
 marker=state/'lock-held';release=state/'lock-release'
 hold=b.work/'hold.cfm'
 hold.write_text('<cfsetting requesttimeout="15"/><cfscript>transaction {l=queryExecute("SELECT pg_try_advisory_xact_lock(941001002::bigint) AS locked",{},{datasource="runner_dba"});if(!l.locked[1]){throw(message="Test lock unavailable");}fileWrite("'+str(marker)+'","held");for(i=0;i LT 100 AND !fileExists("'+str(release)+'");i++){sleep(100);}}writeOutput("released");</cfscript>')
 os.chmod(hold,0o644)
 holder=subprocess.Popen(['curl','-sS','--max-time','16','--resolve','business.roadrunners.run:443:127.0.0.1','-H','X-Todosantodia-Test: '+b.key,'https://business.roadrunners.run/_codex/'+b.work.name+'/hold.cfm'],stdout=subprocess.PIPE,stderr=subprocess.PIPE)
 holder_started=time.time()
 try:
  deadline=time.monotonic()+4
  while not marker.exists() and time.monotonic()<deadline and holder.poll() is None:time.sleep(0.05)
  if not marker.exists():raise RuntimeError('Test lock not acquired')
  r=subprocess.run(['curl','-sS','--max-time','5','--resolve','business.roadrunners.run:443:127.0.0.1','-X','POST','-H','X-Todosantodia-Test: '+b.key,'-H','Authorization: Bearer '+fixture,'-H','Content-Type: application/json','--data','{}','-w','\n%{http_code}',endpoint],capture_output=True,text=True,timeout=7)
  raw,_,status=r.stdout.rpartition('\n');result={k.lower():v for k,v in json.loads(raw).items()}
  passed=status=='409' and result.get('executed') is False and result.get('status')=='already_running'
  checks.append({'label':'concurrent_execution','http':status,'passed':passed,'executed':result.get('executed')})
  if not passed:raise RuntimeError('Concurrency guard failed')
 finally:
  release.write_text('release')
  try:holder.communicate(timeout=12)
  except subprocess.TimeoutExpired:
   holder.terminate();holder.communicate(timeout=3)
  if holder.poll() is None:raise RuntimeError('Task-owned lock holder curl still running')
 b.run('applicationStop();writeOutput(serializeJSON({stopped=true}));')
 print(json.dumps({'passed':len(checks),'checks':checks,'candidate_sha256':hashlib.sha256(base64.b64decode(CANDIDATE)).hexdigest()},indent=2))
finally:
 b.close()
 if b.work.exists():raise RuntimeError('Temporary test stage remains')
