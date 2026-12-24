from mov477 import *
def explain():
 out=cf(cfg({'q':[verifyq(True),updateq()]})+'''
 report={"plans":[]};
 for(cmd in cfg.q){
  plan=queryExecute("EXPLAIN (COSTS TRUE,FORMAT TEXT) "&cmd,{doc={value='[[41096,"5","M","M-36-41","[36,41)","[36,42)",[1,2,3]]]',cfsqltype="cf_sql_longvarchar"}},{datasource='runner_dba',timeout=10});
  a=[];for(line in plan)arrayAppend(a,line['QUERY PLAN']);
  arrayAppend(report.plans,a);
 }''')
 for arr in out['plans']:
  print('\n'.join(l[:194]for l in arr if not 'Filter:'in l and not 'Output' in l))
if __name__=='__main__':explain()
