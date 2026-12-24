from comum import *
sql=(B/'_codex/sql/2026-12-16_preparar_estudo_anual.sql').read_text()
assert digest(sql.encode())=='eec314a46466d462ccc6f6aaa9d98b71ecd99a94f98b27679b4de7ace3e88e40'
title='2026 — Arquivo · janeiro a setembro'
notice="""# Arquivo do ciclo de janeiro a setembro de 2026

A distribuição deste recorte terminou em dezembro. Use [Fechamento anual](https://business.roadrunners.run/estudo/?caderno=6&secao=69) para a carga e a conferência do ano e [Central de lançamento](https://business.roadrunners.run/estudos/lancamento/) para o cronograma e a parceria. A consulta anterior e suas revisões continuam no histórico. A publicação 42 e a execução 351 permanecem como referência da leitura já concedida no Business. Nenhuma dessas saídas representa o ano fechado."""
note="""## Anual 2026 · carga de conferência até 16/12

**Script de infraestrutura.** Guardado para revisão e reprodução no DataGrip. O executor do notebook aceita apenas consultas de leitura. O arquivo 2026-12-16_preparar_estudo_anual.sql deriva da célula 458, revisão 1. A execução integral em uma conexão nova cria no schema estudo versões separadas da fato 2026, das edições dos dois anos, das views de apoio e do registro de conferência. Não altera as fontes em uso. O calendário é congelado com o marcador na_janela para comparar o mesmo período até 16 de dezembro. Dimensões e complementos operacionais das views podem mudar.

[Conferir os totais](https://business.roadrunners.run/estudo/anual/carga.cfm) com a execução 360 na seção 69. Se a coleta mudar entre as leituras, investigar as diferenças. Para fechar o ano, gerar outra versão com data final de 31/12, após rever a rotina do DBA e as regras de classificação. A carga não publica o estudo."""
code=config(dict(sql=sql,note=note,notice=notice,title=title,actor=139))+'''transaction {
 guard=queryExecute("SELECT notebook_id FROM estudo.notebooks WHERE notebook_id IN(63,64) AND caderno_id=6 AND version=1 AND NOT archived ORDER BY notebook_id FOR UPDATE",{},{datasource="runner_dba"});
 sourceCheck=queryExecute("SELECT id FROM estudo.notebook_cells WHERE version=1 AND NOT archived AND ((id=458 AND notebook_id=63 AND md5(content)='5f291c05131e805c1706d7d12b9cf11e') OR (id=416 AND notebook_id=64 AND md5(content)='3e38c4e78f638cb2626e4c3661e7da03')) FOR UPDATE",{},{datasource="runner_dba"});
 dup=queryExecute("SELECT id FROM estudo.notebook_cells WHERE notebook_id=63 AND content LIKE '%fat_perfil_br_2026_20261216_audit%'",{},{datasource="runner_dba"});
 if(guard.recordCount!=2 || sourceCheck.recordCount!=2 || dup.recordCount)throw(message="Revisar versões");
 svc=new estudo.includes.StudyNotebook().init();
 n=svc.createCell(63,'markdown','markdown',cfg.note,cfg.actor);
 s=svc.createCell(63,'code','sql',cfg.sql,cfg.actor);
 if(compare(s.content,cfg.sql))throw(message="SQL truncado");
 archiveSec=svc.saveNotebook(64,1,cfg.title,cfg.actor);
 archiveNotice=svc.saveCell(416,1,'markdown','markdown',cfg.notice,cfg.actor);
 report={"note":n.id,"cell":s.id,"digest":lcase(hash(s.content,'SHA-256','UTF-8')),"archive":archiveSec.version,"notice":archiveNotice.version};
}'''
r=cf(code);write('fontes',r);print(r)
