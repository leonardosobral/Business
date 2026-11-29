from pathlib import Path
from datetime import datetime, timezone
import base64,hashlib,json,os,secrets,shutil,subprocess,tempfile,time,signal

class Bridge:
 def __init__(self):
  self.work=Path(tempfile.mkdtemp(prefix='todosantodia-cron-ops-20261128-',dir='/var/www/business.roadrunners.run/_codex'))
  self.key=secrets.token_hex(32);os.chmod(self.work,0o755)
  self.owner_pid=os.getpid()
  for sig in (signal.SIGTERM,signal.SIGINT):signal.signal(sig,self._signal)
  (self.work/'.htaccess').write_text('Require local\n')
  (self.work/'Application.cfc').write_text('component { this.name="'+self.work.name+'";this.datasource="runner_dba";this.serialization.preservecaseforstructkey=true;boolean function onRequestStart(string target){if(!listFind("127.0.0.1,::1",cgi.remote_addr)||cgi.request_method!="POST"||compare(form.key ?: "","'+self.key+'")!=0){cfheader(statuscode=404);abort;}return true;}}')
  for f in self.work.iterdir():os.chmod(f,0o644)
 def run(self,code):
  p=self.work/'run.cfm';p.write_text('<cfsetting showdebugoutput="false" requesttimeout="45"/><cfcontent type="application/json" reset="true"/><cftry><cfscript>'+code+'</cfscript><cfcatch><cfheader statuscode="500"/><cfoutput>#serializeJSON({error=cfcatch.message,detail=cfcatch.detail})#</cfoutput></cfcatch></cftry>');os.chmod(p,0o644)
  r=subprocess.run(['curl','-sS','--max-time','50','--resolve','business.roadrunners.run:443:127.0.0.1','-X','POST','--data-urlencode','key='+self.key,'https://business.roadrunners.run/_codex/'+self.work.name+'/run.cfm'],capture_output=True,text=True,timeout=55)
  if r.returncode:raise RuntimeError('Probe transport failure '+str(r.returncode))
  try:out=json.loads(r.stdout)
  except ValueError:raise RuntimeError('Probe returned non-JSON response')
  if isinstance(out,dict) and 'error' in out:raise RuntimeError(json.dumps(out)[:1500])
  return out
 def query(self,sql,readonly=True,params=None):
  sql64=base64.b64encode(sql.encode()).decode();params64=base64.b64encode(json.dumps(params or {}).encode()).decode()
  pre='queryExecute("SET TRANSACTION READ ONLY",{},{datasource="runner_dba"});' if readonly else ''
  return self.run('transaction {'+pre+'queryExecute("SET LOCAL statement_timeout=20000",{},{datasource="runner_dba"});queryExecute("SET LOCAL lock_timeout=500",{},{datasource="runner_dba"});q=queryExecute(toString(binaryDecode("'+sql64+'","base64")),deserializeJSON(toString(binaryDecode("'+params64+'","base64"))),{datasource="runner_dba",timeout=20});writeOutput(q.payload[1]);}')
 def _signal(self,signum,frame):
  self.close();raise SystemExit(128+signum)
 def close(self):
  if self.work.exists():shutil.rmtree(self.work)
  if self.work.exists():raise RuntimeError("Task probe cleanup failed")

def health():
 r=subprocess.run(['curl','-sS','--max-time','4','http://127.0.0.1/server-status?auto'],capture_output=True,text=True,timeout=5)
 values={k.strip():v.strip() for k,_,v in (line.partition(':') for line in r.stdout.splitlines()) if k in ('BusyWorkers','IdleWorkers','ConnsTotal')}
 mem={l.split(':')[0]:int(l.split()[1]) for l in Path('/proc/meminfo').read_text().splitlines() if l.startswith(('MemAvailable:','SwapFree:','SwapTotal:'))}
 values.update(mem);values['load1']=os.getloadavg()[0];values['cpus']=os.cpu_count()
 if r.returncode or int(values.get('BusyWorkers',999))>50 or int(values.get('IdleWorkers',0))<15 or mem['MemAvailable']<2097152 or values['load1']>values['cpus']*1.5:raise RuntimeError('Load guard stopped work: '+json.dumps(values))
 return values

os.umask(0o077)
root=Path('/var/www/business.roadrunners.run');rel='api/desafios/atualiza-todosantodia.cfm';target=root/rel
candidate=base64.b64decode('PGNmcHJvY2Vzc2luZ2RpcmVjdGl2ZSBwYWdlZW5jb2Rpbmc9InV0Zi04Ij4KPGNmc2V0dGluZyBzaG93ZGVidWdvdXRwdXQ9ImZhbHNlIiByZXF1ZXN0dGltZW91dD0iMTIwIj4KPGNmc2NyaXB0PgpmdW5jdGlvbiB0b2Rvc2FudG9kaWFSZXNwb25zZShyZXF1aXJlZCBudW1lcmljIGNvZGUsIHJlcXVpcmVkIHN0cnVjdCBwYXlsb2FkKSB7CiAgICBjZmhlYWRlcihzdGF0dXNjb2RlPWFyZ3VtZW50cy5jb2RlKTsKICAgIGNmaGVhZGVyKG5hbWU9IkNhY2hlLUNvbnRyb2wiLHZhbHVlPSJuby1zdG9yZSIpOwogICAgY2ZoZWFkZXIobmFtZT0iWC1Db250ZW50LVR5cGUtT3B0aW9ucyIsdmFsdWU9Im5vc25pZmYiKTsKICAgIGNmY29udGVudCh0eXBlPSJhcHBsaWNhdGlvbi9qc29uOyBjaGFyc2V0PXV0Zi04IixyZXNldD10cnVlKTsKICAgIHdyaXRlT3V0cHV0KHNlcmlhbGl6ZUpTT04oYXJndW1lbnRzLnBheWxvYWQpKTsKICAgIGFib3J0Owp9CmlmIChDR0kucmVxdWVzdF9tZXRob2QgTkVRICJQT1NUIikgewogICAgY2ZoZWFkZXIobmFtZT0iQWxsb3ciLHZhbHVlPSJQT1NUIik7CiAgICB0b2Rvc2FudG9kaWFSZXNwb25zZSg0MDUse3N1Y2Nlc3M9ZmFsc2Usc3RhdHVzPSJtZXRob2Rfbm90X2FsbG93ZWQifSk7Cn0KcmVxdWVzdERhdGE9Z2V0SFRUUFJlcXVlc3REYXRhKCk7CnNlY3JldD0iIjsKaWYgKHN0cnVjdEtleUV4aXN0cyhBUFBMSUNBVElPTiwiY3JvbkpvYnMiKSBBTkQgaXNTdHJ1Y3QoQVBQTElDQVRJT04uY3JvbkpvYnMpCiAgICBBTkQgc3RydWN0S2V5RXhpc3RzKEFQUExJQ0FUSU9OLmNyb25Kb2JzLCJzZWNyZXRzIikgQU5EIGlzU3RydWN0KEFQUExJQ0FUSU9OLmNyb25Kb2JzLnNlY3JldHMpCiAgICBBTkQgc3RydWN0S2V5RXhpc3RzKEFQUExJQ0FUSU9OLmNyb25Kb2JzLnNlY3JldHMsImJ1c2luZXNzX2ludGVybmFsIikpIHsKICAgIHNlY3JldD10cmltKEFQUExJQ0FUSU9OLmNyb25Kb2JzLnNlY3JldHMuYnVzaW5lc3NfaW50ZXJuYWwgJiAiIik7Cn0KaWYgKCFsZW4oc2VjcmV0KSkgdG9kb3NhbnRvZGlhUmVzcG9uc2UoNTAzLHtzdWNjZXNzPWZhbHNlLHN0YXR1cz0ibm90X2NvbmZpZ3VyZWQifSk7CmlmICghc3RydWN0S2V5RXhpc3RzKHJlcXVlc3REYXRhLmhlYWRlcnMsIkF1dGhvcml6YXRpb24iKQogICAgT1IgaGFzaCh0cmltKHJlcXVlc3REYXRhLmhlYWRlcnMuQXV0aG9yaXphdGlvbiAmICIiKSwiU0hBLTI1NiIpIE5FUSBoYXNoKCJCZWFyZXIgIiAmIHNlY3JldCwiU0hBLTI1NiIpKSB7CiAgICB0b2Rvc2FudG9kaWFSZXNwb25zZSg0MDEse3N1Y2Nlc3M9ZmFsc2Usc3RhdHVzPSJ1bmF1dGhvcml6ZWQifSk7Cn0KYm9keT10cmltKHRvU3RyaW5nKHJlcXVlc3REYXRhLmNvbnRlbnQpKTsKaWYgKGxlbihib2R5KSBHVCAxMDI0IE9SIChsZW4oYm9keSkgQU5EICFpc0pTT04oYm9keSkpKSB7CiAgICB0b2Rvc2FudG9kaWFSZXNwb25zZSg0MDAse3N1Y2Nlc3M9ZmFsc2Usc3RhdHVzPSJpbnZhbGlkX3JlcXVlc3QifSk7Cn0KaW5wdXQ9bGVuKGJvZHkpID8gZGVzZXJpYWxpemVKU09OKGJvZHkpIDoge307CmlmICghaXNTdHJ1Y3QoaW5wdXQpKSB0b2Rvc2FudG9kaWFSZXNwb25zZSg0MDAse3N1Y2Nlc3M9ZmFsc2Usc3RhdHVzPSJpbnZhbGlkX3JlcXVlc3QifSk7CmZvciAoa2V5IGluIGlucHV0KSB7CiAgICBpZiAoY29tcGFyZU5vQ2FzZShrZXksImRyeVJ1biIpIE5FUSAwKSB0b2Rvc2FudG9kaWFSZXNwb25zZSg0MDAse3N1Y2Nlc3M9ZmFsc2Usc3RhdHVzPSJpbnZhbGlkX3JlcXVlc3QifSk7Cn0KaWYgKHN0cnVjdEtleUV4aXN0cyhpbnB1dCwiZHJ5UnVuIikgQU5EICFsaXN0RmluZCgidHJ1ZSxmYWxzZSIsc2VyaWFsaXplSlNPTihpbnB1dC5kcnlSdW4pKSkgewogICAgdG9kb3NhbnRvZGlhUmVzcG9uc2UoNDAwLHtzdWNjZXNzPWZhbHNlLHN0YXR1cz0iaW52YWxpZF9yZXF1ZXN0In0pOwp9CmRyeVJ1bj1zdHJ1Y3RLZXlFeGlzdHMoaW5wdXQsImRyeVJ1biIpIEFORCBpbnB1dC5kcnlSdW47CnN0YXJ0ZWQ9Z2V0VGlja0NvdW50KCk7CmxvY2tlZD1mYWxzZTsKdHJ5IHsKICAgIGlmIChkcnlSdW4pIHsKICAgICAgICByZWFkeT1xdWVyeUV4ZWN1dGUoIlNFTEVDVCBFWElTVFMgKFNFTEVDVCAxIEZST00gcGdfcHJvYyBwIEpPSU4gcGdfbmFtZXNwYWNlIG4gT04gbi5vaWQ9cC5wcm9uYW1lc3BhY2UgV0hFUkUgbi5uc3BuYW1lPSdwdWJsaWMnIEFORCBwLnByb25hbWU9J2F0dWFsaXphX3RvZG9zYW50b2RpYScgQU5EIHAucHJvbmFyZ3M9MCBBTkQgcC5wcm9raW5kPSdwJyBBTkQgaGFzX2Z1bmN0aW9uX3ByaXZpbGVnZShjdXJyZW50X3VzZXIscC5vaWQsJ0VYRUNVVEUnKSkgQVMgcmVhZHkiLHt9LHtkYXRhc291cmNlPSJydW5uZXJfZGJhIix0aW1lb3V0PTV9KTsKICAgICAgICBwcm9jZWR1cmVSZWFkeT1yZWFkeS5yZWFkeVsxXSA/IHRydWUgOiBmYWxzZTsKICAgICAgICByZXN1bHQ9e3N1Y2Nlc3M9cHJvY2VkdXJlUmVhZHksc3RhdHVzPXByb2NlZHVyZVJlYWR5ID8gImRyeV9ydW4iIDogInByb2NlZHVyZV91bmF2YWlsYWJsZSIsZXhlY3V0ZWQ9ZmFsc2V9OwogICAgfSBlbHNlIHsKICAgICAgICB0cmFuc2FjdGlvbiB7CiAgICAgICAgICAgIC8vIFNldHRpbmdzIGFuZCBsb2NrIGV4cGlyZSB3aXRoIHRoaXMgdHJhbnNhY3Rpb24sIGluY2x1ZGluZyBvbiB0aW1lb3V0L3JvbGxiYWNrLgogICAgICAgICAgICBxdWVyeUV4ZWN1dGUoIlNFVCBMT0NBTCBzdGF0ZW1lbnRfdGltZW91dD0nOTBzJyIse30se2RhdGFzb3VyY2U9InJ1bm5lcl9kYmEifSk7CiAgICAgICAgICAgIHF1ZXJ5RXhlY3V0ZSgiU0VUIExPQ0FMIGxvY2tfdGltZW91dD0nMnMnIix7fSx7ZGF0YXNvdXJjZT0icnVubmVyX2RiYSJ9KTsKICAgICAgICAgICAgcXVlcnlFeGVjdXRlKCJTRVQgTE9DQUwgVElNRSBaT05FICdBbWVyaWNhL1Nhb19QYXVsbyciLHt9LHtkYXRhc291cmNlPSJydW5uZXJfZGJhIn0pOwogICAgICAgICAgICBxdWVyeUV4ZWN1dGUoIlNFVCBMT0NBTCBzZWFyY2hfcGF0aD1wdWJsaWMscGdfdGVtcCIse30se2RhdGFzb3VyY2U9InJ1bm5lcl9kYmEifSk7CiAgICAgICAgICAgIGV4ZWN1dGlvbkxvY2s9cXVlcnlFeGVjdXRlKCJTRUxFQ1QgcGdfdHJ5X2Fkdmlzb3J5X3hhY3RfbG9jayg5NDEwMDEwMDI6OmJpZ2ludCkgQVMgbG9ja2VkIix7fSx7ZGF0YXNvdXJjZT0icnVubmVyX2RiYSJ9KTsKICAgICAgICAgICAgbG9ja2VkPWV4ZWN1dGlvbkxvY2subG9ja2VkWzFdID8gdHJ1ZSA6IGZhbHNlOwogICAgICAgICAgICBpZiAobG9ja2VkKSBxdWVyeUV4ZWN1dGUoIkNBTEwgcHVibGljLmF0dWFsaXphX3RvZG9zYW50b2RpYSgpIix7fSx7ZGF0YXNvdXJjZT0icnVubmVyX2RiYSIsdGltZW91dD05MH0pOwogICAgICAgIH0KICAgICAgICByZXN1bHQ9e3N1Y2Nlc3M9bG9ja2VkLHN0YXR1cz1sb2NrZWQgPyAib2siIDogImFscmVhZHlfcnVubmluZyIsZXhlY3V0ZWQ9bG9ja2VkfTsKICAgIH0KfSBjYXRjaCAoYW55IGZhaWxlZCkgewogICAgd3JpdGVMb2coZmlsZT0idG9kb3NhbnRvZGlhLWNyb24iLHR5cGU9ImVycm9yIix0ZXh0PSJhdHVhbGl6YV90b2Rvc2FudG9kaWEgZmFpbGVkIHR5cGU9IiAmIGxlZnQocmVSZXBsYWNlKGZhaWxlZC50eXBlLCJbXmEtekEtWjAtOV8uLV0iLCIiLCJhbGwiKSwxMDApKTsKICAgIHRvZG9zYW50b2RpYVJlc3BvbnNlKDUwMCx7c3VjY2Vzcz1mYWxzZSxzdGF0dXM9ImV4ZWN1dGlvbl9lcnJvciIsZXhlY3V0ZWQ9ZmFsc2UsbWVzc2FnZT0iQSBhdHVhbGl6YcOnw6NvIG7Do28gZm9pIGNvbmNsdcOtZGEuIEEgdHJhbnNhw6fDo28gZm9pIHJldmVydGlkYS4ifSk7Cn0KcmVzdWx0LmR1cmF0aW9uX21zPWdldFRpY2tDb3VudCgpLXN0YXJ0ZWQ7CnRvZG9zYW50b2RpYVJlc3BvbnNlKHJlc3VsdC5zdWNjZXNzID8gMjAwIDogKGRyeVJ1biA/IDUwMyA6IDQwOSkscmVzdWx0KTsKPC9jZnNjcmlwdD4K');digest=hashlib.sha256(candidate).hexdigest()
if target.exists():raise RuntimeError('Target already exists; preserve and investigate')
load=health();b=Bridge();backup=None
try:
 before=b.query("SELECT jsonb_build_object('jobs',(SELECT coalesce(jsonb_agg(to_jsonb(j)),'[]') FROM tb_cron_jobs j WHERE endpoint_url='https://business.roadrunners.run/api/desafios/atualiza-todosantodia.cfm'),'procedure_md5',(SELECT md5(pg_get_functiondef('public.atualiza_todosantodia()'::regprocedure))))::text AS payload")
 if before['jobs']:raise RuntimeError('Job already registered; no duplicate inserted')
 if before['procedure_md5']!='664194f3afe4d0b98ddf062f330f1c43':raise RuntimeError('Procedure changed since review')
 backup=Path(tempfile.mkdtemp(prefix='business-todosantodia-20261128-',dir='/var/backups'))
 (backup/'database-before.json').write_text(json.dumps(before,indent=2)+'\n')
 (backup/'candidate.cfm').write_bytes(candidate)
 (backup/'install-job.sql').write_text("-- Install disabled; authenticate a dry run before activation. No schema/procedure changes.\nINSERT INTO public.tb_cron_jobs\n(nome,descricao,projeto,ambiente,endpoint_url,http_method,content_type,request_body,headers_json,auth_mode,secret_ref,interval_minutes,timeout_seconds,retry_limit,ativo,executar_em_atraso,max_runtime_seconds,next_run_at,data_criacao,data_atualizacao)\nSELECT 'Todo Santo Dia - Atualizar conquistas',\n 'Executa CALL public.atualiza_todosantodia() a cada 60 minutos, com exclusão mútua e limite de 90 segundos no banco.',\n 'business','prod','https://business.roadrunners.run/api/desafios/atualiza-todosantodia.cfm','POST','application/json','{}','{}'::jsonb,\n 'bearer','business_internal',60,110,0,false,true,180,\n (now() AT TIME ZONE 'UTC'),(now() AT TIME ZONE 'UTC'),(now() AT TIME ZONE 'UTC')\nWHERE NOT EXISTS (SELECT 1 FROM public.tb_cron_jobs WHERE endpoint_url='https://business.roadrunners.run/api/desafios/atualiza-todosantodia.cfm');\n")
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
 statement="-- Install disabled; authenticate a dry run before activation. No schema/procedure changes.\nINSERT INTO public.tb_cron_jobs\n(nome,descricao,projeto,ambiente,endpoint_url,http_method,content_type,request_body,headers_json,auth_mode,secret_ref,interval_minutes,timeout_seconds,retry_limit,ativo,executar_em_atraso,max_runtime_seconds,next_run_at,data_criacao,data_atualizacao)\nSELECT 'Todo Santo Dia - Atualizar conquistas',\n 'Executa CALL public.atualiza_todosantodia() a cada 60 minutos, com exclusão mútua e limite de 90 segundos no banco.',\n 'business','prod','https://business.roadrunners.run/api/desafios/atualiza-todosantodia.cfm','POST','application/json','{}','{}'::jsonb,\n 'bearer','business_internal',60,110,0,false,true,180,\n (now() AT TIME ZONE 'UTC'),(now() AT TIME ZONE 'UTC'),(now() AT TIME ZONE 'UTC')\nWHERE NOT EXISTS (SELECT 1 FROM public.tb_cron_jobs WHERE endpoint_url='https://business.roadrunners.run/api/desafios/atualiza-todosantodia.cfm');\n".strip().rstrip(';');statement=statement[statement.index('INSERT INTO'):]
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
