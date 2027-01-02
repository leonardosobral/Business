// node --test _codex/tests/todosantodia-distancias.test.cjs (requer @electric-sql/pglite)
const {test, before, beforeEach, after} = require('node:test');
const assert = require('node:assert/strict');
const {readFileSync} = require('node:fs');
const {join} = require('node:path');
const {PGlite} = require('@electric-sql/pglite');

const read = path => readFileSync(join(__dirname, path), 'utf8');
// A instância em memória usa uma única conexão.
const migration = (suffix = '') => read('../sql/2027-01-01_tsd_distancias' + suffix + '.sql')
  .replace(/(INDEX) CONCURRENTLY /g, '$1 ');
const service = read('../../services/TodoSantoDiaDistanceReview.cfc');
const [list, save, history] = [...service.matchAll(/queryExecute\("([^"]+)"/g)].map(m => m[1]);
const [defaultScope, byId, byName] = [...service.matchAll(/scopeSql = "([^"]+)"/g)].map(m => m[1]);
const [all, flagged, byState] = [...service.matchAll(/selectedSql = "([^"]+)"/g)].map(m => m[1]);

let db;
async function query(sql, params = {}) {
  const args = [], paramTypes = [];
  const bound = sql.replace(/(?<!:):([a-z_]\w*)/gi, (_, key) => {
    assert.ok(Object.hasOwn(params, key), 'Parâmetro ausente ' + key);
    paramTypes.push(['meters','adminId','pageSize','pageIndex'].includes(key) ? 23 : 1043);
    return '$' + args.push(params[key]);
  });
  return (await db.query(bound, args, {paramTypes})).rows;
}

const page = (scope = defaultScope, selected = all, params = {}) =>
  query(list.replace('#scopeSql#', scope).replace('#selectedSql#', selected), {pageIndex: 0, pageSize: 2, ...params});
const review = (activityId, state, expectedRevision = 0, meters = null) => query(save, {
  activityId: String(activityId), state, expectedRevision: String(expectedRevision), meters,
  reason: 'Revisão de teste', adminId: 7
});
const totals = () => query(`
  SELECT count(*) AS runs, count(DISTINCT (athlete_id, activity_date)) AS days,
         sum(effective_meters)::float8 AS meters
  FROM tsd_distancias_lua_2026`);

before(async () => {
  db = new PGlite();
  await db.exec(`
    CREATE ROLE runner;
    CREATE TABLE tb_usuarios (id integer PRIMARY KEY, strava_id bigint, name text);
    CREATE TABLE tb_usuarios_gestao (id_usuario integer, ativo boolean, excluido boolean);
    CREATE TABLE desafios (id_usuario integer, desafio text, status text, data_inscricao date);
    CREATE TABLE tb_strava_activities (
      activity_id bigint PRIMARY KEY, athlete_id bigint, activity_date date, type text,
      distance double precision, strava_raw jsonb
    );
    INSERT INTO tb_usuarios VALUES (1,101,'Teste A'),(2,102,'@'),(3,101,'Conta duplicada'),
      (4,104,'Inativo'),(5,105,'Excluído'),(6,106,'Novo'),(7,107,'Pendente'),(8,108,'Outro');
    INSERT INTO tb_usuarios_gestao VALUES (4,false,false),(5,true,true);
    INSERT INTO desafios SELECT id,'todosantodia','C','2026-01-01' FROM tb_usuarios WHERE id <= 5;
    INSERT INTO desafios VALUES (1,'todosantodia','C','2026-01-02'),(6,'todosantodia','C','2027-01-01'),
      (7,'todosantodia','P','2026-01-01'),(8,'outro','C','2026-01-01');
  `);
  await db.exec(migration('_indice'));
  await db.exec(migration());
});

after(async () => { if (db) await db.close(); });
beforeEach(async () => {
  await db.exec(`
    TRUNCATE tb_strava_activities, tsd_distancia_revisoes RESTART IDENTITY;
    INSERT INTO tb_strava_activities VALUES
      (11,101,'2026-01-01','Run',1000,'{"distance":1000000,"manual":true}'),
      (12,101,'2026-01-02','TrailRun',250000,'{"flagged":true,"distance":250000}'),
      (13,101,'2026-01-03','VirtualRun',2500.5,'{}'),
      (14,102,'2026-01-01','Run',4000,'{"flagged":true}');
  `);
});

test('a missão soma uma vez por atividade e conserva as regras de inscrição, tipo, distância e exclusão', async () => {
  await db.exec(`
    INSERT INTO tb_strava_activities SELECT id, id+80, '2026-01-02','Run',5000,'{"flagged":true}'
      FROM generate_series(24,29) id;
    INSERT INTO tb_strava_activities VALUES
      (31,101,'2025-12-31','Run',2000,'{}'), (32,101,'2027-01-01','Run',2000,'{}'),
      (33,101,'2026-01-01','Ride',5000,'{"flagged":true}'), (34,101,'2026-01-02','Run',989,'{"flagged":true}'),
      (35,101,'2026-01-03','Run','Infinity','{}'),
      (36,101,'2026-01-03','Run',2000,'{"aspect_type":"delete","event_time":1798052006}'),
      (37,101,'2026-01-03','Run',990,'{"aspect_type":"delete","event_time":1798052005}');
  `);
  assert.deepEqual(await totals(), [{runs:5, days:4, meters:6490.5}]);
  assert.deepEqual(await review(34, 'revisao'), []);
  const [row] = await page(byId, all, {activityId:'14'});
  assert.equal(row.athlete_name, 'Atleta');
});

test('correção e revisão sobrevivem a atualização e reimportação pelo mesmo atleta sem perder dias', async () => {
  await review(11, 'corrigida', 0, 1000);
  await review(12, 'revisao');
  const beforeSync = await totals();
  assert.deepEqual(beforeSync, [{runs:4, days:4, meters:5500.5}]);
  await db.exec(`
    UPDATE tb_strava_activities SET distance=1000000 WHERE activity_id=11;
    DELETE FROM tb_strava_activities WHERE activity_id=12;
    INSERT INTO tb_strava_activities VALUES (12,101,'2026-01-02','Run',349000,'{"flagged":false}');
  `);
  assert.deepEqual(await totals(), beforeSync);
  const [manual] = await page(byId, all, {activityId:'11'});
  assert.equal(Number(manual.original_meters), 1000000);
  assert.equal(Number(manual.effective_meters), 1000);
  const [pending] = await page(defaultScope, byState, {state:'revisao'});
  assert.equal(pending.activity_id, 12);
  assert.equal(pending.flagged, false);
  await db.exec('UPDATE tb_strava_activities SET athlete_id=102 WHERE activity_id=12');
  assert.equal(Number((await page(byId, all, {activityId:'12'}))[0].effective_meters), 349000);
});

test('liberar original, corrigir e voltar ao automático respeita a sinalização atual do Strava', async () => {
  const [released] = await review(12, 'original');
  assert.equal((await totals())[0].meters, 254500.5);
  const [corrected] = await review(12, 'corrigida', released.revision_id, 4123);
  assert.equal((await totals())[0].meters, 8623.5);
  await review(12, 'automatico', corrected.revision_id);
  assert.equal((await totals())[0].meters, 5500.5);
  await db.exec(`UPDATE tb_strava_activities SET strava_raw='{"flagged":false}' WHERE activity_id=12`);
  assert.equal((await totals())[0].meters, 254500.5);
  const audit = await query(history, {activityId:'12'});
  assert.deepEqual(audit.map(r => r.state), ['automatico','corrigida','original']);
  assert.ok(audit.every(r => r.admin_id === 7));
});

test('uma revisão por versão anterior, com validação da distância no banco', async () => {
  await review(12, 'revisao');
  assert.deepEqual(await review(12, 'original'), []);
  await assert.rejects(db.exec(`
    INSERT INTO tsd_distancia_revisoes (activity_id,athlete_id,state,reason,previous_revision)
    VALUES (12,101,'original','Segundo envio',0)`), {code:'23505'});
  await assert.rejects(review(11, 'corrigida', 0, 999), {code:'23514'});
  await assert.rejects(review(11, 'corrigida'), {code:'23514'});
  await assert.rejects(review(11, 'revisao', 0, 1000), {code:'23514'});
});

test('lista reúne sinalizadas e revisadas, busca inclui as comuns e preserva totais com filtro vazio', async () => {
  await review(11, 'corrigida', 0, 1000);
  assert.deepEqual((await page()).map(r => r.activity_id), [11,12]);
  assert.deepEqual((await page(defaultScope, all, {pageIndex:10})).map(r => r.activity_id), [14]);
  assert.deepEqual((await page(defaultScope, flagged)).map(r => r.activity_id), [12,14]);
  assert.equal((await page(byName, all, {term:'tesTE'}))[0].n_all, 3);
  assert.equal((await page(byId, all, {activityId:'13'}))[0].activity_id, 13);
  const [empty] = await page(defaultScope, byState, {state:'original'});
  assert.equal(empty.n_matches, 0);
  assert.equal(empty.n_all, 3);
});

test('runner lê somente os ajustes, sem acesso ao motivo nem permissão de escrita', async () => {
  await review(11, 'corrigida', 0, 1000);
  await db.exec('SET ROLE runner');
  try {
    const rows = await query('SELECT * FROM tsd_distancia_ajustes');
    assert.equal(rows.length, 3);
    assert.ok(rows.every(r => Number(r.metros) === 1000 && !('reason' in r) && !('admin_id' in r)));
    await assert.rejects(query('SELECT * FROM tsd_distancia_revisoes'), {code:'42501'});
    await assert.rejects(query('SELECT * FROM tsd_distancias_lua_2026'), {code:'42501'});
    await assert.rejects(query('DELETE FROM tsd_distancia_revisoes'), {code:'42501'});
  } finally {
    await db.exec('RESET ROLE');
  }
});

test('reversão remove visões e índice parcial sem apagar as decisões', async () => {
  await review(11, 'corrigida', 0, 1000);
  await db.exec('BEGIN');
  try {
    await db.exec(migration('_reverter'));
    assert.equal((await query(history, {activityId:'11'}))[0].corrected_meters, 1000);
    assert.deepEqual(await query(`SELECT to_regclass('tsd_distancia_ajustes') AS view_name,
      to_regclass('tb_strava_activities_tsd_flagged_idx') AS index_name`), [{view_name:null,index_name:null}]);
  } finally {
    await db.exec('ROLLBACK');
  }
});
