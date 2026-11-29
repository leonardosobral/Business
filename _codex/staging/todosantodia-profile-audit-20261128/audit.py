from pathlib import Path
from datetime import datetime, timezone
import base64,hashlib,json,os,secrets,shutil,subprocess,tempfile,time,signal

class Bridge:
 def __init__(self):
  self.work=Path(tempfile.mkdtemp(prefix='todosantodia-profile-audit-20261128-',dir='/var/www/business.roadrunners.run/_codex'))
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
 result=b.query("WITH participants AS MATERIALIZED (\n SELECT DISTINCT u.id AS user_id,u.strava_id,p.id_pagina,p.tag,p.tag_prefix,p.perfil_publico\n FROM public.desafios d JOIN public.tb_usuarios u ON u.id=d.id_usuario\n JOIN public.tb_paginas p ON p.id_usuario_cadastro=u.id\n WHERE d.status='C' AND d.desafio='todosantodia'\n), athletes AS MATERIALIZED (SELECT DISTINCT strava_id FROM participants),\nrecords AS MATERIALIZED (\n SELECT a.strava_id,r.longest,r.null_days,r.future_days\n FROM athletes a CROSS JOIN LATERAL (\n  WITH days AS (\n   SELECT DISTINCT activity_date AS day FROM public.tb_strava_activities\n   WHERE athlete_id=a.strava_id AND type IN ('Run','VirtualRun','TrailRun') AND distance>=990\n   UNION\n   SELECT DISTINCT activity_date AS day FROM public.tb_strava_activities\n   WHERE id_athlete_donation=a.strava_id AND type IN ('Run','VirtualRun','TrailRun') AND distance>=990\n  ), islands AS (SELECT day,day-(row_number() OVER(ORDER BY day))::int AS island FROM days),\n  sequences AS (SELECT count(*) AS length FROM islands GROUP BY island)\n  SELECT coalesce((SELECT max(length) FROM sequences),0) AS longest,\n   (SELECT count(*) FROM days WHERE day IS NULL) AS null_days,\n   (SELECT count(*) FROM days WHERE day>current_date) AS future_days\n )r\n), milestones(days) AS (VALUES(30),(100),(365),(500),(750),(1000),(1500),(2000)),\nexpected AS MATERIALIZED (\n SELECT p.*,r.longest,m.days,'todosantodia_'||m.days::text AS badge\n FROM participants p JOIN records r ON r.strava_id IS NOT DISTINCT FROM p.strava_id\n JOIN milestones m ON r.longest>=m.days\n), checked AS MATERIALIZED (\n SELECT e.*,b.id_pagina_badge,b.contador,b.meta,b.valor,b.data_atualizacao,\n  (t.badge IS NOT NULL) AS has_display_type,t.image_path,t.ativo AS type_active,\n  (b.meta=e.days AND b.contador=1 AND CASE WHEN b.valor ~ '^[0-9]{1,10}$' THEN b.valor::bigint>=e.days ELSE false END) AS valid_values\n FROM expected e LEFT JOIN public.tb_paginas_badges b ON b.id_pagina=e.id_pagina AND b.badge=e.badge\n LEFT JOIN public.tb_paginas_badges_tipos t ON t.badge=b.badge\n), candidates AS (\n SELECT c.*,row_number() OVER(PARTITION BY c.id_pagina ORDER BY c.days DESC) AS best\n FROM checked c WHERE c.perfil_publico AND c.tag_prefix='atleta' AND c.id_pagina_badge IS NOT NULL\n)\nSELECT jsonb_build_object(\n 'measured_at',now(),\n 'summary',jsonb_build_object('confirmed_users',(SELECT count(DISTINCT id_usuario) FROM public.desafios WHERE status='C' AND desafio='todosantodia'),\n 'users_with_profile',(SELECT count(DISTINCT user_id) FROM participants),'profiles_checked',(SELECT count(*) FROM participants),\n 'athletes_with_invalid_strava_id',(SELECT count(*) FROM athletes WHERE strava_id IS NULL OR strava_id<=0),\n 'eligible_profiles',(SELECT count(DISTINCT id_pagina) FROM expected),'expected_badges',(SELECT count(*) FROM expected),\n 'present_badges',(SELECT count(id_pagina_badge) FROM checked),'missing_badges',(SELECT count(*) FROM checked WHERE id_pagina_badge IS NULL),\n 'invalid_values',(SELECT count(*) FROM checked WHERE id_pagina_badge IS NOT NULL AND NOT valid_values),\n 'missing_display_type',(SELECT count(*) FROM checked WHERE id_pagina_badge IS NOT NULL AND NOT has_display_type),\n 'dated_today',(SELECT count(*) FROM checked WHERE data_atualizacao=current_date),\n 'future_activity_days',(SELECT sum(future_days) FROM records),'null_activity_days',(SELECT sum(null_days) FROM records)),\n 'by_milestone',(SELECT jsonb_agg(to_jsonb(x) ORDER BY days) FROM (SELECT days,count(*) AS eligible,count(id_pagina_badge) AS recorded,count(*) FILTER(WHERE data_atualizacao=current_date) AS dated_today FROM checked GROUP BY days)x),\n 'missing_examples',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]') FROM (SELECT user_id,id_pagina,days,longest FROM checked WHERE id_pagina_badge IS NULL LIMIT 10)x),\n 'public_samples',(SELECT jsonb_agg(to_jsonb(x)) FROM (SELECT user_id,id_pagina,tag,longest,days,badge,image_path,data_atualizacao FROM candidates WHERE best=1 ORDER BY (data_atualizacao=current_date) DESC,days DESC,id_pagina LIMIT 4)x),\n 'user_100057',(SELECT jsonb_agg(jsonb_build_object('page',id_pagina,'longest',longest,'badge',badge,'present',id_pagina_badge IS NOT NULL,'values_valid',valid_values,'date',data_atualizacao)) FROM checked WHERE user_id=100057),\n 'run_28',(SELECT jsonb_build_object('status',status,'started_at_utc',started_at,'finished_at_utc',finished_at,'response',response_preview) FROM tb_cron_job_runs WHERE id_cron_job=28 ORDER BY id_cron_job_run DESC LIMIT 1)\n)::text AS payload\n")
 result["health"]=health()
finally:b.close()
result["temporary_stage_removed"]=not b.work.exists()
print(json.dumps(result,indent=2))
