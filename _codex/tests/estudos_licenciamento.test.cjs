// Banco descartável. Nenhuma configuração, dado ou evento de produção é usado aqui.
const {test} = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs'), path = require('node:path');
const read = f => fs.readFileSync(path.join(__dirname, f), 'utf8');
const base = read('../sql/2026-10-09_estudo_acesso_q3.sql');
const sql = read('../sql/2026-12-28_estudos_licencas.sql');
async function fixture(t){
  const {PGlite} = await import(process.env.BIBLIOTECA_PGLITE || '@electric-sql/pglite');
  const db = new PGlite();
  t.after(()=>db.close());
  await db.exec(`
    CREATE SCHEMA estudo;
    CREATE TABLE public.tb_usuarios(id serial PRIMARY KEY, name text, email text, is_admin boolean);
    CREATE TABLE public.tb_usuarios_gestao(id_usuario bigint PRIMARY KEY, ativo boolean, excluido boolean);
    CREATE TABLE public.tb_contas(id_conta bigint PRIMARY KEY, nome_conta text, status text);
    CREATE TABLE public.tb_conta_usuarios(id_conta_usuario bigint PRIMARY KEY, id_conta bigint, id_usuario bigint, status text, papel text);
    CREATE TABLE estudo.web_publicacoes(id bigint PRIMARY KEY, ano integer);
    INSERT INTO public.tb_usuarios SELECT id,'Usuário '||id,'p'||id||'@example.org',id=1 FROM generate_series(1,9) id;
    INSERT INTO public.tb_contas VALUES(10,'Equipe A','ATIVA'),(11,'Equipe B','ATIVA');
    INSERT INTO public.tb_conta_usuarios VALUES(11,10,3,'ATIVO','OWNER'),(12,10,4,'ATIVO','OPERADOR'),(13,11,5,'ATIVO','OWNER'),
        (14,10,6,'INATIVO','OPERADOR'),(15,10,7,'ATIVO','OPERADOR');
    ${base.slice(base.indexOf('CREATE TABLE estudo.produtos'),base.indexOf('CREATE TRIGGER estudo_auditoria_imutavel'))}
    INSERT INTO estudo.produtos(codigo,titulo,tipo,ano,periodo_inicio,periodo_fim) VALUES
        ('anual-2026','Anual','ANUAL',2026,'2026-01-01','2026-12-31'),('previa-anual-2026','Prévia','PREVIA',2026,'2026-01-01','2026-12-31');
    INSERT INTO estudo.solicitacoes(usuario_id,produto_id,kind) VALUES(2,1,'EDITORIAL'),(3,1,'PROFISSIONAL'),(4,1,'PROFISSIONAL');
    INSERT INTO estudo.auditoria_comercial(ator_id,acao,entidade,entidade_id,detalhes) VALUES
      (1,'LAUNCH_STEP_VALIDATION','launch_checklist',1,jsonb_build_object('step','aprovacao-anual','completed',true,'reviewed_scope','anual-2026/902/13','signature',repeat('b',64),'manifest','{"web":{"cutoff":"2026-12-31"}}'::jsonb)),
      (2,'ANNUAL_INQUIRY','request',1,'{"profile":"IMPRENSA"}'),(3,'ANNUAL_INQUIRY','request',2,'{"profile":"EMPRESA"}'),
      (4,'ANNUAL_INQUIRY','request',3,'{"profile":"INDIVIDUAL"}');
  `);
  try {await db.exec('BEGIN;\n'+sql+'\nCOMMIT;');}
  catch(error){throw new Error(error.message+'\n'+sql.slice(+error.position-90,+error.position+90));}
  const q = async statement=>(await db.query('SELECT '+statement+' AS result')).rows[0].result;
  q.exec=statement=>db.exec(statement);
  return q;
}
const today="(current_timestamp AT TIME ZONE 'America/Sao_Paulo')::date";
const can=(id,release=1)=>`EXISTS(SELECT 1 FROM estudo.leituras_licenca WHERE usuario_id=${id} AND publicacao_id=${release})`;
test('Instalação privada não habilita venda, acesso ou preços',async t=>{
  const q=await fixture(t);
  assert.equal(await q('estudo.vendas_estudos_abertas()'),false);
  assert.equal(await q("estudo.pedir_estudo(2,'compra',1,NULL)"),'CLOSED');
  assert.equal(await q("estudo.conciliar_estudo(1,'evento','compra','PAGO',1,'BRL')"),'CLOSED');
  for(const table of ['licencas_estudos','assentos_estudos','ofertas_licenca','pedidos_estudos','eventos_estudos']){
    assert.equal(await q('(SELECT count(*) FROM estudo.'+table+')'),0);
  }
});
test('Imprensa vinculada à solicitação, vigência, embargo, revisão e revogação',async t=>{
  const q=await fixture(t);
  const grant=(actor=1,revision=2,publication=1,embargo='NULL',allowExport=false)=>
      q(`estudo.conceder_licenca(${actor},1,${revision},${publication},NULL,1,${today},${today}+5,${embargo},true,${allowExport},'Entrevista')`);
  assert.equal(await grant(2),'DENIED');
  assert.equal(await grant(1,3),'CONFLICT');
  assert.equal(await grant(1,2,42),'PUBLICATION');
  assert.equal(await grant(1,2,1,'NULL',true),'PRESS');
  assert.equal(await grant(1,2,1,today+'+8'),'INVALID');
  assert.equal(await grant(1,2,1,today+'+2'),'OK');
  assert.equal(await q(can(2)),false);
  assert.equal(await q('(SELECT situacao FROM estudo.estado_licencas WHERE id=1)'),'SCHEDULED');
  assert.equal(await q("(SELECT status FROM estudo.solicitacoes WHERE id=1)"),'INVITED');
  assert.equal(await grant(),'CONFLICT');
  assert.equal(await q("estudo.revogar_licenca(2,1,1,'alterar janela')"),'DENIED');
  assert.equal(await q("estudo.revogar_licenca(1,1,2,'alterar janela')"),'CONFLICT');
  assert.equal(await q("estudo.revogar_licenca(1,1,1,'alterar janela')"),'OK');
  const revision=await q("(SELECT max(id) FROM estudo.auditoria_comercial WHERE entidade='request' AND entidade_id=1)");
  assert.equal(await grant(1,revision),'OK');
  assert.equal(await q(can(2)),true);
  assert.equal(await q(can(1)),false);
  assert.equal(await q(can(2,2)),false);
  assert.equal(await q("(SELECT modalidade='PRESS' AND pdf AND NOT exportar FROM estudo.leituras_licenca WHERE usuario_id=2)"),true);
  await q.exec(`UPDATE estudo.licencas_estudos SET inicio=${today}-5,fim=${today}-1 WHERE id=2`);
  assert.equal(await q(can(2)),false);
  assert.equal(await q('(SELECT situacao FROM estudo.estado_licencas WHERE id=2)'),'EXPIRED');
  assert.equal(await grant(1,await q("(SELECT max(id) FROM estudo.auditoria_comercial WHERE entidade='request' AND entidade_id=1)")),'OK');
  assert.equal(await q(can(2)),true);
  await q.exec(`INSERT INTO estudo.auditoria_comercial(ator_id,acao,entidade,entidade_id,detalhes)
      VALUES(1,'STUDY_REVIEW','study_control',1,'{"item":"q09","scope":"anual-2026/902/13"}')`);
  assert.equal(await q(can(2)),false);
  assert.equal(await q('(SELECT situacao FROM estudo.estado_licencas WHERE id=3)'),'SUSPENDED');
});
test('Somente o titular ativo gerencia leitores da própria empresa, sempre pelo vínculo original',async t=>{
  const q=await fixture(t);
  const grant=id=>q(`estudo.conceder_licenca(1,2,3,1,${id},2,${today},${today}+5,NULL,true,true,'Equipe')`);
  assert.equal(await grant(11),'OWNER');
  assert.equal(await grant('NULL'),'OWNER');
  assert.equal(await grant(10),'OK');
  assert.equal(await q(can(3)),false);
  const assign=(id,v,email)=>q(`estudo.assento_licenca(${id},1,${v},'${email}@example.org',NULL)`);
  assert.equal(await assign(5,1,'p5'),'DENIED');
  assert.equal(await assign(3,1,'p5'),'MEMBER');
  assert.equal(await assign(3,1,'p6'),'MEMBER');
  assert.equal(await assign(3,1,'P4'),'OK');
  assert.equal(await q(can(4)),true);
  assert.equal(await assign(3,1,'p3'),'CONFLICT');
  assert.equal(await assign(3,2,'p4'),'DUPLICATE');
  assert.equal(await assign(3,2,'p3'),'OK');
  assert.equal(await assign(3,3,'p7'),'LIMIT');
  await q.exec("UPDATE public.tb_conta_usuarios SET status='INATIVO' WHERE id_usuario=4");
  assert.equal(await q(can(4)),false);
  await q.exec("UPDATE public.tb_conta_usuarios SET status='ATIVO',id_conta_usuario=99 WHERE id_usuario=4");
  assert.equal(await q(can(4)),false);
  assert.equal(await q("estudo.assento_licenca(3,1,3,NULL,1)"),'OK');
  assert.equal(await assign(3,4,'p7'),'OK');
  assert.equal(await q(can(7)),true);
  await q.exec("INSERT INTO public.tb_usuarios_gestao VALUES(7,false,false)");
  assert.equal(await q(can(7)),false);
  await q.exec("UPDATE public.tb_usuarios_gestao SET ativo=true; UPDATE public.tb_conta_usuarios SET papel='ADMIN' WHERE id_usuario=3");
  assert.equal(await q(can(7)),false);
  assert.equal(await assign(3,5,'p4'),'DENIED');
  await q.exec("UPDATE public.tb_conta_usuarios SET papel='OWNER' WHERE id_usuario=3");
  assert.equal(await q(can(7)),true);
  assert.equal(await q("estudo.revogar_licenca(1,1,5,'Fim do piloto')"),'OK');
  assert.equal(await q(can(7)),false);
  assert.equal(await q('(SELECT count(*) FROM estudo.assentos_estudos WHERE revogado_em IS NULL)'),0);
  assert.equal(await q("(SELECT count(*) FROM estudo.auditoria_comercial WHERE entidade='study_license')"),6);
});
test('Leitura individual não herda nova publicação. Reabrir o aceite suspende a leitura antiga',async t=>{
  const q=await fixture(t);
  assert.equal(await q(`estudo.conceder_licenca(1,3,4,1,NULL,1,${today},${today}+5,NULL,false,false,'Individual')`),'OK');
  assert.equal(await q(can(4)),true);
  await q.exec(`INSERT INTO estudo.auditoria_comercial(ator_id,acao,entidade,entidade_id,detalhes)
      SELECT ator_id,acao,entidade,entidade_id,detalhes || '{"reviewed_scope":"anual-2026/929/13"}'::jsonb FROM estudo.auditoria_comercial WHERE id=1`);
  assert.equal(await q(can(4)),true);
  assert.equal(await q(can(4,7)),false);
  await q.exec(`INSERT INTO estudo.auditoria_comercial(ator_id,acao,entidade,entidade_id,detalhes)
     VALUES(1,'LAUNCH_STEP_VALIDATION','launch_checklist',1,'{"step":"aprovacao-anual","completed":false,"previous_version":"1"}')`);
  assert.equal(await q(can(4)),false);
});
test('Ensaio descartável de benefício, pedido, conciliação idempotente e estorno integral',async t=>{
  const q=await fixture(t);
  // Somente a base em memória. O preço sintético fica nesta fixture.
  await q.exec(`
    INSERT INTO estudo.campanhas(codigo,titulo,produto_id,status,beneficio_percentual,beneficio_produto_id,inicio_em,fim_em)
      VALUES('abraceo-anual-2026','Estudo',2,'ACTIVE',50,1,now()-interval '1 day',now()+interval '1 day');
    INSERT INTO estudo.vouchers(campanha_id,codigo_hash,email_destinatario,status,expira_em,criado_por,resgatado_por,resgatado_em)
      VALUES(1,repeat('1',64),'p2@example.org','REDEEMED',now()+interval '1 day',1,2,now());
    INSERT INTO estudo.acessos(usuario_id,produto_id,voucher_id) VALUES(2,2,1);
    INSERT INTO estudo.beneficios(usuario_id,produto_id,acesso_id,percentual) VALUES(2,1,1,50);
    INSERT INTO estudo.ofertas_licenca(publicacao_id,id_conta,quantidade,valor_centavos,inicio,fim,aceita_beneficio,pdf,exportar,disponivel)
      VALUES(1,NULL,1,800,${today},${today}+1,true,true,true,true),(1,10,2,300,${today},${today}+2,false,true,false,true);`);
  const order=(id,ref,offer=1,discount='NULL')=>q(`estudo.pedir_estudo(${id},'${ref}',${offer},${discount})`);
  const payment=(id,ref,type,amount,currency='BRL',who=1)=>q(`estudo.conciliar_estudo(${who},'${id}','${ref}','${type}',${amount},'${currency}')`);
  assert.equal(await order(2,'primeiro',1,1),'CLOSED');
  // O SQL instalado não aceita chave de execução, argumento nem configuração que habilite a venda.
  await q.exec("CREATE OR REPLACE FUNCTION estudo.vendas_estudos_abertas() RETURNS boolean LANGUAGE sql IMMUTABLE AS $$ SELECT true $$");
  assert.equal(await order(4,'terceiro',1,1),'BENEFIT');
  assert.equal(await order(2,'primeiro',1,1),'OK');
  assert.equal(await order(2,'primeiro',1,1),'REPLAY');
  assert.equal(await order(3,'primeiro'),'CONFLICT');
  assert.equal(await order(2,'duplicado'),'DUPLICATE');
  assert.equal(await q(can(2)),false);
  assert.equal(await payment('p1','primeiro','PAGO',800),'MISMATCH');
  assert.equal(await payment('p1','primeiro','PAGO',400,'USD'),'INVALID');
  assert.equal(await payment('p1','primeiro','PAGO',400,'BRL',2),'DENIED');
  assert.equal(await payment('p1','primeiro','ESTORNADO',400),'STATE');
  await q.exec("UPDATE estudo.beneficios SET status='REVOKED'");
  assert.equal(await payment('p1','primeiro','PAGO',400),'BENEFIT');
  await q.exec("UPDATE estudo.beneficios SET status='ELIGIBLE'");
  assert.equal(await payment('p1','primeiro','PAGO',400),'OK');
  assert.equal(await payment('p1','primeiro','PAGO',400),'REPLAY');
  assert.equal(await payment('p2','primeiro','PAGO',400),'STATE');
  assert.equal(await payment('p1','primeiro','ESTORNADO',400),'CONFLICT');
  assert.equal(await q(can(2)),true);
  assert.equal(await payment('e1','primeiro','ESTORNADO',200),'MISMATCH');
  assert.equal(await q(can(2)),true);
  assert.equal(await payment('e1','primeiro','ESTORNADO',400),'OK');
  assert.equal(await payment('e1','primeiro','ESTORNADO',400),'REPLAY');
  assert.equal(await payment('p1','primeiro','PAGO',400),'REPLAY');
  assert.equal(await q(can(2)),false);
  assert.equal(await order(2,'novo',1,1),'BENEFIT');
  assert.equal(await order(2,'novo'),'OK');
  assert.equal(await payment('c1','novo','CANCELADO',800),'OK');
  assert.equal(await payment('p3','novo','PAGO',800),'STATE');
  assert.equal(await order(4,'empresa',2),'OWNER');
  assert.equal(await order(3,'empresa',2),'OK');
  assert.equal(await payment('org','empresa','PAGO',300),'OK');
  assert.equal(await q("estudo.assento_licenca(3,2,1,'p4@example.org',NULL)"),'OK');
  assert.equal(await q(can(4)),true);
  assert.equal(await payment('org-r','empresa','ESTORNADO',300),'OK');
  assert.equal(await q(can(4)),false);
  assert.equal(await q('(SELECT count(*) FROM estudo.licencas_estudos)'),2);
  assert.equal(await q('(SELECT count(*) FROM estudo.eventos_estudos)'),5);
  await assert.rejects(q.exec("UPDATE estudo.ofertas_licenca SET valor_centavos=100"),/nova versão da oferta/);
});

test('API de direitos sem cobrança. Datas, acesso pessoal e conferência da versão no servidor',()=>{
  const service=read('../../estudos/includes/StudyLicensing.cfc');
  assert.doesNotMatch(service,/estudo\.(pedir_estudo|conciliar_estudo|ofertas_licenca|pedidos_estudos)|valor_centavos/);
  assert.match(service,/StudyAccess\(\)\.init\(\)\.dashboard\(actorId\)/);
  assert.match(service,/StudyMaintenance\(\)\.requireClear\(\)[\s\S]*StudyControl\(\)\.requireApproval\(\)[\s\S]*assinatura=:signature/);
  assert.match(service,/FROM estudo.leituras_licenca WHERE usuario_id=:actor AND publicacao_id=:pub/);
  assert.match(service,/permission='export' AND exportar AND modalidade<>'PRESS'/);
  assert.match(service,/session.businessSupportSession|"businessSupportSession"/);
  assert.match(service,/salesOpen":false/);
});
test('Consultas extraídas do componente entregam somente o direito e as permissões da pessoa autenticada', async t=>{
  const q=await fixture(t);
  const service=read('../../estudos/includes/StudyLicensing.cfc');
  const queries=Array.from(service.matchAll(/items\("([^"]+)"/g),m=>m[1]);
  assert.equal(queries.length,7);
  const run=async (match,person=2,permission='web')=>{
    const selected=queries.find(s=>s.includes(match));
    assert.ok(selected,match);
    const statement=selected.replace(/:actor\b/g,String(person)).replace(/:permission\b/g,"'"+permission+"'").replace(/:pub\b/g,'1');
    return q(`coalesce((SELECT jsonb_agg(cast(item.doc AS jsonb)) FROM (${statement}) item),'[]')`);
  };
  assert.equal(await q(`estudo.conceder_licenca(1,1,2,1,NULL,1,${today},${today}+5,NULL,true,false,'Solicitação editorial')`),'OK');
  assert.equal(await q(`estudo.conceder_licenca(1,2,3,1,10,2,${today},${today}+5,NULL,true,true,'Teste')`),'OK');
  assert.equal(await q("estudo.assento_licenca(3,2,1,'p4@example.org',NULL)"),'OK');
  const [release]=await run('FROM estudo.publicacoes_licenciaveis');
  assert.deepEqual(release,{id:'1',scope:'anual-2026/902/13'});
  assert.equal((await run("'requestId'")).length,2);
  assert.equal((await run("'changed'")).length,3);
  assert.equal((await run('DISTINCT ON (publicacao_id)'))[0].canExport,false);
  assert.equal((await run("'seats',l.quantidade,'version'",3))[0].version,2);
  assert.equal((await run("'seats',l.quantidade,'version'",2)).length,0);
  assert.equal((await run("'license',l.id",3))[0].email,'p4@example.org');
  assert.equal((await run("'license',l.id",4)).length,0);
  assert.equal((await run("'accessId',id",2,'pdf'))[0].kind,'PRESS');
  assert.equal((await run("'accessId',id",2,'export')).length,0);
  assert.equal((await run("'accessId',id",1,'web')).length,0);
  assert.equal((await run("'accessId',id",4,'export'))[0].kind,'FULL');
});
