from comum import *
actor=139
def check(text):
 return cf(config({'sql':text})+'report={"valid":len(new estudo.includes.SqlReadGuard().validate(cfg.sql))};')
def create():
 sql=(W/'controle.sql').read_text()
 print(check(sql))
 title='2026 — Fechamento anual · carga e conferência'
 desc="""# Brasil que Corre Provas · anual de 2026

[Conferência da base](https://business.roadrunners.run/estudo/anual/carga.cfm) · [Central de lançamento](https://business.roadrunners.run/estudos/lancamento/) · [Montagem do leitor](https://business.roadrunners.run/estudo/?caderno=6&secao=65)

**16/12/2026 · Uso interno.** O ciclo de janeiro a setembro está encerrado. Os congelamentos antigos permanecem no histórico. O relatório comercial cobre janeiro a dezembro. Até 31/12 usamos um corte provisório, com uma janela equivalente em 2025.

## Conferência mensal
A consulta lê os dois anos no mesmo instante. Calendário inclui todos os eventos BR pela data final, inclusive inativos e cancelados. Coletadas têm ao menos uma linha de resultado. Os totais contam participações homologadas de concluintes com status final 0, conforme a carga do DBA adaptada na célula 458. Novas coletas alteram também os primeiros nove meses. A variação de volume pode refletir cobertura.

A tabela da próxima célula é uma fotografia agregada. Para a carga física, use a versão registrada na seção Fontes BI do DBA. Antes do lançamento, validar meses e IDs, recortes de inscrições, faixas Corrida no Ar, modalidades e distâncias de 42 km, reconciliar Floripa e recalcular pares em 2025/2026. Atualizar as fontes da seção anual antes de congelar a saída para o leitor. O corte de 16/12 não é elegível para divulgação como ano fechado.

## Distribuição
A versão simplificada terá apenas destaques percentuais revisados. A prévia será oferecida antecipadamente aos associados da ABRACEO se o acordo for aprovado, com 50% de desconto na compra do anual. O contrato tem acompanhamento próprio. A edição completa exige compra ou autorização editorial específica."""
 cells=[dict(kind='markdown',lang='markdown',content=desc),dict(kind='code',lang='sql',content=sql)]
 code=config(dict(actor=actor,title=title,cells=cells))+'''transaction {
   gate=queryExecute("SELECT id FROM estudo.cadernos WHERE id=6 AND merged_into IS NULL FOR UPDATE",{},{datasource="runner_dba"});
   old=queryExecute("SELECT id FROM estudo.notebook_cells WHERE id=458 AND NOT archived AND version=1 AND md5(content)='5f291c05131e805c1706d7d12b9cf11e' FOR SHARE",{},{datasource="runner_dba"});
   dup=queryExecute("SELECT notebook_id FROM estudo.notebooks WHERE caderno_id=6 AND (source_key='bqc-carga-anual-2026' OR notebook_title=:title)",{title=cfg.title},{datasource="runner_dba"});
   if(!gate.recordCount || !old.recordCount || dup.recordCount)throw(message="Conflito de versão ou seção existente.");
   svc=new estudo.includes.StudyNotebook().init();
   sec=svc.createNotebook(6,cfg.title,cfg.actor);
   queryExecute("UPDATE estudo.notebooks SET source_key='bqc-carga-anual-2026',call_order=(SELECT min(call_order)-1 FROM estudo.notebooks WHERE caderno_id=6) WHERE notebook_id=CAST(:id AS integer) AND caderno_id=6 AND source_key IS NULL",{id=sec.id},{datasource="runner_dba"});
   ids=[];
   for(item in cfg.cells){v=svc.createCell(sec.id,item.kind,item.lang,item.content,cfg.actor);arrayAppend(ids,v.id);}
   report={"section":sec.id,"note":ids[1],"control":ids[2]};
 }'''
 r=cf(code);write('section',r);print(r)
def freeze():
 r=read('section')
 assert not (W/'frozen.json').exists()
 sql=(W/'controle.sql').read_text()
 code=config(dict(actor=actor,cell=r['control'],sql=sql))+'''svc=new estudo.includes.StudyNotebook().init();
 before=queryExecute("SELECT id FROM estudo.notebook_runs WHERE cell_id=CAST(:id AS bigint) AND (frozen OR status='running')",{id=cfg.cell},{datasource="runner_dba"});
 if(before.recordCount)throw(message='Já executado, revisar.');
 execution=svc.execute(cfg.cell,1,cfg.sql,cfg.actor);
 if(execution.status!='ok' || execution.truncated || execution.row_count!=24)throw(message="Controle incompleto. "&execution.error_message);
 data=deserializeJSON(execution.result_json);
 for(j=1;j<=24;j++){
    line=data.rows[j];
    if(line.ano!=(j>12?2026:2025) || line.mes!=((j-1) mod 12)+1 || line.coletadas>line.cadastradas || line.com_conclusoes>line.coletadas || line.femininas>line.participacoes || line.participacoes<=0)throw(message='Revisar população.');
 }
 saved=svc.freeze(execution.id,"Anual 2026 · conferência mensal até 16/12","Uso interno. Janela de 01/01 a 16/12 em 2025 e 2026. Dezembro parcial. Não substitui a carga materializada e não libera a venda.",cfg.actor);
 report={"id":saved.id,"status":saved.status,"frozen":saved.frozen,"duration":saved.duration_ms,"rows":data.rows};'''
 a=cf(code);write('frozen',a);print(a['id'],a['status'],a['frozen'],a['duration'],a['rows'][-1])
if __name__=='__main__':
 if sys.argv[1]=='create':create()
 freeze()
