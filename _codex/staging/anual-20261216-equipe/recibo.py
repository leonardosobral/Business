from comum import *
import time
def get():
 q=query("""SELECT jsonb_build_object('ready',to_regclass('estudo.fat_perfil_br_2026_20261216_audit'),'active',(SELECT count(*) FROM pg_locks WHERE locktype='advisory' AND classid=9282026 AND objid=1216),'etapa',(SELECT jsonb_agg(jsonb_build_array(state,extract(epoch from clock_timestamp()-xact_start),wait_event_type,left(regexp_replace(query,'[[:space:]]+',' ','g'),100))) FROM pg_stat_activity WHERE datname=current_database() AND pid IN (SELECT pid FROM pg_locks WHERE locktype='advisory' AND classid=9282026 AND objid=1216)))::text AS payload""");print(q,flush=True)
 if q['ready']:
  r=query("SELECT jsonb_build_object('data',loaded_at,'cutoff',cutoff,'periodos',periodos,'months',monthly_rows,'quality',quality,'status',status,'check',checked_at)::text AS payload FROM estudo.fat_perfil_br_2026_20261216_audit")
  write('recibo',r);print(str(r)[:2500],flush=True)
  assert r['status']=='ready_for_review'
  assert len(r['months'])==12
  for row in r['periodos']:
   if row['fim'].endswith('12-31'):continue
   y=row['ano']
   control=[m for m in read('frozen')['rows'] if m['ano']==y]
   print('Diferença',y,{k:row[k]-sum(m[v] for m in control) for k,v in [('cadastradas','cadastradas'),('com_coleta','coletadas'),('com_concluintes','com_conclusoes'),('participacoes','participacoes')]})
  print('Totais mensais conferem', [m['rows'] for m in r['months']]==[m['participacoes'] for m in read('frozen')['rows'][12:]])
  return True
 if not q['active']:raise RuntimeError('Carga parou sem recibo.')
 return False
if __name__=='__main__':
 for i in range(int(sys.argv[1]) if len(sys.argv)>1 else 1):
  if get():break
  if i+1<int(sys.argv[1]):time.sleep(18)
 else:sys.exit(1)
