from ops import *
def check(slug,live):
 sql=(Q/(slug+'.sql')).read_text().strip()
 body=config({'sql':sql})
 body+="""
 sql=new estudo.includes.SqlReadGuard().validate(cfg.sql);
 report={"valid":len(sql)};
 """
 if live:
  body+="""
 transaction isolation="repeatable_read" {
  opts={datasource="runner_dba",timeout=49};
  queryExecute("SET TRANSACTION READ ONLY",{},opts);
  queryExecute("SET LOCAL ROLE estudo_reader",{},opts);
  queryExecute("SET LOCAL search_path=pg_catalog,public",{},opts);
  queryExecute("SET LOCAL statement_timeout='45s'",{},opts);
  queryExecute("SET LOCAL lock_timeout='2s'",{},opts);
  check=queryExecute("SELECT pg_try_advisory_xact_lock(9282026,11) AS ok",{},opts);
  if(!check.ok[1])throw(message="Aguardar o notebook.");
  start=getTickCount();
  sql="WITH t AS MATERIALIZED (" & sql & chr(10) & ") SELECT jsonb_build_object('size',sum(octet_length(row_to_json(t)::text)),'max',max(octet_length(row_to_json(t)::text)),'lotes',count(*),'totais',(SELECT jsonb_agg(to_jsonb(q) ORDER BY codigo) FROM (SELECT codigo,min(total) n,min(impacto) impacto,sum(jsonb_array_length(itens)) linhas FROM t GROUP BY codigo) q))::text AS payload FROM t";
  cfquery(name="dados",datasource="runner_dba",timeout=49){writeOutput(preserveSingleQuotes(sql));}
  report=deserializeJSON(dados.payload[1]);
  report["ms"]=getTickCount()-start;
 }
 """
 o=cf(body)
 if live:(W/('test-'+slug+'.json')).write_text(json.dumps(o,indent=2))
 print(slug,o,flush=True)
if __name__=='__main__':
 for name in (sys.argv[2:] or json.loads((Q/'manifest.json').read_text())):
  try:check(name,sys.argv[1]=='run')
  except Exception as e: print(name,str(e)[-830:],flush=True)
