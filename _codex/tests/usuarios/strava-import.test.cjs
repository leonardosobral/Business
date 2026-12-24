// Requires the sibling RoadRunners checkout and @electric-sql/pglite. No network or real accounts.
const {test} = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const {PGlite} = require('@electric-sql/pglite');

const read = file => fs.readFileSync(path.resolve(__dirname, '../../..', file), 'utf8');
const paged = read('../RoadRunners/api/strava/atualizar/paginacao.cfm');
const endpoint = read('../RoadRunners/api/strava/atualizar/index.cfm');
const service = read('../RoadRunners/services/FocoStravaSync.cfc');

// Use the statements from the two apps, substituting only CF bindings and the TSD branch.
function pageQuery(name) {
    const block = paged.match(new RegExp('<cfquery name="' + name + '"[^>]*>([^]*?)</cfquery>', 'i'));
    assert.ok(block, name);
    const keys = [];
    const sql = block[1].replace(/<cfqueryparam [^>]*value="#([^"]+)#"\s*\/>/gi,
        (_, key) => '$' + keys.push(key));
    return (db, values) => db.query(sql, keys.map(key => {
        assert.ok(Object.hasOwn(values, key), key);
        return values[key];
    }));
}
const write = pageQuery('qStravaWritten');
const detailed = pageQuery('qStravaDetailed');
const enqueue = service.match(/function enqueue\b[^]*?queryExecute\(\s*"([^"]+)"/i)[1]
    .replaceAll(':user_id', '$1').replaceAll(':activity_id', '$2').replaceAll(':start_epoch', '$3');
const tsd = read('desafios/includes/backend.cfm')
    .match(/WITH atletas AS \(\s*SELECT DISTINCT usr\.strava_id[^]*?HAVING bool_or\(entra_nos_totais\)[^\n]*\s*\)/i)[0]
    .replace(/<cfqueryparam [^>]+>/i, '$1')
    .replace(/<cfif VARIABLES\.challengeTag EQ "desafio365">[^]*?<cfelse>([^]*?)<\/cfif>/gi, '$1')
    .replace(/<cfif VARIABLES\.challengeTag EQ "todosantodia">([^]*?)<\/cfif>/gi, '$1')
    + ' SELECT atividades::int, frequencia_fechamento::int AS dias FROM atv';

test('Importação manual do Strava e apuração dos dois desafios', async t => {
    const db = new PGlite();
    t.after(() => db.close());
    await db.exec(`
        SET TIME ZONE 'UTC';
        CREATE TABLE tb_strava_activities (
            activity_id bigint PRIMARY KEY, athlete_id bigint, id_athlete_donation bigint,
            distance float, moving_time int, type text, start_date timestamp, activity_date date,
            title text, resource_state int, total_elevation_gain float, strava_raw jsonb,
            processed boolean, updated timestamp, activity_source text DEFAULT 'strava');
        CREATE TABLE tb_strava_foco_points (
            id_usuario int, activity_date date, activity_id bigint, status text DEFAULT 'pending',
            PRIMARY KEY (id_usuario, activity_date));
        CREATE TABLE tb_usuarios (id int PRIMARY KEY, strava_id bigint);
        CREATE TABLE desafios (id_usuario int, desafio text, status text, data_inscricao date);
        CREATE TABLE desafios_eventos (tag text, data_inicio date, data_fim date);
        INSERT INTO tb_usuarios VALUES (1, 12), (2, 13);
        INSERT INTO desafios VALUES (1, 'foco', 'C', '2024-02-02'), (1, 'todosantodia', 'C', '2024-02-01');
        INSERT INTO desafios_eventos VALUES ('foco', '2024-02-02', NULL);
        INSERT INTO tb_strava_activities (activity_id, athlete_id, resource_state, processed)
            VALUES (19, 12, 1, false);
    `);
    const start = '2024-02-02T01:10:00Z';
    const firstEpoch = Date.parse(start) / 1000;
    const queue = async (id, since = firstEpoch) => (await db.query(enqueue, [1, id, since])).rows.length;
    const score = async () => (await db.query(tsd, ['todosantodia'])).rows;
    const save = async (id, overrides = {}) => {
        const a = {id, athlete: {id: 12}, distance: 990, moving_time: 300, type: 'Run',
            start_date: start, start_date_local: start, name: 'Resumo', resource_state: 2,
            total_elevation_gain: 4, ...overrides};
        const values = Object.fromEntries(Object.entries(a).map(([key, value]) => ['atividade.' + key, value]));
        values['atividade.athlete.id'] = a.athlete.id;
        values['left(atividade.start_date_local,10)'] = a.start_date_local.slice(0, 10);
        values['serializeJSON(atividade)'] = JSON.stringify(a);
        return (await write(db, values)).rows.length;
    };
    async function scenario(name, run) {
        await t.test(name, async () => {
            await db.exec('BEGIN');
            try { await run(); } finally { await db.exec('ROLLBACK'); }
        });
    }

    await scenario('grava o instante de São Paulo e preserva o dia local e o webhook omitido', async () => {
        assert.doesNotMatch(endpoint, /UPDATE\s+(public\.)?tb_strava_activities\s+SET\s+processed/i);
        assert.equal(await save(1), 1);
        const rows = await db.query(`SELECT activity_id::int, start_date::text, activity_date::text, processed
            FROM tb_strava_activities ORDER BY activity_id`);
        assert.deepEqual(rows.rows, [
            {activity_id: 1, start_date: '2024-02-01 22:10:00', activity_date: '2024-02-02', processed: true},
            {activity_id: 19, start_date: null, activity_date: null, processed: false}
        ]);
    });

    await scenario('só completa o webhook da conta vinculada à atividade', async () => {
        assert.equal(await save(19, {athlete: {id: 13}}), 0);
        assert.equal(await queue(19), 0);
        assert.equal(await save(19), 1);
        assert.equal(await queue(19), 1);
        assert.deepEqual((await db.query('SELECT athlete_id::int, processed FROM tb_strava_activities')).rows,
            [{athlete_id: 12, processed: true}]);
    });

    await scenario('preserva detalhes e permite enfileirar o ponto sem repetir o crédito enviado', async () => {
        assert.match(paged, /stravaSyncResult\.preserved[^<]+<\/cfif>\s*<cfif URL\.desafio EQ "foco" AND VARIABLES\.focoStravaSync\.enqueue/i);
        await save(1, {resource_state: 3, name: 'Detalhada', distance: 1500});
        assert.equal(await save(1), 0);
        const check = athlete => detailed(db, {'atividade.id': 1, 'qPerfil.strava_id': athlete});
        assert.equal((await check(12)).rows.length, 1);
        assert.equal((await check(13)).rows.length, 0);
        assert.deepEqual((await db.query('SELECT title, distance, resource_state FROM tb_strava_activities WHERE activity_id=1')).rows,
            [{title: 'Detalhada', distance: 1500, resource_state: 3}]);
        assert.equal(await queue(1), 1);
        await db.exec("UPDATE tb_strava_foco_points SET status='sent'");
        assert.equal(await queue(1), 0);
        await save(2, {type: 'Ride'});
        assert.equal(await queue(2), 0);
        assert.deepEqual((await db.query('SELECT activity_id::int, status FROM tb_strava_foco_points')).rows,
            [{activity_id: 1, status: 'sent'}]);
    });

    await scenario('o TSD ignora exclusões explícitas inclusive em abonos e preserva outras corridas do dia', async () => {
        await save(1);
        await save(2, {athlete: {id: 14}});
        await db.exec("UPDATE tb_strava_activities SET id_athlete_donation=12 WHERE activity_id=2");
        assert.deepEqual(await score(), [{atividades: 2, dias: 1}]);
        await db.exec(`UPDATE tb_strava_activities SET strava_raw='{"aspect_type":"delete"}' WHERE activity_id=1`);
        assert.deepEqual(await score(), [{atividades: 1, dias: 1}]);
        await db.exec(`UPDATE tb_strava_activities SET strava_raw='{"aspect_type":"delete"}' WHERE activity_id=2`);
        assert.deepEqual(await score(), []);
        await db.exec('UPDATE tb_strava_activities SET strava_raw=NULL WHERE activity_id=1');
        assert.deepEqual(await score(), [{atividades: 1, dias: 1}]);
    });

    await scenario('o TSD apura corridas a partir de 990 m e conta cada dia uma vez', async () => {
        await save(1, {distance: 989.9});
        await save(2, {type: 'Ride'});
        assert.deepEqual(await score(), []);
        assert.equal(await queue(2), 1, 'o Foco também aceita pedal');
        await save(1);
        assert.deepEqual(await score(), [{atividades: 1, dias: 1}]);
        await save(3, {type: 'TrailRun'});
        await save(3, {type: 'TrailRun'});
        assert.deepEqual(await score(), [{atividades: 2, dias: 1}]);
        const later = '2024-02-03T01:10:00Z';
        await save(4, {type: 'VirtualRun', start_date: later, start_date_local: later});
        assert.equal(await queue(4), 1);
        assert.deepEqual(await score(), [{atividades: 3, dias: 2}]);
    });

    await scenario('o Foco exige origem, estado, vínculo, inscrição e período válidos', async () => {
        await save(1);
        assert.equal(await queue(1, firstEpoch + 1), 0);
        for (const sql of [
            "UPDATE tb_strava_activities SET activity_source='manual'",
            "UPDATE tb_strava_activities SET resource_state=1",
            `UPDATE tb_strava_activities SET strava_raw=strava_raw || '{"aspect_type":"delete"}'::jsonb`,
            "UPDATE tb_strava_activities SET activity_date=current_date+2",
            "UPDATE tb_usuarios SET strava_id=99",
            "UPDATE desafios SET status='P' WHERE desafio='foco'",
            "UPDATE desafios SET data_inscricao='2024-02-03'",
            "UPDATE desafios_eventos SET data_inicio='2024-02-03'",
            "UPDATE desafios_eventos SET data_fim='2024-02-01'"
        ]) {
            await db.exec('SAVEPOINT before_change; ' + sql);
            assert.equal(await queue(1), 0, sql);
            await db.exec('ROLLBACK TO before_change; RELEASE before_change');
        }
        await db.exec("UPDATE desafios_eventos SET data_fim='2024-02-02'");
        assert.equal(await queue(1), 1, 'início e fim são inclusivos');
    });
});
