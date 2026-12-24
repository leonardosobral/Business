from comum import *
assert not (W/'run-pendencias.json').exists()
sql=(W/'pendencias.sql').read_text()
code=config(dict(actor=139,sql=sql))+'''svc=new estudo.includes.StudyNotebook().init();
validator=new estudo.includes.SqlReadGuard();validator.validate(cfg.sql);
transaction {
 guard=queryExecute("SELECT notebook_id FROM estudo.notebooks WHERE notebook_id=69 AND caderno_id=6 AND version=1 AND NOT archived FOR UPDATE",{},{datasource="runner_dba"});
 n=queryExecute("SELECT count(*) AS total FROM estudo.notebook_cells WHERE notebook_id=69 AND NOT archived",{},{datasource="runner_dba"});
 if(!guard.recordCount || n.total[1]!=6)throw(message="Revisar versão ou duplicação.");
 cell=svc.createCell(69,"code","sql",cfg.sql,cfg.actor);
}
execution=svc.execute(cell.id,1,cfg.sql,cfg.actor);
if(execution.status!='ok' || execution.truncated || execution.row_count<420 || execution.row_count>435)throw(message="Revisar tamanho da lista ou erro. "&execution.error_message);
rows=deserializeJSON(execution.result_json).rows;
times=0;loc=0;nl=0;nt=0;
for(row in rows){times+=row.tempo_zero;loc+=row.sem_localidade;if(row.tempo_zero>0)nt++;if(row.sem_localidade>0)nl++;}
if(loc!=241163 || times!=86 || nt!=15 || nl!=420)throw(message="Divergência. Ver execução 362.");
result=svc.freeze(execution.id,"Anual · provas para revisar na geografia e no ritmo","16/12. Exportar CSV para conferência de localidade e tempo zero. As provas podem ter as duas ocorrências. Não retirar essas participações do panorama.",cfg.actor);
report={"id":result.id,"cell":cell.id,"rows":result.row_count,"frozen":result.frozen,"provas_geo":nl,"provas_tempo":nt};'''
obj=cf(code);print(obj);write('run-pendencias',obj)
