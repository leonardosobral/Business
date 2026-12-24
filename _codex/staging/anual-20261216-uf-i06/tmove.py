from tbase import *
pre=loadt('pre')
validate(pre)
assert loadt('contagem_1')['totais']==[[37644,1559]]
lock=["SELECT "+key+" FROM public."+t+" WHERE "+where(t)+" ORDER BY 1 FOR UPDATE NOWAIT" for t,(key,n,cols)in tables.items()]
def moves(undo=False):
 a,b=(33084,37644)if undo else(37644,33084)
 typ='NULL' if undo else 'p.tipo_corrida'
 pack=[]
 for t in ['tb_resultados','tb_resultados_temp','tb_resultados_processa','tb_resultados_resumo','tb_resultados_resumo_2025','tb_evento_corridas_audits']:
  key,n,cols=tables[t]
  sets="id_evento='"+str(b)+"'"
  wh="r.id_evento='"+str(a)+"'"
  source=''
  if 'tipo_corrida'in cols:
   source=" FROM public.tb_evento_corridas_percursos p"
   wh+=" AND p.id_evento=33084 AND p.percurso_evento=r.percurso AND p.tipo_corrida='rua' AND p.unidade_de_medida='km' AND "+("r.tipo_corrida='rua'"if undo else "r.tipo_corrida IS NULL")
   sets+=",tipo_corrida="+typ
  elif t=='tb_evento_corridas_audits':wh+=" AND r.source='temp' AND r.status='PENDENTE' AND r.total_resultados_analisados=0 AND r.total_resultados_gravados=0"
  else:
   wh+=" AND md5(r.chave_processamento::text)='f6c5f1ba02090a2cd57fa478a15aaa2e'"
   if t=='tb_resultados':wh+=" AND r.id_resultado BETWEEN 32568528 AND 32570086 AND r.status_final=0 AND r.id_usuario IS NULL AND r.homologado AND r.concluinte"
   if t=='tb_resultados_processa':sets+=",cod_evento='"+str(b)+"'";wh+=" AND r.cod_evento='"+str(a)+"' AND NOT r.erro_execucao"
  pack.append(dict(t=t,n=n,s="UPDATE public."+t+" r SET "+sets+source+" WHERE "+wh+" RETURNING 1 AS ok"))
 fields="url_resultado=current_setting('rrm.url37644'),obs_resultado='Crawler',resultado_completo=true" if undo else "url_resultado=NULL,obs_resultado=NULL,resultado_completo=false"
 cond="url_resultado IS NULL AND obs_resultado IS NULL AND NOT resultado_completo" if undo else "url_resultado=current_setting('rrm.url37644') AND obs_resultado='Crawler' AND resultado_completo"
 pack.append(dict(t="tb_evento_corridas",n=1,s="UPDATE public.tb_evento_corridas SET "+fields+" WHERE id_evento=37644 AND data_final=DATE '2026-02-08' AND estado='BA' AND ativo AND "+cond+" RETURNING 1 AS ok"))
 return pack
def cfbody(sim):
  # full comparison is done in PostgreSQL. No athlete data leaves the server.
  front="WITH checks AS ("+sigsql()+") SELECT payload, CASE WHEN payload::jsonb="+lit(json.dumps(pre,ensure_ascii=False))+"::jsonb THEN 1 ELSE 0 END as igual FROM checks"
  after={**pre,'v':[pre['v'][0],[37644,True,True,False,None,True,'BA','2026-02-08']],'aud':[[33084]+pre['aud'][0][1:]],'res':[[33084,'rua',1559]]*3}
  after['hashes']={t:[row[0],None,row[2],row[3] if t.startswith('tb_evento_corridas')and t!='tb_evento_corridas_audits' else row[0]]for t,row in pre['hashes'].items()}
  if sim:
   normalized="SELECT (v-'hashes')||jsonb_build_object('hashes',(select jsonb_object_agg(key,jsonb_build_array(value->0,null,value->2,value->3)) from jsonb_each(v->'hashes'))) FROM (select payload::jsonb as v)q"
   end="WITH checks AS ("+sigsql()+") SELECT payload, CASE WHEN ("+normalized+")="+lit(json.dumps(after,ensure_ascii=False))+"::jsonb THEN 1 ELSE 0 END AS igual FROM checks"
  else:
   target=loadt('piloto')['after']
   validate(target,True)
   end="WITH checks AS ("+sigsql()+") SELECT payload, CASE WHEN payload::jsonb="+lit(json.dumps(target,ensure_ascii=False))+"::jsonb THEN 1 ELSE 0 END AS igual FROM checks"
  init="SELECT set_config('rrm.url37644',url_resultado,true) IS NOT NULL as guardado FROM public.tb_evento_corridas WHERE id_evento=37644"
  return cfg(dict(locks=lock,init=init,before=front,end=end,sim=sim,move=moves(),undo=moves(True)))+"""
 transaction isolation="repeatable_read" {
   opts={datasource="runner_dba",timeout=22};
   queryExecute("SET LOCAL lock_timeout='1600ms'",{},opts);
   queryExecute("SET LOCAL statement_timeout='20s'",{},opts);
   for(cmd in cfg.locks){
     cfquery(name="locked",datasource="runner_dba",timeout=20){writeOutput(preserveSingleQuotes(cmd));}
   }
   cfquery(name="initial",datasource="runner_dba",timeout=20){writeOutput(preserveSingleQuotes(cfg.before));}
   if(initial.recordCount!=1 || initial.igual[1]!=1)throw(message="Base mudou antes do início");
   cfquery(name="memorizar",datasource="runner_dba",timeout=20){writeOutput(preserveSingleQuotes(cfg.init));}
   if(memorizar.recordCount!=1 || !memorizar.guardado[1])throw(message="Rever fonte da corrida");
   gravadas={};
   for(item in cfg.move){
     cfquery(name="mudanca",datasource="runner_dba",timeout=20){writeOutput(preserveSingleQuotes(item.s));}
     if(mudanca.recordCount!=item.n)throw(message="Quantidade inesperada em "&item.t);
     gravadas[item.t]=mudanca.recordCount;
   }
   cfquery(name="apos",datasource="runner_dba",timeout=20){writeOutput(preserveSingleQuotes(cfg.end));}
   if(apos.recordCount!=1 || apos.igual[1]!=1)throw(message="Conferir assinaturas finais");
   report={"sim":cfg.sim,"afterPayload":apos.payload[1],"volumes":gravadas,"restored":false};
   if(cfg.sim){
    for(item in cfg.undo){
     cfquery(name="volta",datasource="runner_dba",timeout=20){writeOutput(preserveSingleQuotes(item.s));}
     if(volta.recordCount!=item.n)throw(message="Falha de reversão em "&item.t);
    }
    cfquery(name="fim",datasource="runner_dba",timeout=20){writeOutput(preserveSingleQuotes(cfg.before));}
    if(fim.recordCount!=1 || fim.igual[1]!=1)throw(message="Reversão divergente");
    report["restored"]=true;
    transactionRollback();
   }
 }"""
def recovery(post):
 validate(post,True)
 def guard(t):return "IF (SELECT payload::jsonb FROM ("+sigsql()+") s) IS DISTINCT FROM "+lit(json.dumps(t,ensure_ascii=False))+"::jsonb THEN RAISE EXCEPTION 'Revisar dependências e versão antes de reverter'; END IF;"
 return """-- Reversão 37644/33084. Revisar antes da execução. Por padrão desfaz o teste.
BEGIN;
SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;
SET LOCAL lock_timeout='2s';
"""+';\n'.join(lock)+""";
DO $est$
BEGIN
"""+guard(post)+"\nPERFORM set_config('rrm.url37644',@@ANTERIOR@@,true);\n"+'\n'.join(i['s'].split(' RETURNING')[0]+';'for i in moves(True))+'\n'+guard(pre)+'\nEND;\n$est$;\nROLLBACK;\n'
def remoteop(sim=True):
 proof=loadt('backup')
 if not sim:assert loadt('piloto')['restored'] and loadt('piloto')['sim'] and loadt('volta')==pre
 program="""import gzip
p=Path(payload['p'])
bak=p/'antes.json.gz'
assert (p.stat().st_mode&0o777)==0o700 and (bak.stat().st_mode&0o777)==0o600
assert hashlib.sha256(bak.read_bytes()).hexdigest()==payload['sha']
antes=json.loads(gzip.decompress(bak.read_bytes()))
assert antes['before']==payload['pre']
assert not (p/'confirmada.json').exists()
def write(n,t):
 f=p/n
 with f.open('x') as w:
  os.fchmod(w.fileno(),0o600);w.write(t);w.flush();os.fsync(w.fileno())
if not payload['sim']:
 url=next(e['url_resultado']for e in antes['rows']['tb_evento_corridas'] if e['id_evento']==37644)
 assert url.startswith('https://cloudngui.z15.web.core.windows.net/?idCorrida=CONSCIENCIA&')and '$est$' not in url
 s=payload['recovery'].replace('@@ANTERIOR@@',"'"+url.replace("'","''")+"'")
 if (p/'reverter-com-revisao.sql').exists():assert (p/'reverter-com-revisao.sql').read_text()==s
 else:write('reverter-com-revisao.sql',s)
res=bridge(ROOT,payload['body'])
res['after']=json.loads(res.pop('afterPayload'))
if not payload['sim']:write('confirmada.json',json.dumps(res))
print(json.dumps(res))"""
 r=remote(program,dict(p=p,sim=sim,sha=proof['sha'],pre=pre,recovery=None if sim else recovery(loadt('piloto')['after']),body=cfbody(sim)))
 savet('piloto' if sim else 'transferido',r)
 print('sim',sim,'reversao',r['restored'],r['volumes'],flush=True)
 validate(r['after'],True)
 v=go('volta' if sim else 'conferido',sigsql())
 if sim:assert v==pre
 else:assert v==r['after']
 print('Verificação independente OK',v['n'],v['res'])
if __name__=='__main__':
 if sys.argv[1]=='simular':remoteop(True)
 if sys.argv[1]=='transferir':remoteop(False)
