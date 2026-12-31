const test=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs'),path=require('node:path');
const read=file=>fs.readFileSync(path.join(__dirname,file),'utf8');
const service=read('../../estudos/includes/StudyAccess.cfc');
const slice=(s,left,right)=>s.split(left)[1].split(right)[0];
const q3=read('../sql/2026-10-09_estudo_acesso_q3.sql');
async function fixture(t) {
  const {PGlite}=await import(process.env.BIBLIOTECA_PGLITE||'@electric-sql/pglite');
  const db=new PGlite();
  t.after(async()=>{await db.close()});
  await db.exec(`
    CREATE SCHEMA estudo;
    CREATE TABLE public.tb_usuarios(id bigint PRIMARY KEY,name text,email text);
    CREATE TABLE public.tb_contas(id_conta bigint PRIMARY KEY,status text);
    CREATE TABLE public.tb_conta_usuarios(id_conta_usuario bigint PRIMARY KEY,id_usuario bigint,id_conta bigint,status text);
    CREATE TABLE estudo.web_publicacoes(id bigint PRIMARY KEY,ano integer);
    INSERT INTO public.tb_usuarios VALUES(1,'Leitor','leitor@example.org'),(2,'Revisor','revisor@example.org'),(3,'Pessoa','outra@example.org');
    INSERT INTO public.tb_contas VALUES (8,'ATIVA'),(9,'ATIVA');
    INSERT INTO public.tb_conta_usuarios VALUES (21,1,8,'ATIVO'),(22,2,9,'ATIVO'),(23,3,8,'ATIVO');
    INSERT INTO estudo.web_publicacoes VALUES (17,2026),(18,2026);
    ${q3.slice(q3.indexOf('CREATE TABLE estudo.produtos'),q3.indexOf('CREATE TRIGGER estudo_auditoria_imutavel'))}
    INSERT INTO estudo.produtos (codigo,titulo,tipo,ano,periodo_inicio,periodo_fim)
      VALUES ('anual-2026','Anual','ANUAL',2026,'2026-01-01','2026-12-31'),
             ('previa-2026-q3','Arquivo','PREVIA',2026,'2026-01-01','2026-09-30');`);
  return db;
}
test('As duas ações usam a identidade do Business e não liberam a leitura',()=>{
  const api=read('../../estudos/api.cfm');
  const user=slice(service,'public struct function annualInquiry(','public struct function reviewAnnualInquiry(');
  const admin=slice(service,'public struct function reviewAnnualInquiry(','public struct function dashboard(');
  assert.match(api,/compare\(FORM.csrf,SESSION.businessStudyCsrf\)[\s\S]*case 'annualInquiry'[\s\S]*case 'reviewAnnualInquiry'/);
  assert.match(user,/actor\(actorId\);/);
  assert.match(user,/WHERE id=:id AND usuario_id=:u AND produto_id=:product FOR UPDATE/);
  assert.match(user,/status=="INVITED"/);
  assert.match(admin,/actor\(actorId,true\);/);
  assert.match(admin,/p.codigo='anual-2026' FOR UPDATE OF s/);
  for(const action of [user,admin]){
    assert.match(action,/checkInquiryVersion\(/);
    assert.doesNotMatch(action,/estudo\.(acessos|vouchers|beneficios|interesses)|tb_conta_usuarios/);
  }
});
test('Solicitação única, duas revisões públicas, nota privada e reenvio em PostgreSQL',async t=>{
  const db=await fixture(t);
  const sqlBody=fn=>slice(service,fn+'() {\n        return "','";');
  const fields=sqlBody('inquiryFields'),joins=sqlBody('inquiryJoin');
  const queries=service.split('"requests":rows(db("SELECT " & inquiryFields() & "').slice(1)
    .map(s=>'SELECT '+fields+s.split('"')[0]+joins+s.split('& inquiryJoin() & "')[1].split('"')[0]);
  assert.equal(queries.length,2);
  const my=async id=>(await db.query(queries[0].replace(':u','$1'),[id])).rows;
  const management=async ()=>(await db.query(queries[1])).rows;
  const newRequest=slice(service,'var created=db("INSERT INTO estudo.solicitacoes','",args)');
  const create=async()=>db.query('INSERT INTO estudo.solicitacoes'+newRequest.replace(/:(u|product|kind|company|profile|purpose)\b/g,(_,k)=>'$'+({u:1,product:2,kind:3,company:4,profile:5,purpose:6})[k]),
    [1,1,'PROFISSIONAL','Empresa exemplo','Empresa · 3 pessoas','Pesquisar']);
  assert.equal((await create()).rows[0].id,1);
  assert.equal((await create()).rows.length,0);
  await db.exec(`
    INSERT INTO estudo.solicitacoes(usuario_id,produto_id,kind,nota) VALUES(2,2,'EDITORIAL','Detalhe interno');
    UPDATE estudo.solicitacoes SET nota='Detalhe interno' WHERE id=1;
    INSERT INTO estudo.auditoria_comercial(ator_id,acao,entidade,entidade_id,detalhes)
      VALUES (1,'ANNUAL_INQUIRY','request',1,'{"profile":"EMPRESA","readers":"3","stage":"PENDING"}'),
             (2,'ANNUAL_INQUIRY_REVIEW','request',1,'{"stage":"IN_REVIEW","reply":"Em análise"}'),
             (2,'ANNUAL_INQUIRY_REVIEW','request',1,'{"stage":"ANSWERED","reply":"Proposta em preparação"}'),
             (2,'OTHER','request',1,'{"stage":"PENDING","reply":"Detalhe interno"}');`);
  const mine=await my(1);
  assert.equal(mine.length,1);
  assert.equal(mine[0].profile,'EMPRESA');
  assert.equal(mine[0].readers,'3');
  assert.equal(mine[0].reply,'Proposta em preparação');
  assert.equal(mine[0].stage,'ANSWERED');
  assert.equal(mine[0].revision_id,3);
  assert(!JSON.stringify(mine).includes('Detalhe interno'));
  assert.equal((await my(2))[0].reply,'');
  assert.equal((await my(3)).length,0);
  assert.equal((await management()).find(r=>r.id===1).reviewer,'Revisor');
  await db.exec(`
    UPDATE estudo.solicitacoes SET status='DECLINED' WHERE id=1;
    INSERT INTO estudo.auditoria_comercial(ator_id,acao,entidade,entidade_id,detalhes)
      VALUES (2,'ANNUAL_INQUIRY_REVIEW','request',1,'{"stage":"DECLINED","reply":"Encerrado"}');`);
  assert.equal((await my(1))[0].status,'DECLINED');
  const edit='UPDATE estudo.solicitacoes SET kind='+slice(service,'UPDATE estudo.solicitacoes SET kind=','",args)');
  const query=edit.replace(/:(u|product|kind|company|profile|purpose|id)\b/g,(_,k)=>'$'+({u:1,product:2,kind:3,company:4,profile:5,purpose:6,id:7})[k]);
  const submit=async id=>db.query(query,[id,1,'EDITORIAL','Revista exemplo','Imprensa · 1 pessoa','Reportagem',1]);
  assert.equal((await submit(2)).affectedRows,0);
  assert.equal((await submit(1)).affectedRows,1);
  await db.exec(`INSERT INTO estudo.auditoria_comercial(ator_id,acao,entidade,entidade_id,detalhes)
      VALUES (1,'ANNUAL_INQUIRY','request',1,'{"profile":"IMPRENSA","readers":"1","stage":"PENDING"}');`);
  const [updated]=await my(1);
  assert.equal(updated.revision_id,6);
  assert.equal(updated.status,'PENDING');
  assert.equal(updated.profile,'IMPRENSA');
  assert.equal(updated.reply,'');
  assert.equal((await db.query('SELECT * FROM estudo.acessos')).rows.length,0);
});
test('Protótipo isolado de licenças com publicação vinculada, pagamento e assentos nominais',async t=>{
  const db=await fixture(t);
  await db.exec(read('biblioteca_licencas_prototipo.sql'));
  const eligible=async()=>(await db.query('SELECT usuario_id FROM estudo.elegibilidade_licenca ORDER BY 1')).rows.map(r=>r.usuario_id);
  const seat=async (...args)=>db.query('INSERT INTO estudo.assentos_licenca(pedido_id,quantidade,numero,usuario_id,id_conta_usuario,concedido_por) VALUES($1,$2,$3,$4,$5,1)',args);
  await db.exec(`INSERT INTO estudo.pedidos_licenca(referencia,comprador_id,id_conta,produto_id,publicacao_id,quantidade,centavos_brl)
      VALUES('teste:empresa',1,8,1,17,2,3),('teste:pessoa',2,NULL,1,17,1,2);`);
  await seat(1,2,1,1,21);
  await seat(1,2,2,2,22);
  await seat(2,1,1,2,null);
  await assert.rejects(seat(1,2,3,3,23),{code:'23514'});
  await assert.rejects(seat(1,3,3,3,23),{code:'23503'});
  await assert.rejects(seat(1,2,1,3,23),{code:'23505'});
  assert.deepEqual(await eligible(),[]);
  await assert.rejects(db.exec("INSERT INTO estudo.eventos_licenca VALUES ('evt:1','teste:empresa',1,'PAGO')"),{code:'23503'});
  await db.exec("INSERT INTO estudo.eventos_licenca VALUES ('evt:1','teste:empresa',3,'PAGO')");
  await assert.rejects(db.exec("INSERT INTO estudo.eventos_licenca VALUES ('evt:2','teste:empresa',3,'PAGO')"),{code:'23505'});
  assert.deepEqual(await eligible(),[],'rascunho');
  await db.exec("UPDATE estudo.produtos SET status='ACTIVE',publicacao_id=18 WHERE id=1");
  assert.deepEqual(await eligible(),[],'outra publicação do mesmo ano');
  await db.exec("UPDATE estudo.produtos SET publicacao_id=17 WHERE id=1");
  assert.deepEqual(await eligible(),[1],'membro de outra empresa e compra não paga ficam fora');
  await db.exec("UPDATE public.tb_conta_usuarios SET status='INATIVO' WHERE id_conta_usuario=21");
  assert.deepEqual(await eligible(),[]);
  await db.exec("UPDATE public.tb_conta_usuarios SET status='ATIVO' WHERE id_conta_usuario=21");
  await db.exec('UPDATE estudo.assentos_licenca SET revogado_em=now(),revogado_por=1 WHERE id=2');
  await seat(1,2,2,3,23);
  assert.deepEqual(await eligible(),[1,3]);
  await db.exec("INSERT INTO estudo.eventos_licenca VALUES ('evt:3','teste:pessoa',2,'PAGO')");
  assert.deepEqual(await eligible(),[1,2,3]);
  await db.exec("INSERT INTO estudo.eventos_licenca VALUES ('evt:4','teste:empresa',3,'ESTORNADO')");
  assert.deepEqual(await eligible(),[2]);
  assert.equal((await db.query('SELECT * FROM estudo.acessos')).rows.length,0);
});
