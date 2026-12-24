const {test, before, after, beforeEach, afterEach} = require('node:test');
const assert = require('node:assert/strict');
const {readFileSync} = require('node:fs');
const path = require('node:path');
const {PGlite} = require('@electric-sql/pglite');

const read = file => readFileSync(path.resolve(__dirname, '../../portal/runtv', file), 'utf8');
const source = read('report.cfm');
const sql = source.match(/\/\* begin-runtv \*\/([\s\S]+?)\/\* end-runtv \*\//)[1];
const keys = [];
const statement = sql.replace(/(?<!:):(de|ate|busca|produto|pagina)\b/g, (_, key) => '$' + keys.push(key));
let db;

before(async () => {
  db = new PGlite();
  await db.exec(`
    SET TIME ZONE 'America/Sao_Paulo';
    CREATE TABLE public.tb_leads (
      id_lead serial PRIMARY KEY, nome varchar, email varchar NOT NULL, telefone varchar,
      data_inclusao timestamp DEFAULT now() NOT NULL, body varchar, empresa varchar
    );
  `);
  await db.exec(`CREATE TABLE public.tb_log (
    id_log serial PRIMARY KEY, log_item varchar(64), log_item_id varchar, site varchar,
    log_user varchar(512), log_timestamp timestamp DEFAULT now()
  )`);
});
after(async () => { await db?.close(); });
beforeEach(async () => { await db.exec('BEGIN'); });
afterEach(async () => { await db.exec('ROLLBACK'); });

async function report(filters = {}) {
  const params = {de:'', ate:'', busca:'', produto:'todos', pagina:1, ...filters};
  const {rows} = await db.query(statement, keys.map(key => params[key]), {
    paramTypes: keys.map(key => key === 'pagina' ? 23 : 1043)
  });
  assert.equal(rows.length, 1);
  return JSON.parse(rows[0].payload);
}

// Simulação com os dois formatos publicados e a assinatura anterior do pacote.
const prefixes = {
  runtv: 'Produto: RunTV\nOrigem: /runtv/\nA proposta contempla os dados ao vivo, os grafismos e os aplicativos do RunTV.',
  pacote: 'Produto: Pacote RunTV\nOrigem: /runtv/pacote/\nO pacote reúne a tecnologia do RunTV, a transmissão pelo canal Corrida no Ar e a produção da Focus Vídeo.',
  legado: 'Orçamento detalhado do pacote de transmissão com o RunTV, o Canal Corrida no Ar e a Produção de Vídeo.'
};
const contact = {nome:'Ana Silva', email:'teste@example.org', telefone:'+55 (48) 99999-1234'};
async function lead(evento, produto, recebido, crlf = false) {
  const body = prefixes[produto] ? [prefixes[produto], 'Evento: ' + evento, 'Data prevista: 18/07/2030']
    .join('\n').replaceAll('\n', crlf ? '\r\n' : '\n') : produto;
  await db.query(`INSERT INTO public.tb_leads (nome,email,telefone,empresa,body,data_inclusao)
    VALUES ($1,$2,$3,$4,$5,coalesce($6::timestamp,now()))`,
    [contact.nome, contact.email, contact.telefone, evento, body, recebido ?? null]);
}

test('o menu oferece o RunTV em Marketing e audiência, no grupo de relacionamento', () => {
  const nav = read('../../includes/estrutura/sidenav.cfm');
  const links = nav.split('href="/portal/runtv/"');
  assert.equal(links.length, 2);
  const headings = links[0].matchAll(/<span class="sidenav-subheading[^>]*>([^<]*)<\/span>/g);
  assert.equal([...headings].at(-1)[1], 'Marketing e audiência');
  const groups = links[0].matchAll(/business-sidenav-subgroup-label"><span>([^<]*)<\/span>/g);
  assert.equal([...groups].at(-1)[1], 'Audiência e relacionamento');
});

test('a página e o relatório exigem o administrador da plataforma fora da simulação', () => {
  for (const file of [read('index.cfm'), source]) {
    const start = file.split(/queryExecute\s*\(|<!DOCTYPE html>/i)[0];
    for (const guard of ['backend_login', 'require_admin', 'require_real_platform_context']) {
      assert.ok(start.includes('/' + guard + '.cfm'), guard);
    }
  }
  assert.match(source, /private,\s*no-store/i);
});

test('reconhece o pacote antigo e os dois formulários, excluindo os demais contatos', async () => {
  await lead('Primeira', 'legado');
  await lead('Segunda', 'pacote', null, true);
  await lead('Terceira', 'runtv');
  await lead('RunTV', null);
  await lead('Outro', 'Gostaria de conhecer o RunTV.');
  await lead('Outro', 'Texto\n' + prefixes.pacote);
  await lead('Outro', 'Produto: RunTV\nOrigem: /runtv/pacote/\nEvento: Outro\nData prevista: 18/07/2030');
  const result = await report();
  assert.deepEqual([result.total, result.runtv, result.pacote, result.recentes], [3, 1, 2, 3]);
  assert.deepEqual(result.pedidos.map(p => [p.evento, p.produto, p.prevista]), [
    ['Terceira','runtv','18/07/2030'], ['Segunda','pacote','18/07/2030'], ['Primeira','pacote','18/07/2030']
  ]);
  const filtered = await report({produto:'pacote'});
  assert.deepEqual([filtered.total, filtered.runtv, filtered.pacote], [2, 0, 2]);
});

test('filtra por recebimento, inclui os dois dias inteiros e não expõe o texto original', async () => {
  await lead('Antes', 'pacote', '2026-12-15 23:59:59');
  await lead('Início', 'runtv', '2026-12-16 00:00:00');
  await lead('Fim', 'pacote', '2026-12-17 23:59:59.999');
  await lead('Depois', 'runtv', '2026-12-18 00:00:00');
  const result = await report({de:'2026-12-16', ate:'2026-12-17'});
  assert.equal(result.total, 2);
  assert.deepEqual(result.pedidos.map(p => p.evento), ['Fim', 'Início']);
  assert.deepEqual(result.pedidos[0], {
    ...contact, evento:'Fim', produto:'pacote', prevista:'18/07/2030', recebido:'17/12/2026 23:59',
    comercial:null, organizador:null
  });
  assert.equal((await report({de:'2026-12-17', produto:'runtv'})).total, 1);
  assert.equal((await report({ate:'2026-12-16'})).total, 2);
});

test('a busca aceita evento, contato, e-mail e dígitos do WhatsApp, com curingas literais', async () => {
  await lead('São José 100%', 'runtv');
  await lead('Outra corrida', 'pacote');
  for (const busca of ['100%', 'josé', 'SILVA', 'TESTE@', '48999991234']) {
    assert.equal((await report({busca, produto:'runtv'})).total, 1, busca);
  }
  assert.equal((await report({busca:'%'})).total, 1);
  const empty = await report({busca:'_'});
  assert.deepEqual([empty.total, empty.pagina, empty.paginas, empty.pedidos], [0, 1, 1, []]);
});

test('conta sete dias de calendário e pagina sem repetir empates de horário', async () => {
  for (let i = 1; i <= 22; i++) await lead('Prova ' + i, 'runtv');
  await db.exec(`UPDATE public.tb_leads SET data_inclusao = current_date - 6 WHERE empresa = 'Prova 2';
                 UPDATE public.tb_leads SET data_inclusao = current_date - 7 WHERE empresa = 'Prova 1';`);
  const first = await report();
  const last = await report({pagina:999});
  assert.deepEqual([first.total, first.recentes, first.pagina, first.paginas, first.pedidos.length], [22, 21, 1, 2, 20]);
  assert.deepEqual([last.total, last.pagina, last.pedidos.length], [22, 2, 2]);
  assert.deepEqual([...first.pedidos, ...last.pedidos].map(p => p.evento),
    Array.from({length:22}, (_, i) => 'Prova ' + (22 - i)));
});

test('separa os destinatários, usa o último evento de cada um e oculta identificadores', async () => {
  await lead('Etapa com envio', 'pacote');
  await lead('Etapa sem histórico', 'runtv');
  const {rows:[{id_lead}]}=await db.query("SELECT id_lead FROM tb_leads WHERE empresa='Etapa com envio'");
  const add = async (destino, envio, entrega) => {
    const doc = {id_lead,destino,envio,entrega,message_id:'<privado-'+destino+'>',
      enviado_em:Date.parse('2026-12-18T18:30:04Z')/1000,
      entrega_em:entrega==='entregue'?Date.parse('2026-12-18T18:32:00Z')/1000:null};
    await db.query("INSERT INTO tb_log(log_item,site,log_user,log_item_id) VALUES('runtv_orcamento_email','RunTV','RunTV',$1)",[JSON.stringify(doc)]);
  };
  await add('comercial','aceito','pendente');
  await add('organizador','falha','pendente');
  await add('comercial','enviado','entregue');
  await db.exec("INSERT INTO tb_log(log_item,site,log_user,log_item_id) VALUES('runtv_orcamento_email','RunTV','RunTV','invalid'), ('outro','RunTV','RunTV','404')");
  const result=await report();
  assert.equal(result.total,2);
  const [first,second]=result.pedidos;
  assert.equal(first.comercial,null);
  assert.equal(first.organizador,null);
  assert.deepEqual(second.comercial,{envio:'enviado',entrega:'entregue',enviado_em:'18/12/2026 15:30',entrega_em:'18/12/2026 15:32'});
  assert.equal(second.organizador.envio,'falha');
  assert.equal(second.organizador.entrega_em,null);
  assert.doesNotMatch(JSON.stringify(result),/message_id|privado-|tentativas|proxima_consulta/);
});

test('a conciliação recusa evento obsoleto ou repetido e preserva o envio anterior', async () => {
  const service=read('../../services/RunTVQuoteMail.cfc');
  const latest=service.match(/function latestEvents\(\)\s*\{\s*return "([^"]+)"/)[1];
  const args=[];
  const sql=service.split('/* begin-runtv-update */')[1].split('/* end-runtv-update */')[0]
    .replace('" & latestEvents() & "',latest)
    .replace(/:(id|destino|msg|sent|accepted|delivery|occurred|oldlog)\b/g,(_,key)=>'$'+args.push(key));
  const save=async item=>db.query(sql,args.map(k=>item[k]));
  await lead('Simulação do histórico','runtv');
  const {rows:[{id_lead:id}]}=await db.query('SELECT id_lead FROM tb_leads');
  const start=Math.floor(Date.now()/1000);
  const pending={id,destino:'comercial',msg:'<simulacao@example.org>',accepted:start,sent:0,delivery:'',occurred:0,oldlog:0};
  await save(pending);
  const {rows:[{id_log:oldlog}]}=await db.query('SELECT id_log FROM tb_log');
  await save({...pending,oldlog,accepted:0,sent:start,delivery:'entregue',occurred:start+1});
  await save({...pending,oldlog,delivery:'adiada'});
  await save({...pending,destino:'organizador'});
  const {rows}=await db.query("SELECT log_item_id::jsonb AS event FROM tb_log ORDER BY id_log");
  assert.equal(rows.length,2);
  assert.equal(rows[0].event.envio,'aceito');
  assert.equal(rows[1].event.entrega,'entregue');
  assert.equal(rows[1].event.proxima_consulta,null);
  assert.equal(rows[1].event.envio,'enviado');
  assert.equal((await report()).pedidos[0].organizador,null);
});

// Execute the service's actual statements in a disposable PostgreSQL database.
const mail = read('../../services/RunTVQuoteMail.cfc');
const latestEvents = mail.match(/function latestEvents\(\)\s*\{\s*return "([^"]+)"/)[1];
async function candidates(historical=true) {
  const body = mail.split('function candidates(')[1].split('private void function')[0];
  const branches = [...body.matchAll(/\bsource = "([^"]+)"/g)];
  const orders = body.match(/var pageOrder = historical \? "([^"]+)" : "([^"]+)"/);
  const query = body.split('return queryExecute("')[1].split('",{},variables.db)')[0]
    .replace('" & latestEvents() & "', latestEvents)
    .replace('" & source & "', branches[historical ? 1 : 0][1])
    .replace('" & pageOrder & "', orders[historical ? 1 : 2]);
  return (await db.query(query)).rows;
}
async function progress(row) {
  const args=[];
  const statement=mail.split('/* begin-runtv-cursor */')[1].split('/* end-runtv-cursor */')[0]
    .replace(/:(id_lead|destino)\b/g,(_,key)=>'$'+args.push(key));
  await db.query(statement,args.map(k=>row[k]));
}
const pair=row=>row.id_lead+'-'+row.destino;
async function missing(count) {
  await db.query(`INSERT INTO tb_leads(empresa,email,body,data_inclusao)
    SELECT 'Teste '||i,i||'@example.invalid',$1,localtimestamp-(i+1)*interval '10 minutes'
    FROM generate_series(1,$2::integer) AS i`,[prefixes.runtv,count]);
}
test('a busca histórica chega ao 11º pedido mesmo sem receber nenhum recibo',async()=>{
  await missing(11);
  const first=await candidates();
  assert.equal(first.length,20);
  assert.equal(new Set(first.map(x=>x.id_lead)).size,10);
  assert.deepEqual((await candidates()).map(pair),first.map(pair),'a leitura não avança o histórico');
  await progress(first.at(-1));
  const last=await candidates();
  assert.equal(last.length,2);
  assert.equal(new Set([...first,...last].map(pair)).size,22);
  await progress(last.at(-1));
  assert.deepEqual((await candidates()).map(pair),first.map(pair),'o ciclo seguinte revê inconclusivos');
  assert.deepEqual(await candidates(false),[],'o cursor não vira envio na fila normal');
  for (const entry of (await report()).pedidos) {
    assert.equal(entry.comercial,null);
    assert.equal(entry.organizador,null);
  }
  for (const row of (await db.query('SELECT log_item_id::jsonb AS doc FROM tb_log')).rows)
    assert.deepEqual(Object.keys(row.doc).sort(),['destino','id_lead']);
});
test('uma página interrompida entre dois destinatários retoma o próximo mesmo com mudanças na fila',async()=>{
  await missing(23);
  const first=await candidates();
  await progress(first[2]);
  await missing(1);
  await db.query(`INSERT INTO tb_log(log_item,site,log_user,log_item_id)
    VALUES ('runtv_orcamento_email','RunTV','RunTV',$1)`,
    [JSON.stringify({id_lead:first[2].id_lead,destino:first[2].destino,proxima_consulta:1})]);
  const next=await candidates();
  assert.deepEqual(next.slice(0,17).map(pair),first.slice(3).map(pair));
  assert.deepEqual((await candidates(false)).map(pair),[pair(first[2])]);
  await progress(next.at(-1));
  const third=await candidates();
  await progress(third.at(-1));
  const last=await candidates();
  assert.equal(new Set([...first.slice(0,3),...next,...third,...last].map(pair)).size,46);
  await progress(last.at(-1));
  const restart=await candidates();
  assert.equal(restart[0].id_lead,first[0].id_lead+1);
  assert.ok(!restart.some(r=>pair(r)===pair(first[2])));
});
