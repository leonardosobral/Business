from comum import *
from notebook import check
folder=W.parent/'anual-20261216-carga'
paired=json.loads((folder/'pareamento-20261216.json').read_text())
note="""## 16/12 · Conferência da carga física e comparação das mesmas provas

Carga concluída pelo DataGrip. O script integral está na célula 462 da [seção 63](https://business.roadrunners.run/estudo/?caderno=6&secao=63). Esta base de trabalho usa o corte por data final de 01/01 até 16/12 nos dois anos. O resultado mais recente de 2026 é de uma prova em 13/12. Para o ano fechado, emitir uma nova versão depois das coletas de dezembro.

1. Calendário congelado. Conferir as 24 linhas com a execução 360. Coleta significa ao menos um resultado registrado e pode existir sem nenhuma conclusão válida.
2. Conferir a fato com as quantidades de cada prova e revisar tempos zerados e chaves de localidade sem correspondência. A população principal inclui essas participações. Cada indicador deve explicitar seu próprio filtro.
3. Mesmas provas. Mapa de pares calculado sobre o calendário anual das duas edições, com o mesmo método da execução 329. Uma prova por ano, prioridade para o vínculo cadastrado, excluindo o circuito como chave de edição. Quando não há vínculo utilizável, comparar o nome normalizado, a cidade, a UF e o tipo, com tolerância sazonal e conferência de ordinais. O SQL inclui o mapa dos IDs para reproduzir os volumes na tabela congelada. Regenerar o mapa a cada nova versão.

A variação entre edições é a diferença percentual das somas de conclusões. Os pares com as mesmas distâncias são um subconjunto. A cobertura da coleta pode mudar e uma pessoa pode ter concluído várias provas. Mantenha os indicadores internos até a revisão do ano completo."""
tasks=[('material',(W/'material.sql').read_text(),'Anual · calendário congelado e coletas até 16/12','Conferência com os 24 meses da execução 360. Dezembro parcial.',24),
 ('auditoria',(W/'auditoria.sql').read_text(),'Anual · controle por prova e chaves de localidade','Conferência da fato por prova. Rever chaves de localidade e tempos zero para os capítulos específicos.',1),
 ('pares',(folder/'pareamento-20261216.sql').read_text(),'Anual · mesmas provas de 2025 e 2026 até 16/12','Janela equivalente nos dois anos. Material interno, dezembro parcial. Usar novo mapa no fechamento.',1)]
def setup():
 code=config(dict(actor=139,note=note,sql=[i[1] for i in tasks]))+'''transaction {
  guard=queryExecute("SELECT notebook_id FROM estudo.notebooks WHERE notebook_id=69 AND caderno_id=6 AND version=1 AND NOT archived FOR UPDATE",{},{datasource="runner_dba"});
  n=queryExecute("SELECT count(*) AS total FROM estudo.notebook_cells WHERE notebook_id=69 AND NOT archived",{},{datasource="runner_dba"});
  q=queryExecute("SELECT id FROM estudo.notebook_cells WHERE id=462 AND version=1 AND NOT archived AND encode(sha256(convert_to(content,'UTF8')),'hex')='eec314a46466d462ccc6f6aaa9d98b71ecd99a94f98b27679b4de7ace3e88e40' FOR SHARE",{},{datasource="runner_dba"});
  if(!q.recordCount || !guard.recordCount || n.total[1]!=2)throw(message="Alguma mudança no notebook. Conferir.");
  svc=new estudo.includes.StudyNotebook().init();
  valid=new estudo.includes.SqlReadGuard();
  for(statement in cfg.sql){valid.validate(statement);}
  noteCell=svc.createCell(69,"markdown","markdown",cfg.note,cfg.actor);
  ids=[];
  for(statement in cfg.sql){cell=svc.createCell(69,"code","sql",statement,cfg.actor);arrayAppend(ids,cell.id);}
  report={"note":noteCell.id,"cells":ids};
 }'''
 obj=cf(code);write('secoes',obj);print(obj,flush=True)
if not (W/'secoes.json').exists():setup()
for (name,sql,title,comment,count),cell in zip(tasks,read('secoes')['cells'],strict=True):
 if (W/('run-'+name+'.json')).exists():continue
 code=config(dict(sql=sql,actor=139,cell=cell,count=count,title=title,note=comment,expected=read('frozen')['rows'] if name=='material' else [],pairs=paired['coorte_pareada']))+'''svc=new estudo.includes.StudyNotebook().init();
 checkRuns=queryExecute("SELECT id FROM estudo.notebook_runs WHERE cell_id=CAST(:id AS bigint) AND (frozen OR status='running')",{id=cfg.cell},{datasource="runner_dba"});
 if(checkRuns.recordCount)throw(message="Já processado.");
 execution=svc.execute(cfg.cell,1,cfg.sql,cfg.actor);
 if(execution.status!='ok' || execution.truncated || execution.row_count!=cfg.count)throw(message="Controle incompleto. "&execution.error_message);
 data=deserializeJSON(execution.result_json);
 if(cfg.count==24){
  for(i=1;i<=24;i++)for(k in cfg.expected[i])if(compare(toString(cfg.expected[i][k]),toString(data.rows[i][k])))throw(message="Divergência mensal em "&k);
 }else if(structKeyExists(data.rows[1],'divergencias')){
  if(data.rows[1].divergencias!=0 || data.rows[1].participacoes!=6876963 || data.rows[1].provas!=7981)throw(message="Conferir provas.");
 }else{
  info=data.rows[1].payload.coorte_pareada;
  if(info.pares!=cfg.pairs.pares || info.concluintes_2025!=cfg.pairs.concluintes_2025 || info.concluintes_2026!=cfg.pairs.concluintes_2026)throw(message="Conferir metodologia.");
 }
 result=svc.freeze(execution.id,cfg.title,cfg.note,cfg.actor);
 report={"id":result.id,"frozen":result.frozen,"cell":cfg.cell,"rows":data.rows};'''
 data=cf(code);write('run-'+name,data);print(name,cell,data['id'],data['frozen'],str(data['rows'][0])[:370],flush=True)
