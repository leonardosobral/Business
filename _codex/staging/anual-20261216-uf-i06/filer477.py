from fila477 import *
q=buildfila(int(le('aux')['id'])).strip()
namefile=Q/'revisao-faixas-apos-477.sql'
def trial():
 # testar em perfil só de leitura e validar retorno de forma agregada
 body=cfg(dict(sql=q))+"""
 svc=new estudo.includes.SqlReadGuard();
 safe=svc.validate(cfg.sql);
 opts={datasource='runner_dba',timeout=45};
 transaction isolation='repeatable_read'{
  queryExecute('SET TRANSACTION READ ONLY',{},opts);
  queryExecute('SET LOCAL ROLE estudo_reader',{},opts);
  queryExecute('SET LOCAL search_path=pg_catalog,public',{},opts);
  queryExecute("SET LOCAL statement_timeout='40s'",{},opts);
  cmd='SELECT motivo,sum(conclusoes) n,sum(sem_nascimento) sn,sum(no_teto) teto,sum(jsonb_array_length(itens)) gr FROM ('&safe&') x GROUP BY motivo';
  cfquery(name="rows",datasource="runner_dba",timeout=44){writeOutput(preserveSingleQuotes(cmd));}
  dados=[];for(row in rows)arrayAppend(dados,{"motivo":row.motivo,"n":row.n,"sn":row.sn,"teto":row.teto,"gr":row.gr});
  report={"dados":dados};
 }"""
 r=cf(body)
 print(r)
 assert sum(t['n']for t in r['dados'])==7669 and sum(t['sn']for t in r['dados'])==6088 and sum(t['teto']for t in r['dados'])==198
 salv('teste_revisao',r)
if __name__=='__main__':trial()
