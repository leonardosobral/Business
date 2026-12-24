from diagnostico import *
def validar():
 v=cf(cfg(dict(s=construir()))+"""
 safe=new estudo.includes.SqlReadGuard().validate(cfg.s);
 opts={datasource="runner_dba",timeout=50};
 transaction isolation="repeatable_read" {
  queryExecute("SET TRANSACTION READ ONLY",{},opts);
  queryExecute("SET LOCAL ROLE estudo_reader",{},opts);
  queryExecute("SET LOCAL statement_timeout='45s'",{},opts);
  sql="SELECT count(*) AS n,sum(alertas) tot, sum(com_nascimento) nasc, sum(na_ultima_idade) topi, sum(outras_divergencias) fora, sum(grupos) gr, sum(octet_length(row_to_json(f)::text)) tam, max(octet_length(row_to_json(f)::text)) maior FROM ("&safe&") f";
  cfquery(name="q",datasource="runner_dba",timeout=50){writeOutput(preserveSingleQuotes(sql));}
  report={"n":q.n[1],"total":q.tot[1],"nasc":q.nasc[1],"grupos":q.gr[1],"ultimo":q.topi[1],"fora":q.fora[1],"size":q.tam[1],"max":q.maior[1]};
 }""")
 print(v,flush=True)
 assert v['n']<=1000 and v['size']<4900000 and v['max']<800000 and v['total']==187280 and v['nasc']==57046 and v['grupos']==8365 and v['ultimo']==8539 and v['fora']==94
 salvar('validado',v)
if __name__=='__main__':validar()
