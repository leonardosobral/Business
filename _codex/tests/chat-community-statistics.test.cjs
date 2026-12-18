const {test, before, after, beforeEach, afterEach} = require('node:test');
const assert = require('node:assert/strict');
const {readFileSync, existsSync} = require('node:fs');
const path = require('node:path');
const {PGlite} = require('@electric-sql/pglite');

const business = path.resolve(__dirname, '../..');
const checkout = path.resolve(business, '../RoadRunners');
const rr = process.env.RR_ROOT || checkout;
const read = (root, file) => readFileSync(path.resolve(root, file), 'utf8');
const migration = name => '_codex/sql/migrations/' + name + '.sql';
const install = read(rr, migration('2026-12-17_chat_message_views')).replace(/^BEGIN;/,'').replace(/COMMIT;\s*$/,'');
const send = read(rr, 'includes/backend/backend_chat_groups.cfm');
const snapshot = send.match(/queryExecute\("\s*(INSERT INTO public\.tb_chat_grupo_mensagem_publico\b[^"]+)"/i)[1];
const panel = read(business, 'administracao/chat/grupos-especiais/includes/statistics.cfm');
const metrics = panel.match(/(posts AS\s*\([^"]+)"/i)[1];
const stats = 'WITH ' + panel.match(/sgRecorded="([^"]+)"/)[1] + ',' + metrics;
const legacy = 'WITH ' + panel.match(/sgLegacy="([^"]+)"/)[1] + ',' + metrics;

let db;
// Execute the actual CFML queries with PostgreSQL parameters, preserving ::casts.
async function run(sql, params) {
  const values = [];
  const paramTypes = [];
  const bound = sql.replace(/(?<!:):([a-z_]\w*)/gi, (_, key) => {
    assert.ok(Object.hasOwn(params, key), 'Unexpected SQL parameter ' + key);
    values.push(params[key]);
    // Match JDBC types for bigint IDs, varchar source and integer pagination.
    paramTypes.push(key.endsWith('_id') ? 20 : key === 'source_type' ? 1043 : 23);
    return '$' + values.length;
  });
  return (await db.query(bound, values, {paramTypes})).rows;
}
const report = filters => run(stats, {
  group_id:0, period_days:0, source_type:'todas', page_offset:0, page_size:12, ...filters
});

before(async () => {
  db = new PGlite();
  await db.exec(`
    SET TIME ZONE 'America/Sao_Paulo';
    CREATE ROLE runner;
    CREATE ROLE runner_dba;
    CREATE TABLE tb_usuarios (id integer PRIMARY KEY);
    CREATE TABLE tb_chat_mensagem (id_chat_mensagem bigint PRIMARY KEY);
    INSERT INTO tb_usuarios SELECT generate_series(1,13);
  `);
  // A deployment candidate may only contain the new migration and changed CFML.
  for (const name of ['2026-08-11_chat_grupos', '2026-08-13_chat_grupos_especiais',
                      '2026-10-08_chat_channel_media_links', '2026-10-12_chat_message_reactions']) {
    const file = migration(name);
    await db.exec(read(existsSync(path.join(rr, file)) ? rr : checkout, file));
  }
  await db.exec(`
    INSERT INTO tb_chat_grupo (id_chat_grupo,slug,nome,modo,id_dono) VALUES
      (11,'avisos','Avisos','channel',1),(12,'grupo','Grupo','chat',1),(13,'solo','Solo','chat',1);
    INSERT INTO tb_chat_grupo_especial (id_chat_grupo,codigo,nome_normalizado,regra,status,criado_por,atualizado_por)
      VALUES (12,'grupo','grupo','{}','active',1,1);
    INSERT INTO tb_chat_grupo_membro (id_chat_grupo,id_usuario,created_at,ultima_mensagem_lida_id,ultima_leitura_em)
      SELECT 11,id,now()-interval '60 days',101,now() FROM tb_usuarios;
    UPDATE tb_chat_grupo_membro SET silenciado=true WHERE id_usuario=2;
    UPDATE tb_chat_grupo_membro SET ultima_mensagem_lida_id=110 WHERE id_usuario=3;
    UPDATE tb_chat_grupo_membro SET ultima_leitura_em=NULL WHERE id_usuario=4;
    UPDATE tb_chat_grupo_membro SET ultima_mensagem_lida_id=99 WHERE id_usuario=5;
    UPDATE tb_chat_grupo_membro SET ultima_leitura_em=now()-interval '50 days' WHERE id_usuario=6;
    UPDATE tb_chat_grupo_membro SET status='pending' WHERE id_usuario=7;
    UPDATE tb_chat_grupo_membro SET status='removed' WHERE id_usuario=8;
    UPDATE tb_chat_grupo_membro SET bloqueado_moderacao=true WHERE id_usuario=9;
    UPDATE tb_chat_grupo_membro SET elegibilidade_status='ineligible' WHERE id_usuario=10;
    UPDATE tb_chat_grupo_membro SET aprovado_em=now()-interval '20 days' WHERE id_usuario=11;
    UPDATE tb_chat_grupo_membro SET status='left' WHERE id_usuario=12;
    UPDATE tb_chat_grupo_membro SET created_at=now()-interval '2 days' WHERE id_usuario=13;
    INSERT INTO tb_chat_grupo_membro (id_chat_grupo,id_usuario,created_at,ultima_mensagem_lida_id,ultima_leitura_em)
      VALUES (12,2,now()-interval '60 days',102,now()),(13,1,now()-interval '60 days',103,now());
    INSERT INTO tb_chat_grupo_mensagem (id_chat_grupo_mensagem,id_chat_grupo,id_remetente,tipo,conteudo,created_at,removida_em)
      VALUES (101,11,1,'text','Aviso',now()-interval '40 days',NULL),
             (102,12,1,'text','Grupo',now()-interval '39 days',NULL),
             (103,13,1,'text','Sem destinatários',now()-interval '38 days',NULL),
             (104,11,1,'system','Entrada',now()-interval '37 days',NULL),
             (105,11,1,'text','Removida',now()-interval '36 days',now());
  `);
  await db.exec(install);
});
after(async () => { await db?.close(); });
beforeEach(async () => { await db.exec('BEGIN'); });
afterEach(async () => { await db.exec('ROLLBACK'); });

const audiences = async () => (await db.query(`
  SELECT id_chat_grupo_mensagem::int,participantes,leituras_estimadas
  FROM tb_chat_grupo_mensagem_publico ORDER BY 1
`, [], {rowMode:'array'})).rows;

test('a estimativa exclui o autor, entradas tardias e marcadores sem leitura válida e fica congelada', async () => {
  const original = [[101,5,2],[102,1,1],[103,0,0]];
  assert.deepEqual(await audiences(), original);
  await db.exec(`
    UPDATE tb_chat_grupo_membro SET ultima_leitura_em=now(),ultima_mensagem_lida_id=300;
    UPDATE tb_chat_grupo_membro SET status='left' WHERE id_usuario=2;
  `);
  await db.exec(install);
  assert.deepEqual(await audiences(), original);
  assert.deepEqual((await db.query('SELECT * FROM tb_chat_grupo_mensagem_visualizacao')).rows, []);
});

async function publish() {
  await db.exec(`
    INSERT INTO tb_chat_grupo_mensagem (id_chat_grupo_mensagem,id_chat_grupo,id_remetente,conteudo,created_at)
      VALUES (201,11,1,'Com links',now()-interval '10 days'),
             (202,12,1,'Sem visualizações',now()-interval '1 day'),
             (203,11,1,'Depois removida',now()-interval '12 hours');
  `);
  for (const message_id of [201,202,203]) await run(snapshot, {message_id});
  await db.exec('UPDATE tb_chat_grupo_mensagem SET removida_em=now() WHERE id_chat_grupo_mensagem=203');
}

test('o público do envio inclui silenciados, é idempotente e permanece medido quando a migração é repetida', async () => {
  await publish();
  await db.exec("UPDATE tb_chat_grupo_membro SET status='left'");
  await run(snapshot, {message_id:201});
  await db.exec(install);
  assert.deepEqual((await audiences()).slice(3), [[201,6,null],[202,1,null],[203,7,null]]);
});

test('uma pessoa conta uma vez por publicação e as janelas acumulam apenas primeiras visualizações', async () => {
  await publish();
  await db.exec(`
    INSERT INTO tb_chat_grupo_mensagem_visualizacao (id_chat_grupo_mensagem,id_usuario,primeira_em)
      SELECT 201,viewer,created_at+delay*interval '1 hour'
      FROM tb_chat_grupo_mensagem CROSS JOIN (VALUES (2,1),(3,24),(4,48),(5,168),(6,169)) AS v(viewer,delay)
      WHERE id_chat_grupo_mensagem=201;
    INSERT INTO tb_chat_grupo_mensagem_visualizacao (id_chat_grupo_mensagem,id_usuario)
      VALUES (201,2) ON CONFLICT DO NOTHING;
    INSERT INTO tb_chat_mensagem_reacao (id_chat_grupo_mensagem,id_usuario,reacao)
      VALUES (201,1,'like'),(201,2,'like'),(201,3,'trophy'),(203,2,'claps');
    INSERT INTO tb_chat_grupo_mensagem_link (id_chat_grupo_mensagem,url,total_cliques)
      VALUES (201,'https://example.org/a',4),(201,'https://example.org/b',6),
             (101,'https://example.org/c',2),(203,'https://example.org/d',500);
  `);
  const rows = await report();
  assert.deepEqual(rows.map(r => [r.message_id,r.measured,r.audience,r.reach]), [
    [202,1,1,0],[201,1,6,5],[103,0,0,0],[102,0,1,1],[101,0,5,2]
  ]);
  const post = rows[1];
  assert.deepEqual([post.v1,post.v24,post.v48,post.v168],[1,2,3,4]);
  assert.deepEqual([post.reactions,post.links,Number(post.clicks)],[2,2,10]);
  assert.equal(rows.some(row => 'conteudo' in row || 'id_usuario' in row || 'id_remetente' in row), false);
  const [first] = await report({page_size:1});
  assert.deepEqual([first.total_messages,first.measured_messages,first.total_views,
    first.total_estimated,first.total_reactions,first.total_clicks,first.total_links].map(Number),
    [5,2,5,3,2,12,3]);
});

test('o relatório filtra grupo, período e origem antes de calcular totais e paginar', async () => {
  await publish();
  const ids = async filters => (await report(filters)).map(r => r.message_id);
  assert.deepEqual(await ids({source_type:'estimadas'}), [103,102,101]);
  assert.deepEqual(await ids({source_type:'medidas'}), [202,201]);
  assert.deepEqual(await ids({group_id:11,period_days:30}), [201]);
  assert.deepEqual(await ids({period_days:7}), [202]);
  assert.deepEqual(await ids({group_id:12,source_type:'estimadas',period_days:30}), []);
  const [group] = await report({group_id:12,page_size:1,page_offset:1});
  assert.deepEqual([group.message_id,group.total_messages,group.total_estimated].map(Number), [102,2,1]);
  assert.deepEqual(await ids({page_size:2,page_offset:999}), [101]);
});

test('antes da instalação, a aba oferece apenas leituras estimadas sem depender das tabelas novas',async()=>{
  const rows=await run(legacy,{group_id:0,period_days:0,source_type:'todas',page_offset:0,page_size:12});
  assert.equal(rows.length,3);
  assert.equal(Number(rows[0].total_estimated),3);
  assert.equal(Number(rows[0].measured_messages),0);
  assert.doesNotMatch(legacy,/tb_chat_grupo_mensagem_(publico|visualizacao)/);
});
