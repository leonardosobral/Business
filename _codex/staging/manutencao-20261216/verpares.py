from install import *
sql=(Q/'coincidencias-provas.sql').read_text().strip()
validate=cfg(dict(sql=sql))+'''
guard=new estudo.includes.SqlReadGuard();
safe=guard.validate(cfg.sql);
opts={datasource="runner_dba",timeout=41};
transaction isolation="repeatable_read" {
 queryExecute("SET TRANSACTION READ ONLY",{},opts);
 queryExecute("SET LOCAL ROLE estudo_reader",{},opts);
 queryExecute("SET LOCAL statement_timeout='39s'",{},opts);
 t=getTickCount();
 cfquery(name="q",datasource="runner_dba",timeout=42){writeOutput(preserveSingleQuotes(safe));}
 rows=[];
 for(rec in q){if(arrayLen(rows)<10)arrayAppend(rows,[rec.evento_a,rec.evento_b,rec.total_a,rec.total_b,rec.coincidencias,rec.pct_da_menor]);}
 report={"n":q.recordcount,"ms":getTickCount()-t,"rows":rows};
}'''
if __name__=='__main__':
 r=cf(validate);print(r,flush=True)
 (W/'pares01.json').write_text(json.dumps(r))
