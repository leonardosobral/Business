from install import *
from comum import query
f=W/'impacto04.json'
if not f.exists():
 p=Q/'impacto-duplicidades.sql'
 expected=json.loads((W/'ensaio04-impacto-duplicidades.json').read_text())['rows']
 assert len(expected)==13 and expected[0]['conclusoes_revisadas']==6861936
 res=cf(cfg(dict(txt=p.read_text().strip(),expected=expected))+'''
 svc=new estudo.includes.StudyNotebook().init();
 g=new estudo.includes.SqlReadGuard();g.validate(cfg.txt);
 opts={datasource="runner_dba"};
 transaction {
  old=queryExecute("SELECT id FROM estudo.notebook_cells c WHERE id=482 AND version=1 AND notebook_id=70 AND NOT archived AND md5(content)='615d0cc885903c851e5893be08575436' AND (SELECT max(id) FROM estudo.notebook_runs WHERE cell_id=c.id)=394 AND EXISTS(SELECT FROM public.tb_usuarios WHERE id=139 AND is_admin IS TRUE) FOR UPDATE",{},opts);
  if(old.recordCount!=1)throw(message="Revisão concorrente.");
  rec=svc.saveCell(482,1,'code','sql',cfg.txt,139);
  if(rec.version!=2 || compare(rec.content,cfg.txt)!=0)throw(message="Rever conteúdo.");
 }
 r=svc.execute(482,2,cfg.txt,139);
 if(r.status!='ok' || r.row_count!=13 || r.truncated)throw(message="Revisar "&r.id&" "&r.error_message);
 rows=deserializeJSON(r.result_json).rows;
 for(j=1;j<=13;j++)for(k in cfg.expected[j])if(rows[j][k]!=cfg.expected[j][k])throw(message="Conferência mensal divergente.");
 fr=svc.freeze(r.id,'Anual · Inativos e cópias sem desconto duplo','Até 16/12. Mês 0 é o total. O campo copias_ja_inativas é subconjunto de por_inatividade.',139);
 report={"id":r.id,"cell":r.cell_id,"v":r.cell_version,"frozen":fr.frozen};
 ''')
 print(res,flush=True);f.write_text(json.dumps(res))
f=W/'fonte04.json'
if not f.exists():
 src=W.parent/'anual-20261216-carga'/'2026-12-16_preparar_estudo_anual_r2.sql'
 assert digest(src.read_bytes())=='a5733a6dc03f739615c21f94e182c79aa054e4d7c08213e003ea8b85d24be510'
 note="""## 16/12 · Revisão r2 · apenas provas ativas

**Script de infraestrutura para DataGrip.** O executor do notebook aceita apenas leitura. Abra uma conexão nova, sem transação pendente, e execute o arquivo inteiro. Os objetos da primeira carga continuam disponíveis. Esta revisão cria outros seis objetos no schema estudo e o recibo identifica os descontos. Nenhuma troca de fonte pública.

O calendário dos dois anos e a tabela fato de 2026 exigem evento ativo. A [seção de manutenção](/estudo/?caderno=6&secao=70) detalha os pares nas células 480 e 481. A revisão lê os dois lados, aplica a decisão congelada na execução 393 e impede a contagem dupla da cópia já inativa. Se a origem tiver mudado, conferir a revisão antes de prosseguir. A [conferência anual](/estudo/anual/carga.cfm) compara o recibo da r2 com as execuções 406 e 407. Não usar o corte parcial para fechar dezembro."""
 res=cf(cfg(dict(note=note,sql=src.read_text()))+'''
 svc=new estudo.includes.StudyNotebook().init();
 transaction {
  opts={datasource="runner_dba"};
  gate=queryExecute("SELECT notebook_id FROM estudo.notebooks n WHERE n.notebook_id=63 AND n.caderno_id=6 AND NOT archived AND (SELECT count(*) FROM estudo.notebook_cells WHERE notebook_id=63 AND NOT archived)=16 AND EXISTS(SELECT FROM public.tb_usuarios WHERE id=139 AND is_admin IS TRUE) AND NOT EXISTS (SELECT FROM estudo.notebook_cells WHERE notebook_id=63 AND content LIKE '%20261216_r2_audit%') FOR UPDATE",{},opts);
  old=queryExecute("SELECT id FROM estudo.notebook_cells WHERE version=1 AND NOT archived AND ((id=458 AND md5(content)='5f291c05131e805c1706d7d12b9cf11e') OR (id=462 AND md5(content)='a7b2d39d2e356a4b1823e3f5d661ce29') OR (id=481 AND md5(content)='fd2a526a2b83f6c7c38696ab43a53653')) FOR SHARE",{},opts);
  if(gate.recordCount!=1 || old.recordCount!=3)throw(message="Conferir revisão de origem.");
  note=svc.createCell(63,'markdown','markdown',cfg.note,139);
  src=svc.createCell(63,'code','sql',cfg.sql,139);
  if(compare(src.content,cfg.sql)!=0 || compare(note.content,cfg.note)!=0)throw(message="Conteúdo divergente.");
  report={"cell":src.id,"note":note.id,"sha":lcase(hash(src.content,'SHA-256','UTF-8'))};
 }''')
 print(res,flush=True);f.write_text(json.dumps(res))
