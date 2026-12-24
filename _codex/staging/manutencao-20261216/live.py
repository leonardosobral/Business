from ops import *
body='''
 mntSvc=new estudo.includes.StudyMaintenance();
 t=getTickCount();
 info=mntSvc.summary();
 latency=getTickCount()-t;
 if(!info.complete || info.ready || info.blocked!=11 || arrayLen(info.checks)!=9)throw(message='Indicadores inconsistentes.');
 refused=false;
 try{mntSvc.requireClear();}catch(StudyAccess.Validation err){refused=true;}
 if(!refused)throw(message='Regra de bloqueio não aplicada.');
 reader=new estudo.includes.StudyNotebook().init();
 obj=reader.getNotebook(70);
 if(obj.source_key!='bqc-manutencao-2026' || arrayLen(obj.cells)!=11)throw(message='Contrato do caderno.');
 totals=0;out=[];
 for(test in info.checks){
    r=reader.getRun(test.id);
    if(!r.frozen || !test.valid || !isJson(r.result_json))throw(message="Falha de leitura.");
    d=deserializeJSON(r.result_json);
    if(arrayLen(d.rows)!=r.row_count || obj.cells[test.cell_order].id!=r.cell_id || compare(trim(obj.cells[test.cell_order].content),r.sql_text)!=0)throw(message="Erro nos lotes.");
    totals+=arrayLen(test.rows);
    arrayAppend(out,{"id":r.id,"lotes":r.row_count});
 }
 report={"latency":latency,"controls":totals,"checks":out,"blocked":info.blocked,"refused":refused};
'''
result=cf(body);print(result)
(W/'live.json').write_text(json.dumps(result,indent=2))
