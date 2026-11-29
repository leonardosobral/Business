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
 result=b.query("SELECT jsonb_build_object('measured_at',now(),'job',(SELECT jsonb_build_object('id',id_cron_job,'nome',nome,'ativo',ativo,'interval_minutes',interval_minutes,'last_status',last_status,'last_http_status',last_http_status,'last_duration_ms',last_duration_ms,'last_run_brasilia',last_run_at AT TIME ZONE 'UTC' AT TIME ZONE 'America/Sao_Paulo','next_run_brasilia',next_run_at AT TIME ZONE 'UTC' AT TIME ZONE 'America/Sao_Paulo') FROM tb_cron_jobs WHERE id_cron_job=28),'runs',(SELECT jsonb_agg(to_jsonb(r)) FROM (SELECT id_cron_job_run,trigger_type,status,started_at AT TIME ZONE 'UTC' AT TIME ZONE 'America/Sao_Paulo' AS started_brasilia,finished_at AT TIME ZONE 'UTC' AT TIME ZONE 'America/Sao_Paulo' AS finished_brasilia,duration_ms,http_status,response_preview,error_message FROM tb_cron_job_runs WHERE id_cron_job=28 ORDER BY id_cron_job_run DESC LIMIT 2)r))::text AS payload")
finally:b.close()

result['health']=health()
result['sites']=[]
for host in ['business.roadrunners.run','roadrunners.run','runnerhub.run','conteudo.roadrunners.run']:
 r=subprocess.run(['curl','-sS','--max-time','8','--resolve',host+':443:127.0.0.1','-o','/dev/null','-w','%{http_code} %{time_total}','https://'+host+'/'],capture_output=True,text=True,timeout=10)
 result['sites'].append({'host':host,'result':r.stdout,'returncode':r.returncode})
result['probe_stage_removed']=not b.work.exists()
result['task_probe_directories_remaining']=len(list(Path('/var/www/business.roadrunners.run/_codex').glob('todosantodia-cron-ops-20261128-*')))
result['runtime_sha256']=hashlib.sha256(Path('/var/www/business.roadrunners.run/api/desafios/atualiza-todosantodia.cfm').read_bytes()).hexdigest()
Path('/var/backups/business-todosantodia-20261128-0btohc6g/verification.json').write_text(json.dumps(result,indent=2)+'\n')
print(json.dumps(result,indent=2))
