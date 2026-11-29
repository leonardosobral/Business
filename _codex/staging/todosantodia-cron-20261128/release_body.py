os.umask(0o077)
root=Path('/var/www/business.roadrunners.run');rel='api/desafios/atualiza-todosantodia.cfm';target=root/rel
candidate=base64.b64decode(CANDIDATE);digest=hashlib.sha256(candidate).hexdigest()
if target.exists():raise RuntimeError('Target already exists; preserve and investigate')
load=health();b=Bridge();backup=None
try:
 before=b.query("SELECT jsonb_build_object('jobs',(SELECT coalesce(jsonb_agg(to_jsonb(j)),'[]') FROM tb_cron_jobs j WHERE endpoint_url='https://business.roadrunners.run/api/desafios/atualiza-todosantodia.cfm'),'procedure_md5',(SELECT md5(pg_get_functiondef('public.atualiza_todosantodia()'::regprocedure))))::text AS payload")
 if before['jobs']:raise RuntimeError('Job already registered; no duplicate inserted')
 if before['procedure_md5']!=PROCEDURE_HASH:raise RuntimeError('Procedure changed since review')
 backup=Path(tempfile.mkdtemp(prefix='business-todosantodia-20261128-',dir='/var/backups'))
 (backup/'database-before.json').write_text(json.dumps(before,indent=2)+'\n')
 (backup/'candidate.cfm').write_bytes(candidate)
 (backup/'install-job.sql').write_text(INSTALL_SQL)
 manifest={'backup':str(backup),'before':None,'after':digest,'runtime':rel,'procedure_changed':False,'initial_health':load,'published_at_utc':datetime.now(timezone.utc).isoformat()}
 (backup/'manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
 target.parent.mkdir(mode=0o755,parents=True,exist_ok=True)
 fd,tmp=tempfile.mkstemp(prefix='.todosantodia-release-',dir=target.parent)
 try:
  with os.fdopen(fd,'wb') as out:out.write(candidate);out.flush();os.fsync(out.fileno())
  os.chmod(tmp,0o644);os.link(tmp,target)
 finally:Path(tmp).unlink(missing_ok=True)
 if hashlib.sha256(target.read_bytes()).hexdigest()!=digest:raise RuntimeError('Runtime checksum failed')
 checks=[]
 for method,expected in [('GET',405),('POST',401)]:
  cmd=['curl','-sS','--max-time','10','--resolve','business.roadrunners.run:443:127.0.0.1','-X',method,'-o','/dev/null','-w','%{http_code}','https://business.roadrunners.run/'+rel]
  r=subprocess.run(cmd,capture_output=True,text=True,timeout=12);checks.append({'method':method,'http':r.stdout})
  if r.returncode or r.stdout!=str(expected):raise RuntimeError('Live endpoint check failed')
 # Resolve the existing private secret only inside CF; never return it or put it in a process argument.
 dry=b.run('''include "/includes/backend/cron_jobs_service.cfm";secret=cronJobsGetSecret("business_internal");if(!len(secret)){throw(message="Existing Business secret not configured");}cfhttp(url="https://business.roadrunners.run/api/desafios/atualiza-todosantodia.cfm",method="POST",timeout=15,result="r"){cfhttpparam(type="header",name="Authorization",value="Bearer " & secret);cfhttpparam(type="header",name="Content-Type",value="application/json");cfhttpparam(type="body",value='{"dryRun":true}');}p=deserializeJSON(r.fileContent);if(left(r.statusCode,3) NEQ "200" OR !p.success OR p.executed OR p.status NEQ "dry_run"){throw(message="Authenticated production dry run failed");}writeOutput(serializeJSON(p));''')
 # Install disabled, then activate only this new job after the authenticated preflight.
 statement=INSTALL_SQL.strip().rstrip(';');statement=statement[statement.index('INSERT INTO'):]
 install="WITH inserted AS ("+statement+" RETURNING id_cron_job,ativo,interval_minutes) SELECT jsonb_build_object('rows',coalesce(jsonb_agg(to_jsonb(inserted)),'[]'))::text AS payload FROM inserted"
 inserted=b.query(install,readonly=False)['rows']
 if len(inserted)!=1:raise RuntimeError('New job was not inserted exactly once')
 job_id=inserted[0]['id_cron_job'];manifest['job_id']=job_id
 (backup/'manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
 (backup/'disable-job.sql').write_text("UPDATE public.tb_cron_jobs SET ativo=false,data_atualizacao=now() AT TIME ZONE 'UTC' WHERE id_cron_job="+str(job_id)+" AND endpoint_url='https://business.roadrunners.run/api/desafios/atualiza-todosantodia.cfm';\n")
 activated=b.query("WITH activated AS (UPDATE tb_cron_jobs SET ativo=true,next_run_at=now() AT TIME ZONE 'UTC',data_atualizacao=now() AT TIME ZONE 'UTC' WHERE id_cron_job=:id AND ativo=false AND interval_minutes=60 AND endpoint_url='https://business.roadrunners.run/api/desafios/atualiza-todosantodia.cfm' RETURNING id_cron_job,nome,ativo,interval_minutes,next_run_at) SELECT jsonb_agg(to_jsonb(activated))::text AS payload FROM activated",readonly=False,params={'id':{'value':job_id,'cfsqltype':'cf_sql_bigint'}})
 if not activated or len(activated)!=1:raise RuntimeError('Activation guard failed')
 report={**manifest,'job':activated[0],'http_checks':checks,'authenticated_dry_run':dry,'final_health':health()}
 (backup/'release.json').write_text(json.dumps(report,indent=2)+'\n');print(json.dumps(report,indent=2))
finally:
 b.close()
 if b.work.exists():raise RuntimeError('Release probe cleanup failed')
