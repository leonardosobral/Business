from comum import *
checks="""SELECT jsonb_build_object('products',(select jsonb_agg(jsonb_build_array(codigo,status,publicacao_id)) from estudo.produtos),'campaigns',(select jsonb_agg(jsonb_build_array(codigo,status,version,beneficio_percentual,beneficio_produto_id,produto_id)) from estudo.campanhas),'acessos',(select count(*) from estudo.acessos where status='ACTIVE'),'beneficios',(select count(*) from estudo.beneficios where status='ELIGIBLE'),'vouchers',(select count(*) from estudo.vouchers),'emitidos',(select count(*) from estudo.vouchers v join estudo.campanhas c on c.id=v.campanha_id where c.codigo='abraceo-anual-2026'))::text AS payload"""
sql="""WITH annual AS (SELECT id FROM estudo.produtos WHERE codigo='anual-2026' AND tipo='ANUAL' AND ano=2026 AND status='DRAFT' AND publicacao_id IS NULL FOR SHARE),
preview AS (INSERT INTO estudo.produtos(codigo,titulo,tipo,ano,periodo_inicio,periodo_fim,status)
 SELECT 'previa-anual-2026','Brasil que Corre Provas · Destaques públicos do anual 2026','PREVIA',2026,'2026-01-01','2026-12-31','DRAFT' FROM annual RETURNING id),
partner AS (INSERT INTO estudo.campanhas(codigo,titulo,produto_id,status,beneficio_percentual,beneficio_produto_id,atualizado_por)
 SELECT 'abraceo-anual-2026','ABRACEO · Prévia pública antecipada do anual 2026',preview.id,'DRAFT',50,annual.id,139 FROM preview,annual RETURNING id,codigo,version,status),
previous AS (UPDATE estudo.campanhas c SET status='PAUSED',version=version+1,atualizado_em=clock_timestamp(),atualizado_por=139
 FROM estudo.produtos p WHERE c.produto_id=p.id AND p.codigo='previa-2026-q3' AND p.publicacao_id=42 AND c.codigo IN ('piloto','abraceo-primeiro-acesso') AND c.status='ACTIVE' AND c.version=2 AND EXISTS(SELECT 1 FROM partner)
 RETURNING c.id,c.codigo,c.version,c.status),
logged AS (INSERT INTO estudo.auditoria_comercial(ator_id,acao,entidade,entidade_id,detalhes)
 SELECT 139,'CAMPAIGN_STATUS','campaign',id,jsonb_build_object('status',status,'version',version,'note','Encerramento da distribuição trimestral. Benefícios existentes preservados. Nova prévia anual independente, sem emissão de convites.','campaign',codigo)
 FROM (SELECT * FROM previous UNION ALL SELECT * FROM partner) t RETURNING entidade_id)
 SELECT count(*) AS total FROM logged"""
if not (W/'comercial.json').exists():
 old=query(checks);print(old)
 assert len(old['products'])==2 and old['vouchers']==96 and old['acessos']==1 and old['beneficios']==1
 code="""transaction {
 q=queryExecute("SELECT id FROM public.tb_usuarios WHERE id=139 AND is_admin IS TRUE FOR SHARE",{},{datasource="runner_dba"});
 if(!q.recordCount)throw(message='Revisar administrador.');
 """+lib['HELPERS'].split('def raw_query')[0][:0]+"""
 cfquery(name='q',datasource='runner_dba',timeout=10){writeOutput(toString(binaryDecode('"""+base64.b64encode(sql.encode()).decode()+"""','base64'),'utf-8'));}
 if(q.total[1]!=3)throw(message='Estado divergente. Cancelar.');
 report={"saved":q.total[1]};
 }"""
 print(cf(code));new=query(checks);write('comercial',{'before':old,'after':new});print(new)
 assert old['acessos']==new['acessos'] and old['beneficios']==new['beneficios'] and new['emitidos']==0
