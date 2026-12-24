from install import *
def test(name):
 sql=(Q/(name+'.sql')).read_text().strip()
 body=cfg(dict(sql=sql))+'''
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
   for(rec in q)arrayAppend(rows,rec);
   report={"n":q.recordcount,"ms":getTickCount()-t,"rows":rows};
 }'''
 r=cf(body)
 print(name,r['n'],r['ms'])
 rows=[{k.lower():v for k,v in row.items()} for row in r['rows']]
 if name.startswith('decisoes'):
  print('exatas',[(x['evento_a'],x['retirar'] or x['motivo']) for x in rows if x['motivo']!='Sobreposição parcial'])
  print('pares',sum(x['retirar']>0 for x in rows),'impacto',sum(x['retirar'] for x in rows))
 else:print(rows[:2],rows[-1:])
 (W/(('ensaio04-' if name=='impacto-duplicidades' else 'ensaio03-')+name+'.json')).write_text(json.dumps(dict(ms=r['ms'],rows=rows),ensure_ascii=False,indent=2))
if __name__=='__main__':test(sys.argv[1])
