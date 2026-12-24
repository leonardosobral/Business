from install import *
sql=(B/'_codex/sql/2026-12-16_anual_saida_idades.sql').read_text().strip()
validate="""
 safe=new estudo.includes.SqlReadGuard().validate(cfg.sql);
 opts={datasource="runner_dba",timeout=30};
 transaction isolation="repeatable_read" {
  queryExecute("SET TRANSACTION READ ONLY",{},opts);
  queryExecute("SET LOCAL ROLE estudo_reader",{},opts);
  qry="SELECT payload::text AS doc FROM (" & safe & chr(10) & ") annual_source";
  cfquery(name="test",datasource="runner_dba",timeout=30){writeOutput(preserveSingleQuotes(qry));}
  if(test.recordCount!=1 || !isJSON(test.doc[1]))throw(message='Conferir versão do caderno.');
  packed=deserializeJSON(test.doc[1]);
  n=0;
  for(rec in packed.comparacoes){if(reFind("^(qualidade_|cobertura_)?idades_(geral|F|M)$",rec.serie)){n=n+1;}}
  if(n!=42 || packed.meta.idades_anual.execucao!=378 || packed.meta.ano!=2026 || packed.meta.edicao_trabalho.edicao!='anual-2026')throw(message='Conferir as idades.');
  report={"ages":n,"size":len(test.doc[1]),"series":arrayLen(packed.series),"comparacoes":arrayLen(packed.comparacoes)};
 }
"""
r=cf(cfg(dict(sql=sql))+validate);print(r,flush=True)
if sys.argv[1]=='validate':sys.exit(0)
assert sys.argv[1]=='switch' and not (W/'annual-after.json').exists() and (W/'ages-verify.json').exists()
switch="""
 opts={datasource="runner_dba"};
 svc=new estudo.includes.StudyNotebook().init();
 g=new estudo.includes.SqlReadGuard();g.validate(cfg.sql);
 transaction {
  before=queryExecute("SELECT c.version FROM estudo.notebook_cells c WHERE c.id=418 AND c.source_key='bqc-2026-anual-output' AND c.notebook_id=65 AND NOT c.archived AND version=3 AND md5(c.content)='331f6762ede00282c9672d1423a11a74' AND (SELECT max(id) FROM estudo.notebook_runs WHERE cell_id=418)=353 AND EXISTS(SELECT 1 FROM public.tb_usuarios WHERE id=139 AND is_admin IS TRUE) AND EXISTS(SELECT 1 FROM estudo.notebook_cells WHERE id=479 AND version=1 AND NOT archived) FOR UPDATE",{},opts);
  if(before.recordCount!=1)throw(message="Revisão alterada, confira a célula anual.");
  saved=svc.saveCell(418,3,"code","sql",cfg.sql,139);
  if(saved.version!=4 || compare(saved.content,cfg.sql)!=0)throw(message='Conferir conteúdo.');
 }
 r=svc.execute(418,4,saved.content,139);
 if(r.status!='ok' || r.row_count!=1 || r.truncated)throw(message='Conferir nova execução. '&r.error_message);
 d=deserializeJSON(r.result_json).rows[1].payload;
 if(d.meta.idades_anual.execucao!=378 || d.meta.ano!=2026 || arrayLen(d.comparacoes)!=cfg.comparacoes || arrayLen(d.series)!=cfg.series)throw(message='Contrato divergente.');
 frozen=svc.freeze(r.id,'Anual 2026 · Idades por década · 16/12','Rascunho interno. Somente idades foram renovadas. As demais seções conservam seus cortes históricos.',139);
 reader=new estudo.includes.StudyEditions().annual();
 if(reader.run_id!=r.id || reader.cell_version!=4)throw(message='Conferir leitor.');
 report={"id":r.id,"version":r.cell_version,"ms":r.duration_ms,"frozen":frozen.frozen};
"""
result=cf(cfg(dict(sql=sql,**r))+switch);print(result);(W/'annual-after.json').write_text(json.dumps(result))
