// Apenas SQL local em memória. O teste não usa o endpoint OAuth nem credenciais reais.
const { test } = require('node:test');
const assert = require('node:assert/strict');
const { readFileSync } = require('node:fs');
const { join } = require('node:path');
const { PGlite } = require('@electric-sql/pglite');

const read = file => readFileSync(join(__dirname, '../../..', file), 'utf8');
const backend = read('administracao/usuarios/includes/backend.cfm');
const helper = read('administracao/usuarios/includes/strava_revoke.cfm');
const ddl = read('_codex/sql/ddl.sql');
const action = backend.match(/<cfcase value="desvincular_strava,desvincular_strava_lote">([\s\S]*?)<\/cfcase>/i)[1];
const revoke = helper.slice(helper.indexOf('function userManagerStravaRevoke('));

function ordered(source, ...steps) {
    for (const step of steps) {
        const match = source.match(step);
        assert.ok(match, 'Etapa ausente ou fora de ordem: ' + step);
        source = source.slice(match.index + match[0].length);
    }
}

test('A revogação exige confirmação, trava e revisão atual antes de limpar a conta', () => {
    ordered(action, /userManagerStravaAllowed/, /userManagerCsrf/, /"strava_confirmed"/, /"strava_revision"/,
        /<cfabort/, /<cflock name="rr-strava-oauth-/, /<cftransaction>/, /pg_try_advisory_xact_lock/,
        /941100000/, /qUserManagerStravaLock.acquired/, /<cfthrow/, /lockTarget=true/, /<cfthrow/,
        /userManagerStravaRevoke\(/, /userManagerRevocationAccepted = true/, /UPDATE tb_usuarios/,
        /qUserManagerUnlinked.recordCount NEQ 1/, /<cfthrow/, /DELETE FROM public.tb_strava_batch_attempts/,
        /userManagerAudit\(\s*"integracao_strava_desvinculada"/, /<\/cftransaction>/, /<\/cflock>/);
    ordered(revoke, /FOR UPDATE OF u/, /compare\(source.revision\[1\],arguments.revision\)/, /throw\(/,
        /source.shared\[1\]/, /throw\(/, /!len\(token\)/, /throw\(/, /!userManagerStravaRevokeRequest\(/,
        /throw\(/, /return source.strava_id/);
    assert.doesNotMatch(action + revoke, /(?:DELETE FROM|UPDATE)\s+(?:public\.)?tb_strava_activities/i);
});

test('Revogação do Strava no PostgreSQL', async t => {
    const db = new PGlite();
    t.after(() => db.close());
    const rows = async (sql, args) => (await db.query(sql, args)).rows;
    const table = name => ddl.match(new RegExp('create table public\\.' + name + '\\s*\\([\\s\\S]*?\\);', 'i'))[0];
    const [lock, unlink, clear] = [...action.matchAll(/<cfquery\b[^>]*>([\s\S]*?)<\/cfquery>/gi)].map(([, sql]) => {
        let i = 0;
        return sql.replace(/<cfqueryparam\b[^>]*\/>/gi, () => '$' + ++i + '::integer');
    });
    const lookup = revoke.match(/queryExecute\(\s*"([^"]+)"/)[1].replace(':uid', '$1');
    const detail = backend.match(/concat\(usr.id,[^\n]+ AS strava_revision,[\s\S]*?AS strava_revocable/i)[0];
    const audit = backend.match(/function userManagerAudit\([\s\S]*?queryExecute\(\s*"([^"]+)"/)[1];
    const params = [];
    const auditSQL = audit.replace(/(?<!:):(\w+)/g, (_, key) => '$' + params.push(key));
    const event = {
        target_user_id: 11, target_page_id: null, actor_user_id: 12, action_name: 'integracao_strava_desvinculada',
        before_json: '{"strava_id":41}', after_json: '{"revogacao_aceita":true}', remote_ip: null, user_agent: 'teste'
    };
    await db.exec(`
        CREATE SEQUENCE usuarios_id_seq;
        ${table('tb_usuarios')}
        CREATE TABLE tb_paginas(id_pagina int PRIMARY KEY);
        ${table('tb_usuarios_gestao_auditoria')}
        CREATE TABLE tb_strava_batch_attempts(id_usuario int PRIMARY KEY);
        CREATE TABLE tb_strava_activities(activity_id int PRIMARY KEY, athlete_id int);
        INSERT INTO tb_usuarios(id,name,email,strava_id,strava_refresh_token,strava_access_token,strava_expires_at,strava_profile)
        VALUES (11,'A','a@example.test',41,'r1','a1',1,'perfil'),(12,'B','b@example.test',42,'r2','a2',1,'outro');
        INSERT INTO tb_strava_batch_attempts VALUES (11),(12);
        INSERT INTO tb_strava_activities VALUES (101,41),(102,42);
    `);
    const view = async () => (await rows('SELECT ' + detail + ' FROM tb_usuarios usr WHERE id=11'))[0];
    const before = async () => (await rows(lookup, [11]))[0];
    const accounts = () => rows('SELECT * FROM tb_usuarios ORDER BY id');
    const queue = () => rows('SELECT id_usuario FROM tb_strava_batch_attempts ORDER BY id_usuario');
    const history = () => rows('SELECT * FROM tb_strava_activities ORDER BY activity_id');

    await t.test('A ficha e a trava detectam reconexão, duplicidade e acesso expirado', async () => {
        const original = await view();
        assert.deepEqual(original, {strava_revision: (await before()).revision, strava_shared: false, strava_revocable: true});
        await db.exec("UPDATE tb_usuarios SET strava_refresh_token = ' ' WHERE id=11");
        const changed = await before();
        assert.notEqual(changed.revision, original.strava_revision);
        assert.equal(changed.refresh_value, '');
        assert.equal(changed.access_value, '');
        assert.equal((await view()).strava_revocable, false);
        await db.exec('UPDATE tb_usuarios SET strava_expires_at=extract(epoch FROM now())::int+600 WHERE id=11');
        assert.equal((await view()).strava_revocable, true);
        assert.equal((await before()).access_value, 'a1');
        await db.exec('UPDATE tb_usuarios SET strava_id=41 WHERE id=12');
        assert.equal((await view()).strava_shared, true);
        assert.equal((await before()).shared, true);
        await db.exec("UPDATE tb_usuarios SET strava_id=42 WHERE id=12; UPDATE tb_usuarios SET strava_refresh_token='r3' WHERE id=11");
        assert.deepEqual(await rows(unlink, [11, 42]), []);
    });

    const original = await accounts(), attempts = await queue(), activities = await history();
    async function cleanup(tx) {
        assert.deepEqual((await tx.query(lock, [11])).rows, [{acquired: true}]);
        assert.deepEqual((await tx.query(unlink, [11, 41])).rows, [{id: 11}]);
        await tx.query(clear, [11]);
        await tx.query(auditSQL, params.map(key => event[key]));
    }
    await t.test('Uma falha de auditoria desfaz a limpeza local e restaura a fila', async () => {
        await assert.rejects(db.transaction(async tx => {
            await tx.exec("ALTER TABLE tb_usuarios_gestao_auditoria ADD CONSTRAINT falha CHECK (acao <> 'integracao_strava_desvinculada')");
            await cleanup(tx);
        }), {code: '23514', constraint: 'falha'});
        assert.deepEqual(await accounts(), original);
        assert.deepEqual(await queue(), attempts);
    });
    await t.test('Apenas a conta de destino perde o vínculo, preservando todas as atividades', async () => {
        await db.transaction(cleanup);
        const [target, other] = await accounts();
        assert.deepEqual(other, original[1]);
        assert.equal(target.email, original[0].email);
        for (const key of Object.keys(target).filter(k => k.startsWith('strava_'))) assert.equal(target[key], null, key);
        assert.equal(await before(), undefined);
        assert.deepEqual(await rows(unlink, [11, 41]), []);
        assert.deepEqual(await queue(), [{id_usuario: 12}]);
        assert.deepEqual(await history(), activities);
        assert.deepEqual(await rows('SELECT id_usuario_alvo,acao FROM tb_usuarios_gestao_auditoria'),
            [{id_usuario_alvo: 11, acao: event.action_name}]);
    });
});
