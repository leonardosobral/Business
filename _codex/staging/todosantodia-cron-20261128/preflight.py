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

b=Bridge()
try:
 print(json.dumps(b.query("SELECT jsonb_build_object(\n 'measured_at',now(),'timezone',current_setting('TimeZone'),\n 'procedure',(SELECT jsonb_build_object('signature',p.oid::regprocedure::text,'kind',p.prokind,'can_execute',has_function_privilege(current_user,p.oid,'EXECUTE'),'definition',pg_get_functiondef(p.oid)) FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace WHERE n.nspname='public' AND p.proname='atualiza_todosantodia' AND p.pronargs=0),\n 'confirmed_participants',(SELECT count(DISTINCT id_usuario) FROM public.desafios WHERE status='C' AND desafio='todosantodia'),\n 'indexes',(SELECT jsonb_agg(jsonb_build_object('table',tablename,'definition',indexdef)) FROM pg_indexes WHERE schemaname='public' AND tablename IN ('tb_strava_activities','tb_paginas_badges')),\n 'existing_jobs',(SELECT jsonb_agg(jsonb_build_object('id',id_cron_job,'nome',nome,'endpoint',endpoint_url,'interval_minutes',interval_minutes,'active',ativo,'auth_mode',auth_mode,'secret_ref',secret_ref,'status',last_status)) FROM tb_cron_jobs WHERE lower(nome) LIKE '%santo%' OR lower(endpoint_url) LIKE '%todosantodia%' OR secret_ref='business_internal'),\n 'recent_runner',(SELECT max(started_at) FROM tb_cron_job_runs WHERE trigger_type='scheduled')\n)::text AS payload"),indent=2))
finally:b.close()
