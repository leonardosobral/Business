// PostgreSQL em memória. Sem credenciais, servidor ou escrita no Business.
const test=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs'),path=require('node:path');
const read=file=>fs.readFileSync(path.join(__dirname,file),'utf8');
const service=read('../../estudo/includes/StudyControl.cfc');
const ddl=read('../sql/2026-10-09_estudo_acesso_q3.sql');
const statements=Array.from(service.matchAll(/queryExecute\("([^"]+)"/g),match=>match[1]);
function statement(prefix,values={}){
  const sql=statements.find(s=>s.includes(prefix));
  assert(sql,'Não foi possível localizar a consulta '+prefix);
  const parameters=[];
  const text=sql.replace(/:(scope|item|actor|note)\b/g,(_,name)=>{
    assert(Object.hasOwn(values,name),'Parâmetro ausente '+name);
    parameters.push(values[name]);
    return '$'+parameters.length;
  });
  return [text,parameters];
}
async function setup(t) {
  const {PGlite}=await import(process.env.ESTUDO_PGLITE||'@electric-sql/pglite');
  const db=new PGlite();
  t.after(()=>db.close());
  await db.exec(`
    CREATE SCHEMA estudo;
    CREATE TABLE public.tb_usuarios(id bigint PRIMARY KEY,name text,email text);
    CREATE TABLE estudo.web_publicacoes(id bigint PRIMARY KEY,ano int);
    INSERT INTO public.tb_usuarios VALUES(1,'Revisora','revisora@example.org'),(2,'Revisor','revisor@example.org'),(3,'Pessoa','outra@example.org');
    INSERT INTO estudo.web_publicacoes VALUES (42,2026);
    ${ddl.slice(ddl.indexOf('CREATE TABLE estudo.produtos'),ddl.indexOf('CREATE TRIGGER estudo_auditoria_imutavel'))}
    INSERT INTO estudo.produtos (codigo,titulo,tipo,ano,periodo_inicio,periodo_fim)
      VALUES ('anual-2026','Anual','ANUAL',2026,'2026-01-01','2026-12-31'),
             ('previa-2026-q3','Arquivo','PREVIA',2026,'2026-01-01','2026-09-30'),
             ('previa-anual-2026','Prévia','PREVIA',2026,'2026-01-01','2026-12-31'),
             ('anual-2027','Outro anual','ANUAL',2027,'2027-01-01','2027-12-31');`);
  return db;
}
async function records(db,scope) {
  const result=await db.query(...statement('SELECT CAST(a.id AS text)',{scope}));
  return result.rows.map(r=>({...JSON.parse(r.note),author:r.author,changed:r.changed,version:'v'+r.vid}));
}
async function save(db,scope,item,expected,state,actor=1) {
  assert.match(service,/compare\(f.expected,previous.recordCount\?previous.vid\[1\]:"v0"\)!=0/);
  return db.transaction(async tx=>{
    await tx.query(...statement('SELECT pg_advisory_xact_lock',{scope}));
    const previous=await tx.query(...statement("SELECT 'v'||id",{scope,item}));
    if((previous.rows[0]?.vid||'v0')!==expected)throw new Error('Study.Conflict');
    const note=JSON.stringify({scope,item,state,owner:'Equipe',due:'',evidence:'Evidência de teste',previous:expected});
    const inserted=await tx.query(...statement('INSERT INTO estudo.auditoria_comercial',{actor,note}));
    assert.equal(inserted.rows.length,1);
    return records(tx,scope);
  });
}
test('Central · versão por item, separação de edição e pacote, conflito e trilha histórica',async t=>{
  const db=await setup(t);
  const scope='anual-2026/43/52';
  assert.deepEqual(await records(db,scope),[]);
  const [first]=await save(db,scope,'q01','v0','revisao');
  assert.equal(first.state,'revisao');
  assert.equal(first.author,'Revisora');
  assert.equal(first.previous,'v0');
  assert.match(first.changed,/^\d\d\/\d\d\/\d{4} \d\d:\d\d$/);
  await assert.rejects(save(db,scope,'q01','v0','conferido'),/Study.Conflict/);
  assert.equal((await records(db,scope)).length,1);
  await save(db,scope,'q02','v0','revisao');
  await save(db,'anual-2026/43/53','q01','v0','aguardando');
  await save(db,'anual-2026/44/52','q01','v0','ressalva');
  await save(db,'elas','q01','v0','planejado');
  await db.exec(`INSERT INTO estudo.auditoria_comercial(ator_id,acao,entidade,entidade_id,detalhes)
    VALUES (2,'ANNUAL_INQUIRY','request',1,'{"scope":"anual-2026/43/52","item":"q01"}'),
           (2,'STUDY_REVIEW','study_control',2,'{"scope":"anual-2026/43/52","item":"q01"}');`);
  const history=await save(db,scope,'q01',first.version,'conferido',2);
  assert.deepEqual(history.map(r=>[r.author,r.item,r.state]),[
    ['Revisor','q01','conferido'],['Revisora','q02','revisao'],['Revisora','q01','revisao']]);
  assert.equal(history[0].previous,first.version);
  await assert.rejects(save(db,scope,'q01',first.version,'revisao'),/Study.Conflict/);
  assert.deepEqual(await records(db,scope),history);
  assert.equal((await records(db,'elas'))[0].state,'planejado');
  assert.equal((await records(db,'anual-2026/43/53'))[0].state,'aguardando');
  assert.equal((await records(db,'anual-2026/44/52'))[0].state,'ressalva');
  assert.deepEqual(await records(db,'anual-2026/44/53'),[]);
});
test('Central · consentimentos ativos, solicitações abertas e leitores distintos por produto',async t=>{
  const db=await setup(t);
  await db.exec(`
    UPDATE estudo.produtos SET status='ACTIVE',publicacao_id=42 WHERE id=2;
    INSERT INTO estudo.interesses(usuario_id,kind,status)
      VALUES (1,'ANUAL','ACTIVE'),(2,'ANUAL','WITHDRAWN'),(1,'EDITORIAL','ACTIVE'),(3,'EDITORIAL','ACTIVE');
    INSERT INTO estudo.solicitacoes(usuario_id,produto_id,kind,status)
      VALUES (1,1,'PROFISSIONAL','PENDING'),(2,1,'EDITORIAL','PENDING'),(3,1,'PROFISSIONAL','DECLINED'),
             (2,2,'EDITORIAL','INVITED'),(3,3,'EDITORIAL','PENDING');
    INSERT INTO estudo.campanhas(codigo,titulo,produto_id)
      VALUES ('arquivo-a','Arquivo A',2),('arquivo-b','Arquivo B',2);
    INSERT INTO estudo.vouchers (campanha_id,codigo_hash,email_destinatario,status,expira_em,criado_por,resgatado_por,resgatado_em)
      VALUES (1,repeat('1',64),'revisora@example.org','REDEEMED',now(),2,1,now()),
             (2,repeat('2',64),'revisora@example.org','REDEEMED',now(),2,1,now()),
             (2,repeat('3',64),'outra@example.org','REVOKED',now(),2,3,now());
    INSERT INTO estudo.acessos(usuario_id,produto_id,voucher_id,status)
      VALUES (1,2,1,'ACTIVE'),(1,2,2,'ACTIVE'),(3,2,3,'REVOKED');`);
  const result=await db.query(...statement('jsonb_build_object('));
  const summary=JSON.parse(result.rows[0].doc);
  assert(!result.rows[0].doc.includes('@example.org'));
  assert.equal(summary.anual,1);
  assert.equal(summary.editorial,2);
  assert.deepEqual(summary.produtos.map(p=>[p.codigo,p.publicacao,p.leitores,p.licencas,p.imprensa]),[
    ['anual-2026',null,0,1,1],['previa-2026-q3',42,1,0,0],['previa-anual-2026',null,0,0,1]
  ]);
});
