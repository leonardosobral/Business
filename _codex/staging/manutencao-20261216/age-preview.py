from ops import *
sql=Path(sys.argv[1]).read_text().strip()
print(cf(config(dict(sql=sql))+"""
safe=new estudo.includes.SqlReadGuard().validate(cfg.sql);
opts={datasource="runner_dba",timeout=48};
transaction isolation="repeatable_read" {
 queryExecute("SET TRANSACTION READ ONLY",{},opts);
 queryExecute("SET LOCAL ROLE estudo_reader",{},opts);
 queryExecute("SET LOCAL statement_timeout='45s'",{},opts);
 t=getTickCount();
 cfquery(name="test",datasource="runner_dba",timeout=48){writeOutput(preserveSingleQuotes(safe));}
 report={"rows":test.recordCount,"ms":getTickCount()-t,"values":deserializeJSON(test.payload[1])};
}
"""))
