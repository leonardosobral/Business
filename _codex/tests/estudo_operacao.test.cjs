const {test}=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs'),path=require('node:path'),vm=require('node:vm');
const {execFileSync}=require('node:child_process');
const cwd=path.resolve(__dirname,'../..');
const read=f=>fs.readFileSync(path.join(cwd,f),'utf8');
const hub=f=>read('estudo/central/'+f);
const access=read('estudos/includes/StudyAccess.cfc');
const data=hub('dados.cfm');

test('A Central é o destino do lançamento e preserva as duas trilhas e o arquivo',()=>{
  const legacy=read('estudos/lancamento/index.cfm');
  assert.ok(legacy.indexOf('_admin.cfm')>=0&&legacy.indexOf('_admin.cfm')<legacy.indexOf('statuscode="302"'));
  assert.match(legacy,/value="\/estudo\/central\/\?aba=lancamentos"/);
  assert.equal((access.match(/"track":"anual"/g)||[]).length,9);
  assert.equal((access.match(/"track":"abraceo"/g)||[]).length,2);
  for(const link of ['cronograma','abraceo','materiais','historico','execucao-v7','etapa-','painel-','responsavel-','observacoes-'])assert.ok(hub('lancamentos.js').includes(link));
  for(const filename of ['lancamentos.js','producao.js','atendimento.js','central.js']){
    assert.ok(hub('index.cfm').includes('/estudo/central/'+filename+'?'));
    new vm.Script(hub(filename));
  }
});

test('A aba integrada mantém controle de concorrência, proteção administrativa e CSRF',()=>{
  assert.ok(data.indexOf('acesso.cfm')<data.indexOf('switch(form.operation)'));
  for(const check of ['session.studyCentralToken','compare(session.studyCentralToken,form.csrf)','CGI.request_method!="POST"','form.product=="anual-2026"','structCount(url)'])assert.ok(data.includes(check));
  for(const op of ['launchDetails','launchValidate','inquiries','reviewInquiry','licenses','grantLicense','revokeLicense','indicators'])assert.ok(data.includes('case "'+op+'"'));
  assert.match(access,/compare\(prior.details_version,expectedVersion\)/);
  assert.match(access,/compare\(prior.version,expectedVersion\)/);
  assert.match(access,/prior.due/);
  assert.match(access,/LIMIT 25 OFFSET :pageOffset/);
  assert.doesNotMatch(data+read('estudos/api.cfm'),/pedir_estudo|conciliar_estudo|ofertas_licenca|vendas_estudos_abertas/);
});

test('O catálogo acompanha o plano e os documentos da operação e permanece privado',()=>{
  execFileSync('python3',['-B','_codex/scripts/gerar_catalogo_central.py','--check'],{cwd});
  const source=hub('catalogo.cfm');
  assert.ok(source.indexOf('statuscode="404"')<source.indexOf('id="sh-catalog"'));
  const {frames,guide}=JSON.parse(source.split('id="sh-catalog">')[1].split('</script>')[0]);
  assert.equal(frames.length,119);
  assert.equal(guide.detail.length,54);
  assert.deepEqual(guide.operations.map(row=>row[0]),Array.from({length:10},(_,i)=>'OP'+(18+i)));
  for(const doc of ['organizacao_estudos','publicacoes_entrega','licencas_estudos'])assert.ok(guide.notes.some(n=>n.file.endsWith(doc+'.md')));
  for(const f of ['lancamentos.js','producao.js','atendimento.js'])assert.doesNotMatch(hub(f),/R\s*\$|\bBRL\b|priceCurrency/);
});

test('Indicadores distinguem cliques, pedidos, entregas, contas e primeira resposta',async t=>{
  const {PGlite}=await import(process.env.ESTUDO_PGLITE||'@electric-sql/pglite');
  const db=new PGlite();t.after(()=>db.close());
  const queries=Array.from(read('estudo/includes/StudyIndicators.cfc').matchAll(/queryExecute\("([^"]+)"/g),m=>m[1]);
  const run=async name=>(await db.query(queries.find(s=>s.includes(name)))).rows;
  await db.exec(`CREATE SCHEMA estudo;
    CREATE TABLE estudo.produtos(id int,codigo text);
    CREATE TABLE estudo.solicitacoes(id int,kind text,produto_id int,criado_em timestamptz);
    CREATE TABLE estudo.auditoria_comercial(entidade_id int,acao text,entidade text,ator_id int,detalhes jsonb,criado_em timestamptz);
    CREATE TABLE public.tb_log(log_item text,log_item_id text,site text,log_timestamp timestamp);
    CREATE TABLE estudo.pedidos_estudos(situacao text,criado_em timestamptz);
    INSERT INTO estudo.produtos VALUES(1,'anual-2026'),(2,'previa-2026-q3');
    INSERT INTO estudo.solicitacoes VALUES (1,'EDITORIAL',1,now()-interval '6 hours'),(2,'PROFISSIONAL',1,now()),(3,'EDITORIAL',1,now()-interval '36 days'),(4,'EDITORIAL',2,now());
    INSERT INTO estudo.auditoria_comercial VALUES (1,'ANNUAL_INQUIRY_REVIEW','request',1,'{"stage":"ANSWERED"}',now()-interval '4 hours'),
    (1,'ANNUAL_INQUIRY_REVIEW','request',1,'{"stage":"ANSWERED"}',now()),(3,'STUDY_DELIVERY','study_delivery',2,'{}',now()),(3,'STUDY_DELIVERY','study_delivery',2,'{}',now());
    INSERT INTO public.tb_log VALUES ('estudo_visita','brasil-2026','RR',now()),('estudo_visita','brasil-2026','RR',now()),('estudo_aviso','brasil-2026','TEST',now()),
    ('estudo_leitura','outro','RR',now()),('estudo_visita','brasil-2026','RR',now()-interval '45 days');
    INSERT INTO estudo.pedidos_estudos VALUES ('PAGO',now()),('ESTORNADO',now()),('CANCELADO',now()),('PENDENTE',now()),('PAGO',now()-interval '40 days');`);
  const [reply]=await run('WITH first_reply');
  assert.deepEqual([+reply.submitted,+reply.press,+reply.answered,+reply.hours],[2,1,1,2]);
  const visits=await run('public.tb_log');
  assert.equal(visits.length,1);assert.equal(+visits[0].total,2);
  const [usage]=await run('STUDY_DELIVERY');
  assert.deepEqual([+usage.deliveries,+usage.users],[2,1]);
  const [orders]=await run('pedidos_estudos');
  assert.deepEqual([+orders.paid,+orders.refunds],[1,1]);
});
